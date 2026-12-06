# 音频执行卡：复活 CS35L45 原厂扬声器保护（C 路）
> 状态：✅ 收官（2026-12-04~06）：BBPE 真凶已修上机（r178/#179）+ SEL 回落五 bug 根治（device r104-r107，冷 boot boot#1 = 9599/8626）；残面（客观面/耳判/S4）挂右喇叭换件→候补池。📚 归档 2026-12-06。

> 状态：**实现面已上机（#181/r180/v132/r103）；SEL 回落悬案挂起 → Flyme 取证窗定谳（2026-12-05 深夜用户拍板「别纠结了，直接回 flyme 取证」，全域清单 = meizu20-m1/flyme-window-capture-checklist-20261205.md；逆向参考 = docs/CS35L45-DSP-RE.md）** · 建立 2026-12-01
> · 排面定稿 = §0.6（2026-12-05，执行序 S0–S4 + 验收清单）
> 目标：根治「大音量人声杂音/颗粒」——把 stock 跑在功放 DSP 里的扬声器保护/调音链拉起来，
> 直驱退居旁路或仅在保护生效时使用。
> 仪器：`tools/audio/thd-probe.sh`（纯音 + 机载麦，客观测 THD+N） · 判据见 §4。

---

## 0. 2026-12-01 续轮进展（★保护核心启动破墙）

**★核心突破**：保护核心一直没起来的原因是 **`cd CAL_STATUS` 没写**。CSPL 启动门槛
（ROG5 主线移植实证 + 本机实测）= DSP 内存必须同时持有 `CAL_R`（7728..10454）、
`CAL_STATUS=1`、`CAL_CHECKSUM=CAL_R+1`。缺 STATUS 时实测 `CSPL_STATE=1`、
`CSPL_ERRORNO=0x0b`，`DSP_TX1` 输出雪花/不可用；补齐后 `CSPL_STATE=0`、`ERRORNO=0`。

**校准正确写法（两种，均已实测）**
1. 运行时：`Preload Switch=0`（DSP 停止）→ 按 `CAL_AMBIENT → CAL_R → CAL_STATUS →
   CAL_CHECKSUM` 写（这些控件 flags=0 非 volatile，停止时只进驱动 cache 标 dirty）→
   `Preload Switch=1` 重新加载启动，`cs_dsp_run` 前 `cs_dsp_coeff_sync_controls` 下发
   → CSPL 启动。**运行中补写无效**（核心只在 core start 时读校准；实测运行中写
   STATUS 后 CSPL_STATE 仍 1、ERRORNO=11）。写入顺序照 cs-amp-lib。
2. ★持久修法（已验证 RCV）：校准直接注入 `.bin`（ROG5 生产同款）——WMDR 追加 XM
   系数块：`offset = word×4`（28/32/36）、`type=5`（WMFW_ADSP2_XM）、`id=0xCD`、
   块头 `ver=0x814E0000`、4 字节对齐；`word7=CAL_R`、`word8=CAL_AMBIENT`、
   `word9..10=CAL_STATUS=1,CAL_CHECKSUM=CAL_R+1`。固件加载即带校准，零用户态时序。
   机侧已装 `cs35l45-{spk,rcv}-dsp1-spk-prot.bin`（6240B；spk 9599/30/1/9600、
   rcv 8626/30/1/8627），原件备份 `/root/cs35l45-bin-orig/`。判据（RCV 零运行时
   写入）：`CAL_R=8626 CAL_AMBIENT=30 CAL_STATUS=1 CAL_CHECKSUM=8627 CSPL_STATE=0
   CSPL_ERRORNO=0` ✓

**stock 校准答案键（本型号 m2381，flyme audio-post dump）**：SPK `CAL_R=9599
CAL_STATUS=1 CAL_CHECKSUM=9600 CAL_AMBIENT=30`；RCV `8626/1/8627/30`。

**XM 字偏移（debugfs 控件表实证，`.../DSP1/controls`）**：CAL_R=7、CAL_AMBIENT=8、
CAL_STATUS=9、CAL_CHECKSUM=10、CAL_R_SELECTED=11、CAL_SET_STATUS=12；CSPL_ENABLE=0、
CSPL_COMMAND=1、CSPL_STATE=2、CSPL_ERRORNO=3、CSPL_TEMPERATURE=4、
CSPL_OVERSIGHT_GAIN=5、ATTENUATION=0x4a。校准块基址 0x2800808。

**DSP_TX1 路径残留（未结）**：保护跑起来后 DSP_TX1 出正常声音（不再是雪花），但
客观测量 1 kHz 纯音仍有 **H3≈−31 dB（直驱 −49 dB）** 与 ±24/±48 Hz 边带（≈1.7% AM）；
`CSPL_ENABLE=0` 后依旧（CSPL_STATE 仍 0，该控件是否真停待考）。`.bin` 元数据表明
调音链 = `Equalizer + Actisonic + Rattle Distortion Limiter + Picl`（mono_mix/48k）——
纯音「抖」很可能来自 RDL/Actisonic 的动态处理（音乐上待用户耳判）。若音乐也抖，
下一步对照 QCOM vendor 驱动（Zenfone 8 内核 techpack/audio/asoc/codecs/cs35l45）
多做的初始化：LDPM_CONFIG、CCM_CORE_CONTROL、DSP1 stream arbiter、CSPL params 下发。

**上机现态（2026-12-01 07:40）**：SPK `DACPCM=DSP_TX1`、`DSP_RX1..8 =
ASP_RX1/ASP_RX2/VMON/IMON/VDD_BATTMON/VDD_BSTMON/CLASSH_TGT/VDD_BATTMON`（= stock）、
`Preload Switch=1`、CSPL_STATE=0、CAL_STATUS=1；RCV 已预载且保护核心运行（验证用）。
`SPK ASP_TX1..4` 仍是我们旧配置（VMON/IMON/VDD_BATTMON/VDD_BSTMON），stock 是
`DSP_TX1/Zero/Zero/Zero`（HAL XML 与 418 控件 dump 两处一致；此前写 `DSP_TX2`
是把 RCV 的 `ASP_TX2=DSP_TX1` 记混了）。

### 0.1 第二轮（2026-12-01 离线根因）：UCM 每次启用设备都把路由拉回直驱

**根因**：pmOS `HiFi.conf` 的 `SectionDevice."Speaker"` EnableSequence 写死
`cset "name='SPK DACPCM Source' 2"` / `RCV=1`。PulseAudio 每次打开 PCM（设备
启用/空闲恢复）都会重放该序列 ⇒ **功放 DSP 被踢出音频链路**，实验室里手动切
`DSP_TX1` 也随时被翻回去。这解释了「保护跑起来了但人声照样毛、不应该啊」。

