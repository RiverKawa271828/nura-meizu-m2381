# 下轮计划：音频保护 DSP 路径上机验证（Phase B）
> 状态：📚 被取代归档（2026-12-06）：执行路径由 audio-protection-revival 卡接棒，本计划作废。

> 立卡 2026-12-01。上一轮（离线根因+修复）已收官：device r100 已构建未安装。
> 本轮 = 唯一需要上机的一轮；纯用户态、可停、可回滚。
>
> **2026-12-04 收尾（用户裁定）**：不搞直驱、只对齐上游做法。本计划的
> 「失败回退直驱」只作诊断，不是交付；r178/#179 已上机、BBPE 已修
> （卡 §0.4/§0.5）；DSP 路径按下轮 stock HAL 时序重做。

## 0. 目标与边界

- **目标**：验证 stock 形态（双功放 `DACPCM=DSP_TX1` + CSPL 保护 + 运行时校准）
  是否根治「人声发毛/颗粒」。
- **边界**：只装 device 包；不刷 boot、不改内核/固件；不 commit 不 push。
- **根因回顾**（上一轮定谳）：pmOS UCM 每次启用 Speaker 设备都把 DACPCM 拉回
  直驱（1/2），功放 DSP 从不在播放链路 ⇒ 以前的「保护没效果」是伪命题。
  r100 起 UCM 不碰 DACPCM；route.sh 校准验证通过才切 DSP_TX1。
- 测试判据/命令 = `docs/audio-dsp-path-test-card-20261201.md`。

## 1. 现成产物（宿主，已校验）

| 件 | 路径/说明 |
|---|---|
| device r100（含修复） | `/home/ri/work/pmos_linux/pmos/.pmbootstrap/packages/edge/aarch64/device-meizu-meizu20-1-r100.apk`（包内 HiFi.conf sha `b5a942d7…`、route.sh sha `f4e56e0a…` 已对拍） |
| device r99（回滚） | 同目录 `device-meizu-meizu20-1-r99.apk` |
| 固件包 | 未改（r4）；**不要**随本轮安装 |
| 仪器 | `tools/audio/thd-probe.sh`（设备重启后 /tmp 清空，需重推）；`tools/audio/mic-probe.sh` |
| 测试卡 | `docs/audio-dsp-path-test-card-20261201.md` |

## 2. 步骤（每步有判据，独立可停）

1. **预检**：设备在线（`tools/devsh.py 'uname -v'` 应 `#175`）；rootfs 空间
   （≈419G 空闲）；无并发 pmbootstrap（宿主 `pgrep -f pmbootstrap` 为空）。
2. **推包**：`tools/devpush.py` 或 base64 到设备 `/tmp/`；`sha256sum` 对拍。
3. **安装**：`apk add --upgrade --allow-untrusted /tmp/device-meizu-meizu20-1-r100.apk`
   + 复核两个文件的 sha512；**期望不重启内核**。
4. **重启**（唯一需要用户在场的动作）：`reboot`；等待 USB 网恢复。
5. **启动自检**：
   - `journalctl -b -u meizu-audio-route | tail` → 必须出现
     `CSPL protection RUNNING (CAL_R SPK 9599 / RCV 8626), DACPCM=DSP_TX1`；
     若 `FAILED -> fallback to DIRECT DRIVE` 即停，抓日志分析。
   - `amixer cget name="SPK DACPCM Source"` = **3**（RCV 同）；
   - debugfs `.../cs35l45.7-0031/DSP1/running` = Y；
   - `cd CSPL_STATE=0`、`CAL_R_SELECTED=9599`、`CAL_SET_STATUS=2`。
   - 记录 `cd UPDATE_PARAMS_CONFIG`（400B）首 12 字节——r100 尚未含
     fast-switch，预期仍是 `.bin` 默认（`48 05 00 00 …`）；Phase C0 后应变成
     `00 00 00 40 00 00 00 04 00 00 03 00`（= 64,4,768,1237）。
6. **播放中复验（关键）**：放歌后再查一次 DACPCM，必须仍为 3（UCM 不再拉回）。
7. **客观测量（含等响度对齐）**：`thd-probe.sh 1000 35/50/65 8`；
   **先看同一录音的基波幅度**——DSP 路径若比直驱热 1–2 dB，必须按基波对齐后
   再比 H3（直驱 35%→50% 的 H3 斜率约 13 dB/dB，裸比会把「更响」误判成
   「DSP 加失真」）。对齐后判据：50% 与 65% 档 THD+N ≤ −30 dB、
   H3 ≤ −40 dB（旧直驱 50% = −7.5 dB）。
8. **双音 IMD（时间允许）**：700+900 Hz，观察 500/1100 Hz 互调，DSP vs 直驱对照。
9. **耳判（主判据）**：大音量人声不毛不颗粒、无「抖」、音量不降；听筒单独切
   Earpiece 试一次。
10. **关单**：若达标 → MANIFEST/config.sh/AGENTS 现态三处对拍 + 收官清理
    （卡归档、journal vacuum）；不达标 → 走 Phase C。

## 3. 失败/回退

