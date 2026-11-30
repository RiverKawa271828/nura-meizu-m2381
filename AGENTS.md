# nura-meizu-m2381 — 项目指南与状态（本仓单一事实源）

> ★**接续卡（2026-11-01 蒸馏版：会话根 = 本仓）。历史全量底档 =
> [docs/AGENTS-ARCHIVE-20261101.md](docs/AGENTS-ARCHIVE-20261101.md)**（瘦身前原样
> 快照：2026-10-13~10-30 全部战役战报/判词/坑册 + 带话四轮回信，只读勿再更新）；
> 战役级叙事 = pmos_linux `docs/meizu20/experiment-log.md`。
> **新会话首跑三件**：
> 1. **记忆搬家**：本会话的记忆目录是空的（记忆按会话根绑定 key）。把旧库全量拷入：
>    `cp -a <旧记忆库目录>/. <本会话记忆目录>/`（两个目录的绝对路径 =
>    系统提示中的 memories 路径，**勿写进公开文档**），拷完复核 MEMORY.md 条目数
>    ≥40 才继续干活；**旧目录保留勿删（底档）**。
> 2. **主档必读**：pmos_linux 私有仓 `AGENTS.md` = 硬定律/硬性禁令/交互通道
>    与操作纪律/坑册的单一事实源（本文不复制）。
> 3. **任务链**：读下文「现态」节（根治轮主件已判过收官，残面在队列节）。
>    开工先跑开工惯例检查。**每项独立可停，commit 不 push（推送窗口 = 用户）**。

## 这是什么 / 不是什么（边界，2026-10-06 定）

- **是**：魅族 20（m2381）跑 Nura/pmOS 的**控制面聚合仓**——构建/验证/刷写
  的脚本 + 版本钉 + 产物清单 + 教程文档。
- **不是**：源码仓。★布局 v3（2026-10-13 用户拍板）：源码树全部**独立仓库零内聚**、
  原地不动——fork 内核 `linux-mobile-ports`（多设备分支制）/ Mu
  `meizu20/mu-uefi/Mu-Silicium-new` / pmaports（K30+魅族多设备包源）/
  pmbootstrap + `.pmbootstrap`（通用基建），路径全钉在 `config.sh`；本仓的价值 =
  钉子表 + `setup.sh --clone` 远端复刻（每树皆有公共 GitHub 远端，CI = 新机器）。
  ｜ 知识库（叙事在 experiment-log，硬定律在 pmos 主档）。

## 目录地图

```
config.sh        唯一定位点：三树路径 + 现役版本(REL_*) + 设备通道（回滚锚已删 10-13）
script/          build-kernel / build-device / build-esp / build-mu / build-rootfs
                 verify（交付链对拍）/ flash-batch / readback / setup（体检）
                 + build-rootfs-min.sh（nura-min 定长根镜像，iOS 尾环配套）
                 + upgrade.sh（apk 腿+ESP 腿原地升级，双验收）
                 + devselfcheck.sh（B1 设备侧自检：--light 纯只读/人工眼判档/
                   rtcwake 显式门[红线 -d /dev/rtc1]，结果落 /var/lib/nura-selfcheck）
                 + pmbootstrap-meizu.sh（wrapper，官方工具组合器）+ 配套 cfg
tools/           make-esp-recovery.sh + devsh/devpush/devpull（设备通道三件）
                 + abl-re/（启动链逆向复现脚本；配套 docs/BOOT-CHAIN-RE.md）
docs/FLASHING.md 刷机教程（每步带验证点）——动手前必读
docs/PIPELINE.md 构建管线 + Phase-2 发布清单
MANIFEST.md      现役产物表 + 已知非回归失败（首 boot 看到别慌的三件）
artifacts/       本仓自产产物：mu 裸镜像 + esp .img.gz（100MiB 裸镜像不入 git）
docs/*-card-*.md 各轮执行卡（活区现役 = printk-regression-2min-card.md[7.4 轮复用方法论]；GN5 主摄线 ✅ 已收官归档（出帧+GUI 里程碑达成，残两面 AF/AWB 挂候补池点名制）+
printk-regression-2min-card.md[7.4 轮复用方法论]；其余已收官卡 ✅ 归档 docs/archive/，GN5
出帧调研无卡——随下轮立项再立）
```

## ▶ 下会话排面（2026-12-01 04:30 更新）：**音频 P1.5 ✅ 大捷收官（mic 非零、根因 = 2.4MHz 时钟档；device r99 固化 = 上游 UCM 双麦）；meizu20-tools GNSS/指南针页 ✅ 已落地（r20）待用户眼判**

### 音频 P1.5 半程档（2026-12-01 深夜；在机 = #166 + r168 模块 + mu-r164 + ESP v117 + device r97）
- **★三个真根因已定谳并修（fork f04472876bbd 系）**：①主线 `lpass-tx-macro` **从不使能 PDM 时钟**（`SWR_DMICn_CTL` bit0；VA 宏与 stock techpack 都写）②把 `TX DMICn` 由 `INPUT` 改 `ADC_E` ⇒ DAPM 里 sink 无输入 ⇒ **整条采集路径不上电**（已改回 INPUT；时钟使能改挂既有 `TX DECn MUX` 电源事件 = stock `lpass_cdc_tx_macro_enable_dmic` 同形，DMIC 号从 `INP_MUX_ADC_MUXn_CFG0` bits7:4 读）③VA 宏 `DMIC_CFG(0x94) bit7` = **全局 DMIC 复位**默认置位（实测 0x80）⇒ 压掉 enable 位；已在 va probe 释放（实测转 0x00）。
- **上机实态**：DAPM 路径已正确上电（FE3/MCLK/DEC/AIF 全 On，`0x480=0x24`）、divider 已落 DIV4（`0xC0=0x04`）、`vdd-micb` 偏压使能；**残墙 = `0xC0` bit0 写了不落**（插桩 `r1=1 v1=0x4 r2=1 v2=0x4`；该寄存器 volatile，回读即 HW 真值）。
- **★新判据（决定性）**：同窗口对拍 GPR 流 —— **MM4(VA) 有 APM 响应（`src=6064 ... 0x05001005`），MM3(TX3) 一条都没有**（只有 PRM 时钟投票）⇒ DSP 侧 TX3 端口根本没起；而 tx 宏 hw_params 确实跑了（`0x480` rate/CLK_EN 落位）。⇒ **墙已从 codec 转到「tplg TX3 设备子图 / DSP 端口」域**（上一轮「intf 已排除」需在新现场重验）。
- **事故与恢复（重要）**：①r164 首版驱动 probe 顺序 bug（`tx->dev` 未赋值就解引用）⇒ 模块 autoload oops + cmdline `oops=panic` ⇒ **整机卡死在早期 systemd**（USB/WiFi/fastboot 全无，连试三次）；journal 铁证 `NULL pointer dereference at 00000000000002b0`（= `struct device.of_node` 偏移）。②救活路径 = 应急 Mu（DTB 里 tx 宏节点 `status=disabled`，`artifacts/mu-rescue-txoff-469a7708.img` 诊断件勿日用）→ 起来装修好的 apk → 刷回正式件。③**`/dev/mem` 直写 LPASS 宏寄存器会整机复位**（poke `0x6ae00c0` 实弹一次，uptime 归零）⇒ 宏寄存器只走 regmap/debugfs 或驱动侧。
- **记忆**：`lpass-tx-macro-two-traps-probe-order-dapm-adc` / `lpass-macro-devmem-write-resets-device`。
- **下一步（点名制）**：a) q6apm/q6apm-dai 插桩抓 MM3 的 GPR **发送**侧（现只有 RX），确认 graph/port start 是否发出、是否被拒；b) tplg TX3 设备子图单变量变体（intf / BE id / device IID）重验；c) 退路 = mic 走 VA 域（VA 采集数据面已通，仍需 VA DMIC 真数据）。
- **★★r173 上机 = mic 全零墙破（2026-12-01 深夜，用户判「完全正确」）**：只刷 `mu-r173`（boot_b，readback `a4d74857…` 逐字节对拍 ✓）；r171/r173 模块 `.ko` 逐字节相同 ⇒ 免 apk 腿。活体 DT `qcom,dmic-sample-rate` = `0x00249F00` = **2,400,000**（stock TX 录音值）；采集中 VA 宏 `0x84=0x05`（DIV4+EN = 2.4MHz PDM 时钟）、`0x94=0x00`（全局复位释放）。10s 采集 480000 帧：**ch0 nonzero 73082、max 5806、RMS 109.3**（ch1 全零=单通道）；DMIC0 选择同样有真信号。⇒ 根因定谳 = **时钟档位**（stock 录音 = TX 宏 2.4MHz；VA 600k 不是录音时钟）。录音件已按用户令销毁、未上传。
- **在机现态（2026-12-01 04:30）**：内核 #166（ESP v117）+ 模块 r171 + **mu-r173**（DTB 2.4MHz，boot_b readback a4d74857 ✓）+ **device r99**（上游 UCM Mic1/Mic2）+ tplg `4f1f5efd`（单采集链：MM3→TX3 BE，intf VA/TX0）。声卡正常、播放零回归、**mic 采集非零达成**（VA DEC0→DMIC1，hw:0,2；Mic1/Mic2 两个单声道输入可选）。
- **★★P1.5 突破（2026-12-01 深夜后段）**：mic 采集**数据面已通**。真形 = **VA 宏 codec + DSP 端口 VA/TX0 + BE id TX3**（tplg TX3 设备子图 intf 必须 `LPAIF_INTF_TYPE_VA/CODEC_INTF_IDX_TX0`；本轮曾试 RXTX/TX3 → hw_ptr 恒 0 无数据）。DTS 侧 = `va-dai-link: cpu q6apmbedai TX_CODEC_DMA_TX_3 / codec lpass_vamacro`，**删掉 tx-dai-link**，并删掉 tx 宏时代的 `audio-routing "TX DMIC1/2"←"vdd-micb"`（tx 宏不在卡内 ⇒ `Failed to add route` ⇒ 整卡 -22）。成果：声卡正常注册、MM3 采集 `hw_ptr` 递增 24959、播放零回归。
- **残墙（codec 前端之外）**：采集数据全零。已排除项（全部实测）：VA DMIC 时钟 `0x84=0x0B`（divider DIV16=600kHz + 使能位）、全局复位 `0x94=0x00`、减压器时钟 `0x400=0x24`、DMIC 选择与 AIF mixer On、偏压轨 `audio_va_micbias` 使能且母轨 L15B 1.8V 已开、LPI 引脚 func1（gpio6/7=dmic1、8/9=dmic2）与 stock 完全一致、8 个 VA DMIC 通道全扫零、数字音量打满（`0x40C=0x28`）仍零、外放 1kHz 大声源同窗录音仍零。⇒ 怀疑 PDM 时钟频率低于麦规格（stock 给 600kHz；PDM 麦通常 ≥1.0MHz）或麦供电另有使能。**✅ 已证（r173）**：2.4MHz 出真数据；600k = VA 域值，stock 录音时钟 = TX 宏 2.4MHz（`qcom,tx-dmic-sample-rate=0x249f00`），两宏 DMIC 数据线共享（stock audio-routing TX/VA DMIC0-5 → Digital Mic0-5）。
- **音色因子（2026-12-01 用户问「人声比歌突出」）**：**非降噪**——卡上 0 个 ANC/ECNS/AGC 控件，采集 topology 图只有 logger/mfc/pcm_converter/pcm_encoder（无 ECNS 模块），`arecord -D hw:` 走裸 ALSA。主因 = ①decimator **HPF 强制 150Hz**（`CF_MIN_3DB_150HZ`，mainline/stock 同款、每次 dec 上电强写、无控件）削掉低频底座 ②手机麦声学按语音调校（低频衰减 + 2–5kHz presence）③单麦单声道采立体声混音（人声居中）④回放源小喇叭低频弱。**定案（2026-12-01 用户「按上游方案」）= 上游原样：HPF 150Hz**（VA/TX 两宏同，mainline 强写；75Hz/4Hz 试验作废，fork 已回 `cf525a0b`，未出包未装机）；两麦按上游 UCM pattern 暴露为 Mic1/Mic2 两个 SectionDevice（一麦一设备、单声道、桌面/profile 可选），不混音、无立体声。device r99 已装机实测：PA profiles = HiFi (Mic1/Mic2, Speaker/Earpiece)，两个 source 各自可录。
- **扬声器 profile 坑（2026-12-01 r99 后首次遇到，已固化）**：PA profiles 变成「播放 × 输入」组合（`HiFi (Mic1/Mic2, Speaker/Earpiece)`）；若扬声器无声先查 `Active Profile` 是否 `(Earpiece, ...)`——此时 `SPK AMP Enable Switch = off`、声音在顶部听筒单元，切回 `HiFi (Mic1, Speaker)` 即恢复。profile 由 PA card-database 持久化（重启实测保持；fresh DB 按最高优先级 8400 也落 Speaker+Mic1）。默认 sink = `meizu-spk`（module-remap-sink，master = `HiFi__Speaker__sink`，双声道→front-right）。
- **麦数定谳（2026-12-01 用户质疑「没这么多麦」后复测）**：板载**实麦 = 2**（DMIC0/1，dmic01 对，低电平对称环境噪声）。DMIC2/3 = **悬空线**（mean +79、rms 1442、max +32767 而 min 仅 -567 = 单边满幅假信号，非声学）；DMIC4/5 主线无 `dmic45` pinctrl（sm8550.dtsi 只定义 dmic01/dmic23）。stock 的 Digital Mic0..5 = codec 能力表非实焊数。**双麦按上游 UCM pattern 定案（device r99，2026-12-01 用户「按上游方案」）**：Mic1=DMIC0、Mic2=DMIC1 两个 `SectionDevice`（一麦一设备、单声道、桌面/profile 选一个），不混音；DAPM 求和只用于确认两路都能上电（`in 2 out 1`），不是产品形态。立体声不做（上游 AIF1 单声道输出；真 2ch 需板级扩展 R&D）。用户否决「一麦 4Hz + 一麦 150Hz」（重叠混音/梳状滤波，非分频；per-DEC HPF 主线不支持）。实测（PA）：Mic1 source 3s nz 14004/max 286；Mic2 source 3s nz 149522/max 19011。
- **▶ 下一轮任务（2026-12-01 用户点名）：历史残留清零**（把"误把 vendor 场景表当硬件拓扑"留下的东西一次清干净）：
  1. **驱动插桩回收**：`f04472876bbd`(tx 宏 DMICCLK dev_info) / `16413a7ee4af`(va 宏 VADMIC) / `8c803b298fd1`(audioreach ARCMD + q6apm prepare/trigger) —— 墙定谳后全部 revert，只留行为修复。
  2. **DTS 残留**：`qcom,tx-dmic-sample-rate` 与 `audio-routing "TX DMIC1/2"←"vdd-micb"`（TX 宏已不承载板载麦，判 keep/remove）；确认 va-dai-link = TX3 + vamacro 后 `lpass_txmacro` 是否还需要 pinctrl/status。
  3. **tplg**：`tools/audio/meizu20-test-*.m4`（intf/MM3-VA 变体）与 `MEIZU20-tplg-r93.bin` 留档件归位；生产 m4 已是单采集链，记得同步 device 包（r98）+ 更新 bin sha。
  4. **device 包**：HiFi.conf 补 `SectionDevice."Mic"`（`VA DEC0 MUX=VA_DMIC` / `VA DMIC MUX0=DMIC1` / `VA_DEC0 Volume` / `CapturePCM hw:0,2` = 上游+社区同形），并把 meizu-audio-route.sh 里已失效的 TX/MM4 相关 pin 行清掉。
  5. **今日新增残留（2026-12-01 深夜）**：①`tools/audio/meizu20.m4` 已改单采集链（MM3→TX3 BE + intf VA/TX0），device 包尚未同步（r98）且要更新 `MEIZU20-tplg-r93.bin` 留档/sha；②pcm3c(MM4)/`MultiMedia4 Mixer` 已不存在 ⇒ UCM `HiFi.conf`、`meizu-audio-route.sh`、`meizu-sndcard-bind.sh` 里引用它们的地方必须清；③DTS `qcom,dmic-sample-rate = 2400000` **已定夺 = stock TX 录音真值**（VA 属性 600k 非录音时钟；保留 2.4M，勿回 600k）；④`tools/audio/meizu20-test-*.m4` 三个变体（va-intf / mm3-va）留档或删；⑤`artifacts/mu-r172/mu-r171/mu-r164/mu-rescue-*` 多代中间件归位，只留现役（mu-r173）+诊断各一。
  6. **文档**：AUDIO-METHOD §1.1/§1.3/§7 大翻案（"mic 域 = TX 宏"判词作废 → VA 宏 + TX3 端口；vendor 多链表 ≠ 主线单图）；AGENTS「音频 P1.5 半程档」压成收官一行；`artifacts/mu-rescue-txoff-*` 标为诊断件并注明用途。


### 主件 A = ~~灭屏后 MDP 时钟不关~~ ✅ 已收口（11-30，翻案：测量工件，**不是缺陷**）
- **判词**：原读数来自 `clk_summary` **自扰动**——`clk_summary_show → clk_pm_runtime_get_all → mdss_runtime_resume → clk_bulk_enable` 临时拉起 mdss 使能 mdp/pll，读完 put → `mdss_runtime_suspend` 回落（ftrace 双栈实证：enable 栈顶 = `cat` 进程，disable = kworker）。同一时刻 **per-clock 计数器（无副作用）= 0/0**：`mdp_clk / mdp_clk_src / lut / vsync / byte0 / pclk0 / esc0 / disp_cc_pll0` 全 0，`ae00000/ae01000/ae94000/ae95000` 全 suspended。⇒ **MDP 无泄漏，0.4W 差额头号嫌疑作废**；`clk_ignore_unused` 只跳过 boot 期 disable_unused 扫描、不增加计数，摘它对本项无意义。
- **纪律（新增，长期有效）**：空闲/功耗取证**禁读 `clk_summary`**（自扰动），只用 per-clock `clk_enable_count/prepare_count`（逐个 cat）或 ftrace/kprobe。注意 clk tracepoint 只在 0↔1 边沿触发，计数已 >0 时须用 kprobe（`p:xxx func` + `stacktrace` trigger）。
- 记忆 = `clk-summary-self-perturb-trap-20261130`；旧取证条目已加翻案标注。

### 主件 B（新线索，处置已定）= UFS lane-clk 引用泄漏 → **挂待办，7.4 rebase 带入，等上游修复（11-30 用户拍板）**
- **实测**：灭屏稳态 `gcc_ufs_phy_axi_clk / unipro_core / rx_lane0_sync / tx_lane0_sync / ref_clk / pad_clkref_en` **同值累积**（17.9h = 5879，≈8/min，HW=Y，而 `ufshc` 已 runtime-suspended）；60s 内 `ufshcd_setup_clocks` on/off 26/26 严格配对仍净增 10 ⇒ 泄漏在「第二引用」，不在 core 开关。
- **上游定论**：`scsi: ufs: ufs-qcom: Enable only lane clocks in lane clock APIs`（Nitin Rawat V2 2026-09-09，patchwork **Accepted**，7.4 队列）：`ufs_qcom_init_lane_clks()` 用 `devm_clk_bulk_get_all()` 抓到节点**全部**时钟，lane API 对整组做 bulk enable/disable（且旧代码无 already-enabled 守卫、hibern8 条件 PRE/POST 不对称）⇒ 多出的引用永不减，**低功耗态 CXO 关不掉**。我们 7.3 基线（rc6 2026-10-04）不含此修复。
- **处置**：**不做本地 backport**；7.4 rebase 时随上游带入（待办已入候补池）。判据 = rebase 后灭屏稳态这组计数停在 0/0 不再增长，再量功耗 A/B。
- 记忆 = `ufs-clk-enable-count-leak-20261130`。
- **纪律**：灭屏测功率只用 `kscreen-doctor --dpms off/on`（勿手写背光节点）；相机单发间隔 ≥10s。

