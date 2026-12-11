#!/bin/sh
# mic-takes.sh — 麦增益取样（设备侧 root；需人在机旁；2026-12-12 立）
# 用法: sh mic-takes.sh [1|2]      （麦 = Mic1/Mic2，默认 1）
# 流程（约 30 秒）: 两短鸣 → 正常说话 10s → 一长鸣（结束）→ 3s → 两短鸣 → 大声说话 8s → 一长鸣
# 录的是裸 ALSA 生产链（DEC0+DEC1 双单声道，增益 90=+6dB），不受 PA 源静音影响。
# 判读: 正常说话 RMS 目标 -30~-20 dBFS；大声峰值 < -3 dBFS 且 clips=0。
# 推送: python3 tools/devpush.py tools/audio/mic-takes.sh → sh /tmp/mt.sh
CARD=MEIZU20
D=/tmp/nura-mt
MIC=${1:-1}
mkdir -p $D && cd $D || exit 1
PA() { su -s /bin/sh user -c "XDG_RUNTIME_DIR=/run/user/10000 $*"; }
ucm() { alsaucm -c hw:0 set _verb HiFi "$@" >/dev/null 2>&1; }
cat > mk.py <<'PY'
import math,struct
def tone(f,dur,amp=0.22):
    n=int(dur*48000)
    return [int(amp*32767*math.sin(2*math.pi*f*i/48000)*min(1.0,i/480.0,(n-i)/480.0)) for i in range(n)]
def wr(name,frames):
    open(name,'wb').write(b''.join(struct.pack('<hh',x,x) for x in frames))
wr('start.raw',tone(1046,0.12)+[0]*4800+tone(1046,0.12))
wr('end.raw',tone(523,0.45))
PY
python3 mk.py || exit 1
chmod 644 *.raw
cat > an.py <<'PY'
import sys,array,math
a=array.array('h'); a.frombytes(open(sys.argv[1],'rb').read())
tag,mic,g=sys.argv[2:5]; n=4800; en=[]; fr=[]
for i in range(len(a)//(2*n)):
    s=a[i*2*n:(i+1)*2*n:2]
    e=sum(x*x for x in s); en.append(e); fr.append(10*math.log10(max(1,e)/n)-90.3)
if len(fr)<10: print("%s Mic%s: 未录到"%(tag,mic)); sys.exit(0)
k=len(fr)//10; fr=fr[k:]; en=en[k:]
srt=sorted(fr); floor=srt[len(srt)//10]
spk=[en[i] for i in range(len(fr)) if fr[i]>floor+10]
L=a[0::2]; pk=max(abs(x) for x in L); clips=sum(1 for x in L if abs(x)>=32767)
print("%s Mic%s DEC=%s: 底噪 %.1f  语音RMS %s  峰值 %.1f dBFS  clips=%d  (语音帧 %d/%d)"%(tag,mic,g,floor,
      ("%.1f"%(10*math.log10(sum(spk)/len(spk)/n)-90.3)) if spk else "n/a",20*math.log10(max(pk,1)/32768),clips,len(spk),len(fr)))
PY
beep() { PA "paplay --raw --format=s16le --rate=48000 --channels=2 --volume=39321 --device=meizu-spk /tmp/nura-mt/$1" >/dev/null 2>&1 </dev/null; }
take() {	# $1 标签 $2 秒
	ucm set _enadev Mic$MIC
	beep start.raw; sleep 0.6
	arecord -q -D hw:$CARD,2 -t raw -f S16_LE -r 48000 -c 2 -d $2 $D/t.raw 2>/dev/null; rc=$?
	beep end.raw
	[ $rc = 0 ] && python3 an.py $D/t.raw "$1" "$MIC" 90 || echo "$1 Mic$MIC: !! arecord rc=$rc"
}
take 正常 10
sleep 3
take 大声 8
ucm set _enadev Mic1
cd / && rm -rf $D
