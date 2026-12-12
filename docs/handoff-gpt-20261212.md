# 接手包 · 待办清单（2026-12-12 交接快照）

> **用法**：全文可直接贴给 GPT；有仓库访问权的 agent 也按这份接手。
> **性质**：交接日的快照 = 待办全量 + 接手须知。之后的活区仍是 `AGENTS.md`「下会话入口 / 候补池」
> 与 `docs/TECH-DEBT.md`；与本文件冲突以它们为准。接手方首轮收官时把本文件移进 `docs/archive/`。
> **路径约定**：`<工作区根>` = `config.sh` 的 `NURA_WORK`；「设备包」= pmaports
> `device/downstream/device-meizu-meizu20/`（`<工作区根>/pmos_linux/pmos/pmaports`）。

## 0. 三十秒版

- **下一轮只做两件**：① 听筒够响（开工先要用户许可）；② 录音增益（约用户 30 秒语音）。
  其余一律不动，等用户点名。这是用户 2026-12-12 收官时明确定的（执行卡 §8.10）。
- **三个永远要用户点头的动作**：绕过音频保护 DSP、推送/发布、刷红线分区。
- **当前未解决的用户症状**：听筒声音小、录音声音小。两个都已定因，都还没修。

## 1. 现状

**机器上（m2381，2026-12-12）**

| 件 | 现值 |
|---|---|
| 内核 | `#185`（r184，fork `198938488d30`） |
| 设备包 | r116 = r115 + `meizu-audio-route.sh` 哨兵修复（12-12 装机验证） |
| ESP / Mu | v136（recovery_a 读回 `22ebd474`）/ mu-r178（boot_b 读回 `a3f7a426`，须按镜像字节数读前段） |
| rootfs | r184 plasma 全新件（`3bdef7de`，12-12 重刷） |
| 其它 | fw r5 / tools r50（GUI 为 r51b sideload）/ MM 1.25.95-r2 / iio 3.9-r8 / prox-guard 启用 / `failed=0` |
| 发布面 | Release r184（12-10 上线；r131 为上一版） |
| 手工态（重刷即失） | 用户已在 Plasma 关掉自动挂睡；PA 的 Mic1 源静音已手动解除 |

**各仓（2026-12-12 用 `git ls-remote` 实查）**

| 仓 | 分支 | 本地 | 远端 | 未推 |
|---|---|---|---|---|
| nura（本仓） | `master` | `efcc0a9` | `3628393` | 3 笔：`904dd6b` / `b323dae` / `efcc0a9`（+ 本文件） |
| pmaports | `meizu20` | `8f8bb4c` | `1717e13` | 1 笔：r116 |
| 内核 fork | `meizu20-t4b` | `198938488d30` | 同 | 0 |
| Mu | `meizu20-mars-port` | `6d6d7a4c` | 同 | 0 |
| meizu20-tools | `master` | `f870fba` | 同（tag `v0.2.0-r51` 在位） | 0 |

本地的远程跟踪引用是陈旧的（`git status` 会把 pmaports 报成领先 10 笔、内核 4 笔）。
判推送状态只认 `git ls-remote <remote> <分支>`。

**设备通道**

- USB：`tools/devsh.py '<命令>'`（root devshell，只绑 USB 网卡）；推文件用 `python3 tools/devpush.py <文件>`
  （入库权限 644，直接执行会 Permission denied）；顺序照执行卡 §6。
- Wi-Fi：`ssh user@192.168.10.248`，密码 `1234`，root 用 `echo 1234 | sudo -S`。

## 2. 待办清单

### P0 — 下一轮只做这两件

两件的完整技术细节在 `docs/audio-boot-r115-card-20261212.md` §6 / §8.3 / §8.4。

#### P0-1 听筒够响

- **定因**：现行听筒路径是 SPK 功放模式（升压开）+ 19 dBV + 保护 DSP（rcv-music 调音）+ 数字 −8.5 dB，
  持续语音被 CSPL 限幅器封顶，数字音量再高只是压得更狠。证据 = 五档梯度（20→100%）用户耳判
  「报档短鸣逐档变响，语音像被压下去」；Mic1 录到的峰值 −63.9 / −57.4 / −44.9 / −47.8 / −38.1 dBFS，不随档位线性走。
- **修法**：Earpiece verb 改原厂通话形态 —— `Amplifier Mode=RCV` + `DACPCM Source=ASP_RX1`（直通，不经保护 DSP）
  + 数字 0 dB + AMP 13 dBV。
- **门**：这等于绕过保护 DSP 驱动 CS35L45，属「严禁直驱扬声器」硬禁令范围。
  **开工第一句向用户要这一条的逐案许可。** 没拿到就不动听筒，只做 P0-2。

