#!/bin/sh
# dual-mono-verify.sh — device r115 复测（设备侧 root 执行；2026-12-12 立）
#
# 推送/执行（devsh 嵌长脚本不稳，走 devpush 落盘；devpush/devpull 入库是 644，须 python3 起）:
#   tools/devsh.py 'rm -f /tmp/dmv.sh; (nc -l -p 9 > /tmp/dmv.sh) >/dev/null 2>&1 &'
#   python3 tools/devpush.py tools/audio/dual-mono-verify.sh
#   tools/devsh.py --wait 90 'sh /tmp/dmv.sh </dev/null 2>&1; rm -f /tmp/dmv.sh'
#
# 判据（r115 起）:
#   §1 Mic1/Mic2 双单声道：DEC0/DEC1 同源同增益，裸 ALSA 2ch 两路 RMS 差 < 1 dB
#      （r113 形态 = slot 1 数字静音，右路约 -90 dBFS）
#   §2 PulseAudio：单声道流 RMS ≈ 双声道流左声道（r113 形态 = 固定低 6.5 dB）
#   §3 Earpiece verb：RCV Digital 375 / Analog 3，DACPCM=3(DSP_TX1)、Firmware=9(Protection)
#      （r113 形态 = 251/1，比 375/3 低 37 dB）
# 固定声源 = 本机扬声器低电平噪声（σ=600 ≈ -35 dBFS，5s）。
# 护栏（严禁直驱扬声器）：两颗功放 Protection 固件 + DACPCM=DSP_TX1 不全在位 → 不出声，
#   只测环境声并打 NOISE-SKIPPED（此时读数不作判据）。
# 设备争用（首跑实锤）：PA 的 Speaker sink 一旦 IDLE 就占着 hw:0,0，裸 aplay 报 EBUSY
#   → §1 每次出声前先把 PA 两个 sink suspend；§2 的噪声改经 PA 自己放，不再抢设备。
# PA 源静音：Mic1 源在 PA 层若为 Mute，parecord 录到的是全零 → §2 临时解除、测完恢复。
# 测完还原 Speaker verb + Mic1（Mic2 最后启用会把 DEC 路由留在 DMIC1）。
CARD=MEIZU20
D=/tmp/nura-dmv
PSINK=alsa_output.platform-sound.HiFi__Speaker__sink
MSRC=alsa_input.platform-sound.HiFi__Mic1__source
mkdir -p $D && cd $D || exit 1

cat > an.py <<'PY'
import sys,array,math
d=open(sys.argv[1],'rb').read(); ch=int(sys.argv[2]); a=array.array('h'); a.frombytes(d)
n=len(a)//ch
if n < 4800: print("  (样本不足/未录到: %d 样本)"%n); sys.exit(0)
lo=int(n*0.3); hi=int(n*0.9)
def db(x): return 20*math.log10((x or 1e-9)/32768)
def rms(s): return math.sqrt(sum(x*x for x in s)/len(s))
L=a[0::ch][lo:hi]
if ch==1:
    print("  ch1 RMS %.1f dBFS peak %.1f (时长 %.1fs)"%(db(rms(L)),db(max(abs(x) for x in L)),n/48000.0))
else:
    R=a[1::ch][lo:hi]
    print("  ch1 RMS %.1f  ch2 RMS %.1f dBFS (差 %.1f dB)  peak %.1f/%.1f (时长 %.1fs)"%(db(rms(L)),db(rms(R)),db(rms(L))-db(rms(R)),db(max(abs(x) for x in L)),db(max(abs(x) for x in R)),n/48000.0))
PY
cat > mk.py <<'PY'
import random,struct
random.seed(7); a=bytearray()
for i in range(48000*5):
    for c in range(2): a+=struct.pack('<h',int(random.gauss(0,600)))
open('noise.raw','wb').write(a)
PY
python3 mk.py || exit 1
chmod 644 noise.raw

