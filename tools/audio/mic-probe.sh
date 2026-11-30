#!/bin/sh
# mic-probe.sh — 设备侧录音探针（2026-12-01 收官版：生产单采集链）
#
# 用法: mic-probe.sh [秒数]        # 默认 4
#
# 现役生产链（tplg 4f1f5efd）：MM3 → TX_CODEC_DMA_TX_3 BE，codec = lpass_vamacro，
# 设备子图 intf = LPAIF VA / CODEC_INTF_IDX TX0。采集 PCM = hw:MEIZU20,2。
#
# 钉值（= 已验证出非零样本的组合）：
#   VA DEC0 MUX = 0 (VA_DMIC) / VA DMIC MUX0 = 2 (DMIC1) / VA_DEC0 Volume = 90
#   VA_AIF1_CAP Mixer DEC0 = on / MultiMedia3 Mixer = 1
#
# 判据：样本统计（|s|>50 的非零计数），WAV 满长 ≠ 有声音。
# 关键前提：qcom,dmic-sample-rate = 2400000（stock TX 录音值，DIV4 → 2.4MHz）；
# 600k（VA 属性值）下全零 —— 见 AGENTS「音频 P1.5 收官档」。
set -u
DUR="${1:-4}"
CARD_ID=MEIZU20
OUT=/tmp/mic-probe.wav

amixer -c0 cset name="VA DEC0 MUX" 0 >/dev/null 2>&1
amixer -c0 cset name="VA DMIC MUX0" 2 >/dev/null 2>&1
amixer -c0 cset name="VA_DEC0 Volume" 90 >/dev/null 2>&1
amixer -c0 cset name="VA_AIF1_CAP Mixer DEC0" on >/dev/null 2>&1
n=$(amixer -c0 controls 2>/dev/null | sed -n 's/^numid=\([0-9]*\).*MultiMedia3 Mixer.*/\1/p')
[ -n "${n:-}" ] && amixer -c0 cset numid="$n" 1 >/dev/null 2>&1
echo "[pin] VA DEC0=VA_DMIC DMIC_MUX0=DMIC1 vol=90 AIF1_DEC0=on MM3_mixer=${n:-?}"

arecord -D "hw:$CARD_ID,2" -f S16_LE -r 48000 -c 2 -d "$DUR" "$OUT" >/tmp/mic-probe.log 2>&1
echo "  arecord: $(tail -1 /tmp/mic-probe.log 2>/dev/null)"

python3 - "$OUT" <<'PY'
import sys, wave, struct
try:
    w = wave.open(sys.argv[1]); n = w.getnframes()
    d = w.readframes(n)
    v = struct.unpack("<%dh" % (len(d) // 2), d) if d else ()
    nz = sum(1 for x in v if abs(x) > 50)
    mx = max((abs(x) for x in v), default=0)
    print(f"  samples: frames={n} nonzero>50={nz} max={mx}")
    print("  verdict:", "NONZERO=OK" if nz else "ALL-ZERO")
except Exception as e:
    print("  samples: n/a", e)
PY