拿到许可后的步骤：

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
  当前基线 22 PASS / 2 FAIL，两项 FAIL 见 P1-3。
- pmbootstrap 相关命令在沙箱里必须走 systemd-run（`AGENTS.md` 工程规则 1）；等构建用单个后台脚本盯 apk 落盘（规则 14）。

### P1 — P0 收官时顺手做（都不需要用户在场）

1. **定版三处对拍**：`config.sh` 的 `REL_DEVICE_PKGREL`、`MANIFEST.md` 现役表、`AGENTS.md` 现态。
2. **文档收尾**：音频执行卡头部补 ✅ 状态行后 `git mv` 进 `docs/archive/`；本文件一并归档；
   `AGENTS.md`「下会话入口 ⓪」改写。
3. **`device-audit.sh` 的两项 FAIL**（12-12 在册，未处理，非本轮改动所致）：
   - modemmanager 孤儿 apk：本地包仓多一个 `modemmanager-…-r3.apk`（12-08，只有主包、无子包），而 pmaports 源是 r2，
     本地打 rootfs 时会被版本选举选中。来源不明。处理办法 = `AGENTS.md` 规则 9 的三件套（删 apk + 重索引 + sweep）。
   - 「iio 三子包齐装」期望偏严：systemd 镜像本来就不装 openrc 子包。可把审计脚本在 systemd 镜像上放宽为 systemd + udev。
4. **PA 麦克风源静音复查**：`pactl list sources` 看 Mic1 源是否又 `Mute: yes`。
   12-12 在全新装机上出现过，用户说不是自己关的。复发就抓触发者（嫌疑：Plasma 的 `mic_mute` 全局快捷键）并做成包级修复。
5. **给 Marathon 线的回执**（执行卡 §7，可发）：双单声道修法、听筒结论、哨兵修复、`meizu-wowlan` 依赖坑。
   带话不等于推送授权。

### P2 — 发布面前置，或等用户窗口

1. **推送**（窗口 = 用户，不自行推）：本仓 `master` 3 笔 + pmaports `meizu20` 的 r116 一笔，再加之后的新提交。
   pmaports 推送显式用 `github` remote（`origin` 是上游官方 GitLab）并走 SSH。
2. **全新装机「挂睡后唤不醒」一例**（`docs/TECH-DEBT.md` §四 #17）——**发布面未解**。
   r184 全新 rootfs 首次开机约 16 分钟空闲进入 s2idle 后，电源键唤不醒，用户强制重启。原因未查明，之后既未复现也未排除。
   用户关掉自动挂睡是用户级设置，**别的机器刷 r184 仍会自动挂睡**。
   去掉条件 = 在全新 rootfs 上，RTC 唤醒（`rtcwake -m freeze -d /dev/rtc1 -s 30`）与电源键唤醒各实测通过一次。
   时点 = 下个 Release 之前，或用户重新启用挂睡之前。
3. **下个 Release**（时机 = 用户拍板）：r184 发布镜像带两处已知病，装设备包 r115 及以上即愈：
   (a) 全新装机 `meizu-wowlan` 白等 90 秒（开机 102 秒 → 36.6 秒）；(b) 上一条。
   下个发布轮重打 rootfs 时自然带入；云构建的五个坑见 `AGENTS.md` 规则 10。
4. **传感器就绪门白等 20 秒**（执行卡 §8.7）：ADSP 4 秒起、传感器 17 秒就绪、门 29 秒才放行，改成立即轮询可再省约 10 秒开机。
   属开机关键路径，单独一轮做。用户已明示下一轮不碰。

### P3 — 候补池（点名制，用户点名才开；顺位从上到下）

