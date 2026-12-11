# 执行卡 · 音频两项（Marathon 带话）+ 全新装机开机回归（2026-12-12）

> 状态：**进行中（交接点）**——两处共用设备配置的改动已落 pmaports 设备包 r115 并构建；
> 开机回归修法已在真机对照通过；**音频面（双单声道 / 听筒）尚未在 Nura 上复测**，
> 麦增益语音三档未做。下轮从 §6 接着走。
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

## 6. 下轮入口（按序）

```sh
# 0. 机上现态：r184 rootfs（12-12 三件重刷）+ 设备包 r115（12-12 已装，wowlan 单元来自 /usr/lib，
#    无 drop-in/临时件）。r115 的音频改动要 PulseAudio 重启或下次开机才生效——复测前先重启一次。
#    本轮观察到手机空闲约 16 分钟会自动挂睡，叫醒按电源键。
# 1. 音频复测（脚本未经实跑，首跑可能要现场修）
tools/devsh.py 'rm -f /tmp/dmv.sh; (nc -l -p 9 > /tmp/dmv.sh) >/dev/null 2>&1 &'
tools/devpush.py tools/audio/dual-mono-verify.sh
tools/devsh.py --wait 60 'sh /tmp/dmv.sh; rm -f /tmp/dmv.sh'
#    判据：§1 两路 RMS 差 <1 dB；PA 单声道流 ≈ 双声道流左路；Earpiece verb = 375/3、DACPCM=3、FW=9
# 2. 麦增益语音三档（人在手机旁；三档各跑一次，结果追加 /tmp/nura-mic-levels.txt）
tools/devsh.py 'rm -f /tmp/mlp.sh; (nc -l -p 9 > /tmp/mlp.sh) >/dev/null 2>&1 &'
tools/devpush.py tools/audio/mic-level-probe.sh
tools/devsh.py 'sh /tmp/mlp.sh 90 8 底噪'                # 安静不说话
tools/devsh.py 'sh /tmp/mic-level-probe.sh 90 10 正常说话' # 正常距离说话
tools/devsh.py 'sh /tmp/mic-level-probe.sh 90 8 近距离大声'
#    判读规则写在脚本头；定了再改 HiFi.conf 的两处 Volume（DEC0 与 DEC1 必须同值）→ bump
# 3. 听筒耳判（用户）+ 开机残留：查 barrier 的 25 秒
# 4. 挂睡唤醒（已降级，见 §4；重新启用挂睡或下个发布面前必测）：rtcwake -m freeze -d /dev/rtc1 -s 30；再 kscreen-doctor --dpms off 后按电源键
# 5. 全绿后：config.sh REL_DEVICE_PKGREL / MANIFEST / AGENTS 三处对拍，pmaports 推送 = 用户窗口
```

## 7. 给 Marathon 线的回执要点（待 Nura 侧复测通过后再发）

- 两项都确认是**共用设备配置**问题：听筒 verb 工作点、Mic 单 decimator。
- 修法在他们同步 pmaports 设备包 r115 时自然带入（`HiFi.conf` + `meizu-wowlan.service`）；route.sh / 校准 / DSP 路由零改动。
- 同步后需重装他们的设备包并重启 PipeWire/WirePlumber；他们那边 `systemd-run`/PulseAudio 差异不影响本修法（混音器层，栈无关）。
- 顺带告知：`meizu-wowlan` 的 90 秒开机拖累同样适用于任何全新装机；他们若也用 `Wants=…wlan0.device` 形态需一并换。
