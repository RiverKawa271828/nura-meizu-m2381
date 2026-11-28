# 魅族 20 环形闪光灯（6 珠）点亮指南

> 环闪 6 颗白光 LED = 双 SY7808 芯片（各 3 个电流 sink），**每颗灯可独立开关、
> 独立调电流**。本文 = 从零点亮一颗灯珠的完整操作手册（2026-11-29 活体仲裁全档，
> 一百三十五轮；演示件 `chase.sh` 走马灯已实机眼判）。
>
> ⚠ 本文用户态路径 = **实验用途**（调试/灯效玩票）；手电筒/相机闪光日用请走
> 内核驱动（`/sys/class/leds/white:flash_1`、`white:flash_2`，见 §7）。

## 1 · 硬件拓扑

- 两颗 SY7808，I2C 地址同 **0x63**，各挂一条 CCI 子总线：
  - **A 芯**：`bus5` @0x63（本 boot 实测；见 §2 总线漂移坑）
  - **B 芯**：`bus6` @0x63
- 物理灯位：六边形顶点，**顶=1、底=4，顺时针 1→6**；A 芯挂 {2,4,6}、B 芯挂 {1,3,5}（B,A,B,A,B,A 交错环绕 = 天生走马灯布局）
- 共用 EN 线 = tlmm gpio49（驱动 probe 时拉高；用户态直写**不需要动 EN**，驱动卸载后引脚保持 out-high，实测可用）
- 灯电流由 SY7808 内部 boost 供电——**不在任何 PMIC 轨**，无软件供电开关

### 灯位 ↔ 寄存器映射（★用户数灯校准；两芯对称贴装，A 芯 sink 顺序与 B 镜像）

| 物理灯 | 芯 | sink | 使能位 | torch 电流寄存器 |
|---|---|---|---|---|
| **1** | B (bus6) | L1 | 0x01 **bit0** | 0x06 |
| **2** | A (bus5) | L3 | 0x05 **bit7** | 0x08 |
| **3** | B (bus6) | L2 | 0x01 **bit1** | 0x07 |
| **4** | A (bus5) | L1 | 0x01 bit0 | 0x06 |
| **5** | B (bus6) | L3 | 0x05 bit7 | 0x08 |
| **6** | A (bus5) | L2 | 0x01 bit1 | 0x07 |

## 2 · 前置操作

```sh
# ① 找两颗芯片所在的 i2c 总线号（★跨 boot 会漂移，勿写死，每次现探）
ls /sys/bus/i2c/devices/ | grep 0063      # 例：5-0063 6-0063 → bus5/bus6

# ② 卸掉内核驱动（leds class 无 fd 引用，秒卸）——否则驱动 regmap 缓存
#    与你的直写打架；用完记得 modprobe 回装（§7）
rmmod leds_sy7808

# ③ 工具：i2cset/i2cget（i2c-tools，pmOS 可装）
```

## 3 · 寄存器地图（SY7808，byte 协议，8-bit 地址 8-bit 值）

| 寄存器 | 写法 | 语义 |
|---|---|---|
| 0x01 | `0x08 \| sink位` | **使能 + 模式**：bit3 = torch mode（常驻）；bit0 = sink L1 使能；bit1 = sink L2 使能；bit2/bit3 同置（0xC）= **flash 模式** |
| 0x05 | 见下 | 双功能：**bit7 = sink L3 使能**；bits[6:0] = L3 flash 电流码（torch 粒度） |
| 0x06 | code | sink L1 **torch** 电流码 |
| 0x07 | code | sink L2 torch 电流码 |
| 0x08 | code | sink L3 torch 电流码 |
| 0x03/0x04 | code | L1/L2 **flash** 电流码（30 级 ×35.175mA） |
| 0x0A | 0x0F | CFG（stock init 值，勿改） |
| 0x00 / 0x09 / 0x0B-0x0F | — | **未探区**（勿写；datasheet 不在档，地图全靠活体仲裁） |

**电流码换算（torch 粒度，60 级）**：`code = clamp(电流mA × 100 / 1758, 1, 60) − 1`
即每级 ≈ 17.58 mA，code 上限 59。

