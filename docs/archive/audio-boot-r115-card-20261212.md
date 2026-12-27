> 📚 2026-12-28 归档。仅保留当时的记录和测试方法。当前版本见[清单](../../MANIFEST.md)，操作以[项目指南](../../AGENTS.md)为准。

# 执行卡 · 音频两项（Marathon 带话）+ 全新装机开机回归（2026-12-12）

> 状态：**进行中（2026-12-12 晚第二次交接）**——r115 音频面在 Nura 全新开机复测通过（§8.1）；
> 旁支修复 r116（route.sh 哨兵假阳性）已装机验证（§8.6）。**用户仍报「听筒声音小 / 录音声音小」**：
> 听筒定因 = 现行路径被保护 DSP 限幅器封顶，够响须改原厂通话形态（绕 DSP，**待用户点头**，§8.3）；
> 录音增益待用户语音实测（§8.4）。下轮从 §6 接着走。
> 背景与量测原始数据见本文 §2/§3；硬规则在 AGENTS.md，本文不复述。

## 1. 本轮改了什么（pmaports `device/downstream/device-meizu-meizu20`，pkgrel 113 → 115）

| 文件 | 改动 | 为什么 |
|---|---|---|
| `HiFi.conf` | `Earpiece` verb：RCV Digital 251→**375**、Analog 1→**3** | 旧点比 Speaker verb 里同一颗 RCV 低 37 dB |
| `HiFi.conf` | `Mic1`/`Mic2`：加 `VA DEC1 MUX=0`、`VA DMIC MUX1=同 MUX0`、`VA_DEC1 Volume=90`、`VA_AIF1_CAP Mixer DEC1=on`（关闭序列同步） | 采集 PCM 只收 ≥2 声道，单 decimator 时右路是数字静音，单声道客户端下混固定 −6.5 dB |
| `meizu-wowlan.service` | 摘 `Wants=/After=sys-subsystem-net-devices-wlan0.device`，改 `ExecStartPre` 有界等 phy0（30s） | udev 已把网卡改名 `wlp1s0`，该设备单元永不出现，90s 超时拖住 `multi-user.target` |

未动：CS35L45 Protection 固件、DSP_TX1 路由、校准值（9599/8626）、`meizu-audio-route.sh`、采集增益（DEC0 = 90）。

## 2. 音频：定谳与量测（真机 = 本机 m2381，内核 #185，UCM 两线逐字节同哈希）

**听筒**
- `alsaucm … set _enadev Earpiece` 实测落点：RCV Digital **251**（−39.5 dB）/ Analog **1**（+13 dB）；
  Speaker verb 里同一颗 RCV = 375（−8.5 dB）/ 3（+19 dB）。差 **37 dB**。Protection 与 DSP_TX1 两边都在。
- `meizu-audio-route.sh` 的漂移回钉循环只跑 20×30s（10 分钟）就退出，之后听筒一直停在 251/1。
- 软件面：route.sh 把 `MultiMedia1 Playback Volume` 钉在 12740/65535（−14.2 dB，两线共用）；
  Marathon 测时 sink 音量 1.0、流音量 0.65（−3.7 dB）。没有发现其它衰减点。

**麦克风**
- `arecord -c 1` → `Channels count non available`：FE PCM `hw:0,2` 不接受单声道。
- 这条栈的 UCM 没有声道映射键（alsa-lib 源码无 ChanMap）；PipeWire 规则 `audio.position = [ FL NA ]`
  **无效**（单声道流不回升，还把 2 声道流搞成全零）——判负，勿再试。
