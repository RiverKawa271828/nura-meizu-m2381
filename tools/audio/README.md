# tools/audio — 音频轮仪器与素材（2026-11-30 立）

> 本目录为音频取证工具。当前通话、校准和挂断恢复见[音频手册](../../docs/AUDIO-METHOD.md)。不得绕过 CSPL，旧测试参数不能直接用于现机。

| 文件 | 用途 |
|---|---|
| `mic-probe.sh` | **设备侧**探针（收官版）：钉生产单采集链（VA DEC0=VA_DMIC / DMIC MUX0=DMIC1 / vol 90 / AIF1_DEC0=on / MM3 mixer）+ `arecord hw:0,2` + 样本统计。判据只认样本非零（WAV 满长不算）。 |
| `tplg-build.sh` | **宿主侧**拓扑构建：m4 展开 → base64 推机 → 机侧 `alsatplg` 编译 → 拉回 bin + roundtrip + intf 对拍。（宿主机常缺 alsatplg，设备必带） |
| `meizu20.m4` | **生产拓扑源**（= device r98 出包 `MEIZU20-tplg.bin` 之源，sha256 `4f1f5efd…`，10956B）。图：MM1→SEC_MI2S（CS35L45×2）+ MM3←TX3 BE（codec = VA 宏 DMIC，设备子图 intf `VA/TX0`）；MM2/RX0/MM4 死图已删。上游依赖 = audioreach-topology pin `b4c1510`（树在 `meizu20-m1/audio-topology/`）。 |
| `MEIZU20-tplg-r98.bin` | **生产 tplg 现役件**（sha256 `4f1f5efd…`，10956B；装机路径 `/usr/lib/firmware/qcom/sm8550/MEIZU20-tplg.bin`；device r98 出包，r99 沿用——内容未变）。2026-12-01 复核：用本目录 `meizu20.m4` 在机侧 `alsatplg` 重建，sha 逐字节相同。换 tplg 后**必须 reboot**（rebind 路径结构性坏，见坑册 5）。 |
| `dual-mono-verify.sh` | **设备侧** r115 复测（12-12 实跑通过）：§1 Mic1/Mic2 双单声道（裸 ALSA 2ch 两路差 <1 dB）§2 PA 单声道流 ≈ 双声道流左路 §3 Earpiece verb 落点 375/3。出声前先验保护链（不在位 = 不出声）；裸 aplay 前先 suspend PA sink；PA 录音临时解除源静音、测完恢复。 |
| `mic-level-probe.sh` | **设备侧**麦电平探针：`sh … <DEC增益0-124> <秒> <标签> [mic1\|mic2]`，100ms 帧统计底噪 P10 / 语音 RMS / 峰值 / clips。 |
| `earpiece-ladder.sh` | **设备侧·需人贴耳听**（约 65 秒，12-12 实跑 ✅）：显式关 SPK 功放 → Earpiece verb 放 flite 语音，流音量 20/40/60/80/100%（每档先响 1~5 声报档），同时用 Mic1 记各档客观电平；测完还原 Speaker verb。 |
| `mic-takes.sh` | **设备侧·需人照蜂鸣说话**（约 30 秒，12-12 实跑 ✅）：`sh mic-takes.sh [1\|2]` —— 两短鸣 → 正常说话 10s → 一长鸣 → 两短鸣 → 大声说话 8s；裸 ALSA 生产链（DEC 90），不受 PA 源静音影响。判读：正常 RMS 目标 −30~−20 dBFS，大声峰值 < −3 dBFS 且 clips=0。 |

历史排除法素材（r93 双链 bin、va-intf 替身 m4）已归位
`docs/archive/audio-tplg-exclusion-20261201/`（含结论与复现命令）。

外部配方参照：`docs/ref/shum-elli-HiFi-mic.conf.snippet`（shum-elli/meizu20-linux 的 UCM2 Mic
SectionDevice —— 其 mic 修复是「设备出现」级[SteamOS 缺 conf.d 软链接]，**非出声级**；
该 snippet 仅作 P2 UCM2 重写的结构模板；其 cset 指向 VA 域，与我方收官形态一致
（Mic1/Mic2 = VA DEC0/DMIC mux，device r99 已按上游 pattern 落地）。

## 沿用的坑册（本轮实证）

1. **样本统计是唯一判据**：`arecord` 返回 0 且 WAV 满长 ≠ 有声音。
2. **MM3 连接控件**设 `1`；cget 显示 `on,off` 是正常态（route.sh 播放同族参照）。
3. **XX_DECn Volume 是带 mute 的 dB 控件**（-84dB 起），零值即静音 → 设 90。
4. **arecord 必须 `-c 2`**（`-c 1` 报 Channels count non available）。
5. **不能 unbind/rebind sound 卡替代 reboot**：拓扑重载路径会让 MM1 pcm 都 -22
   （结构性，11-30 实证）——换 tplg 一律 reboot。