| 项 | 入口 |
|---|---|
| 相机残面 | GD2 + 5E9 在 GUI 里红绿互换；5E9 的 CFA 眼判；AE/AWB yaml 四颗同治；GN5 自动对焦。GUI 取证必须用户在场 |
| 音频残面 | 客观面（等响度 + IMD，安静窗）+ 耳判 + S4 集成清单。挂右主喇叭售后换件（现喇叭有物理损伤，会污染耳判） |
| GNSS 卫星块解 | 推荐修法 = MM 补丁全 mask + 解厂商 0xe6 + 合成 `$GSV` 进 NMEA；备选 = GUI 开页时会话接管。`AGENTS.md`「既留存议题 ②'」 |
| 功耗方案对标 Marathon（doze） | 未取证、未量测。立项第一步 = 同条件 A/B（屏灭空闲窗，设备侧 `systemd-run` 自治计量，宿主全程静默） |
| 灯效两件 | `flow` 帧间插值；`alternate` 撤 `sleep_spin`（`docs/TECH-DEBT.md` §四 #15） |
| 文档蒸馏 | 蜂窝 CELLULAR-METHOD、ADSP HEXAGON-METHOD |
| 干净机首航 | 第二台机器或容器从零 setup → build → flash 跑通一次（Phase-2 发布面的最后判据） |
| 新驱动素材件 | IR 驱动 / NFC（st21nfc）/ EVA 视频编码 / 马达全表平移（直驱禁令在先）/ 抬起亮屏 / Aicy 本地 TTS / 指纹 qbt（本体未定位）。素材在 `meizu20-m1/m2381-gki-modules-src/` |
| 内核 config 顺手项 | `CONFIG_SECURITY_LANDLOCK` 未开；`xfs.ko.zst`（713 KiB）是否还需要。`CONFIG_BTRFS_FS=m` 用户明示保留，不可裁 |
| 候补小件 | `docs/TECH-DEBT.md` §四：#6 devselfcheck 判读器适配新版 iw；#8 s2idle 睡中拔线硬复位 3/3；#10 `temp.json` 刷屏根治（解码器支持 >256B 输入缓冲）；#12 libcamera 冷启首开 EBUSY；#14 r163 首刷后全通道黑自愈 |

### P4 — 长期挂起，等外部条件

- **7.4 rebase**（等正式版；rc 期不预演、不改 fork）。届时拼车件：UFS lane-clk 引用泄漏修复随上游带入；
  可归还项 = pcie `#iommu-cells`、q6apm 守卫、fastrpc vmid 合成、UFS lane-clk；上游未修的勿删
  （ath12k 单 pdev 0012 三件、`no_console_suspend`、RPMH TCS 回收、battmgr 单位）。
- **mkinitfs 3.x 升级轮**：3.x 起 rootfs 会带 `no-firmware.conf` 拉黑 `qcom_q6v5_pas`，ADSP / modem 全不起。
  升级 mkinitfs 的那个轮次必须同轮处理（`docs/TECH-DEBT.md` §四 #16）。
- **通话灭屏、单 call 域**：等 IMS。
- **技术债在册项**（`docs/TECH-DEBT.md` §一）：TD-01 `no_console_suspend` 保险件（等上游修复）；
  TD-02 ath12k 0012 carry（等上游合入）；TD-13 充电阈值写读恒 0（候补）；TD-05 apk 腿 `--allow-untrusted`；
  TD-07 ESP 同号异字节。
- **判负挂候补**：zram lz4（`swapoff` EINVAL）；空闲降刷新率；自动亮度 claim 竞态。
- **其它**：Gunyah VM 通道（用户「以后再说」）；Waydroid 复燃；蜂窝 S3 贵路。

## 3. 不要做的事

**硬禁令**（单一出处 = pmos_linux 主档「硬性禁令」与 `docs/FLASHING.md` §8，这里只是提醒）

- 严禁直驱扬声器、严禁直驱振动马达。绕过 DSP 保护链（CSPL）或芯片保护直接驱动输出 = 禁止；
  诊断确需旁路时逐案请示用户，且低电平、短时、限幅护栏在先。
- 不执行 `flash_all_lock`；不擦 `persist` / `modemst1` / `modemst2`；不刷 `picasso` / `lmi` / `phoenixin`；
  不降级 xbl / abl / tz / modem。
- 写分区只碰 `boot_b` 和 `recovery_a`；xbl / abl / tz / modem / dtbo_b / super / modemst / persist 永不碰。
  `fastboot boot` 不可用；fastboot 单通道，两侧刷写互斥。
- `/dev/mem` 直写 LPASS 宏 = 整机复位；APSS WDT（`0x17c10000`）在 Linux 侧碰不得。

**已判负，勿重投**（全文 = `docs/TECH-DEBT.md` §三）

- 音频：两颗麦同采；PipeWire `audio.position=[FL NA]`；UCM 声道映射键（这条栈没有）；`alsaucm set _disdev` 隔离；
  drop-in 里用空赋值清依赖。
- 其它：DP 输出（fsa4488 未焊）；KVM / Gunyah（占 EL2）；上游化；相机猜参数；用 `0x25` 取卫星信息；
  运行中 rmmod / insmod ath12k。

**长期裁定，勿再上报**：AutoSuspend 保持关（用户手动取舍）；120→60 Hz 不单独评估；7.4 rebase 等正式版。

**取证纪律**

