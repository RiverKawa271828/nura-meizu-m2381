# 下轮计划：音频保护 DSP 路径上机验证（Phase B）

> 立卡 2026-12-01。上一轮（离线根因+修复）已收官：device r100 已构建未安装。
> 本轮 = 唯一需要上机的一轮；纯用户态、可停、可回滚。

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
6. **播放中复验（关键）**：放歌后再查一次 DACPCM，必须仍为 3（UCM 不再拉回）。
7. **客观测量**：`thd-probe.sh 1000 35/50/65 8`；
   判据：50% 与 65% 档 THD+N ≤ −30 dB、H3 ≤ −40 dB（旧直驱 50% = −7.5 dB）。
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

## 5. 若 Phase B 不达标 → Phase C 分流（按因果逐项）

1. **BBPE enable**（`BLOCK_ENABLES2` bit13，stock=1/POR=0）——最小内核补丁
   （上游 BPE 系列 7.5 才发布，届时以其 DT 形态替换）。
2. **vendor DSP 时序 backport**：`PLL_FORCE_EN`（播放期）、boot 后
   `CSPL_MBOX_CMD_PAUSE`、`CCM_CORE_CONTROL=PM_REMAP|CORE_RESET`、
   `DSP1_STREAM_ARB_TX1/MSTR1`。
3. **纯音 ±24/±48 Hz 边带**：period_size 256/512/1024/2048 对照 + 双音 IMD，
   区分「块边界/调度」vs「固定调制源」；必要时做 DSP 中性调音（逐模块恢复）。
4. **7.4 rebase** 另立轮（7.5 未发布；BPE 系列届时 backport；UFS lane-clk 修复
   一并带入）。

## 6. 本轮遗留顺手项（非阻塞）

- journal 已 831 MB → 下轮 `journalctl --vacuum-size=200M`。
- r39 GPR RX 插桩（`drivers/soc/qcom/apr.c` 的 `dev_info_ratelimited`）放歌时
  ~2 行/秒进 journal → 下轮内核把插桩降为 dynamic debug 或删除。