**修法（Phase A，纯用户态）**：
- UCM 只钉 `DSP1 Firmware=Protection` + `Preload=1` + `DSP_RX1..8` 监视 mux
  （= stock：ASP_RX1/ASP_RX2/VMON/IMON/VDD_BATTMON/VDD_BSTMON/CLASSH_TGT/
  VDD_BATTMON）+ `SPK ASP_TX1 Source=DSP_TX2`（stock pilot）+ 音量；
  **不再碰 DACPCM**（UCM 不能把未校准的 DSP 路径强加上去）。
- route.sh 启动时做校准并**验证后才切 DACPCM**：
  `Preload 1`（加载固件、创建 cd CAL_* 控件）→ `Preload 0`（停）→ 写
  `CAL_AMBIENT=30 / CAL_R / CAL_STATUS=1 / CAL_CHECKSUM=R+1`（缓存）→ `Preload 1`
  （重新加载+run，`cs_dsp_run` 前 sync dirty 控件）→ 验证
  `CSPL_STATE=0 && CAL_R_SELECTED==CAL_R` → 切 `DACPCM=DSP_TX1`；失败回退直驱。
- 运行时序列使 `CAL_SET_STATUS=2`（= stock「Set」）；纯 `.bin` 注入是 **1**
  （「Default」），CAL_R_SELECTED 相同但来源状态不同。

**stock 工作点离线对拍（stock 运行态 vs 芯片 POR，vendor cache 默认=POR）**：
- class-H / HVLV / AUD_MEM / BST_BPE 阈值寄存器：**POR 已等于 stock 运行值**
  （DT 里的值多为冗余重申）；LDPM：主线 patch 已写 `0x1B636` = stock。
- BOOST_CCM/DCM/OV：stock 真值 = 主线 patch 值（0xF0000003 / 0x08710220 /
  0x007000D0），vendor cache 表反而是旧的 —— 已排除。
- **唯一真缺口 = `BLOCK_ENABLES2` bit13（BBPE enable）**：stock=1、我们=0
  （POR）。ABPE（bit12）stock 也是 0。→ Phase C 候选。
- **ASP_CONTROL2**：stock `ASP RX 字宽=32`（0x20 字段），主线按 S16_LE 配 16（待评估）。
- **DSP1RX5/6/7** POR ≠ stock（0x20/0x28/0x3A vs 0x28/0x29/0x21）⇒ 必须由
  UCM/route 钉死，否则保护模型的 V/I 监视输入是错的。

**上游版本口径**：当前稳定 = 7.4；我们的 fork = 7.3.0-rc6。Cirrus 的 BPE
（ABPE+BBPE）与 LDPM 补丁系列 2026-11 才进 sound tree、**排队 7.5（未发布）**。
⇒ 本轮不 rebase；真要 rebase 目标是 7.4（顺带 UFS lane-clk 修复），BPE 届时仍
需 backport。BBPE 的生效只差 1 个 enable 位（Phase C）。

**Phase B 上机测试卡** = `docs/audio-dsp-path-test-card-20261201.md`（播放中
DACPCM 不被拉回 + CAL_SET_STATUS=2 + THD 35/50/65% + 双音 IMD + 耳判）。

### 0.2 2026-12-01 晚 · 外部模型（GPT/DeepSeek）回复复核 + 新证据

> **2026-12-01 上午更新（★判词修正）**：audible「沙子」的真凶 = **BBPE**
> （`BLOCK_ENABLES2` bit13，stock=0x2010/我们=0x0010），见 §0.4。
> 下面把 fast use case 当「头号缺口」的判断作废（它仍是 stock parity，
> 但不是这次听感的根因）。

> 结论先行：上一轮根因（UCM 把 DACPCM 拉回直驱）只解释「DSP 从未在链路里」，
> **不解释「DSP 已在链路里仍发毛」**。两份回复大方向都对了一部分，但都没看到
> stock HAL 的**播放态**配置（我们此前也没有）；真正的头号缺口是
> **fast use case 参数集（`spk-music.txt` / `rcv-music.txt`）从未下发**。

**① ATTENUATION 不是遥测（DeepSeek 判断正确，已实证）**
- 解析 `cs35l45-spk-dsp1-spk-prot.wmfw` v0.61.0 控件描述符：`ATTENUATION`
  flags=`0x0003`（W|R，**无 V**）⇒ host 写的系数；读回只是写进去的
  `0x7fffff`。`CSPL_STATE`/`CSPL_OVERSIGHT_GAIN`/`CAL_R_SELECTED`/
  `CAL_SET_STATUS`/`DIAG_F0`/`SPK_OUTPUT_POWER`/`RTLOG_*` 才是 V 位遥测。
- stock 三态 dump（idle/post/incall）的 `ATTENUATION` 也全是 `00 7f ff ff`。
- ⇒ **撤回**下面 §2 的「保护环在限幅 → 排除」；§4 P1 的「ATTENUATION 随内容
  变化」判据作废。保护是否动作改用 `CSPL_OVERSIGHT_GAIN`、
  `BDLOG_MAX_EXC`、`BDLOG_OVER_EXC_COUNT`、`CSPL_TEMPERATURE`、
  `SPK_OUTPUT_POWER`、`RTLOG_*`（后两者先 `RTLOG_ENABLE=1`）。

**② stock 音乐播放态的真值在 HAL XML，不在 mixer dump**
- 三份 stock dump **全是非播放态**：`audio-post` 的 AudioFlinger 是
  `Standby: yes`、无活动轨（09:21 是通话后；idle 09:08 / incall 09:20）。
  此前「stock `Fast Use Case Switch Enable=0`」是 idle 读数，不能当播放态。
- 真值 = `vendor-root/etc/audio/sku_kalama/mixer_paths_meizu_stub.xml`
  （Meizu 专用变体；CS35L45 块 68–138 行，路径 303–340 行）：
  - `speaker` 路径 = `spk_calib` + `rcv_calib`（`bypass_*` 被注释掉）⇒
    音乐 = **双功放 DSP 路径**，不是直驱；
  - `SPK/RCV Fast Use Case Switch Enable = 1`
    （文件 `spk-music.txt` / `rcv-music.txt`）；
  - `SPK/RCV DSP1 Enable Switch = 1`、`AMP Enable Switch = 1`；
  - `DSP1 Boot Switch = 1`、Preload=1、`DACPCM=DSP_TX1`、
    `DSP_RX1..8` 监视 mux 与我们一致；
  - `Digital PCM Volume=817`（vendor 原始刻度；mainline 409 = 同 0 dB 点）、
    `AMP PCM Gain=19dB`、`BBPE Enable=1`、`SPK ASP_TX1 Source=DSP_TX1`。
