# AMOLED 面板花屏 case 包：掉电→重新上电后的马赛克（魅族 20 / m2381）

> 历史面板故障记录。用于复现时比对冷启动与唤醒，不作为现行刷机步骤。当前挂睡问题见[技术债](TECH-DEBT.md)。

> **定位**：给在其他 DSC AMOLED 设备上做主线移植的人——如果你撞上「**冷启动
> 永远干净，真实掉电→重新上电后必现马赛克**」，这篇是目前已知的全部测量、
> 排雷记录与活着的假说。自包含：案情、实验判据、判读方法、工程解、未测项
> 全在本文。全部结论标注证据等级：**【实测】**（上机/寄存器级实证）、
> **【推断】**（由实测推理，未被单独验证）、**【未定谳】**（假说，勿当结论引用）。
> **政策**：只含事实、参数与方法论；stock 面板 XML / DDIC 固件 / vendor dump
> 一律不附（引用的数据点均为测量读数）。
> 环境背景（这台机器怎么跑起来）→ [DESIGN.md](DESIGN.md)；启动链 →
> [BOOT-CHAIN-RE.md](BOOT-CHAIN-RE.md)；睡眠线（另一类"睡醒"问题）→
> [SUSPEND-S2IDLE.md](SUSPEND-S2IDLE.md)。

---

## 0. 一页看懂

```
病象：AMOLED 面板真实掉电（DPMS off，panel power off/reset 序列全走）
      → 重新上电后必现"固定位置逐像素色度噪声"马赛克遮罩
      冷启动永远干净；只关背光不掉电（bloff）永远干净
      判别 5/5 全花（含第一次唤醒），跨 boot 图案同构【实测】

排雷完毕（全部上机判负，§2）：
  ✗ init 序列（与 stock 逐字节同）      ✗ DSI 包流全维度（内容×形态×时机）
  ✗ bitclk/esc/PHY byte 时序            ✗ 复位时序
  ✗ 供电轨声明与门控                    ✗ UEFI/交付链（冷启干净旁证）
  ✗ DCS 可读状态空间（373 项好/坏全同）  ✗ 刷新率档位命令（强制异档不改遮罩）

活着的问题：
  ? 唯一未做单变量实验的寄存器差异 = 主线驱动写 CLKOUT_TIMING_CTRL(0xC4)
    ≠ 0，stock 三态全零（挂 7.3 stable rebase 拼车）
  ? 病灶 = DDIC sleep-out 自重载（补偿/Gamma/Demura）"落错档"【推断】，
    重载输入在一切主机可达的命令维度之外【实测边界】
  ? stock 会话语境里 DDIC 自管理所需的某个非 DCS 可见条件【未定谳】

工程解 = bloff（灭屏只发 0x51=0 黑帧，DDIC 永不睡）——现役日用默认，用户验收。
```

---

## 1. 病象定义与触发面

### 1.1 环境

- 设备：Meizu 20（m2381，SM8550/kalama），BOE AMOLED 1080×2400@120Hz，
  4-lane DSI + DSC；panel reset = TLMM133（**210 是 UFS 复位，勿混**）。
- 内核：主线 7.3 fork；显示栈 = msm DRM（dsi host + dsi_phy_7nm）+ 自写面板
  驱动 `panel-boe-meizu20.c`（公开 fork；init 序列与 stock dtbo entry9
  **逐字节同**，DSC 配置同）。
- 启动链 = XBL→ABL→Mu UEFI→EFI stub；冷启显示干净。
- stock 参照 = Flyme 12.6 原厂安卓（做过完整往返回收素材）。

### 1.2 触发与判读协议

- 触发 = `kscreen-doctor --dpms off/on` 让面板**真掉电**再上电；journal 每轮
  一条 `dsi_err status=4` 佐证链路真断。判读 = 人眼 + 照片；定量 = 遮罩能量图
  相关性（§3.3）。
- 诊断旋钮（自研调试内核，debugfs `/sys/kernel/debug/ae94000.dsi.0/`）：
  `knob`（wake 序列变体）/ `wake_mask`（32 位逐 init 表项开关）/ `cycle`
  （面板级单循环）/ `dcs_read/dcs_write/comp_sel`（会话注入）。
- 寄存器活体读取：debugfs `dsi0_{ctrl,phy}_off`（offset+count 双参）+ 同名
  `_reg`——安全接口（stock 日全程用过）。⚠ 裸读其他门控时钟域 =
  external abort（imem/i2c 前科），别把这条通道的经验外推。
- **实验窗口纪律**：桌面空闲 ~5min 自动 DPMS 灭屏后，`cycle` 复制的是灭屏态
  （面板不再 enable）——旋钮实验必须在亮屏活跃窗口跑。
- 两个**勿混**：
  - **冷启动花屏**是另一个已结的案子（DDIC demura 会话建错，DCS 级修复，已随
    面板驱动修掉），与本案（睡醒花屏）不同相；
  - boot 早期 DPU `no encoder found for crtc 0` ×3 条 = **窗口性噪音**（面板
    cold-enable restart 自愈窗口撞上合成器 vblank 请求；dpu_crtc.c），运行期
    零刷——在 dmesg 里看到别当花屏线索追。

---

## 2. 已否证清单（排雷表——每项都真烧过一轮，勿重复投）

| # | 嫌疑 | 实验/证据 | 判决 |
|---|---|---|---|
| 1 | init 序列抄错 | 我方 32 条与 stock mode-1（120Hz 档）逐字节 diff = 0（0x91/2f 02/E1-E7 全同） | ✗【实测】 |
| 2 | bitclk/hs_rate | 885.73 → 1094MHz（=stock XBL 值），5/5 仍全花；stock 内核 mode1 = 1460MHz 又一态 | ✗【实测】 |
| 3 | 复位时序 | 高10/低10/高10ms（=stock reset-sequence）单变量 | ✗【实测】 |
| 4 | PHY byte 时序（TC0-13） | stock FDT 值直灌（交付链五环实证生效 + 寄存器活体对拍确认 stock 驱动确实按 FDT 直写 TC，0xB4-0xE8 低字节逐字节全等）后 5/5 判负 | ✗【实测】 |
| 5 | esc clock | 双侧 = 19.2MHz XO 直通 | ✗【实测】 |
| 6 | 供电声明/门控 | vddio/vdd/vci 三轨 GPIO 门控、声明全 1.8V 对齐 stock；stock 每次熄屏都真掉轨+reset 仍干净（S1 实锤） | ✗【实测】（软件侧；硬件实测矛盾见 §6） |
| 7 | UEFI/交付链 | 分辨率/时序/驱动 profile 四线判负；冷启干净旁证 | ✗【实测】 |
| 8 | 唤醒重放变体 | E6（最小 wake 只发 0x11/0x29）/ E5（双遍）/ E2（全程 LP）/ default（满序列）——用户四连判全花、无差异 | ✗【实测】 |
| 9 | **主机侧 DSI 包流整体**（H1） | `knob stock` = stock 精确包形态组合（无 0x07 压缩包 + PPS 后置 LP 0x0A 形态 + 全 LP 流）从净态真睡→醒 **仍花屏** | ✗【实测，终审】 |
| 10 | 刷新率档位命令（H2） | 强制异档 0x91/0x2F + 真 sleep：遮罩能量图相关 +0.58（=同机位基线）⇒ 三张是同一张确定性错误表，DDIC 重载不消费命令档 | ✗【实测，终审】 |
| 11 | DCS 可读状态空间 | 好/坏态 373 项（24 地址×16 页 + std 5）逐字节全同 | ✗【实测】 |
| 12 | 渲染栈/帧缓冲 | 帧缓冲干净（截屏无损），病灶在 framebuffer 之后的通路 | ✗【实测】 |
| 13 | **CLKOUT_TIMING_CTRL（clk_post/clk_pre）归零**（0xC4） | 修正实验 A/B（10-19 设备日）：knob default 可达态阳性对照 6/6 全花（P1+历史基线复现，dsi_err status=4 每轮一条），`zero_clkout_timing=1` 归零臂 5/5 全花 = 零效应 | ✗【实测，终审】 |

**边界结论**：主机侧一切已知可达维度（包内容 × 包形态 × 时机 × 供电 × 时序 ×
档位命令 × 可读状态）全部清白。病灶对 DCS 100% 不可见——要么在 DDIC 内部
自管理路径，要么在会话的某个非命令维度。

