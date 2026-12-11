#!/bin/sh
# dual-mono-verify.sh — device r114 复测（设备侧 root 执行；2026-12-12 立）
#
# 推送/执行（devsh 嵌长脚本不稳，走 devpush 落盘）:
#   tools/devsh.py 'rm -f /tmp/dmv.sh; (nc -l -p 9 > /tmp/dmv.sh) >/dev/null 2>&1 &'
#   tools/devpush.py tools/audio/dual-mono-verify.sh
#   tools/devsh.py --wait 60 'sh /tmp/dmv.sh; rm -f /tmp/dmv.sh'
#
# 判据（r114 起）:
#   §1 Mic1/Mic2 双单声道：DEC0/DEC1 同源同增益，裸 ALSA 2ch 两路 RMS 差 < 1 dB
#      （r113 形态 = slot 1 数字静音，右路约 -90 dBFS）
#   §2 PulseAudio：单声道流 RMS ≈ 双声道流左声道（r113 形态 = 固定低 6.5 dB）
#   §3 Earpiece verb：RCV Digital 375 / Analog 3，DACPCM=3(DSP_TX1)、Firmware=9(Protection)
#      （r113 形态 = 251/1，比 375/3 低 37 dB）
# 固定声源 = 本机扬声器低电平噪声（-31 dBFS RMS @DEC 90）；测完还原 Speaker verb。
CARD=MEIZU20
D=/tmp/nura-dmv
mkdir -p $D && cd $D || exit 1

cat > an.py <<'PY'
import sys,array,math
d=open(sys.argv[1],'rb').read(); ch=int(sys.argv[2]); a=array.array('h'); a.frombytes(d)
n=len(a)//ch
if n < 4800: print("  (样本不足/未录到)"); sys.exit(0)
lo=int(n*0.3); hi=int(n*0.9)
def db(x): return 20*math.log10((x or 1e-9)/32768)
def rms(s): return math.sqrt(sum(x*x for x in s)/len(s))
L=a[0:2*n:2][lo:hi]; R=a[1:2*n:2][lo:hi]
if ch==1:
    print("  ch1 RMS %.1f dBFS peak %.1f"%(db(rms(L)),db(max(abs(x) for x in L))))
else:
    print("  ch1 RMS %.1f  ch2 RMS %.1f dBFS (差 %.1f dB)  peak %.1f/%.1f"%(db(rms(L)),db(rms(R)),db(rms(L))-db(rms(R)),db(max(abs(x) for x in L)),db(max(abs(x) for x in R))))
PY
cat > mk.py <<'PY'
import random,struct
random.seed(7); a=bytearray()
for i in range(48000*4):
    for c in range(2): a+=struct.pack('<h',int(random.gauss(0,600)))
open('noise.raw','wb').write(a)
PY
python3 mk.py || exit 1

q() { amixer -c 0 cget "name=$1" 2>&1 | grep -E "^  : values" | sed 's/^  : values=//'; }
amps() {
	echo "  RCV Digital=$(q 'RCV Digital PCM Volume') Analog=$(q 'RCV Analog PCM Volume') DACPCM=$(q 'RCV DACPCM Source') FW=$(q 'RCV DSP1 Firmware') AMP=$(q 'RCV AMP Enable Switch')"
}
noise() { aplay -q -D hw:$CARD,0 -t raw -f S16_LE -r 48000 -c 2 noise.raw 2>/dev/null & sleep 0.8; }
cap() {	# $1 输出文件
	arecord -q -D hw:$CARD,2 -t raw -f S16_LE -r 48000 -c 2 -d 3 "$1" 2>/dev/null; wait
}

echo "== 0 包与文件"
apk info -v 2>/dev/null | grep -E "^device-meizu-meizu20"
sha256sum /usr/share/alsa/ucm2/Qualcomm/sm8550/HiFi.conf | cut -c1-16

echo "== 1 双单声道（UCM 设备序列 → 裸 ALSA 2ch）"
for mic in Mic1 Mic2; do
	alsaucm -c hw:0 set _verb HiFi set _enadev $mic >/dev/null 2>&1
	echo "-- $mic: DEC0MUX=$(q 'VA DEC0 MUX') DEC1MUX=$(q 'VA DEC1 MUX') MUX0=$(q 'VA DMIC MUX0') MUX1=$(q 'VA DMIC MUX1') DEC0=$(q 'VA_DEC0 Volume') DEC1=$(q 'VA_DEC1 Volume') DEC1sw=$(q 'VA_AIF1_CAP Mixer DEC1')"
	noise; cap hw_$mic.raw; python3 an.py hw_$mic.raw 2
done

echo "== 2 PulseAudio 单声道流 vs 双声道流"
PA() { su -s /bin/sh user -c "XDG_RUNTIME_DIR=/run/user/10000 $*"; }
PA pactl list short sources 2>&1 | cut -c1-110
SRC=$(PA pactl get-default-source 2>/dev/null); echo "  default source=$SRC"
noise
PA "timeout 3 parecord --raw --file-format=s16le --rate=48000 --channels=2 --device=$SRC /tmp/nura-pa2.raw" >/dev/null 2>&1
noise
PA "timeout 3 parecord --raw --file-format=s16le --rate=48000 --channels=1 --device=$SRC /tmp/nura-pa1.raw" >/dev/null 2>&1
echo "-- 双声道流"; python3 an.py /tmp/nura-pa2.raw 2
echo "-- 单声道流"; python3 an.py /tmp/nura-pa1.raw 1

echo "== 3 Earpiece verb 落点"
alsaucm -c hw:0 set _verb HiFi set _enadev Speaker >/dev/null 2>&1
echo "-- Speaker verb"; amps
alsaucm -c hw:0 set _verb HiFi set _enadev Earpiece >/dev/null 2>&1; sleep 3
echo "-- Earpiece verb（期望 375/3, DACPCM=3, FW=9）"; amps
alsaucm -c hw:0 set _verb HiFi set _enadev Speaker >/dev/null 2>&1; sleep 3
echo "-- 还原 Speaker verb"; amps
PA pactl list sinks 2>/dev/null | grep -E "Name:|Volume: front|Base Volume:" | sed 's/^\t*//;s/^/  /'

cd / && rm -rf $D /tmp/nura-pa2.raw /tmp/nura-pa1.raw