- 下混损失实测（固定声源）：2 声道流左路 −31.7 / −32.4 dBFS，单声道流 −38.7 / −38.4 dBFS ⇒ **−6.5 dB**。
- 双单声道可行性（裸 ALSA）：DEC0+DEC1 接同一 DMIC 后两路一致（ch1 −32.9 / ch2 −32.9 dBFS，峰 −19.5/−19.5）。
- 增益：`VA_DEC0/1 Volume` 0..124 ↔ −84..+40 dB，现 90 = **+6 dB**；线性（90→110→124 = +20.5 / +34.1 dB）；
  纯数字缩放不改信噪比。底噪 −55.8 / −35.3 / −21.7 dBFS。**本轮未动**，等 §6 的语音三档再定。

## 3. 开机回归：定谳（r184 全新 rootfs）

| | 修前（三次开机一致） | 修后（r115 单元） |
|---|---|---|
| `multi-user.target` | 93.9 s | **22.5 s** |
| `graphical.target` | 102.1–102.4 s | **36.6 s** |
| `meizu-wowlan` | 93.5 s 才起 | 5.4 s 完成，WoWLAN `enabled` |

日志实锤：`[3.0s] Expecting device /sys/subsystem/net/devices/wlan0...` → `[4.9s] wlp1s0: renamed from wlan0`
→ `[93.1s] sys-subsystem-net-devices-wlan0.device: Job … timed out.`。

- 12-09 记录的 26.4 s 出自长期在用的开发机；全新装机为何不同**未证实**（推测那台机器网卡名/状态与全新 rootfs 有别）。
- **残留大头 = `meizu-sensors-barrier` 26 s**（5.4 s 起、31.6 s 完；`meizu-sensors-ready` 30.1 s 完；ADSP 4.4 s 已 up）。
  下一个该查的点：ADSP 起来到 sensor-ready 之间这 25 秒在等什么。`meizu-gnss-qrtr-wait` 19 s 在并行，不在关键链上。
- 同族判负记录：drop-in 里用空赋值（`Wants=` / `After=`）清不掉依赖，`daemon-reload` 后仍在；要换依赖只能整份单元盖到 `/etc/systemd/system/`。

## 4. 其它观察

- **apm 报错**（开机 9 秒 `qcom-apm … unhandled basic rsp: cmd=0x01001021` + `CMD timeout`）= MANIFEST 已登记的良性项，非回归。
- **s2idle 唤醒失败（用户确认）**：刷机后首次开机在 03:56:07（开机后约 16 分钟空闲）进入 `suspend entry (s2idle)`，之后按电源键唤不醒，用户长按电源强制重启（04:14:46 全新开机，pstore 为空）。原因未查明：是唤醒源失效还是唤醒早期挂死，没有证据区分。同晚后续 5 次开机都没撑到空闲挂睡点，未复现也未排除。
  **用户 12-12 处置**：在 Plasma 电源管理关掉自动挂睡（`powerdevilrc` `AutoSuspendIdleTimeoutSec=0`，用户级设置、不随包走——全新装机仍会自动挂睡）→ 日用不再触发，本项降级为「重新启用挂睡 / 下个发布面前」的前置项（docs/TECH-DEBT.md §二 #17）。
- **Marathon 线内核核查**：他们**未改内核源码与 config**（config 与我们逐字节同 sha `9ec5a657`；源码 = 我们 fork 的
  Release 资产 `v7.3.0_rc6-r184`；fork 远端无额外分支），只是用同一输入重编过（二进制 sha 不同）。
  他们的适配在用户态：mkinitfs 3.12.9 往 rootfs 放 `no-firmware.conf` 拉黑 `qcom_q6v5_pas`，他们用空文件盖掉。
  **Nura 不受影响**（我们是 `postmarketos-mkinitfs 2.12.2`，PAS 正常加载）。
- 刷机：三件重刷（boot_b `a3f7a426` / recovery_a `22ebd474` / userdata r184 plasma rootfs `3bdef7de`），
  读回对上；`boot_b` 须按镜像字节数读前段（分区 96 MiB、镜像 1.1 MiB，整分区 sha 必不等）。
