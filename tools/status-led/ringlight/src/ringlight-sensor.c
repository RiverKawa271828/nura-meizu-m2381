/* SPDX-License-Identifier: GPL-3.0-or-later */
/* ringlight-sensor.c — shake trigger for Meizu20-Tools (libssc accel).
 * Vigorous shake (6 hits inside 700ms, each = per-sample delta >= 40
 * m/s² (~4g swing) AND absolute |a| >= 30 m/s² (~3g) — walking pulses
 * are isolated 1-2g transients and cannot accumulate) restarts
 * ringlight-live.service via systemctl — password-free by the
 * caller-scoped polkit rule in 50-ringlight.rules. Guards, in order:
 *   1. /var/lib/ringlight/sensor == "on"  (user switch, no privilege;
 *      cached 1s, one small file read per second)
 *   2. 2.5s cooldown (one throw per shake)
 *   3. boot unit ACTIVE -> stand down (preview/boot animation in
 *      progress; the Conflicts= restart would kill it mid-play, r12)
 *   4. master off (boot unit disabled) -> no trigger at all: EVERY ring
 *      effect obeys lights-off, dice included (r13 — a one-shot effect
 *      is still a light effect; the flashlight is the only out-of-band
 *      light and lives on other drivers entirely)
 * The mode split lives in the target unit: dice runs its one-shot
 * sequence there, every other effect plays sustained (600s unit cap).
 * Sensor acquisition retries through early boot (the sensorspd ADSP
 * session may lag behind this unit).
 */
#include <glib.h>
#include <glib-unix.h>
#include <gio/gio.h>
#include <libssc-sensor.h>
#include <libssc-sensor-accelerometer.h>
#include <math.h>
#include <signal.h>
#include <stdio.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

#define SWITCH_PATH "/var/lib/ringlight/sensor"
#define BOOT_UNIT "ringlight-boot.service"
#define LIVE_UNIT "ringlight-live.service"
#define DEBUG_FLAG_PATH "/var/lib/ringlight/sensor-debug"

#define HIT_DELTA 27.0f     /* m/s² per-sample high-pass threshold (~2.7g
                             * swing) — r17: r15's 40/30/6 overshot, user
                             * couldn't trigger; -1/3 across the board */
#define HIT_MAG 20.0f       /* m/s² absolute |a| per hit (~2g): pocket/walk
                             * transients stay below, handling taps too */
#define HIT_COUNT 4
#define HIT_WINDOW_MS 700
#define COOLDOWN_MS 2500

static float g_last[3];
static gboolean g_have_last = FALSE;
static glong g_hit_ts[HIT_COUNT]; /* [0] = newest */
static int g_hit_len = 0;
static glong g_cooldown_until = 0;
static gboolean g_switch_cache = FALSE;

static glong now_ms(void) {
	return g_get_monotonic_time() / 1000;
}

/* data-first tuning: touch /var/lib/ringlight/sensor-debug to stream
 * sample stats + hit decisions into the journal */
static gboolean debug_enabled(void) {
	return g_file_test(DEBUG_FLAG_PATH, G_FILE_TEST_EXISTS);
}

static gboolean refresh_switch(gpointer user_data) {
	(void) user_data;
	gchar *c = NULL;
	gboolean on = FALSE;
	if (g_file_get_contents(SWITCH_PATH, &c, NULL, NULL)) {
		g_strstrip(c);
		on = strcmp(c, "on") == 0;
	}
	g_free(c);
	g_switch_cache = on;
	return G_SOURCE_CONTINUE;
}

/* armed = boot unit enabled; exit status decides (no string match —
 * "disabled" contains "enabled"). Capture the child's stdout: leaving it
 * attached leaks an "enabled" line into the unit journal on every probe. */
static gboolean boot_armed(void) {
	gint st = 0;
	gchar *out = NULL;
	g_spawn_command_line_sync("systemctl is-enabled " BOOT_UNIT,
		&out, NULL, &st, NULL);
	g_free(out);
	return WIFEXITED(st) && WEXITSTATUS(st) == 0;
}

/* preview protection (round 139): while the boot unit runs (GUI preview /
 * actual boot animation), shakes stand down — the Conflicts= restart would
 * kill the preview mid-play and taps would read as dead. */
static gboolean boot_active(void) {
	gint st = 0;
	gchar *out = NULL;
	g_spawn_command_line_sync("systemctl is-active " BOOT_UNIT,
		&out, NULL, &st, NULL);
	g_free(out);
	return WIFEXITED(st) && WEXITSTATUS(st) == 0;
}

