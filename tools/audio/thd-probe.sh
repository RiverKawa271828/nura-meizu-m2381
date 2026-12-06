#!/bin/sh
# thd-probe.sh — 纯音 THD+N / 双音 IMD 探针：判断扬声器是否被过驱动（削顶）或链路是否加失真
#
# 原理：播放已知幅度的纯音，用机载 PDM 麦录回来，测基波与 2~6 次谐波、THD+N。
#       直驱无保护时大音量下 THD+N 会从 −30 dB 级跳到 −8 dB 级（削顶指纹）。
#       IMD 模式播 1k+7k 双音（各半幅），测互调乘积（6k/8k/9k/13k…）——DSP 动态
#       处理（RDL/Actisonic）的失真形态与纯音削顶不同，两把尺都要。
#
# 用法（设备侧，root）：
#   thd-probe.sh [freq_hz=1000] [pa_volume_pct=50] [secs=8]   # 纯音模式
#   thd-probe.sh imd [pa_volume_pct=50] [secs=8]              # 双音 IMD 模式
# 环境：
#   THD_SINK=meizu-spk   THD_USER=user   THD_UID=10000   THD_AMP=0.20
#
# 判据（参考 docs/archive/audio-protection-revival-card-20261201.md）：
#   PASS  = THD+N <= -30 dB 且 H3 <= -40 dB
#   WARN  = -30 < THD+N <= -20
#   FAIL  = THD+N > -20（过驱动/链路线性度不足）
#   IMD 模式 = 基线采集无硬门（S0/S3 做 A/B 对比，乘积项相对 f2 载波计）
#
# 纪律：机载麦 150 Hz HPF ⇒ 一切判据频率 >=500 Hz。

set -u
MODE=tone
if [ "${1:-}" = "imd" ]; then MODE=imd; shift; fi
FREQ=${1:-1000}
VOL=${2:-50}
SECS=${3:-8}
SINK=${THD_SINK:-meizu-spk}
RUNUSER=${THD_USER:-user}
UID_N=${THD_UID:-10000}
AMP=${THD_AMP:-0.20}
XR=/run/user/$UID_N
TONE=/tmp/thd-tone.raw
MIC=/tmp/thd-mic.wav
SR=48000
# IMD 双音常量：f1=1k（基波/谐波参照）、f2=7k（载波）；各半幅防合成削顶
IMD_F1=1000
IMD_F2=7000

[ "$(id -u)" = "0" ] || { echo "!! 需要 root（arecord + 会话权限）"; exit 1; }
[ -d /proc/asound/MEIZU20 ] || { echo "!! 声卡 MEIZU20 不存在"; exit 1; }
command -v python3 >/dev/null || { echo "!! 缺 python3"; exit 1; }

if [ "$MODE" = "imd" ]; then
    echo "== thd-probe imd: ${IMD_F1}+${IMD_F2}Hz ${SECS}s @ PA ${VOL}% (sink=$SINK)"
    python3 - "$IMD_F1" "$IMD_F2" "$SECS" "$AMP" "$TONE" <<'PY'
import math, array, sys
f1=float(sys.argv[1]); f2=float(sys.argv[2]); secs=float(sys.argv[3]); amp=float(sys.argv[4]); out=sys.argv[5]
sr=48000; a=array.array("h"); peak=int(32767*max(0.01,min(amp,0.9)))*2//4   # 各 1/2 幅
for i in range(int(sr*secs)):
    v=int(peak*math.sin(2*math.pi*f1*i/sr))+int(peak*math.sin(2*math.pi*f2*i/sr))
    a.append(v); a.append(v)
open(out,"wb").write(a.tobytes())
print("   two-tone bytes", len(a)*2)
PY
else
    echo "== thd-probe: ${FREQ}Hz ${SECS}s @ PA ${VOL}% (sink=$SINK)"
    python3 - "$FREQ" "$SECS" "$AMP" "$TONE" <<'PY'