- 我们对应缺口（按优先级）：
  1. **fast use case 完全没实现**：mainline `cs35l45.c` 无 fast-switch
     代码/控件；vendor 的 `cs35l45_do_fast_switch()`（`m2381-gki-modules-src/
     meizu/cs35l45/cs35l45.c` 804–980 行）= 请求 txt → 64 字写入
     `CSPL_UPDATE_PARAMS_CONFIG`（YM，400B 控件）→ `CSPL_COMMAND=8`
     （UPDATE_PARAM）→ 轮询 `CSPL_STATE=0`。stock idle 的
     `UPDATE_PARAMS_CONFIG` 首字 = `00 00 00 40 00 00 00 04 00 00 03 00`
     （= 64,4,768,1237，即 spk-music 头），而基础 `.bin` 在 YM 0 首字 =
     `48 05 00 00 …` ⇒ **stock DSP 的参数块与 `.bin` 默认不同，是运行时载入的**；
     我们的 DSP 只吃 `.bin`，没有这一步 ⇒ 保护/调音参数不是 stock 音乐档。
  2. **BBPE=0**（stock HAL=1；机侧实测 `BLOCK_ENABLES2=0x00000010`，bit13=0）。
  3. `SPK ASP_TX1 Source=DSP_TX2`（stock=DSP_TX1；仅 TX 监视口，优先级低）。
  4. `ASP RX 字宽=16`（stock=32；机侧实测 `ASP_CONTROL2=0x10180200`，
     RX width 字段=0x10；stock 播放链是 S24/S32 ⇒ 32。待评估，非首要）。
- `cali/diag` 固件与 txt 都没进 firmware 包（只装了 prot 的 wmfw/bin）。

**③ 校准/增益/PLL 三条旧怀疑的处置**
- 校准：`CAL_SET_STATUS=2`（stock 三态也是 2）、`CAL_R_SELECTED=CAL_R`，
  当前无缺口。`DIAG_F0=0` 在 stock 也如此（dump 实测），不是「stock 会写」。
- 增益结构：stock 音乐 = analog 19 dB + digital 817（≈0 dB）+ 双 SPK，
  与我们 3/409 同点 ⇒ **H5 作为「配置差异」排除**。但 DSP 路径有效电平
  **未做过等响度对齐**（mono_mix/EQ 可能更热）：直驱 H3 在 35%→50% 的斜率
  约 13 dB/dB，+1.5~2 dB 就能把 H3 从 −49 推到 −31 ⇒ 现有 H3 对比**不能**
  证明 DSP 加了失真，必须先测同一录音的基波幅度/等响度复测。
- PLL_FORCE_EN：vendor 只在 DSP 固件加载期置位（`cs35l45_dsp_loader_ev`，
  PRE_PMU 置 / POST_PMU 清），**不是播放期**；stock dump 亦为 0。
  `AL_SAMPLE_RATE_HW=0xbb80`（48k）、`AUDIO_BLK_SIZE=0x20`、
  `ADE_IN_NUM_SAMPLES=0x400` ⇒ GPT 的 P0（播放期 PLL/rate slip）不成立；
  ±24/±48 Hz 更像 DSP 1024 样本块的算法/控制环调制。ALSA period_size
  改不到 DSP 内部块，该实验判别力弱；改采样率（若固件支持）才有区分力。
- LDPM：mainline `cs35l45-tables.c` 已写 `0x0001B636`（= stock），不是缺口；
  GPT 的 LDPM 段落基于旧 tree，勿照抄。

**④ 修正后的 Phase C 顺序（详见 round-plan §5）**
1. fast use case 下发（firmware 包加 txt + 驱动移植 vendor fast-switch）；
2. 等响度 A/B（基波对齐后再比 H3/IMD）；
3. BBPE bit13 → ASP_TX1=DSP_TX1 → ASP 32 位（逐项单变量）；
4. 用 V 位遥测 + 30–60 s 高电平持续节目判断保护是否真的动作
   （热/位移保护时间常数是秒~分钟级，8 s 纯音很可能根本不触发）；
5. 仍失真才查 RDL/Actisonic/Picl 算法参数（可用 `-out` 平直参数集或
   diag/cali 固件做链路对照）。

### 0.3 实施回执（2026-12-01 08:30）

- **内核 fork**（分支 `meizu20-t4b`）：
  - `03697b7a51d8` ASoC: cs35l45: load Meizu fast-use-case CSPL params after DSP boot
    —— 从 `wm_adsp.part`（`cs35l45-spk`/`cs35l45-rcv`）选
    `spk-music.txt`/`rcv-music.txt`；解析逗号分隔 blob → 写
    `CSPL_UPDATE_PARAMS_CONFIG`（YM/alg 0xcd）→ `CSPL_COMMAND=8`
    （UPDATE_PARAM）→ 轮询 `CSPL_STATE=0`。挂点 = DSP1 preload POST_PMU
    + audio path POST_PMU（RESUME 后重试）；失败非致命（首次未校准的 boot
    会在 route.sh 写完 CAL_* 的重启后再试）。`fast_switch_done` 防重入，
    DSP stop 时清零。
  - `b6876679f6f8` soc: qcom: apr: drop GPR RX per-packet print（r39 插桩的
    `dev_info_ratelimited` 删除；r45 APM 探针用的 RX 计数器保留）。
- **firmware 包 r5**（pmaports `80c61bc`）：`spk-music.txt`（sha
  `a4a59926…`）/ `rcv-music.txt`（sha `49979757…`）装到 `/lib/firmware/`。
- **验收点**（上机后）：
  1. `dmesg | grep fast-switch` 应见 SPK/RCV 各一条 `loaded, CSPL running`；
  2. `.../DSP1/controls` 里 `UPDATE_PARAMS_CONFIG` 首 12 字节 =
     `00 00 00 40 00 00 00 04 00 00 03 00`（= 64,4,768,1237）；
  3. `CAL_SET_STATUS=2`、`CSPL_STATE=0`、`DACPCM=DSP_TX1`；
  4. 等响度对齐后 THD/IMD + 耳判（见 §0.2 ④）。
- 若 fast-switch 日志报 `write params failed`：先确认 debugfs 控件名是否
  为 `CSPL_UPDATE_PARAMS_CONFIG`（wmfw 原名；stock dump 显示成
  `UPDATE_PARAMS_CONFIG` 是 vendor 驱动的别名），再查 boot/校准时序。

### 0.4 ★判词（2026-12-01 上午）：真凶 = BBPE（`BLOCK_ENABLES2` bit13）

- **判据（I2C 直读，协议已用 DEVID 验证）**：SPK(0x31)/RCV(0x30)
  `BLOCK_ENABLES2` 均 = `0x00000010`（bit13=0；stock 值 `0x2010`）。
  I2C 写 `0x2010` 后 **用户耳判「音频很干净」**。此前的 fast-switch/
  校准/DSP 路径都不是这个「沙子」的根因。
- **机制**：BBPE = boost/headroom。50% 下直驱与 DSP 都在功放电压级削顶
  （H3 −10 dB 级）；保护核心 `CSPL_OVERSIGHT_GAIN=1.0`、
  `BDLOG_OVER_EXC_COUNT=0`——它只管热/位移，不管电压削顶。补 BBPE 后
  headroom 回来，沙子消失。
