> 📚 2026-12-28 归档。仅保留当时的记录和测试方法。当前版本见[清单](../../MANIFEST.md)，操作以[项目指南](../../AGENTS.md)为准。

# 接手包 · 待办清单（2026-12-12 交接快照）

> **用法**：全文可直接贴给 GPT；有仓库访问权的 agent 也按这份接手。
> **性质**：交接日的快照 = 待办全量 + 接手须知。之后的活区仍是 `AGENTS.md`「下会话入口 / 候补池」
> 与 `docs/TECH-DEBT.md`；与本文件冲突以它们为准。接手方首轮收官时把本文件移进 `docs/archive/`。
> **路径约定**：`<工作区根>` = `config.sh` 的 `NURA_WORK`；「设备包」= pmaports
> `device/downstream/device-meizu-meizu20/`（`<工作区根>/pmos_linux/pmos/pmaports`）。

> **⚠ 2026-12-14 更新（晚于本快照，冲突处以本块 + AGENTS「下会话入口」为准）**：
> ① **手机已刷回 Marathon `26121102`**；音频两件改经 Marathon 推进：先同步 r115/r116 已验证的
> 双单声道 + 听筒保护链工作点到 Marathon、核对 WoWLAN、合成候选构建 → 用户刷机后采麦样本 + 复听听筒
> → RTC/电源键唤醒、应用层录音、整机审计等 Nura 回装再验。P0-1/P0-2 的技术细节与验收判据不变。
> ② **MM r3 孤儿 apk 已隔离 + 重索引**（本地仓主包只剩 r2）——P1-3 第一项已办结；
> **iio 审计期望已放宽**（当前 init 对应子包 + udev）——P1-3 第二项已办结。
> ③ pmbootstrap 3.13.0（work dir 迁 version 9）；nura 官方包树抓取至 `4f98e6c`（与 meizu20 分支合并
> = 210 冲突，现行构建继续用 meizu20 分支）。④ 候补顺序重排（AGENTS「候补安排」表：#1 = 干净机首航）。
> ⑤ 未推 = nura `904dd6b…99ccaa5` + pmaports r116 一笔（fork / Mu / tools 已同步）。
> ⑥ 12-14 文档蒸馏：pmos 主档已压到 `docs/history/agents-history-20261212-agents-distill.md` 之上
> 的新版；本仓旧主档全文 = `docs/AGENTS-ARCHIVE-20261214.md`；CI 坑独立成 `docs/CI-PITFALLS.md`。

## 0. 三十秒版

- **下一轮主件 = 音频两件**（① 听筒够响——开工先要用户许可；② 录音增益——约用户 30 秒语音），
  12-14 起经 Marathon 候选构建推进（见上方更新块）。其余一律不动，等用户点名。
- **三个永远要用户点头的动作**：绕过音频保护 DSP、推送/发布、刷红线分区。
- **当前未解决的用户症状**：听筒声音小、录音声音小。两个都已定因，都还没修。

## 1. 现状（12-12 快照；现势见顶部更新块）

**机器上（m2381，12-12 = Nura 最后一次装机）**

| 件 | 现值 |
|---|---|
| 内核 | `#185`（r184，fork `198938488d30`） |
| 设备包 | r116 = r115 + `meizu-audio-route.sh` 哨兵修复（12-12 装机验证） |
| ESP / Mu | v136（recovery_a 读回 `22ebd474`）/ mu-r178（boot_b 读回 `a3f7a426`，须按镜像字节数读前段） |
| rootfs | r184 plasma 全新件（`3bdef7de`，12-12 重刷） |
| 其它 | fw r5 / tools r50（GUI 为 r51b sideload）/ MM 1.25.95-r2 / iio 3.9-r8 / prox-guard 启用 / `failed=0` |
| 发布面 | Release r184（12-10 上线；r131 为上一版） |
| 手工态（重刷即失） | 用户已在 Plasma 关掉自动挂睡；PA 的 Mic1 源静音已手动解除 |

**各仓（12-12 用 `git ls-remote` 实查）**

| 仓 | 分支 | 本地 | 未推 |
|---|---|---|---|
| nura（本仓） | `master` | `efcc0a9`+ | 一串（见顶部更新块 ⑤） |
| pmaports | `meizu20` | `8f8bb4c` | 1 笔：r116 |
| 内核 fork / Mu / tools | — | — | 0（已同步） |

本地的远程跟踪引用是陈旧的（`git status` 会多报 ahead）。判推送状态只认 `git ls-remote <remote> <分支>`。