### 模式语义（★活体仲裁翻案，勿信旧档）

- **torch = 0x8（单 BIT3）**；**flash = 0xC（BIT2|BIT3）**
- ⚠ 早期档案（133 轮 REA）写的 "torch=0xC / flash=0x8" 是**反的**，已由用户态寄存器矩阵 + m2391 stock 源码双重翻案
- ⚠ **flash 模式（0xC）不置 0x05 bit7 时，芯片会自动把 mode 位摘除**（写 `0x0F` 回读变 `0x03`，稳定可复现）——flash 必须先臂 `0x05 |= 0x80`
- ⚠ 0x01 的高 4 位（0xC0 等）**勿置位**——实测写 `0xCF` 会被芯片保护摘位；驱动用 read-modify-write 只动低 4 位是有原因的

## 4 · 电流与安全限制（★实测边界，含翻车实录）

| code | 电流/珠 | 定性 |
|---|---|---|
| 1 | 17.6 mA | **低亮档**（状态灯/走马灯用这个；17.6mA 是寄存器最低非零档） |
| 8 | ~140 mA | 中档 |
| 16 | ~299 mA | **stock 手电筒真值**（FDT：torch 300mA/chip）——长亮安全上限 |
| 28 | ~500 mA | stock 闪光真值（flash 档，仅瞬闪 400ms） |
| 59 | ~1 A | ⛔ **禁用**：秒级触发芯片过温保护自动灭灯（见下） |

**过温保护实录**：code 59 点亮后数秒内芯片自动清 mode 位熄灭（寄存器读回实证
`0x01: 0x0F → 0x03`）——"亮一下就灭"不是写错，是保护电路。环闪 LED 无独立
规格书在档，**长亮一律 ≤ code 16（300mA stock 真值）**；瞬时闪光用 flash 档
且给 400ms 超时（stock 语义）。

**驱动侧的电流钳**：leds class 节点 `max_brightness = 17`（DT
`led-max-microamp = 300000` 钳的）——向 brightness 写 60 会直接 `-EINVAL`，
这不是 bug 是保护。

## 5 · 最小示例：点亮一颗灯（灯 1，低亮）

```sh
BUS=6   # 灯 1 = B 芯；写之前先跑 §2 的现探命令确认总线号！

# init（照抄 stock 序列：全清 + CFG）
i2cset -y $BUS 0x63 0x01 0x00
i2cset -y $BUS 0x63 0x0A 0x0F
i2cset -y $BUS 0x63 0x06 0x01; i2cset -y $BUS 0x63 0x07 0x01; i2cset -y $BUS 0x63 0x08 0x01
i2cset -y $BUS 0x63 0x05 0x00

# 点灯 1 = B 芯 sink L1：torch mode (BIT3) + L1 使能 (bit0) = 0x09
i2cset -y $BUS 0x63 0x01 0x09

# 熄灭（mode 保留、通道清零）
i2cset -y $BUS 0x63 0x01 0x08
```

要点：
- **单点亮一颗 = mode bit 常驻 + 该 sink 使能位，其余使能位必须清零**
- 点 L3（灯 2/5）= `0x01 = 0x08`（mode only）+ `0x05 |= 0x80`；熄 = `0x05 &= ~0x80`
- 电流码在 0x06/07/08 各 sink 独立——调亮度改对应寄存器即可
- 两芯全同规格，A/B 总线各写一份即控制两组灯

## 6 · 走马灯（现成件）

```sh
sh chase.sh 01 0.15    # code=01（17.6mA 低亮）步进 0.15s，顺时针 1→6 追逐
# 参数：$1=电流码(hex) $2=步进秒；Ctrl-C 停止后手动清 0x01/0x05 归零
```

脚本序列 = 灯1(b6 bit0)→灯2(b5 L3)→灯3(b6 bit1)→灯4(b5 bit0)→灯5(b6 L3)→灯6(b5 bit1)
（映射见 §1 表；**勿按"B,A,B,A + L1/L2/L3 顺序"想当然**——A 芯 sink 顺序镜像，
首版想当然跑出了 1 4 3 6 5 2 的乱序实录）。

