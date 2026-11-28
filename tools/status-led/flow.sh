#!/bin/sh
# flow v2 — 流光（彗星头 + 衰减尾，顺时针 1→6）· 状态灯 ⓕ 研究线
# 映射（135 轮用户数灯校准）：灯1=B:L1 灯2=A:L3 灯3=B:L2 灯4=A:L1 灯5=B:L3 灯6=A:L2
# A/B 锚 = DT master 地址（总线号跨 boot 会漂，master 稳定）：A=i2c@98c000 B=i2c@988000
# 用法：flow.sh [head_code] [step_sec] [loops]    默认 0x02 0.06 30
# v2 眼判迭代：①亮度减半（头 0x08→0x04，尾 04/02/01→03/02/01 保持四级）
#   ②连贯性：v1 每步 6 次 $(lvl) 子进程 fork（busybox 每次 ~5-10ms）= 卡顿主源，
#   改 lvl() 函数内联写全局 C = 零 fork；步进 0.12→0.09
# v3 眼判迭代（定版方向）：连贯性判死（6 珠 = 6 空间采样点，硬上限，交叉渐变
#   无兑换价值；C 版只留给呼吸线）——只打磨亮度：头 0x04→0x02，尾并档压暗
#   （03/02/01 三级在低电流下人眼不可分 → 01/01/灭，头尾对比 2:1）+ 步进 0.09→0.06
# v4：头 0x02→0x01（17.6mA = 电流码地板）+ 尾收单颗跟随（01/灭/灭）= 彗星形状
#   不碰未知寄存器的最暗形态。寄存器全图（135+ i2cdump 活体，两芯全等）：
#   0x02=01 0x09=09 0x0A=0F 0x0B=08 0x0E=18 其余 00；无一眼可识别的全局调光键，
#   sub-17.6mA 调光候选 = 0x09/0x0A/0x0B/0x0E 逐寄存器翻转眼判矩阵（0x01 仍嫌亮才触发）
# 前置：脚本自做（rmmod leds_sy7808；INT/TERM/EXIT trap 收尾 = 两芯全灭 + modprobe 回装）
HEAD=${1:-0x01}; STEP=${2:-0.06}; LOOPS=${3:-30}
T1=0x01; T2=0x00; T3=0x00

find_bus() { # master 地址尾段（98c000/988000）-> 现役 bus 号
	for d in /sys/bus/i2c/devices/*-0063; do
		[ -e "$d" ] || continue
		case $(readlink "$d/of_node" 2>/dev/null) in
		*i2c@"$1"/*) n=${d##*/}; echo "${n%%-*}"; return ;;
		esac
	done
}

apply_chip() { # bus codeL1 codeL2 codeL3（torch mode bit3 常驻；L3 使能走 0x05 bit7）
	local b=$1 en=0x08 l3=0
	[ "$2" != 0 ] && en=$((en | 1))
	[ "$3" != 0 ] && en=$((en | 2))
	[ "$4" != 0 ] && l3=0x80
	i2cset -y $b 0x63 0x01 $en
	i2cset -y $b 0x63 0x05 $l3
	i2cset -y $b 0x63 0x06 $2
	i2cset -y $b 0x63 0x07 $3
	i2cset -y $b 0x63 0x08 $4
}

lvl() { # 环上距离 -> C：0=头 1..3=尾三级衰减 其余灭（零 fork，结果走全局 C）
	C=0
	case $1 in
	0) C=$HEAD ;;
	1) C=$T1 ;;
	2) C=$T2 ;;
	3) C=$T3 ;;
	esac
}

A_BUS=$(find_bus 98c000); B_BUS=$(find_bus 988000)
[ -n "$A_BUS" ] && [ -n "$B_BUS" ] || { echo "ERROR: sy7808 两芯没探齐 (A=$A_BUS B=$B_BUS)" >&2; exit 1; }
echo "chips: A=bus$A_BUS(98c000) B=bus$B_BUS(988000)  head=$HEAD tail=$T1/$T2/$T3 step=${STEP}s loops=$LOOPS"

cleanup() {
	apply_chip "$A_BUS" 0 0 0 2>/dev/null
	apply_chip "$B_BUS" 0 0 0 2>/dev/null
	modprobe leds_sy7808 2>/dev/null && echo "cleanup: lamps off + driver back"
}
trap cleanup INT TERM HUP EXIT

grep -q '^leds_sy7808' /proc/modules 2>/dev/null && { rmmod leds_sy7808 && echo "rmmod leds_sy7808 ok"; }

apply_chip "$A_BUS" 0 0 0
apply_chip "$B_BUS" 0 0 0

step=0
while [ $step -lt $LOOPS ]; do
	h=0
	while [ $h -le 5 ]; do
		lvl $h;                   b1=$C # 灯1 = B L1
		lvl $(((h - 2 + 6) % 6)); b2=$C # 灯3 = B L2
		lvl $(((h - 4 + 6) % 6)); b3=$C # 灯5 = B L3
		lvl $(((h - 3 + 6) % 6)); a1=$C # 灯4 = A L1
		lvl $(((h - 1 + 6) % 6)); a3=$C # 灯2 = A L3
		lvl $(((h - 5 + 6) % 6)); a2=$C # 灯6 = A L2
		apply_chip "$A_BUS" $a1 $a2 $a3
		apply_chip "$B_BUS" $b1 $b2 $b3
		sleep $STEP
		h=$((h + 1))
	done
	step=$((step + 1))
done
echo "flow done"
