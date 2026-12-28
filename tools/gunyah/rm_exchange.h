/* SPDX-License-Identifier: GPL-2.0-only */
/* Synchronous, single-owner diagnostic. The host tests substitute the HVC and clock. */
#ifndef NURA_RM_EXCHANGE_H
#define NURA_RM_EXCHANGE_H

static int exchange(const struct nura_table *t, u32 id, u16 seq, u16 vmid,
		    struct rm_reply *out)
{
	struct rm_request req = { .hdr = { RM_API, 1, seq, id }, .vmid = vmid };
	union {
		struct rm_reply reply;
		u8 data[240];
	} rx = {};
	ktime_t deadline;
	u64 size;
	long status;
	int rc, n, window;
	bool mutating = id != RM_GET_STATUS;

#ifndef NURA_RM_HOST_TEST
	if (mutating)
		return -EOPNOTSUPP;
#endif

	/* Only FULL guarantees the message was not queued. Never resend after
	 * successful TX, including when a response is delayed or malformed.
	 */
	for (n = 0; n < 20; n++) {
		status = legacy_call(0x601b, t->cap[0], sizeof(req), (u64)&req, 1, NULL);
		if (status != 61 || id != RM_DEALLOC_VMID)
			break;
		usleep_range(2000, 3000);
	}
	if (status) {
		pr_warn("RPC %#x TX error %ld\n", id, status);
		return -EIO;
	}

	/* For VMID operations wait up to another 5 s for the same transaction.
	 * Continue past unrelated notifications and malformed packets; do not
	 * infer ownership from them. Both time and total work are bounded.
	 */
	for (window = 0; window < (mutating ? 2 : 1); window++) {
		deadline = ktime_add_ms(ktime_get(), window ? 5000 : 500);
		for (n = 0; n < (window ? 2560 : 256) && ktime_before(ktime_get(), deadline); n++) {
			status = legacy_call(0x601c, t->cap[1], (u64)&rx, sizeof(rx), 0, &size);
			if (status == 60) {
				usleep_range(2000, 3000);
				continue;
			}
			if (status) {
				pr_warn("RPC %#x RX error %ld\n", id, status);
				return -EIO;
			}
			rc = match_rpc(&rx.reply, size, seq, id);
			if (rc == -EAGAIN || (mutating && rc == -EPROTO))
				continue;
			if (rc == -EREMOTEIO)
				pr_info("matched RPC %#x, RM error %#x\n", id, rx.reply.error);
			if (!rc)
				*out = rx.reply;
			return rc;
		}
	}
	return -ETIMEDOUT;
}

/* The tested firmware rejected DEALLOCATE. Keep the mutating path
 * available only to the host fixture, with no module entry point.
 */
#ifdef NURA_RM_HOST_TEST
static int cycle_vmid(const struct nura_table *t, u16 seq)
{
	struct rm_reply r = {};
	u16 guest;
	int rc;

	rc = exchange(t, RM_ALLOC_VMID, seq, 0, &r);
	if (rc) {
		if (rc != -EREMOTEIO)
			pr_warn("allocation unconfirmed; do not repeat\n");
		return rc;
	}
	guest = r.vmid;
	if (!guest || guest == 0xffff || guest == t->vmid) {
		pr_warn("invalid dynamic VMID; no safe release target\n");
		return -EPROTO;
	}
	pr_info("matched ALLOC_VMID, distinct dynamic ID\n");
	rc = exchange(t, RM_DEALLOC_VMID, (u16)(seq + 1), guest, &r);
	if (rc)
		pr_warn("release unconfirmed; do not repeat\n");
	else
		pr_info("matched DEALLOC_VMID, release confirmed\n");
	return rc;
}
#endif
#endif