- **r115 装机后的验收边界**：装包（`apk add`）之后没有再重启——当前这次开机跑的是与 r115 逐字节相同的
  `/etc` 临时单元（已删），`/usr/lib` 里的 r115 单元要到下次开机才第一次生效；r115 的音频改动同理
  （PulseAudio 未重启）。`verify.sh` 本轮未跑（它查的是内核/ESP/DTB 产物，本轮只动设备包）。
- **一键验收 `device-audit.sh`（须先 `export NURA_WORK=<宿主工作区根>`（见 config.sh；沙箱 HOME 不是宿主 HOME），否则沙箱里找不到本地包仓，报一片假 FAIL）**：
  22 项 PASS，2 项 FAIL，均非本轮改动所致、**均未处理**：
  1. `modemmanager` 装机 r2、本地仓多出一个 `modemmanager-…-r3.apk`（12-08 07:09，只有主包、无子包），
     而 pmaports 源码是 r2 ⇒ **孤儿 apk**，本地打 rootfs 时会被版本选举选中；来源不明，我没删。
  2. 「iio 三子包齐装」缺 `openrc` 子包：r184 发布 rootfs（systemd）本来就不装它；
     我判断是审计脚本的期望偏严（未进一步验证），可把该项在 systemd 镜像上放宽为 systemd+udev。

## 5. 登记（已写入 docs/TECH-DEBT.md §二 第 16/17 条）

- **mkinitfs 3.x 黑名单**（pmaports 升到 mkinitfs 3.x 时）：rootfs 会带 `no-firmware.conf` 黑名单 `qcom_q6v5_pas`，udev 按别名加载会被静默跳过
  → ADSP/modem 不起。届时照 Marathon 的做法：设备包放一份空的 `/etc/modprobe.d/no-firmware.conf` 盖住，或改 modules-load.d 按名加载。
- `CONFIG_SECURITY_LANDLOCK` 未开（Marathon 文档列为缺口；其余三项 UDMABUF/PM_AUTOSLEEP/PM_WAKELOCKS 我们已开）。非刚需，下次动内核 config 时顺手评估。

## 6. 下轮入口（按序，2026-12-12 晚更新）

```sh
# 0. 机上现态：r184 rootfs + 设备包 r116（12-12 装机验证）；PA 的 Mic1 源静音已手动解除（用户级，重刷即失）。
#    推脚本一律 `python3 tools/devpush.py …`（devpush.py 入库是 644，直接执行会 Permission denied）。
# 1. 听筒：先向用户要「绕过保护 DSP」的逐案许可（§8.3），再把 Earpiece verb 改原厂通话形态 → 重打包 →
tools/devsh.py 'rm -f /tmp/el.sh; (nc -l -p 9 > /tmp/el.sh) >/dev/null 2>&1 &'
python3 tools/devpush.py tools/audio/earpiece-ladder.sh        # 五档 20→100%，约 65 秒，需人贴耳听
tools/devsh.py --wait 108 'sh /tmp/el.sh; rm -f /tmp/el.sh'
# 2. 录音增益（需人照蜂鸣说话，约 30 秒）：两短鸣 → 正常说 10s；一长鸣；两短鸣 → 大声说 8s
tools/devsh.py 'rm -f /tmp/mt.sh; (nc -l -p 9 > /tmp/mt.sh) >/dev/null 2>&1 &'
python3 tools/devpush.py tools/audio/mic-takes.sh
tools/devsh.py --wait 45 'sh /tmp/mt.sh 1; rm -f /tmp/mt.sh'   # 参数 1|2 = Mic1|Mic2
#    判读：正常说话 RMS 目标 -30~-20 dBFS；大声峰值 < -3 dBFS 且 clips=0
#    定值后改 HiFi.conf Mic1/Mic2 的两处 Volume（DEC0 与 DEC1 必须同值；route.sh 引导 pin 同步）→ bump
# 3. r115 复测（已通过，回归时才跑）：python3 tools/devpush.py tools/audio/dual-mono-verify.sh → sh /tmp/dmv.sh
# 4. PA 源静音来源未证实（§8.2）：复查 `pactl list sources` 的 Mute；复发则抓触发者
# 5. 候补：sensors-ready 的 sleep 20（§8.7）；两麦同采判负（§8.5）
# 6. 全绿后：config.sh REL_DEVICE_PKGREL / MANIFEST / AGENTS 三处对拍，pmaports 推送 = 用户窗口
```

