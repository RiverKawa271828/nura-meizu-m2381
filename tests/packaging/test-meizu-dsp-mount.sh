#!/bin/sh
# Simulate partition events and qbootctl. Never touch the host's block devices.
set -eu
script=${1:-"${PIN_PMAPORTS:?}/device/downstream/device-meizu-meizu20/meizu-dsp-mount.sh"}
sh -n "$script"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/parts" "$work/dsp/adsp"
touch "$work/parts/dsp_a" "$work/parts/dsp_b"
sed -e "s|/dev/disk/by-partlabel|$work/parts|g" -e "s|/mnt/dsp|$work/dsp|g" \
    -e 's/test -b /test -f /' "$script" > "$work/run"
qbootctl() {
    case "$1" in
        -c) [ "$current" != missing ] || return 1; echo "Current slot: $current" ;;
        -a) echo "Active slot: $active" ;;
        *) return 1 ;;
    esac
}
udevadm() {
    [ "$1 $2" = "wait --timeout=10" ] || return 1
    case "$3" in
        "$work/parts/boot_a") [ "$4" = "$work/parts/boot_b" ] ;;
        "$work/parts/dsp_"?) echo "$3" >>"$work/requests"; [ "$ready" = yes ] ;;
        *) return 1 ;;
    esac
}
mountpoint() { [ -f "$work/mounted" ]; }
mount() {
    [ "$1 $2 $3 $4" = "-t ext4 -o ro" ] && [ "$6" = "$work/dsp" ] || return 1
    echo "$5" >"$work/mounted"
}
findmnt() {
    case "$*" in
        *"-o SOURCE") cat "$work/mounted" ;;
        *"-t ext4 -O ro") [ "$readonly" = yes ] ;;
        *) return 1 ;;
    esac
}
run() { (set -e; . "$work/run"); }
reject() {
    # Calling run in an if condition would suppress errexit in the sourced script.
    set +e
    run >/dev/null 2>&1
    rc=$?
    set -e
    test "$rc" -ne 0
}
current=a active=_b ready=yes readonly=yes
run
test "$(cat "$work/mounted")" = "$work/parts/dsp_a"
run
readonly=no
reject
readonly=yes
current=b
reject
unlink "$work/mounted"
current=missing
run
test "$(cat "$work/mounted")" = "$work/parts/dsp_b"
unlink "$work/mounted"
current=unknown
reject
current=_a ready=no
: > "$work/requests"
reject
test "$(cat "$work/requests")" = "$work/parts/dsp_a"
test ! -e "$work/mounted"
echo "DSP slot and read-only mount checks passed"
