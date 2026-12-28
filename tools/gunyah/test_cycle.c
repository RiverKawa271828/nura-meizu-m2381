// SPDX-License-Identifier: GPL-2.0-only
#include <assert.h>
#include <errno.h>
#include <stdbool.h>
#include <stdint.h>
#include <stddef.h>
typedef uint8_t u8;
typedef uint16_t u16;
typedef uint32_t u32;
typedef uint64_t u64;
typedef int ktime_t;
#include "rm_protocol.h"

static int now, allocations, releases, sends, polls;
static struct rm_request last;
static enum {
	OK, DELAY, OLD_SEQ, BAD_ID, HOST, ZERO, INVALID, DENIED,
	ALLOC_LOST, FREE_LOST, FREE_FULL, FREE_DENIED, BAD_LENGTH,
} scenario;

#define pr_info(...) ((void)0)
#define pr_warn(...) ((void)0)
#define ktime_get() now
#define ktime_add_ms(a, b) ((a) + (b))
#define ktime_before(a, b) ((a) < (b))
#define usleep_range(a, b) (now += (a) / 1000)

static long legacy_call(unsigned hvc, u64 cap, u64 a1, u64 a2, u64 a3, u64 *size)
{
	struct rm_reply *r;
	bool alloc;

	if (hvc == 0x601b) {
		assert(cap == 7 && a1 == 12 && a3 == 1 && !size);
		last = *(struct rm_request *)(uintptr_t)a2;
		assert(last.hdr.api == RM_API && last.hdr.type == 1 && !last.reserved);
		polls = 0;
		if (last.hdr.id == 0x56000001) {
			assert(!last.vmid && last.hdr.seq == 65535 && !allocations++);
		} else {
			assert(last.hdr.id == 0x56000002 && last.vmid == 42 && !last.hdr.seq);
			if (scenario == FREE_FULL && !sends++)
				return 61;
			assert(!releases++);
		}
		return 0;
	}
	assert(hvc == 0x601c && cap == 9 && a2 == 240 && !a3 && size);
	alloc = last.hdr.id == RM_ALLOC_VMID;
	polls++;
	if ((scenario == DELAY && polls <= 300) || (alloc && scenario == ALLOC_LOST) ||
	    (!alloc && scenario == FREE_LOST))
		return 60;
	r = (void *)(uintptr_t)a1;
	*r = (struct rm_reply){ .hdr = last.hdr, .vmid = 42 };
	r->hdr.type = 2;
	*size = alloc ? 16 : 12;
	if (polls == 1 && scenario == OLD_SEQ)
		r->hdr.seq--;
	if (polls == 1 && scenario == BAD_ID)
		r->hdr.id++;
	if (alloc && scenario == HOST)
		r->vmid = 5;
	if (alloc && scenario == ZERO)
		r->vmid = 0;
	if (alloc && scenario == INVALID)
		r->vmid = 65535;
	if ((alloc && scenario == DENIED) || (!alloc && scenario == FREE_DENIED)) {
		r->error = alloc ? 3 : 0xffffffffU;
		*size = 12;
	}
	if (scenario == BAD_LENGTH)
		*size = 12;
	return 0;
}

#define NURA_RM_HOST_TEST
#include "rm_exchange.h"

static void check(int mode, int expected, int frees)
{
	const struct nura_table t = {
		.version = 1, .length = 56, .vmid = 5, .cap = {7, 9},
		.irq = {{0, 40, 1}, {0, 41, 1}},
	};

	scenario = mode;
	now = allocations = releases = sends = polls = 0;
	assert(valid_table(&t));
	assert(cycle_vmid(&t, 65535) == expected);
	assert(allocations == 1 && releases == frees);
	if (mode == DELAY)
		assert(now == 1200);
	if (mode == ALLOC_LOST || mode == FREE_LOST)
		assert(now == 5500);
}

int main(void)
{
	check(OK, 0, 1);
	check(DELAY, 0, 1);
	check(OLD_SEQ, 0, 1);
	check(BAD_ID, 0, 1);
	check(HOST, -EPROTO, 0);
	check(ZERO, -EPROTO, 0);
	check(INVALID, -EPROTO, 0);
	check(DENIED, -EREMOTEIO, 0);
	check(ALLOC_LOST, -ETIMEDOUT, 0);
	check(FREE_LOST, -ETIMEDOUT, 1);
	check(FREE_FULL, 0, 1);
	check(FREE_DENIED, -EREMOTEIO, 1);
	check(BAD_LENGTH, -ETIMEDOUT, 0);
	return 0;
}