## 7. 给 Marathon 线的回执要点（12-12 晚更新；Nura 侧复测已通过，可发）

- **麦克风双单声道**：Nura/PulseAudio 侧实测通过（单声道流 −32.4 vs 双声道左路 −32.5 dBFS，固定 −6.5 dB 损失消除）。同步 pmaports r115 的 `HiFi.conf` + `meizu-wowlan.service` 即带入；`VA DMIC MUX1` 实测无效（DEC1 恒等于 DEC0 的 DMIC），留着无害。
- **听筒 375/3 不解决问题**：Nura 侧落点正确（375/3、DSP_TX1、Protection），但用户耳判仍小声——现行路径（SPK 模式 + 升压 + 保护 DSP rcv-music 调音）被限幅器封顶，数字音量再高只是压得更狠。原厂通话用 `Amplifier Mode=RCV` + `DACPCM=ASP_RX1` 直通（素材 `flyme-forensics-20261205/mix-voicecall.txt`）；Nura 侧改法待定，定了再同步。
- **route.sh 哨兵假阳性**（r116）：r104 起哨兵期望串格式错，开机后前 ~10 分钟内放音会误报「SEL decayed」并把 SPK 保护 DSP 拆 3 秒重启；同步 `meizu-audio-route.sh` 即修。
- 顺带告知：`meizu-wowlan` 的 90 秒开机拖累同样适用于任何全新装机；他们若也用 `Wants=…wlan0.device` 形态需一并换。

## 8. 续轮记录（2026-12-12 晚；Nura 侧，device r115 → r116）

### 8.1 r115 音频面复测 ✅
- **前情更正**：上一交接那次 r115 是开机后才装的（apk 落盘 04:31:34，PulseAudio 04:29 已起），PA 进程里仍是 r113 形态的 Mic 序列（`DEC1MUX=0 MUX1=0 DEC1=84 off`）。重启后才是 r115：`MUX0=MUX1=1、DEC 90/90、双 on`；`graphical.target` 33.26 s（用户态）——r115 的 `/usr/lib` 单元首次真实生效，开机回归修法坐实。
- §1 双单声道：Mic1 −32.4/−32.4 dBFS（差 0.0，峰 −19.5/−19.5）；Mic2 同（首轮 `aplay rc=0` 的真数据）。
- §2 PA：双声道流左路 −32.5、单声道流 −32.4 dBFS ⇒ 下混损失 ≈ 0 dB（r113 形态固定 −6.5 dB）。
- §3 Earpiece verb 落点：RCV 375/3、DACPCM=3、FW=9。
- `dual-mono-verify.sh` 首跑修了四处：`parecord --file-format=s16le` 非法（正解 `--raw --format=s16le`）；PA sink 占着 `hw:0,0` 时裸 aplay EBUSY（出声前先 suspend PA sink）；PA 源静音时录到全零（临时解除、测完恢复）；测完还原 Mic1 路由。

### 8.2 PA 层麦克风静音（已解除；来源未证实）
- `alsa_input.platform-sound.HiFi__Mic1__source` 在全新装机上是 `Mute: yes` ⇒ 所有经 PA 的录音全零；裸 ALSA 不受影响，所以此前裸测全绿。状态库 `~/.config/pulse/*device-volumes.tdb` 04:37:45 写入。**用户明确说不是自己关的。**
- 已排除：硬件键（`gpio-keys`=音量+、`pmic_resin`=音量−、`pmic_pwrkey`=电源，无静音键码）、`/etc/pulse` 与包脚本（无 mute 指令）。未排除：Plasma 的 `mic_mute` 全局快捷键（`Microphone Mute` / `Meta+Volume Mute`）被某输入源触发。
- 12-12 手动解除（用户级，重刷 rootfs 即失）。若复发：抓触发者并做成设备包级修复。