---

## 3. 三个判决实验（方法论核心，可平移）

### 3.1 好/坏态全量快照对拍 → 「寄存器 diff 路线」正式关闭

会话快照引擎（LP 读，`f0 55 aa 52 08 <page>` 页选 16 页，事务间 2ms pacing、
首个 -110 立即中止、面板睡态拒绝读）：boot 好态自动抓 vs 默认 knob cycle 后
坏态抓——**37 项（扩展到 373 项全量）逐字节全同**。好态基准已入档（p00/91 =
`ab a8 00 14 c2 00 02 0e 01 e8 …` 等）。

推论【实测】：补偿/解码档案表对主机**只写不可读**（或不在寄存器空间）——
"读寄存器找差异"这条路对这类 DDIC 是死的。

### 3.2 wake 路径全变量清洗 → 主机包流无罪

一次构建覆盖全部变体（wake_mask 32 位逐表项开关 + 形态旋钮），命中后可在机
二分免重编。结果：重放/不重放/单遍/双遍/LP/HS/无压缩包/PPS 前/PPS 后全试遍，
**毒性事件锁定在 DDIC 内部 sleep 转换本身**——唤醒行为与花屏完全无关。

### 3.3 遮罩能量图 → 确定性 = 可修性的根据

遮罩 = **面板坐标系固定位置**逐像素色度噪声，图案跨完全断电不变（两个 boot
同构）。定量方法 = 照片能量图相关性（同机位基线 ~+0.6）：H2 轮 p60 vs p90
遮罩相关 +0.58、与参照场 +0.72/+0.55 ⇒ 同一张确定性错误表。**确定性图案
⇒ 错误有单一来源 ⇒ 原则上可修**——这是整个战役坚持科学线的依据。

---

## 4. 事实底账与档案假说

### 4.1 stock 三态地面真值（10-06 扩窗 dump：A 泊车态 / dyn 动态 / B 真睡醒后）

- bitclk **1094MHz**@120fps（stock 内核 mode1 = 1460MHz；XBL splash = 1094）；
  esc 无独立属性 = XO 19.2M。
- phy TC0-13（寄存器 0xB4-0xE8，每 TC 一 word、值落低字节）：
  `03 26 08 09 18 25 09 0a 08 02 04 00 1f 0f`（B 态活体 = runtime FDT 逐字节
  等；A 泊车态 = reset 默认小值族，非全零）。
- ctrl 侧：B 态 `0x44=0x00013C2C`（**bit16 = INSERT_DCS 仅醒后置位**；
  A/dyn = 0x00003C2C）、`0x58=0x04390039`、`0x5C=0x096000B4`（hsa/hbp 域活值，
  泊车归零）。
- **★host CLKOUT_TIMING_CTRL（0xC4）：stock 三态全零**（它的 clk_pre/post 在
  PHY TC 域里）；主线驱动 `dsi_host.c:899-901` 运行时写 clk_post/clk_pre 计算
  值 ≠ 0——**当前唯一未做单变量实验的寄存器级差异**（§6 第一项）。
- DDI 电源全序列（dmesg 打点）：off 向 = pre-off→off→post-off→power_off；
  on 向 = power_on→reset→pre-on→on（→PPS 动态生成）→**post-panel-on**→
  背光 ramp 0→455。泊车态 = 引擎位全零（DDIC 自刷新族上下文）。
- stock 全链（下游内核 + XBL）**从不发标准 0xA0 PPS、从不发 0x07 Compression
  Mode 包**（下游 display-drivers 三文件零命中；PPS 走 DI=0x0A 传输层包、
  每次 enable 都发、强制 LP、动态生成）。

### 4.2 ProfileID 语义破解（三链交叉【实测】）

XBL 面板 DB（FV 内 XML）里本机面板 ProfileID = **0xB**（37 块全库唯一；三星系
=7 且流内带 `0x9E` PPS 载具 + `9D 01` DSC-on；Sharp=4）⇒ **0xB =「主机不发
PPS、DDIC 自管解码档案」特类**——与三重实测互证：0xA2 读恒空、0xA0 写无效、
stock 全链无标准 PPS/压缩包。

### 4.3 DDIC 身份与 demura 机制【实测 + 公开文献】

本机 DDIC = **Novatek 族**（页选 `f0 55 aa 52 08 <page>` + 双解锁
`ff aa 55 a5 80`；NT37705/NT37701 同族，Fairphone 6 = BOE+NT37705 先例）。
Demura 机制 = 出厂 OTP 标定 + **DDIC 在 sleep-out 自行重初始化 Gamma/Demura，
按"会话建立时收到的模式参数"（含刷新率档）自选档案**（公开专利
EP4089666A1）——与 comp_sel 档案表实测互证。

### 4.4 档案假说（当前最优模型【推断/未定谳】）

> **掉电后 DDIC 回出厂默认档案（参数本就匹配厂商码流）；sleep-out 时的补偿/
> Gamma/Demura 自重载"落错档"。** stock 发同样的命令流且不发标准 DSC 包 ⇒
> 默认档案直接工作；我们（历史版本）在序列中段插入的 0x07 压缩包曾把 DDIC
> 切进标准档案 0 ⇒ 档案 0 ≠ 我方码流 ⇒ 色度级失配。

该模型的解释力（每条都对着实测）：冷启动干净（XBL 的 0xB vendor 会话存续期内
标准包被忽略）；历史"重发全序列"失败闭环（重放末尾的压缩包自己把刚锁存的态
覆盖回去）；comp_sel 0-3 全不对、0 最接近（默认档案与槽 0 最近）。

**但注意**：H1/H2 终审后（§2 表 9/10），"命令流里哪个包有毒"这一层已经全灭——
现在的表述收窄为：**sleep-out 重载的落档输入在一切主机可达的命令维度之外**
（会话语境：XBL/stock 建会话时的某个条件，或 DPU 流特征，或 DDIC 内部状态）。
修复候选见 §6；在根因找到前，DDIC 档案机制细节一律保持【未定谳】分级。

---

## 5. 工程解：bloff（现役日用默认）

**语义**：灭屏 = 只发 `0x51=0`（背光/黑帧，AMOLED 视觉关机、近零功耗）；
**0x28/0x10 一律不发 ⇒ DDIC 永不进 sleep ⇒ 补偿态永不重载**。亮屏 = 直接
恢复亮度。真睡判别 5/5 全花 vs bloff 永远干净 = 该解的实验根据。

- **固化形态**：`module_param(bloff_default, bool, 0444)` 默认 true（cmdline
  `boe_meizu20.bloff_default=0` 可关；运行时 knob 也可关）。**安全门 =
  `bl_off_live` 标志**：enable 侧"跳过重放"捷径仅在上一轮 off 也是 bloff 路径
  （面板从未睡）时生效；冷启动必走完整重放建会话。
- **历史教训（对移植者最重要的一条）**：bloff 固化当轮曾把**冷启动 recovery
  双遍**误伤——旧实证：第一遍发完 DDIC 不应答（-61），画面实为 recovery 第二遍
  建立 ⇒ 面板半初始化 → 首次灭屏唤醒全雪花。**冷启动 recovery 双遍是必需品，
  任何"实验纯度"门控不得覆盖它。**
- **边界三条**：①只防新增花屏，**不治愈已花屏**（治愈 = 冷启动重启）；
  ②功耗权衡在 AMOLED 上成立（黑帧近零），**LCD 不适用**（背光仍亮）；
  ③旋钮互斥（测 stock/profile 类旋钮会关 bloff，测完回日常需 `knob bloff` +
  重启）。**④系统 suspend 同罩（10-19 实验实证 + 代码双证）**：suspend 的 DRM off
  同走 `unprepare()` 的 bloff 分支 ⇒ DDIC 真睡全程不睡、醒来走 bl_off_live 捷径
  ——「真睡」在 bloff 默认态结构性不触发毒源（0xC4 首测前提证伪即此，§6 条 1；
  「真睡不受 bloff 影响」旧判作废）。
