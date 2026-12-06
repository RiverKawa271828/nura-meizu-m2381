# 提问卡：CS35L45 保护 DSP 路径「人声发毛、颗粒、抖」根因诊断
> 状态：📚 退役归档（2026-12-06）：外部提问卡使命已毕——根因实测定谳（BBPE，12-04）。

> 2026-12-01 整理。用途：贴给外部模型/专家做根因分析。所有数值均为本机实测，非推测。

## 0. 一句话问题

Meizu 20（SM8550）跑主线 Linux + 主线 cs35l45 驱动：直驱时大音量人声削顶发毛；
把功放 DSP（CS35L45 speaker protection 固件）跑起来、校准齐、`CSPL_STATE=0` 之后，
**人声仍然发毛/颗粒**，且纯音在 DSP 路径出现 `H3≈−31 dB` 和 ±24/±48 Hz 调制边带。
同硬件 stock Android 同音量干净。求根因排序 + 系统化诊断方案。

## 1. 硬件与软件栈

- 手机：Meizu 20 (m2381)，Qualcomm SM8550 (Kalama)。
- OS：postmarketOS / Linux 7.3.0 主线（自维护 fork），Plasma，root。
- 音频：LPASS Q6 ADSP → `SECONDARY_MI2S_RX` / `MultiMedia1` → 2× **Cirrus CS35L45**
  （I2C `7-0030` 名字前缀 RCV、`7-0031` 名字前缀 SPK）。播放 PCM 48 kHz / S16_LE / 2ch。
- 功放驱动 = **主线** `sound/soc/codecs/cs35l45.c` + `wm_adsp` + `cs_dsp`（Halo core，
  wmfw format 3）。可自由改驱动/重编内核。
- 用户态：PulseAudio（remap sink `meizu-spk`）→ ALSA。sink 50%，stream volume 钉
  12740（≈0.216 线性，旧 loudness cap）。功放 ALSA：`Digital PCM Volume=409`（0 dB）、
  `Analog PCM Volume=3`（19 dB）、`Amplifier Mode=SPK`（boost 开）。
- stock 参照：同一台手机刷回 Flyme（Android）取证过全部 418 个 mixer 控件三态
  （idle / playing / in-call），下文 "stock" 均指该 dump。

## 2. 现象

- 用户听感（音乐，人声为主）：**发毛、颗粒感**，音量越大越明显；直驱和 DSP 路径都有。
  1 kHz 测试音走 DSP 路径时用户描述为「**抖**」。
- 直驱（`DACPCM Source=ASP_RX2`，DSP 不在音频链路）客观测量（机载 PDM 麦）：
  - PA 35%：THD+N **−30.9 dB**，H3 −48.7 dB
  - PA 50%：THD+N **−7.5 dB**，H3 −10.7 / H4 −11.9 / H5 −15.5 / H6 −17.8 dB
  - 3 dB 电平差 → 38 dB 失真跳变 = 硬削顶指纹
- DSP 路径（`DACPCM Source=DSP_TX1`，保护固件加载且核心运行）：
  - 1 kHz @35%：**H3 ≈ −31 dB**；载波 ±24/±48 Hz 边带约 −41…−48 dB
    （直驱同条件边带 −55 dB 底噪）。约 1.7% 的 24 Hz 幅度调制。
  - 用户仍报人声发毛；测试音「抖」。
- 保护状态（音乐正常播放时轮询）：
  - `CSPL_STATE=0`（running）、`CSPL_ERRORNO=0`
  - `CAL_R=9599`、`CAL_R_SELECTED=9599`、`CAL_STATUS=1`、`CAL_CHECKSUM=9600`、`CAL_AMBIENT=30`
  - `cd ATTENUATION` **恒 0x7fffff（=1.0，从未限幅）**，5 次采样不变
  - `CURRENT_CPU_LOAD≈65/255`（≈26%）、`RTLOG_COUNT=0`、`CSPL_TEMPERATURE≈0x92526`（≈36.6 °C）
- `CSPL_ENABLE=0` 后 `CSPL_STATE` 仍 0，H3/边带仍在（该开关是否真停保护存疑）。

## 3. 已确认/已实测

- DSP 固件：`cs35l45-spk-dsp1-spk-prot.wmfw` v0.61.0（2022-06-24，5 algorithms：
  0x4fa00 / 0xf204 / 0xf205 / 0xf206 / 0xf20b）。