- 空闲与功耗取证禁读 `clk_summary`（自扰动）；灭屏只用 `kscreen-doctor --dpms off/on`（带 `env -u DISPLAY`）。
- 拔线功耗窗内宿主禁轮询 SSH（10 秒一次会注入约 +107 mW）；用设备侧 `systemd-run` 自治，宿主静默后单次收数。
- 相机单发间隔 ≥10 秒（连发会触发看门狗复位）。LOC 取证禁 `qmicli` 单发。
- 临时 systemd 单元不得 `After=` plasma-mobile 或 graphical 侧的任何东西（成环后 systemd 会删掉桌面的启动任务）。
  要等 PulseAudio 就在脚本里轮询 `pactl info`。重启前查 `journalctl -b | grep "ordering cycle"`。
  测量结果突然变坏，先查自己刚挂的探针。

**下一轮明确不碰**（用户 2026-12-12）：验证性 soak、引导式大脚本、开机提速（含传感器就绪门）。

## 4. 工作纪律（用户历次纠偏，接手先读）

**沟通**

- 汇报克制：不夸大、不一惊一乍；有实质进展才说进展，没有就说没有；少废话。（2026-09-23）
- 长操作前一句话交代：在干什么、要多久、需不需要用户在场。超过约半分钟又没交代的操作，在用户眼里就是跑偏。（2026-12-12）
- 用户给了症状，就走最短的直接修法路径。验证性 soak、给用户用的引导式大脚本、顺手的探针都算旁支，要做先问。（2026-12-12）
- 轮次开工时机归用户：交接落盘并提交后就停，不顺势开下一轮。排好了计划不等于现在开工。（2026-10-02）
- 用户说「故障前最后动过什么」的时间线，当作第一待验假设；先比时间线，再做静态分析。（2026-09-07）

**判断**

- 先查证再动手；能读回就不推断（刷写成败看 dd 读回；设备在不在看重复采样加多判据）。
  单次空采样、间接旁证都不得当结论，更不得据此改代码或开始构建。（2026-09-26 / 09-27）
- 一切从简：有已验证配方直接复用；基础事实用最便宜的动作先实测；一次性实验不写脚本。（2026-10-01）
- 修法优先上游或标准形态（DT 属性、既有 API、内核既有序列），不造专用胶水；偏离标准时在文档里写明原因。（2026-11-27）
- 硬件 bring-up 参数能逆向就逆向（stock bin / FDT / 固件），禁止猜。（2026-11-21）
- 连败两三轮就停，向用户给出「换实证通道 / 补装备 / 放弃里程碑」的选项，不自行加轮次。
  用户的反例追问（「为什么别的机型行」）当作线索认真拆。（2026-09-21）

**操作**

- commit 不 push。推送、发布、刷写、新轮次开工都等用户窗口。带话信里的请求不等于推送或发布授权。
- 等待脚本化：长构建、安装、发布用一个自包含的后台脚本盯最终产物（判据带新鲜度），只发起一次、收一次结果。
  不反复 peek，不建多个等待器。（2026-12-06）
- 新的发布或打包脚本先带 `--dry-run` 干跑；编译与验证走正式管线，不手搓裸 chroot。（2026-12-06）
- 每轮收官做文档清理：三处对拍、死卡归档、仓根清扫、commit 信息带回执。（2026-11-06）
- 灭屏纪律只对无人值守任务适用，用户在场无须灭屏；无人值守任务须与用户共同安排。（2026-10-02）
- DTS 变更类刷写（boot_b 的 Mu + ESP 腿）已授权无人值守自刷；apk 腿本来可独立做；红线分区永不碰。（2026-11-20）
- 公开仓不带取证图片、raw、宿主 home 绝对路径，以及坐标、序列号、MAC 等隐私串。（2026-11-29 / 12-01）

## 5. 接手先读（按序）

| 顺序 | 读什么 | 为什么 |
|---|---|---|
| 1 | 本文件 | 待办与纪律 |
| 2 | `AGENTS.md` | 结构、现态、工程规则 16 条 |
| 3 | `docs/audio-boot-r115-card-20261212.md` §6 / §8 | 下一轮的全部技术细节 |
| 4 | pmos_linux 私有工作区仓的 `AGENTS.md`：「交互通道与操作纪律」「硬性禁令」「长命令与后台任务」三节 | 硬规则的单一出处 |
| 5 | `docs/TECH-DEBT.md` | 技术债、NO-GO、候补小件 |
| 6 | 动手前按需：`docs/UPGRADE.md`、`docs/FLASHING.md`；音频看 `docs/AUDIO-METHOD.md`、`docs/CS35L45-DSP-RE.md` | 操作手册 |

原厂音频真值：`meizu20-m1/flyme-forensics-20261205/mix-voicecall.txt`（通话）、`mix-recording.txt`（录音）、
`mix-playing.txt`（音乐）。战役叙事全量：pmos_linux `docs/meizu20/experiment-log.md`。