## 7 · 驱动路径（日用正道）

内核驱动（本仓 fork `drivers/leds/flash/leds-sy7808.c`，r152 起 = 正确形态）：

```sh
# torch（6 珠齐亮，300mA 钳死）：
echo 17 > /sys/class/leds/white:flash_1/brightness   # A 芯
echo 17 > /sys/class/leds/white:flash_2/brightness   # B 芯
echo 0  > .../brightness                              # 关

# 闪光（strobe，500mA×400ms 自动灭，亮度明显高于 torch）：
echo 500000 > /sys/class/leds/white:flash_1/flash_brightness
echo 500000 > /sys/class/leds/white:flash_2/flash_brightness
echo 1      > /sys/class/leds/white:flash_1/flash_strobe
echo 1      > /sys/class/leds/white:flash_2/flash_strobe
```

- `white:flash`（无后缀）= **pmic flash LED 死节点**（写不亮，勿用）
- `white:flash_1/2` = 两颗 SY7808；`max_brightness = 17`
- 用户态直写完记得 `modprobe leds_sy7808` 恢复驱动（手电筒/相机闪光依赖它）

## 8 · 踩坑实录（翻过车的地方）

1. **mode 位被芯片摘**：写 0xC（flash）不置 0x05 bit7 → 回读 mode 位归零。灯"亮一下就灭"先查这个，再查过温（§4）。
2. **1A 档过温秒灭**：code 59 长亮 = 芯片保护，非软件 bug。长亮上限 = code 16。
3. **0x01 高位污染**：直写 0xCF（带 0xC0）触发保护摘位；只动低 4 位。
4. **max_brightness=17 ≠ 255**：写超限值 EINVAL——是 DT 电流钳，别"修"它。
5. **总线号漂移**：cci 子总线编号跨 boot 变（历史 0-0063/1-0063 → 本 boot 5/6）；永远现探 `*-0063`。
6. **驱动在位时勿直写**：regmap 缓存会与寄存器实际值脱节（驱动后写可能覆盖你的灯效）；先 rmmod，用完 modprobe。
7. **EN 线勿动**：gpio49 由驱动管理；卸驱动后它保持 out-high，直写无需碰它，也别往 sysfs export 它（会被 pinctrl 占用拒导出）。

## 9 · 状态灯轮（ⓕ）路线（2026-11-28 大幅推进）

~~渐变/呼吸（软件 PWM 判词可行）~~ **✅ 已交付 C 引擎**；~~systemd 开机自检灯效~~
**✅ 已交付（ringlight-boot.service，见 §10）**。剩余：驱动 sink 拆分（每 sink
独立 leds 节点）→ plasma「状态灯」app（含灯语自检编码）。

## 10 · meizu20-tools — LED 环效果引擎 + GUI + 开机动画（✅ 2026-11-28 收官）

**独立 apk 包 `meizu20-tools`**（`device/downstream/meizu20-tools`，0.2.0；随镜像
自带[device r90 depends] + `apk add -u meizu20-tools` 单独升级）。应用名
**Meizu20-Tools**（用户命名，以后加其他功能）；LED 模块二进制仍叫 `ringlight`。

```sh
ringlight chase | flow | breath   # 演示跑（Ctrl-C 停，退出自动清灯+调用方 modprobe）
ringlight mode breath             # 选开机模式（root CLI，写 /etc/default/ringlight）
ringlight boot                    # 开机形态（graphical.target 后 10s 熄灯）
ringlight off                     # 手动熄灯保险
ringlight-gui                     # GUI（普通用户，抽屉图标 = Meizu20-Tools）
```

