# 相机线知识库：广角 3P9（现役）+ 前摄 GD2（候补池复燃作战图）

> 立档 2026-11-29（GN5 主摄战役收官日，用户令「广角和前摄写好文档，可能对前摄有用」）。
> 主摄 GN5 全档 = `docs/archive/gn5-main-camera-card-20261128.md` + experiment-log
> 一百零八~一百三十七；本文不复述 GN5 叙事，只沉淀**对广角/前摄有用的方法与真值**。
> 硬律照旧：禁猜参数（先逆向拿真值再写驱动）+ 上游标准形 + 改源先 commit 再 build。
> **2026-11-29 傍晚 GD2 半收官**：出帧/CFA/方向/模式已定（r160/v112/#161）；
> GUI 颜色 **红→绿** = libcamera 0.8.0 RGGB/CSI2 路径，留 5E9 轮修；本档 §2 的
> 复燃作战图 = 历史，现役速查 = `CAMERA-PORTING.md` §5.3 + AGENTS 现态。

## 0 · 为什么有这份档：GN5 破案方法的平移价值

GN5 零包墙（24 轮）的破案路径 = **stock 源码整个写集差分 → 现机单点读回坐实 → 一发上机出帧**。
此方法对 GD2 直接可用，且现在比 GD2 上轮（131 轮判负）多了两张当时没有的牌：