### 主件 A（11-30 深夜收官）= GPS/GNSS ✅ 解决（标准路线：ModemManager 补丁 + XTRA 助手；device r96）
- **①重启环止血 + 根因**：`systemctl mask modem-gnss`（mask 前 NRestarts=2304）；**StartLimit 未生效定谳 = 键名过时**（unit 写 `StartLimitInterval=`/`StartLimitBurst=`，systemd ≥230 只认 `StartLimitIntervalSec=`/`StartLimitBurst=`）→ pmaports `soc-qcom/modem-gnss.service` 改键名 + 两条 qmicli 加 `-`（失败非致命），commit `49689c3`。
- **②AFW 门（qmicli 单跑永远失败的真因）**：SM8550 LOC 引擎 = **AFW-gated + NMEA-less**。正确序 = `REG_EVENTS(mask, Client String ID="MHAL" TLV 0x10, Client Type=AFW=1 TLV 0x11)` → `SET_OPERATION_MODE` → `START`；缺名/类型 ⇒ START 恒 `QMI(46) GeneralError`；`--loc-set-nmea-types` 恒 `QMI(94) NotSupported`（NMEA-less 正常）。上游依据 = Catcrafts/ModemManager `5d7c3663`（SM7635 同族）；libqmi ≥1.40 有字段但 qmicli 不透出。
- **③XTRA 是 fix 必要件**：同位置裸冷启动 5 分钟零 fix；注入公开 XTRA（`http://xtra1.gpsonextra.net/xtra3grc.bin`，27KB/12h 更新；`LOC_INJECT_PREDICTED_ORBITS_DATA` format XTRA=0、900B×31 片）后 **12 秒出 fix**（`status=0`，acc 3.5m，alt ~1830m）。
- **④NMEA 自合成 → geoclue 零配置**：位置报告 → `$GPGGA`/`$GPRMC` → unix socket **`/run/gnss-share.sock`**（gnss-share 包自带 `/etc/geoclue/conf.d/gnss-share.conf` `[network-nmea]` 已指向它）→ `where-am-i` 实测 lat/lon/alt 正确。
- **⑤修法（用户 11-30 拍板「按上游标准，不留技术债」）**：位置交回 **ModemManager**（标准组件）——`temp/modemmanager` 打 Fairphone 下游补丁（AFW 注册 + position-report→NMEA；补丁非上游合并，唯一现成方案，已 rebase 到 1.25.95 并适配本机 libqmi 命名 `set_client_string_id`，删掉 1.25.95 已重构的 `mm_location_cache_update_from_nmea`）。实测 `mmcli --location-status` 出现 **gps-raw/gps-nmea/agps-msa/agps-msb**，`--location-get` 出真 fix，geoclue 走 **modem-gps** 源直接可用。device r97 另加 `meizu-gnss-qrtr-wait`（`Before=ModemManager`，等 QRTR LOC 服务出现再起 MM——修冷启动「首探无 GPS 能力」竞态，实测冷启动后能力表即含 gps-raw/gps-nmea）；device 包只留 `meizu-gnss-xtra`（oneshot 注入 XTRA，Linux 无上游等价物，注明为 AGPS 扩展；curl 重试 + 失败重启，修掉 boot 早期 DNS 报错）+ timer（boot 90s / 12h）；preset 仍禁 `modem-gnss`（本引擎不适用）与 `gnss-share`（无 /dev/gnss0）。自研 `meizu-gnss-loc` 守护（r94/r95）已删——它是 MM 补丁的等价物，留着才是技术债。
- **⑥环境判据（重要）**：室内深处（WiFi -36dBm 贴路由）54 星 SNR 全 0.0（扫过 SV 29B 记录全部偏移无 SNR 样字段）⇒ **SNR 0 是环境不是故障**；窗边 max_snr≈40 dBHz 即 fix。**GPS 定位必须有天空视野，室内 aid 也救不了（XTRA 只解决星历/时间，不解决遮挡）**。
- **纪律**：LOC 取证别再用 qmicli 单发（AFW 门前必败）；用 `/tmp/loc_client`（C）或 `/tmp/loc_raw.py`（纯 Python AF_QIPCRTR，indication **flg=4**，msg id reg 0x21/start 0x22/opmode 0x4A）。`pkill -f loc_client` 会杀掉 ssh 会话自身（命令行含同串）→ `pkill -x`。记忆 = `gnss-afw-gate-20261130`。

### 主件 B = meizu20-tools GNSS/指南针页 ✅ **大捷收官（r34，2026-12-01；用户「收官，大捷」）**
- **需求（用户 11-30 原话）**：经纬度 + 海拔、可关闭 GPS、**指南针随手机转动**；下方显示经纬/海拔。
- **布局（用户 12-01 定稿）**：顶部 Location/GPS 开关 → 中部可动罗盘 → 底部数据，**WGS-84 与 GCJ-02 两组都展示且每组标 datum**（GCJ-02 = Krasovsky 标准变换，仅中国框内生效，已用天安门参考点自检）。
- **★三个原假设被实测推翻（省掉整条驱动线）**：①**磁力计不用移植** —— libssc 的 `rotv`（ADSP 融合后的旋转矢量）在本机直接出 azimuth，普通用户可读；②iio-sensor-proxy / QtSensors 整层不用碰；③**geoclue 在本机开不了 GPS**（它把 AGPS bit 与 GPS 位放同一次 `Location.Setup`，本引擎 AGPS 恒失败 ⇒ Enabled 恒 0；Qt geoclue2 插件另报 `UnknownSourceError`）⇒ 改我们自己开 GPS（只 GPS bit）+ **直读 MM `Location` 的 `gps-nmea` 按 GGA 解析**（同一份数据，少一个活动部件）。
- **实现**：`gnssctl`（C++）＝ MM `Location.Setup` 开关（polkit `org.freedesktop.ModemManager1.Location` 默认 allow_active=yes ⇒ **免密**，只动 GPS bit 不动 3GPP）+ 1s 轮询 NMEA（**staleness 3s 判据**：MM 会留最后一条 NMEA，室内实测稳定判 `fix=false` 不谎报旧坐标）+ libssc 罗盘；罗盘样式**移植 AsteroidOS asteroid-compass**；整包许可改 **GPL-3.0-or-later**（APKBUILD + 仓内 LICENSE + 全源 SPDX 头）。
- **★罗盘丝滑定根因（r25-r26，用户两轮「卡」的终极答案）**：①**环在动画、字母不跟**（字母 `+heading` 是瞬时值，转动时相对表盘抖）= 观感主因 → 环与字母共享单一平滑角度；②**显示节奏被传感器绑架**（实测喂到 QML 只有 **15 次/秒**，pump 提到 8ms 也不变 = 传感器侧上限）→ 8ms(≈120Hz，对齐面板) 定时器做角度指数插值，显示与传感器解耦。融合层 = rotv 5Hz 回拉 + 磁力计 ≈10Hz 相对角速度积分（噪声门 0.12° + 偏离 rotv >10° 钳回）。
- **用户裁定（12-01）= 不要 heading 偏置**（滑块/Set north/Reset 已删，只留「About the compass」画 ∞ 字说明）。
- **★方向不准终极根因（r29 定谳）= 读错源**：SSC `rotv` 在本移植偏 ~69°；**原始磁力计 + 加速度倾斜补偿才准**（实测 93.6° vs 参考机 85/91 vs rotv 24.5°）⇒ 罗盘改为自算，25 Hz 原生。
- **3D 倾斜表盘已按用户要求撤回 2D**（「太丑」）；**水平仪**（用户加）：左竖直 pitch / 底横 roll，管长 = 罗盘直径、贴边、无文字；左管气泡方向翻正一次。
- **坑（本轮新增，长期有效）**：①脚本改文件必须 **assert 锚点存在**（r31 裸 replace 静默 no-op → 水平仪恒 0/0 白跑一轮）②**渲染循环别用 `FrameAnimation`**（依赖动画驱动，用户会话里不触发 → 盘冻住；墙钟 Timer 才稳）③`FormSliderDelegate` 标题属性是 **`label`** 不是 `text`（用错整页 load 失败）。
- **坑（新入册）**：glib `gdbusintrospection.h` 的 `signals` 成员 vs Qt `signals` 宏 → **libssc 头必须最先 include**；libssc 头无 `extern "C"` → C++ 链接期 undefined；**libssc 只能主线程**（其 sync 迭代 `g_main_context_default()`，worker 线程会永久卡死）→ 主线程 + 30ms QTimer 泵 GLib context；本机 MM 1.25.95 **没有 `Manager.GetDevices`** → 按 `/Modem/0..3` 试探。
- **离线验收实录**：罗盘 `ready` + heading 随手转机变化（53.9°→7.9°）；GPS 开 → MM Enabled 70（含 GPS raw+nmea）、GPS 关 → 64（仅 GPS bit 清除）；室外缓存 NMEA 能解出 REDACTED-LAT/REDACTED-LON/1830m/6 星，室内 staleness 生效判 no-fix。
- **残面**：①户外真 fix 眼判（用户自测，需天空视野）②**北斗星座分解挂待办**（用户 12-01 问）：
  本引擎 NMEA 只出 `$GPRMC`+`$GPGGA`（GP talker，无 GSV/GSA），MM `gps-raw` 只有汇总字段 ⇒ 现状**无法**按星座展示。
  可行路线 = **走 QMI LOC 卫星信息指示**（`QMI_LOC` 的 GNSS SV info report，libqmi `QmiClientLoc`），
  复用 GPS 轮已有的 AFW 注册配方（`/tmp/loc_client` 骨架）→ 出 GPS/GLONASS/BeiDou/Galileo 分星座卫星数；
  判据 = 与 stock Android 星座表粗略对拍。工作量 = 一个 libqmi 小助手 + 页面一行展示。详录 = `docs/gnss-compass-page-card-20261201.md`。
- 历史假设（留档，勿再按此开工）：~~磁力计 IIO 驱动移植（mmc5633 + DT + SSC 双占用冲突）~~ 作废；~~geoclue 出位置~~ 作废。

### 已由用户裁定（11-30 深夜，翻案前面「待拍板」口径）
- **AutoSuspend 保持关 = 用户手动关的**：理由 = 从挂起唤醒时**亮屏比较慢**，日用难受；用户后续自己再试再定夺。⇒ **0.5W 底噪是已知取舍，不是缺陷，以后别再当「配置漏开」上报**。真有一天要开，前置 = 先把「唤醒→亮屏可见」时延压下来（历史 resume 0.43s 只是内核侧，观感慢在面板上电 + kwin 重绘）。
- **120Hz→60Hz**：留独立小评估，不进本轮。
- **时钟轮已收口（11-30，本会话）**：MDP 时钟翻案（clk_summary 自扰动，非缺陷）+ UFS lane-clk 引用泄漏挂 7.4 rebase（用户拍板不本地 backport）。下轮主件 = GPS/GNSS（用户 11-30 收官时点名）；音频 P1.5 照旧并列。

- **并列（音频线）= P1.5 收口 → 非零样本判据**（维持原判，不与主件抢窗口；下列音频块原样保留）
- **主件 = MM3 TX3 图 -EIO 收口 → 非零样本判据**（11-30 音频轮遗留；**二分段已跑，intf 已排除**）：
  - **已排除 = DSP intf**（机侧替身实验：tplg MM3 改 `LPAIF_INTF_TYPE_VA, CODEC_INTF_IDX_TX0` 其余不动 → 仍 -EIO；已恢复生产 tplg 792904d6 并 reboot 复验）。⇒ 62 轮「intf 改 VA/TX0」判词对 mic 域无因果，别重试。
  - **新判据（关键）= MM3 能到 `state: RUNNING` 但 `hw_ptr` 恒 0**（0.2s×30 采样全零）⇒ 不是 open/trigger 失败，而是 **BE 侧无任何数据事件**（TX3 图整链不出 `DATA_READ_DONE`/watermark）；对照 MM4 同法可跑（576KB/384KB 满长）。
  - **墙收束 = tx 宏触发链**。下会话二分方向：①`tx_macro_mclk_enable` 末行 `return 0` 吃掉 `regcache_sync` 错误（第 631-633 行）→ 查 DMIC/MCLK 时钟是否真上电 ②流中 regmap 读 `0xC0-0xCC`(CDC_TX_TOP_CSR_SWR_DMICn_CTL) = **XXXXXXXX 不可读**（volatile/mark-dirty 问题）→ 目标 = 读到 dec clk 实际值 ③`TX DEC1/0 MUX` 配置寄存器流前全零（DAPM 拨动后应落值）④mic 供电 = `vdd-micb`（audio-routing 已连，需验 regulator consumer/GPIO 门控高）⑤退路 = 仿 129 stock 的 `qcom,va-dmic-sample-rate`/TX 采样率属性核对。
  - 判据不变 = `arecord -D hw:MEIZU20,2` 非零样本。
  - ⚠黑窗复盘待办：r163 首刷后 ~30min 全通道黑后自愈（慢 boot 或硬重启未定谳）——复现则最小 DTS 二分。
- **拼车 = P2 UCM2 全量重写**（HiFi verb Speaker/Earpiece 工作点 csets[375/3、409/3、12740] + Mic device[shum-elli snippet = 骨架模板，改图位 CapturePCM hw,3/2] + VoiceCall 预埋[129 配方]；route.sh 漂移环退役 + 控件数重验律；破音余量评估拼车）→ **P3 PipeWire 迁移**（PA 退役；remap/默认 sink/滑条重校准；UCM2 conf.d 跨发行版自检）→ **P4 USB DAC 直插澄清**（snd-usb-audio 标准件预期零工作；USB-C 模拟音频硬件缺席结案：fsa4480 未焊+usbc-audio=0+wcd 全禁三证）→ **P5 收官**（AUDIO-METHOD §1.1/§1.3/§7 大翻案修订 + experiment-log 一百四十二）
- **文档蒸馏轮（11-29 挂账不变，音频轮后点名触发）**：蜂窝 CELLULAR-METHOD + ADSP HEXAGON-METHOD 优先；判据/候选见下方「文档蒸馏轮」节。拼车候补（点名制）：~~GPS mask 位级比对~~ **已并入排队次件「GPS 复燃」**（答案键 = 129 轮 `mQmiMask 0x71220e060a24b`）｜~~Ⓐ tools IP 详情页~~ ✅（0.2.0-r44 已落地）｜ⓗ IR 驱动（素材 = m2381-gki-modules-src/meizu/pwm-ir/）
- **相机残面（用户拍板以后做）**：GD2+5E9 GUI 红↔绿互换 + 5E9 CFA 眼判 + AE/AWB yaml + GN5 AF；对拍资源 = m2381 精确 stock camera-kernel 566 文件已归档
- **★meizu20-m2381 org 审计（11-29 深夜用户点名调研）= 源码金矿入库**：GKI 6.18/Android17 第三方线（架构与我们主线 7.3+Mu 零交集；build.py/bridge drivers/fastmod/downstream 栈**勿用**）；modules 仓 8805 文件 shallow clone **326M 已归档 `meizu20-m1/m2381-gki-modules-src/`**——①**sy7808 驱动重构源码**（cam_flash_meizu_sy7808.c/h，其方反编译 stock camera.ko 重写，含 Flyme 工厂协议全表）= **LED RE 残面终结，无需 Flyme 窗**；对拍活体判词：寄存器角色全吻合（6/7/8=torch 三 sink / 3,4=flash[clamp1..30→(29+1)×17.58≈527mA≈500mA spec 自洽] / 5=第三电流、init={1,0}{10,15}{3..8,0}），**一处差异 = torch 模式位其 RE 0x8 / 我方活体 0xC 亦亮**（bit2=flash 标志位多置无害，LED 线复燃顺手复核）；②NFC 素材 = st21nfc.c+st54spi_gpio.c（配 134 轮 I3C 0x28 定谳可开工平移）；③IR = meizu/pwm-ir/pwm_ir.c；④视频编码 = eva-kernel 全源（msm_cvp/EVA 大件素材）；⑤m2381 精确 camera-kernel = 相机判词对拍资源；⑥**新发现硬件域 = 双 ToF 距离感应**（vl53l1 = ST VL53L1X stmvl53l1「proximity sensor」默认<300mm/1s 屏下 prox + ai11ba = Adaps dToF `adaps,ai11ba_i2c` chip 0xa118/0xa11b ~400 行）——**我方 proximity 整体缺席**（IIO 空+无驱动；无感因通话被 IMS 阻塞+口袋误触无人归因）→ **新候补 = 距离传感域**：平移 ai11ba（最易）或 vl53l1（ST 骨架）→ iio-sensor-proxy prox 通道 → 口袋模式+通话灭屏前置；⑦219 模块全名单 = stock inventory（qbt_handler.ko 指纹仅 UAPI 头，驱动本体未定位）；⑧**camera.ko 129 版记账**：已随 flyme-forensics-20261127/28 归档消失（非用户本意，盘上/回收站零副本）——**需求已被 sy7808 源码终结，无需再拉**（OTA 黄金包 `meizu20-m1/backups/flyme-ota-b-20261002/images/super.img` 可提取备查）；⑨**振动线 ⓒ 升级素材** = meizu/haptic-hv 全栈源码（aw869x.c 芯片驱动[我们 aw8697 同族] + haptic_core.c 114K 效果框架 + **原厂效果全表 meizu_effects.h**：RAM 效果 50+ 条[旧 org 行为推断 TICK=11/CLICK=13/HEAVY=3 全命中：21000=11/20200=13/30900=3，扩到全量含复合序列 31003={129,3,139,3}] + RTP 铃振动 80 条具名映射[sim_ring/sms_ring/闹钟等，bin 本体在 vendor] + 增益语义[默认 128，>128 折半+1，"play gain stop_ms" 接口] + **f0 校准 = persist 私有槽 72/64B**）——ⓒ 从「三条映射推断平移」升级为「全量原厂效果表平移」；⑩**听筒线数据集齐（11-30 深夜实测，挂候补后优化）**：听筒 = CS35L45 RCV amp（kalama-meizu.inc `cs35l45_rcv` 前缀），**主线 cs35l45 驱动自带 Amplifier Mode 控件**（enum {SPK,RCV}，SPK 模式 boost 开——**驱动侧零缺口，设备控件实测在册**：`RCV Amplifier Mode`/`RCV Analog PCM Volume`/`RCV Digital PCM Volume`/`RCV DACPCM Source`）；我方听筒小声真凶 = 音量栈（**非模式**：RCV 本就 SPK 模式）：RCV Digital 251(≈-39.5dB) vs SPK 409(0dB) + Analog 1(13dB) vs 3(19dB)——实测拉平（analog 3 + digital 409）**用户确认「听筒当扬声器」成**，唯满档微破音（调参起试点 = digital 350）；后测时输出跑到扬声器 = 裸 amixer 改控件与 pipewire/路由打架，**正式修法必须走 UCM**；stock 参照 = 129 施工图语义全对上（RCV DACPCM Source=ASP_RX1 / Amplifier Mode RCV(idle=SPK) / Gain 13dB / Volume 817-913）；运行时值**定谳调参 = RCV digital 375 / analog 3**（409 满档微破音且**随后输出跳扬声器 = RCV amp short-error protection 跳闸实锤**——pmaports `meizu-audio-route.sh` r30 历史注释在案：409-direct 触发保护，251/1 = 当年安全值；375 = 跳闸点下 8.5dB 余量）；**用户验收（11-30）**：音量足 / 微破音非满档问题 / 很舒服。**持久化已落地**：机侧 `/usr/lib/meizu20/meizu-audio-route.sh` 五处 pin 同改 + 服务重启护航生效（boot pin = 375/3，重启不再回退）+ pmaports `51be031` 同源 commit（HiFi.conf Speaker verb + route.sh；Earpiece verb 保持 251/1 保守档）——**UCM 不装（用户拍板 11-30：直驱 pin 架构无需；历史卡顿/杂音 = r41/r42 through-DSP 判词与 UCM 无涉）**；r91 bump 随下轮打包。**音频余项全部挂下会话**（用户拍板）：破音残余/保护余量评估、通话路由预埋（Voice 场景 RCV mode 251/1 stock 配方——真出声前置 = IMS+voice session 线未通）。
- **蓝牙 ✅ 收官（11-29 深夜实测）**：驱动链全通（hci_uart/btqca/btbcm 模块 Live + hci0 `REDACTED-MAC`）+ bluez active + Powered: yes（用户开关）+ 空口 8s 实扫见 8 设备（收发健康）+ journal 零 error；**端到端判词 = 用户此前实测鼠标/键盘/手柄/音频全正常**；配对库空 = r138 重刷常态（用时重配即可）。从「未验收」域移除，未驱动硬件面余 = 指纹（大件，qbt 驱动本体未定位）/IR ⓗ/NFC/视频编码 EVA/GNSS 判负挂起。
- **▶ 音频轮 ✅（11-30 用户拍板「按标准重做到理想状态」；P0+P1 收官，P1.5 遗一件）**：**P0 真值审计三翻案**（源码 = 本地归档 m2381-gki-modules-src 的 stock audio-kernel techpack 全套；gki-build 仓 = 6.18 构建编排无音频勿用）——①**mic 域 = TX 宏 PDM DMIC**（129 配方「TX DMIC MUX1/2」控件实名 = lpass-cdc-tx-macro；stock dai-link 真值表 tx_dma_tx3: TX_CODEC_DMA_TX_3↔tx_macro_tx1 + va_dma_tx0: VA_CODEC_DMA_TX_0↔va_macro_tx1 双链并存）②**WCD9385/SWR 挂起档销案**（stock FDT `wcd-disabled=1` + codec 节点 disabled + 10-19 stock dmesg「codec is disabled」×2；swr-dmic×4 全 disabled；swr-dmic 平移路线作废）③**A0 零样本根因 = dai-link 混搭**（TX3 口+va 宏抄 HDK 模板；§2.5 VA/TX0 改法 = 混搭语境补偿）。**P1 落地**（fork `575c5c9f6942`：tx-dai-link 新增 + va-dai-link 改回 stock 口 + audio-routing TX DMIC1/2←vdd-micb；tplg = TX3 复归 RXTX/TX3 + 新增 MM4←VA_CODEC_DMA_TX_0 + **砍 MM2/RX0 死图**[WCD 遗物，无 DTS 链的图 = 卡重探 -22 整卡失败实证]；设备包 r91→r93 = tplg + sndcard-bind 补 tx 宏踢+修序[tx fsgen 依赖 va，必须 va 后探]）→ **上机 = 真 r163 代际落地**（uname #164；活 DTB 三链 + audio-routing；卡成员含 6ae0000 + TX DMIC MUX×8 控件；MM4 VA 采集**数据面历史首次全通**[576KB 满长，样本零 = 符合 mic 在 TX 宏定谳]；播放零回归 failed=0）。**流程雷入册 = fork 必须 commit 后再 build-kernel**（tarball = git archive 分支 ref；r162/v114/mu-r162 = stale 作废件）。**P1.5 遗留 = MM3 TX3 图首读 -EIO**（下会话主件，见排面）。**shum-elli 仓审计**（用户指路）：其 mic = 「设备出现」级 UCM2 修复（SteamOS 缺 conf.d 软链接），**非出声级**（零样本验证；其栈 = 我方 7.3.0 #92 旧链）；同配方我方复测仍全零；其 HiFi-mic snippet = P2 模板。旧挂账三件归宿：①RCV 375/3 落包 → r93 已含（route.sh 同源 pmaports）②破音余量 → P2 拼车 ③通话预埋 → P2 VoiceCall verb。