q() { amixer -c 0 cget "name=$1" 2>&1 | grep -E "^  : values" | sed 's/^  : values=//'; }
ucm() { alsaucm -c hw:0 set _verb HiFi "$@" >/dev/null 2>&1; }
PA() { su -s /bin/sh user -c "XDG_RUNTIME_DIR=/run/user/10000 $*"; }
NOISE=1
guard() {	# 保护链全在位才允许出声
	fw1=$(q 'SPK DSP1 Firmware'); fw2=$(q 'RCV DSP1 Firmware')
	d1=$(q 'SPK DACPCM Source'); d2=$(q 'RCV DACPCM Source')
	if [ "$fw1" = 9 ] && [ "$fw2" = 9 ] && [ "$d1" = 3 ] && [ "$d2" = 3 ]; then
		NOISE=0
	else
		echo "!! NOISE-SKIPPED：保护链不在位（FW=$fw1/$fw2 DACPCM=$d1/$d2，期望 9/9 与 3/3）— 只测环境声，读数不作判据"
	fi
}
amps() {
	echo "  RCV Digital=$(q 'RCV Digital PCM Volume') Analog=$(q 'RCV Analog PCM Volume') DACPCM=$(q 'RCV DACPCM Source') FW=$(q 'RCV DSP1 Firmware') AMP=$(q 'RCV AMP Enable Switch') | SPK Digital=$(q 'SPK Digital PCM Volume') DACPCM=$(q 'SPK DACPCM Source') FW=$(q 'SPK DSP1 Firmware') AMP=$(q 'SPK AMP Enable Switch')"
}
mics() {
	echo "  DEC0MUX=$(q 'VA DEC0 MUX') DEC1MUX=$(q 'VA DEC1 MUX') MUX0=$(q 'VA DMIC MUX0') MUX1=$(q 'VA DMIC MUX1') DEC0=$(q 'VA_DEC0 Volume') DEC1=$(q 'VA_DEC1 Volume') DEC0sw=$(q 'VA_AIF1_CAP Mixer DEC0') DEC1sw=$(q 'VA_AIF1_CAP Mixer DEC1')"
}
yield_hw() {	# 让 PA 放开 hw:0,0 给裸 aplay（下次有流时自动恢复）
	PA "pactl suspend meizu-spk 1" >/dev/null 2>&1 </dev/null
	PA "pactl suspend $PSINK 1" >/dev/null 2>&1 </dev/null
	i=0
	while [ $i -lt 8 ] && ! grep -q closed /proc/asound/card0/pcm0p/sub0/status; do
		sleep 0.5; i=$((i + 1))
	done
}
noise() {	# 5s 低电平噪声（裸 ALSA），rc 落 aplay.rc（0 = 真出了声）
	rm -f aplay.rc
	if [ "$NOISE" = 1 ]; then sleep 0.8; return; fi
	yield_hw
	( aplay -q -D hw:$CARD,0 -t raw -f S16_LE -r 48000 -c 2 noise.raw 2>/dev/null; echo $? > aplay.rc ) &
	sleep 0.8
}
aprc() { echo "  (aplay rc=$(cat aplay.rc 2>/dev/null || echo none))"; }
cap() {	# $1 输出文件；开机后首次 arecord 可能 EBUSY（PA 枚举中），重试 3 次
	i=0
	while [ $i -lt 3 ]; do
		arecord -q -D hw:$CARD,2 -t raw -f S16_LE -r 48000 -c 2 -d 3 "$1" 2>/dev/null && break
		i=$((i + 1)); sleep 2
	done
	rc=$?
	wait
	[ $rc = 0 ] || echo "  !! arecord 失败 rc=$rc"
	aprc
}

echo "== 0 包与文件"
grep -A2 "^P:device-meizu-meizu20$" /lib/apk/db/installed </dev/null | grep "^V:"
sha256sum /usr/share/alsa/ucm2/Qualcomm/sm8550/HiFi.conf | cut -c1-16
guard
echo "  stream vol=$(q 'stream0.vol_ctrl0 MultiMedia1 Playback Volu')"

echo "== 1 双单声道（UCM 设备序列 → 裸 ALSA 2ch）"
for mic in Mic1 Mic2; do
	ucm set _enadev $mic
	echo "-- $mic"; mics
	noise; cap hw_$mic.raw; python3 an.py hw_$mic.raw 2
done
ucm set _enadev Mic1

echo "== 2 PulseAudio 单声道流 vs 双声道流"
PA pactl list short sources 2>&1 </dev/null | cut -c1-110
SRC=$(PA pactl get-default-source 2>/dev/null </dev/null); echo "  default source=$SRC"
mute=$(PA "pactl get-source-mute $SRC" 2>/dev/null </dev/null); echo "  测前 $mute（Mute: yes 时 PA 录音全零）"
PA "pactl set-source-mute $SRC 0" >/dev/null 2>&1 </dev/null
mics
pplay() {	# 噪声经 PA 放（直打 Speaker sink），rc 落 paplay.rc（0 = 真出了声）
	rm -f paplay.rc
	if [ "$NOISE" = 1 ]; then sleep 1; return; fi
	( PA "paplay --raw --format=s16le --rate=48000 --channels=2 --device=$PSINK /tmp/nura-dmv/noise.raw" >/dev/null 2>paplay.err </dev/null; echo $? > paplay.rc ) &
	sleep 1.5
}
parec() {	# $1 声道数 $2 输出文件；--raw 与 --file-format 互斥（后者只收 wav 等
		# libsndfile 名，首跑实锤 "Unknown file format s16le"）
	PA "timeout 3 parecord --raw --format=s16le --rate=48000 --channels=$1 --device=$SRC $2" >/dev/null 2>parec.err </dev/null
	prc=$?
	[ $prc = 0 ] || sed 's/^/     /' parec.err
}
pplay; parec 2 /tmp/nura-pa2.raw
wait
pplay; parec 1 /tmp/nura-pa1.raw
wait
echo "  (paplay rc=$(cat paplay.rc 2>/dev/null || echo none))"
echo "-- 双声道流"; python3 an.py /tmp/nura-pa2.raw 2
echo "-- 单声道流"; python3 an.py /tmp/nura-pa1.raw 1
case "$mute" in *yes*) PA "pactl set-source-mute $SRC 1" >/dev/null 2>&1 </dev/null ;; esac
echo "  测后 $(PA "pactl get-source-mute $SRC" 2>/dev/null </dev/null)"

echo "== 3 Earpiece verb 落点"
ucm set _enadev Speaker
echo "-- Speaker verb"; amps
ucm set _enadev Earpiece; sleep 3
echo "-- Earpiece verb（期望 RCV 375/3, DACPCM=3, FW=9）"; amps
ucm set _enadev Speaker; sleep 3
echo "-- 还原 Speaker verb"; amps
ucm set _enadev Mic1
echo "-- 还原 Mic1"; mics
PA pactl list sinks 2>/dev/null </dev/null | grep -E "Name:|Volume: front" | sed 's/^\t*//;s/^/  /'

cd / && rm -rf $D /tmp/nura-pa2.raw /tmp/nura-pa1.raw
