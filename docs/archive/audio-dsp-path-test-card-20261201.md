# 上机测试卡：DSP 保护路径验证（Phase B）
> 状态：📚 被取代归档（2026-12-06）：判据已被 audio-protection-revival 卡 + CS35L45-DSP-RE.md 实测收官覆盖。

> 2026-12-01 建立。前置 = device-meizu-meizu20 r100（UCM/route.sh 改为 stock DSP 路径）
> 已装且重启。**本卡不刷机**，只做安装后验证与测量；判据先行，每步独立可停。
>
> **2026-12-04 收尾**：BBPE 真凶已修（r178/#179，`BLOCK_ENABLES2=0x2010`
> 在 DSP Preload 前置位）；直驱 fallback 只诊断；DSP 路径未验收，按下轮
> 上游/stock 时序重做（卡 §0.4/§0.5）。

## 0. 为什么这轮和以前不同

以前「开了 DSP 保护却没效果」的根因已定位：pmOS 的 UCM `HiFi.conf`
每次启用 Speaker 设备都 `cset SPK/RCV DACPCM Source 1/2`，把路由**强制拉回直驱**，
功放 DSP 根本不在音频链路里。r100 起：
- UCM 只钉固件/预载/监视 mux/音量，**不再碰 DACPCM**；
- route.sh 在启动时做校准（DSP stop→写 CAL_*→start→验证），**验证通过才**切
  `DACPCM=DSP_TX1`，失败自动回退直驱并打日志。

## 1. 安装后（重启完成、未播歌）

```sh
# 服务日志（应有 RUNNING 或 FAILED 之一）
journalctl -b -u meizu-audio-route | tail -5
# 期望：... CSPL protection RUNNING (CAL_R SPK 9599 / RCV 8626), DACPCM=DSP_TX1
```

DSP 状态（只读）：

```sh
D=/sys/kernel/debug/asoc/MEIZU20
cat $D/cs35l45.7-0031/DSP1/running      # Y
cat $D/cs35l45.7-0030/DSP1/running      # Y（RCV 预载）
grep -E "CAL_R|CAL_STATUS|CSPL_STATE|CAL_R_SELECTED|CAL_SET_STATUS" $D/cs35l45.7-0031/DSP1/controls
```

判据：
- `SPK DACPCM Source = 3 (DSP_TX1)`、`RCV DACPCM Source = 3`
- `cd CAL_R = 9599`、`CAL_STATUS=1`、`CAL_CHECKSUM=9600`、`CAL_R_SELECTED=9599`
- `cd CAL_SET_STATUS = 2`（= "Set"，与 stock 一致；若为 1 说明只吃了 .bin 默认值）
- `cd CSPL_STATE = 0`（RUNNING）

## 2. 播放中验证（放歌时再查一次——这是以前翻车的地方）

```sh
su -s /bin/sh user -c "XDG_RUNTIME_DIR=/run/user/10000 pactl list short sink-inputs"
amixer -c MEIZU20 cget name="SPK DACPCM Source" | tail -1   # 必须仍是 3
amixer -c MEIZU20 cget name="RCV DACPCM Source" | tail -1   # 必须仍是 3
```

判据：**播放中 DACPCM 不被 UCM 拉回 1/2**；若被拉回 → 抓
`journalctl -b -u meizu-audio-route` + `pactl list sinks`，回仓库改 UCM。

监视输入（保护模型要吃 VMON/IMON/电池）：
```sh
for n in 41 42 43 44 45 46; do amixer -c MEIZU20 cget numid=$n | tail -1; done
```
期望 = VMON/IMON/VDD_BATTMON/VDD_BSTMON/CLASSH_TGT/VDD_BATTMON（= stock）。

## 3. 客观测量（机载麦；安静环境；每档 8–10 s）

```sh
/tmp/thd-probe.sh 1000 35 8     # 旧直驱基线 THD+N -30.9 dB
/tmp/thd-probe.sh 1000 50 8     # 旧直驱基线 THD+N  -7.5 dB（削顶指纹）
/tmp/thd-probe.sh 1000 65 8
```

判据（卡 §4，2026-12-01 晚按 §0.2 修正）：
- **先等响度对齐**：同一录音先比直驱/DSP 的基波幅度；DSP 热 1–2 dB 就足以让
  H3 从 −49 跳到 −31（直驱斜率约 13 dB/dB）。对齐后再判：50% 与 65% 档
  THD+N **≤ −30 dB**、H3 ≤ −40 dB = 保护生效（对比直驱 −7.5 dB）。
- 若 50% 仍 > −20 dB → 转 Phase C：**① fast use case 参数集
  （spk-music.txt/rcv-music.txt + CSPL_UPDATE_PARAMS_CONFIG + COMMAND=8）** →
  ② BBPE bit13 → ③ ASP_TX1=DSP_TX1 / ASP 32 位 → ④ V 位保护遥测。**不要再先
  试 PLL_FORCE_EN**（vendor 只在固件加载期用，stock 播放态=0）。
- 纯音若仍有「抖」（±24/±48 Hz 边带）：先记录 wav。period_size 对照判别力弱
  （DSP 内部块 = 1024 样本，ALSA period 改不到它）；优先做「换采样率看边带是否
  按比例缩放」或「-out 平直参数集/ diag 固件对照」。

双音 IMD（GPT 建议，±24 Hz 之外的第二判据）：
```sh
# f1=700 Hz f2=900 Hz，观察 2f1-f2=500 Hz 与 2f2-f1=1100 Hz
# 电平从低到高（PA 35% → 50%），DSP 路径 vs 直驱各一遍
```

## 4. 耳判（主判据，卡 §4）

- 大音量（PA 50–70%）人声：**不毛、不颗粒**；
- 无「抖/晃/毛边」；
- 低音不破、音量不比直驱小（用户底线：不压音量）；
- 听筒（Earpiece 设备）单独切一次：能出声、不炸、音量可接受（251/1 为旧直驱点，
  DSP left.bin 调音后可能要重调）。

## 5. 失败模式与处置

| 现象 | 判据 | 处置 |
|---|---|---|
| route.sh 日志 FAILED | 校准/cset 失败 | 回退已是直驱；抓 journal + `amixer contents` 里 CAL_* 是否存在 |
| DACPCM=3 但没声/雪花 | DSP 未 running | 查 `DSP1/running`、`dmesg \| grep cs35l45`；回退直驱 `amixer cset name="SPK DACPCM Source" ASP_RX2` |
| 播放中 DACPCM 变回 1/2 | UCM 仍钉直驱 | 检查装的 HiFi.conf 是否 r100（`grep DACPCM /usr/share/alsa/ucm2/Qualcomm/sm8550/HiFi.conf` 应无 cset） |
| RCV 听筒音量异常 | DSP left.bin 调音增益不同 | 临时 `RCV Digital PCM Volume` 调 251→375 试；记录 |
| 温度升高 | DSP+保护常驻 | 对比播放同曲 10 min 的 thermal_zone；有异常再评估 hibernation |

## 6. 回滚

- 回滚 = 装回 device r99（UCM/route 直驱）+ 重启；或运行时
  `amixer -c MEIZU20 cset name="SPK DACPCM Source" ASP_RX2`（RCV 同理 ASP_RX1）。
- 内核/固件包未变（本轮是纯用户态），无需重刷 boot。
