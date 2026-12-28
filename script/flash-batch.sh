#!/usr/bin/env bash
# flash-batch.sh — 一车刷（boot_b + recovery_a），用户在场专用
#
# 用法: flash-batch.sh --i-am-present [--keep-boot-b | --keep-recovery-a] [--boot-b IMG] [--recovery-a IMG]
#
# 红线:
#   - 必须 --i-am-present（刷机 = 用户在场，禁令不改）
#   - 只碰 boot_b / recovery_a；绝不碰 xbl/dtbo_b/super/modemst/persist
#   - 刷写时长不算证据：系统起来后必须跑 script/readback.sh 对 sha
set -euo pipefail
. "$(dirname "$0")/../config.sh"

KEEP_BOOT=0; KEEP_ESP=0; PRESENT=0; BOOTIMG="$REL_MU_IMG"; ESPIMG="$REL_ESP_IMG"
while [ $# -gt 0 ]; do
	case "$1" in
		--i-am-present) PRESENT=1 ;;
		--keep-boot-b) KEEP_BOOT=1 ;;
		--keep-recovery-a) KEEP_ESP=1 ;;
		--boot-b) shift; BOOTIMG="$1" ;;
		--recovery-a) shift; ESPIMG="$1" ;;
		*) echo "unknown arg: $1"; exit 2 ;;
	esac
	shift
done

[ "$PRESENT" = 1 ] || nura_die "刷机需用户在场：加 --i-am-present（AGENTS 禁令）"
if [ "$KEEP_BOOT" = 1 ] && [ "$KEEP_ESP" = 1 ]; then
	nura_die "不能同时跳过两个分区"
fi
[ -e "$BOOTIMG" ] || nura_die "boot_b 镜像不存在: $BOOTIMG"
[ -e "$ESPIMG" ]  || nura_die "recovery_a 镜像不存在: $ESPIMG"
[ "$(fastboot devices | awk '$2=="fastboot" {n++} END {print n+0}')" = 1 ] || nura_die "fastboot 无设备（软进 = 机上 systemctl reboot --reboot-argument=bootloader；硬进 = 电源+音量减，18d1:d00d）"

fastboot getvar current-slot 2>&1 | grep -E 'current-slot: *b[[:space:]]*$' >/dev/null || nura_die "活动槽不是 b 或读取失败"
# ESP 仓内为 gz（100MiB 上限规避）；刷写/对 sha 都用解压后的裸镜像
if [ "${ESPIMG##*.}" = "gz" ]; then
	ESPDIR=$(mktemp -d)
	trap 'rm -rf "$ESPDIR"' EXIT
	gunzip -c "$ESPIMG" > "$ESPDIR/esp.img"
	FLASH_ESP="$ESPDIR/esp.img"
else
	FLASH_ESP="$ESPIMG"
fi

BOOT_SHA=$(sha256sum "$BOOTIMG" | cut -d' ' -f1)
ESP_SHA=$(sha256sum "$FLASH_ESP" | cut -d' ' -f1)
echo "======== 刷写计划 ========"
if [ "$KEEP_BOOT" = 1 ]; then
	echo "  boot_b 保留，预期 Mu ${BOOT_SHA:0:8}"
else
	echo "  boot_b     ← $BOOTIMG  (${BOOT_SHA:0:8})"
fi
if [ "$KEEP_ESP" = 1 ]; then
	echo "  recovery_a 保留，预期 ESP ${ESP_SHA:0:8}"
else
	echo "  recovery_a ← $ESPIMG   (${ESP_SHA:0:8})"
fi
echo "  userdata 不在本脚本写入范围"
echo "=========================="
read -r -p "继续？(yes/no) " ANS
[ "$ANS" = "yes" ] || nura_die "用户取消"

if [ "$KEEP_BOOT" = 0 ]; then
	echo "[1/2] flash boot_b"
	fastboot flash boot_b "$BOOTIMG"
fi
if [ "$KEEP_ESP" = 0 ]; then
	echo "[2/2] flash recovery_a"
	fastboot flash recovery_a "$FLASH_ESP"
fi

echo "核对配套根镜像后再重启。按 docs/FLASHING.md 第 4 节读回。"
echo "script/readback.sh $BOOT_SHA $ESP_SHA $(stat -c %s "$BOOTIMG")"