| 现象 | 处置 |
|---|---|
| route.sh 日志 FAILED | 自动回退直驱；抓 journal + `amixer contents` 的 CAL_* 是否存在 |
| DACPCM=3 但雪花/无声 | 手动 `cset SPK DACPCM Source ASP_RX2`；查 DSP running/dmesg |
| 播放中 DACPCM 回到 1/2 | UCM 未生效（装的不是 r100 或 PA 缓存）→ 复核安装文件后重启 |
| 听筒音量异常 | DSP left.bin 增益与旧直驱点不同；记录后调 RCV Digital |
| 异常发热 | 先查 stray R 进程（见 §4），再对比播放 10 min 的热区 |

**回滚** = 装回 `device-…-r99.apk` + 重启（纯用户态，不涉及 boot/内核）。

## 4. 纪律（本轮新增，来自 95°C 事故）

- **devsh 诊断后必查 stray 进程**：`ps w | awk '$3 ~ /^R/'`；凡裸 `/bin/sh`
  且 stdout 挂 socket 的忙等子 shell 立即 `kill -9`（本轮实测两个 shell 吃满
  ~2 核、把 SoC 顶到 95°C；杀掉后 52°C）。
- devsh 尽量用单行/短命令，避免多行循环+命令替换留下后台子 shell。
- 播放热测试：同曲 10 min 对比 `thermal_zone` 与 `qcom-battmgr-bat/temp`。

## 5. 若 Phase B 不达标 → Phase C 分流（2026-12-01 晚按新证据重排）

> 依据 = 执行卡 §0.2（stock HAL XML + wmfw flags + vendor fast-switch 源码）。

0. **fast use case 下发（头号，先做）**：stock 音乐路径 `speaker` =
   `spk_calib`+`rcv_calib`，`Fast Use Case Switch Enable=1`，文件
   `spk-music.txt`/`rcv-music.txt`。做法：
   ① firmware 包补 `spk-music.txt`/`rcv-music.txt`（vendor-root/firmware 原件）；
   ② 驱动移植 vendor `cs35l45_do_fast_switch()`（`m2381-gki-modules-src/meizu/
   cs35l45/cs35l45.c` 804–980 行）：写 `CSPL_UPDATE_PARAMS_CONFIG`（YM，
   400B）→ `CSPL_COMMAND=8` → 轮询 `CSPL_STATE=0`；在 DSP1 POST_PMU 后按
   amp 选文件各下一次。
   判据：机侧 `UPDATE_PARAMS_CONFIG` 首字 = `00 00 00 40 00 00 00 04 00 00 03 00`
   （= 64,4,768,1237，stock idle 同值）；`CSPL_STATE=0`；再测 THD/耳判。
1. **等响度 A/B（先做，防止把「更响」误判成「DSP 加失真」）**：同一录音测
   直驱 vs DSP 的基波幅度；按基波对齐后再比 H3/IMD。直驱 35%→50% 的 H3
   斜率约 13 dB/dB，+1.5~2 dB 就够把 −49 推到 −31。
2. **BBPE enable**（`BLOCK_ENABLES2` bit13，stock=1/机侧=0；
   机侧实测 `0x00000010`）——最小内核补丁（上游 BPE 系列 7.5 才发布，
   届时以其 DT 形态替换）。
3. **DSP 链路小差异逐项单变量**：`SPK ASP_TX1 Source=DSP_TX1`（stock；现
   DSP_TX2）→ `ASP RX 字宽 32`（stock；现 `ASP_CONTROL2=0x10180200`=16，
   需 PCM/machine 同步改，风险较高，放最后）。
4. **保护遥测/持续性**：用 V 位遥测（`CSPL_OVERSIGHT_GAIN`、
   `BDLOG_MAX_EXC`/`BDLOG_OVER_EXC_COUNT`、`CSPL_TEMPERATURE`、
   `SPK_OUTPUT_POWER`、`RTLOG_*`）判断保护是否真的动作；测试改成
   30–60 s 持续大电平节目（热/位移保护是秒~分钟级，8 s 纯音很可能不触发）。
   **不要再用 `ATTENUATION`**（host 系数，无 V 位；stock 三态恒 0x7fffff）。
5. **算法隔离**（仍失真才做）：`-out` 平直参数集或 diag/cali 固件做链路对照；
   双音 IMD 700+900 Hz；采样率切换（若固件支持）看 ±24/±48 Hz 边带是否
   按采样率缩放（ALSA period_size 改不到 DSP 内部 1024 样本块，判别力弱）。
6. **vendor DSP 时序 parity**（非播放根因，最后）：`PLL_FORCE_EN` 只在固件
   加载期（PRE_PMU/POST_PMU），不是播放期；`CSPL_MBOX_CMD_PAUSE`、
   `CCM_CORE_CONTROL=PM_REMAP|CORE_RESET`、`DSP1_STREAM_ARB_TX1/MSTR1`
   按 vendor 形态补齐即可。
7. **7.4 rebase** 另立轮（7.5 未发布；BPE 系列届时 backport；UFS lane-clk 修复
   一并带入）。

## 6. 本轮遗留顺手项（非阻塞）

- journal 已 831 MB → 下轮 `journalctl --vacuum-size=200M`。
- r39 GPR RX 插桩（`drivers/soc/qcom/apr.c` 的 `dev_info_ratelimited`）放歌时
  ~2 行/秒进 journal → 下轮内核把插桩降为 dynamic debug 或删除。
