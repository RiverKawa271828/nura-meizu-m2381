#!/usr/bin/env bash
# Materialize the pinned upstream files in a new build directory, never in Linux.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
patchfile=$(realpath "${1:?pass gunyah-host-vm-manager.patch and a new directory}")
out=${2:?missing output directory}
echo "eac355b714c94bf918416ebb1c6d278521842b28c4968c7379f878e97872c3f4  $patchfile" | sha256sum -c -
mkdir "$out"
cd "$out"
git apply --no-index --include='drivers/virt/gunyah/*' \
    --include='arch/arm64/include/asm/gunyah.h' --include='include/*' "$patchfile"
git apply --no-index "$here/fd-only.patch"
cp "$here"/{Kbuild,fd_adapter.h} "$here"/../{nura_efi.h,rm_protocol.h} .