- **驱动修法（最终）**：`f8a8ceb580aa` 在 DSP1 `Preload` 的 **PRE_PMU**
  （`wm_adsp_early_event` 之前 = DSP 核启动前）写
  `BLOCK_ENABLES2=0x2010`。**不能在 DSP 启动后写**：
  `238567f4e540` 的 GLOBAL_EN POST_PMU 版本整寄存器写会清掉 `cs_dsp`
  位/校准（实测 `CAL_R_SELECTED=0`、`CSPL_OVERSIGHT_GAIN=0` → 保护
  静音、无声）。`f19f13b4eb34` 的 probe patch 条目也不够（regcache RMW
  丢 bit13，实测 cache `0x08000010`、硬件 `0x00000010`）。
  直驱路径靠 UCM 的 `Preload=1` 覆盖；**精确写，不要 set_bits/RMW**。
- **CAL 时序铁律（r177 事故）**：写 CAL_* 前 DSP 必须真停
  （`.../DSP1/running=N`）；有播放流时 `Preload 0` 停不下核，CAL 只进
  cache 不同步，同样 `CAL_R_SELECTED=0` → 保护静音。route.sh 的
  `cal_amp` 必须加 `running=N` 检查（PA 停止/流 suspend 后再校准）。
- **fast-switch 定位修正**：`03697b7a51d8`（spk-music/rcv-music 下发）仍是
  stock parity（stock HAL 的 speaker 路径确实这么做），但**不是**这次听感的
  根因；保留，别再把它当第一嫌疑。
- **保护路径现状（未结）**：route.sh 的校准验证读 volatile
  `CSPL_STATE`/`CAL_R_SELECTED`，DSP 休眠时读为空；PA 占着功放时
  `Preload 0` 停不下 RCV → fallback 直驱。直驱+BBPE 已是干净声；若仍要
  DSP 保护，另修 route.sh：PA 停止时校准、用非 volatile `CAL_R` 判据、
  上机后再读 V 位遥测。
- **PA 层**：卸载 `module-suspend-on-idle` + `tsched=no` 是针对「断开又
  接上」嗒声的尝试（运行时生效，重启回默认）；若嗒声回来再持久化
  （PA drop-in / 设备包）。它与本次「沙子」是两件事。

### 0.5 2026-12-04 收尾裁定（用户：不搞直驱，只对齐上游做法）

- **用户裁定**：设备不再动；**直驱只诊断，不做交付**；DSP 路径按
  **上游/stock 做法**重做，不用 I2C/手动 hack 收尾。
- **本轮上机态**：`#179 + r178 模块 + ESP v122 + mu-r173 + device r100 +
  fw r5`；`BLOCK_ENABLES2` 硬件读回 `0x08002010`（BBPE ✓）；`DACPCM` 由
  route.sh fallback 直驱（诊断态）；**DSP 路径未验收**。
- **下轮（唯一主件）**：按 stock HAL 时序/上游 7.4-7.5 BPE 系列重做：
  ①BBPE 在 setup（r178 已前置）；②CAL 用 stock `DSP Set` 语义（不是
  `cd CAL_*` + Preload hack）；③fast use case 在 path enable（stock
  `speaker` 路径）；④`DACPCM=DSP_TX1` 最后切；⑤校准前确保
  `DSP1/running=N`；⑥route.sh/UCM 启动序按上游形态（PA 不占功放/校准前
  停流），失败回退只当日志，不作为交付路径。
- **验收（用户耳判为主）**：大音量音乐「沙」消失且不压音量；DSP 保护
  telemetry（`CSPL_OVERSIGHT_GAIN`/`BDLOG_*`/`CSPL_TEMPERATURE`）随持续
  大电平节目动作；放音中 `CAL_R_SELECTED` = 9599/8626。

### 0.6 排面定稿（2026-12-05，用户拍板重心转音频；GPT 外脑计划复核收编）

> 用户与 GPT 对探讨后定：下阶段重心 = 音频专项收官；录音链已完成不再动；
> WCD/SWR 不与扬声器混线；CS35L45 DSP 路径 = 唯一主件。
> 原则（用户定）：**先建立可重复诊断基线，再改驱动；先每条路径独立正确，
> 再整机集成**；「开了 DSP 听着好一些」不算完成——必须遥测 + 等响度客观证据。

**GPT 计划判读（对照我方现态的修正，修正后照单执行）**：
- ✅ 采纳：六步主任务（与本卡 §0.5 下轮清单完全一致，两版互证）；等响度
  对齐升为硬门（§0.2③ 已有判词）；保护遥测 30–60s 持续节目判据升为验收
  硬门（§4 P1 已有）；「校准前 DSP 真停（`running=N`）」「校准/启动失败
  不静默 fallback 冒充成功」两条铁律照抄；验收清单见下。
- ❌ 修正 1（蜂窝）：GPT 状态表「蜂窝挂起」不对——蜂窝 ✅ 已收官
  （registered + 数据面 NM 标准形态 + 短信 + 双卡自动化，11-19~11-25）；
  残面仅 IMS/通话链（挂起档）。
- ❌ 修正 2（WCD/SWR）：GPT 建议「排在 CS35L45 之后单独攻关」——按 P0
  审计（stock `wcd-disabled=1` + swr-dmic 全 disabled）+ 板级事实（无
  3.5mm、USB-C 模拟缺席），WCD 在本板**无用户可见功能目标**（录音 = VA 宏
  已收官、听筒/扬声器 = CS35L45）；TX CLASH 挂起档维持**判负挂起不开工**，
  除非用户日后点名实验性复活（AUDIO-METHOD §1.3）。
- ❌ 修正 3（NFC）：GPT 排「复审」——素材已在手（st21nfc 全源 + I3C 0x28
  定谳），= 候补池点名制，无需复审。
- 摄像头产品化路线照单 = 既有残面清单（AE/AWB yaml 四颗同治 + GN5 AF +
  GD2/5E9 GUI 颜色眼判），无新工作；指纹可行性调查排其后。

**本轮执行序（S0–S4，每步独立可停，判据先行）**：
- **S0 基线固化（零驱动改动）**：现机直驱 fallback 态就是基线——
  `thd-probe.sh` 按固定协议跑全并落表进 §8：固定 WAV（48k/16-bit）、
  音量 35/50/65% 三档、H2/H3/H4/THD+N + 双音 IMD、30–60s 持续真实节目
  （非满幅正弦轰炸；机载麦固定位置）。
- **S1 fork：CAL 走 stock `DSP Set` 语义**：现驱动只暴露 `cd CAL_*`
  （§3 已记）——补 stock HAL 校准控件组语义（`CAL_SET_STATUS=2` =「Set」）；
  写入门 = `DSP1/running=N`（r177 铁律，§0.4）；BBPE 维持 r178 Preload
  PRE_PMU 前置（上机读回 `0x2010` ✓，不再动）。
