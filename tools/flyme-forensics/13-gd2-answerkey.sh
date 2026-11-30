#!/system/bin/sh
# 13-gd2-answerkey.sh — GD2 答案键抓取（一百三十九轮定谳后的 Flyme 窗主件）
# 前置（宿主侧完成）：
#   a. i2c-dev 桥件：stock 内核 CONFIG_I2C_CHARDEV 未设（config.gz 实证），需先
#      对 stock 5.15.119（vermagic=5.15.119-g22235541249b-dirty SMP preempt
#      mod_unload modversions aarch64，camera.ko 实测）编 i2c-dev.ko（或一体化
#      GD2 dumper 模块，见排面）——CRC 墙 = CONFIG_MODVERSIONS=y，必须用 stock
#      同源码树 + config.gz（flyme-forensics-20261128/forensics/misc/config.gz）。
#      备选通道 = stock KMD CAM_DBG 日志mask 放大（只见写不见读）+ camx debugfs
#      错误路径 dump（127 轮判词：错误触发型）。
#   b. 静态 i2ctransfer（若走 i2c-dev 路线；00 脚本同款交叉编译）+ adb push。
# 窗内操作：用户开 stock 相机切前摄（START_DEV s5kgd2sp03），脚本循环采样流中
#   寄存器态。对照侧：拍完一张静止后停流再采一轮（泊车态对照）。
# 用法: su -c "sh 13-gd2-answerkey.sh <TAG>"
TAG="${1:-gd2-key}"
OUT=/data/local/tmp/forensics
D="$OUT/$TAG"
mkdir -p "$D"
date > "$D/meta.txt"; id >> "$D/meta.txt" 2>&1

# 0) 桥件健康检查（没有 /dev/i2c-* = 桥没装上，先停下别烧窗口）
: > "$D/i2c-devs.txt"
for d in /dev/i2c-*; do
	[ -e "$d" ] && echo "$d $(basename $(readlink -f /sys/class/i2c-dev/$(basename $d)/device 2>/dev/null) 2>/dev/null)" >> "$D/i2c-devs.txt"
done
NDEV=$(grep -c i2c "$D/i2c-devs.txt" 2>/dev/null)
echo "i2c-dev adapters: $NDEV" >> "$D/meta.txt"
if [ "$NDEV" = "0" ]; then
	echo "NO I2C DEV BRIDGE — run insmod first" >> "$D/meta.txt"
	exit 1
fi

# 1) GD2 所在 CCI 适配器识别（cci1 m1；逐总线 i2cdetect 探 0x10/0x20）
: > "$D/bus-scan.txt"
for b in /dev/i2c-*; do
	echo "== $b" >> "$D/bus-scan.txt"
	i2cdetect -y -r ${b#/dev/i2c-} 2>/dev/null | tail -8 >> "$D/bus-scan.txt"
done

# 2) 寄存器族采样（循环 6 轮 × 5s，覆盖流建立→稳态→（若用户停流）泊车）
# GD2 = 16-bit addr / 16-bit data；-f 必加（camx 持有总线）
# 族：stream/lane/故障态/PLL/曝光/窗口-触发
REGS="0100 0104 0106 010a 0110 0112 0114 0116 0136 0202 0204 020a 0300 0302 0304 0306 0308 030a 030c 030e 0310 0312 0320 0340 0342 6010 6028 602a 6f12 6f18"
BUS=99   # 占位：由第 1 步 bus-scan 定谳后手改或环境变量传入
BUS="${GD2BUS:-$BUS}"
t=0
while [ $t -lt 6 ]; do
	F="$D/regs-t$t.txt"
	echo "== sample t$t $(date +%T)" > "$F"
	for r in $REGS; do
		hi=${r%??}; lo=${r#??}
		v=$(i2ctransfer -f -y $BUS w2@0x10 0x$hi 0x$lo r2 2>/dev/null)
		echo "0x$r = $v" >> "$F"
	done
	dmesg | tail -40 >> "$F" 2>/dev/null
	sleep 5
	t=$((t + 1))
done

# 3) 会话时间线（START_DEV/STOP + camx 状态）
dmesg > "$D/dmesg-final.txt" 2>/dev/null
grep -iE "s5kgd2|CAM_START_DEV|CAM_STOP_DEV|CAM_ACQUIRE|csiphy4|cci" \
	"$D/dmesg-final.txt" > "$D/dmesg-gd2.txt" 2>/dev/null

# 4) 待机对照（用户关掉相机后跑）
echo "IDLE-CONTROL: 请关闭相机后执行 sh $0 ${TAG}-idle 复采一轮（泊车态对照基线）" >> "$D/meta.txt"
echo done > "$OUT/$TAG.done"
