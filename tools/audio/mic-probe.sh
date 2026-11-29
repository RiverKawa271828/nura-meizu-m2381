#!/usr/bin/env bash
# mic-probe.sh — 设备侧录音域探针（音频轮 2026-11-30 定型；跑在设备上）
#
# 用法: mic-probe.sh [tx|va|both]      # 默认 both
#
# 做三件事，每件都是本轮破案的关键判据：
#   1) 钉 TX 宏采集 DAPM 链（stock 通话配方；VA 域 = MM4 连接即可）
#   2) 采集并做**样本统计**（WAV 满长 ≠ 非零 —— 判据只认样本，AUDIO-METHOD §7）
#   3) 采集中密集采样 /proc/asound 的 state + hw_ptr ——
#      「到 RUNNING 但 hw_ptr 恒 0」= BE 无数据事件（区别于 open/trigger 失败）
#
# 坑册：
#   - MM3/MM4 连接控件（MultiMediaN Mixer）设 "1" 即可；cget 显示 on,off = 正常态
#     （route.sh 播放同族参照，勿置 1,1）
#   - VA_DEC0/TX_DEC1 Volume 是带 mute 的 dB 控件（-84dB 起），零值即静音 → 设 90
#   - arecord -c 1 会被拒（channels_min=1 但 hw 只接受 2）→ 一律 -c 2
#   - 别用 `apk info` 判状态（挂死/说谎），用 `apk policy`
set -u
MODE="${1:-both}"
CARD_ID=MEIZU20
RATE=48000
DUR=3

pin_tx() {
	amixer -c0 cset name="TX DEC1 MUX" MSM_DMIC   >/dev/null 2>&1
	amixer -c0 cset name="TX DMIC MUX1" DMIC1    >/dev/null 2>&1
	amixer -c0 cset name="TX_AIF1_CAP Mixer DEC1" on >/dev/null 2>&1
	amixer -c0 cset name="TX_DEC1 Volume" 90     >/dev/null 2>&1
	amixer -c0 cset name="TX_DEC0 Volume" 90     >/dev/null 2>&1
	local n
	n=$(amixer -c0 controls 2>/dev/null | grep "MultiMedia3 Mixer" | cut -d= -f1 | cut -d" " -f2)
	[ -n "${n:-}" ] && amixer -c0 cset numid="$n" 1 >/dev/null 2>&1
	echo "[pin] TX chain pinned (DEC1=MSM_DMIC DMIC_MUX1=DMIC1 AIF1_DEC1=on vols=90 mixer=$n)"
}

pin_va() {
	amixer -c0 cset name="VA DEC0 MUX" 0         >/dev/null 2>&1
	amixer -c0 cset name="VA DMIC MUX0" 1        >/dev/null 2>&1
	amixer -c0 cset name="VA_DEC0 Volume" 90     >/dev/null 2>&1
	local n
	n=$(amixer -c0 controls 2>/dev/null | grep "MultiMedia4 Mixer" | cut -d= -f1 | cut -d" " -f2)
	[ -n "${n:-}" ] && amixer -c0 cset numid="$n" 1 >/dev/null 2>&1
	echo "[pin] VA chain pinned (DEC0=0 DMIC_MUX0=1 vol=90 mixer=$n)"
}

probe() {
	local label="$1" dev="$2" pcm="$3"
	local out="/tmp/mic-probe-${label}.wav" err="/tmp/mic-probe-${label}.err"
	echo "== $label (hw:$CARD_ID,$dev) =="
	( arecord -D "hw:$CARD_ID,$dev" -f S16_LE -r $RATE -c 2 -d "$DUR" "$out" >"$err" 2>&1 & )
	local i st
	for i in $(seq 1 30); do
		st=$(grep -E "^state:|^hw_ptr" "/proc/asound/$CARD_ID/pcm${pcm}c/sub0/status" 2>/dev/null | tr '\n' ' ')
		[ -n "$st" ] && echo "  [$i] $st"
		sleep 0.2
	done
	echo "  arecord: $(tail -1 "$err" 2>/dev/null)"
	# 样本统计（判据本体）
	python3 - "$out" <<'PY'
import sys, wave, struct
try:
    w = wave.open(sys.argv[1]); n = w.getnframes()
    d = w.readframes(min(n, 48000 * 3))
    v = struct.unpack("<%dh" % (len(d) // 2), d) if d else ()
    nz = sum(1 for x in v if abs(x) > 50)
    mx = max((abs(x) for x in v), default=0)
    print(f"  samples: frames={n} nonzero>50={nz} max={mx}")
    print("  verdict:", "NONZERO=OK" if nz else "ALL-ZERO")
except Exception as e:
    print("  samples: n/a", e)
PY
}

case "$MODE" in
	tx)   pin_tx; probe tx 2 2 ;;
	va)   pin_va; probe va 3 3 ;;
	both) pin_tx; probe tx 2 2; pin_va; probe va 3 3 ;;
	*) echo "usage: $0 [tx|va|both]"; exit 2 ;;
esac
