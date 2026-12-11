#!/bin/sh
# mic-level-probe.sh — 麦三档语音电平探针（设备侧 root；2026-12-12 立）
#
# 用法: sh mic-level-probe.sh <DEC增益0-124> <秒> <标签> [mic1|mic2]
#   DEC 增益 → dB = 值 - 84（现役 UCM 值 90 = +6 dB，上限 124 = +40 dB）；两颗 DEC 同值
# 三档各跑一次（人在手机旁）:  sh … 90 8 底噪 / sh … 90 10 正常说话 / sh … 90 8 近距离大声
# 判读: 正常说话 RMS 落 -30~-20 dBFS、大声档 peak < -3 dBFS 且 clips=0 ⇒ 该增益可用；
#       大声档 clips>0 ⇒ 降增益；正常说话 < -35 dBFS ⇒ 升增益（纯数字缩放，不改信噪比）
# 结果追加 /tmp/nura-mic-levels.txt；跑完 DEC 增益还原 90。
[ $# -ge 3 ] || { echo "用法: $0 <DEC增益0-124> <秒> <标签> [mic1|mic2]"; exit 2; }
G=$1; SEC=$2; TAG=$3; MIC=${4:-mic1}
[ "$G" -ge 0 ] && [ "$G" -le 124 ] || { echo "增益越界"; exit 2; }
case "$MIC" in mic1) MUX=1 ;; mic2) MUX=2 ;; *) echo "mic 参数只认 mic1|mic2"; exit 2 ;; esac
F=/tmp/nura-mic-probe.raw
OUT=/tmp/nura-mic-levels.txt
for c in "VA DEC0 MUX:0" "VA DEC1 MUX:0" "VA DMIC MUX0:$MUX" "VA DMIC MUX1:$MUX" "VA_DEC0 Volume:$G" "VA_DEC1 Volume:$G"; do
	amixer -c 0 cset "name=${c%%:*}" "${c#*:}" >/dev/null 2>&1
done
amixer -c 0 cset "name='VA_AIF1_CAP Mixer DEC0'" on >/dev/null 2>&1
amixer -c 0 cset "name='VA_AIF1_CAP Mixer DEC1'" on >/dev/null 2>&1
echo "录音 ${SEC}s（$MIC DEC=$G/$((G-84))dB $TAG）… 开始"
arecord -q -D hw:MEIZU20,2 -t raw -f S16_LE -r 48000 -c 2 -d "$SEC" "$F" 2>/dev/null
amixer -c 0 cset "name='VA_DEC0 Volume'" 90 >/dev/null 2>&1
amixer -c 0 cset "name='VA_DEC1 Volume'" 90 >/dev/null 2>&1
python3 - "$F" "$G" "$TAG" "$MIC" <<'PY' | tee -a "$OUT"
import sys,array,math
a=array.array('h'); a.frombytes(open(sys.argv[1],'rb').read()); g,tag,mic=sys.argv[2:5]
ch=2; n=4800; en=[]; fr=[]
for i in range(len(a)//(ch*n)):
    s=a[i*ch*n:(i+1)*ch*n:ch]
    e=sum(x*x for x in s); en.append(e); fr.append(10*math.log10(max(1,e)/len(s))-90.3)
k=len(fr)//10; fr=fr[k:] or [0]; en=en[k:]
fr_s=sorted(fr); pct=lambda p: fr_s[min(len(fr_s)-1,int(p*len(fr_s)))]
floor=pct(0.1); spk=[en[i] for i in range(len(fr)) if fr[i]>floor+10]
pk=max(abs(x) for x in a[0::2]); clips=sum(1 for x in a[0::2] if abs(x)>=32767)
# 2026-12-12 修：原式 "%.1f"%sum(spk)/len(spk) 先取模再相除（有语音帧即 TypeError），
# 且对帧 dB 取平均不是 RMS；现 = 语音帧能量的均方根
print("%s mic=%s DEC=%s(%+ddB) 底噪P10=%.1f 语音RMS=%s 峰值=%.1f dBFS clips=%d 帧=%d"%(tag,mic,g,int(g)-84,floor,
      ("%.1f"%(10*math.log10(sum(spk)/len(spk)/n)-90.3)) if spk else "n/a",20*math.log10(max(pk,1)/32768),clips,len(fr)))
PY
rm -f "$F"