- **S2 route.sh/UCM 生命周期重写（device bump）**：序 = Preload→固件→
  停流确认 `running=N`→CAL→reload→`CSPL_STATE=0 && CAL_R_SELECTED==CAL_R`
  验证→fast use case（kernel `03697b7a51d8` 已在 DSP boot 后下发；核对
  挂点对齐 stock「path enable」语义，§0.5③）→**最后**切 `DACPCM=DSP_TX1`；
  失败只留日志/诊断态，**不静默 fallback 直驱当交付**（12-04 裁定）；
  UCM 继续不碰 DACPCM（r100 判词维持，防 EnableSequence 覆盖复发）。
- **S3 上机验收（用户在场；耳判为主 + 客观为证）**：
  ①保护遥测动作：30–60s 高电平节目下 `CSPL_OVERSIGHT_GAIN` 偏离 1.0 /
  `BDLOG_MAX_EXC` / `BDLOG_OVER_EXC_COUNT` / `CSPL_TEMPERATURE` /
  `SPK_OUTPUT_POWER` 有变化（先 `RTLOG_ENABLE=1`；不看 `ATTENUATION`）；
  ②等响度 A/B：DSP 路径 vs 直驱基波对齐后再比 H3/IMD（§0.2③：电平差
  1.5–2 dB 就能把 H3 差 18 dB，不对齐的比较无效）；
  ③耳判：大音量人声「沙」消失；「越放越沙」残留复判；
  ④放音中 `CAL_R_SELECTED` = 9599/8626；
  ⑤回归：mic 双麦、听筒 375/3、BT、s2idle 睡醒。
- **S4 系统集成（S3 全过才做）**：冷启自动加载；暂停/恢复/切歌/换流不
  重下固件不长时间静默；PA/UCM 不拉回 DACPCM；双 amp DSP 态一致；Plasma
  会话默认 sink 正确；停止后无异常电源态；DSP 故障有明确日志不静默伪装。
  通过后本卡升 ✅ 收官，定版三写（config/MANIFEST/pmos AGENTS）。

**验收清单（收官定义；WCD 不在其中 = 不是本线的否决条件）**：
- [ ] 两颗 CS35L45 独立 probe + 各自专属固件（spk/rcv 不混用）
- [ ] BBPE 读回 stock 一致（`0x2010`）
- [ ] SPK/RCV 校准被 DSP 实际采用（`CAL_R_SELECTED`，Set 语义）
- [ ] fast use case 按 stock 时序下发（`UPDATE_PARAMS_CONFIG` 头 =
      `00 00 00 40 00 00 00 04 00 00 03 00`，§0.3 判据）
- [ ] `DACPCM=DSP_TX1` 为正式播放路径，无 fallback
- [ ] 大音量人声耳判干净 + 等响度 H3/IMD 达标（目标 §4 P1：50–70% 档
      THD+N ≤ −30 dB）
- [ ] 保护遥测随持续节目动作（30–60s 节目级，非 8s 纯音）
- [ ] 播放/暂停/恢复/切歌/冷启稳定
- [ ] Mic1/Mic2 录音回归 ✓
- [ ] WCD/SWR 挂起理由在档（本节修正 2，独立子项目不阻断收官）

### 0.7 下轮细排（2026-12-05，按现场代码核过；S0–S4 的落地级拆解）

**现场基点（2026-12-05 核实）**：
- 内核 fork tip `f8a8ceb580aa`：BBPE 写在 `DSP1 Preloader` PRE_PMU（`cs35l45.c`
  约 :147，`regmap_write` 精确写——勿改 set_bits/RMW，regcache 丢 bit13 有前科）；
  fast-switch（`03697b7a51d8`）挂在 preload POST_PMU + audio path POST_PMU 双点
  （`cs35l45.c` 约 :161/:331），读 `/lib/firmware/spk-music.txt|rcv-music.txt`。
- 驱动校准面：只有 cs_dsp 系数控件 `cd CAL_*`（XM 字 7/8/9/10），**无** stock 的
  `DSP Set`/`DSP1 Boot/Enable` 控件组。
- route.sh（device r100）现逻辑 = Preload 1→等控件出现→Preload 0→写四个 CAL_*→
  Preload 1→验 `CSPL_STATE=0 && CAL_R_SELECTED`→过则 `DACPCM=DSP_TX1`、
  败则 fallback 直驱（现机诊断态即由此而来）；尾部 20×30s 漂移 re-pin 环只盯音量。

**S0 · 基线固化（纯机侧，可无人值守，零构建）**
- 现机直驱（BBPE 已修）= 基线 A。`thd-probe.sh` 固定协议：48k/16-bit 同一 WAV、
  35/50/65% 三档、1kHz 纯音（H2/H3/H4/THD+N）+ 双音 IMD + 30–60s 真实节目各一段；
  机载麦固定位置；全部原始输出归档进本卡 §8 基线表。
- 顺手记录：长节目「越放越沙」在直驱态是否仍存在（对照 DSP 路径复判）。
- 纪律：诊断后查 stray 进程（R 脚本吃核前科）；机载麦 150Hz HPF ⇒ 谐波判据 ≥500Hz。

**S1 · fork 轮（kernel bump r178→r179 ⇒ 上机 #180）**
1. **CAL 语义进内核（本轮唯一新驱动件）**：把 route.sh 的「Preload 三段舞 + 写
   `cd CAL_*` + 验证」收编成驱动侧校准接口（形态实现时定：新增 mixer 控件或
   Preload 路径内挂钩），语义三铁律——
   ①写前强制 `DSP1/running=N`（运行中直接 -EBUSY，把 r177 事故变成内核门）；
   ②写序 `CAL_AMBIENT→CAL_R→CAL_STATUS→CAL_CHECKSUM`，落地态
   `CAL_SET_STATUS=2`（stock「Set」）；③reload 后内核侧验
   `CSPL_STATE=0 && CAL_R_SELECTED==CAL_R` 并打日志。
   对拍上游：cs-amp-lib 校准语义（ Cirrus 7.4-7.5 系列）为形态参照；7.4 rebase
   仍等正式版（用户 12-04 拍板），本轮在 7.3 fork 上做，rebase 时按上游重排。
2. **fast-switch 挂点复核（不改默认行为）**：核对现挂点与 stock「path enable」
   语义的差（stock = speaker 路径 enable 时 `Fast Use Case Switch Enable=1`）；
   若实现为 UCM/route 可钉的控件（stock parity）记为候补，不强制本轮做。