- 调音 `.bin`（从本机 stock vendor 镜像取出）：元数据
  `client_tuning_name = "pro_halo_picl_music_noise_eq_0213"`，
  `feature_blocks = Convert Q→Sample, Mix, Protect Lite, Equalizer, Actisonic,
  Rattle Distortion Limiter, … Picl …`，`mix_type=mono_mix`，`sample_rate=48000`，
  `signal_chain="CS35L45A Stereo Superset"`，`internal_buffer_size=32`。
- 本机 DSP 路径路由（= stock）：`DSP_RX1..8 = ASP_RX1, ASP_RX2, VMON, IMON,
  VDD_BATTMON, VDD_BSTMON, CLASSH_TGT, VDD_BATTMON`；`DACPCM=DSP_TX1`；
  `DSP1 Preload Switch=1`；`DSP1 Firmware=Protection`。
- 保护启动门槛（本机实测 + ROG Phone 5s 主线移植互证）：DSP 内存必须同时持有
  `CAL_R ∈ [7728,10454]`、`CAL_STATUS=1`、`CAL_CHECKSUM=CAL_R+1`。
  缺 STATUS 时 `CSPL_STATE=1`、`CSPL_ERRORNO=0x0b`、`DSP_TX1` 输出雪花。
- 校准已两种方式验证可用：①停止 DSP 时写缓存→重新 run（cs_dsp 在 core start 前
  sync）；②把 CAL_R/AMBIENT/STATUS/CHECKSUM 直接注入 `.bin` 的 XM 系数块
  （XM word 7/8/9-10，alg 0xCD，type 5）。RCV 侧零运行时写入验证：
  `CAL_R=8626 CAL_AMBIENT=30 CAL_STATUS=1 CAL_CHECKSUM=8627 CSPL_STATE=0 ERRORNO=0`。
- 控件 XM 偏移（debugfs 控件表）：CAL_R=7、CAL_AMBIENT=8、CAL_STATUS=9、
  CAL_CHECKSUM=10、CAL_R_SELECTED=11、CAL_SET_STATUS=12、CSPL_ENABLE=0、
  CSPL_COMMAND=1、CSPL_STATE=2、CSPL_ERRORNO=3、CSPL_TEMPERATURE=4、
  CSPL_OVERSIGHT_GAIN=5、ATTENUATION=0x4a。
- stock 值（本机，Flyme dump）：SPK `CAL_R=9599 / CAL_STATUS=1 / CAL_CHECKSUM=9600 /
  CAL_AMBIENT=30`；RCV `8626/1/8627/30`；stock 两个功放的 `DACPCM=DSP_TX1`；
  `Fast Use Case Switch Enable=0`（未用 fast-switch）；`BBPE Enable Switch=1`；
  `NGATE Enable Switch=0`；`SYNC Enable Switch=0`；idle 时 `AMP Enable=0`、
  `Digital PCM Volume=0`。
- 主线 vs 厂商（QCOM techpack cs35l45，Zenfone 8 vendor kernel）差异——主线**没有**：
  1. 播放期间置 `PLL_FORCE_EN`（REFCLK_INPUT bit16），停流后延迟清除；
  2. `LDPM_CONFIG (0x6404)` 恢复（vendor：保护固件 boot 后恢复平台 pdata 值；
     校准固件写 `0x1B636`）；
  3. `DSP1_CCM_CORE_CONTROL = PM_REMAP | CORE_RESET` 后手工 `halo_start_core`；
  4. boot 后轮询 VIRT2 MBOX ACK，然后发 `CSPL_MBOX_CMD_PAUSE`；
  5. `DSP1_STREAM_ARB_TX1` / `MSTR1` stream arbiter 配置；
  6. CSPL params 下发（`CSPL_UPDATE_PARAMS_CONFIG` + `CSPL_CMD_UPDATE_PARAM`，
     文件 `fast_switch1..5.txt`）；
  7. `BBPE Enable`（BLOCK_ENABLES2 bit13）、`SYNC Enable`、`NGATE` 等 DAPM 控件；
  8. 平台数据（DT pdata：classh_cfg / ldpm_map / gpio / vimon 等）整套；
  9. `DSP Set CAL_*` 虚拟控件（vendor 的用户态校准入口，语义 = 写 XM 校准字）。