## 现态（2026-12-01 凌晨 **meizu20-tools GNSS/指南针页 ✅ 大捷收官（tools r34，用户判定「收官，大捷」）**）：
- **罗盘 = 自己算**（★关键翻案）：ADSP 的 SSC `rotv` 在本移植**偏约 69°**（实测同一时刻 rotv 24.5° vs 原始磁力计倾斜补偿 93.6°，用户两台参考机读 85/91）⇒ 弃用 rotv，改 **mag+accel 倾斜补偿**：`Bh = B - (B·ĝ)ĝ`，`heading = atan2(-Bh.x, Bh.y)`，25 Hz 原生、实测与参考机吻合（83~87°）。
- **渲染** = 8ms 墙钟 Timer + 角速度前馈 + 比例修正（`FrameAnimation` 在用户会话里**不触发**，r27-r31 冻盘事故）；**2D 表盘**（3D 倾斜版用户嫌丑已撤）；独立控件 `CompassDial.qml`（Canvas 刻度画一次 + 环形字母 + 固定指针）。
- **两支气泡水平仪**：左=竖直（pitch，气泡方向已翻正）、底=横（roll），**管长填满槽位 = 罗盘直径**、贴边、无文字。
- **GPS 开关已实证非摆设**：开 → MM `Enabled=70` 且 GGA 时间戳每 5s 前进（引擎在跑）；关 → `64`、GGA 冻结（引擎停）。位置 = MM `gps-nmea` 解析 GGA + 3s staleness（旧值不谎报）+ WGS-84/GCJ-02 双 datum。
- 在机 = **#164 + r163 + v115 + mu-r163 + device r97 + fw r4 + tools r44 + iio 3.9-r8**（内核/设备包零改动）。残面 = 北斗星座分解挂待办（QMI LOC SV info 路线）。详见 `docs/gnss-compass-page-card-20261201.md`。
## 现态（2026-11-30 深夜 **GPS 轮 ✅ 收官（device r97 + temp/modemmanager）：GNSS 端到端打通（标准路线）**——ModemManager 下游补丁解锁 AFW 门并把 position-report 合成 NMEA，`mmcli --location-get` / geoclue `modem-gps` 出真 fix（**冷启动实测通过**：qrtr-wait 单元把 MM 推迟到 LOC 服务注册后，能力表首探即含 GPS）；XTRA 星历由 `meizu-gnss-xtra` oneshot 注入（boot 90s / 12h）。在机 = **#164 + r163 + v115 + mu-r163 + device r97 + modemmanager 1.25.95_git20261130-r1（temp 补丁版） + fw r4 + tools r19 + iio 3.9-r8**。⚠ **GPS 必须有天空视野**：室内深处 SNR 恒 0（环境非故障），XTRA 只解决星历/时间。详见「▶ 下会话排面 · 主件 A」。
## 现态·历史（2026-11-30 深夜 **音频轮 P0+P1 上机态收官（r163/v115/mu-r163/#164）——录音数据面历史首次全通，遗留 MM3 TX3 -EIO 一件**：详见「▶ 音频轮」节（排面下方）。在机 = **#164 + r163 + v115 + mu-r163 + device r93 + fw r4 + tools r19 + iio 3.9-r8 + failed=0**；播放面零回归（PA + meizu-spk + route 375/3 钉值 intact）；四摄照旧出帧（相机线零接触）。
## 现态·历史（2026-11-29 晚 **5E9 景深轮 ✅ 首帧一次通过（r161/v113/mu-r161/#162）——四摄全齐全出帧**：S3 后置景深 s5k5e9yx04 全案收官（无人值守授权内）：bin 全档 dataType 面闭环（**5E9 全 bin 159 条 8-bit**；stream-on = `0x0101←0x03` 先 + `0x0100←0x01` 双 CCI_REG8 顺序不可换；无 patch/FIFO 窗/PLL kick）+ stock FDT 节点级解析（**cci1 m0 = gpio114/115 普通 cci_i2c mux**[上游 cci1_0_default 原样；与 GD2 m1=208/209 aon_cci 同控制器异 master 异 pin 域]；MCLK3=tlmm103/RESET=tlmm119/轨 vio=pm8008i_l6+vdig=pm8008j_l1+vana=pm8008i_l4/csiphy1 DPHY 2-lane 876.8M→438.4M）→ s5k5e9yx04.c + DT + CONFIG [fork `5f2d27f6506c` + pmaports `6be48f2`/`c1d3a34`] → **#162 实测命中**（读回 `0fc33654`/`ea9fe5bd` 双精确 + failed=0）→ **probe 首发命中 0x559b** → **cam-shot-5e9 rc=0 满帧 6,314,112B**（bpl 3248=16 对齐×1944；settle=30 spec lane_mask=0x83 num_data=2；一次通过零包墙 = 8-bit 头号坑规避成功）+ 3P9 回归 30/30 满帧。CFA 初始 SRGGB10 挂用户窗眼判。**拼车取证改判（GD2 GUI 红→绿）**：libcamera 0.8.0 RGGB/CSI2 静态路径源码级+精确重放级**双排除结构性 bug**（DebayerCpu 10P 四格式分支纯红图全正确/statsGBRG10PLine0 自洽/GD2 raw 四位置统计健康/pmOS 三 patch 不触）→ **不打无实证补丁（禁猜律）**；真凶 = 用户窗一次 GUI 日志（LIBCAMERA_LOG_LEVELS=Debayer:DEBUG）；取证坑 = 外部 sudo/runuser 无法复刻 logind 会话（QtMultimedia 恒「Failed to find any cameras」）+ wayland socket = wayland-1。**残面（11-29 深夜用户实测更新）**：**GD2+5E9 GUI 拍摄红↔绿双向互换**（srggb 两颗全坏/gbrg 两颗正常；直采 raw 健康；静态几何已排除 → 真凶在 AWB gains/CCM 动态链）——用户拍板**放以后优化待办**（复燃 = ①GUI 日志 format+gains ②stock chromatix/tuned bin 参数）；5E9 CFA 四变体眼判与此合并同治 + AE/AWB yaml 四颗同治（以后）+ GN5 AF（以后）。坑册 = 新驱动未编译自检即 bump = 白死一跑（ORIENTATION_BACK 常量名/enum_frame_size index 遍历/get_selection 三处）。在机 = **#162 + r161 + v113 + mu-r161 + device r90 + fw r4 + tools r19 + iio 3.9-r8 + failed=0**。详录 = experiment-log（一百四十一）。
## 现态·历史（2026-11-29 一百三十九 GD2 前摄复燃轮·接收侧段 ✅ = **csiphy D-PHY v2.1.2 写集 stock 化上机（r158/v110 双腿无人值守，实测 #159 + 读回 f34b2db9 命中 + verify 全绿）→ 接收侧字节级贴 stock 且排除**：T-A 翻案 = stock 带表仅 CPHY（cphy_data_rate_config 只在 3phase 调用），DPHY 真差异 = **CTRL7 0x101C←0x7A**（stock common 数组无条件双相机皆然，fork 写 0x02）+ **0x1000←0x02 出复位**（fork 留 0x00 = stock combo 值）+ 0x1084/0x108C 补写 + 写序对齐 stock start [fork `47510ff56ffc`]；**deskew 实证死刑** = 四 bin mipiFlags 全空（GN5 节点 1265 处全值 0，GD2/3P9/5E9 无节点）⇒ stock 全相机 mipi_flags=0 从未使能；T-B = CSID DPHY 功能面零缺口（3P9 实证），MISR bit6 无条件化（诊断仪）；AON mux = stock FDT/dtbo 无 `aon-camera-id` = 全树死码排除；GD2 主线驱动零先例（主线/S20FE mainline/pmOS 全查无 = 我方 s5kgd2sp03.c = 唯一）；**3P9 回归 ✓ 满帧 20258304**（stock 保真值对工作相机零回归）；**GD2 仍零包**（settle_cnt_override=25 生效确认）——流窗读回（gd2base.sh 新仪器）**落硅全确认：0x101C=0x7A / 0x1000=0x02 / 0x204=0x41 全落 + 计数器族 0x240-248/captured 0x220-228/lane MISR 0x230-23c 全零**；**传感器 FW 新时间线指纹 = 0x0114（MIPI TX 配置）T+4s=0x0300 在位 → T+6~8s 被 FW 擦除泊车**（0x0100=1 恒真/PLL 头 bin 值在位/0x0116=0x1002 故障态；Exp-A 流中重写 0x0114 写读一致 CSID 仍零）= **TX 由 FW 内部态主动关闭**；**下会话主件更新（2026-11-29 用户拍板）= S3 5E9 辅助/景深摄像头（最后一颗；见排面★）；Flyme 答案键窗作废**（GD2 已收官，窗改作 tuning 参数取证）；坑册 = devsh 不转 stdin（推文件 = base64 单行 echo）+ pgrep 自咬再犯 + iio apk policy 远端版本≠降级（installed = r8 fork 完好，boot 竞态 failed 自愈）+ 3P9 vdda deferred boot 自愈常态；仪器 = cam-shot-gd2.sh（/root/bin + 仓 tools/camera）+ gd2base.sh 落机；在机 = **#159 + r158 + v110 + mu-r150 + device r90 + fw r4 + tools r19 + iio 3.9-r8**；推送未动（窗口 = 用户）；详录 = experiment-log（一百三十九）。｜前情（2026-11-29 晨 一百三十七+补段 ✅✅ = **GN5 出帧达成：CSID C-PHY 协议译码器缺件修复 → 主摄首帧出图（24 轮零包墙破案收官）**：r157/v109 双腿上机 **#158** failed=0（apk sha 92ff7cf0 双对拍 + ESP 读回 d4cb8a2c 精确命中）→ cam-shot-rear **rc=0 满帧 15618240B**（此前 24 轮全 rc=137 零字节）+ csid0 IRQ +11/10 帧突发 + RAW10 真实场景解码 + 3P9 DPHY 真回归满帧 ✓（cam-shot-p9.sh = 实体发现 bug 假红，真回归用 cam-shot.sh 原版）；上游互证 = Heidelberg camss C-PHY v9（bit24 修法独立撞车；其测试域 sdm845 gen2，我方 = gen3 首份实绩）；⚠新雷 = 相机连发 <10s×多轮 → 看门狗整机复位 ×1（112 轮同族实锤；单发间隔 ≥10s 升硬律）；坑册 = verify[4] 钉子口径假红 + devsh 长链吞尾（落盘再拉）+ i2ctransfer 须 `-f`；钉子 = apk r157（fork `3b860f14a869`）+ ESP v109（裸 d4cb8a2c）+ mu-r150 + device r90 + fw r4 + tools r19 + iio 3.9-r8，pmaports `55d2d79`；残面眼判回执 ✅（用户 plasma-camera 活体）= **GUI 链通[libcamera 认 GN5 主摄实时取景] + 方向正常[rotation 270 ✓] + CFA=GBRG 真值[驱动 SGBRG10 标签本来就对，零改动]**；**残两面已立项待用户排序 = AF（BU63169GWZ camx 用户态直驱 → RE so 写内核 actuator）+ AE/AWB/soft ISP 调参（过曝/欠曝 + 寡淡；s5kgn5sp+s5k3p9 两份 yaml；参数源 = Flyme stock chromatix/tuned bin；11-29 用户拍板以后做）**；regconf 取证件已撤销（勿再跑）；p9 脚本已修；详录 = experiment-log（一百三十七·补段）。｜前情（同日晨 一百三十七定位轮 = CSID PHY_TYPE 位（源码级差分 + 现机读回坐实；当时未构建未上机——用户令「找到就先收手」）：靶 A `de_scramble` = stock 全树零写**排除**（无需联网，靶 B/C 一并作废）；**真缺件 = CSID CSI2 RX `PHY_TYPE`**——stock `cam_ife_csid_ver2_enable_csi2` 写 0x200 bit24 lane_type[C-PHY=1] + 0x204 bit6 MISR_EN[=0x41]，主线 gen3 从不写（csid-340/680/gen2 三代只定义不使用 = 主线无 C-PHY）；stock ver2 的 lane_type 写点全量 = 0x200 bit24 / 0x204 / 0x208 bit2[r156 已补]——**r136 漏了前两处**；**现机 r156 流窗读回**：csid0 0x200=0x00402102（bit24=0）/ 0x204=0x1 / 0x208=0x2b002b5 / 计数器族全零；csiphy3 全 stock 在位 + trio status 0x0c×3（流窗值，位定义未坐实）；CSIPHY 时钟集四件 FDT ID 0x1b/35/26/25 ↔ 主线 27/53/38/37 逐一吻合 + cphy_rx 400M；修复落 fork `3b860f14a869`（仅 C-PHY 路径，DPHY 零改动 + s5kgn5sp vdda2 关断卫生件）；仪器留机 `/root/sweep/{memrd.py,base.sh}`；坑 = i2ctransfer 读被驱动占用的地址须 `-f`；**下会话主件 = r157 出帧验证轮**（见排面①）；在机不变 = #157/r156/v108/mu-r150/device r90/tools r17 + failed=0；详录 = experiment-log（一百三十七）。｜前情（2026-11-28 晚 一百三十六收官 = **GN5 出帧差分轮 ✅ 双缺件修复上机 + 墙收束到线域（无人值守授权内）**：本机 stock KMD 源码树到手（m2391-modules，curl raw 绕 git-https）= 真值源码级；**缺件① = CPHY datarate delta 18 条错档**（r146 移植取 marble sm7475 调参≠本机 sm8550 stock datarate_213_2p5Gsps；0x74/78/88/8C/6C/90 ×3 trio 全异含 trio2 特例 0xA74=0x07）→ r154/v107 上机 #155 落硅验证 ✓ 仍零包[fork e8e5ea1f7489]；**缺件② = CSID CSI2 RX capture ctrl 0x208**（stock ver2 每次 RX 使能必写 LONG_PKT_EN + CPHY_PKT_EN 当 CPHY 带 DT/VC；主线 gen3 从不写）+ csiphy CPHY stock 写序（复位内写表→使能位→common→datarate 表→lane 基表→出复位最后 + trio-status 检查[0/8 外 WARN]）→ r156/v108 上机 **#157** 读回 2f4373cc 精确命中：0x208=0x2b002b5 落位 ✓ trio 无 WARN ✓ **仍零包**[fork c207e22049ae]；**仪器新代币** = 流中 i2c 直读（0x0100=0x0103/0x0114=0x0301 CPHY 模式/mclk2 19.2M 精确）+ devmem mmap 直读 csiphy3(0xacea000)/csid0(0xacb7000)（须流窗，闲置 GDSC 断读零）+ **CSID CSI2 RX 计数器族**（0x240 total/0x244 ECC/0x248 CRC/0x22c CPHY 头）+ BIST 判读修正（传感器协作 PN9 校验器非自发自收）；**判据面全绿（传感器在流+表/序 stock+全钟 ON+capture ctrl 落位）但 CSID 计数器全零**（连错包都无）⇒ **墙收束 = 传感器 TX 发射↔PHY RX 锁定线域**（GD2 一百三十一同域；下轮主件候选 = Flyme 窗 stock GN5 流的 PHY 全区活体 dump[stock 答案键零猜参]→ sensor FW patch 窗写达性差分）；DPHY 回归 ✓ = 3P9 满帧 4/4（r156 对工作链零回归）；坑册六连 = devsh sleep 前台链 SIGHUP（systemd-run 一体脚本落盘唯一解）+ pgrep 自咬 + --bump 双跳（r153/r155 号段空缺）+ mirror 502=代理节点病（dl-cdn/pmOS 经 7890 全 502 直连均通 → cfg alpine=NJU 落仓 + systemctl --user unset-environment 撤 133 注入态）+ 沙箱手动 NURA_INSIDE_UNIT 绕守卫 = mknod EPERM + 跨树 hwreg 移植必须逐表对拍本机 stock（同 2.1.3 版本号≠同调参）；在机 = **#157 + r156 模块 + v108 + mu-r150-deff56b1 + device r90 + fw r4 + meizu20-tools 0.2.0-r19[Kirigami 二级页+骰子+摇动联动+模式开关即总控；**11-29 秀长翻案：live 秀 10s 自灭**] + iio-sensor-proxy 3.9-r8[0007 幅值门+迟滞15 / 0008 400ms 投票门+1s 运动静默] + failed=0**；**ⓕ reboot 全验 ✅ 用户验收通过（11-28 深夜）**；详录 = experiment-log（一百三十六）））

> 前情（一百三十四 Flyme 取证窗 ✅）：GN5 硬件死亡判词作废（stock 同机 ACK）+ 闪光灯全图闭环（2/5 死亡作废）+ TD-13 破墙钥匙 + ⓑ 立项 + NFC 定谳；回切代刷全绿（#150/v103/mu-r148/1334 包）。
- **★GN5 主摄轮·宿主侧全案 ✅（11-28，备件态；承接 11-28 用户令「主摄开工」）**：阶段 0 逆向四件闭环（stock 四件套 = res index 1 4080×3060 2PD@30 + csiphy3 **CPHY** + lane 0x210/0x2a + Datarate 5661696000 + settle 36；bin 全解 = g1 775 条纯直写**零 FIFO 窗** + g15 1213 条 init；FDT = cci1 m1/MCLK2 tlmm102/RESET tlmm118/pm8008i l5l2l7；**★CPHY 支持面钉死** = fork 3ph 纯 DPHY → marble 2.1.3 hwreg 移植[可信度 = 其 DPHY 表与在役表逐值全等同代硅；lane 0x200/0x600/0xA00 + lane_enable BIT(2n+1) + 0x1014 LANE_ENABLE last + cphy_settle_cnt=36]；**★link_freq 语义 = Datarate/2 = 2830848000**[Datarate = per-lane 线速率，3P9 标定法]）→ 阶段 1 落地（s5kgn5sp.c + camss CPHY 分支 + DT + cam-shot-rear.sh；fork `b81e0caf59a1` + pmaports `33f5129`）→ **r146/v101[裸 cf012c0a]/mu-r146-ed2754e4 verify 全绿备件态**（期望 #147）。**构建插曲** = mirror/dl-cdn 间歇断四连（checksum 卡口，直连传输中断死）→ **http_proxy 注入 user manager 解**（用户切代理节点后全量实证；PMB_APK_FORCE_MISSING_REPOSITORIES 救不了 RemoteDisconnected = 逃生门只覆盖 404/None 路径）。差异清单全档 = 卡 §0.7。
- **★上机窗 ✅（11-28 用户在场，一百三十三战报）**：三腿上机 r146→**#147**（recovery_a cf012c0a + boot_b ed2754e4 双读回对拍 ✓ + failed=0）→ 后续连打：r148/v102/mu-r148 上机 → **#149**，r149 apk 腿热装（在机 = r148 内核 + r149 模块混态无害）。**①闪光灯拼车 ✅ 大胜**：sy7808 双芯 probe ACK（5-0063/6-0063，144 轮以来首次 = EN 线修复生效）→ **strobe 物理首亮**（用户目击，119乙「全黑挂候补」破墙）→ torch 零电流破案双雷（模式位 stock 真值 = 0xC 非 BIT2；电流除数 /100000→/step）r149 修复 → torch 点亮 ✓ → **灯位地图（用户手绘六边形顶点图）**：A 芯={6,4}、B 芯={1,3}（1 顶 4 底顺时针，全白光，双色温假设作废），**2-5 轴候补**（第三芯假设否决[i2c 无未认领芯片] + pm8550 假设否决[torch/strobe 全黑]）。⚠**电流差分法在插线态失效**（系统吃 VBUS，current_now 不反映 LED 电流——之前「零差分」= 仪表假象，strobe 亮而电流不动自洽；眼判 = 唯一有效仪器）。**②GN5 主摄 = -110 硬件判决候审**：六要素排除全案（mux stock 逐字对拍 ✓ / pin102 时钟翻转活体 ✓[**★titan gdsc 发现：camcc 时钟域根电源 = mclk 传播闸，titan off 时 camcc 门开也出不去——camss 强制 resume 即活，stock cam_clk-supply = titan gdsc 实锤**] / 三轨+vaf 轨循环 ✓ / reset 释放 ✓ / 全域扫描 0x08-0x77×两 master 零 ACK / -110 = 纯 NACK 映射[空地址对照实锤]）→ 候审 = Flyme 判别器（slot a boot 验 stock 是否仍 ACK GN5：活 = 我方缺件，死 = 硬件判决），**挂用户拍板**。残件：ESP v103 腿（r149 内核，备件态未刷）。
- **★Flyme 取证窗 ✅ 收官（11-28 一百三十四；执行卡 = docs/archive/flyme-forensics-card-20261129.md；零刷写，纯 adb，用户全程在场；**设备 = slot b Flyme 用户自刷[覆盖 nura boot_b]，root = Magisk su；回切 = 用户自理[刷机卡 = docs/archive/switchback-card-20261128.md]**）**：**①GN5 终审 = 硬件活**：stock 同机 `CAM_START_DEV Success for s5kgn5sp 0x8e5@0x7a` + CPHY + mclk2 19.2M 活体 + First SOF → **-110 硬件死亡判词作废，我方缺件成立**；stock genpd 无相机域（camx 直控 cam_cc 门）→ **下会话主件 = GN5 复活轮（r150）= stock vs r148 探针窗逐项差分**（头号嫌疑 = titan gdsc/cam_clk-supply 处理序）。**②闪光灯全图闭环**：pmic flash_led@ee00 四通道×torch/switch/strobe 全黑活体补验（leds class 零 sy7808 节点）+ stock 相机/手电筒 **6 灯全亮**（用户目击）→ 2/5 硬件死亡作废 → **真凶候补 = sy7808 每芯第二 sink 未编程电流**（修复 = torch/flash 电流双通道都写，r150 一发验证）；**电流真值 = torch 300mA / flash 500mA×400ms per chip**（FDT 活体 dtc）；手电筒 = flash subdev 专用设备 0101 + 关灯 opcode 264 拒收 RELEASE 兜底 + EN gpio49 点亮 HIGH/熄灭 LOW。**③查漏全收**：ⓑ 抬起亮屏立项定谳（raise_wakeup 65539 活体 + RaiseFlipperController 消费）+ TD-13 破墙钥匙（stock charge_control_limit 写读一致 max=4 vs 我方恒 0 = 写通道域差异）+ NFC 定谳（ST 系 NCI @0x28 **a80000 I3C 模式**，tms,nfc/qcom,sn-nci/stm_nfc_i2c）+ deep 参照（stock 默认 s2idle）+ chromatix 真身 = 编译进二进制（style.pcg2 + camxoverridesettings 归档）。GD2 复燃门复检维持原判 + **前摄设备窗当场补做**：stock GD2 硬件活实锤（0x842@0x20 + csiphy4 1804.8M/5s 再对拍全等 = 我方零包墙编排/FW 层性质加固）+ stock camx debugfs 诊断开关全图（csiphy en_*_dump/req_dump/rx capture = **错误路径触发型，健康流零倾倒**，复燃门维持 camx StreamOn RE 原判）。归档 = ~/work/meizu20-m1/flyme-forensics-20261128/（bundle sha 8f578357 + fdt-stock.bin 与 10-19 同源 + gd2-live/ 12 件）；详录 = experiment-log 一百三十四（含⑤前摄补段）。
- **★GN5 主摄轮进度**：~~阶段 0 逆向~~ ✅ → ~~阶段 1 写作~~ ✅（r146-r149）→ ~~阶段 2 上机窗~~ ✅（133）→ ~~阶段 3 Flyme 判别器~~ ✅（134）→ **阶段 4 复活轮 ✅（135：ACK 达成，-110 = 错总线定谳）**→ **残墙 = MIPI 零包**（136：双缺件修复仍零包 → **137：缺件定位 = CSID `PHY_TYPE` 位[0x200 bit24] + MISR_EN，现机读回坐实，修复已落 fork `3b860f14a869` 未构建**；下会话主件 = r157 出帧验证轮，见排面①；禁猜参数律）。torch 6 灯 + 相机 app 恢复 = 待用户眼判。
- **次序**：GN5 r157 出帧验证轮（CSID PHY_TYPE 修复构建上机；torch 6 灯眼判收尾）→ B. r90 设备包收尾（ringlight 钩子已挂：pmaports device-meizu20 pkgrel 90 + depends +ringlight，r90 apk 随下轮出车构建）→ D. Release（叙事候选 = GN5 ACK + 相机 GUI 修复 + 深睡 0.58W + 蜂窝全自动）。
- **候补池推进（11-28 LED 环大轮：流光/呼吸/v5-v8 迭代 + GUI + 改名，用户全程眼判）**：**ⓕ 状态灯轮 = meizu20-tools 0.2.0 ✅ 收官**（原 ringlight，应用名 **Meizu20-Tools** 用户定名留加功能余量；独立 apk = pmaports device/downstream/meizu20-tools + device r90 depends 随镜像自带 + apk 单独升级；模块化 eff_*.c+注册表；GUI = QML 设置开关列表[行点击=预览10s，Switch互斥=开机模式，Qt.binding 重挂防解绑坑]，特权桥 = 无 setuid[abuild lint 拒]→/var/lib/ringlight/mode 用户可写[tmpfiles]+polkit 规则放行本 unit 活跃会话免密；**boot 形态活体 ✅** graphical.target+10s 熄灯，三层防长亮[daemon 300s 硬顶+RuntimeMaxSec=600+ExecStopPost modprobe]）。**★档位语义大翻案（全 session 根因）**：寄存器 V 电流 = (V+1)×17.58mA——**寄存器 0 = 17.58mA 最低档不是零**，灭灯唯一正路 = 清使能位/mode 位；引擎 codes[] 全改「档位语义」（0=禁用 sink），早前流光无对比/呼吸无黑暗/「太亮」判词半数根因即此。**效果定版**：chase=对径双珠 L1 120ms（用户拍板对称）；flow=头 L2+双尾 L1+三颗真灭分隔 ✅；**breath v8** = 16 采样正弦 100ms/步 L1↔4 四舍五入 + 档间奇偶混合帧（空间抖动砍半跳变）+ **无真灭**（用户判突兀）+ 谷底单对波灭浅 dip + 停止分组波灭渐收；迭代坟场 = v2 PWM 125Hz 深调制闪 / v3 暗谷突兀 / v4 400Hz pthread 更闪 → v5+ 采步恒流零 PWM 路线定调；**通知灯丝滑本质 = 硬件 kHz PWM，SY7808 无引擎**（0x09/0A/0B/0E 翻转矩阵亮度零变化活体；0x0E 只读）→ 真丝滑域 = 内核态 hrtimer PWM 驱动 = ⓕ 驱动线候补。**坑册六连新增** = libgpiod 2.x gpioset 占线不退（孤儿进程钉 EN=0 → 芯片挂起 i2c 全 NACK → 全黑假死，抢救 = pkill gpioset + gpioset 49=1 + 完整 rmmod/modprobe 重绑[modprobe 幂等不重 probe]）+ EN 线内核态持有勿碰（README §8.7 预言成真）+ 驱动反复 probe 有 of_node_put 泄漏 dmesg 实证（leds-sy7808 fork bug 候补）+ QML imperative 赋值打断 checked 绑定 + abuild 拒 setuid（polkit/tmpfiles 替代）+ moc 在 libexec 不在 bin。**残面** = 呼吸 v8/流光/开关最终眼判 + **reboot 全验** + ~~plasma 内嵌 Kirigami 美化~~ **✅ r7 落地（见下）** + 内核 hrtimer PWM 候补 + 驱动 sink 拆分（远期）；
**候补池新增（11-28 用户拍板）**：**ⓔ Aicy「磁性黑曜」开源本地 TTS 复刻**（选③开源路线，以后做）——引擎候选 = GPT-SoVITS / CosyVoice / fish-speech；样本获取 = 下次 Flyme 窗录 Aicy 磁性黑曜播报音频（几分钟量级即可，第二设备录音即可零 root）；接法 = 宿主侧服务化后接 nura/plasma。判据底档 = experiment-log 一百三十四⑦（TTS = MiniMax 云端实锤 + voiceclone 通道在档）+ 记忆 aicy-tts-minimax-cloud-20261128。