3. BBPE 不动；`b6876679f6f8` 插桩摘除已含。
- **刷写面**：内核代码变更 = apk 腿 + ESP 腿（v131）同轮；DTS 零变化 ⇒ Mu 不重编。
  DTS 无关刷写按 11-20 豁免可无人值守；两腿升级走 upgrade.sh。

**S2 · device 包轮（r100→r101）**
`meizu-audio-route.sh` 按上游形态重写：
1. 时序前置：校准必须在 PA 占卡之前（service 已 Before=plasma；若仍遇占用，
   先 `pactl suspend` 双 sink 再校准）；每 amp 校准前显式读 `running`，
   非 N = 记日志**重试一次**，再败 = 停在校准失败态。
2. **fallback 语义反转**：校准/验证失败 → 日志明示 `DSP PATH FAILED` +
   落标志文件（`/run/nura-audio/dsp-path-failed`）供事后取证；直驱只留诊断用，
   **不再是交付回退**（12-04 裁定；脚本不再自动切 ASP_RX）。
3. 校准改调 S1 内核接口（单控件写，脚本不再手搓 Preload 时序）；保留旧路径
   仅作 S1 未上机过渡期的 `--legacy` 分支。
4. 验证读取在 DSP 醒态窗口内完成（休眠态 volatile 读为空的坑）；
   成功路径尾部打遥测快照一行（STATE/SELECTED/fast-switch dmesg 摘要）。
5. 漂移环扩展：除音量外盯 `DACPCM`——被 PA/UCM 拉回直驱 = 记日志 + 拉回
   `DSP_TX1`（现场抓 UCM 复发的哨兵）。
6. UCM（HiFi.conf）零改动（r100 判词），但重验 EnableSequence 无 `DACPCM` cset。
- firmware r5 不动（txt 已在）；无 Mu/ESP 需求（DTS 未变）。

**S3 · 上机验收（顺序 = 判据先轻后重；★无人值守边界：①boot 面 ②遥测面 ③客观面
⑤回归面可无人值守先跑并落战报；④耳判主门 = 用户窗**——无人值守轮不得因客观面
全绿就宣布收官，收官定版必待耳判）**
1. boot 面：`fast-switch: spk-music loaded, CSPL running` ×2；route 日志 =
   `CSPL protection RUNNING`，**无** fallback/FAILED 行；
   `CAL_SET_STATUS=2`、放音中 `CAL_R_SELECTED` = 9599/8626。
2. 遥测面：30–60s 高电平真实节目，debugfs 读 `CSPL_OVERSIGHT_GAIN`（≠1.0
   波动）/`BDLOG_MAX_EXC`（单调）/`BDLOG_OVER_EXC_COUNT`/`CSPL_TEMPERATURE`
   （爬升）/`SPK_OUTPUT_POWER`（非零）；先 `RTLOG_ENABLE=1`。8s 纯音不算数。
3. 客观面：与 S0 基线做**等响度对齐**后的 H3/IMD 对比（基波差 >0.5dB 先补齐
   再比）；目标 50–70% 档 THD+N ≤ −30 dB（§4 P1）。
4. 耳判（主门）：大音量人声「沙」消失；长节目「越放越沙」复判。
5. 回归：mic 双麦（mic-probe 非零）、RCV 375/3、BT 音频、s2idle 睡醒、
   休眠唤醒后 DSP 态（休眠重入后校准是否存活 = 新考察点）。

**S4 · 集成收官**：§0.6 清单全绿 → 卡升 ✅、定版三写、experiment-log 战报；
「越放越沙」若仍在 = 唯一允许的后续轮入口（按 §0.2④ 查 RDL/Actisonic/Picl
参数，可用 -out 平直参数集对照），不新开战线。

**风险与旧坑带用**：r177（CAL 运行中写 = cache-only 静音）；regcache RMW 丢
bit13（BBPE 精确写）；debugfs 名（`cd CAL_*` vs stock 别名
`CSPL_UPDATE_PARAMS_CONFIG`）；DSP 休眠 volatile 读空；`amixer` 只碰控件
不开 PCM（PA 占 hw:0,0）；换 tplg 必 reboot（本轮无 tplg 变更）。

**无人值守轮判据方向（2026-12-05 用户确认）**：全部对齐 stock——校准 =
stock「DSP Set」语义（`CAL_SET_STATUS=2`，`running=N` 门）；fast use case =
stock speaker 路径 enable 下发；`DACPCM=DSP_TX1` 最后切；BBPE `0x2010` =
stock parity 不动；监视 mux/音量工作点维持 stock 值。真值源 =
`mixer_paths_meizu_stub.xml`（HAL XML）+ vendor `cs35l45.c`（m2381-gki-
modules-src）+ 418 控件三态 dump；对不上的点停在「记档待拍板」，
不擅自发挥（禁猜律）。

### 0.8 调研收官（2026-12-05，外仓两仓 + 本地 vendor 源全挖；S1 设计输入锁定）

> 背景：S0 客观面因环境吵暂停（12-05 用户裁定自放自录不合适），转外仓调研
> 「别的项目有没有修好」——`meizu20-m2381/android_kernel_meizu_m2381-gki-build`
> + `baizhi958216/android_kernel_meizu_m2391`。结论：**两仓无新料；答案键 =
> 本地 vendor 源码（m2381-gki-modules-src），比运行时 dump 更硬的源码级真值**。

- **gki-build 仓**：无音频代码（standalone 只有 drm_dp/walt/fastmod）；
  modules.load 确认 stock 音频模块面 = `cirrus_cali_dlkm.ko + cs35l45_dlkm.ko`
  + qcom audio DLKM——源码全在本地归档 `meizu20/meizu20-m1/m2381-gki-modules-src/`。
- **m2391 仓**（oss/lineage-24.0-6.18，2.7G 全内核）：cs35l45.c = **主线 7.5 期
  形态**（`cs_dsp.running` 内嵌 + CSPL_MBOX PAUSE/RESUME/REINIT/HIBERNATE 命令族
  + hibernate enter/exit + `dsp_preload_ev` 单 widget 流），**无校准面/无
  fast-switch/无 BBPE widget** ⇒ 只作 7.4/7.5 rebase 的对齐参照，非本轮输入。