static void trigger(void) {
	g_autoptr(GError) error = NULL;
	if (!g_spawn_command_line_async("systemctl restart " LIVE_UNIT, &error)) {
		g_warning("shake trigger: restart failed: %s", error->message);
		return;
	}
	g_message("shake -> restart %s", LIVE_UNIT);
	g_cooldown_until = now_ms() + COOLDOWN_MS;
}

static void measurement_cb(SSCSensorAccelerometer *sensor,
	gfloat x, gfloat y, gfloat z, gpointer user_data) {
	(void) sensor;
	(void) user_data;
	static guint n = 0;
	float mag = sqrtf(x * x + y * y + z * z);
	/* data-first tuning (r16): touch /var/lib/ringlight/sensor-debug and
	 * the journal streams ~1Hz sample stats — thresholds get picked from
	 * measured distributions, not guesses */
	if (g_file_test(DEBUG_FLAG_PATH, G_FILE_TEST_EXISTS) && (n++ % 25) == 0)
		g_message("sample #%u |a|=%.1f m/s²", n, mag);
	if (!g_switch_cache || now_ms() < g_cooldown_until)
		return;
	if (!g_have_last) {
		g_last[0] = x;
		g_last[1] = y;
		g_last[2] = z;
		g_have_last = TRUE;
		return;
	}
	float dx = x - g_last[0], dy = y - g_last[1], dz = z - g_last[2];
	g_last[0] = x;
	g_last[1] = y;
	g_last[2] = z;
	/* hit = big swing AND big absolute |a| (a gentle flick fails the
	 * second one, a slow heavy motion fails the first) */
	float delta = sqrtf(dx * dx + dy * dy + dz * dz);
	if (mag < HIT_MAG || delta < HIT_DELTA)
		return;
	if (debug_enabled())
		g_message("HIT delta=%.1f |a|=%.1f (hits=%d)", delta, mag, g_hit_len + 1);
	glong t = now_ms();
	if (g_hit_len > 0 && t - g_hit_ts[g_hit_len - 1] > HIT_WINDOW_MS)
		g_hit_len = 0; /* stale window */
	for (int i = HIT_COUNT - 1; i > 0; i--)
		g_hit_ts[i] = g_hit_ts[i - 1];
	g_hit_ts[0] = t;
	if (g_hit_len < HIT_COUNT)
		g_hit_len++;
	if (g_hit_len == HIT_COUNT && t - g_hit_ts[HIT_COUNT - 1] <= HIT_WINDOW_MS) {
		g_hit_len = 0;
		if (boot_active())
			return; /* preview/boot animation in progress: stand down */
		if (!boot_armed())
			return; /* master off = everything dark (dice included, r13:
			           a one-shot effect is still a light effect) */
		trigger();
	}
}

static gboolean quit_cb(gpointer loop) {
	g_main_loop_quit((GMainLoop *) loop);
	return G_SOURCE_REMOVE;
}

int main(int argc, char **argv) {
	(void) argc;
	(void) argv;
	g_autoptr(GError) error = NULL;
	SSCSensorAccelerometer *sensor = NULL;

	/* early boot: sensorspd session may lag; retry up to ~150s */
	for (int t = 0; t < 30 && !sensor; t++) {
		sensor = ssc_sensor_accelerometer_new_sync(NULL, &error);
		if (!sensor) {
			g_debug("accel not ready (retry %d): %s", t, error->message);
			g_clear_pointer(&error, g_error_free);
			sleep(5);
		}
	}
	if (!sensor) {
		g_warning("no SSC accelerometer: %s", error ? error->message : "?");
		return 1;
	}
	if (!ssc_sensor_accelerometer_open_sync(sensor, NULL, &error)) {
		g_warning("open failed: %s", error->message);
		g_object_unref(sensor);
		return 1;
	}
	g_signal_connect(sensor, "measurement", G_CALLBACK(measurement_cb), NULL);

	refresh_switch(NULL);
	g_timeout_add_seconds(1, refresh_switch, NULL);

	GMainLoop *loop = g_main_loop_new(NULL, FALSE);
	g_unix_signal_add(SIGTERM, quit_cb, loop);
	g_unix_signal_add(SIGINT, quit_cb, loop);
	g_info("ringlight-sensor: armed (shake to play)");
	g_main_loop_run(loop);

	ssc_sensor_accelerometer_close_sync(sensor, NULL, NULL);
	g_object_unref(sensor);
	return 0;
}
