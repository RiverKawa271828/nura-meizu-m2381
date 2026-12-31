#!/usr/bin/env bash
# build-rootfs.sh — pmbootstrap install → userdata rootfs 镜像
#
# 用法: build-rootfs.sh
#   NURA_UI=phosh   可选桌面环境（默认 plasma-mobile；phosh=pmOS 官方包集，
#                   2026-10-09 构建上机验证；换 UI 构建前脚本会要求 chroot 已
#                   zap——见下方检查）
#   NURA_NO_RELEASE=1  跳过 Release 件固化（本地实验件）
#
# 产物 = .pmbootstrap/chroot_native/home/pmos/rootfs/meizu-meizu20.img
#        非 plasma UI 另存 artifacts/meizu-meizu20-<ui>-local.img（本地刷写件）
set -euo pipefail
. "$(dirname "$0")/../config.sh"
nura_precheck
NURA_UI="${NURA_UI:-plasma-mobile}"

if [ -z "${NURA_INSIDE_UNIT:-}" ]; then
	echo "[i] 经 systemd-run 在宿主执行（ui=$NURA_UI）"
	export NURA_INSIDE_UNIT=1
	exec systemd-run --user --collect --quiet \
		--unit="pmx-nura-$(basename "$0" .sh)-$(date +%H%M%S)" \
		--setenv=NURA_INSIDE_UNIT=1 --setenv=NURA_WORK="$NURA_WORK" \
		--setenv=NURA_NO_RELEASE="${NURA_NO_RELEASE:-}" \
		--setenv=NURA_UI="$NURA_UI" \
		--working-directory="$NURA_ROOT" bash "$0" "$@"
fi

# ⚠ 换 UI 必须先 zap：rootfs chroot 复用会保留旧 UI 的 world（2026-10-09 实锤：
#   phosh 构建混入整套 plasma）。本地包仓（packages/，含 base-ui-gnome 等本地
#   构建件）不在 zap 范围，无需重建。
CHROOT="$PMB_WORK/chroot_rootfs_meizu-meizu20"
if [ -e "$CHROOT/etc/apk/world" ] && ! grep -q "^postmarketos-ui-$NURA_UI$" "$CHROOT/etc/apk/world" 2>/dev/null; then
	nura_die "rootfs chroot 的 world 与 NURA_UI=$NURA_UI 不符（残留旧 UI）。先跑: $PIN_PMB_WRAPPER zap"
fi

echo "[i] pmbootstrap install（ui=$NURA_UI / 密码 1234；~10-20 分钟）"
# ⚠ --single-partition 是铁律（experiment-log「pmOS 系统首次上机」）：默认 split 布局
# 产出 GPT 分区镜像 + fstab 假 /boot 条目；本机无 initramfs、内核 root=/dev/sda22
# 直挂 userdata 整块，GPT 镜像必挂载失败（kernel panic 停 Mu 画面）。
# 2026-10-07 实锤：Release r66 rootfs 漏此参数上机暴雷，本行即为修复。
"$PIN_PMB_WRAPPER" install --password 1234 --single-partition

