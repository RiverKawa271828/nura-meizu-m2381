# 摄像头移植参考手册（活档，逐颗整合）

> 立档 2026-11-29（用户令：单独的摄像头移植文档——调用/寄存器/逆向全覆盖，
> 以后**所有摄像头都整合进本文**）。现役收录：**广角 3P9 ✅ + 主摄 GN5 ✅ +
> 前摄 GD2 ✅（11-29 首帧）**；下一颗：**后置景深 5E9（下会话）**。GD2 作战图另见
> `docs/CAMERA-3P9-GD2.md`。
> 硬律：**禁猜参数**（先逆向 stock 真值再写驱动）+ 上游标准形 + 改源先 commit 再 build。
> 叙事与轮次战报一律在 pmos experiment-log，本文只放**可复用的技术真值**。

---

## 1 · 平台架构与全链调用

### 1.1 数据通路（SM8550 camss，主线 qcom-camss 驱动）

```
传感器 (I2C/CCI) ──CPHY/DPHY──▶ CSIPHY (0acea000+0x2000*n) ──▶ CSID (acb7000)
                                                                │ RDI0..4
                                                                ▼
                     VFE (acaf000, RDI 每线一对 WM) ◀── camss 全 mesh 链接
                                                                │
                                                                ▼
                     /dev/videoN (camss-video, mmap RAW10 直采)
                     ──或──▶ libcamera simple pipeline (SoftwareIsp debayer) ──▶ plasma-camera
```

- 四摄分配：**GN5 主摄** = csiphy3→csid0→vfe0_rdi0（**C-PHY 3-lane**）；**3P9 广角** =
  csiphy2→csid0→vfe0_rdi0（D-PHY 4-lane）；GD2 前摄 = csiphy4（D-PHY 4-lane）；
  5E9 景深 = csiphy1（D-PHY 2-lane，下会话）。
  CSID 全 mesh 链接（camss_link_entities），链路靠 media-ctl 手工搭（cam-shot 脚本全拆重搭）。
- 时钟域：camss 一颗大节点持全部 camcc 时钟；**cam_cc_titan_top_gdsc = 非 AON 域 mclk
  传播闸**（camss runtime active 才出 mclk；GD2 的 cam_aon_mclk4 = AON 域不经 titan）。
  C-PHY 接收钟 = `cam_cc_cphy_rx_clk_src`（400M，csiphy_clk 与 csid_csiphy_rx 是其分支）。

### 1.2 STREAMON 调用链（主线，实测代码序）

```
v4l2-ctl --stream-mmap          （用户态）
  └ camss-video .streamon ─── queued buffers + pipeline start
      └ v4l2_subdev_call(s_stream,1) 逐级下游传播：
         VFE(vfe_set_stream: WM 配置/enable)
           → CSID csid_set_stream(camss-csid.c)
               ├ __csid_configure_wrapper   （top IO_PATH_CFG0 = OUTPUT_IFE_EN|INTERNAL_CSID）
               ├ __csid_configure_rdi_stream（RDI_CFG0/CFG1/subsample，每使能 VC 一路）
               ├ __csid_configure_rx        （RX_CFG0 0x200 / RX_CFG1 0x204 / CAPTURE_CTRL 0x208）
               └ __csid_ctrl_rdi            （RDI_CTRL START）
           → CSIPHY csiphy_set_stream → stream_on
               ├ base_clk_mux 写 csid_id（有该寄存器的代际）
               └ hw_ops->lanes_enable       （PHY 出复位、lane 表落笔 = RX 活）
           → 传感器 s_stream（v4l2_subdev_s_stream_helper）
               └ enable_streams：pm_runtime_resume_and_get → init 段 → mode 段
                 → ctrl 段 → 页选 → stream-on（传感器最后开流）
                    GN5/3P9: 16-bit 0x0100←0x0103（bin dataType=2）
                    GD2/5E9: 8-bit 0x0100←0x01（bin dataType=1；必须 CCI_REG8）
```

- **主线序 = PHY 先活、传感器最后发射**。stock camx 相反：sensor ACQUIRE→上电/写表
  → csiphy 启动→START_DEV 内 0x0100=1（GN5 345ms / GD2 227ms 时间线；传感器比
  csiphy 早 ~350ms）。两序都在 GN5 上验证可出帧（主线序即现役）。