**设备通道**

- USB：`tools/devsh.py '<命令>'`（root devshell，只绑 USB 网卡）；推文件用 `python3 tools/devpush.py <文件>`
  （入库权限 644，直接执行会 Permission denied）；顺序照执行卡 §6。
- Wi-Fi：`ssh user@192.168.10.248`，密码 `1234`，root 用 `echo 1234 | sudo -S`。

## 2. 待办清单

### P0 — 音频两件（12-14 起经 Marathon 候选构建推进）

两件的完整技术细节在 `docs/audio-boot-r115-card-20261212.md` §6 / §8.3 / §8.4。

#### P0-1 听筒够响

- **定因**：现行听筒路径是 SPK 功放模式（升压开）+ 19 dBV + 保护 DSP（rcv-music 调音）+ 数字 −8.5 dB，
  持续语音被 CSPL 限幅器封顶，数字音量再高只是压得更狠。证据 = 五档梯度（20→100%）用户耳判
  「报档短鸣逐档变响，语音像被压下去」；Mic1 录到的峰值 −63.9 / −57.4 / −44.9 / −47.8 / −38.1 dBFS，不随档位线性走。
- **修法**：Earpiece verb 改原厂通话形态 —— `Amplifier Mode=RCV` + `DACPCM Source=ASP_RX1`（直通，不经保护 DSP）
  + 数字 0 dB + AMP 13 dBV。原厂真值 = `meizu20-m1/flyme-forensics-20261205/mix-voicecall.txt`。
- **门**：这等于绕过保护 DSP 驱动 CS35L45，属「严禁直驱扬声器」硬禁令范围。
  **开工第一句向用户要这一条的逐案许可。** 没拿到就不动听筒，只做 P0-2。

拿到许可后的步骤（Nura 侧；Marathon 侧 = 同步 UCM 改法给对方线，分工见 AGENTS「带话」节）：

1. 改 `HiFi.conf` 的 `SectionDevice."Earpiece"`（L92–125）。fork 里该控件枚举是 `SPK` / `RCV`
   （`sound/soc/codecs/cs35l45.c` L958–966），带前缀后的全名以机上 `amixer controls` 为准。
2. 改 `meizu-audio-route.sh` 的回钉循环（L340–392，每 30 秒跑一次、共 20 次）。它在两处会把 RCV 拉回旧形态，
   RCV 模式下都要跳过 RCV（SPK 一侧照旧不动）：
   - L343 `"RCV:375"`：RCV 数字音量回钉到 375。执行卡没提这一处，是读本文件时看代码发现的，未上机验证。
   - L360–368：DACPCM 哨兵把 RCV 拉回 `DSP_TX1`（执行卡 §8.3 已记）。
3. `script/build-device.sh --bump-device`（r116 → r117），apk 腿装机，重启，请用户贴耳听。
4. 用户判够响且不破音才算过；不过就退回 375/3 并如实报。

护栏与已知坑：

- RCV 模式自带硬件包络（关升压 + FORCE_LV + 关 DRE + 增益锁 13 dBV）。仍然从低数字音量起步、短时，往 0 dB 爬。
- 只改 Earpiece verb。Speaker verb 里的 RCV（音乐场景，375/3 + DSP）不动，保护固件与校准值（9599 / 8626）不拆。
- 刻度换算：fork 刻度 dB = −102.25 + 0.25 × 值（409 = 0 dB，457 = +12 dB）；fork `Analog PCM Volume` 0..3
  等于 stock `AMP PCM Gain` 10 / 13 / 16 / 19 dBV。这是读两边内核 soc-ops 推出来的，**没上机读寄存器验证**。
- 改完后 `tools/audio/earpiece-ladder.sh` 会按设计拒出声（它的护栏要求 FW=9/9、DACPCM=3/3），耳判改用实际播放，
  或把 PA 配置档切到 `HiFi (Earpiece, Mic1)`。
- `alsaucm set _disdev` 在独立进程里是静默空操作。要只听听筒，显式关 `SPK AMP Enable Switch` 并回读确认。

#### P0-2 录音增益

- **定因**：原厂录音的硬件 DEC 增益是 0 dB（值 84），音量靠 ADSP 软件处理补；我们没有这层，现役 +6 dB（值 90）。
  `VA_DEC0/1 Volume` 取值 0..124 对应 −84..+40 dB，线性。
- **门**：需要用户在机旁约 30 秒。

步骤：

