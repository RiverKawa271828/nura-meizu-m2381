/* eff_breath.c — breath: all lamps, parabolic sine, error-diffusion dither.
 * floor 4/16 (~4.4mA) <-> peak 32/16 (~35mA), 3s period (user-requested longer).
 * Pacing: pure spin — usleep granularity caused visible flicker (jitter bursts);
 * spin keeps the dither carrier >100Hz at the measured ~455fps bus ceiling.
 */
#include "core.h"
#include "effects.h"

#include <stdio.h>

static void run(void);

const effect_t eff_breath = { "breath", "all-lamp breathing, 3s period", run };

static void run(void) {
	const int floorv = 4, peakv = 32, pms = 3000;

	/* measure worst-case frame cost (6 forced writes) -> step floor */
	long long t1 = now_us();
	for (int k = 0; k < 50; k++)
		sinks_apply_all(k & 1);
	long long cost = (now_us() - t1) / 50;
	int step = (int)cost + 300;

	/* parabolic sine table over one period, 1/16-code resolution */
	int half = (int)(((long long)pms * 1000 / 2) / step);
	if (half < 16)
		half = 16;
	if (half > 2048)
		half = 2048;
	static int tab[4096];
	int frames = 0;
	for (int i = 0; i <= half; i++, frames++)
		tab[frames] = floorv + (peakv - floorv) * i * (2 * half - i) / (half * half);
	for (int i = half - 1; i >= 1; i--, frames++)
		tab[frames] = floorv + (peakv - floorv) * i * (2 * half - i) / (half * half);
	fprintf(stderr,
		"ringlight: breath floor=%d/16 peak=%d/16 period=%dms (fps=%d frame_cost=%lldus)\n",
		floorv, peakv, frames * step / 1000, 1000000 / step, cost);

	enables_set(1);
	long long t0 = now_us(), acc = 0, idx = 0;
	int n = 0;
	while (!ringlight_should_stop()) {
		acc += tab[n % frames]; /* Bresenham error diffusion */
		int c = (int)(acc / 16);
		acc -= c * 16;
		sinks_set_all((unsigned)c);
		idx++;
		sleep_spin(t0 + idx * step);
		n++;
	}
	sinks_clear();
}