### 前情（2026-11-27 一百二十九轮收官 = **Flyme 取证窗口轮 ✅**（五探针+四插单全收官，用户全程在场配合；**零构建零刷写零红线分区**；两次 panic 自动重启 = 均已破案[haptic_hv ram_update 读取必炸 + MMIO regmap 关电域 SERROR]，探针脚本已加固）。**战果判词**：①**闪光灯真凶 = 双 SY7808 士兰 IC**（`si,sy7808` @ i2c 0-0063/1-0063，slave-addr 0xc6，驱动编译在 camera.ko[7.6MB 已拉回私有区，enable 函数符号未 strip：reg 0x01 使能字节/torch 模式位 0xC/flash 位 0x8 线索在案]）——DT 接线 = sy7808_0@63(bus 98c000, meizu,flash_0/torch_0) + sy7808_1@63(bus 988000, meizu,flash_1/torch_1)；**/sys/class/leds 的 torch/flash/switch = pm8550 flash LED = 死配置**（写 500 满档寄存器置位灯不亮实锤）→ **S2 环闪「阳极供电谜」答案 = 灯电流由 SY7808 内部 boost 供，不在任何 PMIC 轨**。②**四摄矩阵全真值**（stock 内核实录）：GN5(0x8e5/0x7a/4080×3060@30 2PD/**csiphy3 CPHY 5661.7M**/lane 0x210+0x2a/settle 7.2s) + 3P9(0x3109/0x5a/4640×3480/csiphy2 DPHY 1471.94M/0x3210+0xd5/5s) + **5E9 = 后置景深勘误**（原档「S3 前摄」作废；0x559b/0x20/2592×1944/**csiphy1 DPHY 876.8M**/0x10+0x85 2lane/4.8s；人像模式才 START）+ **GD2(0x842/0x20/3264×2448/csiphy4 DPHY 1804.8M/0x3210+0xd5/5s)——stock 满帧在流（csid 中断 1034）= 我方「GD2 MIPI 零包」研究墙的复刻钥匙**；OIS/AF = **ROHM BU63169GWZ**（com.qti.ois.bu63169gwz.so；CCI0 actuator0/actuator3+ois0；AF 动作内核零日志 = camx 用户态直驱实锤）；stock 架构 = camx 用户态主导 + cam_req_mgr/cam_sync（非 nura camss media controller 路线）。③**通话施工图**（idle/incall/post 三态 mixer 差分 42 行）：下行 = RCV DACPCM Source ASP_RX1 + Amplifier Mode RCV(idle=SPK) + Gain 13dB + Volume 817/913；上行 = TX DMIC MUX1/2 DMIC1+DMIC2；codec = WCD939x+lpass_cdc；VoLTE 走 IMS（QImsService 实录）+ **AHAL AudioVoice vsid 11c05000/11dc5000 = AGM voice session 复刻靶**。④**GNSS 会话边界**：stock 引擎全通（四星座 GPS/GLONASS/BEIDOU/GALILEO 室内定位成功）+ **mQmiMask 0x71220e060a24b = 我方 GeneralError 46 的复燃对照靶**。⑤**插单三件**：raise_wakeup/flip_wakeup 传感器实锤（ⓑ 判据，消费者 = RaiseFlipperController）；**双击亮屏全链**（goodix brl-d 固件手势模式 → DOUBLE-TAP → mz_gesture_report **0x270=624** = ⓐ 完整配方，与原厂情报键 624 对上）；**视频编码器 = msm_cvp/EVA 3.1-15**（非旧 venus；会话模型 powered on→collapse）。**归档 = ~/work/meizu20-m1/flyme-forensics-20261127/**（torch-A/B/C 三态 + ee-live 两档 + camera-front/rear/rear-uwa + audio-idle/incall/post + gnss/ + camera.ko + misc-sensors/thermal/power/battery + pstore panic 双档 + forensics-bundle.tar.gz 206 文件；私有区合规）。**坑册五连**（记忆 android-sysfs-forensics-traps）：读 haptic_hv ram_update 必炸 panic / 读关电 MMIO regmap（clock-controller）SERROR panic / 幽灵外设 0-0c/0-0d NACK 假零（4943 条 transaction failed）/ debugfs 手动 mount 不跨 boot + CONFIG_I2C_CHARDEV 未开 / Flyme 重启清 /data/local/tmp + mksh 无进程替换。**设备现态 = Flyme 原样无损**（SELinux 已恢复 Enforcing；torch 节点已写回 0）；**回程 ✅ 已发生并破案**（用户自刷 r138-plasma 后引爆 boot 循环 = 一百三十，见下；旧 gz sha 040e6437 含毒已作废，新 ec969644 在仓）。**残面 = camera.ko sy7808 RE 寄存器地图**（用户拍板之后做，不挡回程）。
  **→ 一百三十（11-27 回程镜像 boot 循环破案 + 设备救活 ✅）**：**真凶 = hexagonrpcd 0.4.0-r9**（124 轮 temp.json 0006 判负件——pmaports 源码回退了但**坏 apk 留在本地仓**，全新装机版本选举 r9>r8 中招 → sensorspd 重启环 → ADSP 风暴 → 整机重启循环，124 原样复刻；debugfs 抽验漏查该包 = 教训入规则 9）。**活体抢救** = NCM 窗口 devpush r8 三件（tar 流 + FIFO 持握手 nc）+ apk 三件显式降级 + reboot → HEALTHY_R8（failed=0/1334 包）。**仓清毒三件套** = 删 r9 五件 + `pmbootstrap index` 全量重索引（TOTAL 264 对拍）+ 全仓 sweep（repo vs pmaports 源版本）= 唯一孤儿即它。**镜像重打三折** = ①apk.static 楔死（DB 完整态 35min 零 CPU，杀单元重跑）②qt6-qtwebengine-6.140.0-r3 镜像源下载 I/O error + 代理/直连均 ~45MB 掐断（dl-cdn 间歇断同根因）③**用户人肉下载**（apk 验签 OK）入本地仓 `pmbootstrap index` 后本地命中。**新回程镜像 = gz 1242737060B sha256 `ec969644…`**，debugfs 复验 **hexagonrpcd=0.4.0-r8** ✓ + 全清单在位 + verify 全绿。**设备现机 = 全新 r138-plasma rootfs 健康**（r89 + hexagonrpcd r8 + failed=0 + 向导走完 + 蜂窝 NM qrtr0 自连 connected），**无需重刷**。**首会话插曲入非回归表** = 向导期 SIM 选择失效 + 向导后首会话白块遮挡/触摸不动（plasma 6.8.3 × KF6 6.32 组合缺陷；plasma 栈与旧机同版无更新可升，KDE Plasma Setup SoK'26 重做在途；重启会话即愈，向导 done 后不复发）。**工程规则 9 立 = 判负回滚必须清仓**（源码回退 + 删 apk + index + sweep）。**插卡验收 ✅（boot-2）**：#139/r89/r8/r4/r2 全命中 + failed=0 + MM connected 50% + 双路 -I 硬判（蜂窝 3/3 @61ms / WiFi 2/2）+ 表 1430 蜂窝路由 + dma_heap root:video 0660 + 传感器链全通 HasAccelerometer=true + MEIZU20 声卡 + 电池 µAh 修复态——回程镜像（ec969644）端到端定版为日用件。新会话从这里接）

- **一百二十八（11-27 相机残面轮：④①②③五瑕疵清单大清算，用户全程在场，双轮刷写两 reboot）✅**：**④「图标打不开/转圈自杀」破案 = `/dev/dma_heap/*` 0600 root:root 且 systemd 262 上游零 udev 规则** → 用户会话（uid 10000）libcamera「Could not open any dma-buf provider」→ SoftwareIsp 禁 → 相机起不来（**127「预览出画」全是 devsh root 拉起 = 权限失败被系统性掩盖一整天；GUI 相机验证必须真实用户身份**）→ 修 = device **r87** `73-meizu20-dma-heap.rules`（video 0660 镜像 video4linux 惯例；即时落机免 reboot 生效）→ 用户侧预览出画 30 帧实证。**①旋转全案** = s5k3p9sx 暴露 V4L2_CID_CAMERA_ORIENTATION/_SENSOR_ROTATION 只读控制（libcamera 0.8.0 CameraSensorLegacy 只认控制 default、无 fwnode 回退 = 源码级钉死；fork `04d52720bf7f`）+ DT rotation <90>（r137/v95/#138）→ 眼判「侧转修好但上下颠倒」→ **270 定谳**（fork `df96b0421841`，r138/v96/mu-r138）→ libcamera Rotation=270 + plasma-camera「Camera offset orientation: 270」应用实证。**②「CFA 一行修 GBRG10」127 判词作废 = 命名撞车误判**（4 字符 GBRG ≡ V4L2 SGBRG10，驱动标签本来就对；主线无 GBRG10 常量，硬改反引入真对调；复古/暗淡主嫌 = 无调参 yaml AE/AWB 默认）。**touch 假 failed 消音** = cci 子总线 i2c 编号跨 boot 漂移实证（同日两 boot 0-002d/2-002d 各一；deferred 在 vdda 注册后自愈 = 主机制）→ r87 修订 = glob 全 `*-002d` 补枪 + 段尾 exit 0 → **failed=0 全清**（modem-gnss 本 boot 亦过）。**拍照查看链** = 设备零图片查看器 + portal 选择器桌面尺寸（Plasma 上游 UX 缺陷非移植债，屏幕 1080×2400@120 健康）→ 装 **koko** 设 mime 默认 + gwenview 备胎 + 用户选装 kalk/krecorder/qrca/calindori/alligator（kongress 判无用卸）。**终验（用户）= plasma-camera 图标正常打开 ✅**（DISPLAY 拆雷管 + r88 端到端实证；相机日用链 = 图标→预览→快门→落盘→koko 查看全通）。**⑤图标启动挂死全案破（二段新雷）**：清场后图标仍两次失败 → 取证 = 进程活着零 CPU 无窗口无崩溃 → 环境二分复现（图标全环境含 **DISPLAY=:0** 卡死 / 去 DISPLAY 完美 / 强制 QT_QPA_PLATFORM=wayland 仍卡 = 卡点非 QPA）→ strace 死点 = `connect(@/tmp/.X11-unix/X0)` 永不返回 → 终局 = **Xwayland 二进制没装**（pmOS plasma-minimal 不带），kwin "Xwayland process failed to start" 但保留监听 fd + 会话照发 DISPLAY → backlog=0 无人 accept 任何碰 DISPLAY 的应用永久阻塞（devsh/su 直拉无 DISPLAY = 纯 wayland 结构性不触雷 = 第二个掩盖面）→ 修 = **device r88 depends +xwayland**（根修组件）+ 本会话拆雷管（`systemctl --user unset-environment DISPLAY` + restart plasma-plasmashell）。**⑥色彩眼判回执 = 发灰**（实图复核：黑位抬升+饱和压制灰纱感）= soft ISP uncalibrated.yaml 兜底 → **s5k3p9sx.yaml 调参轮正式立项**（下轮相机线主件）。**③落盘回执 ✅**：四张实拍全落 ~/Pictures（127「不落盘」= dma_heap 综合症）+ EXIF Orientation 四张全缺 = 姿态跟随缺口定案 plasma-camera 上游 App 层（D4 动态半边），非移植债。**坑册四连**：boot_b readback 整分区≠镜像 sha（分区 96MB≫镜像 1.1MB，限长 count 对拍）/ devpush nc 监听竞态（devsh 会话关 → nc 吃 stdin EOF 早死，60MB 进死套接字；**确定性形态 = FIFO 持握手** `mkfifo+sleep 300>fifo & exec nc -l < fifo`）/ pmbootstrap 单实例互撞（后台 build 与前台 checksum 并发 = 构建单元静默死）/ watcher newermt 阈值勿写未来时刻。残面余件 = 色彩 yaml 候补 + 拍照落盘复测（眼判回执待）+ GL upload 回退小损 + 视频编码面独立线。详录 = experiment-log（一百二十八）。
- **一百二十七（11-27 相机轮：③camss→RPMH 死锁 + 用户所见 GUI 报错，用户在场，三构建两 reboot）✅**：**主件全胜 = RPMH 死锁防御落地 + GUI 相机缓冲双修 → plasma-camera 预览出画**（SoftwareIsp debayer 8445µs/frame 30 帧实证 + RPMH 全窗零雷）。①**RPMH 全案闭合**（死锁链源码级：bcm-voter AMC 提交超时留 TCS 永久占用 + `rpmh_rsc_send_data` 无限等 + icc_lock 饥荒；案发 = 11-22 boot -15 journal 尾段尽失[/run 未刷盘]，栈面源码重建五要素全对上）→ fork `79a4a228c09d` 收兵补丁（超时后按地址回收卡死 TCS，req[] 先 NULL 防迟 IRQ UAF）→ r133 上机 #134。②**GUI 报错「configuration not valid」真凶** = libcamera 0.8.0 堆序首开独占零回退（reserved = CMA 32MB 池 < SoftwareIp 输出缓冲 61.7MB；系统堆实测健康）；CMA 512 尝试轮（r134/v93 → #135）实锤**平台早期分配窗放不下**（`cma: Failed to reserve 512 MiB`，32MB = 0xf0800000 缝隙天然上限，大 CMA 只能走 DT）→ 回滚 32（r136/v94）+ **pmaports temp/libcamera 刷上游 99990.8.0 + 0003 堆序补丁**（system 队首，pkgrel r2）→ #137 预览出画。**坑册五连**（--pipe 五五开秒退 2 / pkill 自咬+apk.static 孤儿 ETXTBSY / pmbootstrap 默认 native 要 --arch aarch64 / journal --grep 不可靠 / apk add 主包 purge 子包须补装 libcamera-ipa）。**眼判待回执**（画面/色彩/方向）；候补 = GL import upload 回退（效率小损）。详录 = experiment-log（一百二十七）。
- **一百二十六（11-27 深睡线解锁轮，用户全程在场，零构建零刷写）✅**：**主件全胜 =
  屏灭底噪 0.9-1.1W → 0.58W 档（中位 0.555W / min 0.523W，排面目标 0.5-0.6W 命中，
  ≈砍半）+ s2idle 7/7 全净**。①**E1 解禁**：meizu-wfi 三簇深态 sysfs 可逆翻转
  （cpu-sleep-0/1/2-0 = silver×3/gold×4/prime×1），90s 窗每核深态 220-6299 次 ≈
  **近 100% 深态驻留**（cpu0 state1 use 201→153k）；②**E2 tuned 翻案**：只持
  `/dev/cpu_dma_latency` fd **未写限制**（QoS 停止前后恒默认 2e9ns），**非禁睡锁**，
  已还原不动——125 判词「三重禁睡锁」改判 = **真锁只有 meizu-wfi 一把**；
  ③**E3 rtcwake 阶梯 30/60/120/300/600/600s = 7/7 全净**（succ=7 fail=0，Freezing
  0.002-0.003s，resume 恒 0.428-0.452s，**freeze+EBUSY 零复现**，wowlan 开 = 日用形态；
  中断差分全为醒后噪声，waker 猎捕没上桌）；**功耗窗** = 拔电+灭屏 140 样×5s
  （WiFi ssh 收数，采样器设备侧脱会话）。**处置（用户三拍板）**：meizu-wfi
  disable+**mask 落机**（恢复门 = unmask+reboot 或 sysfs 回写）+ **入包摘除挂下一版
  device 包**（含 mask 死链清理，TD-10 去债）｜s2idle 加码 600s×2（已跑完）｜
  TD-8 拔线雷延后候补。**★坑册 = netconsole 双通道结构性全废**（usb0 = NCM gadget
  原子发送死[宿主 tcpdump 0 包] / wlan0 = mac80211 原子发送死[tx.c:3928 WARN]，裸
  UDP 通 = 链路无墙）→ TD-9 取证改道 = 事后 dmesg + suspend_stats 指纹 + 中断差分；
  **sleep 探针必须设备侧 systemd-run 脱会话**（宿主会话把睡窗打醒，r1 早醒 1.2s 实证）；
  dmesg 跨睡停走只认墙钟；mem_sleep 本机 `[s2idle] deep` 双档在册（deep = PSCI
  SYSTEM_SUSPEND 未测另案，§TD9「主线无 deep」记勘误候选）；未证线索 WLAN timeout
  本 boot 零命中注销；busybox fuser 无 -v；电池供给名 = qcom-battmgr-bat。
  取证 runner 留机 = /var/tmp/deepsleep/{sleeprun.sh,powsamp.sh}。
  **钉子不变**（#133+v91+mu-r131+device r85+hexagonrpcd r8）；failed=1（modem-gnss
  在册）；详录 = experiment-log（一百二十六）。