- **★stock 答案键（vendor 源码级，S1 实装直接照抄）**：
  1. `DSP Set CAL_R/CAL_AMBIENT/CAL_STATUS/CAL_CHECKSUM`（wm_adsp.c:3612）=
     **驱动缓存四字段**（wm_adsp.h:75-78），put 不碰硬件 ⇒ stock 结构性无 r177
     时序问题；`CAL_R` put 自动推 `checksum=R+1`；init 默认
     `8392/30/1`（wm_adsp.c:10-12，本机实测 SPK 9599/RCV 8626 覆盖）。
  2. `wm_halo_apply_calibration`（wm_adsp.c:3360-3389）：DSP boot POST_PMU 内、
     **enable_core 后 / start_core 前**，按控件名写 XM（0xCD alg）：SPK_PROT 档
     `CAL_R→CAL_STATUS→CAL_CHECKSUM`（**不写 CAL_AMBIENT**——那是
     SPK_CALI/DIAG 固件档才有，带 readback 日志）；随后 `wm_coeff_sync_controls`。
  3. `CAL_SET_STATUS` **内核从不写**（stock 值 2 = HAL 写 coeff ctl）⇒ 留 S2
     用户态，不进内核（修 §0.7 S1②「落地态 CAL_SET_STATUS=2」的归属：内核做
     Set 缓存组，word12 仍用户态写）。
  4. stock DAPM 全图（cs35l45.c:360-630）：`BBPE Enable` = DAPM 开关
     （BLOCK_ENABLES2 bit13，Entry→Exit 图）——r178 PRE_PMU 前置为等效简化，
     本轮不动（§0.6 已裁定）；`DSP1 Boot` supply(pole 200) = MEM_RDY +
     `CCM_CORE_RESET` 写 + halo_start_core + **virt2 MBOX ACK 等 100ms** +
     GPIO 配置；loader PRE_PMU = booted 守卫(-EPERM) + PLL_FORCE_EN 置、
     POST_PMU = wm_adsp_event + PLL_FORCE_EN 清（§0.2③ GPT 旧疑点全部落位）；
     fast-switch = DT `cirrus,fast-switch` 文件表 enum + Enable 上升沿触发
     （我方 03697b7a51d8 挂点等效）；Amplifier Mode = {None,SPK,RCV} 三态。
  5. `cirrus_cali.c`（209 行）= `/dev/msm_cirrus_playback` misc + sysfs：
     6 校准字 persist 私有槽（128B 文本），`resistance = cal×10000/0xD56000`
     （L=cal[2]/R=cal[5]）；GET/SET/GET_CALIB ioctl 全不碰 DSP，纯协议层。
- **1127 取证目录确认盘上消失**（mix-controlC0.txt / audio-idle / audio-incall
  零副本，Trash 无）——卡内蒸馏值仍有效，但 §6 指向的真值文件已不存在；
  开 Flyme 窗时顺手补采（见下）。
- **Flyme 窗裁定（12-05 用户问「要不要刷回」，答：现在不需要）**：S1/S2 真值已
  闭环。改判**条件弹药**，三选一才开：①S3 耳判残留需 stock **播放态**活体 dump
  （当年三态全非播放态，证据类空缺）；②ASP RX 字宽 32-bit 对齐评估；
  ③恢复 1127 丢失取证（418 三态 dump + HAL XML 全文 + logcat 校准时序 +
  persist speaker 槽 6 字读出）。
- **S0 侧记**：环境吵自录判据作废（用户在场确认）；顺手发现「播放态无声」疑点
  （PA/PCM 全 RUNNING 但机载麦零 1k）待用户耳证分辨播放腿/录音腿，不挡 S1。

## 1. 判词（2026-12-01 实测，勿重跑）

**现象**：flatpak Elisa / mpv / pacat 全部「人声发毛、颗粒、抖」；音量越大越明显。

**根因**：**扬声器被过驱动（削顶/过冲）**，不是数据链 bug。

| 判据（机载 PDM 麦，1 kHz 纯音，48 kHz） | 值 |
|---|---|
| PA 音量 50% | THD+N **−7.5 dB**；H3 −10.7 / H4 −11.9 / H5 −15.5 / H6 −17.8 dB |
| PA 音量 35% | THD+N **−30.9 dB**；H3 −48.7 dB |
| 3 dB 电平差 → 38 dB 失真跳变 | = 削顶指纹 |
| 同硬件 Flyme/Android 大音量 | 干净（用户对照） |

**为什么 Android 干净**：stock 的扬声器振幅/热保护跑在**功放 DSP**：
`cs35l45-spk-dsp1-spk-prot.wmfw` + `cs35l45-spk-dsp1-spk-prot.bin` +
`Protection: C:\Users\james\Desktop\M2391\phone\piano-noise\QQ_ring_noise_log\noise_eq_0213\pro\right.bin`
（rcv 侧为 `left.bin`）。**直驱（`DACPCM Source=ASP_RX2`）把这层整层绕开**。

**直驱态 DSP 未运行**的实证：`SPK DSP1 Protection 4fa00 {FIRMWARE,HALO}_STATE`、
`CURRENT_CPU_LOAD` 等控件读即 `Operation not permitted`（`access=r--v----`）。

> **取证环境限制（2026-12-01 用户指出）**：机载麦 THD 法只能抓住**大动态差**
> （削顶那种 20–40 dB 跳变）。安静段细节在环境噪声下测不出来；后续判据以
> **用户耳判为主** + 上面的电平-失真跳变，不要把麦测当唯一门。`thd-probe.sh`
> 按「安静环境 + 大音量对比」使用。

## 2. 已排除（别重复劳动）

| 假设 | 判据 | 结论 |
|---|---|---|
| 数字链路掉数据/粗量化 | 60 s 硬件边界录音 0 缺口；LSB 分布均匀=满 16-bit；8 路满载仍 0 缺口 | 排除 |
| 重采样质量 | 48 kHz 原生对照 + `speex-float-10` | 无关 |
| 内容 >16 kHz | 48k+16 kHz 低通对照 | 无关 |
| PA 周期粒度 | 50 ms → 20 ms（10 ms 对齐） | 略好，非根因 |
| 增益分配/垫片位置 | PA/垫片/功放数字/模拟重排 18 dB | 无关 |
| 功放错误域 | short/global/boost/undervoltage/DSP watchdog 全 0 | 排除 |
| 时基抖动 | 1 kHz 瞬时频率 stdev 0.54 Hz（稳态 0） | 无 wow/flutter |
| ~~保护环在限幅~~ | ~~`cd ATTENUATION` 恒 0x7fffff~~ | **判据作废（§0.2）**：ATTENUATION 是 host 写的系数（wmfw flags=0x0003，无 V），不是限幅遥测；stock 三态也恒 0x7fffff。保护是否动作只看 V 位遥测。 |

## 3. C 路现态与三个已知阻塞

1. **监视输入 mux 曾错**：`DSP_RX5/6/7` 语义与 stock 不符（ERR_VOL/VDD_BATTMON/TEMPMON
   vs stock VDD_BATTMON/VDD_BSTMON/CLASSH_TGT）。**已按 stock 改正**（运行时；
   重启后由驱动默认复位 → 正式修法要落到 DTS/驱动/route.sh）。
2. **`DSP_TX1` 输出雪花**：固件加载正常（"5 algorithms"），但纯音测不到（fund≈0）。
   待查：DSP 侧 media format（位深/速率）与 ASP 槽位
   （`DSP_RX1/2 = ASP_RX1/ASP_RX2` 已对；`ASPRX1/2 Slot Position` stock=0/1）。