- 附带一条与面板无关但同轮踩出的移植雷：向用户态**暴露新 DRM 模式**会移动
  boot 时序敏感窗口（geni modprobe × DRM 探测竞态）；且当时 3 次 panic 的真凶
  是**两个 systemd 服务并发操作全局 `drivers_autoprobe`**（PAS 复位落进 touch
  的 modprobe 窗口 → geni_i2c_resume synchronous external abort）——多服务
  碰同一全局开关必须互相 `After=` 排序。刷新率多模式因此保持回退态，与花屏
  修复解耦（H2 探针用 profile 强制旋钮即可，不需要真多模式）。

---

## 6. 未解与下一步（按先验排序）

1. **0xC4 归零单变量**【✅ 10-19 设备日两阶段收官——**洗清（排除）**】：
   `msm.zero_clkout_timing`（fork `c1d84dcf80ec`，0644 运行时可写，下一个
   host clock setup 写 0 代替 clk_post/clk_pre；默认 0 = 现行为不变）。
   - **阶段一（默认态，12/12 全净）**：apk r88 + ESP v69 upgrade.sh 首跑双腿全绿
     （实测 #89 + 读回对 ✓）→ 默认态回归绿 → 默认态真睡 ×2 轮 12 次 s2idle
     （含 C0 对照，用户眼判回执「C0 也没花」；susp_success 0→13、dsi_err 零新增）
     → **排面前提「真睡不受 bloff 影响」证伪**——bloff 分支在 `unprepare()`
     （panel-boe-meizu20.c:1261 = 0x51=0 不发 0x28/0x10 + keep_rails +
     bl_off_live=true），系统 suspend 的 DRM off 同走 ⇒ **DDIC 真睡全程不睡**，
     醒来 `enable()` 走 bl_off_live 捷径跳过重放（:1177）⇒ 毒源（sleep-out 自重
     初始化）结构性不可达（§5④）→ 默认态 0xC4 不可判（阳性对照缺席）。
   - **阶段二（修正实验 = debugfs `knob default` 关 bloff，病灶可达态）**：P1
     阳性对照真睡 ×1 → **全花**（历史 5/5 基线在可达态复现 ✓；**dsi_err
     status=4 每轮一条 = 可达态链路真断的客观 marker**，对照 bloff 轮全程 0）→
     `zero_clkout_timing=1` 真睡 ×5 → **5/5 全花 = 旋钮零效应** → **0xC4 洗清：
     clk_post/clk_pre 归零既不治花也不加重**。susp_success 13→19，6 次真 s2idle，
     `r22: knob 'default'` dmesg 事件在案，cold-enable sanity 零触发（DCS 面
     全应答，与排雷 #11 一致）。
   - **档案落位**：0xC4 = 排雷表 #13（最后一个寄存器级单变量，负结果）；病根维持
     §4.4 判词（DDIC 自身 sleep transition）；条 4 残余位（RBUF / INSERT_DCS
     bit16 / 仪式位族）在可达态可测，但**日用 bloff 默认态结构性免疫 → 只记档
     不开工**。收尾 = 旋钮复值 0 + `knob bloff` + 重启回日常（冷启治愈现屏）。
     附带正面实锤：**r88 默认态真睡日用干净**（12 次 s2idle 零花屏零睡死）。
2. **唤醒命令组完整性**【✅ 静态对拍判负 = 无漏组（2026-10-19）】：stock FDT（flyme
  取证 10-19，运行态全量 fdt 791KB）全部命令组属性 = `qcom,vid-on-commands`/
  `cmd-on-commands`/off/qsync（7 面板变体各一套）；**不存在独立 pre-panel-on 组**
  （downstream dmesg 打点的 pre-on 阶段 = 驱动内部 reset/时序仪式，非 DCS 字节组）。
  我方驱动 `init_cmds[]` = stock `cmd-on-commands` 忠实翻译，**完整含 0x29 后的
  post-on 段**（f0 55 aa 52 08 08 → E1 e1 73 73 73 → E2/E3 45 31 34 a4 族 → E4-E7
  全零，字节级逐条对应）——「wake 漏发 post-on 组」怀疑排除。残留 = 「stock 唤醒
  是否重放同一套字节」仍未抓到 DCS 级运行流（可选挂 0xC4 设备日并行件）。
3. **DSC 唤醒重同步**【✅ 静态对拍判负 = 无缺位（2026-10-19）】：主线 `prep_dsc`
   挂每帧 kickoff 路径（dpu_encoder.c:2102 `_dpu_encoder_prepare_for_kickoff` 内，
   每帧重写 dsc_config + hw_pp enable_dsc；disable 才 unprep）；stock 侧 10-19 F4
   evtlog 实证 `_dce_dsc_setup`/`_dce_dsc_setup_single` 同样每帧 commit 在跑
   （1080x2400 双块参数在案，dpu/evtlog 素材）——两侧同为「每帧 DSC setup」形态，
   唤醒后 kickoff 恢复即重写，结构性「缺位」不成立。此判反而强化 §4.4 r22 判词
   （poison = DDIC 自身 sleep transition）。剩余对拍面 = PPS/threshold 内容值与
   编程时序位（非结构差异）。

   **条 3·余面对拍（S2 内容值表，2026-10-19 宿主轮落档；推算列，不改判词）**

   素材四面：F4 evtlog（18 行 DSC = 6 组三行）× CodeLinaro display-drivers
   `display-kernel.lnx.5.15.1` 分支族源码（evtlog 行号 544/358 落 r1/r15+ 族
   542/359 ± 厂家移行；r2–r14 族 = 538/356，两族语义同形）× stock FDT 面板节点
   （meizu amoled cmd mode boe with DSC，四档 timing 全读）× 主线 fork 代码
   （panel-boe-meizu20.c / dsi_host.c / drm_dsc_helper.c / dpu_encoder.c /
   dpu_hw_dsc_1_2.c；kalama core_major≥7 → 走 1.2 寄存器布局）。

   evtlog 解码（下游签名，r14 版）：

   - `_dce_dsc_setup:538` = [enc_id, topology, cur_roi.xywh, prv_roi.xywh, hact,
     vact] → `3c 9 0 0 438 960 0 0 0 0 438 960` = enc 60 / **topology 9 =
     SDE_RM_TOPOLOGY_DUALPIPE_DSCMERGE** / 全屏 ROI 1080×2400 / prv 全零
     （= enable/modeset 后首 commit 族，6 组 = 6 次 ROI 变更）。
   - `_dce_dsc_setup_single:356` = [enc_id, roi.w, roi.h, dsc_common_mode, index,
     active, merge_3d, disable_merge_3d, 4hsmerge] → `3c 438 960 3 {0|1} 1 0 1 0` =
     **dsc_common_mode = 3 = SPLIT_PANEL|MULTIPLEX（cmd）**，index 0/1 双块。
   - 时序位：`_dce_dsc_setup` 开头 ROI 相等早退 → **stock 的 DSC 重编程 = ROI 变更
     触发**，非字面每帧；主线 = 每 kickoff 无条件重写（幂等，稳态内容同，唤醒恢复
     路径两侧都重写 DSC）→ **时序差**，不动摇条 3 主判。

   逐项对拍表（stock 列 = FDT+源码推算；主线列 = fork 代码推算）：

   | # | 项 | stock | 主线 | 判 |
   |---|---|---|---|---|
   | 1 | pic 1080×2400 / slice 540×20 / slice_count 2 | ✓ | ✓ | 等价 |
   | 2 | DSC 1.2 / bpp 8 / bpc 10 / block_pred 1 / convert_rgb 1 / line_buf 11 | ✓ | ✓ | 等价 |
   | 3 | chunk 540 / slice-per-pkt 2 | FDT `qcom,mdss-dsc-slice-per-pkt=2` | `MIPI_DSI_MODE_DSC_ALL_SLICES_IN_PKT` → `dsc_slice_per_pkt = slice_count = 2` | 等价（小米类②我方无差） |
   | 4 | initial_xmit_delay 512 / initial_offset 6144 / quant 15,15 / flatness 7,16 | LUT（`sde_dsc_rc_init_param_lut`） | VESA 1.2 444 表 | 等价 |
   | 5 | buf_thresh 14 值 / min,max,bpg 15 组 | spec 表 | 同一 spec 表 | 逐值全等 |
   | 6 | slice_bpg 1302 / final_offset 4336 / scale_dec 7 / init_scale 32 / det_thresh 8 / rc_model 8192 / mux 48 / pps_id 0 | ✓ | ✓ | 等价 |
   | 7 | dsc_common_mode 3 / topology DUALPIPE_DSCMERGE / 双块 merge / ob_max_addr 2399 | evtlog 直证 + catalog（`has_reduced_ob_max` 仅 diwali） | 推算同值 | 等价 |
   | 8 | 链路速率 | FDT 四档同值 `panel-clockrate = 0x41351d80` = **1094000000** | `hs_rate` 钉 1094000000（计算值 885.7 注释在案） | 等价（小米类③已被 pin 吸收） |
   | 9 | **first_line_bpg_offset** | **13**（`_get_dsc_v1_2_bpg_offset`：slice_h 20 → ≤30 档） | **12**（VESA 1.2 444 表 8bpp/10bpc） | **内容差（根因项）** |
   | 10 | → initial_dec_delay（DSC_HRD_DELAYS[31:16] / PPS18-19） | **549**（hrd 1061−512） | **526**（hrd 1038−512） | 内容差（#9 派生） |
   | 11 | → nfl_bpg_offset（DSC_RC_OFFSETS_2[15:0] / PPS28-29） | **1402** | **1294** | 内容差（#9 派生） |
   | 12 | → scale_increment_interval（DSC_RC_SCALE_INC_DEC[15:0] / PPS22-23） | **469** | **488** | 内容差（#9 派生） |
   | 13 | **ENC_DF_CTRL.initial_lines** | **3**（Hardent 核公式：pipeline_latency 28/rtl_w 64 族） | **2**（简化公式 92×3+ixd+47；1.2 寄存器路径无 cmd +1——`+1` 只在旧版 dpu_hw_dsc.c） | **内容差** |
   | 14 | **DSC_CFG bit17（cmd 位）** | **0**（该位仅 4HS 变体路径用） | **1**（cmd 模式置位；0x23001 vs 0x3001） | **内容差** |
   | 15 | PPS 载体 | DI=0x0A 传输层包（每次 enable、强制 LP、动态生成） | 标准 DCS 0xA0 长写（`wake_pps_late` 旋钮可切 stock 形态） | 载体差（§4.1/4.2 在册，ProfileID 0xB 特类） |

   判读：
   - 全部内容差 = 一个根因族（#9 flbo 13↔12 派生 #10/11/12）+ 两条独立小差（#13
     initial_lines 3↔2、#14 bit17）。**自洽性两侧各自成立**（stock PPS↔寄存器同为
     13 族，主线同为 12 族；DDIC 按各自 PPS 解码）⇒ 正常显示两态皆工作（日用现量），
     不构成功能错误，也无结构差异级新线索——**只记档不排实验，0xC4 仍是首发实验**。
   - 收窄价值：主机可达维度上，两会话在 DSC 内容层的全部差异 = 表 #9–#15——往后任何
     「会话参数落错档」类假说的对拍面用这张表（外加 PPS 载体 0xA0↔0x0A）。
   - 小米 11 Pro 三类映射：①静态模板覆盖计算值 = 不适用（两侧 DSC 寄存器全由驱动
     算出，DT 只喂几何）；②切片打包 = 等价（#3）；③链路速率钉死 vs 计算 = 等价
     （#8）。附两小经验互证：PPS 长写语义（主线 `mipi_dsi_picture_parameter_set`
     即 DCS 长写，无彼线坑）；亮度 0x0404 回文 / panel-ready 门控 = 我方现役无此病。
   - 寄存器直证位：stock debugfs 活读（`sde_off`/`sde_reg`）对 DSC 1.2 **机制性
     不可达**——`dsc_init_1_2` 不注册 dump 子范围 → off 写入被 `is_valid_range` 拒
     （这也是 F4 只拿到 evtlog 流的深层原因）。stock 列维持推算（分支族已由 evtlog
     行号钉到 r1/r15+ 族 ± 厂家移行；解码在 r14/r1 双族复核）。
   - 判读（10-21 更注）：本表当年「只记档不排实验」已兑现——#9-#14 全集由
     S5 廉价首枪（下方条 4）一枪测完，**判负 = 内容值轴清零**。