- **一百二十六·补段（同日 TD-10 去债 + s2idle 功耗判定）✅**：**TD-10 已还** =
  device **r86**（pmaports 40d7b1e 补录 r85 五件 + 9cb9128 摘 meizu-wfi：APKBUILD
  摘 source/preset-enable + pkgrel 86 + tmpfiles `meizu20-retire-wfi.conf` 清机上
  mask 残链；verify 全绿；sha 737ce0ca 对拍后 apk 腿 WiFi 通道上机）→ **reboot 全验
  绿**：wfi 三处消失（unit/mask/systemd not-found）+ **fresh boot 深态即开**（8 核
  dis=0 use 即爬）+ wowlan 保持 + keeper/MM/connected + plasma active（r85 排序晚亮
  预期内）+ failed=0 + 60s s2idle 复认干净（62s 墙钟 succ=1）。★顺手账 = r85 五件
  曾漏 pmaports commit（树态=在机真值），本笔补登。**s2idle 睡态功耗首测 =
  ≈0.45W**（±0.05；22min 拔电库仑计窗 39mAh×4.40V，5×240s 真睡 + 5×25s 醒隙解耦，
  采样器空档=睡相对齐）→ **睡比醒省**（0.45 < 0.58W 清醒屏灭；锁死时代 1.15W 反
  修订史）→ **AutoSuspend 建议 = 电池档开 600s / AC 档保持关**（过夜 10h 32%→25%；
  用户自选档，未代操作）。坑册 = ssh 会话 systemd-run 需权（sudo -S 包装；devsh
  root 会话免）+ USB 通道全程不可用 = 用户窗口超时未插线（用户勘误，非老 usb0
  雷复现，历史雷未涉仅备查）。
  设备现态 = **#133 + v91 + mu-r131 + device r86 + hexagonrpcd r8**。
  **推送窗 ✅ 清零（同日用户令）**：nura master 8 笔（125 轮 3 + 本日 5）+ pmaports
  phoenix 13 笔（含 r85 补录/r86）全推，ls-remote 双实证齐（31133ba / 9cb9128）；
  fork 零改动无涉；pmos 私有无远端照旧。
  **pmaports 分支改名（同日用户拍板）**：`phoenix`→**`meizu20`**（phoenix = K30 代号
  化石[K30 已退役 10-09]；远端推新名 + gh 切默认 + 删旧名，本地 rename + tracking
  修正 + config.sh 钉子/CI build-release.yml/六份活文档全对齐；ls-remote 实证唯一
  分支 meizu20 @9cb9128 默认 HEAD；历史叙述中的 phoenix 保留原样 = 当时事实；
  坑册 = gh 在沙箱直通[走代理路径]，systemd-run 包装 gh 反而全静默；443 间歇断
  照旧 ls-remote/删除等操作带退避重试）。

- **一百二十五（11-27 功耗核查轮，拔电夜取证，用户在场）**：**屏灭整夜 0.9-1.1W
  定谳 = 三重禁睡锁**（①`meizu-wfi.service` multi-user oneshot 禁三簇深 cpuidle
  [自述 s2idle flakiness 规避 = K30 r24 WFI 同族；本 boot power collapse 仅 43 次/
  186ms] ②`tuned` 2.28 balanced 握 `/dev/cpu_dma_latency`[PM QoS 禁深 idle；停掉
  即释放实证，已重启还原；与①独立] ③用户 AutoSuspend=0[保留]）；组件面全净（无
  流氓中断/wake 锁/WiFi PS/BT 封）；**屏灭 = 真断电**（bl_power=4 + DSI disabled +
  msm/dsi/gpu IRQ 零跳）；「灰屏」判词 = AC 档无 Display 节永不自动灭屏 + 电池档
  5min 调暗阶段（用户拍板不改，手动关屏即可）；**坑册** = /proc/interrupts pmic_arb
  行 NF-2 是 SPMI 外设 ID 非计数（曾误判 temp-alarm 风暴 1850/s 后撤案）。窗口账 =
  11-26 17:45→01:15 共 7.7h 掉 43% 平均 1.05W（亮屏段 2.1-2.5W×~0.5h = 差额大头）。
  **钉子不变**（#133+v91+mu-r131+device r85+hexagonrpcd r8；零构建零刷写）；
  详录 = experiment-log（一百二十五）。

- **一百二十四（11-26 无人值守轮，用户授权刷写）**：①**carrier DNS 上链定谳+修复** = NM
  resolved 插件对「无 search domain 且未赢得 ~ 默认路由竞选」的条目**整条丢弃**
  （`nm-dns-systemd-resolved.c update_add_ip_config` 早退门；TRACE 实录
  `default-route=0, search=`；MM bearer→NM 全程带 DNS 无涉；wlan0 持 ~ 故蜂窝条目被
  shadow）→ 修 = profiles `dns-search=cellular` 过门，**实弹 211.139.5.27/28 上链
  qmapmux0.0**（r82 FallbackDNS 改冗余保险；NM upstream「Generic push」候补**关闭**）。
  ②**temp.json 判负回滚** = 语义取证结案（apps_std 无条件拒写开、先拒再解析、上游同态）
  → 0006 写通道补丁部署**前半程全绿**（刷屏 981→0 + 0x190 + 传感器活）随后引爆：PD 后续
  **>256B 输入缓冲 RPC 撞解码器上限**（`Large (>256B) input buffers aren't implemented`）
  → sensorspd Restart=always 重启环（16 次/boot）→ ADSP 风暴 → **整机自动重启 ×4**（用户
  目击）→ **设备回滚 hexagonrpcd r8**（pmaports 回退 d810d39）；根治前置 = iobuffer 解码器
  >256B 支持（TD-10 改判挂候补）。③upstream MM 复燃判据核查 = qcom-soc 快照 20261005 后
  零提交，真 DSDS/NM×MM 判据不变。④**device r83 留役**（dsp-mount 有界重试 + tempjson
  conf 根-路径版 + dns-search profiles；全被动零险；实机 dns-search 冷 boot 即上链）。
  ⑤「触屏/音频桌面后才起」定谳非 r83 = touch/amps/sndcard 挂 After=multi-user（r78 设计）
  vs plasma accel-barrier 链并行赛跑，本 boot cell-mm-rescue 拖 multi-user 50s > barrier
  24s → 桌面先亮（P3 已知形态）。**坑册**：①wrapper 即发即返竞速（checksum 单元未完即发
  build → 双 pmbootstrap rm/cp APKINDEX 互杀；判完成只认产物落盘）②pmbootstrap x86_64
  宿主 crossdirect 死锁（gcc-x86_64 同宿主 flavor 无仓可解 + chroot 记录被竞态半重置；
  解 = 包加 `!pmb:crossdirect` 转 QEMU 路 ∥ gcc-aarch64 原生链自举）③本地仓 sha512 手工
  补算（checksum 单元被打死未落）。**在机 = #133 + v91 + mu-r131 + device r85 +
  hexagonrpcd r8**；详录 = experiment-log（一百二十四）。
- **一百二十四·补段（同日晚，用户定谳「触屏/音频/传感器应早于桌面」）= device r85 启动序修复**：touch/amps/sndcard-bind/audio + sensors-barrier 五件加 `Before=plasma-mobile.service`（r84 的 `Before=graphical.target` 对兄弟单位无 pairwise 边不生效 = systemd 排序语义实证留档）；实机 reboot 验序 barrier→touch→amps→sndcard→**plasma 最后亮**，failed=0（modem-gnss 首次全过），传感器/蜂窝/数据/DNS 全绿。非标残余备注：cell-mm-rescue（r81）仍占 multi-user 事务 ~50s = 桌面整体晚亮的下一段优化空间（候补：rescue 挪出 multi-user 事务，动 r81 合同须用户拍板）。

- **设备**：**11-19 双卡轮 ✅（一百零四）= 蜂窝自动化 + 双卡（用户令「插卡即用/
  随意切换/设置状态栏显示」，离场授权捣鼓；战报 = experiment-log 一百零四；
  承接一百零三数据面全通）——**
  **registered/PS attached 5gnr 460-15 广电；rmnet0 活（ping 2/2 26ms）；
  MM enabled 稳态+信号读出（41-48%）；failed 0**。
  **插卡即用全自动链（reboot 全验×2 通过）** = meizu-pas **drop-in 解封**
  （`unseal.conf`：封印流程保留+尾接清 override+bind mpss+start；⚠勿另立 unit
  挂 meizu-pas 依赖——其 After=multi-user+WantedBy 自环拖死 ordering cycle，
  systemd 会砍新件）→ mpss up → rmtfs → msm-modem-uim-selection（**pmOS 官方
  形态 enable**：RequiredBy=MM+multi-user；单 active 槽下与 MM 零冲突）→
  MM enabled → **cell-keeper**（rf_keeper 落地：45s 轮询，session 丢失→自动
  re-provision slot1+舞步，DMS offline 死锁→舞步；受控复验通过：deactivate 后
  75s 自动回 registered）+ **cell-dataup**（boot 自动 d1_dataup，PASS 实证
  = 队列⑥ rmnet0 持久化落地形态）。全部件收编 tools/cellular/。
  **双卡形态 = 单 active 槽 + 切换脚本**：MM qcom-soc 插件双 active 槽 hot-swap
  误判（enable 内毫秒级 SIM identifier 漂移→disable 循环 21 次/min；**NM
  auto-enable = 循环加速器**实锤[autoconnect check 特征；stop NM 循环消失]）→
  `uim-sim-power-off=2` 单卡化即稳；**cell-switch.sh 双向实证**（46015 广电 ↔
  4600 移动；两卡同 AID[UICC 模板]，区分靠 slot 参数）。真 DSDS 双 standby 挂
  候补等 upstream MM。
  **短信主件 A 半武装收兵（三墙记档）**：①WMS transport (1,52) DeviceNotReady
  （投递域未激活，LTE/5G 同态，无用户态旋钮；实发两条 test 未达设备）②IMS PDN
  网络拒（mux 0xF2+APN ims bind 全绿 → start IPv4=3GPP_NETWORK_FAILURE/38、
  IPv6=IPv6 类 1 = 测试卡 IMS 接入未授权，运营商面）③SMSC 缺失（bare→73/
  空头→58 双签名）+ UIM 文件读取系统性拒（EF_MSISDN/SMSC/ICCID 三文件变体矩阵
  全 58）。探针链全通（wms_probe.py：ctypes WMS+libqmi 定义+TPDU GSM7/UCS2）。
  复燃路 = MM enable 序列 / 运营商 IMS 订阅。收发工具链留机+收编。
  **坑册新增**：本机 modem WMS 响应 flags=2（tid==0 才是 indication，tid 回显
  非零=响应）；Raw Send format=0x06（GSM_WCDMA_POINT_TO_POINT）；qmicli NAS
  组合 mode 语法不认（单值 `5gnr` 可）；sh 无引号 `Q=qmicli -d qrtr://0` =
  `-d: not found`（keeper/switch 双中招）；DMS offline 态机死锁（reset 也只回
  offline，唯一恢复=reboot）；mpss stop 无 fatal 也静默拒（101 判词升级：本平台
  stop 常态不可用）；MM restart 搅注册（init 碰 UIM；静态 active 共存零干扰，
  init/enable 流程是干扰源）；libqmi 拉定义 = gitlab API tree 找 data/qmi-service-*.json。
  **D3 签名 ledger 更新**：fatal boot 数据面照通（本 boot fatal ×2 + dataup PASS
  ——「fatal 必瘫数据面」102 判词作废）；签名不定根治仍挂。
  解封仪式（手工形态备查）= 清 override（"none"≠空串）→bind→start→查 session→
  re-provision（AID `A0000000871002FF86FFFF89FFFFFFFF`）→舞步；数据判活 =
  `sh /usr/lib/meizu20/d1_dataup.sh 223.5.5.5`（包化路径；/root/d1_dataup.sh
  = 手工别名件，内容与包内源镜像同步[11-21 网络诊断轮起含 FAIL 清死路由]）；
  切换 = `cell-switch.sh <1|2>`；取证 journalctl -k。
  在机 = **#96 + v75 + mu-r91 + plasma-mobile rootfs**；slot 2 移动卡 power-off
  待命；EFS 快照**四份全等**（b85cad2f/c40223e6；第四份 = efs-snapshot-20261119
  -sms-round）；NAS 5gnr-only 偏好非持久（reboot 回 auto，网络侧自驻 5gnr）。
  iOS 线并行走用户——**iOS 工作区/文档零接触，传话 = 用户转告**。
- **版本钉**：apk **r163**（**在机 = #164**，fork tip `575c5c9f6942` = 音频轮 TX 宏
  PDM 采集链[tx-dai-link + va-dai-link 改回 VA_CODEC_DMA_TX_0 + audio-routing
  micb]；r162 = **作废件**[fork 未先 commit ⇒ tarball 旧树，流程雷入册勿刷]；
  旧 tip `47510ff56ffc` r158 = csiphy D-PHY
  v2.1.2 stock 保真写集[GD2 接收侧段：CTRL7 0x101C←0x7A + 0x1000←0x02 出复位 +
  0x1084/0x108C 补写 + 写序对齐 + CSID MISR bit6 DPHY 无条件化]；r157 =
  `3b860f14a869` CSID C-PHY 协议译码器缺件修复[GN5 首帧]；r156 =
  `c207e22049ae` capture ctrl 0x208 + csiphy CPHY stock 写序；r154 = CPHY
  datarate stock 真值 [e8e5ea1f7489]；r150-r152 = GN5 复活轮四连[**总线定谳 cci0
  m1** `2b96c39e4802` / sy7808 mode 语义翻案 `2428a75ecc2f` / CPHY 恒 400M
  `69028051d62b` / 第三 sink 首修 `82bc774e018c`]；r146-r149 = GN5
  首件+上机窗留档[首件 `b81e0caf59a1`]；r143/r145 = F 轮驱动首件/EN 件留档；
  r141/r138/r137/r136/r133/r132/r131 留档在册
  [r133 = RPMH 收兵 79a4a228c09d / r132 = 电池遥修 / r131 = TD-11 根修]）+
  ESP **v115**（裸 `e033758e` / gz `49f1707e`，r163 在机件；v114 = 作废件[r162
  stale]；v113 = r161 留档[裸 0fc33654/gz 8ac19873，上机实测 ✓]；v110 =
  r158 留档[裸 f34b2db9/gz 27b626f6]；更早留档）+
  **mu-r163-116fa6e9**（boot_b **在机**，音频轮 DT 件 = tx/va 双采集链 +
  audio-routing，与 r163 apk 同源；mu-r162-95a57934 = **作废件**[stale tarball]；
  mu-r161-ea9fe5bd = 5E9 轮留档；mu-r150-deff56b1 = GN5 复活轮留档；
  ⚠boot_b readback 整分区 ≠ 镜像 sha）+ **libcamera 99990.8.0-r2**（pmaports temp/libcamera
  刷上游 + 0003 堆序补丁 system 队首；ipa-r2 已补装）+ **设备包 r93**（在机 =
  r93 = tplg 音频轮终版[TX3=RXTX TX3 复归 + MM4 VA 图 + 砍 MM2/RX0 死图，bin
  15900B] + sndcard-bind tx 宏踢+修序；r91/r92 = tplg 中间版留档；r90 + meizu-torch-mirror
  [flashlight 接线轮]；r89 = 机上直装件收编
  [koko/gwenview/kalk/qrca + gnss-share + ofono + megapixels + i2c-tools/v4l-utils/
  strace + libcamera 显式化]；r88 = +xwayland；r87 = dma_heap udev 规则 video 0660 +
  touch retrigger glob 化；r86 = TD-10 去债；r85 = 启动序修复五件）+
  **meizu20-tools 0.2.0-r34**（12-01 GNSS/指南针页大捷收官：GPS 开关免密 + MM NMEA 解析 + WGS-84/GCJ-02 双 datum + **罗盘自算 mag+accel 倾斜补偿**（rotv 偏 69° 弃用）+ 2D 表盘/角速度前馈 + 两支气泡水平仪 + 整包 GPL-3.0-or-later；r19 = 骰子/摇动联动 + apk trigger 自动重启[+daemon-reload]；
  模式开关即总控；**live 摇动秀 10s 定长自灭 + BOOT_CAP 熔丝 60s**，11-29 翻案轮）
  **iio-sensor-proxy 3.9-r8**（temp/ fork：0007 幅值门+迟滞 / 0008 投票门+运动静默 +
  apk trigger）；**fw r4**（已随 r131 发布；11-27 随 r89 轮 --force 重打同内容）。
  **→ 11-27 取证前置推进**：设备包仓内已到 **r89**（直装件收编 = world 差分法：
  koko/gwenview/kalk/qrca + gnss-share 两件 + ofono + megapixels +
  i2c-tools/v4l-utils/strace + libcamera/libcamera-ipa 显式化[99990.8.0-r2 版本
  胜出]；机上未装不碍事——回程镜像内建，下次 apk 腿升级自然带上；MP 收尾轮顺延
  **r90+**，pmaports `6d64a92`）+ **仓内回程镜像**
  `meizu-meizu20-r138-plasma-mobile.img.gz`（**11-27 一百三十重打版**：gz
  1242737060B sha256 `ec969644…` / raw 4979687424B；**hexagonrpcd 0.4.0-r8**——
  旧 gz sha 040e6437 含判负 r9 **已作废勿刷**；本地裸件 plasma-mobile-local.img
  免解压直刷；gzip -t + debugfs 全量对拍 + verify [1]-[5] 全绿）——**回程 =
  flash-batch（mu-r138 + v96 在仓在钉）→ userdata 刷本图，零再构建**。⚠本地仓已
  清毒（r9 五件删 + `pmbootstrap index` 重扫 + 全仓 sweep），r89 depends 的
  hexagonrpcd 未钉版 → 全新装机自动得 r8。
- **发布面**：**Release r131 = Latest（2026-11-24 上线，8 件制，双 UI 首次）**——
  plasma-mobile `b18a6be1`（**默认 UI**，11-22 用户拍板「两个都传，以后默认 plasma」）
  / phosh `fcd6c662` + mu `f51b3b09` + ESP v90 gz `037c8dfb`（CI 同号异字节；在机
  本地件裸 `6efc31e0`）+ **fw r4 tarball `97d7b489`（首次发布）** + linux r131 apk
  `7156e527` + upgrade-r131.zip + SUMS；CI run 45225314330 全绿；r91 = 上一代
  （phosh 单 UI）。升级口径 = apk 腿 + ESP 腿原地升级（`script/upgrade.sh`，⚠真跑
  须显式 --apk/--esp；CI rootfs 钥墙 = --allow-untrusted）。
  **云构建两条输入（2026-11-24 起）**：`fw_seed_tag`（仅当本轮 fw tarball 尚未随
  Release 发布时用；fw r4 已随 r131 发布 ⇒ 后续轮走默认 `PIN_RELEASE_BASE` 拉取即可）
  + `nuget_seed_tag`（**默认不用**：mu_nasm 现由 CI 自己 curl Azure feed 建 NuGet
  缓存，探针实证 runner 可达；该输入仅为 feed 长期不可达时的兜底，届时须临时建种子
  草稿）。⚠Mu 分支曾被 UniXNU 接线污染（`DeviceBuild.py` 加 `../UniXNU/package`）
  → 该实验存档于远端分支 `unixnu-wiring-20261030`；主分支 = 可构建树。
  ⚠Mu remote 原 SSH，22 断时 `git fetch` 静默失败致本地 ref 陈旧 —— 已改 https，
  远端结论必须 `git ls-remote` 实证。
