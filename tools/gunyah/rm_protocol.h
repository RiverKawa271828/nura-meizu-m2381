/* SPDX-License-Identifier: GPL-2.0-only */
/* Little-endian m2381 only. Shared with the host-side fixture tests. */
#ifndef NURA_RM_PROTOCOL_H
#define NURA_RM_PROTOCOL_H

struct nura_table {
	u32 version, length, result, vmid;
	u64 cap[2];
	u32 irq[2][3];
};

static bool valid_table(const struct nura_table *t)
{
	int i;

	if (t->version != 1 || t->length != sizeof(*t) || t->result ||
	    t->vmid >= 0xffff || t->cap[0] == t->cap[1] ||
	    t->irq[0][1] == t->irq[1][1])
		return false;
	for (i = 0; i < 2; i++)
		if (!t->cap[i] || t->cap[i] == ~(u64)0 || t->irq[i][0] ||
		    t->irq[i][1] > 987 || t->irq[i][2] != 1)
			return false;
	return true;
}

/* Flyme gh_rm_drv: gh_rm_vm_get_status sends vmid plus 16 reserved bits. */
#define RM_ALLOC_VMID 0x56000001U
#define RM_DEALLOC_VMID 0x56000002U
#define RM_GET_STATUS 0x56000017U
#define RM_API 0x21
struct rm_header {
	u8 api, type;
	u16 seq;
	u32 id;
};

struct rm_request {
	struct rm_header hdr;
	u16 vmid, reserved;
};

struct rm_reply {
	struct rm_header hdr;
	u32 error;
	union {
		struct { u8 vm, os; u16 app; };
		struct { u16 vmid, reserved; };
	};
};

static inline int match_rpc(const struct rm_reply *r, size_t len, u16 seq, u32 id)
{
	if (len < sizeof(r->hdr) || len > 240 || r->hdr.api != RM_API)
		return -EPROTO;
	if ((r->hdr.type & 3) != 2 || r->hdr.seq != seq || r->hdr.id != id)
		return -EAGAIN;
	if (r->hdr.type != 2 || len < 12)
		return -EPROTO;
	if (r->error)
		return -EREMOTEIO;
	if (id == RM_DEALLOC_VMID)
		return len == 12 ? 0 : -EPROTO;
	return len == sizeof(*r) ? 0 : -EPROTO;
}
#endif
