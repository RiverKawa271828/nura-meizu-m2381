/* SPDX-License-Identifier: GPL-3.0-or-later */
/* prox-guard.c — Meizu 20 pocket guard (round r45, 2026-12-06).
 *
 * The phone has a real proximity sensor (Sensortek STK3A7X IR prox+ALS)
 * served over the ADSP sensor core: libssc -> iio-sensor-proxy (built with
 * ssc-support) -> D-Bus "net.hadess.SensorProxy".  Plasma Mobile consumes
 * none of it, so pocketed or palm-covered phones keep waking the panel
 * (double-tap gesture, accidental touches).  This daemon claims the
 * proximity sensor and turns the panel off while something covers it:
 *
 *   claim "net.hadess.SensorProxy".ClaimProximity
 *     -> watch PropertiesChanged "ProximityNear"
 *     -> near held 800 ms  -> kscreen-doctor --dpms off
 *     -> far               -> nothing (user wakes with the power button)
 *
 * Runs as a user service (graphical-session.target) because kscreen-doctor
 * must talk to the session compositor; the user manager environment already
 * carries WAYLAND_DISPLAY (verified on this image).  Call screen-off needs
 * IMS first (not up yet) — this same D-Bus claim is the groundwork: gate
 * the dpms-off on call state later, no new sensor path required.
 *
 * Known trade-off (documented): a palm over the sensor also blanks the
 * screen, same as Android's pocket behaviour.  Disable with
 *   systemctl --user disable --now prox-guard
 */

#include <gio/gio.h>
#include <glib-unix.h>
#include <stdio.h>
#include <string.h>

#define SENSOR_BUS	"net.hadess.SensorProxy"
#define SENSOR_PATH	"/net/hadess/SensorProxy"
#define PROPS_IFACE	"org.freedesktop.DBus.Properties"
/* near must hold this long before we blank (finger sweeps across the
 * sensor must not flash the panel off) */
#define NEAR_HOLD_MS	800
/* don't re-send dpms off more often than this (kwin needs no hammering) */
#define OFF_REPEAT_MS	2000

static GDBusConnection *s_bus;
static GMainLoop *s_loop;
static guint s_sub_id;
static guint s_hold_id;
static gint64 s_near_since_ms;	/* 0 = not currently near */
static gint64 s_last_off_ms;

static gint64 now_ms(void) {
	return g_get_monotonic_time() / 1000;
}

static gboolean hold_expired(gpointer user_data) {
	(void) user_data;
	s_hold_id = 0;
	if (s_near_since_ms == 0)
		return G_SOURCE_REMOVE;
	if (s_last_off_ms && now_ms() - s_last_off_ms < OFF_REPEAT_MS)
		return G_SOURCE_REMOVE;
	/* env comes from the user manager (WAYLAND_DISPLAY) — kscreen-doctor
	 * talks to the session compositor directly */
	GError *err = NULL;
	gchar *argv[] = { (gchar *)"kscreen-doctor",
			  (gchar *)"--dpms", (gchar *)"off", NULL };
	if (!g_spawn_async(NULL, argv, NULL, G_SPAWN_SEARCH_PATH,
			   NULL, NULL, NULL, &err)) {
		g_message("dpms off failed: %s", err ? err->message : "?");
		g_clear_error(&err);
		return G_SOURCE_REMOVE;
	}
	s_last_off_ms = now_ms();
	g_message("prox near held %" G_GINT64_FORMAT " ms -> dpms off",
		  now_ms() - s_near_since_ms);
	return G_SOURCE_REMOVE;
}

static void on_near(gboolean near) {
	if (near) {
		if (s_near_since_ms == 0) {
			s_near_since_ms = now_ms();
			if (s_hold_id == 0)
				s_hold_id = g_timeout_add(NEAR_HOLD_MS,
							  hold_expired, NULL);
		}
	} else {
		s_near_since_ms = 0;
		if (s_hold_id) {
			g_source_remove(s_hold_id);
			s_hold_id = 0;
		}
	}
}

/* PropertiesChanged parameters: (interface_name, changed_props{sv},
 * invalidated_as).  The proxy only streams while some client holds the
 * claim, which is us. */