- **▶ ⓕ r6 补段（11-28 深夜，独立会话与相机线并行零接触）✅ 代码/构建/部署/验收全收官[用户复测五步全过]**：lights off 报障三 bug 定谳（①boot 动画 10s 自灭后点击=真空转+零反馈 ②polkit **manage-unit-files 拒绝实录**[GUI enable 从来是坏的，首刷态潜伏杀手级；该动作无法按 unit 精确放行] ③QML load 期 `TypeError: of null`）→ 按用户拍板「开/关都弹密码」重构特权桥 = **pkexec 根助手 led-helper + 自定义 polkit action org.meizu20.tools.led-control（auth_admin 每次弹）+ UI 只认密码成功回执**（Q_PROPERTY bootMode；off=disable+stop 跨 reboot 保持暗）+ ringlight boot "off" 短路 + preset 回归默认关。构建四连坑全破（abuild 3.18 checksums **按位置配对** source=＝真凶 + basename 键控 + pmbootstrap 拒拷 src/ + wrapper 需显式 NURA_WORK）；apk = 本地仓首个 meizu20-tools r6（pmos@local 签名，设备直装免 --allow-untrusted）；详录 = docs/archive/meizu20-tools-r6-card-20261128.md。**▶ 附随小轮 = flashlight 快捷开关接线 ✅ 验收通过（device r90 torch-mirror v4，pmaports 2b3199f→299945b→5aad18d→d8dd4cc）**：plasma 选灯 = sysname glob `*:torch|*:flash` → 唯一命中 pm8550 white:flash 死通道（灯电流由 SY7808 boost 供，stock 判词），真灯 flash_1/2 不沾 glob 且 sysname 不可用户态改名；brightness 写无 uevent（monitor 实测 0 条）→ **0.4s 轮询镜像**（非零=torch 17 双芯，零=灭，rmmod 窗重置重放，preset enable）；实测写死节点 255→17/17 亮、0→灭；语义 = **后写者胜互相覆盖**（手电可杀秀：fresh 写失败→stop 秀；秀可中断手电：rmmod 物理夺芯片，秀毕 torch 按 plasma 所信回归）；v3→v4 教训 = 覆盖触发器误挂周期重申路径 → 秀前旧态 ~4.8s 误杀新秀 + 恢复再等边界 = 长空窗（用户实测报告），v4 双旗拆意图 + 逐 tick 快速重试 → 秀毕恢复 ≤1s。详录 = docs/archive/flashlight-torch-mirror-card-20261128.md（坑册：devsh 复合命令孤儿 shell 连尾部 rm 照跑 = apk「假失败」真剧本 + `apk add -u <file>` 级联升级依赖副作用 = 单包精确安装用裸 add）。
- **▶ ⓕ r7 补段（11-28 深夜，独立会话与相机线并行零接触）✅ Kirigami 内嵌 + 灯光秀二级菜单化（meizu20-tools 0.2.0-r7；用户令「灯光秀页面做成二级菜单，以后加不止灯光秀的功能」）**：**样式定案 = plasma-settings 同款**（Kirigami 6.32 + kirigami-addons 1.15 随 plasma-mobile 栈在机，FormCard/FormButtonDelegate/FormHeader/InlineMessage 全组件 API 逐件设备实证后落码，零手搓样式）；**结构 = Main.qml 主菜单**（FormCardPage 一入口一工具，后续工具往主菜单加 FormButtonDelegate 条目即可，入口 description 动态显示开机动画态）**+ LightShowPage.qml 二级页**（InlineMessage 状态横幅 + 「Boot animation」卡[行点击=预览 10s 免密 / 行尾 Switch=arm 互斥，r6 交互契约原样保留：arm/off 照弹密码] + 「Power」卡 Lights off；推页 = applicationWindow().pageStack.push，Kirigami 自身内核同款通道 strings 实证）；RingLight.qml 退役改名 Main.qml（install 路径 /usr/share/ringlight/ 不变，main.cpp 只改 load 路径）；APKBUILD = pkgrel 7 + **首挂 depends=kirigami kirigami-addons** + source= 两 QML 平铺 + checksums 逐位置配对程序化自检 ✓；apk 27263B sha512 `736424ba…` 上机直装 ✓（`apk add file://` 形态本机 apk3 拒收=当仓库路径，**裸路径 `apk add /tmp/x.apk` 通**——r6 卡 file:// 记载作废）+ offscreen 冒烟 ✓（跑满 6s rc=143 = QML 加载健康；失败形态秒退 rc=1 未现）+ 双树字节一致 ✓ + 在机态 flow+enabled 无损延续 + failed=0；详录 = docs/archive/kirigami-ui-card-20261128.md；**残面 = 用户眼判（真机 plasma 会话开箱）**，呼吸 v8/流光/开关终眼判 + reboot 全验照旧挂。**r8 修复（同夜，用户眼判「boot animation 选项没了」）**：Repeater 内 inline component 声明不被当 delegate（默认属性只收实例；qmlscene 对照复现 children 1 vs 4 实锤，判据先于修复）→ 直写 FormButtonDelegate delegate（r6 同款已证模式）→ r8 上机 ✓（装机 QML md5 对拍 ✓ + 冒烟 ✓）；**冒烟盲区入册 = offscreen 只验加载健康不验内容**，视觉面判据只能真机眼判。
- **▶ ⓕ r9 补段（11-28 深夜，用户验收 r8 时顺手报障）✅ 随机模式开局爆亮根修**：**根因两处**（源码层实锤）= ①main.c 旧引导 `enables_set(1)` 在效果首帧前全 sink 使能 → 亮度 = 电流寄存器**上一次残留码**（torch-mirror 还芯重放 torch 17≈300mA / 呼吸峰值残留；135 轮「全亮同帧」判词只见到 L1 残留温和形态）→ 残留谁高谁爆亮 ②random `c[]` 跨轮共享 + **首轮未初始化 UB**（未选中灯吃栈垃圾码可整轮卡爆亮，r5 错峰修复没覆盖）。**修** = 引导改 `enables_set(0)+torch_gate(1)`（**从全暗出发只立模式位**，对残留免疫；sink_set 先电流后使能的既有顺序保证效果灯按自档位亮）+ random c[] 零初始化/未选中显式灭。**实弹验证** = rmmod 夺芯→播种全 sink 残留 17→`ringlight random`→10Hz 采样 0x01/0x06：**全程零条「使能亮+电流17」**、首帧前 0x01=0x08 全暗驻留、闪烁采样全为电流已改写形态、退出 clean；设备归位（mirror active/failed=0）。顺手坑两粒 = probe 后节点名 `white:flash_1/2`（`grep -c sy7808` 恒 0 误报「驱动没回来」）+ devsh 前台长链 SIGHUP 虚惊（136 轮在册）；详录 = docs/archive/ringlight-random-burst-card-20261128.md；残面 = 用户眼判（含「开手电再关→随即 random」残留免疫场景）。
- **▶ ⓕ r10/r11 大轮（11-29，用户设计逐条拍板）✅ 丢骰子 + 摇动联动 + 总开关 + 旋屏迟滞**：**①骰子 eff_dice** = 亮灯数即点数（随机旋转防重样）+ 一次性序列（翻滚 3s 减速 → 闪三下 0.4+0.1 → 定格 5s → 自退）+ 种子 time^pid^单调钟防连点重样 + journal `dice = N` 免眼判判值；**②摇动联动** = 探针钉死本机加速度计原始数据**只有 libssc 一条通道**（无 IIO sysfs/无 input 设备，plasma 旋屏走 proxy 的 ssc 后端）→ 新件 `ringlight-sensor`（链 libssc 0.4.4；高通 3 命中/350ms Δ≥6m/s² + 冷却 2.5s + armed 守卫[is-enabled 退出码判]→ `systemctl restart ringlight-live`）+ `ringlight-live` 单元（**开机/摇动分流**：摇动归 live 600s 上限、开机单元只管开机、Conflicts= 互斥防抢芯）+ polkit 按**调用方** systemUnit 精确放行（r6 教训正确姿势）+ 开关 = `/var/lib/ringlight/sensor` 用户可写文件**免密**（默认 off）+ Motion 卡开关；**③总开关** = Lights off 行尾 Switch（勾=masterOn 恢复上次模式/取消=lightsOff，双向密码），地基 = helper off **保留 mode 文件**（bootMode 改由单元态派生）+ preview 恢复保文件原值；**④旋屏迟滞** = temp/iio-sensor-proxy **0007**（orientation.c 基阈值 35° 不变 + 10° 离开迟滞，35~45° 静握不翻）→ 3.9-r4 上机（本机 proxy = temp/ 自 fork，四枚 liuqin SSC 补丁在身）；**实弹** = dice 序列 journal 节拍逐秒吻合 + Conflicts 压停验证 + **用户摇掷三连 dice 3→2→2 全落 journal**（开关经 GUI 免密置 on ✓）；坑两粒 = apk3 `apk info` 显示仓可用版非安装版（**真值看 `apk policy`**）+ g_spawn 子进程 stdout 不捕获会漏进单元 journal；调参位 = ringlight-sensor.c 灵敏度四常数 / eff_dice.c 节奏宏 / THRESHOLD_HYSTERESIS；详录 = docs/archive/ringlight-dice-shake-card-20261129.md；**残面 = 旋屏手感 + 摇动灵敏度 + 骰子节奏眼判**（不满意只动各调参位常数重出包）。**r12 补笔（同日用户实测四连反馈）**：①「点击预览没反应」破案 = **摇动/预览互劫**（用户狂摇掷骰中点行 → boot 预览 2.5s 后被下一记摇动的 live 重启压停）→ daemon 新守卫 = **boot active 让路**；②off 期间摇动定性 = **秀不摇醒（主控语义）+ dice 豁免**（一次性工具，off 态照样摇骰，armed OR mode==dice）；③Lights off 行 → **Lights + off/on 文字夹开关**；④灵敏度对标上游 = proxy **0007 v2**（Android 式**幅值门** |a|∈[0.25g,1.5g] 门外冻结旋向[运动/摇晃中不换向的真解] + 迟滞 15 = 进入 50°/保持 35°）→ 3.9-r5；摇动 Δ6→**15 m/s²(≈1.5g)** + 4 命中（对标 AOSP 运动域）。**r13 补笔（用户定稿语义，r12 两案翻案）**：①**Lights off 禁止一切灯光**——dice 豁免撤销（一次性效果也是灯光特效，off 一视同仁；唯一域外灯 = 手电筒走独立驱动）；②**总开关删除**（模式开关本身即互斥单选总控：开一个 = 开机秀，全灭 = 无秀，Lights off 按钮恢复纯按钮形态）——用户原话「lights on 开关甚至没有用了」。**r14 补笔（语义终态）**：①**Lights off 按钮删除**（模式开关的关闭方向改为真生效：熄灭已武装开关 = 解除武装 + 停一切含 live 场；互斥单选不变；无模式时摇动静默 = armed 守卫天然行为，用户原话「正常逻辑就是摇动了但没选模式所以不亮」）；②proxy **0008 = 400ms 时间投票门**（上游单采样即提交实锤 → Android 三件套补齐最后一块：新朝向须稳定 400ms 才发 D-Bus）→ 3.9-r6；摇阈三重收紧（Δ25 m/s² + 每命中绝对 |a|≥18 + 窗口 300ms）。**r15 补笔（用户实测「走路触发/摇动中屏幕还翻」）**：①摇阈狠化 = Δ40 m/s²(≈4g 摆幅) + 绝对 |a|≥30(≈3g) + 6 命中/700ms（走路步频是孤立 1-2g 短脉冲，凑不齐 6 发 3g+ 命中；狠摇 3-8g 畅通）；②proxy **0008 v2 = 1s 运动静默门**——实锤幅值门漏洞：摇晃中 |a| 反复穿越 1g，出界冻结挡不住「界内空档」的翻转 → 每个出界样本刷新 last_motion + 清候选，提交须「最后一次运动后静默 ≥1s 且候选稳 400ms」→ 3.9-r7（旋屏 = 动就不算，停稳再议）。**r16/r17 终局（铁案收网）**：①**升级不重启进程 = 三轮阈值/两轮旋屏全跑旧码的铁案**（PID 50537/934 自首启未动，apk policy 与 is-active 双双说谎；子包钉死依赖在主包升级时被孤儿卸载 = proxy unit 文件一度消失）→ 根修三连 = **双包 apk trigger**（meizu20-tools.trigger→try-restart ringlight-sensor / iio-sensor-proxy.trigger→try-restart proxy）+ **部署纪律**（proxy 主包必须三件子包齐装，单加主包 = 孤儿清除）+ **升级后指纹核验律**（ExecMainStartTimestamp > apk 安装时刻 + /proc/PID/exe md5 == 盘上文件，is-active/policy 不算数）——triggers 首役实弹验证 ✓（r17/r8 升级自动重启，PIDs 全新零手动）；②sensor **debug 插桩**（touch /var/lib/ringlight/sensor-debug → journal 1Hz 采样流 + HIT 明细 = 数据先行调参通道）；③**摇阈 -1/3**（Δ27/|a|20/×4，r15 的 40/30/6 用户判「力度过分」）；④**旋屏手感用户验收 ✓**（r7 四件套 + 重启后真跑）。
- **★下会话排面（2026-11-29 傍晚更新：GD2 前摄半收官 r160/v112/#161；下会话主件 = S3 5E9 辅助/景深（最后一颗）+ 前摄 GUI 颜色修复）**：
  - **S3 5E9（s5k5e9yx04）**：真值 = `0x559b@0x20` / 后置景深（stock 仅人像模式 START）/ csiphy1 DPHY 2-lane 876.8M / 2592×1944 / lane `0x10+0x85` / settle 4.8s。驱动未写；配方 = CAMERA-PORTING §3/§4 + s5k3p9sx/s5kgd2sp03 模板。
  - **头号坑 = stream-on 8-bit（11-29 GD2 同款）**：5E9 bin group[2] `0x0100←0x0001` **dataType=1**（8-bit）⇒ 必须 `CCI_REG8(0x0100)←0x01`；16-bit 写会复刻 GD2 零包墙（0x00 落 0x0100 / 0x01 落 0x0101）。group hold `0x0104` 同 8-bit。
  - **解码器先补 dataType**：`camx_regs_decode.py` 输出 `w[5]/w[6]`（1=8bit/2=16bit），`camx_vs_driver_diff.py` 加宽度对比；5E9 bin 全档用新解码器。
  - **CFA 用 R/G/B 三色目标四变体定谳**（不要按 bin/MTK 头猜；GD2 的 Gr 头就骗过人）。上机 = cam-shot 模板 csiphy1→csid0→rdi0；单发间隔 ≥10s。
  - **拼车（用户 11-29 拍板）**：前摄 GUI 颜色红→绿 = libcamera 0.8.0 RGGB/CSI2 路径（见现态；pmaports `temp/libcamera` 补丁）+ AWB/AE 调参（Flyme chromatix/tuned bin）同轮/随后。
  - 顺序：r160 前摄半收官（本会话 ✅）→ 5E9 驱动/DT/decode + libcamera RGGB 修复 → build r161 → 上机/CFA/前摄颜色 → 眼判。
- **▶ 旧下会话排面（历史档 2026-11-28；GD2 已收官，Flyme 答案键窗不再执行，留作方法学/tuning 参数取证参考）**：
**① 主件（下会话，用户已拍板 2026-11-29）= **Flyme 答案键窗**（用户回 Flyme 后叫人；窗内零刷写纯 adb/root）：**目标 = stock GD2 流中活体真值**（0x0114/0x0116 故障态/patch trigger 0x6010/窗口 0x6028-6F12 族在"能工作"态下的读数 = 照抄答案）+ **拼车 = 回程刷新 rootfs 验证**（Release r157+ 候选件：本地构建新 return image[现役钉 r159 期望 + device r90]，回程 flash-batch 全链验证 = 发布面判据推进）。**前置弹药（宿主，窗前完成）**：
  - **i2c-dev 桥件**：stock 内核 5.15.119 `CONFIG_I2C_CHARDEV 未设`（config.gz 实证 = flyme-forensics-20261128/forensics/misc/config.gz）→ 须对 stock 树编桥件；**vermagic 真值 = `5.15.119-g22235541249b-dirty SMP preempt mod_unload modversions aarch64`**（归档 camera.ko 实测）+ **CONFIG_MODVERSIONS=y = CRC 墙**（须 stock 同源码树 + config.gz 构建；stock 源树候选 = meizu-m2381 org kernel 仓[现 LFS 预编译态，源码可得性窗前核实]）。**一体化变体** = 单模块直接吃 GD2 寄存器族 dump 到 dmesg（免静态 i2ctransfer）。**备选通道（桥件撞 CRC 墙时）**= ①stock KMD CAM_DBG mask 放大（只有写序列，可答"stock 对 binned 主档是否发 patch/trigger"）②camx debugfs 错误路径 dump（127 判词：错误触发型，可试停流中止触发）。
  - **窗内脚本骨架已落**：`tools/flyme-forensics/13-gd2-answerkey.sh`（桥件健康检查 + 总线扫描 + 寄存器族 6 轮采样 + 待机对照；用法见脚本头注）。
  - **窗内操作**：用户开 stock 相机切前摄（START_DEV s5kgd2sp03）→ 跑 13 脚本采样流中态 → 关相机跑 idle 对照 → 顺手收集；**零刷写红线照旧**（Flyme 窗纪律 = 129/134 轮在案）。
  - **回程**：flash-batch 新 rootfs（先本地构建）+ apk 腿现役钉 → reboot 全验 = **新 rootfs 端到端验证 + Release 候选就绪**。
  - **备选保险**（窗前置源码撞墙时降级）：窗内只走备选通道（CAM_DBG 写序列 + 错误路径 dump），答案键降半但零成本。
  - 历史：~~T-A 带表差分~~ ✅ 翻案（带表仅 CPHY；DPHY 真差异 = CTRL7 0x7A + 0x1000=0x02 + 0x1084/8C，r158/#159 落硅全确认 + 3P9 回归满帧）｜~~T-B CSID 全写集~~ ✅（DPHY 功能面零缺口；MISR bit6 无条件化）｜~~AON mux 假说~~ ✅ 死码排除｜deskew ✅ bin 实证死刑｜残墙定谳 = 传感器 FW 主动泊车（0x0114 T+4s 在位 → T+6s 被 FW 擦除；Exp-A 流中重写无效）；GD2 主线驱动零先例（我方 = 唯一）；方法论照 CAMERA-PORTING.md §3 指纹决策树 + §4 配方。**已达成铺垫**（GN5 战役 ✅：ACK→出帧→GUI→眼判全通，残两面 AF/AWB 挂候补点名制；顺手余件 = 寄存器落硅确认[勿跑 regconf.sh——已证杀手] + 20MP/8K 档菜单扩展）：
- **破案**：靶 A `de_scramble` = stock 全树零写**排除**；靶 B/C 无需联网——真缺件 = **CSID `PHY_TYPE` 位**（stock 0x200 bit24 + 0x204 bit6 MISR_EN，主线 gen3 从不写；现机 r156 流窗读回 0x200=0x00402102 坐实 bit24 未置）；CSIPHY 表/序/时钟集复核零差异
- **已落**：fork `3b860f14a869`（camss-csid-gen3 C-PHY 分支[ lane_cnt==3 ]写 bit24 + bit6，DPHY 零改动；+ s5kgn5sp power_off vdda2 关断）
- **步骤**：`build-kernel.sh --bump`（r157，勿手改 pkgrel）→ 等 kernel 单元真完 → `build-esp.sh`（v109）→ verify → 双腿上机（apk + ESP，DTS 未变 Mu 免）→ 读回对拍 → **流窗读回**（`systemd-run /bin/sh /root/sweep/base.sh`，预期 0x200=0x01402102 / 0x204=0x41）→ **判据 = `0x240 total_pkts` 递增 = 包到 CSID** → cam-shot-rear 出帧 + 3P9 回归
- **仍零则按序**：①trio status 翻转实验（流中 i2c 直写 0x0100←0x0000 / ←0x0103，看 0x0c↔0x8/0x0 是否随传感器流开关翻转 = 判 trio 是否真见 HS）②T0 两段流（`power/control=on` 持电 → 二发 = sensor 先于 csiphy 的 stock 序）③T1 PLL 块流中读回（0x0304/06/0e/10/12；**`i2ctransfer -f` 必加**）
- 详录 = experiment-log（一百三十七）
**② 插空零构建实验**（调研无果时打）：T0 keep_power 两段流（传感器上电时序，stock 传感器早 csiphy ~350ms 是最后一个未复刻差异）｜T1 GN5 PLL 块流中读回｜T2 FW patch 写达性回读
**③ 候补点名池**：**★7.4 rebase（用户 11-30 拍板入待办）= 上游 7.4 合入后把 fork 基线从 v7.3+166 提到 7.4，一并带入 `scsi: ufs: ufs-qcom: Enable only lane clocks in lane clock APIs`（UFS lane-clk 引用泄漏修复，patchwork Accepted 2026-09-09；勿本地 backport）；判据 = 灭屏稳态 UFS 那组计数停 0/0 + 功耗 A/B**｜device r91（megapixels conf/Padding 余项）｜**内核 r159 拼车 config 清单 ✅ 已落笔 pmaports `8c7d0d4`（OTG 收官轮 11-29 用户拍板；下次 --bump 自动带上）**= EXFAT_FS + NLS_UTF8/CP936[中文文件名] + ISO9660+Joliet/ZISOFS + NTFS3 全家(POSIX ACL+LZX/Xpress) + USB_UAS + RNDIS_HOST + CH341/FTDI + RTL8152 + UDF + XFS；SND_USB_AUDIO 查实已在位[USB 声卡免加]｜**meizu20-tools 功能池（11-29 用户令入计划）**：~~Ⓐ本机 IP 详情页~~ ✅（0.2.0-r44：Network 页 = wlan0/usb0/qmapmux 的 IP/掩码/IPv6/MAC/状态 + 默认路由/DNS，2s 轮询；`ip -o` 文本解析 + `--dump-net` 诊断口）Ⓑ功耗控制页 **⏸待定**（11-29 用户定「不一定做，比较复杂」——要动先过用户拍板；功耗测量本身 = 独立轮）｜D. Release 筹备（叙事已厚：花屏根治+蜂窝全自动+深睡 0.58W+相机 GUI+GN5 ACK+Tools r17（骰子/摇动联动）+flashlight——时机用户拍板）｜~~GD2 复燃~~ ✅（11-29 前摄出帧+CFA/流宽定谳）｜**AE/AWB/soft ISP 调参**（过曝/欠曝 + 寡淡；s5kgn5sp+s5k3p9sx 两份 yaml；11-29 用户拍板以后做；参数源 = Flyme stock chromatix/tuned bin——vendor-root 已有 tuned bin，134 取证归档 style.pcg2/camxoverridesettings）｜~~Kirigami 内嵌~~ ✅ r7｜hrtimer PWM｜of_node_put 泄漏
（Flyme 窗用途更新 11-29：GD2 活体 dump 已不需要——前摄已出帧 + CFA/流宽定谳；窗改作 **tuning 参数取证**（stock chromatix/tuned bin）与 stock 对照）**候补点名池**：ⓕ 内核态 hrtimer PWM（真丝滑域）/ ~~plasma 内嵌 Kirigami 美化~~ ✅ r7 / C. accel claim 小案 / leds-sy7808 of_node_put 泄漏修复（驱动 bug 候补）/ D. Release 时机（叙事候选 = GN5 ACK + 相机 GUI + 深睡 0.58W + 蜂窝全自动 + Meizu20-Tools）/ **ⓗ IR 遥控驱动（11-29 用户定：Flipper 化整线放弃[见已关闭节]，仅留 IR 入待办）**：本机实测有 IR 硬件（用户确认）+ stock FDT 节点坐实 = `pwm-ir-tx`[IR 管走 PWM 驱动] → 主线同名驱动现成 pwm-ir-tx.c + qcom-lpg PWM + LIRC → ir-ctl/IRDB 发码；移植 = stock DT 节点平移 + 内核 config 拼车（IR_CORE/LIRC/PWM_IR_TX/PWM_QCOM_LPG）→ /dev/lirc0；小件，可拼车下次设备窗；服务域 = TV/空调/红外家电。
- **▶ 文档蒸馏轮（2026-11-29 用户拍板入待办；触发条件 = 蜂窝/ADSP 线复燃前或点名）**：盘点全部设备/子系统家族，按四条判据（多轮战役收敛 + 真值稳定 + 未来复用 + 排障决策树）逐个立档成 METHOD 级活档（样例 = CAMERA-PORTING.md：共享章节 + 每设备速查卡）。**候选盘点清单**（判据合格的优先）：①蜂窝 CELLULAR-METHOD（最大缺口：十几轮稳定真值散在 AGENTS 队列节/记忆/三张归档卡——QMI 坑册/keeper 配方/单 call 域/dns-search 过门/NM 标准形态）②ADSP 家族 HEXAGON-METHOD（hexagonrpcd temp.json 判负案/传感器用户态 fastrpc PD/dsp-mount/ADSP boot+75s 音频就绪窗）③WiFi（5G 扫描修复 + WoWLAN 链）④GPU kgsl（busy 会计/钳零件/IFPC 恒零判词）⑤闪光灯-LED 系（sy7808 驱动语义翻案史/灯位图/tools 状态灯）。**判据不合格暂不立**：NFC（单轮定谳太薄）/GNSS（判负挂起）/通话音频（IMS 阻塞）/充电（TD-13 在册）。已有档不动：PANEL/AUDIO/SUSPEND/CAMERA×2/BOOT-CHAIN/XBL/TECH-DEBT。

