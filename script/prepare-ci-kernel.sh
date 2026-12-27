#!/usr/bin/env bash
# Git and compression versions can change archive bytes. Only accept a
# regenerated archive whose complete source tree matches the pinned commit.
set -euo pipefail
. "$(dirname "$0")/../config.sh"
[[ ${GITHUB_ACTIONS:-} == true ]] || nura_die "Only run in a disposable Actions checkout"
pkgdir="$PIN_PMAPORTS/device/downstream/$PKG_LINUX"
base="$PKG_LINUX-fork-v$PKGVER"
archive="$pkgdir/$base.tar.gz"
test "$(git -C "$PIN_LINUX_DIR" rev-parse HEAD)" = "$PIN_LINUX_COMMIT"
test "$(git -C "$PIN_PMAPORTS" rev-parse HEAD)" = "$PIN_PMAPORTS_COMMIT"
git -C "$pkgdir" diff --exit-code HEAD -- APKBUILD
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
git -C "$PIN_LINUX_DIR" archive --format=tar.gz --prefix="$base/" "$PIN_LINUX_COMMIT" > "$archive"
tar -xzf "$archive" -C "$work"
# Use a private index. Include ignored paths and compare names, file contents,
# executable bits and symlink targets. No changes to the checked-out sources.
export GIT_INDEX_FILE="$work/index"
git -C "$PIN_LINUX_DIR" --work-tree="$work/$base" -c core.filemode=true -c core.autocrlf=false add -f -A -- .
actual=$(git -C "$PIN_LINUX_DIR" write-tree)
expected=$(git -C "$PIN_LINUX_DIR" rev-parse "$PIN_LINUX_COMMIT^{tree}")
echo "Kernel tree: $actual (expected $expected)"
test "$actual" = "$expected"
# Change just the archive checksum in the disposable runner checkout.
# build-kernel.sh still checks the full list, including every patch and config.
python3 - "$pkgdir/APKBUILD" "$archive" <<'PY'
import hashlib, re, sys
from pathlib import Path
recipe, archive = map(Path, sys.argv[1:])
with archive.open("rb") as stream:
    digest = hashlib.file_digest(stream, "sha512").hexdigest()
text, count = re.subn(r"(?m)^[0-9a-f]{128}(?=  " + re.escape(archive.name) + r"$)", digest, recipe.read_text())
if count != 1:
    sys.exit("Expected exactly one kernel archive checksum")
print(f"{digest}  {archive.name}")
recipe.write_text(text)
PY
