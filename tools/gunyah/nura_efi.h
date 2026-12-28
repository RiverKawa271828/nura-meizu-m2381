/* SPDX-License-Identifier: GPL-2.0-only */
#ifndef NURA_GUNYAH_EFI_H
#define NURA_GUNYAH_EFI_H
#include <linux/efi.h>
#include <linux/io.h>
#include <linux/of.h>
#include "rm_protocol.h"

static_assert(sizeof(struct nura_table) == 56);
static_assert(sizeof(struct rm_request) == 12);
static_assert(sizeof(struct rm_reply) == 16);

static const efi_guid_t nura_guid =
	EFI_GUID(0x776f494a, 0x7c1f, 0x4437, 0xa3, 0x82, 0xbc, 0xa0, 0xb5, 0x30, 0x3d, 0x10);

/* Like efi-init.c, translate the system table's remapped tables pointer.
 * Only follow aligned, bounded references within runtime data descriptors.
 */
static void *map_runtime(u64 addr, size_t len, bool translated)
{
	efi_memory_desc_t *md;

	if (!addr || !IS_ALIGNED(addr, 8) || !len)
		return NULL;
	for_each_efi_memory_desc(md) {
		u64 base, size;

		if (md->type != EFI_RUNTIME_SERVICES_DATA ||
		    !(md->attribute & EFI_MEMORY_RUNTIME) ||
		    !(md->attribute & EFI_MEMORY_WB))
			continue;
		base = translated && md->virt_addr ? md->virt_addr : md->phys_addr;
		size = md->num_pages << EFI_PAGE_SHIFT;
		if (addr >= base && len <= size && addr - base <= size - len)
			return memremap(md->phys_addr + (addr - base), len, MEMREMAP_WB);
	}
	return NULL;
}

static int get_table(struct nura_table *out)
{
	const efi_system_table_t *st;
	const efi_config_table_64_t *cfg;
	const struct nura_table *p;
	u64 addr, array, target = 0;
	unsigned long i, count;

	if (!efi_enabled(EFI_MEMMAP) || !efi_enabled(EFI_64BIT) ||
	    of_property_read_u64(of_chosen, "linux,uefi-system-table", &addr))
		return -ENODEV;
	st = map_runtime(addr, sizeof(*st), false);
	if (!st)
		return -EFAULT;
	count = st->nr_tables;
	array = st->tables;
	if (st->hdr.signature != EFI_SYSTEM_TABLE_SIGNATURE || !count || count > 256)
		count = 0;
	memunmap((void *)st);
	if (!count)
		return -EBADMSG;
	cfg = map_runtime(array, count * sizeof(*cfg), true);
	if (!cfg)
		return -ENXIO;
	for (i = 0; i < count; i++) {
		if (efi_guidcmp(cfg[i].guid, nura_guid))
			continue;
		if (target || !cfg[i].table) {
			memunmap((void *)cfg);
			return -EBADMSG;
		}
		target = cfg[i].table;
	}
	memunmap((void *)cfg);
	if (!target)
		return -ENOENT;
	p = map_runtime(target, sizeof(*p), false);
	if (!p)
		return -ERANGE;
	memcpy(out, p, sizeof(*out));
	memunmap((void *)p);
	return valid_table(out) ? 0 : -EINVAL;
}

#endif
