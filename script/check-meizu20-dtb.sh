#!/usr/bin/env bash
# Only check the external Linux tree. The Mu rescue DTB has its own pin.
set -euo pipefail
dtb=${1:?main DTB}
expect() {
	local actual
	actual=$(fdtget "$dtb" "$1" "$2")
	[[ -n $actual && $actual == "$3" ]] || {
		echo "$1 $2: expected $3, got $actual" >&2
		exit 1
	}
}
expect /soc@0/geniqup@8c0000/i2c@880000 status disabled
for bus in 8c0000/i2c@888000 9c0000/i2c@{988000,98c000,994000} ac0000/i2c@{a80000,a90000}; do
	expect "/soc@0/geniqup@$bus" status okay
done
rsc=/soc@0/rsc@17a00000
qfs="$rsc/regulators-qfs4008-trial"
expect /qfs4008-trial fp-supply "$(fdtget "$dtb" "$qfs/ldo4" phandle)"
expect "$qfs" vdd-l1-l4-l10-supply "$(fdtget "$dtb" "$rsc/regulators-0/bob2" phandle)"
expect /soc@0/phy@1d80000 vdda-qref-supply "$(fdtget "$dtb" "$rsc/regulators-3/ldo1" phandle)"
echo "GENI, QFS and UFS QREF references OK"