3. **写 stock 校准值后变静音**：写 `cd CAL_R=9599 / CAL_CHECKSUM=9600 / CAL_AMBIENT=30`
   → 保护算法按 Re 判异常即静音 ⇒ **CAL_R 是逐机实测值**（喇叭直流电阻），不能抄
   stock。stock 的 `DSP Set CAL_{R,CHECKSUM,AMBIENT,STATUS}` 组我们驱动不暴露
   （只有 `cd CAL_*`）；`Preload Switch`（stock=1，我们 off）、`DSP1 Boot/Enable Switch`
   我们也没有。

## 4. 执行步骤（每步独立可停，判据先行）

**P0 · DSP 数据面（纯离线源码 + 机上可做）**
- 读 `sound/soc/codecs/cs35l45.c` 的 DAPM 路由与 `cs_dsp` 流程，确认 DSP 输入的
  audio 格式（`DSP_RX1/2` 为 ASP_RX1/2，位深是否 16/24/32 对齐）；
- 对照 stock 参数：`SPK DSP1 Protection 4fa00 AL_SAMPLE_RATE_HW`、`AUDIO_BLK_SIZE`、
  `ADE_IN/OUT_NUM_SAMPLES`（stock dump 见 §6）；
- **判据**：`DSP_TX1` 下纯音 `thd-probe.sh` 能测到 fundamental（≥50），THD+N 有数值。

**P1 · 保护校准（本机喇叭 Re）**
- 按 Cirrus 保护流程做 Re 测量（驱动/用户态皆可），写
  `cd CAL_R` / `cd CAL_CHECKSUM`（= R+1）/ `cd CAL_AMBIENT`；若主线驱动缺
  `CAL_SET_STATUS`/`Preload`/`Boot` 控件，在 fork 内补（参考 stock 控件名）。
- **判据**：播放中 V 位遥测有动作——`CSPL_OVERSIGHT_GAIN` 偏离 1.0、
  `BDLOG_MAX_EXC`/`BDLOG_OVER_EXC_COUNT`/`CSPL_TEMPERATURE` 随持续大电平
  节目变化，或 `RTLOG_*`（先 `RTLOG_ENABLE=1`）有记录；**不要看
  `ATTENUATION`（host 系数，无 V 位）**。
  `thd-probe.sh` 在等响度对齐后 50–70% 档 THD+N ≤ −30 dB；不出现保护误触发静音。

**P2 · 集成**
- `route.sh` 改为 DSP 路径钉值（`DACPCM Source=DSP_TX1` + 保护参数 + 校准值落盘），
  或保留直驱但确保保护算法在跑（若可行）；同步 UCM / device 包 bump；
- **判据**：冷启动 / 换流（stop→play）不出现「每流重下固件 2 s 静默」或 PLL 错误风暴
  （历史 §5.1）；`journalctl -k` 开流窗口 0 条 wm_adsp/PLL 错误。

**P3 · 验收**
- `thd-probe.sh` 扫音量 35/50/65/80%：全部 ≤ −30 dB（关键：高音量不再削顶）；
- 用户耳判：人声干净、低音不破；
- 回归：mic 采集（r99 双麦）、通话/听筒 verb、BT、休眠。

## 5. 可选退路（只在 C 被证不可行时启用）

- **B 用户态保护**：PA `module-ladspa-sink` + 高通 150–200 Hz + 限幅器（需装 LADSPA
  插件并调参）；好处是不碰驱动，坏处是离原厂音色更远、增加 xrun 面。
- **A 降校准上限**：把声学上限降 ~9 dB（滑条 100% = 当前 50% 响度）。**用户已否决
  「压音量」作为交付**，仅作救急。

## 6. 资源与仪器

- stock 混音器全集（418 控件，三态）：
  `~/work/meizu20-m1/flyme-forensics-20261127/{audio-idle,audio-post,audio-incall}/mix-controlC0.txt`
  （`audio-post` 即 `DACPCM Source=DSP_TX1` 的保护链配置快照）
- 本机控件 dump：`amixer -c MEIZU20 contents`
- 保护固件：`/lib/firmware/cirrus/cs35l45-{spk,rcv}-dsp1-spk-prot.{wmfw,bin}`（由内核加载，
  `right.bin`/`left.bin` 调参在 wmfw 内）
- 仪器：`tools/audio/thd-probe.sh [freq] [volume%] [secs]`
- 关键控件 numid（2026-12-01 现机）：SPK `DACPCM Source=47`、`Analog=7`、`Digital=8`、
  `DSP_RX1..8=39..46`、`cd CAL_R=101`、`cd CAL_AMBIENT=102`、`cd CAL_CHECKSUM=104`；
  FE 垫片 `stream0.vol_ctrl0=49`；RCV `DACPCM=32 / Analog=2 / Digital=3`

## 7. 坑

1. 采样率/位深对不上时 DSP 输出可能是**静音或雪花**而非报错——判据只认纯音样本统计。
2. `DSP1 Protection` 的 `state/CPU_LOAD` 控件在 DSP 未运行时读会 `EPERM`，
   这是「DSP 没跑」的可靠判据（别误以为权限问题）。
3. 直驱 ↔ DSP 切换会触发每流重下固件（~2 s 静默）与 PLL unlock/lock 各一次；
   测连续性前先让流稳定 ≥3 s。
4. 写 `CAL_R` 前先确认 DAC/SPK 处于 SPK 模式且 `Amplifier short error` 计数为 0，
   否则保护会直接静音（已踩）。
5. 机载麦有 150 Hz HPF（§AUDIO-METHOD），THD 判据只看 ≥500 Hz 谐波。

## 8. 设备侧现态（2026-12-01 收工时留档）

- 在机：**#175 + r174 模块 + ESP v118 + mu-r173 + device r99 + tools r44 + iio 3.9-r8**
- **PA 配置**：`/etc/pulse/daemon.conf` 已还原出厂默认（试验期的 10 ms 片段/
  speex-float-10 未留下；备份 `/etc/pulse/daemon.conf.bak-20261201` 仍在）。
  已落的持久修法只有 **`flatpak override --user --env=PULSE_LATENCY_MSEC=200
  org.kde.elisa`**（存 `~/.local/share/flatpak/overrides/org.kde.elisa`），
  这是「卡」的正式修法；换镜像/重装系统后要补。
- 已装 **mpv 0.42.0**（apk，2026-12-01 用户要求做客户端对照用）。
- `DSP_RX5/6/7` 监视输入按 stock 改过（**运行时**，重启即被驱动默认复位 →
  P2 时必须落到 DTS/驱动/route.sh，否则每次开机都错）。
- 音量常态 **50%**（用户明确「不压音量、修好才算」）；此态下人声有削顶杂音是
  **已知未修**，不是回归。
- 测试文件（zz-48/zz-48lp 等）已清；`/tmp` 下取证件可随时清。
