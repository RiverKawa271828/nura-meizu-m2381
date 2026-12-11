#!/bin/sh
# earpiece-ladder.sh — 听筒响度阶梯（设备侧 root；2026-12-12 立）
# Earpiece verb（仅 RCV 功放，375/3，经保护 DSP）放 flite 语音，流音量 20/40/60/80/100%，
# 每档先响 1~5 声报档；同时用本机 Mic1 记各档客观电平。约 65 秒。测完还原 Speaker verb + Mic1。
# 推送: python3 tools/devpush.py tools/audio/earpiece-ladder.sh → sh /tmp/el.sh（需人在机旁听）
# 护栏（严禁直驱扬声器）：FW≠9/9 或 DACPCM≠3/3 → 不出声退出。
CARD=MEIZU20
D=/tmp/nura-el
PSINK=alsa_output.platform-sound.HiFi__Speaker__sink
mkdir -p $D && cd $D || exit 1
PA() { su -s /bin/sh user -c "XDG_RUNTIME_DIR=/run/user/10000 $*"; }
q() { amixer -c 0 cget "name=$1" 2>&1 | grep -E "^  : values" | sed 's/^  : values=//'; }
ucm() { alsaucm -c hw:0 set _verb HiFi "$@" >/dev/null 2>&1; }
die() { echo "!! $* — 退出"; cd / && rm -rf $D; exit 1; }

fw1=$(q 'SPK DSP1 Firmware'); fw2=$(q 'RCV DSP1 Firmware')
d1=$(q 'SPK DACPCM Source'); d2=$(q 'RCV DACPCM Source')
[ "$fw1" = 9 ] && [ "$fw2" = 9 ] && [ "$d1" = 3 ] && [ "$d2" = 3 ] || die "保护链不在位（FW=$fw1/$fw2 DACPCM=$d1/$d2）"
PA pactl info >/dev/null 2>&1 </dev/null || die "PulseAudio 不在"

cat > mk.py <<'PY'
import wave,struct,math
w=wave.open('tts.wav'); R=w.getframerate(); ch=w.getnchannels(); d=w.readframes(w.getnframes()); w.close()
tts=[struct.unpack_from('<h',d,i*2*ch)[0] for i in range(len(d)//(2*ch))]
def tone(f,dur,amp=0.22):
    n=int(dur*R)
    return [int(amp*32767*math.sin(2*math.pi*f*i/R)*min(1.0,i/(0.01*R),(n-i)/(0.01*R))) for i in range(n)]
def sil(dur): return [0]*int(dur*R)
def wr(name,frames):
    open(name,'wb').write(b''.join(struct.pack('<hh',x,x) for x in frames))
for i in range(1,6):
    beeps=[]
    for k in range(i): beeps+=tone(784,0.15)+sil(0.12)
    f=beeps+sil(0.5)+tts
    wr('step%d.raw'%i,f)
open('rate','w').write(str(R)); open('ttslen','w').write('%.2f'%(len(tts)/R))
PY
T="Testing the earpiece. This is sentence one. Can you hear me clearly? The quick brown fox jumps over the lazy dog. This is sentence two, a little longer than the first one. Testing, one two three four. Over."
flite -voice kal16 -t "$T" -o tts.wav 2>/dev/null || flite -t "$T" -o tts.wav 2>/dev/null
python3 mk.py || die "素材生成失败（flite?）"
chmod 644 *.raw
R=$(cat rate)
cat > an.py <<'PY'
import sys,array,math
a=array.array('h'); a.frombytes(open(sys.argv[1],'rb').read())
L=a[0::2][9600:]; m=len(L)
def db(e): return 10*math.log10(max(e,1e-12)/m)-90.3
fr=sorted(10*math.log10(max(1,sum(x*x for x in L[i:i+4800]))/4800)-90.3 for i in range(0,m-4800,4800))
print("麦录到: RMS %.1f  P10 %.1f  P90 %.1f  峰值 %.1f dBFS"%(db(sum(x*x for x in L)),fr[len(fr)//10],fr[int(len(fr)*0.9)],20*math.log10(max(1,max(abs(x) for x in L))/32768)))
PY
ucm set _enadev Mic1
# ⚠ alsaucm 的 _disdev 在独立进程里是静默空操作（12-12 实锤：关完 SPK 功放仍 on，
#   五档语音从扬声器+听筒一起响）——隔离听筒只能显式关 SPK 功放开关，并回读确认。
amixer -c 0 cset "name='SPK AMP Enable Switch'" 0 >/dev/null 2>&1
ucm set _enadev Earpiece
[ "$(q 'SPK AMP Enable Switch')" = off ] && [ "$(q 'RCV AMP Enable Switch')" = on ] \
	|| die "功放开关没按预期落下（SPK=$(q 'SPK AMP Enable Switch') RCV=$(q 'RCV AMP Enable Switch')）— 拒绝出声"
echo "-- Earpiece verb: RCV=$(q 'RCV Digital PCM Volume')/$(q 'RCV Analog PCM Volume') DACPCM=$(q 'RCV DACPCM Source') FW=$(q 'RCV DSP1 Firmware') AMP=$(q 'RCV AMP Enable Switch') SPK_AMP=$(q 'SPK AMP Enable Switch') mode=$(q 'RCV Amplifier Mode') | TTS $(cat ttslen)s @${R}Hz"
i=1
for v in 20 40 60 80 100; do
	( PA "paplay --raw --format=s16le --rate=$R --channels=2 --volume=$(($v * 655)) --device=$PSINK /tmp/nura-el/step$i.raw" >/dev/null 2>&1 </dev/null ) &
	sleep 3.4
	arecord -q -D hw:$CARD,2 -t raw -f S16_LE -r 48000 -c 2 -d 5 $D/t.raw 2>/dev/null; rc=$?
	wait
	[ $rc = 0 ] && echo "档 $i（流音量 $v%）: $(python3 an.py $D/t.raw)" || echo "档 $i: !! arecord rc=$rc"
	i=$((i + 1)); sleep 2
done
ucm set _enadev Speaker; ucm set _enadev Mic1
echo "-- 还原: RCV=$(q 'RCV Digital PCM Volume')/$(q 'RCV Analog PCM Volume') SPK=$(q 'SPK Digital PCM Volume')/$(q 'SPK Analog PCM Volume') AMP=$(q 'SPK AMP Enable Switch')/$(q 'RCV AMP Enable Switch') FW=$(q 'RCV DSP1 Firmware')/$(q 'SPK DSP1 Firmware') DACPCM=$(q 'RCV DACPCM Source')/$(q 'SPK DACPCM Source')"
cd / && rm -rf $D
