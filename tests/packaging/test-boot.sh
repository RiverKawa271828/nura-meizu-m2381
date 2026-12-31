#!/bin/bash
# Offline source and image regression checks. No mounts or device commands.
set -euo pipefail
cd "${PIN_PMAPORTS:?}/device/downstream/device-meizu-meizu20"
preset=80-device-meizu-meizu20.preset
grep -Fx 'enable qbootctl.service' "$preset" >/dev/null
grep -Fx 'Wants=meizu-sensors-barrier.service' meizu-sensors-ordering.conf >/dev/null
grep -Fx 'CONFIG_I2C_QCOM_GENI=y' ../linux-meizu-meizu20/config-meizu-meizu20.aarch64 >/dev/null
grep -Fx 'CONFIG_BTRFS_FS=m' ../linux-meizu-meizu20/config-meizu-meizu20.aarch64 >/dev/null
if grep -En 'drivers_autoprobe|/drivers_probe|/drivers/[^/]+/(un)?bind|qbootctl -m|systemctl unmask|nc .* -e /bin/sh' ./*.sh ./*.service; then
	exit 1
fi
for f in devshell qbootctl-meizu meizu-noswr meizu-retimer meizu-power-config cell-mm-rescue; do
	[[ ! -e $f.service ]]
	! grep -Fx "enable $f.service" "$preset" >/dev/null || exit 1
done
work=$(mktemp -d)
trap 'rm -r -- "$work"' EXIT
vendor="$work/root/usr/lib/systemd/system"
wants=/etc/systemd/system/multi-user.target.wants
mkdir -p "$vendor" "$work/root$wants"
touch "$vendor/qbootctl.service" "$vendor/meizu-wowlan@.service"
truncate -s 16M "$work/test.img"
mkfs.ext4 -q -d "$work/root" "$work/test.img"
check="$NURA_ROOT/script/check-rootfs-services.sh"
"$check" "$work/test.img"
debugfs -w -R "symlink $wants/devshell.service /usr/lib/systemd/system/devshell.service" "$work/test.img" 2>/dev/null
if "$check" "$work/test.img" 2>"$work/err"; then exit 1; fi
grep -F 'devshell.service' "$work/err" >/dev/null
echo 'Boot and image checks passed'