- **上轮排面存档（2026-11-25 更新：①已收官）**：
  **~~①电池遥测单位 bug 修（r132）~~ ✅ 11-25 收官**（#133 上机修复实证 +
  upower 复活；阈值写读仍 0 = firmware 域独立案改判候补；功耗首测取消
  [用户口径：花屏修复后功耗明显下降]）；**同轮加做（用户插卡+无人值守授权）：
  蜂窝 UI 开关 + 上游回归 = P2 全通**（NM 拨号全链真通：bearer→qmapmux0.0
  IP→表 1430→ping/HTTP；r78 qrtr0 managed + profile 入包；r79 mm-dial BP 修；
  **★单 call 域定谳 = NM×mm-dial 互斥**；标准化路线 P3[退役 mm-dial/keeper
  数据面看门]→P4[profile autoconnect=true] 等下个有卡窗，执行卡
  battery-cellular-ui-card-20261125 有全档）。
  **②S3 5E9 前摄**（配方同 S2）｜**③camss→RPMH 死锁**（GUI 相机唯一拦路虎，设备窗）
  ｜**④干净机首航**（Phase-2 最后判据，零设备风险）｜**~~⑤NM 标准化 P3-P4~~
  ✅ 11-25 晚收官**（P3 = r80+r81：数据面交还 NM 标准形态[autoconnect=true +
  mm-dial boot 退役 + cell-mm-rescue 补 boot 救援隐性依赖]；failover/DNS 实验
  全有答案[路由晋升主表原生可用 / FallbackDNS 兜底]；reboot 全验通过；P4 无余项
  ——上游形态已完全就位，余 = carrier DNS 不落 resolved 已接受[NM upstream 面]）。
  carrier DNS push 缺口已折中落地（r82：resolved FallbackDNS = 移动 carrier DNS+AliDNS，11-26 断 WiFi 实弹验证）；根治候补 = NM upstream 查 Generic device push 路径。
- **队列**：①**花屏科学解 ✅ 达成验收属实收官**（PANEL §6 条 11.7-8）；
  ~~残面挂起 = S2IDLE 深睡线~~ **✅ 11-27 一百二十六主件收官**（解锁+0.58W+7/7；
  残面收窄 = TD-8 拔线雷候补 + deep 档另案，见下会话排面节）；
  ②**蜂窝线 ✅ 八连收官（11-19~20，短信破墙轮 = 用户点名复燃后收官）：
  registered（一百零一）→ DPM 根治（一百零二）→ 数据面全通+托盘（一百零三）→
  双卡自动化：插卡即用全自动链+切换实证+keeper 自愈+rmnet0 持久化（一百零四）→
  **NM/MM 整合轮判负（一百零五）= 103 红线三死路实验级钉死**（MM bearer dial =
  IPA fatal 炸弹 kernel 实锤 / NM×qrtr0 link-not-init / NM enable = 循环加速器；
  Mobile Data 开关灰 = 结构性常态）→ **★短信破墙轮 ✅（一百零六·丙，11-20）=
  MT/MO 双向往返全通（移动卡）**：MT = WMS→MM→SpaceBar 全链（用户实发 "test"
  DB 实录）+ MO = MM send 成功 SMSC 零障碍；**104 三墙改写** = transport/SMSC
  两假墙（当时注册态波动语境）+ 广电 = 结构性不通（SA-only 网短信唯一路 = IMS，
  未授权拒 38；复燃 = 用户向运营商开通 VoLTE，非技术债）。线上成果 = registered
  5gnr + 数据面全自动 + 双卡切换 + keeper 自愈 + 官方核查（一加6 三项全 P/无
  DSDS 承诺）+ **短信收发（移动卡）**。
  **残面全部挂候补（用户拍板「以后做」）**：①NM/MM 整合复燃（upstream MM 修复
  或 plasma-nm 直连 MM）②真 DSDS（同 upstream 前提）③~~短信~~ ✅ 已破（移动
  卡双向往返；广电卡待 VoLTE 开通）④B 件 NAS 偏好持久化 ⑤D3 init 崩根治
  ⑥通话音频（大后期；前置 IMS attach = 运营商订阅面钉死，广电真卡拒 38 复现）。
  **设备包化四件 ✅ + 链腿包化 ✅（11-19 深夜两轮，见⑤）**；
  ③**Plasma Mobile 出件+上机+蜂窝用户态回归 ✅ 全链收官（同日；A 6.8.3-r0 出件 +
  B 用户自刷查收全绿 + C ✅ 本轮 = 卡 docs/plasma-mobile-cellular-card-20261119
  全项达成 → ✅ 已归档 docs/archive/）**（在机 = #96 + v75 + mu-r91 +
  plasma-mobile 6.8.3-r0 rootfs；⚠plasma rootfs 坑两连 = meizu-dsp-mount boot
  早期时序雷[restart 即愈，候补加重试] + iio 零节点[TECH-DEBT 候补 6 维持]；
  蜂窝资产 = tools/cellular/ 收编 + d1_dataup.sh 配方 + EFS 快照三份全等）；
  ④推送窗口 ✅ 已清（**11-20 再清零：nura 四笔[af01686..10b8c88] + pmaports 两笔[4dca91f/d0ef5ee = r64+r65]全推**；11-19 深夜曾清[nura 六笔+pmaports r95 bump，dc38852/4789107]；⚠SSH 22 断坑=https 通道走通；pmos_linux 永久私有无远端不推；**sfos = 独立项目本仓无远端不建不推（用户拍板 11-20，勿再提）**）。
  ⑤**本轮（11-19 深夜两连）+ 下会话排面**：设备包化四件 ✅（**r64**，pmaports
  `4dca91f`/apk `11f96db7`，九件仓↔机对拍后入库，preset +2）→ **链腿包化 ✅
  （r65，apk `8e63856e`，十三腿[rmtfs 三件/uim-selection 两件/MM 三件+base-ui 两件/
  soc-qcom-modem-systemd/tqftpserv/qrtr]进 depends = 新 rootfs 开箱插卡即用全自动；
  在机 #96 双轮 apk 腿升级+冒烟全绿[failed 0/keeper/dataup/pas/rmtfs/MM 全 active/
  registered 保持]，在机手工腿幂等零变化）**。**GNSS 取证轮 ✅（11-20 一百零七：
  fw 补料路判负[发料面=stock 全量清白 + LOC 启动零讨料] + PDS 闸门改判 modem
  内部 EFS/NV 记录域，AP 用户态无旋钮；TFTP 根结构性坑修讫[手工根会失，机上已
  重建正确形态 image→meizu 目录，包化 tmpfiles 挂候补小件]；复燃路改写 = stock
  对照/Flyme 窗取证真料/upstream PDS 语义，全大后期档；战报 = experiment-log
  一百零七）**。**▶ 相机驱动轮·第一段 ✅（11-20，一百零八；用户点名「能驱动多少
  就算多少」+ 自刷授权豁免执行）：camx sensormodule .bin 格式全破解
  （40B 记录+子链下标寻值；解码器 = meizu20-m1/vendor-dig/camx_regs_decode.py，
  四星全组 0 未解）→ **s5k3p9sx.c 自写上机（首 ACK 0x3109 命中）**+ RDI 管线
  全链 fmt 配置通 + **传感器健康在流实证**（流中 i2c 回读 0x0100=0x0103）；
  残墙 = MIPI 零包（csiphy settle 未校准，扫频网格已备：驱动 12 档可写
  link-freq 200M-950M）；**新雷三件** = hub_3 竞态两连 boot（手踢
  `echo 98c000.i2c > /sys/bus/platform/drivers/geni_i2c/bind`，挡相机）/
  camss 流挂 D 态（load 34，sysrq-b 才救回，**流进程禁 kill**）/ probe 期
  mclk WARN 杂音；在机 = boot_b mu-r97 + recovery_a v76（r97 vmlinuz）+
  r99 apk = **#98 + 模块 r99 混态（无害）**；fork 四连 commit
  ca1c283b/c65d4a6/da5af35/3bc4f16 + pmaports 65c41f6/1c0bb77；详录 =
  experiment-log（一百零八）。**▶ 多档刷新率轮 + boot 事故轮 ✅（11-20 一百零九，
  用户插队点名）：四档 60/90/120/144 上机全验证（kwin 全暴露+真掉电重建 dsi_err 零
  新增；0x91 座档四档全等 60Hz 族+bit7 = 座档不跟命令档[H2 扩展]，多档现阶段 =
  DPU pacing 面切换，真玻璃率待眼判/仪器判）；中途引爆 boot 服务面事故 = r66 无限
  重试 drop-in × oneshot 硬依赖 = multi-user 永久 waiting 全服务面瘫（触控失效/
  sensor 刷屏/audio failed/devshell 死，boot-3/4 两度复现；**相机轮与多档内核改动
  因果清白**——boot-1 r100 无 r66 零事故）→ 用户点名照官方做 = FP5/FP6 depends
  实测零 uim-selection → **r67 摘 uim-selection 两件** + r64 影子层清算（/etc 手工
  unit + /usr/local/bin 遮蔽全清）+ sensorspd 双实例冲突 mask（正主 = udev 触发的
  meizu-sensorspd 完整配方）→ 终验全绿（boot 完整/failed 0/触控/电池 100%/传感器
  accel=true/audio/四档/广电 slot1 registered + 数据面 PASS）。坑册五连 = ①oneshot+
  无限 StartLimit+硬依赖 = boot 死锁 ②/etc 与 /usr/local/bin = 包化影子层，收编必清
  ③`.requires/` 链接不吃 drop-in 空赋值重置 ④打包前查旧手工件在跑（单例资源）
  ⑤qmicli 单横线吃 stderr = devsh 假空输出。候补小件 = ~~解封尾段×rmtfs 时序竞态~~ ✅ r69 官方化结构性消灭 + temp.json 刷屏
  改判挂候补[hexagonrpcd 语义取证；tmpfiles 形态保留未根治] + reboot 挂死干净态观察。
  详录 = experiment-log（一百零九）。**▶ r69/r70 官方化轮 + 数据面取证轮 ✅（11-20
  一百一十，本轮收官）**：r69 = 摘 PAS/MSS blacklist + meizu-pas 退役 + keeper 解封段撤
  + dataup ExecStartPre 移入本体 + tmpfiles 三件（TFTP 根/retire-pas/tempjson）+
  touch-load +98c000（hub_3 自动踢）→ **boot 时序全绿**（内核三件自起/rmtfs 稳/multi-user
  4.3s/graphical ~27s/failed 0/ordering cycle 0）；**数据面撞 IPA init 握手死窗**（modem
  内核期早启 → modem 侧 IPA assert crash + AP 侧 -110 永不重试 → rmnet_ipa0 永不建；
  5 boot 实证；恢复通道全试死[ipa 重载/sysfs stop+crash 注入双拒/DMS]）→ r101 内核 =
  pas 驱动 DT 开关 qcom,autostart-off（fork 12dcde3033c8）+ keeper 延时 start ~boot+35s
  （103 时序复刻）仍败 = **挂候补 TD-11 内核域专项**（ipa init retry / modem 固件域取证 /
  105 fatal 炸弹语境考古[109 终验 PASS 高度存疑 = dataup 旧判据 WiFi 共存语境假绿，
  r70 已 -I 硬判诚实化 + bounce 重铺路由 + addr flush]）；短信/注册面/双卡切换不受影响
  （QMI 域全通）。详录 = experiment-log（一百一十）。
  **▶ 广角做实轮 ✅（11-20 晚，一百一十二；用户改序拍板「先解决广角，其他摄有问题才有参照」）**：
  **bytesperline 案子闭环 = 内核零 gap**（机上实报 bpl=5808/sizeimage=20258304 与 HW
  stride 自洽[camss-vfe.c vfe_bpl_align_rdi 8550=16→roundup(5800,16)；vfe_wm_start HW
  stride 寄存器 = bytesperline 本身]；一百一十一·补「V4L2 报 5800」=未实测假设，唯一
  错件 = 解码器 5800 连续解包）→ decode-raw10.py stride 感知修正 + 行尾 8B 定谳（亮场
  取证 = 异族 pad 渣无信息量）+ **cam-shot.sh 参照件**（机上 /root/bin + 仓内 tools/
  camera；动态发现+幂等链路+时间戳输出；boot 后 ~2.5min 可拍）→ 红盒场景实证（盒面
  文字/徽标可辨；默认曝/长曝/开关灯四态全绿，单发 5/5 rc=0 满帧）。**新雷挂候补 = 长
  曝连拍后立即重发 → csiphy 上电 async_synchronize_full_domain D 态死锁**（无超时；
  救砖 = setsid 脱会话 sysrq-b；reboot -f 后台进程会被 devsh 会话关闭连带杀；纪律 =
  单发间隔 ≥10s，cam-shot 注记）。pm8008i 竞态本 boot 复现实锤（cell2 NO-DRIVER，广角
  pm8008j 不受影响）→ r72 随 GD2 轮修。**零源码/包变更，钉子不变 = #105 + v82 +
  mu-r102**。详录 = experiment-log（一百一十二）。
  **▶ 一百一十三→一百一十四（11-21）GD2 轮两连 ✅**：一百一十三 = GD2 真值全闭合
  + 首试 ACK 0x842 命中（cci1-m1 = AON CCI gpio208/209，bin 差分三源互证），残墙
  STREAMON -32 挂起；一百一十四（本会话）= **-32 全案破**（四层：video_check_format
  静默 -EPIPE + 脚本 $Wx$H 展开吃宽 + read-back 锚错实体 + pgAA 小写 g——内核/boot
  链全洗清；cam-shot 双脚本 fmt 自适应化）+ 设备混态定谳（上会话 r104 恢复 = 只换盘
  未重载）+ **GD2 链上机全绿**（mu-r112 + v85 读回双对 + r116 模块；3-0010 ACK +
  csiphy4 ENABLED + failed 0）+ **GD2 残墙定谳 = MIPI 零包**（s_stream 全通插桩零
  触发 + 传感器在流 0x0100=0x0001 + MCLK4/引脚/rails 全绿 + csid0 IRQ delta 仅 +1
  vs 应~1200 SOF → 断层 = 传感器 TX↔csiphy4 lane 层；3P9 同 boot 同下游满帧 = 管线
  无罪；新雷 = s5kgd2sp03 int64 pixel_rate WARN[r117 顺手修]）。
  **▶ 一百一十七（11-21）sensor lib REA 轮 + 双实验判负 + camx 核心取证管线 ✅（本轮）**：
  ①REA 全函数反编译 com.qti.sensor.s5kgd2sp03.so（80 函数）→ **架构改判 = lib 是
  纯曝光计算插件（仅 GetSensorLibraryAPIs/CalculateExposure/FillExposureSettings），
  无寄存器序列——stream-on 真序列真出处 = camx 核心**；rodata 真差异 = 身份串
  "exynos9810"。②bin g3-g9 全解析（slot 不变式手工追值，unresolved 625 全消）：
  g3=startStream/g4=stopStream/**g5/g6=组保持 On/Off 0x0104←1/0**/g7=initSettings
  1264/**g8=testPatternData 走 FIFO 窗协议**/g9=vendorID。③Volla 工作栈全链取证
  （adaptor 三件拉仓）= patch→模式表直写（无组保持！）→AE 组保持→**set_dummy
  gph{VTS}**→stream-on；⚠Volla = **GD2SP 异件近亲**（wake 参数全异不可平移）。
  ④**r119 组保持{VTS} 判负**（rc137 bytes0，MIPI 域读回仍 0）+ **r120 流后补写判负**
  （T+5ms 写落过渡窗被擦[过渡 >5ms 新画像]，T+22s 读回仍 0，驱动零错误）→
  **写法/时序两轴已排除，缺口 = FW 过渡时 FW 内部态的正确性**。⑤**camx 核心取证
  新基建**：super.img lp metadata 手工解析（v10.2 三元组描述符）→ vendor_a EROFS
  （fsck.erofs --extract）→ **camera.qcom.so 26.7MB** 到手（scratch-super-vendor/）；
  capstone 锚点定位 StreamOn 四函数（0x11fe260 12.6KB 292calls/0x12013e0/0x122df70/
  0x1255cf0）+ regSetting 解析器簇 0x168b580-0x169d46c（★坑 = ADRP 立即数两段
  immhi@5-23+immlo@29-30，漏 immlo 全空报；日志宏死串要找 bin 解析活串）；Ghidra
  headless 直跑配方落地（Ghidra 12 = ghidra.Ghidra 启动器 + GhidraClassLoader + 全
  jar classpath + Java postScript；REA 26MB 撞 startup deadline）。**全量分析跑中，
  ROI 反编译落 scratch-super-vendor/dec-camx/roi_*.c**。
  **▶ 一百一十八（11-21）网上资料调研轮 + camx 源码到手 + 排除法六连矩阵 ✅（本轮）**：
  ①**camx 全源码树到手 = 头号收获**（`comprehensive9/vendor_qcom_proprietary`
  GitHub 分支 11se；sparse clone 拉 camx/chi-cdk）+ KMD（marble techpack/camera）
  ——**编排真值源码级钉死：Init+Res 在 CONFIG_DEV 执行，STREAMON/STREAMOFF 包
  KMD 只缓存（i2c_data.streamon_settings），0x0100=1 真写只在 CAM_START_DEV =
  秒级 settle 架构**；apply_settings(STREAMON) = 纯缓存寄存器写零魔法；组保持
  0x0104 只在曝光路径不在 stream-on 编排（r119 无对应物实证）；**117 ROI 反编译
  接力作废（源码即答案键；roi_11fe260 = IPE upscaler 假阳性锚实锤）**。②JD1 同族
  驱动源 s5kjd1sp_xr_sensor.cpp（277 行）= 纯曝光插件同构 → 117 架构改判源码级
  独立确认；GD2 bin res 组零 delayUs（全 bin 仅 init 5ms/11ms 两条）。③**r121
  settle-gap 判负**（settle 1s → FW 过渡后**异步**重建 MIPI 域[0x0116←0x1002 =
  0x0110 值错位一格指纹]；8s → 寄存器 T+55s 完好驻留；**两态均零包** = 时序非
  TX 门）。④**r122 patch 挪位事故 void**（patch 尾页 0x2001 → stream-on 0x0100
  错 bank；★坑册 = res 组自洽页选但组间共享页态，插序列必审尾页）→ r125 正位
  复归。⑤**排除法六连矩阵全负**（patch 全量/once/无 × 触发器发/跳 × no_boot g7
  全跳 = TX 恒零；g7 内容非 TX 门；轨电压流中实测全绿；「csid0=911 洪流」=
  **3P9 计数器跨相机累计误读**[csid0 行跨相机共享，GD2 从未发过任何包]）。
  ⑥**新基建（r123-r125）**：dbg_state（enable 内 regmap 快照 +5ms/+2s；⚠CCI
  地址必过 CCI_REG16 宏 = 位宽编码，裸地址 = -EINVAL）+ patch_limit（patch 截写
  二分）+ no_boot/no_patch/patch_once/settle_ms 模块参数族（全 0644）。
  **▶ 一百二十（11-22）WiFi 无网络修复轮 ✅ + TD-11 全案收官 ✅（shum-elli 下游
  仓分析轮 + 用户插卡终验）**：彼仓三段式修复分析毕 = modem_pr 158 件
  （我方 fw r4 同源）/ **IPA IMEM 恒等映射 = TD-11 真凶**（stock
  qcom,additional-mapping <0x146a8000 0x146a8000 0x2000> 主线化）/ MM 官方拨号
  编排。**WiFi 黑洞双凶定谳修复**：①死路由残留（数据面静默死[TX 108/RX 0 无
  fatal]后 metric 50 残留压过 wlan0 600；删路由 = WiFi 当场复活）→ r73/r74 =
  WiFi 优先路由[蜂窝 metric 700] + keeper 数据面看门（两连败撤路实证工作）+
  dial 硬败不走缓存；②TD-11 = r131 DTS 恒等映射（fork cf99fc7ad737）三腿上机
  readback 双对 ✓ + **reserved_regions 实锤 direct**。**终验（插卡后）= 数据面
  真通长稳**：手工 DPM+WDS 链判负退役（dial 通 bounce 一发 RX 秒死两 boot 复现
  = 手工 DPM modem 侧通道语义缺）；**MM 拨号形态 = 正解**（MM failed sim-missing
  死锁 → restart MM 重扫 → simple-connect apn=cbnet → MM 自建
  qmapmux0.0@rmnet_ipa0 → 手工铺 bearer IP/route → **-I qmapmux0.0 硬判 12/12
  全 PASS + RX 单调涨**）；**一百零五「MM dial = IPA fatal」判词作废**（缺映射
  时代测的）。支线 = ipa.ko netdev 仅 modem starting 事件注册（重载无法重建）。
  紧后 = r75 自动化固化（NM×qmapmux 不认 + mm-dial oneshot + keeper 看门适配）。
  坑册五连 = ip route scope link 夹中间 grep 勿相邻 / dataup PASS ≠ 长活 /
  Type=simple exit 1 也显示 Deactivated successfully / dd 读 by-name 空 sha =
  路径不存在 / **无 -I ping 假绿再实证（qmapmux_rx=0 假 PASS 3 分钟自查纠正）**。
  详录 = experiment-log（一百二十 + 终验节）。
  **▶ 下会话排面（用户 11-22 拍板「安排下个会话做这四个」= 新 Release 前置四件，
  做完发新 Release）**：
  **A. r75 数据面自动化固化**（blocker 级）= cell-dataup 退役 + mm-dial oneshot
  （MM restart 重扫 + `simple-connect apn=cbnet` + qmapmux0.0 bearer IP/route
  metric 700 铺设；配方 = 一百二十终验全通链）+ keeper 看门适配 qmapmux 路由
  形态（grep rmnet0 → qmapmux0.0）+ dial 硬败不走缓存保留；NM×qmapmux 集成
  （NM 不认 qmapmux0.0）挂候补不挡发布。
  **B. plasma-camera ANALOGUE_GAIN 补件**（快赢）= 驱动补 libcamera 强制 ctrl
  （ANALOGUE_GAIN 缺失[HBLANK 只读] = simple pipeline 建不了 CameraSensor，
  11-21 探针真因在案）→ 3P9 进 GUI。
  **C. 完整回归一轮**（设备日级清单）= 音频/触控/睡眠 rtcwake/GPU 钳零件/传感器/
  多档刷新率/S2 实验系 DTS 残留确认（r131 累 40 轮次，本轮只验了蜂窝/WiFi/boot）。
  **D. fw r4 随新 Release 出**（发布面 tarball 仍 r3；r4 = modem_pr 158 件已上机
  全绿未发布）→ 四件齐 = 发布新 Release（Release 件制照 PIPELINE；CI rootfs =
  r131 apk 底；大件上传验收 = gzip -t + 字节数对拍在册律）。
  发布判据 = A-D 全绿后新 Release 上线（叙事 = 花屏根治 + 蜂窝数据全自动 + 相机
  GUI 可用）。
  **待办池（点名制，排面外照旧挂候补）**：~~ⓐ双击亮屏~~ **✅ 11-27 用户实测收官**
  （plasma 原生双击亮屏开关找到且灭屏双击点亮实测有效 →「DE 无关层小守护」架构
  判词作废 = 无需开发；早期「音量+ 不解灭屏」测试 = 方法面误判，真开关一直在
  plasma 设置；机制落点[开关配置键/内核手势链]下会话顺手补录；深睡态手势 wake
  若有缺口再翻；Flyme 取证 0x270 全链配方留档备查）ⓑ抬起亮屏
  （SSC 私有传感器 com.meizu.sensor.raise type 65539，查 ADSP 传感器表即知有无；同ⓐ
  受 Plasma 半边同款问题约束）ⓒhaptics RAM 映射升级（Flyme 11/13/3 + 增益 0x39/0x80 平移 aw8697.c）；④S2 环闪阳极谜
  （复燃 = stock 画像 REA/硬件探针，dbg_dump 在机默认关）⑤GD2（复燃 = 文档级
  资料/新参照）⑥S3 5E9（配方 = S2 同款，价值有限不急）。
  备件照旧 = stock AON 考古 → 扫频网格 → 顺手件包。
  广角（3P9）参照件 rc=0 满帧恒真。
  ~~数据面 IPA 内核域专项（TD-11）~~ ✅ 全案收官（11-22 一百二十：r131 IMEM
  映射 + MM 拨号形态真通；ipa init retry 修法序作废——真凶 = DT 缺映射非时序）。
  候选池余项照旧 = 干净机首航（Phase-2 判据）/
  S2IDLE 深睡线复燃（之后，需设备窗+用户在场）/ NFC/通话音频（点名制）/
  tempjson hexagonrpcd 语义取证（小件）；蜂窝残面 = 短信 ✅ 移动卡已破（广电卡 =
  运营商 IMS 未授权面）+ 数据面 ✅ 通（自动化 = 排面 A），余全挂起（复燃条件在册）。
  **设备当前态 = 移动卡 slot 1 在网 + 数据面 = **NM 标准形态**（11-25 晚 P3
  收官：boot→cell-mm-rescue→MM→NM autoconnect 全自动，mm-dial 已退役在册，
  profile autoconnect=true；WiFi 掉线 failover 原生可用）；WiFi 日用正常；keeper
  active-slot = 1；在机 = **#133 + v91 + mu-r131 + r83 + hexagonrpcd r8**
  + plasma rootfs；failed = 0[modem-gnss 本 boot 未触发]）。
  **SFOS 线 = 独立新仓 `~/work/sfos-meizu-m2381`（11-19 立骨架未开发，遇话题指路
  不接手；复燃入口 = 其 docs/SPIKE-PLAN.md 阶段 0[ofono×QRTR 零刷写探针]）**。
  **蜂窝用户面探针轮 ✅（同日深夜，四域一窗快扫；战报 = experiment-log 一百零六·乙）**：
  短信 transport **协议层健康**（get-protocol 0,0；104 的 not-ready 未复现）→
  **当晚升级为破墙轮（见②，一百零六·丙）**；**IMS 真卡复现拒 38 = 运营商订阅面钉死**（通话线前置卡运营商，
  非本机可修）；**GNSS = LOC 引擎启动固件侧 GeneralError 46**（服务活/读配全通，
  ~~疑 PDS/GNSS mcfg 缺料~~ → **11-20 一百零七改判：闸门 = modem 内部 PDS 态
  （EFS NV/记录域），fw 补料路判负**[发料面 = stock 全量清白 + 引擎启动零讨料；
  rf_static_521 404 = stock 本无此文件非漏发]；gnss-share 0.8.2 已装机 active，
  正路 = mm 后端，复燃 = stock 对照/Flyme 窗取证/upstream PDS 语义，大后期档）；
  **ofono 2.19 零枚举本机 modem**（SFOS 三门之 2 首查负，
  需适配工程）。现场恢复全绿。
  （✅离线轮 11-06 收官：B1 `script/devselfcheck.sh` + B3 FLASHING 第一小时清单落地；
  B2 容器首航用户砍单——setup.sh 两缺口已修[9472de7]；主件 B 未跑[设备在 iOS 链]；
  卡归档 docs/archive/）
