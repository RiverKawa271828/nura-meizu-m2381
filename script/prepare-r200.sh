#!/usr/bin/env bash
# Unpack only the pinned build inputs. Never import a device filesystem.
set -euo pipefail
. "$(dirname "$0")/../config.sh"
: "${1:?usage: prepare-r200.sh r200-inputs.tar.gz}"
[[ $(sha256sum "$1" | cut -d' ' -f1) == 66111a2b484d4d9807f82102977183daa0041f060d9df204bb30ebc774fbe0cb ]] || nura_die "r200 input archive mismatch"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
tar --no-same-owner -xzf "$1" -C "$work"
(cd "$work" && sha256sum -c "$NURA_ROOT/script/r200-inputs.sha256")
device="$PIN_PMAPORTS/device/downstream/$PKG_DEVICE"
mkdir -p "$NURA_ROOT/artifacts" "$PMB_WORK/cache_distfiles"
for f in "$work"/device/* "$work"/distfiles/* "$work"/*.img; do
	case "$f" in
		*/device/*) dir=$device ;;
		*/distfiles/*) dir=$PMB_WORK/cache_distfiles ;;
		*) dir=$NURA_ROOT/artifacts ;;
	esac
	out=$dir/${f##*/}
	if [[ -e $out ]]; then
		cmp "$f" "$out"
	else
		cp -p "$f" "$out"
	fi
done
