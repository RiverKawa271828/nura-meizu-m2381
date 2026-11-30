# 音频执行卡：复活 CS35L45 原厂扬声器保护（C 路）

> 状态：**下会话主件（2026-12-01 用户拍板「修好才算，不压音量」）** · 建立 2026-12-01
> 目标：根治「大音量人声杂音/颗粒」——把 stock 跑在功放 DSP 里的扬声器保护/调音链拉起来，
> 直驱退居旁路或仅在保护生效时使用。
> 仪器：`tools/audio/thd-probe.sh`（纯音 + 机载麦，客观测 THD+N） · 判据见 §4。

---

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
| 保护环在限幅 | `SPK DSP1 Protection cd ATTENUATION = 0x7fffff`（Q23≈1.0） | 排除 |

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
- **判据**：播放中 `cd ATTENUATION` 随内容/音量变化（不再恒 1.0）；
  `thd-probe.sh` 在 50–70% 音量下 THD+N ≤ −30 dB；不出现保护误触发静音。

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
