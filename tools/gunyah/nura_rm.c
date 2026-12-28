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

#include "rm_exchange.h"

static bool vmid_cycle;
module_param(vmid_cycle, bool, 0400);
MODULE_PARM_DESC(vmid_cycle, "Allocate one dynamic VMID and release it immediately");

static int query(const struct nura_table *t)
{
	struct rm_reply reply = {};
	long status = legacy_call(0x6000, 0, 0, 0, 0, NULL);
	int rc;

	if ((status & 0x3fff) != 1)
		return -EOPNOTSUPP;
	if (vmid_cycle)
		return cycle_vmid(t, get_random_u16());
	rc = exchange(t, RM_GET_STATUS, get_random_u16(), t->vmid, &reply);
	if (!rc)
		pr_info("matched GET_STATUS reply, vm_status=%u\n", reply.vm);
	return rc;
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
MODULE_DESCRIPTION("Meizu 20 one-shot Gunyah RM diagnostic");