- **GUI** = Kirigami 6 + FormCard 两级页（r7 重构，plasma-settings 同款样式；
  kirigami/kirigami-addons 随 plasma-mobile 栈在机，APKBUILD 已挂 depends）：
  gui/Main.qml 主菜单 = 工具入口列表（后续工具加一个 FormButtonDelegate 即
  可），灯光秀 = gui/LightShowPage.qml 二级页（状态横幅 + Boot animation 卡 +
  Power 卡），main.cpp 薄壳只改了 QML load 路径。二级页内交互：点行 = 预览
  10s（不改选择，11s 后自动恢复选中态写入），行尾 Switch = 开机模式（互斥，
  `Qt.binding` 重挂防解绑），Lights off = Power 卡按钮。**特权桥（r6 重构）= pkexec 根助手
  `led-helper` + 自定义 polkit action `org.meizu20.tools.led-control`
  （auth_admin 每次都弹密码——用户拍板：开/关都要密码防误触）**：arm = 写 mode
  文件 + enable + restart；off = 写 "off" + disable + stop（master 关，跨重启
  保持暗）。UI 状态只认密码成功后的回执（Q_PROPERTY bootMode + NOTIFY，QML
  不在 load 期调 ringctl 方法——旧版 load 期绑定报 `TypeError: of null`）。
  点行预览免密（50-ringlight.rules 仅放行本 unit restart + 活跃本地会话）。
  unit 自身 polkit enable/disable 不可按 unit 精确放行（manage-unit-files
  的 unit 属性不可靠，journal boot -1 12:33:08 拒绝实录）= 不用。
- **开机完成定义** = `graphical.target` active（0.7s 轮询）+ 10s 熄灯；
- **三层防长亮** = daemon 300s 硬顶 + unit `RuntimeMaxSec=600` + `ExecStopPost`
  无条件 modprobe 回装（任何死法终态 = 灯灭 + 闪光灯通道完好）；
- 活体实录：`systemctl start ringlight-boot` → flow 亮 10s → exit clean →
  Deactivated successfully → DRIVER-BACK（graphical 已 active 态实测）。

### ★寄存器语义（135+2 大翻案，全引擎的根基）

**寄存器 V 的电流 = (V+1)×17.58mA——寄存器 0 = 17.58mA 最低档，不是零！**
灭灯唯一正路 = **清使能位**（0x01 b0/b1、0x05 b7）或摘 mode 位（0x01 b3）。
引擎 codes[] 全部为「档位」语义：0 = 禁用 sink，L≥1 = 寄存器 L-1。
早期版本把寄存器 0 当 off = 全部「灭灯」实际 17.6mA 常亮 → 流光无对比、
呼吸无黑暗、历次「太亮」判词的半数根因（§4 表与 §3 公式为准）。

### 效果定版参数（眼判迭代终态）

- **chase** = 对径双珠 level 1（用户拍板从单珠改对称双珠），120ms/步；
- **flow** = 头 level 2（35.2mA）+ 双尾 level 1 + **三颗真灭**分隔（「尾部留一颗
  熄灭」眼判 ✅；连贯性判词 = 6 珠空间采样点硬上限）；
- **breath v8** = 16 采样正弦 100ms/步（level 1↔4 四舍五入）+ 档间奇偶混合帧
  （空间抖动砍半每级跳变）+ **无真灭段**（用户判「突然灭灯扎眼」→ 谷底改为
  单对波灭浅 dip，环总亮度 -1/3 从不触零）+ 停止路径分组波灭渐收。
  迭代坟场：v2 PWM 125Hz 深调制（用户 PWM 敏感，闪）；v3 +暗谷驻留（灭灯
  突兀）；v4 400Hz pthread 并行（更闪，判死）→ v5+ 采步恒流 = 零 PWM 路线。
- 通知灯丝滑的本质 = 硬件 kHz PWM；SY7808 无硬件引擎（0x09/0A/0B/0E 翻转
  矩阵活体：亮度零变化；0x0E 只读、0x09 高位锁）。真丝滑域 = 内核态 hrtimer
  PWM 驱动（绕用户态 0.53ms/写墙）= ⓕ 驱动线候补。

### 闪光灯小测试（meizu20-tools 一键体检）

各效果天然覆盖闪光灯硬件的不同路径，可作为到手/刷机后的快速自检：