import math, array, sys
freq=float(sys.argv[1]); secs=float(sys.argv[2]); amp=float(sys.argv[3]); out=sys.argv[4]
sr=48000; a=array.array("h"); peak=int(32767*max(0.01,min(amp,0.9)))
for i in range(int(sr*secs)):
    v=int(peak*math.sin(2*math.pi*freq*i/sr)); a.append(v); a.append(v)
open(out,"wb").write(a.tobytes())
print("   tone bytes", len(a)*2)
PY
fi

# 音量：测量基准 = $SINK 设为 VOL%、主 ALSA sink 抬到 100%（结束后原样恢复）
get_vol() {   # $1 = sink 名 -> 打印 front-left 原始值
    su -s /bin/sh "$RUNUSER" -c "XDG_RUNTIME_DIR=$XR pactl list sinks" 2>/dev/null | \
        awk -v n="$1" '$0 ~ "Name: "n"$"{f=1;next} f&&/^\s*Volume:/{print $3; exit}'
}
MASTER=alsa_output.platform-sound.HiFi__Speaker__sink
SPK_SAVE=$(get_vol "$SINK")
MASTER_SAVE=$(get_vol "$MASTER")
su -s /bin/sh "$RUNUSER" -c "XDG_RUNTIME_DIR=$XR pactl set-sink-volume $SINK ${VOL}%" 2>/dev/null
su -s /bin/sh "$RUNUSER" -c "XDG_RUNTIME_DIR=$XR pactl set-sink-volume $MASTER 100%" 2>/dev/null

# 临时静音其它播放流，避免音乐/提示音污染读数；结束时恢复
# 注意：必须排除 module-remap-sink 自己的输出流（否则会把整条通路掐掉）
OTHER_IDS=$(su -s /bin/sh "$RUNUSER" -c "XDG_RUNTIME_DIR=$XR pactl list short sink-inputs" 2>/dev/null \
            | grep -v 'module-remap-sink' | awk '{print $1}')
for i in $OTHER_IDS; do
    su -s /bin/sh "$RUNUSER" -c "XDG_RUNTIME_DIR=$XR pactl set-sink-input-mute $i 1" 2>/dev/null
done
restore_streams() {
    for i in $OTHER_IDS; do
        su -s /bin/sh "$RUNUSER" -c "XDG_RUNTIME_DIR=$XR pactl set-sink-input-mute $i 0" 2>/dev/null
    done
    [ -n "${SPK_SAVE:-}" ] && su -s /bin/sh "$RUNUSER" -c "XDG_RUNTIME_DIR=$XR pactl set-sink-volume $SINK $SPK_SAVE" 2>/dev/null
    [ -n "${MASTER_SAVE:-}" ] && su -s /bin/sh "$RUNUSER" -c "XDG_RUNTIME_DIR=$XR pactl set-sink-volume $MASTER $MASTER_SAVE" 2>/dev/null
}
trap restore_streams EXIT INT TERM

arecord -D hw:MEIZU20,2 -f S16_LE -r $SR -c 2 -d $((SECS+3)) "$MIC" >/dev/null 2>&1 &
AREC=$!
sleep 0.3
su -s /bin/sh "$RUNUSER" -c "XDG_RUNTIME_DIR=$XR pacat --playback --format=s16le --rate=$SR --channels=2 --device=$SINK $TONE" >/dev/null 2>&1
wait $AREC 2>/dev/null

if [ "$MODE" = "imd" ]; then
python3 - "$MIC" "$IMD_F1" "$IMD_F2" "$SR" <<'PY'
import wave, array, math, statistics, sys
path, f1, f2, sr = sys.argv[1], float(sys.argv[2]), float(sys.argv[3]), int(sys.argv[4])
try:
    w = wave.open(path)
except Exception as e:
    print("!! 录音不可读:", e); raise SystemExit(2)
b = array.array("h"); b.frombytes(w.readframes(w.getnframes()))
N = len(b)//2
W = int(sr*0.1)                      # 100 ms 窗
if N < 5*W:
    print("!! 录音太短"); raise SystemExit(2)

