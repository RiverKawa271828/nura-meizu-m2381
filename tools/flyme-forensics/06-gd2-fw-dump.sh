#!/system/bin/sh
# 06-gd2-fw-dump.sh — GD2 复燃门取证：前摄流态写 camx dump 开关抓 FW 交互面真值
# 用法: sh 06-gd2-fw-dump.sh <TAG>   TAG=gd2-live（流态）/ gd2-idle（待机对照）
# 取证卡: docs/flyme-forensics-card-20261129.md §W-2/GD2 复燃门（134 轮追加）
TAG="${1:-X}"
OUT=/data/local/tmp/forensics
D="$OUT/$TAG"
mkdir -p "$D"
date > "$D/meta.txt"
id >> "$D/meta.txt" 2>&1

# 0) 开关现状（还原基准）
for k in /sys/kernel/debug/camera/cpas/full_state_dump \
	/sys/kernel/debug/camera/cci/en_dump_cci0 /sys/kernel/debug/camera/cci/en_dump_cci1 \
	/sys/kernel/debug/camera/cci/en_dump_cci2; do
	[ -f "$k" ] && echo "$k = $(cat $k 2>/dev/null | head -c 8)" >> "$D/knobs-before.txt"
done

# 1) 写 dump 开关（GD2 挂 cci1 = AON 总线）
echo Y > /sys/kernel/debug/camera/cpas/full_state_dump 2>/dev/null
echo 1 > /sys/kernel/debug/camera/cci/en_dump_cci1 2>/dev/null
sleep 3

# 2) 抓 kmsg dump 段（CAM_DUMP/CAM_INFO 全量，dump 大可持续抓两次）
dmesg > "$D/dmesg-dump1.txt" 2>/dev/null
sleep 2
dmesg > "$D/dmesg-dump2.txt" 2>/dev/null

# 3) GD2 会话段 + csiphy4 + cci1 提取
grep -iE "s5kgd2|gd2|CAM_START_DEV|CAM_ACQUIRE_DEV|csiphy|cci" \
	"$D/dmesg-dump1.txt" > "$D/dmesg-gd2.txt" 2>/dev/null
grep -icE "CAM_DUMP" "$D/dmesg-dump1.txt" > "$D/dump-count.txt" 2>/dev/null

# 4) camx dump 开关读回（是否生效）+ 全部 camera debugfs 非空文件重抓
: > "$D/camxdump-retry.log"
for f in /sys/kernel/debug/camera/* /sys/kernel/debug/camera/*/*; do
	[ -f "$f" ] || continue
	sz=$(wc -c < "$f" 2>/dev/null)
	if [ "$sz" != "0" ] && [ -n "$sz" ]; then
		echo "== $f ($sz bytes)" >> "$D/camxdump-retry.log"
		timeout 3 cat "$f" >> "$D/camxdump-retry.log" 2>/dev/null
		echo >> "$D/camxdump-retry.log"
	fi
done

# 5) 开关还原（写回 0/N，防日志洪泛残留）
echo 0 > /sys/kernel/debug/camera/cpas/full_state_dump 2>/dev/null
echo N > /sys/kernel/debug/camera/cpas/full_state_dump 2>/dev/null
echo 0 > /sys/kernel/debug/camera/cci/en_dump_cci1 2>/dev/null

echo "GD2-FW-DUMP-DONE tag=$TAG dump1=$(wc -l < $D/dmesg-dump1.txt) lines"
