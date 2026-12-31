#!/usr/bin/env bash
# Offline packaging fixture. No real phone images are needed.
set -euo pipefail
cd "$(dirname "$0")/../.."
root=$PWD
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cd "$w"
base=meizu20-nura-20270101-abcdef012345
uuid=$(cat /proc/sys/kernel/random/uuid)
mkdir -p root/usr/lib
for desktop in plasma-mobile phosh; do
    printf 'NURA_M2381=00000207\nDESKTOP=%s\n' "$desktop" > root/usr/lib/nura-release
    truncate -s 16M "$desktop"
    mkfs.ext4 -q -F -U "$uuid" -d root "$desktop"
done
truncate -s 100M esp
mformat -i esp -F ::
mmd -i esp ::/nura
printf 'default=0\n[0]\ncmdline=root=UUID=%s nura.boot=1 nura.entry=0 dtb=test\n[1]\ncmdline=\n' "$uuid" > boot.conf
mcopy -i esp boot.conf ::/nura/
gzip -1c esp > esp.gz
# Patch only the local fixture pin, leaving the production Mu check intact.
printf 'ANDROID!fixture' > mu
touch -d @0 mu
sed "s/^MU_SHA = .*/MU_SHA = '$(sha256sum mu | cut -d' ' -f1)'/" "$root/script/package-nura.py" > fixture.py
python3 fixture.py out "$base" mu esp.gz --plasma-mobile plasma-mobile --phosh phosh >/dev/null
test "$(find out -type f | wc -l)" = 5
for ui in plasma-mobile phosh; do
    unzip -p "out/$base.$ui.root.ext4.zst.zip" "$base.$ui.root.ext4.zst" | zstd -dq | cmp - "$ui"
done
unzip -p "out/$base.esp.img.zip" "$base.esp.img" | cmp - esp
unzip -p "out/$base.mu.img.zip" "$base.mu.img" | cmp - mu
if python3 fixture.py mixed "$base" mu esp.gz --phosh plasma-mobile 2>/dev/null; then exit 1; fi
test ! -e mixed
tune2fs -U random phosh >/dev/null
if python3 fixture.py wrong "$base" mu esp.gz --phosh phosh 2>/dev/null; then exit 1; fi
test ! -e wrong
echo 'Nura ZIP layout, round trip, desktop and UUID checks passed'
