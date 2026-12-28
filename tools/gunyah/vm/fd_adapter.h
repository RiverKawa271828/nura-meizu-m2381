/* SPDX-License-Identifier: GPL-2.0-only */
/* Included after the upstream miscdevice fops, in place of the DT probe. */
#include "nura_efi.h"
#include <asm/virt.h>

static struct gh_rm fd_rm;

static int __init nura_fd_init(void)
{
	struct nura_table t = {};
	struct device_node *np;
	int ret;

	if (!of_machine_is_compatible("meizu,meizu-20") || is_kernel_in_hyp_mode())
		return -ENODEV;
	np = of_find_node_by_path("/hypervisor");
	if (np) {
		of_node_put(np);
		return -EBUSY;
	}
	ret = get_table(&t);
	memzero_explicit(&t, sizeof(t));
	if (ret)
		return ret;

	BLOCKING_INIT_NOTIFIER_HEAD(&fd_rm.nh);
	fd_rm.miscdev.name = "gunyah";
	fd_rm.miscdev.minor = MISC_DYNAMIC_MINOR;
	fd_rm.miscdev.mode = 0600;
	fd_rm.miscdev.fops = &gh_dev_fops;
	return misc_register(&fd_rm.miscdev);
}

static void __exit nura_fd_exit(void)
{
	misc_deregister(&fd_rm.miscdev);
}

module_init(nura_fd_init);
module_exit(nura_fd_exit);