- 传感器电源走 **runtime PM**（power_on/off 回调）；csiphy 电源走 `.s_power`
  （pm_runtime + regulator_bulk vdda-phy/vdda-pll + set_clock_rates + 开钟 + reset）。
  probe 期传感器 power_on 后读 chip id；autosuspend 1s（no_probe 时禁用）。

### 1.3 stock 侧编排（camx/KMD，逆向结论——需对照时用）

- UMD(camx 用户态) 主导：CONFIG_DEV 立即执行 Init+Res；**STREAMON/STREAMOFF 包 KMD
  只缓存**（i2c_data.streamon_settings），0x0100=1 真写在 CAM_START_DEV（秒级 settle 架构）。
- 组保持 0x0104 只在曝光路径，不在 stream-on 编排（118 轮源码级钉死）。
- debugfs 诊断开关全图（csiphy en_*_dump / ife rx_capture_debug / cci en_dump）=
  **错误路径触发型，健康流零倾倒**——不能当免费取证通道。

---

## 2 · 寄存器参考（带 stock 实值）

### 2.1 传感器族通用键寄存器（Samsung QC-B2 族，页选式）

| 寄存器 | 语义 | GN5 实值 | 备注 |
|---|---|---|---|
| 0x0000 | chip id | 0x8e5 | 读 16bit；identify 重试 3×50ms |
| 0x0100 | stream on/off | 0x0103 / 0x0000（16-bit） | 页选后写；**GD2/5E9 = 8-bit 0x01/0x00（dataType=1，必须 CCI_REG8）** |
| 0x0104 | group hold | 0x01/0x00 | 曝光路径用；GD2/5E9/GN5 dataType=1（8-bit），3P9 16-bit 值 0x0100 |
| 0x0112 | MIPI data format | 0x0a0a = RAW10 | 全模式恒 |
| 0x0114 | **MIPI PHY 模式** | **0x0301 = C-PHY 3-lane** | D-PHY 4-lane 档 = 0x0300（GD2）；**5E9 = 8-bit 寄存器写 0x01（2-lane，老 die 编码）**；流中可读回判模式 |
| 0x0118/011a/011c | lane 相关 | 0x0004/0x0001/0x0101 | |
| 0x0136 | **MCLK 频率 Q8.8 MHz** | 0x1300 = 19.0M | stock FDT 喂 19.2M（1.05% 差，RX 窗宽容忍） |
| 0x0300-0x0312 | **PLL 块** | 0x0304=0x0002/0x0306=0x00c8/0x030e=0x0003/0x0310=0x00c2/0x0312=0x0000 | 尾部可能被 FW 重写（GD2 指纹）；bin PLL 公式不可信，以 stock dmesg 配对 |
| 0x0340/0x0342 | VTS/HTS | 0x16d0 / 0x2ac0 | fps = pixclk/(VTS×HTS) |
| 0x0202/0x0204 | 曝光/增益 | coarse / code | 曝光 min 12（GD2）；gain code/1024=1x..16x |
| **0xfcfc / 0x6028** | **页选** | 0x4000/0x2000/0x2001/0x2002 | Samsung Exynos 用 0xfcfc；QC bin/我方驱动用 0x6028（等价页选）；写后直接访问该页寄存器；**组间共享页态**，插序列必审尾页 |
| 0x6028/0x602A/0x6F12 | **FIFO 窗协议** | patch 专用 | 唯一直读验证不到的寄存器类（写达性要流中差分） |
| 0x6010/0x6214/0x6218 | FW 踢门/PLL kick | | |

- 寄存器序列来源 = **sensormodule .bin**（chromatix），解码器
  `meizu20-m1/vendor-dig/camx_regs_decode.py`（40B 记录格式全破，四星 0 未解）；
  驱动内照 bin verbatim 生成分段数组（两处 vendor delay = 分段边界）。

### 2.2 CSIPHY（v2.1.2/v2.1.3，基址 0acea000+0x2000*idx）

