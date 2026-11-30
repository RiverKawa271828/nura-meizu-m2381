#!/bin/sh
# cam-shot-gd2.sh [count] — GD2 front-camera capture (s5kgd2sp03, csiphy4).
#
# Route = csiphy4 -> csid0 -> vfe0_rdi0 (runtime media-ctl links; the DT only
# defines ports, links are userspace — same contract as cam-shot.sh 3P9).
# Main mode = 3264x2448@30 (stock主档); expected code SGRBG10 (never yet
# produced a frame — T-C eye-judge pending), but the fmt authority is the
# driver read-back (cam-shot.sh round-114 lesson: driver clamps, video node
# must follow the READ-BACK code or STREAMON -EPIPE silently).
#
# Stock-fidelity runtime knobs (GD2 round 2026-11-29):
#   settle_cnt_override=25   (stock 5e9/2e8; spec formula gives 29 — both
#                            tried in r131, neither alone fixed zero-packets;
#                            set from the test runner, not here)
# Discipline: single-shot spacing >= 10s; never kill a D-state stream process
# (timeout -s KILL inside is the only gate). Caller wraps:
#   systemd-run --unit=gd2shot-$$ --collect /root/bin/cam-shot-gd2.sh
N=${1:-1}
TO=${2:-30}
W=3264
H=2448
D=/root/sweep
mkdir -p $D
RUN=$(date +%H%M%S)
OUT=$D/gd2-$RUN.raw
LOG=$D/gd2-$RUN.log
M="media-ctl -d /dev/media0"
ENT=$($M -p 2>/dev/null | grep -o "s5kgd2sp03 [0-9]-0010" | head -1)
SD=$($M -p 2>/dev/null | grep -A3 "$ENT" | grep "device node" | awk '{print $4}')
VID=$($M -p 2>/dev/null | grep -A3 "msm_vfe0_video0 " | grep "device node" | awk '{print $4}')
{
echo "== cam-shot-gd2 n=$N start $(date +%T) sd=$SD vid=$VID ent=$ENT"
# FULL tear then enable exactly one chain (round-113 loud -EPIPE lesson).
for P in 0 1 2 3 4; do
	for C in 0 1 2 3 4; do
		$M -l "'msm_csiphy$P':1 -> 'msm_csid$C':0[0]" >/dev/null 2>&1
		$M -l "'msm_csid$C':1 -> 'msm_vfe0_rdi$C':0[0]" >/dev/null 2>&1
	done
done
$M -l "'msm_csiphy4':1 -> 'msm_csid0':0[1]" >/dev/null 2>&1 && echo ok-link-phy4-csid || echo LINK-BUSY-OR-FAIL-phy4-csid0
$M -l "'msm_csid0':1 -> 'msm_vfe0_rdi0':0[1]" >/dev/null 2>&1 && echo ok-link-csid-rdi || echo LINK-BUSY-OR-FAIL-csid-rdi0
# fmt authority = whatever the sensor driver actually stores after clamping.
$M -V "'$ENT':0[fmt:SGRBG10_1X10/${W}x${H}]" >/dev/null && echo ok-sensor
CODE=$($M -p 2>/dev/null | grep -A4 "entity.*$ENT " | grep "stream:0" | head -1 | grep -o "fmt:[A-Z0-9_]*" | cut -d: -f2)
case "$CODE" in
	SRGGB10_1X10) PFMT=pRAA ;;
	SGBRG10_1X10) PFMT=pGAA ;;
	SGRBG10_1X10) PFMT=pgAA ;;
	SBGGR10_1X10) PFMT=pBAA ;;
	*) CODE=SGRBG10_1X10; PFMT=pgAA ;;
esac
echo "sensor-code=$CODE video-pixelformat=$PFMT"
$M -V "'msm_csiphy4':0[fmt:$CODE/${W}x${H}]" >/dev/null && echo ok-csiphy0
$M -V "'msm_csiphy4':1[fmt:$CODE/${W}x${H}]" >/dev/null && echo ok-csiphy1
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
dmesg | tail -3
} > $LOG 2>&1
echo done > $D/gd2-$RUN.done
echo "log=$LOG out=$OUT"