1. 约好时间后跑取样脚本（两短鸣 → 正常说 10 秒 → 一长鸣 → 两短鸣 → 大声说 8 秒 → 一长鸣）。Mic1、Mic2 各一遍：

   ```sh
   tools/devsh.py 'rm -f /tmp/mt.sh; (nc -l -p 9 > /tmp/mt.sh) >/dev/null 2>&1 &'
   python3 tools/devpush.py tools/audio/mic-takes.sh
   tools/devsh.py --wait 45 'sh /tmp/mt.sh 1; rm -f /tmp/mt.sh'     # 参数 1|2 = Mic1|Mic2
   ```

2. 判读：正常说话的语音 RMS 落在 −30 ~ −20 dBFS；大声段峰值 < −3 dBFS 且 `clips=0`。
   不达标就按差值加增益再取一轮（纯数字缩放，差多少 dB 加多少 dB）。
3. 把定值写进 `HiFi.conf`：Mic1 的 L144–145、Mic2 的 L172–173，`VA_DEC0 Volume` 与 `VA_DEC1 Volume` 共四处。
   DEC0 与 DEC1 必须同值，r115 的双单声道靠 DEC1 镜像 DEC0 才成立。
   `meizu-audio-route.sh` 不钉 DEC 音量（L196–198 只钉 DEC0 on / DMIC MUX0 / DEC0 MUX），不需要同步。
4. bump、装机、重启，然后用应用层（经 PulseAudio）录一段复核。别只用裸 ALSA：PA 源静音时应用层全零而裸测全绿。

边界：两颗麦不能同采（已判负，执行卡 §8.5）。这一件只调增益，不要再试双麦或声道映射。

#### P0 两件共用的操作要点

- P0-1 没获准时，P0-2 单独 bump 成 r117；获准则两件合一个 r117。
- apk 升级只换文件、不重启进程，装完必须重启才生效。
- 装机 = `script/upgrade.sh --skip-esp`（apk 腿）或 devsh 里 `apk add`；细节见 `docs/UPGRADE.md`。
- 装完跑一键验收 `script/device-audit.sh`。先 `export NURA_WORK=<工作区根>`，否则沙箱里一片假 FAIL。
- pmbootstrap 相关命令在沙箱里必须走 systemd-run（`AGENTS.md` 工程规则 1）；等构建用单个后台脚本盯 apk 落盘（规则 14）。

### P1 — P0 收官时顺手做（都不需要用户在场）

1. **定版三处对拍**：`config.sh` 的 `REL_DEVICE_PKGREL`、`MANIFEST.md` 现役表、`AGENTS.md` 现态。
2. **文档收尾**：音频执行卡头部补 ✅ 状态行后 `git mv` 进 `docs/archive/`；本文件一并归档；
   `AGENTS.md`「下会话入口 ⓪」改写。
3. ~~`device-audit.sh` 的两项 FAIL~~ **✅ 已办结（12-14）**：MM r3 孤儿已隔离 + 重索引；iio 期望已放宽。
4. **PA 麦克风源静音复查**：`pactl list sources` 看 Mic1 源是否又 `Mute: yes`。
   12-12 在全新装机上出现过，用户说不是自己关的。复发就抓触发者（嫌疑：Plasma 的 `mic_mute` 全局快捷键）并做成包级修复。
5. ~~给 Marathon 线的回执~~ **✅ 已进入执行（12-14）**：音频两项随候选构建同步中（AGENTS「带话」节）。

### P2 — 发布面前置，或等用户窗口

1. **推送**（窗口 = 用户，不自行推）：nura 未推一串 + pmaports r116 一笔，再加之后的新提交。
   pmaports 推送显式用 `github` remote（`origin` 是上游官方 GitLab）并走 SSH。
2. **全新装机「挂睡后唤不醒」一例**（`docs/TECH-DEBT.md` §四 #17）——**发布面未解**，已入候补安排当前轮。
   用户关掉自动挂睡是用户级设置，**别的机器刷 r184 仍会自动挂睡**。
   去掉条件 = 在全新 rootfs 上，RTC 唤醒（`rtcwake -m freeze -d /dev/rtc1 -s 30`）与电源键唤醒各实测通过一次。
3. **下个 Release**（时机 = 用户拍板）：r184 发布镜像带两处已知病，装设备包 r115 及以上即愈：
   (a) 全新装机 `meizu-wowlan` 白等 90 秒（开机 102 秒 → 36.6 秒）；(b) 上一条。
   下个发布轮重打 rootfs 时自然带入；云构建的坑 = `docs/CI-PITFALLS.md`。