4. **stock-DSC-content 旋钮 A/B（S5 廉价首枪）**【✅ 10-21 设备日收官——**判负（内容值轴清零）**】：
   `msm.msm_dsc_stock_content`（fork `26ab9bf3e442`，0644 运行时可写，默认 0 =
   现行为；一次钉 S2 表 #9/#13/#14 三靶到 stock 值：flbo 12→13【RC 推导全家族
   随之 idd 549 / sii 469 / nfl 1402，slice_bpg 1302 不变 = flbo 无关项自洽】+
   initial_lines 2→3【Hardent 核公式值】+ DSC_CFG bit17 cmd 清位【0x23001→0x3001】；
   populate 挂 `msm_dsi_host_power_on` = 每轮唤醒重跑，写旋钮下次睡眠即生效无需
   modeset）→ r90/v70 upgrade.sh 双腿全绿（实测 #91 + recovery_a 读回 dca69c1d 对 ✓）。
   - **控臂（knob default + 旋钮 0）**：真睡 25s + 唤醒 → **花屏**（P1 阳性
     6/6；dsi_err status=4 每轮一条在案 = 可达态 marker 延续）。
   - **机制面全绿**：wake 后 ctx PPS 三字段精确翻转（526→549 / 488→469 /
     1294→1402）+ **DDIC `0x91` 读回镜像同步翻转**（192B 重复块
     `d2 00 02 25 01 d5 …` = decoder 侧档案已吃进同值 stock 族，双端一致实锤）。
   - **治疗臂（knob default + 旋钮 1）**：真睡 ×2 → **2/2 全花**（×5 协议按判负
     提前锁死：单变量已字节级验证，续跑无新信息）。
   - **判词**：会话参数**内容值**轴清零。H1（包形态：0x0A 载体/wake_pps_late，判负）
     + 本轮（内容值 #9-#14 全集）双判负 ⇒ **标准命令域主机可达维度（S2 表 #9-#15）
     全部排除** ⇒ 病根在 vendor 专有域 / 非命令维度（时序窗口 / 引擎状态 / 会话
     建立顺序 / TE 语境）→ 条 6 S5 RE 主线（DisplayDxe 键表后半场触发条件达成）。
     Novatek demura 专利「按会话参数自选档案」假说：**content-value 轴不成立**
     （两侧参数同值仍引到毒档案；档案键若真在会话参数上，也不在这批参数上）。
   - **副产品**：①**DDIC `0x91` = PPS 镜像读回侧通道**（判读面新主力——
     `0x0A` GET_POWER_MODE 在本 DDIC 机制性不可读【写 0x0a 不出数】，Meizu22
     的 0x9C 判读面不可平移；0x91 可读且直接给 decoder 档案，192B 重复块逐字
     可核）；②boot 默认 = 旋钮全 0 + bloff 工程解在 = 零行为差，恢复姿势 =
     重启（knob runtime-only）；③在机 = #91 + v70 + r90 apk + CI r86 rootfs。
5. **寄存器 diff 残余位**【未测】：RBUF/INSERT_DCS（0x44 bit16 仅醒后置位）/
  仪式位族除 0xC4 外的残余，是否有唤醒特定语义。
6. **供电实测矛盾**【低先验】：声明全 1.8V，早轮曾实测 1.2/3.0（板上无测试点,
  只能软件侧查 regulator 状态/使能时序）。