| 命令 | 体检覆盖 |
|---|---|
| `ringlight chase` | 全部 6 sink 逐个使能位 + 恒流路径（对称双珠巡游） |
| `ringlight flow` | 档位对比度（3/2/1 三级拖尾 + 3 颗真灭 = 使能位双向切换） |
| `ringlight breath` | 全梯 8 档电流 + 对称快扫（升/降线性度，L8=140.5mA 短顶点） |
| `ringlight alternate` | 双芯片分组交替（1/3/5=B 芯 ↔ 2/4/6=A 芯，芯片级切换） |
| `ringlight breath2` | 反相分组对比度（135↔246 交错，峰值 L6） |
| `ringlight random` | 随机寻址 + 最低档恒流（路由器式） |
| `ringlight dice` | 一次性序列全链（3s 翻滚 → 闪三下 → 定格 5s → 自退，journal `dice = N` 判值） |

全亮路径另见 §7 驱动 torch（300mA 钳）。灯序异常 → §1 映射表；某颗不亮 →
该 sink 使能位/接线；整体不亮 → EN/驱动状态（§2）。

### 构建/时序要点（翻过车记录）

- **abuild 会清 `$srcdir`**（默认 = `$startdir/src`，直删源码树！）：APKBUILD 必须
  把 `srcdir`/`builddir` 重定位到专用 scratch 目录（135+ 实毁一次，tar 恢复）。
- **呼吸节拍**：i2c 单写 ≈0.53ms（100kHz），满 6 写帧 1.9~3.2ms → 用户态 PWM
  上限 ~125Hz（深调制 = PWM 敏感眼必闪）；`usleep` 粒度粗（曾致 5.5 倍慢 +
  追帧突发）→ 步进帧节奏 = CLOCK_MONOTONIC 绝对时间表 + 混合睡眠/自旋。
- **寄存器全图**（i2cdump 活体，两芯全等）：0x02=01 0x09=09 0x0A=0F 0x0B=08
  0x0E=18 其余 00；无全局调光键（§3 未探区结论收窄为「翻转矩阵判死」）。
- **开局爆亮根修（r9）**：旧引导 `enables_set(1)` 在效果首帧前全 sink 使能，
  亮度 = 寄存器里**上一次残留的电流码**（torch-mirror 还芯重放 torch 17 ≈
  300mA / 呼吸峰值残留）→ 残留谁高谁爆亮（135 轮「全亮同帧」判词只见到 L1
  残留的温和形态）。修 = 引导改 `enables_set(0)` + `torch_gate(1)`（从全暗
  出发、只立模式位，sink_set 先写电流后开使能 → 对残留免疫）；顺修 random
  `c[]` 首轮未初始化 UB（未选中灯显式写 0）。实弹验证 = 播种全 sink 残留
  17 + 10Hz 采样：全程零条「使能亮+电流 17」，首帧前 0x01=0x08（暗）。
  顺手小坑：probe 后节点名 = `white:flash_1/2`，`grep -c sy7808` 永远 0。
- **骰子 + 摇动联动（r10/r11）**：dice = 亮灯数即点数（随机旋转防重样），
  一次性序列（翻滚 3s 减速 → 闪三下 0.4+0.1 → 定格 5s → 自退），种子
  time^pid^单调钟防连点重样。摇动 = `ringlight-sensor`（libssc 加速度计，
  本机原始数据只有这一条通道：无 IIO sysfs、无 input 设备）→
  `systemctl restart ringlight-live`（免密 = polkit 按**调用方** systemUnit
  精确放行；master-off 时 armed 检查拒触发）。分流 = 摇动走 live 单元
  （600s 上限；dice 自退、其他效果长演），开机单元只管开机（两者
  Conflicts= 互斥防抢芯）。开关 = `/var/lib/ringlight/sensor`（tmpfiles
  用户可写，免密；默认 off，daemon 关时休眠）。守卫律：先电流后使能、
  判据 = journal（`dice = N` / `shake -> restart`）。
- pmbootstrap 构建通道 = 宿主环境专用（ZCode 会话容器无 CAP_MKNOD，native
  chroot 起不来）；设备侧 abuild 直构 + 本机签名钥（`/etc/apk/keys/`）受信安装。
- 二进制勿放 `/usr/local/bin`（影子包内 `/usr/bin`）。
- sh 参照件保留：chase.sh（使能位切换正解）/ flow.sh / breath.sh（shell 对照组）。


