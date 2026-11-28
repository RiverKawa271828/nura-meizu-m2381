/* eff_flow.c — flow: comet head with one-lamp tail, clockwise.
 * Params = flow v4, the variant the user passed visual review.
 */
#include "core.h"
#include "effects.h"

#include <stdio.h>

static void run(void);

const effect_t eff_flow = { "flow", "comet head + one-lamp tail (60ms)", run };

static const int PROF[RING_N] = { 1, 1, 0, 0, 0, 0 }; /* ring distance -> code */

static void run(void) {
	fprintf(stderr, "ringlight: flow, 60ms/step, head=1 tail=1\n");
	int codes[RING_N];
	int head = 0;
	while (!ringlight_should_stop()) {
		for (int i = 0; i < RING_N; i++)
			codes[i] = PROF[(head - i + RING_N) % RING_N];
		sinks_apply(codes);
		sleep_hybrid(now_us() + 60000LL);
		head = (head + 1) % RING_N;
	}
}