7. **科学解主线**（工程解只是绕行）：stock 会话全对拍——stock 内核 =
  下游 msm-5.x techpack/display，源码公开（CodeLinaro display-drivers），静态
  对拍可行。路线 = S1 stock wake 包全枚举 delta 表（已做，H1 判负）→ S2
  DPU/DSC 对拍（静态 + stock 侧动态 dump）→ S3 档位/会话探针 → S5 XBL/panel-DB
  vendor 逆向（最后）。XBL splash 会话本身建在 60Hz 档（0x91 块 60Hz 族值
  实锤）——"会话建立语境"维度仍是唯一未被系统扫描的嫌疑域。
  【10-21 更注：S1/S2 对拍面已由 H1+首枪双判负烧完（标准命令域清零），下一段 =
  S5 RE 本体（DisplayDxe 键表后半场：TE 键值对/demura ID 键语义/值域解码，
  触发条件已达成）+ B-list 候补旋钮（VBIF 已降级记档 / 首帧杀 vblank 族 /
  TE pacing）。】

  **条 7·S5 RE 本体第一段——DisplayDxe 键表后半场定谳（10-21 深夜纯宿主轮，
  REA/Ghidra 6 函数反编译 + capstone 锚点；素材 = `s5-rea/out/displaydxe/`）**：

  1. **键表结构定谳**（151 键 schema 完整解码，脚本可重放 =
     `s5-rea/out/displaydxe/parse_keys.py`）：条目 46B = {内联键名[28] + nlen
     u16@28 + type u16@30（2=int/4=bool/5=序列/7·8=数组）+ qword@32 = `len<<32
     | slot<<16` 打包描述符 + vlen u16@42}。**slot = 运行时面板 config
     结构体内字节偏移**（绝对 = `.data` 0x4c000 区；文件态全零 = BSS，运行时
     XML 解析回填 ⇒ 缺省键 = 0）；DSI/EDP 两族共用槽位（union，如 slot 0xC856
     = DSIRefreshRate↔EDPRefreshRate）。值域解码 = schema×XML join（本机 58 键
     有值，其余代码零默认）。消费链 = `FUN_00007704(dev,1)` 平台取 XML →
     `FUN_0001862c` schema 状态机解析回填 → MDPDetectPanel 快照 0x618B 到
     display ctx。附：**第二 schema 表 @0x404ba ×10 = SPR 锐化配置族**
     （AdaptiveFilter/ColorPhase，惰性支线）。
  2. **冷会话 init/term 序列全文解码**（= 明文 hex 就在 XML 里）：init 26 行 =
     FF AA 55 A5 页族 + `F0 55 AA 52 08 xx` 页解锁×4（r22 家族）+ 0x91 块 18B
     + `05 2C` + `39 11` sleep-out + `FF 78`（=延时 120ms 约定）+ `39 29`；
     **逐行 ≈ 我方 fork init 表同源等值**（微差 3 处：stock `15 35 00` vs 我方
     `05 35`；stock 0x51=0x0FFF 满亮度 vs 我方 0；stock 无 E2-E7 尾 6 条 =
     我方独有，出处 vendor kernel panel-boe-cmd.dts）⇒ init 内容轴再排除。
     Term = 28/10/FF 78。
  3. **demura 定谳（档案假说正邻域）**：`DSIDemuraPanelIDReadCMD = 06 00 DA`
     （DT=0x06 DCS 读，cmd **0xDA = GET_ID1**）；`DSIDemuraPanelID = {期望 ID
     0x471, demura 缓冲物理地址 0x122e7000}`（vtdr6130 demura 面板实例）。
     消费端 = MDPDetectPanel：ID 槽非零 → 存 ctx 静态配置；ReadCMD 有效 →
     运行时发读。**本机 BOE XML 两键全无（全库 39 XML 仅 2 个 demura 面板有）
     ⇒ stock DisplayDxe 在魅族20 上 demura 全惰性 = 主机侧档案选择路径不存在**，
     与 0xB 特类三重实测互证；DisplayDxe 内另有 DPU 后处理级 demura 系统
     （`demura_config_%016llx` 时间戳文件族 + MDPDemuraSetupConfig）同被键门控。
  4. **TE 族对拍表（B-list TE pacing 的 stock 参考面）**：全库 39 面板 XML 只设
     4 键（Enable=True / DedicatedPin=True / StartPos=InitVal=VActive；仅 2 个
     secondary 面板多设 Select=1），**其余 8 键全库零先例 = 永远零默认**（ABL
     轮询态无需 RD_PTR 中断域）。我方 fork tearcheck 现值（phys_cmd:394-400）=
     vsync_init_val 2400 / start_pos 2400（**= stock 全等**）/ sync_cfg_height
     2×vtotal / rd_ptr_irq 2401 / threshold 1023×2 / hw_vsync_mode 1 —— 差异
     全在 ABL 不消费的中断/阈值域 ⇒ **TE pacing 候补无 stock 可平移旋钮，
     记档不开工**。
  5. **dis_id 勘误**：dis_id = **GETPANELID 平台调用**（`FUN_00007704(dev,4)`，
     XBL 域），DisplayDxe 只做 24-bit 六 nibble 打印（`0x4DB501` 印证 stock
     bootargs）+ 写 UEFI 变量 0x358cc；**「id→XML 映射表在 DisplayDxe 代码内」
     旧注（dig FINDINGS）作废** —— 面板 XML 选择在平台域（GETPANELCONFIG）。
     附带确认 `#override:` 串 = DisplayPanelOverride UEFI 变量覆盖路径。
  6. **残面**：PPS = 137B（128+9 封装）缓冲 @ctx+0x168、DSCEnable 门控
     （MDPDetectPanel），**内容填充函数未逐指令定位**（「13 族硬编码」推论
     维持置信中高不升级——首枪判负后内容值轴已死，不追）；DPU 侧 DSC 编码器
     编程函数 0x26ad0（rc/QP 表位打包 + PPS 地址寄存器 0x2c688 写入）在档。
     B-list 首帧杀 vblank 族 = 唯一剩余候补（kernel 侧，与此轮无涉）。

  **本轮判词：DisplayDxe 标准域扫描收官——键表/值域/TE/demura/init 序列/dis_id
  六面全部落定，无一个「stock 有、我方无」的会话级旋钮（除已判负的内容值族）。
  病根进一步收缩到：XBL 域（GETPANELID/GETPANELCONFIG 所在的会话语境）与
  vendor 专有非命令维度。**

  **条 8·XBL 会话语境 RE 收官——XBL 零面板域 + GETPANELID 供给侧勘误定谳
  （10-29 零设备纯宿主轮，队列②；全量 = docs/XBL-RE.md）**：

  1. **XBL 零面板域（结构性）**：xbl 分区 = loader 桩 128KB@0x22126000 +
     ELF#2 ~208KB@0x20412800（SMEM/IPCC/证书）+ 主镜像 ~832KB@0x14800000
     （sbl1 流程/DDR 训练/PMIC/XBL Config）；xbl_config = DDR 训练包+双
     kailua DTB+DCB/CPR，零面板域。全镜像 panel/dsi/splash 族 strings 只
     命中 `/sw/pmic/pm/display` ⇒ **splash 会话整体由 uefi 分区 DisplayDxe
     建立，XBL 不碰 DSI/DDIC/帧缓冲**。
  2. **GETPANELID 供给侧勘误（条 5 的「XBL 域」标注作废）**：
     `MDPPlatformConfigure` 分发器就在 DisplayDxe 内部（0x7704）；type=1
     实读 = DSI 发页解锁 `39 f0 55 aa 52 08 03 6f` 后读 DDIC `0xDF`(23B)
     + `0xA1`(4B)，`panel_id = DF[0]<<16|A1[0]<<8|A1[1]`（0x4DB501 逐位
     吻合）；type=4 回缓存、type=10 回 XML 表指针（&0x46fd8+idx*0x52）。
     **供给侧全在 DisplayDxe，XBL 无涉。**
  3. **XBL 对显示域的全部贡献（三条非命令维度，全带地址证据）**：①PMIC
     OLED 轨默认电压（DT `/sw/pmic/pm/display`：ELVSS 0xfffff060/ELVDD
     0x11f8/OLEDB 0x1900；主镜像 PMIC DT 解析器 boot 时应用，引用点
     0x1480CE44）；②显示内存保留区（Display Reserved 0xB8000000+43MB =
     splash 帧缓冲域/disp_rdump_region 8MB/Display Demura 43MB）；③
     `EnableDisplayThread=1`（UEFI 面板初始化并行线程旗标）随 uefiplat
     递交。另：DisplayDxe case 0 含 **PMIC GPIO 上电序列**（VDDI 5ms→
     VDDR 5ms→VCI 10ms + TLMM 复位 10ms×3，hw_id/project_id 分支选
     GPIO 组）= stock 上电时序 ground truth。
  4. **uefiplat.cfg 双副本对拍**：XBL DT `/sw/uefi/uefiplat` payload（8342B，
     loader 建 HOB 源）vs UEFI FV 内置份（8286B，UefiPlatCfg.c 源）**漂移
     实锤**——Display Demura 0xA2A80000↔0xEEB00000、PIL/TZApps 布局、
     EnableLogFsSyncInRetail 0x0↔0x1。本机 demura 惰性 ⇒ 只记档。
  5. **判词**：XBL 域挖穿，「splash 会话缺失维度」收缩为有地址证据的语境
     差候选清单（页解锁域 f0 55 aa 52 08 族/PMIC GPIO 上电拍数/OLED 轨
     默认电压对拍三件，XBL-RE.md §6.4）+ B-list 首帧杀 vblank 旋钮（地位
     不变）；设备日验证留拍板。

