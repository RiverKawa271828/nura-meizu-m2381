#!/bin/sh
# GN5 主摄（50MP 后摄主档）单发采集 — 照 cam-shot.sh 模板（3P9 参照件）。
# 链路 = csiphy3 (CPHY trio) -> csid0 -> vfe0_rdi0；4080x3060 RAW10。
# stock 真值：res index 1, Datarate 5661696000 (CPHY 2.5GSpS 档), settle 36
# (camss cphy_settle_cnt 默认)。GN5 init 含 FW patch 上传（g15 1213 条），
# 首次 streamon 比较长 —— TO 给足。
IDX=${1:-0}
N=${2:-1}
TO=${3:-30}
W=4080
H=3060
D=/root/sweep
mkdir -p $D
RUN=$(date +%H%M%S)
OUT=$D/shot-rear-$RUN.raw
LOG=$D/shot-rear-$RUN.log
M="media-ctl -d /dev/media0"
# geni i2c hub 适配器号跨 boot 漂移（hub_3=5/hub_2=6 同款坑）——按名字 glob
ENT=$($M -p 2>/dev/null | grep -o "s5kgn5sp [0-9]-003d" | head -1)
SD=$($M -p 2>/dev/null | grep -A3 "$ENT" | grep "device node" | awk '{print $4}')
VID=$($M -p 2>/dev/null | grep -A3 "msm_vfe0_video0 " | grep "device node" | awk '{print $4}')
{
echo "== cam-shot-rear idx=$IDX n=$N start $(date +%T) sd=$SD vid=$VID ent=$ENT"
# FULL tear: boot-time libcamera reconfigures the graph for ITS chosen
# camera — every csiphy->csid and csid->rdi link must go before we enable
# exactly one chain (round-113 loud -EPIPE signature).
for P in 0 1 2 3 4; do
	for C in 0 1 2 3 4; do
		$M -l "'msm_csiphy$P':1 -> 'msm_csid$C':0[0]" >/dev/null 2>&1
		$M -l "'msm_csid$C':1 -> 'msm_vfe0_rdi$C':0[0]" >/dev/null 2>&1
	done
done
$M -l "'msm_csiphy3':1 -> 'msm_csid0':0[1]" >/dev/null 2>&1 && echo ok-link-phy-csid || echo LINK-BUSY-OR-FAIL-phy-csid0
$M -l "'msm_csid0':1 -> 'msm_vfe0_rdi0':0[1]" >/dev/null 2>&1 && echo ok-link-csid-rdi || echo LINK-BUSY-OR-FAIL-csid-rdi0
# fmt authority = whatever the sensor driver actually stores after clamping.
$M -V "'$ENT':0[fmt:SGBRG10_1X10/${W}x${H}]" >/dev/null && echo ok-sensor
CODE=$($M -p 2>/dev/null | grep -A4 "entity.*$ENT " | grep "stream:0" | head -1 | grep -o "fmt:[A-Z0-9_]*" | cut -d: -f2)
case "$CODE" in
	SRGGB10_1X10) PFMT=pRAA ;;
	SGBRG10_1X10) PFMT=pGAA ;;
	SGRBG10_1X10) PFMT=pgAA ;;
	SBGGR10_1X10) PFMT=pBAA ;;
	*) CODE=SRGGB10_1X10; PFMT=pRAA ;;
esac
echo "sensor-code=$CODE video-pixelformat=$PFMT"
$M -V "'msm_csiphy3':0[fmt:$CODE/${W}x${H}]" >/dev/null && echo ok-csiphy0
$M -V "'msm_csiphy3':1[fmt:$CODE/${W}x${H}]" >/dev/null && echo ok-csiphy1
$M -V "'msm_csid0':0[fmt:$CODE/${W}x${H}]" >/dev/null && echo ok-csid0
$M -V "'msm_csid0':1[fmt:$CODE/${W}x${H}]" >/dev/null && echo ok-csid1
$M -V "'msm_vfe0_rdi0':0[fmt:$CODE/${W}x${H}]" >/dev/null && echo ok-rdi0
v4l2-ctl -d $SD --set-ctrl=link_frequency=$IDX >/dev/null && echo ok-lfset
v4l2-ctl -d $VID --set-fmt-video=width=$W,height=$H,pixelformat=$PFMT >/dev/null && echo ok-vfmt
# stride authority: what the kernel reports is what the write master programs
GET=$(v4l2-ctl -d $VID --get-fmt-video)
BPL=$(echo "$GET" | grep "Bytes per Line" | tr -dc '0-9')
SZI=$(echo "$GET" | grep "Size Image" | tr -dc '0-9')
echo "bpl=$BPL sizeimage=$SZI"
sync
echo "== streamon x$N $(date +%T)"
timeout -s KILL $TO v4l2-ctl -d $VID --stream-mmap=4 --stream-count=$N --stream-to=$OUT
echo "== rc=$? $(date +%T) bytes=$(ls -la $OUT 2>/dev/null | awk '{print $5}')"
dmesg | tail -3
} > $LOG 2>&1
echo done > $D/shot-rear-$RUN.done
# ⚠ 长曝/连拍后立即重发 = csiphy 上电 async 域 D 态死锁（112 轮雷）；
#   单发间隔 ≥10s；csid IRQ 判包 = /proc/interrupts csid0 行差分（跨相机累计，
#   勿带尾空格 pattern）。
