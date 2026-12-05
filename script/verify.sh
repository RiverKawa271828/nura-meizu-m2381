#!/usr/bin/env bash
# verify.sh — 交付链对拍全家桶（只读，零风险，随时可跑）
#
# 用法: verify.sh
# 检查项:
#   1. apk 内 DTB ↔ Mu FdtBlob sha256 同源（（四十九）头号坑）
#   2. tarball 内 DTS 零 -inf 残留 + 关键新串在位
#   3. apk 内 zram.ko/zsmalloc.ko 在列（zram 销账）
#   4. ESP 内 BOOTAA64.EFI ↔ apk vmlinuz-efi sha 一致
#   5. 打印期望 uname（#N=pkgrel+1 定律）
set -euo pipefail
. "$(dirname "$0")/../config.sh"

PKGDIR="$PIN_PMAPORTS/device/downstream/$PKG_LINUX"
PKGREL=$(grep -m1 '^pkgrel=' "$PKGDIR/APKBUILD" | cut -d= -f2)
APK="$APK_DIR/${PKG_LINUX}-${PKGVER}-r${PKGREL}.apk"
FDTBLOB="$PIN_MU_DIR/Platforms/Meizu/m2381Pkg/FdtBlob/sm8550-meizu-20.dtb"
WORK=$(mktemp -d); trap 'rm -rf "$WORK"' EXIT
FAIL=0

chk() { # chk <名> <ok与否 0/1> <详情>
	if [ "$2" = 0 ]; then echo "  ✓ $1"; else echo "  ✗ $1 —— $3"; FAIL=1; fi
}

echo "== verify @ $(date '+%F %T')  pkgrel=$PKGREL =="

echo "[1] apk ↔ Mu FdtBlob 同源"
if [ -e "$APK" ]; then
	tar -xzf "$APK" -C "$WORK" boot/dtbs/qcom/sm8550-meizu-20.dtb 2>/dev/null
	A=$(sha256sum "$WORK/boot/dtbs/qcom/sm8550-meizu-20.dtb" | cut -d' ' -f1)
	B=$(sha256sum "$FDTBLOB" | cut -d' ' -f1)
	[ "$A" = "$B" ] && echo "  ✓ dtb 同源 ${A:0:8}" || { echo "  ✗ dtb 不同源 apk=${A:0:8} mu=${B:0:8} —— 跑 build-mu.sh 同步"; FAIL=1; }
else
	echo "  ⚠ apk r${PKGREL} 不存在（跳过 1/2/3）"
fi

echo "[2] tarball DTS 残留扫描"
TB="$PKGDIR/${PKG_LINUX}-fork-v${PKGVER}.tar.gz"
if [ -e "$TB" ]; then
	INF=$(tar -xzOf "$TB" "${PKG_LINUX}-fork-v${PKGVER}/arch/arm64/boot/dts/qcom/sm8550-meizu-20.dts" | grep -cE "MEIZU20Inf|meizu-20-inf" || true)
	chk "DTS 零 -inf 残留" $([ "$INF" = 0 ]; echo $?)
	NEW=$(tar -xzOf "$TB" "${PKG_LINUX}-fork-v${PKGVER}/arch/arm64/boot/dts/qcom/sm8550-meizu-20.dts" | grep -c 'model = "MEIZU20"' || true)
	chk "model=MEIZU20 在位" $([ "$NEW" -ge 1 ]; echo $?)
	tar -xzOf "$TB" "${PKG_LINUX}-fork-v${PKGVER}/Documentation/devicetree/bindings/sound/qcom,sm8250.yaml" | grep -q "meizu,meizu-20-sndcard" \
		&& echo "  ✓ binding yaml 新名" || { echo "  ✗ binding yaml 未同步"; FAIL=1; }
else
	echo "  ⚠ tarball 不存在（跳过）"
fi

echo "[3] apk 内容抽查"
if [ -e "$APK" ]; then
	LIST=$(tar -tzf "$APK" 2>/dev/null || true)
	echo "$LIST" | grep "zram.ko" >/dev/null && echo "  ✓ zram.ko 在列" || { echo "  ✗ zram.ko 缺失"; FAIL=1; }
	echo "$LIST" | grep "zsmalloc.ko" >/dev/null && echo "  ✓ zsmalloc.ko 在列" || { echo "  ✗ zsmalloc.ko 缺失"; FAIL=1; }
	echo "$LIST" | grep "uinput.ko" >/dev/null && echo "  ✓ uinput.ko 在列（r78 起，Steam Input 主诉求）" || { echo "  ✗ uinput.ko 缺失"; FAIL=1; }
	echo "$LIST" | grep "uhid.ko" >/dev/null && echo "  ✓ uhid.ko 在列（r80 起，BLE HID/HOG）" || { echo "  ✗ uhid.ko 缺失"; FAIL=1; }
	echo "$LIST" | grep "boot/vmlinuz-efi" >/dev/null && echo "  ✓ vmlinuz-efi 在列" || { echo "  ✗ vmlinuz-efi 缺失"; FAIL=1; }