**公共**：`0x1000` SW reset（enter 0x01；exit 必在全部表写完**之后** = stock 写序；
CPHY exit **0x0E** +3ms；**DPHY 2PH non-combo exit 0x02**（stock 真值，r158；旧主线留
0x00 = combo 值））；`0x1014` **LANE_ENABLE**（≡旧 CTRL5）；`0x1018`←0x01；
`0x101C`←**0x7A**（stock common 无条件，DPHY/CPHY 皆然；旧主线写 0x02 = r158 修的
DPHY 差异）；`0x1084`←0x00；`0x108C`←0x00；
trio/lane status = `0x358+0x400n`（&0x1f，stock 健康域 0/8；流中 0x0c 疑似见 HS）。

**lane 基址（stride 0x400 交错）**：DPHY data `0x000/0x400/0x800/0xC00` + CLK `0xE00`；
**CPHY trio `0x200/0x600/0xA00`**。lane_enable 位序：DPHY = BIT(2n)+clk BIT(7)
（4-lane=0xd5）；**CPHY = BIT(2n+1)**（3-lane=0x2a）。

**DPHY 表**：静态 `lane_regs_sm8550`（与 marble 2.1.3 逐值全等 = 同代硅可信）+ settle 补丁
`0x20C`(低)/`0x208`(高)+0x400n。**DPHY 无 per-Datarate 带表**（r139 源码级翻案：
stock `cam_csiphy_cphy_data_rate_config` 只在 3phase 调用 = 带表是 C-PHY 专属）；
DPHY stock 保真真差异 = `0x101C←0x7A` + `0x1000←0x02` + `0x1084/0x108C` 补写 +
写序（r158 已落，GD2/3P9 零回归）。

**CPHY 表（GN5 现役，109 条 = stock m2391 源码逐字）**：2.5GSpS 带 delta 25 条
（0x270/274/278/288/28C/26C/290/214 ×3 trio + 0x108C；**trio2 特例 0xA74=0x07**）+
per-trio 基表 28 条（0x268←0xF1 d64、0x294←0x09、0x2F0←0x02/0xEF d64、0x20C settle低、
0x208 settle高、0x218←0x3E、0x21C/0x220←0x41、0x224←0x7F、0x264←0x01、0x244←0xB2、
0x310←0x35、0x2BC←0xD0、0x260←0xA8…）。**写序（stock cam_csiphy_enable_hw）**：
复位 enter → 使能位 → common → datarate 表 → lane 基表 → **出复位最后**（+3048µs）
→ trio-status 读回（0/8 外 WARN）→ IRQ mask 清。
marble 树调参 ≠ 本机调参（r154 教训：18 条带表错档 = 零包，**跨树移植必须逐表对拍
本机 stock 源码**）。

**settle**：DPHY spec 公式（link_freq 推导）；CPHY = 模块参数 `cphy_settle_cnt`
（stock 真值 36 = Settletime 7.2e9/2e8）；全局 `settle_cnt_override` 优先。

### 2.3 CSID gen3（基址 acb7000，CSI2 RX 族）