1. **本机 stock KMD 源码树**（`/tmp/m2391-src`，易失可从
   baizhi958216/android_kernel_meizu_m2391-modules 重拉）：csiphy 六代 hwreg 头
   （2.1.0/2.1.1/**2.1.2**[本机硅]/2.1.3/2.2.0/1.2.3，共 86 处 datarate 带表）+
   CSID ver2 全源（cam_ife_csid_hw_ver2.c / cam_ife_csid680.h）+ sensor/cci 全套。
   **GD2 上轮判「FW 内部态域」时，CSID/csiphy 侧从未做过源码级全写集差分**——这是新靶。
2. **GN5 破案指纹判读法**：`零包 + 连错包都无` ≠ 信号层问题（那样会有 ECC/CRC 错包），
   = 包根本没被解析。判读墙的位置先看**错误计数器的有无**，再决定往 PHY 查还是往协议层查。

**通用五步法**（任何相机复燃照抄）：
①stock 源码读**整个函数**的写集（勿只盯单寄存器——GN5 之鉴：r136 只补了 0x208，
漏了同函数的 0x200 bit24 + 0x204）；②主线同位置逐项对拍（含「只定义不使用」的死码
= 上游能力空白信号）；③现机流窗寄存器读回坐实（`/root/sweep/memrd.py`，钉住
`power/control` 须在流窗内读，流后读 = 门控零值且 /dev/mem 直读有 SERROR 风险
——regconf.sh = 已证杀手勿再跑）；④差异清单 → 一发修复上机；⑤DPHY 回归链保底
（cam-shot.sh 3P9 满帧 = 每轮回归判据）。

## 1 · 广角 3P9（s5k3p9sx，0x3109@0x5a）——现役工作线 ✅

### 1.1 真值四件套（127 轮 Flyme 矩阵 stock 实录）

| 项 | stock 真值 | 我方现役 |
|---|---|---|
| 总线 | cci0 master0（CCI0，非 AON） | 同（cci0_i2c0@0x2d→DT 0x2d） |
| 主档 | 4640×3480@30 | 同 |
| PHY | csiphy2 **DPHY** 4-lane 1471.94M | **657.5M + settle 29 满帧工作**（RX 容忍窗活体实证，settle/datarate 容差大） |
| lane | lane_assign 0x3210 + lane_enable 0xd5（BIT(2n)+clk BIT(7)） | 同构 |
| Settletime | 5e9 ns（→ settle_cnt 25） | 29（工作） |
| 轨 | pm8008j L5（vio，GD2 共轨）+ … | 同 |

- CFA = **V4L2 SGBRG10，驱动标签本来就对**（128 轮作废 127 的「一行修」= 4 字符
  简写 `GBRG` ≡ V4L2 `SGBRG10` 命名撞车）。⚠decode-color.py 的 cfa 键名 = V4L2 名
  去 S 前缀，**键 `gbrg` ≡ V4L2 SGBRG10**——眼判用 `gbrg` 渲染（112 轮红盒 +
  11-29 GN5 键盘双实证）。
- GUI 链 ✅（dma_heap 0660 规则 + rotation 270）；EXIF Orientation 缺 = plasma-camera
  上游 App 层，非移植债。
- 解码：stride = 实报 bpl **5808**（roundup(5800,16)，HW stride=bytesperline 本身）；
  行尾 8B pad 渣（decode-raw10.py stride 感知版）。

### 1.2 残面与陷阱

- **AE/AWB/soft ISP 调参（过曝/欠曝 + 寡淡）** = soft ISP 无调参 yaml（uncalibrated.yaml
  兜底）——与 GN5 同病同治（候补池：调参 yaml 轮，s5k3p9sx + s5kgn5sp 两份一起；
  **11-29 用户拍板以后做；参数源 = Flyme stock chromatix/tuned bin**——vendor-root 已有
  tuned bin，134 取证归档 style.pcg2/camxoverridesettings）。
- **长曝连拍后立即重发 = csiphy 上电 async_synchronize_full_domain D 态死锁**（无超时，
  sysrq-b 救；112 轮）。**单发间隔 ≥10s = 硬律**（11-29 GN5 复核保留；连发雷另见 §3）。
- cam-shot.sh（3P9 原版）ent = `s5k3p9sx [0-9]-002d`；~~cam-shot-p9.sh~~ ent 曾误选
  s5kgn5sp（11-29 已修，-32 EPIPE 假红史）。
- 流挂 D 态 = 流进程禁 kill（sysrq-b 救；timeout -s KILL 唯一门）。
- hub_3 竞态：geni i2c 手踢 `echo 98c000.i2c > bind`（r69+ 自动踢，复发照方）。

## 2 · 前摄 GD2（s5kgd2sp03，0x842@0x20）——候补池 · 复燃作战图

### 2.1 真值全档（113~134 轮逆向 + Flyme 矩阵，全部 stock 实录级）

| 项 | 真值 |
|---|---|
| 总线 | **cci1 master1 = AON 相机 I2C**（ac16000/i2c-bus@1，gpio208/209，aon_cci pinctrl） |
| 身份 | I2C 0x10（DT 7-bit 0x20）/ chip id **0x842** / 三模式 6528×4896@15、**3264×2448@30（主档）**、3264×2448@60 |
| PHY | **csiphy4 DPHY 4-lane 1804.8M**（stock dmesg）→ V4L2 link-freq **902.4M**（= Datarate/2，我方旧 bin 推算 795.43M 已出局） |
| lane | 0x3210 + 0xd5（4-lane+clk，与 3P9 同族位序） |
| settle | settle_cnt **25**（stock 5e9/2e8；上游 MIPI 公式下限到不了，用 settle_cnt_override 或驱动 settle_ms） |
| MCLK | MCLK4 = **cam_aon_mclk4（AON 域，不经 titan gdsc）**——GN5/3P9 的 mclk 闸门知识对 GD2 不适用 |
| 轨 | vio pm8008j L5（与 3P9 共轨）/ vdig pm8008i L1 / vana pm8008i L3（phandle 解析勿信名） |
| GPIO | 104 + 120（reset 族） |
| bin | g0-g9 全解（108 轮格式 + 115 轮 slot 不变式）：g7=initSettings 1264 条、**g5/g6=组保持 0x0104 On/Off（我方从未用）**、g8=testPattern FIFO 窗、res 组零 delayUs；PLL kick 0x6214←0xFF7D |
| 134 轮 | stock 同机前摄 START_DEV Success + csiphy4 活体 = **硬件排除铁案** |

### 2.2 已排除矩阵（勿重跑，全部实验级判负）

- 参数面：link_freq 902.4M + settle 25 + settle_ms 15 全贴 stock → **零包依旧**（131）。
- csiphy4 RX：三点插桩全绿（settle/lanes/pos 与工作 3P9 同构，116）。
- PLL：头 0x0300-0x0306 落位全等；尾 0x0308-0x0310 = FW 管控区（读写双拒/0x0310 被重写）；
  五连流中写实验（VTS/LLP/全组/读页/PLL 重踢）全无帧（116）。
- 时序轴：settle-gap 1s/8s 均零包（118）= 时序非 TX 门。
- patch 轴：no_patch/patch_once/no_boot 全负；patch 挪位 = 页上下文事故（118）。
- 组保持：r119 判负；流后补写：r120 判负（T+5ms 被擦，过渡 >5ms）。
- probe 域：DT×菜单交集律（改 link_freq 菜单必同步 DT endpoint，139 轮 -ENOENT 教训）。
- 「csid0 洪流」误读 = 计数器跨相机累计（判 delta 必同 boot 即时基线）。

### 2.3 判词史与新靶（本档核心增量）

**判词链**：FW 过渡丢预流写（116）→ 寄存器面健康驻留但不发射 = FW 内部态域（118/131）
→ stock 编排真值源码级钉死：STREAMON 包 KMD 只缓存、0x0100=1 真写在 CAM_START_DEV
（118，camx 全源 = comprehensive9/vendor_qcom_proprietary 分支 11se，sparse clone
camx/chi-cdk）→ **复燃门 = stock camx 用户态 START_DEV 后的 AE/曝光组 FW 交互面**
（131/134 维持；debugfs 诊断开关全图 = 错误路径触发型，健康流零倾倒，不能免费拿）。

**★GN5 破案平移出的头号新靶（当时没有 stock CSID/csiphy 源码，现在有）**：

- **T-A · DPHY datarate 带表差分（首推）**：stock csiphy 的 config_dev 机制对 **DPHY
  同样按 Datarate 分带写 delta 表**（2.1.2 hwreg 头 86 处 datarate，与本机硅同代）。
  mainline D-PHY 路径只写一张静态 lane 表 + settle，**零带表**。3P9@1471.94M 无带表
  能满帧 = 该档 RX 容忍；**GD2@1804.8M 是否需要 1.8G 带表的均衡值 = 从未验证**——
  GN5 CPHY 同族先例：18 条带表错档 = 零包，逐条修齐后出帧。查法 = `cam_csiphy_2_1_2_hwreg.h`
  的 1804.8M 命中带 vs mainline 静态表逐值差分 → 差异清单 → csiphy-3ph DPHY 路径补
  带表分支（禁猜：只抄 stock 值）。
- **T-B · CSID ver2 全写集差分**：本机 stock `cam_ife_csid_hw_ver2.c` 在手。GD2 走
  csid0 同一颗：对拍 `enable_csi2`（cfg0：stock 无条件 MISR_EN bit6 = 0x41，mainline 只
  ECC = 0x1——3P9 工作证明非 D-PHY 数据路必需，但 MISR = lane 误码诊断仪，复燃轮顺手开）
  + `rx_capture_config`（r156 起 mainline 已写 0x208，DT/VC 期望值对 GD2 的 0x2b/VC0
  核对）+ RDI cfg0/cfg1 域（timestamp/packing/pix_store/drop/crop）+ multi_vcdt/top cfg。
- **T-C · GD2 CFA 标签未验**：驱动标签 SGRBG10 从未出过图、从未眼判——首帧落地后照
  3P9/GN5 惯例眼判定谳（decode-color 三变体渲染法）。
- **T-D（贵路，维持原判）**：sensor FW 交互面 = camx StreamOn 编排 RE（源码在
  /tmp/camx-src 易失可重拉；117 轮 StreamOn 四函数已定位）或 Flyme 窗设备对照。

### 2.35 一百三十九轮增补（2026-11-29，接收侧段收官）

- **T-A 判词修正**：stock `cam_csiphy_cphy_data_rate_config` 只在 `csiphy_3phase`
  时调用 ⇒ **带表是 C-PHY 专属机制，DPHY 无带表轴**（本文 §2.3 原 T-A 前提修正）。
  DPHY 真差异 = CTRL7 `0x101C←0x7A`（stock common 数组无条件，双相机皆然；fork
  曾写 0x02）+ `0x1000←0x02` 出复位（fork 曾留 0x00 = stock 的 2PH-combo 值）+
  `0x1084/0x108C` common 补写 + 写序对齐 stock start。已落 r158（fork
  `47510ff56ffc`）上机落硅确认 + 3P9 满帧回归。
- **deskew 死刑（bin 实证）**：SKEW_CAL 写点由 camx `mipi_flags` 门控
  （`GetMipiFlags` = bin per-resolution 属性，XSD 枚举 EPDEnabled/DSKEWCalibEnabled）；
  四 bin 复检 = GN5 节点 1265 处**全值 0**，GD2/3P9/5E9 连节点都没有 ⇒
  stock 对全部相机 mipi_flags=0，deskew 从未使能。fork 的「deskew disabled
  (vendor else-branch)」注记方向正确，勿再动。
- **AON mux 死码排除**：stock sensor 驱动 AON 切换（CPASTOP+0x1E0）由 DT
  `aon-camera-id` 触发；stock FDT + dtbo 全解 = GD2 节点无此属性，
  `cam_csiphy_util_update_aon_ops/registration` 全树零调用者。勿再查。
- **残墙新指纹（接收侧排除后）**：流窗读回落硅全绿（0x101C=0x7A/0x1000=0x02/
  0x204=0x41 全落）但 CSID 计数器族 + lane MISR（0x230-0x23c）全零；传感器侧
  0x0100=1 恒真、PLL 头 bin 值在位，**0x0114（MIPI TX 配置）T+4s=0x0300 在位 →
  T+6~8s 被 FW 擦除泊车**（0x0116=0x1002 故障态指纹恒在）。Exp-A（流中重写
  0x0114）写读一致但零包 = 寄存器面已非门，**TX 由 FW 内部态主动关闭**。
  下一手 = patch loader 状态机域（r118「CCI 超时截断 patch = TX 活跃窗」线索
  重检——当时接收侧错配；现在接收侧已贴 stock）→ 仍零则 stock 活体 sensor
  I2C dump（0x0114 流中值 = 答案键，需新 Flyme 窗挂用户）。
- **外部先例**：GD2 主线驱动零先例（主线 7.3 无 GD 系 i2c 驱动；S20 FE mainline
  相机未通；pmOS/sm8450-mainline 无）——我方 s5kgd2sp03.c = 当前唯一主线形态
  GD2 驱动，无参照可抄；T-D 无社区捷径。

### 2.4 仪器遗产（复燃零成本起步）

- 驱动参数族全 0644 在 `s5kgd2sp03.c`：`settle_ms`(15)/`no_patch`/`patch_once`/
  `no_boot`/`patch_limit`/`dbg_state`（enable 内 regmap 快照 +5ms/+2s）+ camss
  `settle_cnt_override` + GN5 轮新增 `cphy_settle_cnt`。**恢复 = 刷 r141+ 现役件零重编译**。
- `tools/camera/gd2-pll-read.sh`（PLL 分页读回）+ BIST 判读修正（PN9 = 传感器协作
  校验器，无传感器单测无效）。
- **139 轮新增**：`tools/camera/cam-shot-gd2.sh`（GD2 打靶：csiphy4→csid0→rdi0 链 +
  fmt 读回锚；推机走 devsh base64 单行通道）+ `/root/sweep/gd2base.sh`（流窗三采样：
  CSID cfg0/1/capture + captured 0x220-228 + lane MISR 0x230-23c + 计数器 0x240-248 +
  csiphy4 0x1000/0x1014/0x1018/0x101C/0x1084/0x108C + lane status 0x0c0-0xcc0 + sensor
  0x0100/0x0114/0x0116/0x0304-0x0310 族）。
- flyme-forensics-20261128/gd2-live/（12 件 stock 活体）+ tools/flyme-forensics/
  06-gd2-fw-dump.sh。
- 在机现役 = #159 + r158（fork `47510ff56ffc`；GD2 链 = r141 真值件血缘延续，DT 未变
  mu-r150 续用）。

## 3 · 三摄共用资产与陷阱册（每轮开工必读）

**仪器**：机上 `/root/sweep/memrd.py`（/dev/mem mmap 读 32 位）+ `base.sh`（流窗采样）
+ `trioflip.sh`/`pllread.sh`（GN5 遗产，GD2 可改造）；宿主 `tools/camera/decode-raw10.py`
（stride 感知）/`decode-color.py`（⚠cfa 键名 = V4L2 去 S 前缀）/cam-shot 三件。
直拍前**必须**：停 wireplumber（`su user -c "XDG_RUNTIME_DIR=/run/user/10000 systemctl
--user stop wireplumber"`）+ 关 plasma-camera（持 media0/video2 会抢流 = 0 字节秒退画像），
拍完恢复。i2ctransfer 读被驱动占用地址**必加 `-f`**。

**陷阱册**：①`regconf.sh` 类「钉电源+流后 /dev/mem 直读」= 已证杀手（两次看门狗复位，
SERROR 候补）勿再跑；②单发间隔 ≥10s；③camss notifier 全有全无律（任一传感器 probe
硬失败 = 全图零链接 GUI 失明；应急 = `/etc/modprobe.d/50-s5kgn5sp.conf no_probe=1`）；
④CCI 地址必过 CCI_REG16 宏（裸地址 = -EINVAL）；⑤res 组自洽页选但组间共享页态
（插序列必审尾页）；⑥rmmod 三重钉（unbind + wp stop 非 kill + 崩溃窗口）；⑦hash
对比同层律；⑧判完成只认产物落盘。

**排序建议**（GD2 复燃轮开工时）：T-A（源码差分，纯宿主零设备）→ T-B（同上）→
一发差异修复上机 → 首帧眼判（含 T-C CFA）→ 仍零才动 T-D（贵路）。
