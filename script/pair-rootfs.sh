#!/usr/bin/env bash
# Build and verify the ESP for one uncompressed, single-partition rootfs.
set -euo pipefail
. "$(dirname "$0")/../config.sh"
: "${1:?usage: pair-rootfs.sh ROOTFS.img MU.img ESP_NUMBER}"
: "${2:?missing Mu image or readback}"
: "${3:?missing ESP number}"
[[ $3 =~ ^[0-9]+$ ]] || nura_die "ESP number must be numeric"
export NURA_ROOTFS_IMG="$1" NURA_MU_READBACK="$2"
export NURA_CANDIDATE_ESP="$NURA_ROOT/artifacts/esp-recovery-v$3.img.gz"
[ ! -e "$NURA_CANDIDATE_ESP" ] || nura_die "ESP already exists: $NURA_CANDIDATE_ESP"
uuid=$(blkid -p -s UUID -o value "$1")
[ -n "$uuid" ] || nura_die "No UUID in $1"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
debugfs -R "dump /boot/initramfs $work/initramfs" "$1"
[ -s "$work/initramfs" ] || nura_die "Missing initramfs"
"$NURA_ROOT/script/build-esp.sh" "$3" --root "UUID=$uuid" --initramfs "$work/initramfs"
"$NURA_ROOT/script/verify.sh"
