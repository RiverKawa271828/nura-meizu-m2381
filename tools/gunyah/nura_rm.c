// SPDX-License-Identifier: GPL-2.0-only
// One-shot diagnostic for m2381 with the experimental Mu EFI table.
// Never bind concurrently with a Gunyah transport. No IRQ or userspace ABI.
#define pr_fmt(fmt) "nura_rm: " fmt
#include <linux/delay.h>
#include <linux/efi.h>
#include <linux/io.h>
#include <linux/module.h>
#include <linux/of.h>
#include <linux/random.h>
#include <asm/virt.h>
#include "nura_efi.h"

/* Legacy SM8550 HVC immediate ABI, checked against gh_ctrl and gh_msgq.
 * Buffers are synchronous guest virtual addresses. No deferred callbacks.
 */
static __always_inline long legacy_call(unsigned int hvc, u64 cap, u64 a1,
					u64 a2, u64 a3, u64 *size)
{
	register u64 x0 asm("x0") = cap;
	register u64 x1 asm("x1") = a1;
	register u64 x2 asm("x2") = a2;
	register u64 x3 asm("x3") = a3;
	register u64 x4 asm("x4") = 0;
	register u64 x5 asm("x5") = 0;
	register u64 x6 asm("x6") = 0;
	register u64 x7 asm("x7") = 0;

	asm volatile("hvc %8"
		     : "+r"(x0), "+r"(x1), "+r"(x2), "+r"(x3),
		       "+r"(x4), "+r"(x5), "+r"(x6), "+r"(x7)
		     : "i"(hvc)
		     : "x8", "x9", "x10", "x11", "x12", "x13", "x14", "x15",
		       "x16", "x17", "cc", "memory");
	if (size)
		*size = x1;
	return x0;
}

static int query(const struct nura_table *t)
{
	struct rm_request req = {
		.hdr = { RM_API, 1, get_random_u16(), RM_GET_STATUS },
		.vmid = t->vmid,
	};
	union {
		struct rm_reply reply;
		u8 data[240];
	} rx = {};
	ktime_t deadline;
	u64 size;
	long status;
	int rc, n;

	status = legacy_call(0x6000, 0, 0, 0, 0, NULL);
	if ((status & 0x3fff) != 1) {
		pr_warn("legacy IDENTIFY unsupported, no request sent\n");
		return -EOPNOTSUPP;
	}
	pr_info("legacy API v1, querying own VM status once\n");
	status = legacy_call(0x601b, t->cap[0], sizeof(req), (u64)&req, 1, NULL);
	if (status) {
		pr_warn("TX error %ld\n", status);
		return -EIO;
	}

	/* No IRQ ownership. Limit both time and work, even with queued events.
	 * A late reply has no pending pointer and cannot satisfy another seq.
	 */
	deadline = ktime_add_ms(ktime_get(), 500);
	for (n = 0; n < 256 && ktime_before(ktime_get(), deadline); n++) {
		status = legacy_call(0x601c, t->cap[1], (u64)&rx, sizeof(rx), 0, &size);
		if (status == 60) { /* GH_ERROR_MSGQUEUE_EMPTY */
			usleep_range(2000, 3000);
			continue;
		}
		if (status) {
			pr_warn("RX error %ld\n", status);
			return -EIO;
		}
		rc = match_reply(&rx.reply, size, req.hdr.seq);
		if (rc == -EAGAIN)
			continue;
		if (rc == -EREMOTEIO)
			pr_info("matched GET_STATUS reply, RM error %#x\n", rx.reply.error);
		if (!rc)
			pr_info("matched GET_STATUS reply, vm_status=%u\n", rx.reply.vm);
		return rc;
	}
	return -ETIMEDOUT;
}

static int __init nura_init(void)
{
	struct nura_table table = {};
	struct device_node *np;
	int rc;

	if (!of_machine_is_compatible("meizu,meizu-20") || is_kernel_in_hyp_mode())
		return -ENODEV;
	np = of_find_node_by_path("/hypervisor");
	if (np) {
		of_node_put(np);
		return -EBUSY;
	}
	rc = get_table(&table);
	if (!rc) {
		pr_info("EFI v1 valid, queue pair and SPI descriptors checked\n");
		rc = query(&table);
	} else {
		pr_warn("EFI handoff rejected: %d\n", rc);
	}
	memzero_explicit(&table, sizeof(table));
	if (rc)
		pr_warn("probe stopped: %d\n", rc);
	return rc;
}
static void __exit nura_exit(void) {}
module_init(nura_init);
module_exit(nura_exit);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("Meizu 20 one-shot Gunyah RM status diagnostic");
