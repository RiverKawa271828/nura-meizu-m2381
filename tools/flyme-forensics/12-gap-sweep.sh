#!/system/bin/sh
# 12-gap-sweep.sh — 查漏补缺快扫（ⓑ 抬起亮屏 / TD-13 充电阈值 / deep 睡眠 / NFC）
# 用法: sh 12-gap-sweep.sh
# 取证卡: docs/flyme-forensics-card-20261129.md §W-3
OUT=/data/local/tmp/forensics
D="$OUT/gap-sweep"
mkdir -p "$D"
date > "$D/meta.txt"

# 1) ⓑ 抬起亮屏判决：ADSP 传感器表查 meizu 私有传感器（type 65539 raise）
dumpsys sensorservice > "$D/sensorservice.txt" 2>/dev/null
grep -inE "raise|65539|flip|meizu" "$D/sensorservice.txt" > "$D/sensor-raise-verdict.txt" 2>/dev/null
# 判读: 有命中 = ⓑ 可立项；空 = ⓑ 关闭（SSC 私有传感器缺席）

# 2) TD-13 充电阈值参照：stock 充电保护接口
: > "$D/battery-sysfs.txt"
for f in /sys/class/power_supply/battery/*; do
	[ -f "$f" ] || continue
	n=$(basename "$f")
	echo "$n: $(cat "$f" 2>/dev/null | head -c 120)" >> "$D/battery-sysfs.txt"
done
dumpsys battery > "$D/dumpsys-battery.txt" 2>/dev/null
# 充电保护类节点速查
grep -iE "limit|protect|threshold|health|authentic" "$D/battery-sysfs.txt" \
	> "$D/battery-charge-limit.txt" 2>/dev/null

# 3) deep 睡眠参照：stock 睡眠档 + 统计 + 唤醒源清点
cat /sys/power/mem_sleep > "$D/mem_sleep.txt" 2>/dev/null
cat /sys/power/suspend_stats/success > "$D/suspend-success.txt" 2>/dev/null
cat /sys/power/suspend_stats/fail > "$D/suspend-fail.txt" 2>/dev/null
cat /sys/power/wake_lock > "$D/wake_lock.txt" 2>/dev/null
wc -l /sys/kernel/debug/wakeup_sources > "$D/wakeup-sources-count.txt" 2>/dev/null

# 4) NFC 身份：dmesg + /sys 域
dmesg | grep -iE "nfc|nq|qti_nfc" > "$D/dmesg-nfc.txt" 2>/dev/null
ls -la /sys/bus/i2c/devices/ 2>/dev/null | grep -iE "nfc|nq" > "$D/sysfs-nfc.txt" 2>/dev/null
find /sys/firmware -name "*nfc*" 2>/dev/null > "$D/fdt-nfc.txt" 2>/dev/null

# 5) led trigger 拓扑（W-2.6 补漏）
for l in /sys/class/leds/*; do
	[ -e "$l" ] || continue
	echo "$(basename $l): [$(cat $l/trigger 2>/dev/null)]" >> "$D/led-triggers.txt" 2>/dev/null
done

echo "GAP-SWEEP-DONE rc=$?"
