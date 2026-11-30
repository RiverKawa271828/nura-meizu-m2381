/* SPDX-License-Identifier: GPL-3.0-or-later */
/* eff_dice.c — dice throw (user round 139): the lit-lamp COUNT is the die
 * value (1..6 lamps clockwise, instantly readable, random rotation per
 * throw so repeats don't look identical). One full sequence per run:
 * 3s tumbling (VALID faces flashing, frame interval decelerating
 * 40->150ms = the throw losing momentum), settle = 3 blinks (0.4s lit /
 * 0.1s dark), result face holds 5s, then run() RETURNS — one-shot. The
 * shake trigger launches it via `ringlight live` (plays once, lamps go
 * dark); as the boot effect the same sequence runs inside the boot
 * window. Every frame is L1 (17.6mA floor), constant current.
 * The value goes to the journal ("dice = N") so throws verify headless.
 */
#include "core.h"
#include "effects.h"

#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>

static void run(void);

const effect_t eff_dice = { "dice", "throw a die: lit lamps = value (1-6)", run };

#define TUMBLE_MS 3000
#define TICK_START_MS 40
#define TICK_END_MS 150
#define BLINKS 3
#define BLINK_ON_MS 400
#define BLINK_OFF_MS 100
#define HOLD_MS 5000

/* bitmask of lit lamps, clockwise bit0 = lamp 1 */
static unsigned face_mask(int v) {
	switch (v) {
	case 1: return 0x01; /* lamp 1 */
	case 2: return 0x09; /* 1 + 4, opposite pair */
	case 3: return 0x15; /* 1,3,5 triangle */
	case 4: return 0x2D; /* 1,3,4,6 */
	case 5: return 0x1F; /* all but lamp 6 */
	}
	return 0x3F; /* all six */
}

static void apply_face(unsigned mask, int r, int level) {
	int c[RING_N];
	for (int i = 0; i < RING_N; i++) {
		int lamp = (i + r) % RING_N;
		c[i] = (mask >> lamp) & 1 ? level : 0;
	}
	sinks_apply(c);
}

/* unbiased-ish single throw; rand() reseeds per process (time ^ pid ^
 * monotonic tail in run()), so rapid GUI re-taps never repeat a face */
static int rand6(void) {
	return 1 + (int) (6.0 * rand() / (RAND_MAX + 1.0));
}

static void run(void) {
	fprintf(stderr, "ringlight: dice\n");
	srand((unsigned) (time(0) ^ getpid() ^ (unsigned) (now_us() & 0xffff)));

	/* tumble */
	long long deadline = now_us() + TUMBLE_MS * 1000LL;
	int tick = TICK_START_MS;
	while (now_us() < deadline && !ringlight_should_stop()) {
		apply_face(face_mask(rand6()), rand() % RING_N, 1);
		sleep_hybrid(now_us() + tick * 1000LL);
		if (tick < TICK_END_MS)
			tick += 2;
	}

	/* settle: three blinks, then the face */
	int value = rand6();
	int rot = rand() % RING_N;
	unsigned mask = face_mask(value);
	for (int b = 0; b < BLINKS && !ringlight_should_stop(); b++) {
		apply_face(mask, rot, 1);
		sleep_hybrid(now_us() + BLINK_ON_MS * 1000LL);
		apply_face(mask, rot, 0);
		sleep_hybrid(now_us() + BLINK_OFF_MS * 1000LL);
	}
	fprintf(stderr, "ringlight: dice = %d\n", value);

	/* hold the result, then one-shot done — chunked so a SIGTERM (shake
	 * re-trigger while holding) cuts the hold short instead of queueing */
	apply_face(mask, rot, 1);
	for (int i = 0; i < HOLD_MS / 500 && !ringlight_should_stop(); i++)
		sleep_hybrid(now_us() + 500 * 1000LL);
}
