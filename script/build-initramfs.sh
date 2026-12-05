#!/usr/bin/env bash
# build-initramfs.sh — rootfs chroot → 当轮 initramfs 管线化（P5，2026-12-06）
#
# 用法: build-initramfs.sh
# 背景: ESP 的 initramfs 原先从在机 /boot/initramfs 手工抽取（12-05/06 流），
#   依赖一台已对齐当轮内核的设备——CI/干净机复刻不了。本脚本把生成搬进构建
#   管线：rootfs chroot 里 apk add -u 当轮内核，然后 mkinitfs 重生成
#   /boot/initramfs，抽取到 artifacts/initramfs.img；build-esp.sh 缺省取它。
# 事实底（2026-12-06 实测）：在机侧 apk 触发器（postmarketos-mkinitfs，挂
#   /usr/share/kernel/*、/lib/modules/* 等）会在装内核时重生成 initramfs
#   （在机 12-06 02:39 mtime = r180 装包的活体证据）；但 pmbootstrap chroot
#   shell 路径里 apk add 触发器**不保证 fire**（首跑实测未 fire）⇒ 脚本以
#   手动 mkinitfs 兜底（幂等 + 输出确定性：与在机触发器产物逐字节同，sha
#   793efde8 双侧互证）。pmOS 2.x initramfs = 纯用户态（无内核模块打包），
#   但 init 脚本/钩子须随轮更新。
# 判据: chroot 内核包版本 == APKBUILD 版本；生成后 sha 有记录；产物含 busybox
#   + init（结构性抽查，verify.sh [6]）。
set -euo pipefail
. "$(dirname "$0")/../config.sh"
nura_precheck

# 快步脚本（apk add 十秒级）：--pipe 把单元 stdio 接回调用方（upgrade.sh 同款）
if [ -z "${NURA_INSIDE_UNIT:-}" ]; then
	echo "[i] 经 systemd-run 在宿主执行"
	setenv_args=(--setenv=NURA_INSIDE_UNIT=1)
	for v in NURA_WORK NURA_APK_DIR NURA_LINUX_DIR NURA_PMAPORTS_DIR NURA_PMB_WORK; do
		[ -n "${!v:-}" ] && setenv_args+=(--setenv="$v=${!v}")
	done
	exec systemd-run --user --pipe --collect --quiet \
		--unit="pmx-nura-$(basename "$0" .sh)-$(date +%H%M%S)" \
		"${setenv_args[@]}" \
		--working-directory="$NURA_ROOT" bash "$0" "$@"
fi

PKGDIR="$PIN_PMAPORTS/device/downstream/$PKG_LINUX"
PKGREL=$(grep -m1 '^pkgrel=' "$PKGDIR/APKBUILD" | cut -d= -f2)
APK="$APK_DIR/${PKG_LINUX}-${PKGVER}-r${PKGREL}.apk"
[ -e "$APK" ] || { echo "FATAL: apk 不存在: $APK（先 build-kernel.sh）" >&2; exit 1; }
DEVICE="${PKG_LINUX#linux-}"
CHROOT="$PMB_WORK/chroot_rootfs_$DEVICE"
[ -d "$CHROOT" ] || { echo "FATAL: rootfs chroot 不存在: $CHROOT（先跑 build-rootfs.sh）" >&2; exit 1; }
INITRAMFS_IN="$CHROOT/boot/initramfs"
OUT="$NURA_ROOT/artifacts/initramfs.img"
mkdir -p "$NURA_ROOT/artifacts"

PRE_SHA=""
[ -e "$INITRAMFS_IN" ] && PRE_SHA=$(sha256sum "$INITRAMFS_IN" | cut -d' ' -f1)

echo "[1/3] chroot 内核 apk 对齐（r${PKGREL}）→ mkinitfs 重生成 /boot/initramfs"
# ⚠ 必须带 -u：apk add 对「已安装同名包」默认不升版本（首跑实测：chroot 停在
#   r138 不动）；-u = 按仓索引重解析到最新（本地仓索引由 build-kernel 更新）。
"$PIN_PMB_WRAPPER" chroot --rootfs -- apk add -u "$PKG_LINUX"

POST_SHA=$(sha256sum "$INITRAMFS_IN" 2>/dev/null | cut -d' ' -f1 || true)
[ -n "$POST_SHA" ] || { echo "FATAL: chroot /boot/initramfs 不存在（装包把文件丢了？）" >&2; exit 1; }
if [ "$POST_SHA" = "$PRE_SHA" ]; then
	# chroot 里 apk 触发器不保证 fire（重跑/装包场景实测均未 fire）→ 手动
	# mkinitfs 兜底（幂等 + 确定性；pmbootstrap install 同款裸调用）。输出仍同
	# sha = 本就是当轮产物，不算错。
	echo "[i] sha 未变（chroot 内触发器未 fire，常态）→ 手动 mkinitfs"
	"$PIN_PMB_WRAPPER" chroot --rootfs -- mkinitfs
	POST_SHA=$(sha256sum "$INITRAMFS_IN" | cut -d' ' -f1)
fi

echo "[2/3] 一致性抽查"
INSTALLED_V=$(awk -v p="$PKG_LINUX" '$0=="P:"p{f=1;next} /^$/{f=0} f&&/^V:/{print $0; exit}' \
	"$CHROOT/lib/apk/db/installed" | cut -d: -f2)
[ "$INSTALLED_V" = "$PKGVER-r$PKGREL" ] \
	|| { echo "FATAL: chroot 内核包版本不符: ${INSTALLED_V:-<无>} ≠ $PKGVER-r$PKGREL" >&2; exit 1; }
echo "  ✓ chroot 内核包 = $INSTALLED_V"

echo "[3/3] 抽取 → $OUT"
cp "$INITRAMFS_IN" "$OUT"
OUT_SHA=$(sha256sum "$OUT" | cut -d' ' -f1)
echo "[✓] 产物: $OUT"
echo "    sha256: ${OUT_SHA:0:8}…（chroot 内 ${POST_SHA:0:8}…，此前 ${PRE_SHA:-<无>}）"
echo "    后续: script/build-esp.sh（缺省自动取本产物）"
