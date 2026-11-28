/* eff_breath.c — v8: stepped sine, NO dark phase (user: full-off = jarring).
 * Continuous loop between level 1 and the peak, odd/even blend frames between
 * adjacent level runs (spatial dither halves each hop), and a shallow bottom
 * dip (one adjacent pair out = ring total -1/3, never zero). Zero PWM. */
#include "core.h"
#include "effects.h"

#include <stdio.h>

static void run(void);

const effect_t eff_breath = { "breath", "all-lamp breathing, stepped sine + wave edges + dark hold", run };

#define FRAMES 96
struct frame {
	int lvl[RING_N];
	int ms;
};

static void run(void) {
	const int peak_level = 4;   /* register 3 = 70.5mA */
	const int step_ms = 100;    /* per-frame hold */
	const int N = 16;           /* sine samples per ramp */
	const int edge_ms = 90;     /* per-pair ignition/extinction step */
	static struct frame fr[FRAMES];
	int nf = 0;
	int lvl[N];
	for (int i = 0; i < N; i++) {
		long long s = (long long)i * i * 100 / ((N - 1) * (N - 1));
		lvl[i] = 1 + (int)(((peak_level - 1) * s + 50) / 100);
	}

	/* helper-ish macros over the frame table */
#define PUSH(hold, ...)                                                        \
	do {                                                                  \
		if (nf < FRAMES) {                                            \
			const int _t[RING_N] = { __VA_ARGS__ };        \
			for (int j = 0; j < RING_N; j++)                       \
				fr[nf].lvl[j] = _t[j];                         \
			fr[nf].ms = (hold);                                      \
			nf++;                                                  \
		}                                                             \
	} while (0)

	/* rise/fall with one odd/even blend frame between adjacent level runs */
	int prev = 1;
	for (int i = 0; i < N; i++) {
		int L = lvl[i];
		if (L != prev && nf < FRAMES) { /* blend: even lamps new, odd old */
			for (int j = 0; j < RING_N; j++)
				fr[nf].lvl[j] = (j % 2 == 0) ? L : prev;
			fr[nf].ms = step_ms;
			nf++;
		}
		PUSH(step_ms, L, L, L, L, L, L);
		prev = L;
	}
	for (int i = N - 2; i >= 0; i--) {
		int L = lvl[i];
		if (L != prev && nf < FRAMES) {
			for (int j = 0; j < RING_N; j++)
				fr[nf].lvl[j] = (j % 2 == 0) ? L : prev;
			fr[nf].ms = step_ms;
			nf++;
		}
		PUSH(step_ms, L, L, L, L, L, L);
		prev = L;
	}
	/* bottom: partial dip (one pair out = ring total -1/3, never full dark) */
	PUSH(250, 1, 1, 1, 1, 0, 0);
	PUSH(250, 1, 1, 1, 1, 1, 1);
	/* level-1 rest before the next rise */
	PUSH(250, 1, 1, 1, 1, 1, 1);
#undef PUSH

	fprintf(stderr, "ringlight: breath stepped-sine v8 frames=%d cycle=%dms peak=L%d (no dark)\n",
		nf, nf * step_ms + 250 * 3, peak_level);

	long long t0 = now_us();
	long long k = 0;
	int n = 0;
	while (!ringlight_should_stop()) {
		for (int i = 0; i < nf; i++) {
			sinks_apply(fr[i].lvl);
			sleep_spin(t0 + ++k * fr[i].ms * 1000LL);
			if (ringlight_should_stop())
				break;
		}
		n++;
	}
	/* stop path = same wave-off, no hard cut */
	for (int g = 0; g < 3; g++) {
		int c[RING_N];
		for (int j = 0; j < RING_N; j++)
			c[j] = (j <= 2 * g + 1) ? 0 : 1;
		sinks_apply(c);
		sleep_spin(now_us() + edge_ms * 1000LL);
	}
	sinks_clear();
}