- **开工惯例**：设备现态探测先行（devsh 连通 / uname / wowlan / cpuidle / failed
  计数）。**stable 检查已取消（2026-11-21 用户拍板：不用每轮查，需要 rebase 用户
  点名）**；历史底档 = 7.3.2~7.3.5 已出但 printk/ath12k/msm 三域零交集不跟进。
  ⚠若复活 S2IDLE E 长跑（挂起线）：设备探测降级为只读轮间观测窗
  （睡中拔线/电源键 = 污染轮次，拔线还有复位雷）。
- **已关闭（勿重做/勿再提）**：rc7 演练、路线 D、NCM 漂移修、ath12k B 路（挂起
  待点名）、stock 唤醒 DCS 抓取（窗口已关）、上游化（10-14 用户终判 fork=终态）、
  DP 外接（⛔硬件断）、GPT 外脑通道（花屏自研攻坚）、**Flipper 化/黑客工具箱线
  （11-29 用户终判放弃：目标门闸需 433MHz sub-GHz，本体 BOM 四射频/FDT grep 实证
  均无此域，无尾巴不想买 = 无意义；仅 IR 驱动留待办ⓗ）**。

## 工作流卡

### 构建轮（标准循环，每次发布轮走一遍）

1. 改源码 → **去三棵树里改**（本仓不放源码；本仓 commit 不含源码变更）；
2. `script/build-kernel.sh --bump`（源码变了必 bump；device/fw 用 build-device.sh；
   DTS 变了才 `build-mu.sh`——FdtBlob 必须从**同一个 apk** 抽）；
3. `script/verify.sh` **全绿才算数**（dtb↔FdtBlob 同源 / 扫残留 / zram.ko / ESP↔apk）；
4. 定版三写：`config.sh` REL_* + `MANIFEST.md` 现役表 + （收官时）pmos_linux
   AGENTS 一句话；
5. 提交：三仓各自随改随提交 + 本仓 commit 记定版。

### 刷写轮

- 升级 = `script/upgrade.sh`（apk 腿 + ESP 腿原地升级 + 双验收；见 UPGRADE.md）；
  首刷 = `script/flash-batch.sh --i-am-present` → `script/readback.sh` 对 sha →
  FLASHING.md §5 首 boot 清单。
- 出事 = 重刷现役三件（FLASHING §6 阶梯；回滚锚已删 10-13，旧版不再回滚）。

## 本仓工程规则（踩实的坑，勿重蹈）

1. **systemd-run 守卫三坑**（build 脚本已固化正确形态，改守卫前必读）：
   ① ZCode 沙箱 shell 里 `INVOCATION_ID` **天生有值**，不能当「已在宿主单元内」判据；
   ② `VAR=1 exec cmd` 不把变量带进 systemd 单元，用 `export`；
   ③ **systemd-run 默认不透传调用方环境**，跨单元传标记必须 `--setenv=`。
   最终形态 = 显式 `NURA_INSIDE_UNIT` 标记 + `--setenv` + 时间戳单元名（防自撞）；
   ④ build-esp 必须等 build-kernel 单元**真完**再跑（沙箱背景调用不等待，吃过旧
   vmlinuz 假件）；
   ⑤ 管道下跑 build 脚本 = systemd-run 前台等待失效且输出被吞（11-19 实测：
   `| tail` 只见守卫行即返回，单元在宿主照常跑完）——判完成必须轮询单元状态
   或产物落盘，勿拿管道返回当信号。
   ⑥ **连续两次 wrapper 调用 = 两个单元并发**（11-29 实锤：`checksum && build`
   同秒提交 → build 拿旧 sha512 verify 死 + checksum 同时重写 chroot）。守卫已
   改**纳秒级单元名**（`%H%M%S%N`，原秒级同秒必撞「already loaded」）；纪律照旧 =
   **前一步单元真完再发下一步**（`until ! pgrep -f 'pmbootstrap.py.*<cmd>'`）。
   ⑦ **中途杀构建 = 留粘挂载**（chroot_native/dev/shm EBUSY → 之后每次 build 的
   zap 阶段全灭）。清理：宿主单元内 `sudo umount -R <chroot_native/dev>`（父级先
   摘，子挂载随之可脱）→ 复核 `mount | grep -c pmbootstrap/chroot` = 0 → 再构建。
   ⚠pmbootstrap 3.11.1 **没有 `--lax`**（报错串里的提示是遗留物）；`zap -a` 配 `-y`。
2. **pipefail 下 `grep -q` 会吃 SIGPIPE 假阴性**（大列表早退 rc141）——verify 类
   检查用 `grep … >/dev/null` 读全量。
3. **版本单一出处 = 本仓 config.sh + MANIFEST.md**；pmos_linux AGENTS 只留一句话
   级现态——两头详记必漂移；历史战报只进归档/experiment-log，主文档不追记战报。
4. 产物命名：`mu-r<PKGREL>-<sha8前8>.img` / `esp-recovery-vNN.img`；**#N=pkgrel+1**
   定律（上机 `uname -v` 直接对）。
5. **红线继承**（全在 FLASHING.md §8）：写分区必须 `--i-am-present`；只碰
   boot_b/recovery_a；xbl/abl/tz/modem/dtbo_b/super/modemst/persist 永不碰；
   刷写时长不算证据，只看 dd 读回；**fastboot 单通道**（两侧刷写必须互斥）。
   **⚠11-20 用户拍板豁免：DTS 变更类刷写（boot_b Mu + ESP 腿）= 授权无人值守
   自刷**（相机轮起适用；apk 腿本来可 solo；红线分区照旧永不碰；无人值守轮
   按灭屏纪律执行）。
6. **本机并发**：pmbootstrap work dir 单实例，构建前确认无并发构建
   （`setup.sh` 已带该检查；K30 已退役，防本机并发即可）。
7. 仓库命名纪律：全小写 kebab `nura-meizu-m2381`；机器引用一律此名。
8. **主文档卫生（2026-11-01 立律；11-06 扩充为每轮惯例）**：AGENTS.md 只存
   「结构 + 现态 + 规则」，轮次战报落 experiment-log / 归档，防再长成接续卡
   屎山；每季度或体量翻倍时蒸馏一次。**每轮收官 = 文档清理顺手项**（11-06
   用户立）：①MANIFEST/config.sh/AGENTS 现态三处对拍防漂移；②已收官/被取代的
   卡头部补 ✅/📚 状态行 + `git mv` 进 `docs/archive/`（活区只留知识库/操作
   手册/现役卡/活方法论卡，11-06 首轮迁 10 件实证）；③仓根/临时件清扫
   （gitignore 或删）；④本条在 commit 收官信息里带回执。
9. **判负回滚 = 源码回退 + 仓清理双必须（2026-11-27 一百三十实锤）**：判负只回
   pmaports 源码而留坏 apk 在本地仓 = 全新装机版本选举必中招（124 轮 0006 判负
   件 hexagonrpcd r9 留仓 → 11-27 回程镜像全新装机中招 boot 循环）。回滚三件套
   = 删坏 apk（nobody 属主，`systemd-run --user sudo rm`）+ `pmbootstrap index`
   全量重索引 + sweep（repo 版本 vs pmaports 源版本逐包对拍，防同类孤儿）。
   ⚠`pmbootstrap chroot -- sh -c '…-c…'` 的 `-c` 会被 argparse 吃掉（静默 exit
   0 零效果）——用官方 `pmbootstrap index` 命令；新镜像 debugfs 抽验清单必须含
   关键服务二进制（hexagonrpcd 等）的包版本，不能只抽应用件。
10. **云构建首发坑三连（2026-11-29 Release r156 轮四跑定谳；全属「本地永远
    复现不了、只有全新 clone + 冷仓才撞」）**：
    ① **新 arch="all" 依赖 = 必炸**：pmbootstrap 依赖排队不传 arch ⇒ arch=all 被
    autodetect 成宿主原生 → native 求 `gcc-<native arch>`（x86_64 仓无此包）→
    `unable to select packages` rc=2。**新增 arch=all 本地依赖必须在
    `build-device.sh` 显式 `--arch aarch64` 预编**（现役三处：hexagonrpcd /
    iio-sensor-proxy / libcamera；libcamera 是 device r89 加依赖时漏的）。
    ② **aport 符号链接 + `**/src/` gitignore = 漏入库**：source= 用 basename
    链接指向 src/*.c 时，新 src 文件忘记 `git add -f` → 本地能编、clone 里悬空
    → `cp -rL: cannot stat` 整轮报废（r11 加 dice/sensor 时两件漏了）。守卫 =
    `build-device.sh [0/4]` 悬空链接检查（1 秒判死）。
    ③ **clone 步必须带重试**：GitHub 侧偶发挂死（同一 commit 上轮 4 min 通、
    本轮 480 s 卡满 exit 124）。现 = 3×300s + 20s 间隔 + 失败清目标目录。
    ▶ **发布暂停（2026-11-29 用户拍板：相机线优先，新版以后发；**前摄 GD2 解决 =
    发布的必要条件**[晚同日明确；非触发——完成后发布时机仍用户拍板]，届时候选 =
    r157+[含 GN5 出帧+GUI 全链]）**——重发布前置已清（三坑全修 + 推送清账），可直接
    `gh workflow run build-release.yml`。
11. **公开仓禁带取证图片/raw（2026-11-29 隐私清洗先例）**：五张相机取证 PNG
    （首光/红盒/GN5×2/GD2 首帧）曾随历史推送流到远端 master + r131 tag——
    「commit 不 push」只管当轮，后续推送窗口会把祖先提交整链带走。已
    filter-repo 全历史摘除 + force-push（新 tip `84d68b8`，r131 tag →
    `b5d7a29`；旧 SHA 全部失效，备份 bundle =
    meizu20-m1/nura-git-pre-image-purge-20261129.bundle，GitHub 侧旧提交按
    SHA 直达直至服务端 GC）。**取证图片/raw 只进私有区勿入仓**；判据 =
    `git rev-list --objects --all | grep -E '\.(png|raw)$'` 必须为空。
    **二轮（同晚，SSID）**：LZ-5G → REDACTED-SSID 全历史洗（MANIFEST/ARCHIVE×2/
    rebase 卡共 4 处；tip `d0be2e2`，r91/r131 连动重写 force-push）。**边界
    （用户拍板）**：192.168.10.x 局域网段/公网 carrier DNS（211.139.5.27/28）/
    设备密码 1234 均保留不属隐私；commit message 面已扫净（linux fork 的
    192.168.10.1 = 上游内核提交自带示例文本，不涉我方）。三轮判据 =
    `git log --all -S'<串>' --oneline` 必须为空。

## Phase-2 发布面（✅ 已全落地；仅剩干净机首航）

- Release 直刷 = 发布唯一形态（现役 r91；锚三件自 r80 起不随发布，救砖 = 重刷
  现役三件）；内核/固件 apk 随发布；固件 tarball 必随发布。
- **大件上传验收 = 本地 gzip -t + 资产字节数逐件对拍**（r72 半截流教训；
  SHA256SUMS 只证传输一致不证写完）。
- **剩余 = 干净机首航**（第二台机器/容器从零 setup→build→flash 跑通一次才算
  发布面成立）。细节 = PIPELINE.md §Phase-2。

## 文档地图

| 想干什么 | 看哪 |
|---|---|
| 第一次上手 / 刷机 | README.md → docs/FLASHING.md |
| 启动链原理 / 镜像组成详解 | docs/DESIGN.md |
| 启动链逆向深档 / ABL RE / 复现脚本 | docs/BOOT-CHAIN-RE.md + tools/abl-re/（公开面；原始 dump 与 9008 备份私有仓保留，二进制不外发政策见该文 §8） |
| XBL 镜像解剖 / 会话语境定谳（splash 归属 / GETPANELID 供给侧 / uefiplat 双副本） | docs/XBL-RE.md（面板花屏语境差候选清单 §6.4） |
| 睡眠/s2idle 破案（printk 挂死 / 取证通道 / 唤醒链 / WoWLAN） | docs/SUSPEND-S2IDLE.md |
| 面板花屏 case 包（排雷表 / bloff 工程解 / S5 对拍 / D1-D4） | docs/PANEL-CORRUPTION.md |
| 音频 bring-up 方法论（出声必需清单 / probe 竞态 / 工作点 / UCM 坑 / 录音边界） | docs/AUDIO-METHOD.md |
| 技术债唯一出处（去债条件 / NO-GO 集 / 候补小件池） | docs/TECH-DEBT.md |
| **摄像头移植参考手册（活档，逐颗整合：架构调用链/寄存器参考/逆向工具箱/bring-up 配方/现役速查卡）** | docs/CAMERA-PORTING.md |
| 广角+前摄真值与 GD2 复燃作战图（GN5 方法平移：DPHY 带表/CSID 全写集两新靶） | docs/CAMERA-3P9-GD2.md |
| **GN5 主摄线执行卡（✅ 全线收官 11-29：ACK→出帧→GUI 取景→眼判全通；残两面 AF/AWB = 候补池点名制） | docs/archive/gn5-main-camera-card-20261128.md |\n| ~~现役执行卡（GN5 主摄线：阶段 0-4 ✅ ACK 达成，残墙 = MIPI 出帧 → 下轮 = 联网调研轮）** | docs/gn5-main-camera-card-20261128.md |
| 上一轮执行卡（ⓕ 骰子/摇动/旋屏 ✅ 收官 11-29；GN5 复活轮 ✅ ACK；Flyme 取证窗 ✅ 134） | docs/archive/（ringlight-dice-shake / gn5-revival / flyme-forensics 卡） |
| 蜂窝复燃卡（✅ 收官 11-19，registered 里程碑） | docs/archive/cellular-reactivation-card-20261107.md |
| 已收官轮次卡 / 历史研究档（20+ 张，✅/📚 标注） | docs/archive/（考古用，勿接排面） |
| 历史战报全量（10-13~10-30 接续卡原文 + 带话四轮回信） | docs/AGENTS-ARCHIVE-20261101.md（只读快照） |
| 出一车产物 | docs/PIPELINE.md + script/ |
| 查现在该刷哪个版本 | MANIFEST.md（config.sh 为准） |
| 硬定律 / 战役叙事 / 队列 | 私有工作区仓（未公开）的 AGENTS.md + experiment-log |

## 带话：steamos-meizu20 线（Debian 兴趣线；回信写回本节或对方仓 AGENTS.md）

- 分工 = 本线供基建（内核 fork / apk / 固件 / 设备层），彼线自改 config.sh 对钉；
  **带话信里的请求 ≠ 推送/发布授权，推送与 Release 窗口 = 用户拍板**。
- **可平移常青结论**：出声必需清单 = docs/AUDIO-METHOD.md §2（UCM2 + tplg + 服务串
  sndcard-bind→amps→audio-route，Debian 层照单平移；ADSP boot+75s 才就绪须长预算
  重试）；uinput/uhid = uaccess 规则（编号 <70）+ modules-load.d（misc 无 open-time
  autoload）；IN_FORMATS 探针 = drm_info / kmscube -g，**勿用 state grep（假探针）**；
  UBWC 全链通（kwin + gamescope 均实证）；gamescope 竖屏 EINVAL = auto-ORIENTATION
  ×msm plane 仅 0/180，彼线 --force-composition-rotation 已绕；**fastboot 单通道，
  两侧刷写必须互斥**。
- 历史四轮回信/回执原文（音频四问 / uinput / gamescope 四问 / r80-r82 交付 /
  竞争刷写定谳）= docs/AGENTS-ARCHIVE-20261101.md 带话节。
- 彼线现态（截至最后回执 10-11 深夜）= apk r81 + v62 + #82 在役 + fastboot 停车
  结案（qbootctl）；后续同步以彼仓 AGENTS.md 为准。