| 寄存器 | 字段 | stock ver2 写法 | mainline gen3 |
|---|---|---|---|
| `0x200` CFG0 | lane_num[2:0]=n-1；lane_cfg[7:4]=lane_assign；phy_sel[23:20]=**id+1**；**PHY_TYPE[24]**（DPHY=0/**CPHY=1**）；tpg[29:27] | `lane_type<<24` 必写 | ✅ r157 起 C-PHY 写（上游 Heidelberg v9 同款；340/680/gen2 三代只定义不使用 = 上游无 C-PHY） |
| `0x204` CFG1 | ECC[0]；VC_MODE[2]（vc>3）；**MISR_EN[6]** | `misr\|ecc` = **0x41 无条件** | r157 CPHY / r158 DPHY 无条件 0x41（诊断仪；MISR 计数 0x230-23c 流窗可读） |
| `0x208` CAPTURE_CTRL | LONG_EN[0]+dt[9:4]+vc[14:10]；CPHY_EN[2]+dt[25:20]+vc[30:26] | 每次 RX 使能必写（LONG 无条件 + CPHY 当 C-PHY） | ✅ r156 起 |
| `0x240/0x244/0x248/0x22c` | 计数器族 total/ECC错/CRC错/CPHY头 | 诊断金矿：**全零+零 IRQ = 包根本没进译码器**（协议模式错指纹）；有错包 = 信号层（settle/均衡） | devmem 流窗读 |
| `0x500+0x100n` RDI_CFG0 | EN[31]；DT_ID[28:27]；VC[26:22]；DT[21:16]；decode_fmt[15:12] | ver2 对应族 | DECODE_PAYLOAD_ONLY |
| `0x504+0x100n` RDI_CTRL | START[0] | | |
| `0x510+0x100n` RDI_CFG1 | drop/crop en、PIX_STORE[10]、PACK_MIPI[15] | ver2 对应族 | |
| `0x7C/0x80/0x84/0x88` TOP IRQ | RESET_DONE[0] | | |
| `0x9C/0xA0/0xA4` RX IRQ | SOT/EOT/CPHY CRC 族 | ver2 err mask 0x19FA800 | |
| `0xEC+0x10n` RDIN IRQ | RUP_DONE[23]；SOF/EOP/帧级 | | IRQ delta 判包（**跨相机累计，同 boot 即时基线**） |
| wrapper `0x4*n` IO_PATH_CFG0 | OUTPUT_IFE_EN(0x100)\|INTERNAL_CSID(1) | ver2 top cfg | ✅ |

### 2.4 link-freq / datarate 语义（换算定律）

- camx **Datarate = per-lane 线速率**（DPHY: 每 lane DDR；CPHY: per-trio MSpS×16/7）。
- **V4L2 link-freq = Datarate/2**（DDR 半率标签；CPHY 同式，仅作标签）。
  3P9 1471.94M→657.5M标签；GN5 5661.696M→**2830848000**；GD2 1804.8M→902.4M。
- pixel_rate = link_freq×2×lanes/bpp；fps = pixel_rate/(VTS×HTS)（有 margin 属正常）。
- CSIPHY 钟：DPHY = link_freq/4 → 表内命中档；**CPHY 恒 400M**（stock lowsvs 档；
  link_freq/4 是 DPHY 数学，CPHY 用会爆表 -22）。CSID 侧同款数学因 name 过滤不命中
  sm8550 = 无害；VFE 走 PIXEL_RATE ctrl 不受害。

---

## 3 · 逆向工具箱（真值从哪来）

| 资产 | 位置/获取 | 产出 |
|---|---|---|
| **sensormodule .bin 解码** | `meizu20-m1/vendor-dig/camx_regs_decode.py`（40B 记录 + 子链下标寻值；`camx_regs_audit.py` 字节级不变式审计） | 寄存器序列全真值（init/模式/组保持/patch），bin PLL 公式不可信需 stock 配对 |
| **bin 记录宽度（新）** | 40B 记录 `w[5]=addrType / w[6]=dataType`（1=8-bit，2=16-bit）；旧解码器未输出 = GD2 零包墙盲区 | 生成驱动按 dataType 用 `CCI_REG8`/`CCI_REG16`；0x0100/0x0104 在 GD2/5E9 是 8-bit |
| **stock FDT** | flyme-forensics `fdt-stock.bin` → `dtc -I dtb -O dts`；**按节点块解析 phandle**（grep -B/-A 窗会撞邻节点头，轨值曾错位一格） | 总线/cci master/MCLK/轨/reset/csiphy-sd-index/rotation 全真值 |
| **stock KMD 源码**（最强牌） | GitHub baizhi958216/android_kernel_meizu_m2391-modules（git-https 挂 → curl raw 绕；sparse clone；持久副本 `~/work/meizu20/meizu20-m1/m2391-kmd-src`，`/tmp/m2391-src` 易失） | csiphy 六代 hwreg 头（含 per-datarate 带表）+ CSID ver2 全源 + sensor/cci/flash 全套——**逐函数读写集**，勿只盯单寄存器 |
| **camx 全源码** | GitHub comprehensive9/vendor_qcom_proprietary 分支 11se，sparse clone camx/chi-cdk | UMD 编排真值（CONFIG_DEV vs CAM_START_DEV、组保持位置、sensor lib 结构） |
| **Samsung Exynos GD2 官方驱动** | GitHub Mesa-Labs-Archive/android_kernel_samsung_s5e8835：`is-cis-gd2.c` + `is-cis-gd2-setA.h`（A54/Exynos 1380 公开 OSS 内核） | stream_on `write8(0x0100,0x01)` = **8-bit 铁证**；GD2 上电/模式/CFA 参照 |
| **GD 族公开参照** | Volla GD2SP（HelloVolla/android_kernel_modules_volla_mt6878，`s5kgd2spmipiraw_Sensor.c`）；LG G8x GD1 主线（gauravsuman007/nura-g8x，`s5kgd1.c`） | patch/上电/stream-on 写法；Volla 注释明确 `subdrv_i2c_wr_u8(0x0100,0x01)` |
| marble KMD | Pzqqt/android_kernel_xiaomi_marble techpack/camera | **跨树参照需逐表对拍本机 stock**（同版本号≠同调参） |
| stock dmesg 四件套 | Flyme 窗 adb：CAM_ACQUIRE/CAM_START_PHYDEV（Type/Datarate/Settletime/lane）/START_DEV/First SOF | res index、PHY 类型、Datarate、settle、时序线——**真值锚** |
| REA/Ghidra | REA `analyze/decompile`；Ghidra headless 配方（117 轮；ADRP immhi/immlo 两段坑） | so 反编译（sensor lib = 纯曝光插件无序列；OIS/AF = 后件） |
| 现机仪器 | 机上 `/root/sweep/`：memrd.py（/dev/mem mmap）、base.sh（流窗采样）、trioflip/pllread；宿主 `tools/camera/decode-raw10.py`（stride 感知）/`decode-color.py`（⚠cfa 键名 = V4L2 去 S 前缀，`gbrg`≡SGBRG10） | 流窗寄存器读回/帧解码眼判 |
| **CFA 三色目标（新）** | 已知 R/G/B 物体 + `decode-color.py` 四变体（`grbg`/`gbrg`/`bggr`/`srggb`） | **GD2=`srggb`（RGGB）；3P9/GN5=`gbrg`（GBRG）**；bin/MTK 的 Gr 头不描述 binned 输出，灰场景/键盘白不能判 CFA |
| 交叉验证 | 上游 Heidelberg qcom camss C-PHY 系列 v9（lore `20260729-qcom-cphy-v9`） | C-PHY 标准形参照（bit24/MISR/奇数位 lane/带表方向） |

**指纹判读法（MIPI 零包墙定位决策树）**：
```
ACK 失败            → 总线/电源/MCLK 域（cci master 对不对？titan 闸[AON 域免]？纯 NACK=无物）
STREAMON -22        → 时钟推导（CPHY 套 DPHY link_freq/4 公式会爆表）
STREAMON -32 EPIPE  → 图链/fmt（全拆重搭；ent 发现对不对；DT×菜单交集）
出流但零包 + 计数器/IRQ 全零（连错包无）→ **先查 sensor stream-on 宽度/值**（0x0100
                                     的 dataType；16-bit 写 0x0001 → 0x00 落 0x0100=
                                     standby + 0x01 落 0x0101，16-bit 回读 0x0001 是假象；
                                     GD2 2026-11-29 根因）→ 再查协议层：CSID PHY_TYPE
                                     模式位、CSIPHY 表/写序、lane_enable 位序、（CPHY）
                                     datarate 带表
零包 + 有 ECC/CRC 错包 → 信号层：settle、均衡表、lane 交换
零包 + 寄存器面健康驻留不发射 → 传感器 FW 态（**GD2 判词已作废：实为 stream-on 8-bit
                                     宽度错**；先按上一行查 0x0100/dataType，再穷尽
                                     CSID/csiphy 源码差分）
```

---

## 4 · 新摄像头 bring-up 配方（照此一步步走）

1. **逆向（全宿主，产出差异清单才许写作）**：bin 解码 → stock dmesg 四件套 → FDT
   节点逐块解析 →（有条件）stock KMD 源码逐函数写集 → 填 §5 速查卡模板。
2. **DT**：cci 对应 master 的 i2c 节点（compatible/reg=7bit/reset-gpios/rails
   vdda,vddd,vddio[,vdda2]-supply/mclk clock+pinctrl/rotation/port@n endpoint：
   data-lanes（CPHY 无 clock-lanes）+ `link-frequencies`（**改驱动菜单必同步此处**
   = DT×菜单交集律，否则 probe -ENOENT））。
3. **传感器驱动**：模板 `s5kgn5sp.c`/`s5kgd2sp03.c`（识别/控制/init 分段/mode 表
   verbatim/power_on 序照 bin/no_probe/keep_power 仪装）；地址过 CCI_REG16；**值宽度按
   bin 记录 `w[6]` dataType（1=8-bit→`CCI_REG8`，2=16-bit→`CCI_REG16`）**；stream-on
   先查 dataType（GD2/5E9 = 8-bit 0x01，16-bit 写会复刻零包墙）；mbus 标签待 R/G/B
   首图眼判定谳。
4. **camss 侧**：PHY 类型分支（CSIPHY 表/带表 + CSID PHY_TYPE/MISR/capture）；
   mf 链 csiphyX→csidY→vfeZ_rdiW；cam-shot 脚本（ent glob 化，全拆重搭）。
5. **构建交付**：fork commit 先行 → build-kernel --bump（等单元真完）→ build-esp →
   verify 全绿 → 双腿上机读回对拍 → #N=pkgrel+1。
6. **首帧验证阶梯**：boot probe ACK → cam-shot 单发（间隔 ≥10s；关 plasma-camera+
   停 wireplumber）→ IRQ delta 判包 → 解码 → **CFA 四变体 + R/G/B 三色目标眼判**
   （GD2=`srggb`；3P9/GN5=`gbrg`；不要用灰场景猜）→ GUI 链。
7. **收官**：DPHY 回归（3P9 满帧）+ 速查卡入本档 + log 落账（commit 不 push）。

---

## 5 · 现役摄像头速查卡

### 5.1 广角 3P9（s5k3p9sx）✅ 日用

| 项 | 值 |
|---|---|
| 身份 | 0x3109 @0x5a（cci0 m0）；4640×3480@30 主档 |
| PHY | csiphy2 DPHY 4-lane；stock 1471.94M/settle 25；**现役 657.5M/settle 29 满帧**（RX 容忍窗活体） |
| lane | 0x3210 + 0xd5 |
| CFA | **V4L2 SGBRG10，驱动标签本来正确**（112/128 轮撞车史勿再翻案） |
| 电源序 | vio-first 族（与 GN5 vana-first 不同源） |
| 链 | csiphy2→csid0→vfe0_rdi0；bpl=5808 |
| GUI | ✅（rotation 270 正确） |
| 残面 | AE/AWB/soft ISP 调参（过曝/欠曝 + 寡淡；yaml 轮，与 GN5 同治；参数源 = Flyme chromatix/tuned bin，以后做）；EXIF orientation = 上游 App 层 |
| 陷阱 | 长曝连拍 csiphy async 死锁；stride 5808 行尾 8B pad |

### 5.2 主摄 GN5（s5kgn5sp）✅ 日用（11-29 出帧里程碑）

| 项 | 值 |
|---|---|
| 身份 | 0x8e5 @0x7a（**cci0 m1**，非 AON——135 轮翻案定谳）；4080×3060 2PD@30 主档（bin g1 775 条纯直写零 FIFO 窗；10 档全枚举在 groups.txt） |
| PHY | csiphy3 **C-PHY 3-lane** 5661.696M（2.5GSpS 带）/ settle **36**；lane 0x210 + 0x2a |
| link_freq | **2830848000**（Datarate/2 标签） |
| CFA | **V4L2 SGBRG10 眼判定谳正确**（11-29 用户键盘 + GUI 双验；decode-color 键 `gbrg`） |
| 电源序 | vddio→vddd→vdda→vdda2(+10ms)→5ms→mclk→reset 释放→75ms（bin vana-first 族+GD2 实战 settle）；vdda2 = VAF 轨（AF/OIS 用，关电必须同关） |
| 关键修复史 | 总线 cci0 m1（`2b96c39e4802`）→ CPHY 时钟恒 400M（`69028051d62b`）→ datarate 带表 stock 真值（`e8e5ea1f7489`）→ csiphy stock 写序 + CSID 0x208（`c207e22049ae`）→ **CSID PHY_TYPE bit24 + MISR（`3b860f14a869` = 最后缺件，零包墙破案）** |
| GUI | ✅（方向 270 ✓、颜色 ✓） |
| 残面 | AF（BU63169GWZ，camx 用户态直驱 → RE so 写内核 actuator）；AE/AWB/soft ISP 调参（yaml 轮，Flyme 参数源；以后做）；20MP/8K 档扩展；寄存器落硅确认（勿跑 regconf.sh——已证杀手） |
| 陷阱 | init g15 含 FW patch（1213 条两 delay 分段）；0x0114=0x0301 流中可读 = CPHY 模式活体 |

### 5.3 前摄 GD2（s5kgd2sp03）✅ 11-29 首帧（r159 构建中）

| 项 | 值 |
|---|---|
| 身份 | 0x842 @0x20（cci1 **m1 AON**，bus 号跨 boot 漂移）/ 3264×2448@30 / csiphy4 DPHY 1804.8M→902.4M / settle 25 / lane 0x3210+0xd5 / MCLK4（AON 免 titan 闸）/ 轨 pm8008j L5 + pm8008i L1,L3 / GPIO 104+120 |
| stream-on | **8-bit 0x0100←0x01（bin dataType=1，必须 CCI_REG8）**——零包墙根因：16-bit 写 0x0001 → 0x00 落 0x0100=standby + 0x01 落 0x0101；16-bit 回读 0x0001 是两字节假象 |
| CFA | **RGGB（V4L2 SRGGB10；decode-color 键 `srggb`）**——R/G/B 三色目标四变体定谳（11-29）；原 SGRBG10 标签已改 `058bf000299d` |
| 出帧 | cam-shot-gd2 rc=0 **9,987,840B**（bpl 4080）；3P9 回归 20,258,304；GUI 眼判待 r159 上机后用户 |
| 修复 | `f0d9765b726d`（8-bit stream-on）+ `058bf000299d`（RGGB CFA）+ `cbe06e2c31f3`（binned 主档 + FRONT/90°） |
| 模式策略（按 stock） | **binned 3264×2448@30 主档**（@60 高帧率驱动内保留）；**6528×4896@15 full-res quad-bayer/remosaic 暂不暴露**——stock 32MP 走 camx remosaic，主线 simple ISP 无此路径，另立项（remosaic/ISP） |
| GUI 颜色（半收官，2026-11-29） | 方向/模式/驱动侧 CFA 已定；GUI **红→绿** = **libcamera 0.8.0 software ISP 的 RGGB/CSI2 路径**（kernel 侧 `SRGGB10`/`pRAA` 正确；`BayerFormat::RGGB + Packing::CSI2`；`DebayerCpu` RGGB 方法 / `SwStatsCpu` `statsGBRG10PLine0 + swapLines_=true` 为嫌疑；3P9/GN5 的 `pGAA`/GBRG 路径正常）。修 = pmaports `temp/libcamera` 补丁，**搭 5E9 轮一起做**（用户 11-29 拍板；AWB/AE 调参同轮/随后） |
| 陷阱 | 外部 i2c 8-bit 写可零构建验证；0x0114=0x0300 流中在位；0x0116=0x3000（旧 0x1002 = standby 假象） |

### 5.4 后置景深 5E9（s5k5e9yx04）✅ 11-29 首帧（r161/v113/mu-r161/#162，一次通过零墙）

| 项 | 值 |
|---|---|
| 身份 | 0x559b @0x10 7-bit（stock 0x20 8-bit；**cci1 m0** = gpio114(sda2)/115(scl2) 普通 cci_i2c mux = 上游 cci1_0_default 原样；与 GD2 m1=208/209 aon_cci 同控制器异 master 异 pin 域）；2592×1944@~30（VTS 2030/HTS 3112）|
| PHY | csiphy1 DPHY **2-lane** 876.8M→**438.4M**（Datarate/2）/ settle **30**（主线 spec 推导满帧；stock 24 = 4.8e9/2e8，RX 窗容忍）|
| lane | clock-lanes <7> + data-lanes <0 1>；lane_mask 0x83（BIT0+BIT1+BIT7 clk）|
| 电源序 | rst低 1ms → vio 1ms → vdig 1ms → vana → mclk 19.2M 10ms → rst 高 18ms（bin powerSetting；驱动 vddio→vddd→vdda + 20ms）|
| 轨/MCLK/reset | vio = pm8008i_l6 1.8V / vdig = pm8008j_l1 1.2V / vana = pm8008i_l4 2.8V（phandle 0x72a/0x72d/0x72e 节点级精解析）；MCLK3 = tlmm103（cam3_default 上游现成）/ RESET3 = tlmm119 |
| stream-on | **全 bin 159 条记录 dataType=1（8-bit）**；stream-on = `CCI_REG8(0x0101)←0x03` **先** + `CCI_REG8(0x0100)←0x01`（顺序不可换、宽度不可合——16-bit 合并 = 0x03 落 0x0100 + 0x01 落 0x0101）；stop = 0x0100←0；组保持 0x0104 8-bit |
| 结构差异 | **无 patch / 无 FIFO 窗 / 无 PLL kick**（vs GN5 g15/GD2 g7）；init 45 条 + mode 51 条 verbatim；bin 第二档（g226 = g42+3 条 0x3c02/3c05/3500）不暴露；0x0114←0x01（8-bit 老 die 编码，非 GN5/GD2 的 16-bit 0x030x 族）|
| CFA | **SRGGB10 初始标签（公开驱动默认），未眼判定谳**——R/G/B 三色目标四变体挂用户窗（GD2 的 Gr 头教训）|
| 出帧 | cam-shot-5e9 rc=0 **6,314,112B**（bpl 3248=16 对齐×1944；帧内容 100% 非零无撕裂）；3P9 回归 30/30 满帧 rc=0 |
| 修复史 | 无——probe 首发命中 + 首帧一次通过（8-bit 头号坑规避成功 = GD2 教训直接兑现）|
| 残面 | CFA 四变体眼判（用户窗）；曝光/增益模型未定谳（bin 无 gain 记录，0x0204 code/1024 族假定，tuning 面）；AE/AWB yaml（与 GN5/3P9/GD2 同治，以后做）|
| 陷阱 | boot 早期 vdda deferred（14s 自愈常态）；bin 三供应商变体（shinetech 10 组/lce 11 组全 8-bit 同构），用 shinetech（与 stock 四件套自洽）|

**拼车取证（GD2 GUI 红→绿，2026-11-29 晚定性）**：libcamera 0.8.0 RGGB/CSI2 静态路径**源码级 + 精确重放级双排除结构性 bug**（DebayerCpu 10P 四格式分支纯红图全正确 / statsGBRG10PLine0 swapLines_ 数学自洽 / 灰世界 AWB 正常；GD2 raw 四位置统计 R/G=0.75 B/G=0.61 无 IR 泄漏；pmOS 0001/0002/0003 patch 均不触）。**不打无实证补丁**；真凶 = 用户在场窗一次 GUI 日志（`LIBCAMERA_LOG_LEVELS=Debayer:DEBUG,SwStatsCpu:DEBUG,IPASoftIspAwb:DEBUG plasma-camera` 抓 input/output format + gains）。取证坑 = 外部 runuser/sudo 进程无法复刻 logind 会话（QtMultimedia「Failed to find any cameras」掩蔽一切——GUI 相机取证必须用户亲手跑）。

---

## 6 · 陷阱总册（三轮战役血换来的）

①单发间隔 ≥10s 硬律 + 直拍前停 wireplumber/关 plasma-camera（持 media0 抢流 = 0 字节
秒退）②`regconf.sh` 类「钉电源+流后 /dev/mem 直读」= 已证杀手勿跑 ③camss notifier
全有全无律（任一传感器 probe 硬失败 = 全图零链接；应急 no_probe=1）④CCI 地址必过
CCI_REG16 宏 ⑤跨树 hwreg 移植必须逐表对拍本机 stock ⑥bin 组间共享页态，插序列必审
尾页 ⑦IRQ/计数器跨相机累计，判 delta 用同 boot 即时基线 ⑧模块热替需 reboot（apk 只换
盘）⑨rmmod 三重钉 ⑩流进程禁 kill；timeout -s KILL 唯一门 ⑪hash 对比同层 ⑫改源先
commit 再 build（APKBUILD = git archive）⑬判完成只认产物落盘。⑭bin 40B 记录
`w[5]/w[6]` = addrType/dataType（1=8-bit/2=16-bit）：0x0100/0x0104 在 GD2/5E9 是 8-bit，
必须 `CCI_REG8`；16-bit 写 0x0001 → 0x00@0x0100（standby）+0x01@0x0101，16-bit 回读
0x0001 是假象。⑮CFA 用 R/G/B 三色目标 + 四变体（grbg/gbrg/bggr/srggb）定谳；bin/MTK
的 Gr 头不描述 binned 输出（GD2=RGGB/srggb，3P9·GN5=GBRG/gbrg）。