**条 9·S5 续轮：唤醒重载路径七缝对拍 + DDIC 考古宿主半边（2026-10-29 宿主轮；
判据升级三件：唤醒语境差定位 / B-list 重排 / DDIC 家族锁死）**——素材 =
vendor 全源码树（s5-rea/vendor-display-drivers，display-kernel.lnx.5.15.r10-rel）
vs 我方 fork（panel-boe-meizu20.c + mainline msm dpu1/dsi）；stock FDT 面板节点
验尸 + GitHub 同族驱动检索。

  **缝 1【头号缝·唤醒语境差定位】suspend→resume 重发序列**：
  stock suspend 链（`dsi_display_unprepare` dsi_display.c:9039 固定序）=
  OFF 集合（0x28/0x10，`dsi_panel_disable`:4905 发出，**失败被吞 rc=0 假成功**:4913）
  → POST_OFF → ctrl_host_disable（先 flush 异步 tx:3056）→ LINK clk off →
  ctrl_deinit → **PHY disable** → CORE clk off → isr down →
  **post_unprepare = reset 拉低（stock FDT 无 always_on 属性）+ pinctrl
  suspend + VREG 全断**（`dsi_panel_power_off`:395 只动 GPIO/pinctrl/vreg，
  零 DCS）。stock resume 链（`dsi_display_prepare`:8210 + `enable`:8658）=
  **VREG on → pinctrl → reset 全序列（1,10,0,10,1,10）→ CORE clk → PHY sw
  reset → PHY enable → ctrl init → 错误处理器注册 → host enable → LINK clk →
  soft reset → PRE_ON → ON 表（0x11/0x29 + 页解锁，DTSI 透传）→ PPS 动态生成
  重发（`dsi_panel_update_pps`:4351，`enable`:8717 处，每 enable 且非
  DMS_FPS；LP 态默认:2059）→ engine enable → POST_ON**。
  我方真睡路径 = unprepare 0x28(+5ms)→0x10(+120ms)→**留轨不复位（M3）**；
  prepare keep_rails 直返；enable_once = init 表前半→PPS（早发，默认
  pps_late=false）→COMP→5ms→init 表后半（0x11/0x29）→20ms→sanity 0x0A 读
  （HS 态:1219 剥 LPM）→失败 schedule recovery 双遍。
  **判词：stock 唤醒 = 冷启等价（DDIC 全掉电重启 + reset 时序全跑 + OTP/demura
  自加载完整 boot 流程）；我方 = sleep 态留轨重放（DDIC 不重启）。M3 留轨
  设计与 stock 语境结构性相反**——但 E1 实锤「复位/断电后重放 = 固定马赛克」
  vs stock 断电路径冷启干净 ⇒ 差异收敛到**断电后的重载语境**（DisplayDxe 冷
  启三连 f0 aa 10 / 65 04 / cf 4b + PMIC GPIO 上电拍数 VDDI 5ms→VDDR 5ms→
  VCI 10ms + OLED 轨默认电压 + on-command 全表）——§4.4 病根（DDIC sleep-out
  自重初始化）在 stock 语境被「全新 boot 流程」覆盖，我方语境暴露。
  **D3 语境差三件的地位升格 = 「唤醒冷启等价化」实验的前置对拍**。vendor
  OFF 吞错（:4913）= stock 自身暗坑，判读不为怪。

  **缝 2【B-list ⑤ 收窄】双 INTF 关闭顺序 + PHY 保存恢复**：我方 = 单 DSI
  单 INTF cmd mode，**双 INTF 顺序轴结构性不适用**（B-list ⑤ 收窄为 PHY
  单轴）。PHY PLL save/restore：我方 mainline 在位（suspend 侧
  dsi_manager.c:370 `msm_dsi_phy_pll_save_state`；enable 侧 dsi_phy.c:791
  restore 在 ops.enable 之后，4nm V5.2 cfg = dsi_phy_7nm.c:1489，全 5nm/4nm
  cfg 均挂 save/restore ops）；**vendor dsi_phy.c 无任何 save/resv 逻辑**
  （全树零命中）= vendor 唤醒走 PLL 重训路线。此轴我方 ≥ vendor，非缺失项。

  **缝 3【B-list ④ 除名】VBIF AXI halt 握手**：vendor 全树
  `sde_vbif_halt_xin_mask` 唯一调用点 = `_sde_kms_secure_ctrl_xin_clients`
  （sde_kms.c:277）= **secure-VM VMID 切换路径**；unprepare/power-event 通道
  无 halt（sde_power_handle 全文零 vbif）。B-list ④ 判词更新：「缺失」前提
  不成立（vendor 亦无此形态；android-mainline-port skill 案例为彼 SoC 特例
  不可平移）→ **记档不开工**。dsi_err status=4 = 链路真断实证（0xC4 轮），
  与 VBIF 无关的定谳不变。

  **缝 4【B-list ② 升级 = patch 候选成立】首帧杀 vblank 族**：我方两处同款
  形态（dpu_encoder_phys_cmd.c RDPTR 首超时即注销 + dpu_encoder.c
  frame-done = 5×1000/vrefresh 公式）。魅族 22 m2582 修法（参考仓 commit
  fb4e8c5d「fix the command-mode frame handoff on DPU 12.3」）判据三件：
  ①RD_PTR 注销门控到 `DPU_ENCODER_FRAME_EVENT_PANEL_DEAD`（一帧慢 ≠ 永久死
  commit 路径）②frame-done = vendor 84ms 平值（≥24fps 面板；120Hz 帧时
  8.3ms）③TE pacing hw_vsync_mode=1 + 0xFFF0（tearcheck 单缓冲，源自 boot）。
  **patch 候选 D4-2 = ①②移植**（③TE 轴 10-21 已判无旋钮记档不开工）。上机
  判据 = 冷启 restart 双遍消失 / 唤醒首轮 kickoff 不再 NEEDS_HW_RESET。

  **缝 5 PPS 重发位**：stock = PPS 动态生成（`dsi_dsc_create_pps_buf_cmd`，
  **不从 DTSI**），发送点在 **dsi_display_enable 内、ON 表之后**（:8717，每
  enable 且非 DMS_FPS），LP 态。我方 = enable_once 早发（sleep-out 前，默认）
  + P2 旋钮晚发（ON 表后）——**P2 旋钮语义 = stock 语义**；我方默认态与
  stock 不同位（日用 bloff 结构性免疫；真睡实验默认应置 P2）。0x91 读回镜像
  判读不变。

  **缝 6 页解锁域（kernel 侧半边排除）**：vendor kernel 源码 `55 aa 52 08`/
  `ff aa 55 a5` 全树三重变体 grep 零命中 = **stock kernel 不做页解锁**——
  解锁字节全部在 DTSI on-command payload 内按 7 字节头（type/ch/flags/
  post_wait/len/len）原样透传（`dsi_panel_create_cmd_packets`:1936）。我方
  init_cmds 含 8 处同款解锁段（XML 拷贝）= 内容域等值。XBL-RE §6.4 候选 a
  的 kernel 侧半边排除；差异只剩固件域（DisplayDxe GETPANELID）与设备日 D3。

  **缝 7 DSC 重编程触发**：stock = ROI 变更才重编程（（九十二）判读）vs
  主线每 kickoff 幂等；唤醒首轮 kickoff 数对拍 = 设备日观测项（D2 顺带），
  宿主侧无新判据。

  **§2 DDIC 考古·宿主半边交付**：
  1. **stock FDT 验尸**：节点 `qcom,mdss_dsi_meizu_amoled_boe_cmd`
     （phandle 0x743），1080x2400@120/90/60/144 四档 timing，DSC 1.2 slice
     540x20、2/pkt、8bpp/10bpc；**ESD = REG_READ 模式读 0x0A 期望 0x9C，
     esd-check-enabled 在用**（vendor 有完整 ESD 自愈通道：失败置
     esd_recovery_pending → 吞 DCS → bridge pre_enable 清标志 +
     dsi_phy_lane_reset/dsi_ctrl_soft_reset 重建）；off-command =
     `28 00 → 10 00(120ms)`；reset = 1,10,0,10,1,10；on-command **双解锁域
     并存**（ff 20/24/10 单字节页 + fb 01 MSB 解锁 + ff aa 55 a5 80/00 工程
     对）；**无 qcom,demura-panel-id**（与 10-21 XML 判读互证：冷会话 demura
     惰性）。
  2. **0x10a 编码勘误**：status-command u32 0x10a 的 payload 字节 = data[7]
     = **0x0A**（Get Power Mode；解析布局 = `dsi_panel_create_cmd_packets`：
     type=06 短读、flags data[3]=0x01=**MIPI_DSI_MSG_USE_LPM 即 LP 读**）。
     我方 r22 dcs_read **已是 LP**（驱动 625 行加 LPM）——「0x0A 机制性
     不可读」的剩余候选解释 = **读前页域状态**（读前需回 page 0；stock ESD
     读发生在帧间 = DDIC 处 page 0）或 BTA 路径差异（vendor dsi_ctrl_cmd_
     transfer vs mainline dsi_host BTA）。**D1 探针协议增补：读前先回
     page 0（`f0 55 aa 52 08 00` 或 `ff 00`）再读**。stock 健康值 0x9C 与
     我方 sanity check 位组合兼容（0x9C & 0x1C = 0x1C 全中，无矛盾）。
  3. **家族锁死：Novatek NT37700 系（BOE 委工）**。四链吻合：①`F0 55 AA
     52 08 + page` 页切换宏 = NT37700F 上游驱动逐字同
     （panel-novatek-nt37700f.c:43，Pixel 7 Pro Tianma 面板）②`FF AA 55 A5
     80/81` 工程域同款（同驱动 :60/:65）③`FB 01` MSB 解锁 = Novatek 特有
     ④ESD 0x0A→0x9C 模式同族。panel_id 0x4DB501（DF[0]=0x4D, A1=B5 01）
     待 D1 实读定变体（NT37700F/P/定制）。同族参考件三份：上游
     nt37700f 驱动（页 0x00/01/02/04 域 + 0x6F 二级指针 + 0xC0/CA/CD/CC/
     D0/B1 位）+ 华为 boe_nt37700p（NT37700P 变体存在性，Mate 40 系）+
     小米 mi_dsi_panel `F0 55 AA 52 08` Level-2 解锁（:3854，BF 灰度域）。
  4. **D1 上户口判读表**：0x0A→0x9C 健康位 / 0xDA·DB·DC=ID1-3 / 0x04=DDB /
     0xDF(23B)→[0]=0x4D 期望 / 0xA1(4B)→B5 01 期望 / 0x91=PPS 镜像（已
     验证可读 192B）。前置探针 = page-0 归零再读。

  **条 9·D1/D3 设备日实测（2026-10-29 晚，r91 在机屏亮活会话；读通道 =
  debugfs dcs_read/dcs_write）**：
  - **0xDF 命中**：stock 前缀 `f0 55 aa 52 08 03 6f`（6B payload，XBL-RE
    GETPANELID 同款）后读 = 23B ASCII 模组串 **"MZ1300043601ECQM3AW03MR"**
    ——DF[0]=0x4D 即判读表期望（0x4D = ASCII 'M'，panel_id 高字节真身）。
  - **stock 6B 前缀是 0xDF 可读的必要条件**：page-0（`f0 55 aa 52 08 00`）
    与 page-03 裸 5B 形态下 0xDF = 192B 全零——0x6F 尾字节（二级指针域）
    参与。
  - **0xA1/0x0A/0xDA·DB·DC/0x04 = 主线读路全零载荷（len=0，事务级成功）**：
    每读重发 stock 前缀也无效；「读前回 page 0」探针对 0x0A **未解锁** ⇒
    「读前页域」候选部分证伪，剩余候选收敛 = vendor dsi_ctrl RX 机制差
    （stock ESD 同地址可读、4B/23B 短读语义）。panel_id 低两字节（B5 01）
    主线读路暂缺。
  - **实证判词：主线读路可读面 = {0x91, 0xDF(stock 6B 前缀)}**；D1 上户口
    以 0xDF 模组串为准（MZ 魅族件号族，与 NT37700 系 BOE 委工相容）。
  - **D3 三件实测**：①页解锁域设备半边补齐 = stock 前缀在我方活会话有效
    （域本身无语境差，差在 stock 唤醒路径是否发它 = D2 观测项）；②**PMIC
    上电拍数差实锤** = stock VDDI 5ms→VDDR 5ms→VCI 10ms vs 我方 VDDIO
    2ms→VDD 5ms→VCI 0ms（reset 轴已 E4 对齐）——D4-1 弹药（三行 mdelay，
    拍数轴未单变量过）；③OLED 轨电压 = **等值语境候选降权**（XBL 在我方
    链上照跑共担电压设置，我方 DT 零配置，无需动作）。

  **B-list 判词汇总（本轮后）**：①VBIF 降级（10-21 判过）+ ④除名 + ⑤收窄
  = 三族记档；②升级 D4-2 patch 候选（判据齐）；**新列 = P2 默认态翻转**
  （pps_late default=true 对齐 stock）。设备日 D4 排面 = D4-1 唤醒冷启等价
  实验（D3 前置对拍后决定，高风险高信息）/ D4-2 vblank 修法移植 / D4-3 P2
  默认翻转 / D4-4 sanity 探针改 LP+回 page 0（联动 D1）。