- 已排除：数字链路掉数据（60 s 0 缺口、满 16-bit LSB）、重采样（48k 原生 +
  speex-float-10）、内容 >16 kHz、PA 周期 50→20 ms、增益/垫片重排（18 dB）、
  功放错误中断（short/global/boost/UVLO/DSP WDT 全 0）、时基抖动（直驱 1 kHz
  瞬时频率 stdev 0.54 Hz）、保护限幅（ATTENUATION 恒 1.0）。

## 4. 我的假设（请排序/证伪）

- **H1 保护门槛/模型未真正生效**：`CSPL_STATE=0` 只说明核心跑，不代表 Picl/Actisonic
  在正确阈值上动作。可能缺 vendor 平台数据（classh/VIMON 校准）或参数下发，
  导致保护认为「安全」而实际喇叭已过行程 → 人声发毛。ATTENUATION 恒 1.0 是佐证。
- **H2 DSP 音频链的 RDL/Actisonic 在纯音上产生 24 Hz 调制**（属调音设计行为，
  音乐上应被掩蔽），但若音乐也毛，则不是这个。
- **H3 DSP_TX1 时钟/速率问题**：`PLL_FORCE_EN` 缺失 → DSP 时钟与 ASP FS 有微小
  偏差/不稳定；或 DSP1_TX1_RATE / AL_SAMPLE_RATE_HW / ADE 1024 块边界的
  rate-slip（±24/±48 Hz 边带 ≈ 每 1024/2048 样本一次）。vendor 的 PLL_FORCE_EN
  与 stream arbiter 是可疑缺口。
- **H4 校准不完整**：只写 CAL_R/STATUS/CHECKSUM/AMBIENT 不够，还缺
  `CAL_R_SELECTED`/`CAL_SET_STATUS`/`DIAG_F0`/OTP trims/`CSPL_OVERSIGHT_GAIN`
  等 stock 会写的东西。
- **H5 增益结构超模型**：analog 3（19 dB）+ digital 0 dB 可能比 stock 保护模型
  设计的工作点高，DSP 认为安全而喇叭已过驱动。

## 5. 请你回答/给出方案

1. CS35L45 的 CSPL（Picl/Protect Lite/Actisonic/RDL）**到底在什么条件下开始限幅**？
   `cd ATTENUATION` 是正确指标吗？还需要看哪些控件/寄存器（CSPL_COMMAND、
   CSPL_OVERSIGHT_GAIN、RTLOG、DIAG_F0、CSPL_CONFIG）？有没有「保护已启用但
   阈值未生效」的典型配置错误？
2. DSP_TX1 路径的 H3≈−31 dB 与 ±24/±48 Hz 边带，最可能是什么？如何用最小实验
   区分「RDL/Actisonic 正常动作」vs「DSP_TX1 时钟/速率 slip」vs「PLL 问题」？
3. `PLL_FORCE_EN` 的确切作用？缺失会导致什么？安全验证方法（寄存器读回/波形）？
4. `LDPM_CONFIG` 是什么？没有平台数据时安全值是多少？不配会有什么后果？
5. 校准是否完整？vendor 的 `DSP Set CAL_*` 与 `cd CAL_*` 语义差异？
   是否需要 `CAL_SET_STATUS`/`CAL_R_SELECTED`/DIAG/OTP？
6. analog 3（19 dB）/digital 0 dB 是否超出 CS35L45 保护模型的设计工作点？
   stock 推荐增益结构是什么？
7. 如何证明「毛」是喇叭过行程、功放削顶、还是 DSP 算法本身？给出可操作的测量
   （声压/阻抗/位移、近场低电平录音、双音 IMD 等）。
8. 有没有 CS35L45 的已知 errata：DSP_TX1 输出失真、保护不启动、PLL 与 DSP 时钟
   相关的已知问题？

## 6. 可提供的材料（如需要）

- stock Flyme 全量 mixer dump（idle / playing / in-call，418 控件三态）。
- 本机 ALSA 控件 dump + debugfs 控件表（含每个控件的 XM/YM 偏移、flags、enabled）。
- 主线 cs35l45.c / wm_adsp.c / cs_dsp.c 源码；vendor QCOM techpack cs35l45 源码。
- 固件 `.wmfw` + `.bin`（含 tuning 元数据）、RCV/SPK 两份、已注入校准的版本。
- 测量录音（WAV）与 THD/边带分析脚本。