OUT="$PMB_WORK/chroot_native/home/pmos/rootfs/meizu-meizu20.img"
[ -e "$OUT" ] || nura_die "找不到 rootfs 产物: $OUT"
"$NURA_ROOT/script/check-rootfs-services.sh" "$OUT"
# Use installed versions from this image, independent of stale APKs in the cache.
DB=$(mktemp)
trap 'rm -f "$DB"' EXIT
debugfs -R "cat /lib/apk/db/installed" "$OUT" 2>/dev/null > "$DB"
REL_TAG=$(python3 - "$DB" "$PIN_PMAPORTS" "$NURA_UI" <<'PYEOF'
from pathlib import Path
import re, sys
db = Path(sys.argv[1]).read_text()
packages = dict(re.findall(r"^P:([^\n]+)\nV:([^\n]+)", db, re.M))
ui = sys.argv[3]
if ui in ("plasma-mobile", "phosh"):
    installed = {"plasma-mobile", "phosh"}.intersection(packages)
    if installed != {ui} or f"postmarketos-ui-{ui}" not in packages:
        sys.exit(f"Expected only {ui}, found {sorted(installed)}. Check UI packages and zap.")
expected = {
    "iio-sensor-proxy": "3.9-r8",
    "hexagonrpcd": "0.4.0-r8",
    "libcamera": "999990.8.0_git20261118-r27",
    "libcamera-ipa": "999990.8.0_git20261118-r27",
    "meizu20-tools": "0.2.0-r61",
    "libfprint": "1.94.9-r111",
    "81voltd": "1.2.0-r2",
    "callaudiod": "0.1.99-r2",
    "modemmanager": "1.25.95_git20261130-r8",
}
for name in ("linux-meizu-meizu20", "device-meizu-meizu20", "firmware-meizu-meizu20"):
    recipe = (Path(sys.argv[2]) / "device/downstream" / name / "APKBUILD").read_text()
    version = re.search(r"^pkgver=([0-9.]+)$", recipe, re.M)[1]
    revision = re.search(r"^pkgrel=([0-9]+)$", recipe, re.M)[1]
    expected[name] = f"{version}-r{revision}"
if "plasma-mobile" in packages:
    expected["neardevil"] = "0_git20261227-r0"
    expected["gst-iris-meizu20"] = "1.28.10-r0"
for name, version in expected.items():
    if packages.get(name) != version:
        sys.exit(f"{name}: {packages.get(name)} != {version}")
for name in ("fprintd", "fprintd-systemd", "81voltd-systemd", "qbootctl-systemd"):
    if name not in packages:
        sys.exit(f"Missing {name}")
print(expected["linux-meizu-meizu20"].split("-")[-1])
PYEOF
)
echo "[✓] 镜像内包版本通过 $REL_TAG"
# An image with gst-plugins-good must also include the Iris replacement.
debugfs -R "cat /lib/apk/db/installed" "$OUT" 2>/dev/null | awk '
	/^P:gst-plugins-good$/ { good=1 }
	/^P:gst-iris-meizu20$/ { getline; iris=($0 == "V:1.28.10-r0") }
	END { exit (!NR || (good && !iris)) }
' || nura_die "无法核验镜像内 Iris 视频插件或版本不符"
echo "[✓] 产物: $OUT"
echo "    刷写: fastboot flash userdata $OUT（⚠ 全量重刷 = 机上手工补装件清零，"
echo "          四件套/rmtfs drop-in/uim 补丁/discover-backend 重装清单见指纹表）"

# ---- 本地刷写件（裸镜像另存带 UI 后缀一份，便于免解压直刷；多 UI 并存不混）----
LOCAL_IMG="$NURA_ROOT/artifacts/meizu-meizu20-$NURA_UI-local.img"
cp "$OUT" "$LOCAL_IMG"
echo "[✓] 本地刷写件: $LOCAL_IMG（$(du -h "$LOCAL_IMG" | cut -f1)）"

# ---- Release 件固化：gz（<2GiB = GitHub Release 单件上限）+ SHA256SUMS 行刷新 ----
# 2026-10-12 用户拍板「以后专注 phosh」：固化条件改为 NURA_NO_RELEASE 开关（UI 无关，
# phosh 默认进发布面；原「非 plasma 自动跳过」逻辑作废）。NURA_NO_RELEASE=1 跳过。
if [ -n "${NURA_NO_RELEASE:-}" ]; then
	echo "[i] NURA_NO_RELEASE=1：跳过 Release 件固化（仅本地产物 $OUT）"
	exit 0
fi
REL_DIR="$NURA_ROOT/artifacts"
OUT_GZ="$REL_DIR/meizu-meizu20-$REL_TAG-$NURA_UI.img.gz"   # r86 起件名带 UI 后缀（r84 及以前无后缀）
gzip -c "$OUT" > "$OUT_GZ"
SZ="$(stat -c%s "$OUT_GZ")"
[ "$SZ" -lt 2147483648 ] || nura_die "$OUT_GZ = $SZ 字节 ≥ 2GiB（GitHub Release 单件上限，需 sparse/分卷再议）"
SUMS="$REL_DIR/SHA256SUMS"
touch "$SUMS"
grep -vF "  $(basename "$OUT_GZ")" "$SUMS" > "$SUMS.tmp" || true
( cd "$REL_DIR" && sha256sum "$(basename "$OUT_GZ")" ) >> "$SUMS.tmp"
mv "$SUMS.tmp" "$SUMS"
echo "[✓] Release 件: $OUT_GZ（$(du -h "$OUT_GZ" | cut -f1)）+ SHA256SUMS 已刷新"