static void on_props_changed(GDBusConnection *conn, const gchar *sender,
			     const gchar *path, const gchar *iface,
			     const gchar *signal, GVariant *params,
			     gpointer user_data) {
	(void) conn; (void) sender; (void) path; (void) iface; (void) signal;
	(void) user_data;
	GVariant *dict = NULL;
	g_variant_get(params, "(&s@a{sv}&as)", NULL, &dict, NULL);
	GVariantIter iter;
	const gchar *key;
	GVariant *val;
	g_variant_iter_init(&iter, dict);
	while (g_variant_iter_loop(&iter, "{&sv}", &key, &val)) {
		if (strcmp(key, "ProximityNear") == 0) {
			/* dict values are boxed variants ("v") */
			GVariant *inner = g_variant_get_variant(val);
			on_near(g_variant_get_boolean(inner));
			g_variant_unref(inner);
		}
	}
	g_variant_unref(dict);
}

static gboolean on_signal(gpointer user_data) {
	(void) user_data;
	g_main_loop_quit(s_loop);
	return G_SOURCE_REMOVE;
}

static void claim(void) {
	GError *err = NULL;
	GVariant *res = g_dbus_connection_call_sync(s_bus,
		SENSOR_BUS, SENSOR_PATH, SENSOR_BUS, "ClaimProximity",
		NULL, NULL, G_DBUS_CALL_FLAGS_NONE, 5000, NULL, &err);
	if (err) {
		g_message("ClaimProximity failed: %s", err->message);
		g_error_free(err);
		return;
	}
	if (res)
		g_variant_unref(res);
	g_message("proximity claimed");
}

/* initial state read: if the sensor is already near (boot while pocketed)
 * we arm immediately instead of waiting for the first change */
static void read_initial(void) {
	GError *err = NULL;
	GVariant *res = g_dbus_connection_call_sync(s_bus,
		SENSOR_BUS, SENSOR_PATH, PROPS_IFACE, "Get",
		g_variant_new("(ss)", SENSOR_BUS, "ProximityNear"),
		G_VARIANT_TYPE("(v)"), G_DBUS_CALL_FLAGS_NONE, 5000,
		NULL, &err);
	if (err) {
		g_message("initial ProximityNear read failed: %s", err->message);
		g_error_free(err);
		return;
	}
	GVariant *inner = NULL;
	g_variant_get(res, "(v)", &inner);
	gboolean near = g_variant_get_boolean(inner);
	g_variant_unref(inner);
	g_variant_unref(res);
	g_message("initial ProximityNear=%d", near);
	if (near)
		on_near(TRUE);
}

int main(int argc, char **argv) {
	(void) argc; (void) argv;
	GError *err = NULL;
	s_bus = g_bus_get_sync(G_BUS_TYPE_SYSTEM, NULL, &err);
	if (!s_bus) {
		g_message("system bus failed: %s", err->message);
		return 1;
	}
	/* subscribe first so a change racing the claim is not missed */
	s_sub_id = g_dbus_connection_signal_subscribe(s_bus,
		NULL, PROPS_IFACE, "PropertiesChanged", SENSOR_PATH,
		SENSOR_BUS, G_DBUS_SIGNAL_FLAGS_NONE,
		on_props_changed, NULL, NULL);
	claim();
	read_initial();

	g_unix_signal_add(SIGINT, on_signal, NULL);
	g_unix_signal_add(SIGTERM, on_signal, NULL);

	s_loop = g_main_loop_new(NULL, FALSE);
	g_main_loop_run(s_loop);

	g_message("shutting down");
	/* best-effort release: transient NO_REPLY_EXPECTED call */
	GDBusMessage *msg = g_dbus_message_new_method_call(SENSOR_BUS,
		SENSOR_PATH, SENSOR_BUS, "ReleaseProximity");
	g_dbus_message_set_flags(msg, G_DBUS_MESSAGE_FLAGS_NO_REPLY_EXPECTED);
	GError *rel_err = NULL;
	g_dbus_connection_send_message(s_bus, msg,
		G_DBUS_SEND_MESSAGE_FLAGS_NONE, NULL, &rel_err);
	if (rel_err)
		g_error_free(rel_err);
	g_object_unref(msg);
	if (s_hold_id)
		g_source_remove(s_hold_id);
	if (s_sub_id)
		g_dbus_connection_signal_unsubscribe(s_bus, s_sub_id);
	g_object_unref(s_bus);
	return 0;
}