6. **读 tx 宏 regmap debugfs 流窗**：`/sys/kernel/debug/regmap/6ae0000.codec-tx_macro/registers`
   的 `0xC0-0xCC`（SWR_DMICn_CTL）流中显示 `XXXXXXXX` = 不可读（volatile/mark_dirty 待解）
   ——该宏已不在卡内，仅作 WCD/通话链复燃时的参考。
7. **devsh 长链吞尾 / 卡移除时会话死**：关键命令分步跑，长任务后台 + 落盘再拉。
8. **开机后首次 arecord 可能 EBUSY**（wireplumber/PA 正在枚举设备，PCM 处于瞬时占用）；
   `pcm2c/sub0/status` = `closed` 时重试一次即通，不是驱动/拓扑故障（2026-12-01 实测）。

## 2026-12-12 续轮实证（Nura 侧 PulseAudio，device r115→r116）

9. **PA 的 Speaker sink 一旦 IDLE 就占着 `hw:0,0`**，裸 `aplay` 报 EBUSY（rc=1）——裸 ALSA
   出声前先 `pactl suspend meizu-spk 1` + `pactl suspend alsa_output.platform-sound.HiFi__Speaker__sink 1`
   （route.sh 同款），或干脆让噪声经 PA 自己放（`paplay`）。当时那个「PA sink 周期性自己醒来」
   的真凶 = route.sh CAL 哨兵假阳性触发的校准静音脉冲（r116 修，见执行卡）。
10. **`parecord --raw` 与 `--file-format` 互斥**：后者只收 libsndfile 名（wav…），
    `--file-format=s16le` 直接 `Unknown file format` 退出且不出文件。正解 =
    `parecord --raw --format=s16le --rate=48000 --channels=N`。
11. **PA 源静音 = 录到全零**（`pactl list sources` 看 `Mute: yes`）：12-12 全新装机上 Mic1 源
    处于静音（`~/.config/pulse/*device-volumes.tdb` 04:37:45 写入，装机后产生）；裸 ALSA
    `arecord` 不受影响，所以裸测全绿、应用层录音全零。
12. **两颗麦不能同采**：采集 PCM 两个槽位固定 = DEC0/DEC1，DEC1 的信号恒等于 DEC0 的 DMIC
    （`VA DMIC MUX1` 改了无效，DEC2 顶进槽位 1 = 数字静音）。选麦只看 `VA DMIC MUX0`
    （1=DMIC0/Mic1，2=DMIC1/Mic2）；r115 的「DEC1 镜像」正是靠这一点成立。
13. **Earpiece 在 PA 里是独立配置档 `HiFi (Earpiece, Mic1)`，不是端口**：切配置档会拆掉默认
    sink `meizu-spk`（重映射）的主 sink，所以听筒测试走混音器层
    `alsaucm set _verb HiFi set _disdev Speaker … set _enadev Earpiece`，不动 PA。
14. **CSPL `cd CAL_R_SELECTED` / `CSPL_STATE` 控件只在功放唤醒时可读**：睡态读 =
    `Operation not permitted`（amixer 只打 `; type=BYTES…values=4` 宽度行，没有 `: values=`）。
    要读先放一段流。
15. **`devpush.py` / `devpull.py` 入库是 644**，执行卡里的 `tools/devpush.py …` 会
    `Permission denied`——一律 `python3 tools/devpush.py …`（upgrade.sh 本来就是这么写的）。
17. **`alsaucm set _disdev <dev>` 在独立进程里是静默空操作**（它不认 PulseAudio 启用的
    设备，也不报错）：12-12 实锤，关完 `SPK AMP Enable Switch` 仍 `on`，「只测听筒」变成
    扬声器+听筒一起响。隔离一路只能显式 `amixer cset` 该功放的 AMP 开关并回读确认。
18. **听筒走保护 DSP 会被限幅器封顶**：现行 Earpiece verb（SPK 模式 + 升压 + rcv-music
    调音）下，流音量 20%→100% 只有短促音变响、持续语音被压住（用户耳判 + 麦录电平不随
    档位走）。原厂通话用 `Amplifier Mode=RCV` + `DACPCM=ASP_RX1` 直通（素材
    `flyme-forensics-20261205/mix-voicecall.txt`）；绕 DSP 属「严禁直驱」范围，逐案请示。
19. **音量刻度别跨驱动比数字**：stock 驱动 `Digital PCM Volume` 用户态 u ↔ 硬件寄存器
    `(u + 0x4CF) & 0x7FF`（SX 型），fork 是 S 型（bits[10:1] 二补码半 dB）⇒ stock `817` =
    0 dB = fork `409`，stock `913` = +12 dB = fork `457`；fork `Analog PCM Volume` 0..3 ≡
    stock `AMP PCM Gain` 10/13/16/19 dBV。本仓的 409/375/251 是 fork 刻度。
16. **devsh 会话里看命令的 stderr 不可靠**：`parecord`/`awk` 的报错可能整段吞掉，只剩「没输出」。
    关键命令显式 `2>&1` 或把 stderr 落文件再回读，否则只能看到症状（脚本首跑就吃了这个亏）。
