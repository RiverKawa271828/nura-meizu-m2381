#!/system/bin/sh
# 05-gn5-verdict.sh — GN5 判别器终审取证（stock 相机主摄预览运行中跑）
# 用法: sh 05-gn5-verdict.sh <TAG>   TAG=gn5-live / gn5-idle 两态各跑一次
# 取证卡: docs/flyme-forensics-card-20261129.md §W-1
TAG="${1:-X}"
OUT=/data/local/tmp/forensics
D="$OUT/gn5-$TAG"
mkdir -p "$D"
date > "$D/meta.txt"
id >> "$D/meta.txt" 2>&1

# 1) dmesg GN5 会话段（活体 = START_DEV Success for s5kgn5sp）
dmesg > "$D/dmesg-full.txt" 2>/dev/null
grep -iE "s5kgn5|gn5|CAM_START_DEV|CAM_ACQUIRE_DEV|CAM_RELEASE_DEV" \
	"$D/dmesg-full.txt" > "$D/dmesg-gn5.txt" 2>/dev/null

# 2) titan gdsc / camcc 域态（相机运行中 = 应 on；待机对照 = off）
# ⚠只 cat genpd summary 的过滤行，勿裸读 MMIO（SERROR 坑）
grep -iE "titan|cam_cc.*gdsc|camss" /sys/kernel/debug/pm_genpd/pm_genpd_summary \
	> "$D/genpd-cam.txt" 2>/dev/null

# 3) camcc 时钟链 enable 态（mclk2/src + titan 域时钟全量）
if [ -d /sys/kernel/debug/clk ]; then
	grep -iE "mclk|titan|cam_cc.*ahb" /sys/kernel/debug/clk/clk_summary \
		> "$D/clk-camcc.txt" 2>/dev/null
fi

# 4) ★camx debugfs 带内容校验的 dump 重试（11-27 空文件翻案；路径地图 =
#    11-27 归档 debugfs-cam-paths.txt；必须在相机会话活跃时读）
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
grep -c '^== ' "$D/camxdump-retry.log" > "$D/camxdump-count.txt" 2>/dev/null

# 5) csiphy3 会话段 + lane 真值（CPHY 确认 + settle 对照）
grep -iE "csiphy.*: 3|lane_assign|lane_enable|CPHY|START_PHYDEV" \
	"$D/dmesg-full.txt" > "$D/dmesg-csiphy.txt" 2>/dev/null

echo "GN5-VERDICT-DONE rc=$? tag=$TAG"