fi

echo "[4] ESP ↔ apk vmlinuz 同源（如 ESP 存在）"
ESP="$REL_ESP_IMG"
# 钉子件缺席时回落 artifacts 最新 ESP（CI 新 clone 无历史 gz / 钉子定版滞后一版时，
# 刚构建的当轮 ESP 就在 artifacts 里——勿静默跳过这条对拍）
if [ ! -e "$ESP" ]; then
	NEWEST=$(ls -t "$NURA_ROOT"/artifacts/esp-recovery-v*.img* 2>/dev/null | head -1)
	[ -n "$NEWEST" ] && { ESP="$NEWEST"; echo "    (i) 钉子 ESP 不在，回落当轮 $NEWEST"; }
fi
case "$ESP" in
	*.gz) gunzip -c "$ESP" > "$WORK/esp.img" && ESP="$WORK/esp.img" ;;
esac
if [ -e "$ESP" ] && [ -e "$APK" ]; then
	tar -xzf "$APK" -C "$WORK" boot/vmlinuz-efi 2>/dev/null || true
	if [ -e "$WORK/boot/vmlinuz-efi" ]; then
		mcopy -i "$ESP" ::/EFI/BOOT/BOOTAA64.EFI "$WORK/BOOTAA64.EFI" 2>/dev/null
		K=$(sha256sum "$WORK/boot/vmlinuz-efi" | cut -d' ' -f1)
		E=$(sha256sum "$WORK/BOOTAA64.EFI" | cut -d' ' -f1)
		[ "$K" = "$E" ] && echo "  ✓ ESP 内核 = apk vmlinuz-efi (${K:0:8})" || { echo "  ✗ ESP 与 apk 不同源（ESP 旧了？重跑 build-esp.sh）"; FAIL=1; }
	fi
else
	echo "  ⚠ ESP 或 apk 缺席（跳过）"
fi

echo "[5] 期望 uname: $(grep -m1 '^pkgver=' "$PKGDIR/APKBUILD" | cut -d= -f2)-r${PKGREL} → #$((${PKGREL} + 1))"
echo "    （上机后 uname -v 应含 -meizu-meizu20 且 #N = pkgrel+1）"

echo "[6] ESP 内 initramfs ↔ 管线产物同源（P5 起；两边都在才比）"
INITRAMFS_SRC="$NURA_ROOT/artifacts/initramfs.img"
if [ -e "$ESP" ] && [ -e "$INITRAMFS_SRC" ]; then
	if mcopy -i "$ESP" ::/nura/initramfs.img "$WORK/esp-initramfs.img" 2>/dev/null; then
		A=$(sha256sum "$WORK/esp-initramfs.img" | cut -d' ' -f1)
		B=$(sha256sum "$INITRAMFS_SRC" | cut -d' ' -f1)
		[ "$A" = "$B" ] && echo "  ✓ ESP initramfs = 管线产物 (${A:0:8})" \
			|| { echo "  ✗ ESP initramfs ≠ 管线产物（esp=${A:0:8} vs 管线=${B:0:8}）——重跑 build-initramfs.sh + build-esp.sh"; FAIL=1; }
		# 结构性抽查（pmOS 2.x initramfs = 纯用户态，无内核模块打包 → 认 busybox+init）
		LISTING=$(zstd -dc "$WORK/esp-initramfs.img" 2>/dev/null | cpio -t 2>/dev/null || true)
		if printf '%s\n' "$LISTING" | grep "usr/bin/busybox" >/dev/null \
			&& printf '%s\n' "$LISTING" | grep "^init$" >/dev/null; then
			echo "  ✓ initramfs 结构抽查（busybox + init 在）"
		else
			echo "  ✗ initramfs 结构抽查失败（busybox/init 缺席——产物坏了？）"; FAIL=1
		fi
	else
		echo "  ✗ ESP 里没有 /nura/initramfs.img，但管线产物在——ESP 该重打（build-esp.sh）"; FAIL=1
	fi
else
	echo "  ⚠ ESP 或 artifacts/initramfs.img 缺席（跳过；补件 = build-initramfs.sh）"
fi

[ "$FAIL" = 0 ] && { echo "== 全绿 =="; exit 0; } || { echo "== 有红，见上 =="; exit 1; }
