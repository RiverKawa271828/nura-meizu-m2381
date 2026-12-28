// SPDX-License-Identifier: GPL-2.0-only
// Host fixture test: cc test_protocol.c -o /tmp/test-rm && /tmp/test-rm
#include <assert.h>
#include <errno.h>
#include <stdbool.h>
#include <stdint.h>
#include <stddef.h>
#include <string.h>
typedef uint8_t u8;
typedef uint16_t u16;
typedef uint32_t u32;
typedef uint64_t u64;
#include "rm_protocol.h"

static int match_reply(const struct rm_reply *r, size_t len, u16 seq)
{
	return match_rpc(r, len, seq, RM_GET_STATUS);
}

int main(void)
{
	struct nura_table t = {
		.version = 1, .length = 56, .vmid = 5, .cap = { 7, 9 },
		.irq = { { 0, 40, 1 }, { 0, 41, 1 } },
	};
	struct rm_request req = { { RM_API, 1, 2, RM_GET_STATUS }, 5, 0 };
	const u8 wire[] = { 0x21, 1, 2, 0, 0x17, 0, 0, 0x56, 5, 0, 0, 0 };
	struct rm_reply r = { .hdr = { RM_API, 2, 2, RM_GET_STATUS }, .vm = 3 };

	assert(valid_table(&t));
	t.length--;
	assert(!valid_table(&t));
	t.length++;
	t.version++;
	assert(!valid_table(&t));
	t.version--;
	t.irq[1][1] = 40;
	assert(!valid_table(&t));
	t.irq[1][1] = 41;
	t.cap[0] = t.cap[1];
	assert(!valid_table(&t));
	assert(sizeof(req) == sizeof(wire) && !memcmp(&req, wire, sizeof(wire)));
	assert(!match_reply(&r, 16, 2));
	for (size_t n = 0; n < 16; n++)
		assert(match_reply(&r, n, 2) == -EPROTO);
	assert(match_reply(&r, 241, 2) == -EPROTO);
	assert(match_reply(&r, 16, 3) == -EAGAIN);
	r.hdr.id++;
	assert(match_reply(&r, 16, 2) == -EAGAIN);
	r.hdr.id--;
	r.hdr.type = 3;
	assert(match_reply(&r, 16, 2) == -EAGAIN);
	r.hdr.type = 6;
	assert(match_reply(&r, 16, 2) == -EPROTO);
	r.hdr.type = 2;
	r.error = 3;
	assert(match_reply(&r, 12, 2) == -EREMOTEIO);
	return 0;
}