4. **传感器就绪门白等 20 秒**（执行卡 §8.7）：ADSP 4 秒起、传感器 17 秒就绪、门 29 秒才放行，改成立即轮询可再省约 10 秒开机。
   属开机关键路径，单独一轮做（候补安排「外部条件」行）。

### P3 — 候补池

**唯一活区 = `AGENTS.md`「候补池·候补安排」表**（2026-12-14 排序：#1 干净机首航 → #2 相机 → #3 屏灭功耗对照
→ #4 GNSS 分星座 → #5 灯效与文档；外部条件/按问题复现/独立立项各行见表）。小件细则 = `docs/TECH-DEBT.md` §四。

### P4 — 长期挂起，等外部条件

- **7.4 rebase**（等正式版；rc 期不预演、不改 fork）。拼车件清单 = AGENTS 候补池。
- **mkinitfs 3.x 升级轮**（`docs/TECH-DEBT.md` §四 #16）；**通话灭屏、单 call 域**（等 IMS）；
  **音质残面**（等右喇叭换件）。
- **技术债在册项**（`docs/TECH-DEBT.md` §一）：TD-01 / TD-02 / TD-05 / TD-07 / TD-13。
- **判负挂候补**：zram lz4（`swapoff` EINVAL）；空闲降刷新率；自动亮度 claim 竞态。
- **其它**：Gunyah VM 通道（用户「以后再说」）；Waydroid 复燃；蜂窝 S3 贵路。

## 3. 不要做的事

- **硬禁令**（单一出处 = pmos_linux 主档「硬性禁令」+ FLASHING §8 + 本仓 AGENTS 工程规则 5）：严禁直驱扬声器 /
  振动马达；不擦 persist/modemst；只碰 boot_b/recovery_a；fastboot 单通道；`/dev/mem` 直写 LPASS = 整机复位；
  APSS WDT Linux 侧碰不得。
- **已判负勿重投**（全文 = `docs/TECH-DEBT.md` §三 NO-GO 表，带复燃条件）：音频侧 = 两麦同采、
  PipeWire 声道映射、UCM 映射键、`alsaucm _disdev` 隔离、drop-in 空赋值清依赖；其它 = DP 输出、KVM/Gunyah、
  上游化、相机猜参数、0x25 取卫星信息、运行中 rmmod ath12k。
- **长期裁定勿再上报**：AutoSuspend 保持关；120→60 Hz 不评估；7.4 rebase 等正式版。
- **取证纪律** = 本仓 AGENTS「现态·取证纪律」段（clk_summary / dpms / 拔线静默 / 相机间隔 / qmicli）。
- **下一轮明确不碰**（用户 12-12）：验证性 soak、引导式大脚本、开机提速（含传感器就绪门）。

## 4. 工作纪律

**已入主档**：`AGENTS.md` 末节「协作纪律」（用户历次纠偏合辑：汇报克制 / 长操作先交代 / 先查证再动手 /
一切从简 / 修法优先标准形态 / 逆向优先 / 连败即停 / 开工时机归用户 / 时间线优先）。
操作类规矩 = `AGENTS.md`「本仓工程规则」16 条 + `docs/CI-PITFALLS.md`。接手方首轮开工前把这两处读完即可，
本节不再重复。

## 5. 接手先读（按序）

| 顺序 | 读什么 | 为什么 |
|---|---|---|
| 1 | 本文件（含顶部 12-14 更新块） | 待办与纪律 |
| 2 | `AGENTS.md` | 现态、下轮顺序、候补安排表、工程规则、协作纪律 |
| 3 | `docs/audio-boot-r115-card-20261212.md` §6 / §8 | 音频两件的全部技术细节 |
| 4 | pmos_linux 私有仓 `AGENTS.md`：「硬性禁令」「交互通道与操作纪律」「长命令与后台任务」 | 硬规则的单一出处 |
| 5 | `docs/TECH-DEBT.md` + `docs/CI-PITFALLS.md` | 技术债、NO-GO、云构建坑 |
| 6 | 动手前按需：`docs/UPGRADE.md`、`docs/FLASHING.md`；音频看 `docs/AUDIO-METHOD.md`、`docs/CS35L45-DSP-RE.md` | 操作手册 |

原厂音频真值：`meizu20-m1/flyme-forensics-20261205/mix-voicecall.txt`（通话）、`mix-recording.txt`（录音）、
`mix-playing.txt`（音乐）。战役叙事全量：pmos_linux `docs/meizu20/experiment-log.md`（按轮次号 grep）。
