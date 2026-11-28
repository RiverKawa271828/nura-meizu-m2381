#!/bin/sh
# breath v2 — 呼吸灯（全 6 灯同频，抖动插值连续渐变）· 状态灯 ⓕ 研究线
# v1 眼判（135+）：连贯性不佳 + 峰砍半 → v2 = 时间抖动（Bresenham 误差扩散）：
#   亮度值以 1/16 码为分辨率（PEAK16），每帧发射 floor/ceil 交替 = 等效半档亮度；
#   谷部禁 0↔1 抖动（30Hz 帧率下会成 ~7Hz 可见闪烁）→ 地板钉 FLOOR16（默认 1 码）
# 峰默认 24/16 = 1.5 码 ≈ 26mA（v1 的 0x03=53mA 砍半）；波形 = 抛物线近似正弦
# 帧率账：SY7808 无寄存器地址自增（i2ctransfer 块写 3 字节全落首寄存器，135+ 实测）
#   → 每帧 6 次 i2cset ≈ 15ms + sleep = 帧率 ~30Hz 地板；µs 级平滑 = C 版（候补）
# 用法：breath.sh [peak_16th] [sleep_sec] [loops] [floor_16th]  默认 24 0.015 12 16
PEAK=${1:-24}; STEP=${2:-0.015}; LOOPS=${3:-12}; FLOOR=${4:-16}
N=20 # 半周期帧数

find_bus() { # master 地址尾段（98c000/988000）-> 现役 bus 号
	for d in /sys/bus/i2c/devices/*-0063; do
		[ -e "$d" ] || continue
		case $(readlink "$d/of_node" 2>/dev/null) in
		*i2c@"$1"/*) n=${d##*/}; echo "${n%%-*}"; return ;;
		esac
	done
}

apply_all() { # code -> 两芯 L1/L2/L3 torch 电流同码
	i2cset -y $A_BUS 0x63 0x06 $1
	i2cset -y $A_BUS 0x63 0x07 $1
	i2cset -y $A_BUS 0x63 0x08 $1
	i2cset -y $B_BUS 0x63 0x06 $1
	i2cset -y $B_BUS 0x63 0x07 $1
	i2cset -y $B_BUS 0x63 0x08 $1
}

enables_all() { # 1=全使能(torch mode bit3+L1+L2+L3) 0=全灭
	for b in $A_BUS $B_BUS; do
		if [ "$1" = 1 ]; then
			i2cset -y $b 0x63 0x01 0x0B
			i2cset -y $b 0x63 0x05 0x80
		else
			i2cset -y $b 0x63 0x01 0x00
			i2cset -y $b 0x63 0x05 0x00
		fi
	done
}

A_BUS=$(find_bus 98c000); B_BUS=$(find_bus 988000)
[ -n "$A_BUS" ] && [ -n "$B_BUS" ] || { echo "ERROR: sy7808 两芯没探齐 (A=$A_BUS B=$B_BUS)" >&2; exit 1; }
echo "chips: A=bus$A_BUS(98c000) B=bus$B_BUS(988000)  peak=$PEAK/16 floor=$FLOOR/16 step=${STEP}s loops=$LOOPS"

cleanup() {
	apply_all 0 2>/dev/null
	enables_all 0 2>/dev/null
	modprobe leds_sy7808 2>/dev/null && echo "cleanup: lamps off + driver back"
}
trap cleanup INT TERM HUP EXIT

grep -q '^leds_sy7808' /proc/modules 2>/dev/null && { rmmod leds_sy7808 && echo "rmmod leds_sy7808 ok"; }

apply_all $((FLOOR / 16))
enables_all 1

# 半周期亮度表（1/16 码，抛物线 i(2N-i)/N² 近似正弦）
TABLE=""
i=0
while [ $i -le $N ]; do
	TABLE="$TABLE $((FLOOR + (PEAK - FLOOR) * i * (2 * N - i) / (N * N)))"
	i=$((i + 1))
done
i=$((N - 1))
while [ $i -ge 1 ]; do
	TABLE="$TABLE $((FLOOR + (PEAK - FLOOR) * i * (2 * N - i) / (N * N)))"
	i=$((i - 1))
done

n=0
while [ $n -lt $LOOPS ]; do
	acc=0
	for v in $TABLE; do # Bresenham 误差扩散：发射整数码，余量滚存
		acc=$((acc + v))
		apply_all $((acc / 16))
		acc=$((acc - acc / 16 * 16))
		sleep $STEP
	done
	n=$((n + 1))
done
echo "breath done"