def amp_at(base, f):
    re = im = 0.0
    for i in range(W):
        v = b[2*(base+i)]
        ang = 2*math.pi*f*i/sr
        re += v*math.cos(ang); im -= v*math.sin(ang)
    return 2*math.hypot(re, im)/W

ks = range(3, max(4, N//W - 2))      # 跳过起播与结尾
A1 = statistics.median([amp_at(k*W, f1) for k in ks])
A2 = statistics.median([amp_at(k*W, f2) for k in ks])
if A1 < 20 or A2 < 20:
    print("RESULT: NO_SIGNAL (f1=%.1f f2=%.1f) —— 没出声/DSP 路径静音" % (A1, A2))
    raise SystemExit(1)
prods = [("H2(f1)", 2*f1), ("H3(f1)", 3*f1), ("IMD2 f2-f1", f2-f1), ("IMD2 f2+f1", f2+f1),
         ("IMD3 2f1+f2", 2*f1+f2), ("IMD3 2f2-f1", 2*f2-f1), ("IMD3 2f2+f1", 2*f2+f1), ("H2(f2)", 2*f2)]
out = []
P = {}
for name, f in prods:
    v = statistics.median([amp_at(k*W, f) for k in ks])
    P[f] = v
    out.append("%s %.1f" % (name, 20*math.log10(max(v,1e-9)/A2)))
im2 = 20*math.log10(max(P[f2-f1], P[f2+f1], 1e-9)/A2)
im3 = 20*math.log10(max(P[2*f1+f2], P[2*f2-f1], 1e-9)/A2)
print("   fund f1=%.1f f2=%.1f (carrier=7k)" % (A1, A2))
print("   products rel 7k carrier: " + "  ".join(out))
print("RESULT: IMD2 = %.1f dB  IMD3 = %.1f dB (rel carrier)" % (im2, im3))
PY
rc=$?
rm -f "$TONE" "$MIC"
exit $rc
fi

python3 - "$MIC" "$FREQ" "$SR" <<'PY'
import wave, array, math, statistics, sys
path, freq, sr = sys.argv[1], float(sys.argv[2]), int(sys.argv[3])
try:
    w = wave.open(path)
except Exception as e:
    print("!! 录音不可读:", e); raise SystemExit(2)
b = array.array("h"); b.frombytes(w.readframes(w.getnframes()))
N = len(b)//2
W = int(sr*0.1)                      # 100 ms 窗
if N < 5*W:
    print("!! 录音太短"); raise SystemExit(2)

def amp_at(base, f):
    re = im = 0.0
    for i in range(W):
        v = b[2*(base+i)]
        ang = 2*math.pi*f*i/sr
        re += v*math.cos(ang); im -= v*math.sin(ang)
    return 2*math.hypot(re, im)/W

ks = range(3, max(4, N//W - 2))      # 跳过起播与结尾
f1 = statistics.median([amp_at(k*W, freq) for k in ks])
tot = statistics.median([math.sqrt(sum(b[2*(k*W+i)]**2 for i in range(W))/W) for k in ks])
hs = {}
for m in range(2, 7):
    v = statistics.median([amp_at(k*W, freq*m) for k in ks])
    hs[m] = 20*math.log10(max(v, 1e-9)/max(f1, 1e-9))
if f1 < 20:
    print("RESULT: NO_SIGNAL (fund=%.1f) —— 没出声/DSP 路径静音" % f1)
    raise SystemExit(1)
fund = f1/math.sqrt(2)
thdn = 20*math.log10(math.sqrt(max(tot*tot - fund*fund, 0))/fund) if tot > fund else -99.0
h3 = hs[3]
print("   fund=%.1f  total_rms=%.1f" % (f1, tot))
print("   harmonics rel fund: " + "  ".join("H%d %.1f" % (m, hs[m]) for m in range(2, 7)))
verdict = "PASS" if (thdn <= -30 and h3 <= -40) else ("WARN" if thdn <= -20 else "FAIL")
print("RESULT: %s  THD+N = %.1f dB  H3 = %.1f dB" % (verdict, thdn, h3))
PY
rc=$?
rm -f "$TONE" "$MIC"
exit $rc
