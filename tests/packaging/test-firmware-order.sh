#!/usr/bin/env bash
# Drive the real wrapper with an isolated mock pmbootstrap and package index.
set -euo pipefail
cd "$(dirname "$0")/../.."
export NURA_WORK="${NURA_WORK:-$(dirname "$PWD")}"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export NURA_INSIDE_UNIT=1 NURA_PMB_WRAPPER="$work/pmb" NURA_APK_DIR="$work/repo"
export NURA_PMAPORTS_DIR="$work/aports"
mkdir -p "$NURA_APK_DIR" "$NURA_PMAPORTS_DIR"/device/downstream/{device,firmware}-meizu-meizu20
echo pkgrel=125 > "$NURA_PMAPORTS_DIR/device/downstream/device-meizu-meizu20/APKBUILD"
printf 'pkgver=1\npkgrel=6\n' > "$NURA_PMAPORTS_DIR/device/downstream/firmware-meizu-meizu20/APKBUILD"
# Other prebuilds are irrelevant to the firmware ordering check.
awk '/^targets=\(/{active=1;next} /^\)/{active=0} active {print $1}' script/build-device.sh |
    while read -r apk; do echo cached > "$NURA_APK_DIR/$apk.apk"; done
touch "$NURA_APK_DIR/hexagonrpcd-cached.apk" "$NURA_APK_DIR/iio-sensor-proxy-3.9-r8.apk"
cat > "$NURA_PMB_WRAPPER" <<'MOCK'
#!/usr/bin/env bash
set -eu
cd "$NURA_APK_DIR"
case "$*" in
    checksum*) ;;
    "build --arch aarch64 firmware-meizu-meizu20 --force")
        echo firmware >> order
        echo package > firmware-meizu-meizu20-1-r6.apk
        if [[ $scenario == empty ]]; then : > firmware-meizu-meizu20-1-r6.apk; fi
        rev=6
        if [[ $scenario == stale ]]; then rev=5; fi
        printf 'P:firmware-meizu-meizu20\nV:1-r%s\nA:aarch64\n\nP:other\nV:1-r6\n' "$rev" > APKINDEX
        tar -czf APKINDEX.tar.gz APKINDEX ;;
    "build device-meizu-meizu20 --force") echo device >> order ;;
    *) echo "Unexpected pmbootstrap call: $*" >&2; exit 1 ;;
esac
MOCK
chmod +x "$NURA_PMB_WRAPPER"
for scenario in clean stale empty; do
    export scenario
    : > "$NURA_APK_DIR/order"
    if bash script/build-device.sh > "$work/log" 2>&1; then
        [[ $scenario == clean && $(cat "$NURA_APK_DIR/order") == $'firmware\ndevice' ]]
    else
        [[ $scenario != clean && $(cat "$NURA_APK_DIR/order") == firmware ]] || { cat "$work/log"; exit 1; }
        grep -F 'FATAL:' "$work/log" >/dev/null
    fi
done
echo 'Firmware order, stale index and empty APK checks passed'