### 8.3 听筒仍小声：保护 DSP 限幅（定因，修法待用户点头）
- 用户耳判（五档梯度 20→100%）：报档短鸣逐档变响，之后的语音「像被压下去」。麦上峰值 −63.9 / −57.4 / −44.9 / −47.8 / −38.1 dBFS，不随档位线性走。
- 现行 Earpiece verb = SPK 功放模式（升压开）+ 19 dB + 保护 DSP（`rcv-music.txt` 调音）+ 数字 −8.5 dB ⇒ 持续信号被 CSPL 限幅器封顶，瓶颈不在音量。
- 原厂通话（`mix-voicecall.txt`）：`RCV Amplifier Mode=RCV` + `RCV DACPCM Source=ASP_RX1`（直通，绕过保护 DSP）+ `AMP PCM Gain 13dB` + 数字音量 `817`（SPK 功放关）。fork 驱动的 RCV 模式 = 关升压 + FORCE_LV + 关 DRE + 增益锁 13 dBV（`cs35l45.c` amplifier_mode_put）。
- **刻度换算**（读两边内核 soc-ops 推得，未上机读寄存器验证）：stock 用户态 u ↔ 硬件寄存器 `(u + 0x4CF) & 0x7FF`；fork 为 S 型（bits[10:1] 二补码半 dB）⇒ stock `817` = 0 dB = fork `409`；stock `913` = +12 dB = fork `457`。fork `Analog PCM Volume` 0..3 ≡ stock `AMP PCM Gain` 10/13/16/19 dBV。**我们的 409/375/251 是 fork 刻度，不是原厂数值**；扬声器现行设置与原厂音乐场景一致（0 dB + 19 dB + DSP），无过热问题。
- **修法 = Earpiece verb 改原厂通话形态**（`Amplifier Mode=RCV` + `DACPCM=ASP_RX1` + 数字 0 dB 起），但这是绕过保护 DSP 直驱 CS35L45，属「严禁直驱」硬禁令范围——**已向用户说明并请其逐案点头，未得到答复**。若获准：route.sh 的 DACPCM 哨兵须在 RCV 模式下跳过 RCV（否则 30 s 内会被回钉到 DSP_TX1）。

### 8.4 录音仍小声：DEC 增益待定
- 原厂录音与通话上行（`mix-recording.txt` / `mix-voicecall.txt`）：TX 宏双麦，**硬件 DEC 增益 84 = 0 dB**，音量靠 ADSP 软件处理补；我们没有这层，现役只补了 +6 dB。
- 12-12 首次取样（`mic-takes.sh`）用户未及说话：Mic1 底噪 −54 dBFS、无语音帧。**增益未动**，等 §6 第 2 步的语音样本。

### 8.5 两颗麦不能同采（判负）
- 采集 PCM 两个槽位固定 = DEC0/DEC1；DEC1 的信号恒等于 DEC0 的 DMIC（`MUX0=1,MUX1=2` 时左右逐样本相同，corr=1.0000）；关 DEC1 开 DEC2，槽位 1 = 数字静音。选麦只看 `VA DMIC MUX0`。r115 的「DEC1 镜像」正靠这一点成立。

