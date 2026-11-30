#!/bin/sh
# cam-shot-5e9.sh [count] — 5E9 rear depth capture (s5k5e9yx04, csiphy1).
#
# Route = csiphy1 -> csid0 -> vfe0_rdi0 (runtime media-ctl links; DT defines
# ports, links are userspace — same contract as cam-shot-gd2.sh).
# Main mode = 2592x1944@~30 (stock 2592x1944, VTS 2030 HTS 3112); expected
# sizeimage = 2592*1944*10/8 = 6,298,560 (bpl 3240, already 16-aligned).
# fmt authority = driver read-back (round-114 lesson: video node must follow
# the READ-BACK code or STREAMON -EPIPE silently). CFA label SRGGB10 = the
# driver's initial (public-driver default), NOT eye-settled — run the
# four-variant decode-color round on any captured frame.
#
# Stock settle truth: Settletime 4.8e9 -> settle_cnt 24 (stock); mainline
# DPHY spec formula self-derives from link-freq 438.4M — try spec first
# (3P9 precedent: spec 29 > stock 25 both within the RX tolerance window),
# override only if the frame comes back zero-packet:
#   echo 24 > /sys/module/qcom_camss/parameters/settle_cnt_override  (if present)
# Discipline: single-shot spacing >= 10s; never kill a D-state stream
# process (timeout -s KILL inside is the only gate). Caller wraps:
#   systemd-run --unit=shot5e9-$$ --collect /root/bin/cam-shot-5e9.sh
N=${1:-1}
TO=${2:-30}
W=2592
H=1944
D=/root/sweep
mkdir -p $D
RUN=$(date +%H%M%S)
OUT=$D/e9-$RUN.raw
LOG=$D/e9-$RUN.log
M="media-ctl -d /dev/media0"
ENT=$($M -p 2>/dev/null | grep -o "s5k5e9yx04 [0-9]-0010" | head -1)
SD=$($M -p 2>/dev/null | grep -A3 "$ENT" | grep "device node" | awk '{print $4}')
VID=$($M -p 2>/dev/null | grep -A3 "msm_vfe0_video0 " | grep "device node" | awk '{print $4}')
{
echo "== cam-shot-5e9 n=$N start $(date +%T) sd=$SD vid=$VID ent=$ENT"
# FULL tear then enable exactly one chain.
for P in 0 1 2 3 4; do
	for C in 0 1 2 3 4; do
		$M -l "'msm_csiphy$P':1 -> 'msm_csid$C':0[0]" >/dev/null 2>&1
		$M -l "'msm_csid$C':1 -> 'msm_vfe0_rdi$C':0[0]" >/dev/null 2>&1
	done
done
$M -l "'msm_csiphy1':1 -> 'msm_csid0':0[1]" >/dev/null 2>&1 && echo ok-link-phy1-csid || echo LINK-BUSY-OR-FAIL-phy1-csid0
$M -l "'msm_csid0':1 -> 'msm_vfe0_rdi0':0[1]" >/dev/null 2>&1 && echo ok-link-csid-rdi || echo LINK-BUSY-OR-FAIL-csid-rdi0
# fmt authority = whatever the sensor driver actually stores after clamping.
$M -V "'$ENT':0[fmt:SRGGB10_1X10/${W}x${H}]" >/dev/null && echo ok-sensor
CODE=$($M -p 2>/dev/null | grep -A4 "entity.*$ENT " | grep "stream:0" | head -1 | grep -o "fmt:[A-Z0-9_]*" | cut -d: -f2)
case "$CODE" in
	SRGGB10_1X10) PFMT=pRAA ;;
	SGBRG10_1X10) PFMT=pGAA ;;
	SGRBG10_1X10) PFMT=pgAA ;;
	SBGGR10_1X10) PFMT=pBAA ;;
	*) CODE=SRGGB10_1X10; PFMT=pRAA ;;
esac
echo "sensor-code=$CODE video-pixelformat=$PFMT"
$M -V "'msm_csiphy1':0[fmt:$CODE/${W}x${H}]" >/dev/null && echo ok-csiphy0
$M -V "'msm_csiphy1':1[fmt:$CODE/${W}x${H}]" >/dev/null && echo ok-csiphy1
$M -V "'msm_csid0':0[fmt:$CODE/${W}x${H}]" >/dev/null && echo ok-csid0
$M -V "'msm_csid0':1[fmt:$CODE/${W}x${H}]" >/dev/null && echo ok-csid1
$M -V "'msm_vfe0_rdi0':0[fmt:$CODE/${W}x${H}]" >/dev/null && echo ok-rdi0
v4l2-ctl -d $SD --set-ctrl=link_frequency=0 >/dev/null && echo ok-lfset
v4l2-ctl -d $VID --set-fmt-video=width=$W,height=$H,pixelformat=$PFMT >/dev/null && echo ok-vfmt
GET=$(v4l2-ctl -d $VID --get-fmt-video)
BPL=$(echo "$GET" | grep "Bytes per Line" | tr -dc '0-9')
SZI=$(echo "$GET" | grep "Size Image" | tr -dc '0-9')
echo "bpl=$BPL sizeimage=$SZI"
sync
echo "== streamon x$N $(date +%T)"
timeout -s KILL $TO v4l2-ctl -d $VID --stream-mmap=4 --stream-count=$N --stream-to=$OUT
echo "== rc=$? $(date +%T) bytes=$(ls -la $OUT 2>/dev/null | awk '{print $5}')"
dmesg | tail -5
} > $LOG 2>&1
echo done > $D/e9-$RUN.done
echo "log=$LOG out=$OUT"