**条 10·21 Note 仓对拍——gate 判毕收门 = 空样本（2026-11-06 宿主审计轮；
leluo123/m2468-mainline，11-05 加门条件触发即审）**——
1. **面板身份定谳 = 天马 ILI7838E（Ilitek DDIC）**：stock dtbo fragment@71 =
   `mdss_dsi_xjmz_amoled_tianma_cmd`；其仓自述「21 Note 是天马，魅族 20 是 BOE，
   时序/DSC/初始化全不一样」。⇒ **11-05 家族判词「20/21Note/22 = BOE+NT37700」
   对 21 Note 证伪**，修正为：20+22 = NT37700 系，21 Note = Ilitek 系（魅族同族
   混面板供应商）。⇒ gate 前提（彼仓修法 = 第 2 个 NT37700 DDIC ground truth
   样本）**落空 = 空样本，无可移植修法**。
2. **彼仓花屏案 = 另一病相**：滑动时右侧中间偏上**局部**花屏（位置固定、静态不
   明显）≠ 我方真睡唤醒**全幅**马赛克。其「根因已定位」（11-01）= 我方 fork 的
   `msm_dsc_stock_content` 旋钮轴（VESA 表 12 vs vendor tier 表 13；他们 11-01
   立案 E44 = knob=true）——**至今未验证**（彼 11-05 账本 subsys.display 仍
   「进行中」），不构成 ground truth。
3. **跨机三角互证（tier vs VESA 内容值轴）**：22 仓 tier 15 正确/VESA 13 噪点；
   21 Note tier 13 候选/VESA 12 出花（待验）；我方 A/B 强制 tier 13 → 唤醒花屏
   不动（内容值轴对唤醒病相清零维持）。判词 = **stock 主机侧 tier 表推导是逐
   面板 ground truth、VESA 通用表不可靠**——但我方病相（唤醒）另有病灶，此轴
   判词不变。附带：彼 PPS 实测 ILI7838E 原厂 payload flbo=12（10-29 文档）与
   11-01 tier=13 修法并存 = 上下家不一致亦在彼仓未决，勿引为定论。
4. **我方 = 21 Note 仓的上游**：CREDITS 头号致谢 nura-meizu-m2381 /
   uefi-m2381 / linux-mobile-ports（DTS 骨架/regulator 对齐/7.3 runtime PM
   模型全自我方树）；其 DSC 接入缺口（`dsi->dsc` 漏一行致纯黑零错误）自认抄
   我 `panel-boe-meizu20.c` 漏行。方法论输出实锤：彼仓设「报告_nura_DTS方法论」
   专文复刻我方 A/B 判负协议（×5 眼判/一次一变量）。