### 8.6 meizu-audio-route.sh CAL 哨兵假阳性（旁支，r116 ✅，用户 12-12 确认保留）
- 现象（r115 boot journal）：`CAL SENTINEL SPK SEL decayed` 04:56:50 / 05:00:13 / 05:02:04，每次 `cal_amp` → 20 s 验不过 → `Preload 0`（拆 SPK 保护 DSP）→ 重启 → 静音脉冲；dmesg 280 s / 593 s 两次 DSP 重启。触发条件 = 哨兵 30 s 轮询落在功放唤醒态。
- 真因：r104 哨兵期望串 `printf "0x%08x"` = `0x0000257f`，控件实出 `0x00,0x00,0x25,0x7f` ⇒ 读到值即误报；`cal_amp` 拿到的目标串同样不可验。SEL 实为 9599/8626（唤醒态实读）。
- 修：`be4()` 生成 MSB-first 四字节串；`cal_amp` 末尾失败显形（原静默 `return 1`）。busybox ash 单测（正确 SEL 不触发 / 0 与 8392 触发 / 睡态读空不触发 / 旧写法必不匹配）；装机后现场比对 `触发=no`，干净开机全窗 `SENTINEL=0、verifyfailed=0`。
- 影响面：保护未失效；代价是开机后前 ~10 分钟内放音时 SPK 保护 DSP 被拆约 3 秒重启（≤3 次）并拉起 PA sink。听感未验证。

### 8.7 传感器就绪门：17 s 就绪 vs 29 s 放行（未改，候补）
- 临时早探针（1 s 起每秒试采）：12 次未中，`FIRST-OK uptime=17`。生产门 = 写死 `sleep 20` + 首探即中 → 29.1 s 完成，barrier 31.0 s，`graphical.target` 31.9–33.3 s（用户态）。
- 那 20 s 是 r17 时代 ADSP ~75 s 才起的沉淀期；现 ADSP 4.15 s 起。改为立即轮询可让 barrier 提前到 ~18–20 s（进桌面早 ~10 s）。未实施：属开机关键路径，单独一轮做（改 + 重启验证 + 确认转屏开关不丢）。

### 8.8 自伤事故：临时单元的 ordering cycle 破坏开机（教训入册）
- 临时 `nura-awakeprobe-audio.service`（`WantedBy=multi-user.target` + `After=plasma-mobile.service`）成环，systemd 破环方式 = `Job plasma-mobile.service/start deleted` ⇒ 05:11 那次开机无桌面、无 PA，route 校准脉冲放不出 → 6 次 `verify failed` → `DSP PATH FAILED`。那次开机的「校准失败」「哨兵零触发」都是假象。
- 律：挂进 multi-user 的临时/实验单元**不得 `After=` plasma-mobile 或 graphical 侧任何东西**；要等 PA 就在脚本里轮询 `pactl info`。重启前查 `journalctl -b | grep "ordering cycle"`。测量结果突然变坏，先查自己刚挂的探针。

### 8.9 本轮仪器
- `tools/audio/earpiece-ladder.sh`（听筒五档 + 麦录客观电平，实跑 ✅）、`tools/audio/mic-takes.sh`（蜂鸣提示两段语音取样，实跑 ✅）、`tools/audio/dual-mono-verify.sh`（r115 复测，实跑 ✅）、`tools/audio/mic-level-probe.sh`（修了有语音帧即 TypeError 的 bug）。`call-audio-usertest.sh` / `earpiece-acoustic.sh` 两个未实跑过的已删，不入库。
- 坑：`alsaucm set _disdev <dev>` 在独立进程里是**静默空操作**（不认 PA 启用的设备）——12-12 实锤，关完 SPK 功放仍 on，五档语音从扬声器+听筒一起响。隔离听筒只能显式关 `SPK AMP Enable Switch` 并回读。

### 8.10 收官评价（用户，2026-12-12 晚）
- 用户：「很可惜我们今天在音频这块浪费太多时间，什么都没做」；r116 留着。
- 事实核对：两个症状（听筒小声 / 录音小声）**净改善为零**。本轮产出 = 定因两条（限幅封顶 / DEC 增益）、r115 复测、旁支 r116、一条自伤事故。
- 给下轮：**先做且只做 §6 第 1、2 步**——开工第一句就向用户要「听筒直通」的许可并约 20 秒语音；验证性 soak、引导式大脚本、开机提速等一律不碰。