5. **影响面**：r92/v72 冻结照旧、S5 RE 候选（XBL 平台域/首帧 vblank）不变；
   gate 收门 = 花屏腿排面回归原两门（设备回链 + 用户在场）。彼仓附带通用坑与
   我方管线一致（ESP 固件过多不稳/Mu 吃预编译 dtb 非 Linux 树 dts/ESP 须
   128MB），零新增风险。蜂窝情报不入本档（见记忆 m2468 审计件）。

**条 11·D4 上机 A/B 判负 + D4-1 冷启等价化判过 = 花屏战役首个正面治疗结果（2026-11-19
设备窗；r92 判负 → r94 判过，同窗两轮）**：
1. **D4 三件判负（r92/v72，knob stock 可达态真睡×5 用户眼判 = 5/5 全花）**：
   D4-2（RD_PTR 注销门控 PANEL_DEAD + frame-done 84ms 平值，m2582 移植）+
   D4-3（wake_pps_late default=true，knob 实测 pps_late=1 生效）+ D4-4（sanity
   LP 读）零疗效。**判词 = 标准命令域主机可达维度排除面闭合**（S2 表 #9-#15 +
   D4 内核件全集），病根维持非命令维度 → D4-1（唤醒冷启等价化）升主线，照
   rootcure 卡判负出口执行。
2. **D4-1 实现**（fork `c23b9afbfdab` + `4daca08159fe`）：真睡尾 = enter sleep
   后 **reset 拉低 + VREG 全断**（stock unprepare tail 形态，keep_rails 撤销）
   + power_on 轨拍数 **2/5/0 → 5/5/10ms**（DisplayDxe case 0 ground truth）+
   **背光恢复补丁**（首轮 r93 发现真睡醒屏黑：DDIC 断电亮度锁存归零、背光核
   缓存不重写 0x51；全冷启路径补 backlight_update_status，同 bloff 捷径/cycle
   路径形态）。bloff/d28 日用捷径零改动。
3. **r94/v74 判过证据链**：真睡×5（40s 轮，knob stock 可达态）用户眼判 **5/5
   全净 + 屏亮正常**；客观面 = susp_success 5/5、resume 0.43s×5、**醒后背光
   442/3515 非零**、**dsi_err 全程零新增**（冷启等价化后链路干净拆卸重建，
   M3 时代每轮 1 条的 status=4 marker 消失）、零 recovery 事件、dsi_err 基线
   1 条 = boot 期已知 recovery 双遍。回归全绿（rtcwake/出声/GPU 钳零/传感器/
   WiFi 5G/failed 0）。
4. **M3 立论翻案记录**：旧判词「reset/断电清 DDIC 补偿态 → 花屏」（2026-09-29
   E1 轮，keep_rails 由此立）与今日实证矛盾——E1 的花屏真因 = 非冷启语境的
   重放（留轨+重放），不是断电本身；stock 每睡必断电且全净（七缝对拍）。
   keep_rails/M3 从 r94 起退役（真睡路径无断电保轨）。
5. **副产品坑**：真睡×5 协议轮间隔 ≥30s（NCM 重枚举 10-30s，40s 轮背靠背发
   射会吃掉输出）；r92/r94 首跑读回败一次（重启竞态误伤，重刷即净）——upgrade
   读回败 = 先重刷再怀疑镜像。
6. **判过去向**：r94 升现役钉（config.sh/MANIFEST 已更）；**是否发 Release 留
   用户**。残面：bloff 兜底继续留（冷启治愈现屏语义不变）；D4-1 上车后的
   E 长跑（B-1）= 顺带的 100 轮量级真睡 soak。
7. **✅ 科学解验收属实（2026-11-19 同日加验，用户全程眼判）**：r94 上三形态
   独立过——stock 形态（真睡×5）+ **legacy 形态**（knob default 显式
   pps_late=0 前置，短睡×4）+ 构建默认形态（bloff=0+pps_late=1）；两时长——
   40s 短睡 + **300s 长睡×2**（resume 0.436/0.440s）；**灭屏面**——面板单循环
   ×5（cycle 旋钮 = unprepare→prepare→enable 真掉电重建，journal 5 次
   `r22: sleep/wake cycle done`）+ 新默认态抽查×2。客观面每轮 = 背光恢复在位
   （bl=442/140 非零）+ dsi_err 零新增 + D4-4 sanity 每次冷启应答 + 零
   recovery。**判词：D4-1 治愈与包形态无关、覆盖长短睡与灭屏面，花屏科学解
   达成属实。**
8. **✅ bloff 工程解摘除（2026-11-19 用户拍板「摘除，现在做」）**：fork
   `2da7ac419574` `bloff_default=false` → r95/v75 双腿上机 **#96**（读回
   `09759c87`）——日用灭屏改走真睡路径，新默认态（bloff=0+pps_late=1）开机
   即验 + 面板循环×2 + 真睡×1 抽查全净；**TD-03 已还**。module_param 保留 =
   逃生门（`boe_meizu20.bloff_default=1` / `knob bloff`）。功耗面微变（真睡
   sleep-mode 电流 vs 黑帧近零）已知悉。§5 bloff 节自此文起 = 历史档案态。

---

## 7. 移植者检查单（在你的 DSC AMOLED 机上撞到同款病时）

1. **先分相**：冷启动花屏（多为 demura/会话建立问题，DCS 级可修）≠ 掉电唤醒
   花屏（本案）。别把两个案子的证据互相引用。
2. **先建确定性证据**：遮罩图案是否跨断电不变（拍照 + 能量图相关性）；截屏
   是否无损（分清渲染栈/通路）。确定性 + 帧缓冲干净 = 值得做科学线。
3. **排雷顺序**（按成本）：init 序列与 vendor 逐字节对拍 → 唤醒重放变体
   （最小 wake 起步）→ 供电/复位/时钟单变量 → 寄存器三态对拍（好/坏/stock，
   注意泊车态 vs 活态）→ 全量 DCS 快照（警惕只读毒寄存器——本机
   page-0 0x01 一读必楔死命令链，读档要先做安全集普查）。
4. **查你的驱动在"会话语境"上与 vendor 的结构差**：ProfileID/档案类特判
   （本机 0xB = 主机不发 PPS）、PPS 包形态（0x0A 传输层 vs 0xA0 DCS）、
   压缩包有无、on/off 命令组结构（pre-on/post-panel-on）、刷新率档位语境。
5. **保命工程解先行**：本机 bloff 语义（AMOLED 黑帧近零功耗）值得第一时就
   上——但务必保留冷启动完整会话建立路径（recovery 双遍教训），且想清楚
   它只防新增不治已花。
6. **读 vendor 参考时**：下游 techpack/display 源码公开的部分优先静态对拍；
   固件域逆向次之（本机 XBL/ABL/uefi DisplayDxe 三面已挖穿，见条 7/8；
   kernel 源码域七缝对拍见条 9）。

---

## 8. 资料地图（哪份事实在哪）

| 想查什么 | 在哪 |
|---|---|
| 面板驱动 / 调试旋钮源码 | <https://github.com/RiverKawa271828/linux-mobile-ports>（分支 `meizu20-t4b`，`panel-boe-meizu20.c` + profiles） |
| 设备包 / 内核配置 | <https://github.com/RiverKawa271828/pmaports>（分支 `meizu20`） |
| Demura/sleep-out 自重载机制 | 公开专利 EP4089666A1；Novatek 页选/解锁命令族 = mu_aloha Kailua 面板 XML 公开面 |
| 下游 msm display 源码（stock 参照） | CodeLinaro display-drivers（display-kernel.lnx.5.15.1.r*-rel） |
| 完整实验叙事（深夜二/ProfileID 破案、r22 诊断轮全系列、E/H 实验判据读数、遮罩能量图档案） | 私有工作区实验日志 + `panel-diag/`（未公开；本文已收编其全部结论） |
| 睡眠线的「睡醒」问题 | [SUSPEND-S2IDLE.md](SUSPEND-S2IDLE.md)（与本案不同域：那是系统电源态，这是面板电源态） |
