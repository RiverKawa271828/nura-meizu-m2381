# MANIFEST — 现役产物 / 发布面 / 已知非回归失败

> 每个发布轮更新「现役」与「发布面」两表并同步 `config.sh`；版本单一出处 = config.sh + 本表。
> 工作态历史、旧发布面（r131）、历史实验件判词（r88–r95 / r91 rebase / r81 / r84 回执）、
> 回滚锚段 = `docs/AGENTS-ARCHIVE-20261214.md` §A/§B（只读）；逐轮明细 = git log + experiment-log。

## 实机工作态（2026-12-28）

Nura Plasma 7.4-r200 #201（APK 752a9aef），ESP v138（裸 a971a3f5，gzip c1e46ba9），device r119 加红外规则、工具箱 9cc9008 和此前用户态覆盖。主项外置 DTB，沿用 Mu，原地升级后 recovery_a 读回一致。实机 SOS 出光、QFS4008 双拇指录入和锁屏解锁均已确认。整包尚未重打，公开基线仍为 r184。

### Iris 视频编解码

2026-12-28，r200 #201，普通桌面用户，无临时插件优先级设置。按 sysfs 名称确认 qcom-iris-decoder 和 qcom-iris-encoder，本次分别为 video0 和 video1。

- 编码用 GStreamer videotestsrc 的 ball，NV12、1280×720、30 fps、60 帧，分别经 v4l2h264enc 或 v4l2h265enc、对应 parser 和 mp4mux 写文件。两份 MP4 拉回宿主后 SHA-256 一致，ffprobe -count_frames 各解出 60 帧，时长均为 2 秒。无需另移植 EVA 即可完成这两种编码。
- 解码用 filesrc → decodebin → fakesink sync=false。两份 MP4 各输出 60 帧。另用宿主 FFmpeg testsrc2 同规格生成 libvpx-vp9 和 libaom-av1 WebM（-cpu-used 8 -g 30 -crf 34 -b:v 0）。四路均自动选中 v4l2 解码器，输出 DMABuf NV12，收到 EOS。
- 首帧修复已安装。pmaports `bde7c814` 的 `gst-iris-meizu20-1.28.10-r0` 只替换 GStreamer 的 video4linux2 插件。机上 APK SHA-256 前缀 128d44d8，插件 e9c4fd54。原插件备份在 /var/lib/nura-iris。未改内核和固件。整包由 build-device 预编，apk 在设备包与 gst-plugins-good 同时在场时自动选入，完整镜像待验。升级 GStreamer 大版本前须重新检查补丁和依赖。
- 修复前 VP9/AV1 都是 59/60。Iris 固件给 VP9 先返回无数据、无错误指示的空输出，随后才返回有效关键帧。驱动将空输出标为 ERROR 并清零时间戳，GStreamer 按秒字段误删第 0 帧。插件对 Iris 解码器的空、零时间戳、非 LAST 错误输出先回收再取帧，避免扩成全黑首帧。AV1 则是单独提交 av1C 时固件报告 NO_OUTPUT 和 DATA_CORRUPT。仅当首个时间单元已完整包含相同配置字节时跳过重复提交。保留输入错误处理。
- 安装后普通用户默认 decodebin 四路均 60/60，显式硬解管线逐帧 PTS 与输入一致。各片按帧拼接可见 NV12 数据，SHA-256 与宿主 FFmpeg 软解一致（VP9 ed31e143，AV1 62210ea7，H.264 3f62dc8b，HEVC 15627323）。两种硬编复验各 60 帧。临时探针与机上测试文件已清理。
- 追加 1920×1080 60 fps、3840×2160 30/60 fps，每片 2 秒、8 位。宿主 testsrc2 分别经 libx264、libx265、libvpx-vp9、libaom-av1 编码，手机默认 decodebin 均选 V4L2。12 片各输出 120、60 或 120 帧，按帧拼接可见 NV12 的 SHA-256 均与 FFmpeg 软解一致。4K60 无同步、无哈希的解码管线从启动到 EOS 分别用时 0.351、0.328、0.658、0.627 秒。
- 同三档用 ball 生成并硬编 H.264、HEVC，六份 MP4 均由宿主 ffprobe 解出预期帧数、帧率与时长。4K60 在线生成并编码用时 3.21、3.30 秒，单独生成用时 3.19 秒。改用 12 帧预生成 NV12 循环送入 appsrc，120 帧编码封装分别用时 0.626、0.601 秒，拉回各解出 120 帧。
- 测试为合成短片、无头管线。未验持续实时性能、屏上播放、相机录像、录屏、音画同步或 10 位 HDR。

## 上轮工作态（2026-12-27）

Nura Plasma 7.4-r199 #200、ESP v137、device r119。通话上行、下行和挂断播放通过实测。现场覆盖两个音频内核模块、语音图、上行校准表和 callaudiod，详见[接续卡](docs/handoff-nura-20261227.md)。内核 r200、设备包 r120 和 callaudiod 0.1.99-r2 是源码候选。公开发布基线仍按 config.sh 的 r184。

NFC 本轮收官。现场补装 neard、neard-systemd 0.20-r0 及启动规则，设备包 r120 工作树已纳入，未重打包。另有 NearDevil 现场安装和工具箱 r53 加 0321cfe 读卡程序及 NFC 二级页覆盖，未进镜像。实卡卡型和 UID 通过，普通 NDEF 内容仅有样例测试，同卡重贴稳定性待复验。

## 历史工作态（2026-12-14）

**手机现态 = Marathon `26121102`**（12-14 回执）。**Nura 最后一次装机 = 2026-12-12**，构成：

| 件 | 版本 | sha8 | 刷写目标 |
|---|---|---|---|
| 内核 apk | 7.3.0_**rc6**-r**184**（**在机 #185**，fork tip `198938488d30`：cmdline 摘四项早期功耗锁[拔线灭屏待机 575.8→501.5mW] + sy7808 `of_node_put` 修复 + `ramp_ms` 渐变引擎；继承 r182 特化瘦身 26.4 MiB / 355 `.ko.zst`） | ed6d5125（在机 live） | 机上 apk add |
| ESP | **v136**（r184 定版内核 `vmlinuz-efi` `7bde1c45` + boot.conf 双条目 + 管线 initramfs `793efde8`；recovery_a 读回 `22ebd474` ✓；v134 = r182 次锚） | 22ebd474（裸） | recovery_a |
| Mu 镜像 | **mu-r178-a3f7a426**（在机 boot_b；`mu-r173-a4d74857` = 旧链锚；`mu-rescue-txoff-469a7708` = 诊断件勿日用） | a3f7a426 | boot_b |
| 设备包 | **r116**（r115 = 听筒 verb 375/3 + Mic 双单声道 + wowlan 摘 wlan0 依赖；r116 = route.sh CAL 哨兵假阳性修复；听筒/录音两症状未解决 → docs/audio-boot-r115-card-20261212.md §8） | 在机 apk live | 机上 apk add |
| 固件包 | **r5**（+spk/rcv-music.txt fast use case；r4 = 蜂窝，随 r131 发布） | — | 机上 apk add |
| libcamera | 99990.8.0_git20261118-**r3**（砍 qcam/Qt 腿，93 件 qt6 闭包清零） | 在机 apk live | 机上 apk add |
| meizu20-tools | **0.2.0-r51**（源码仓 = github.com/RiverKawa271828/meizu20-tools；pmaports 钉 tarball sha `a607abbe`；在机 = r51b sideload，正式 r51 由下轮 apk 腿覆盖）。**r52 = 树内待发布**（12-14 双 UI 适配轮：prox-guard 退役[pocket 熄屏归 shell，传感器侧只保 iio-sensor-proxy 在役] + gui/marathon 纯 QtQuick 前端零 KF6 + desktop 加 FormFactor/SVG 图标 + trigger 兼容 UID 1000/10000；Marathon 侧新包 `Marathon-Shell/packaging/packages/meizu20-tools/` 已挂 device-marathon depends；发布待 release.sh 窗口，sha 待 ceremony 重算） | a607abbe（r51 现役） | 机上 apk add |
| rootfs | Release 面 = **r184 双 UI 件**（plasma `3bdef7de` = 12-12 装机件 / phosh `bb202cd3`）；仓内回程件 = r138 plasma（gz `ec969644`；旧 gz `040e6437` 含毒作废勿刷） | 3bdef7de | userdata |
| 上机期望 | `uname -v` → **#185**（r184/v136 双腿实测 ✓：root=UUID + nura.boot=1 + 读回命中 + failed=0 + 灭屏待机 501.5mW + ramp_ms 眼判通过） | — | — |

## 发布面现役产物（Release **r184**，2026-12-10 上线 Latest；tag r184→`501db0a`；发布真值 = SHA256SUMS）

<https://github.com/RiverKawa271828/nura-meizu-m2381/releases/tag/r184>（8 件；资产字节数与 sha 前缀
2026-12-12 经 GitHub 逐件核实）：

| 件 | 文件 | sha8 | 字节数 | 刷写目标 |
|---|---|---|---|---|
| Mu 镜像 | mu-r184-cc32bfb8.img | cc32bfb8 | 1,105,920 | boot_b |
| ESP | esp-recovery-v136.img.gz（裸 22ebd474） | c92ea6e0 | 8,600,825 | recovery_a |
| rootfs（默认 UI） | meizu-meizu20-r184-plasma-mobile.img.gz | 3bdef7de | 1,211,166,089 | userdata |
| rootfs（互替） | meizu-meizu20-r184-phosh.img.gz | bb202cd3 | 1,156,545,563 | userdata |
| 内核 apk | linux-meizu-meizu20-7.3.0_rc6-r184.apk | 8cf7701b | 27,674,702 | 升级腿（apk add） |
| 固件 tarball | firmware-meizu-meizu20.tar.gz | 97d7b489 | 82,381,030 | 解包随 rootfs（与 APKBUILD sha512 `507b6119` = 同件双算法哈希） |
| 升级包 | upgrade-r184.zip | e27c773b | 82,124,382 | 升级腿 |
| 校验和 | SHA256SUMS | — | 666 | — |

上一发布面 = r131（2026-11-24，旧表 = AGENTS-ARCHIVE-20261214.md §B）。
**升级口径 = apk 腿 + ESP 腿原地升级**（`script/upgrade.sh`，真跑须显式 --apk/--esp）——rootfs 全量重刷仅换
UI / 换发行版 / 从零装机 / 救砖。**回滚锚已删（2026-10-13）**：救砖 = 重刷现役三件（FLASHING §6）。
r184 已知病（装 r115+ 设备包即愈，下轮 rootfs 重打自然带入）：①全新装机 `meizu-wowlan` 白等 90s
（见下表末行）②全新 rootfs 空闲挂睡后电源键唤不醒一例（docs/TECH-DEBT.md §四 #17）。

## 已知非回归失败（首 boot 看到**不用慌**；phosh r84 首立 + plasma r138 起续录）

| 现象 | 形态 | 定性 |
|---|---|---|
| **首 boot 三 unit failed**（meizu-dsp-mount / qbootctl / qbootctl-meizu） | `systemctl --failed` 3 件：「no dsp partition found」/「Failed to open bootdev dir」 | **全新刷写 userdata 后首 boot 独有竞态**：units 跑早于块设备枚举；boot-2 起全自愈 failed=0 + qbootctl 正常重标。传感器首 boot 缺 /mnt/dsp 一次，`systemctl start meizu-dsp-mount` 即补。OSK Stevia 同型（×6 败后 Started 收敛，锁屏可用）。候补修 = 三 unit 排序加固 |
| journal 早期时间戳 | 标着旧日期 | **rtc1 旧值未同步**：NTP 前内核时钟 = RTC 存值，早期日志全错标；勿当旧 boot 日志读。WiFi+NTP 后恢复 |
| DPU「no encoder found for crtc 0」 | *ERROR* ×2-3 条，仅 boot 早期 | 窗口性噪音：面板 cold-enable restart 自愈窗口撞上合成器 vblank 请求；运行期零刷，勿追 |
| a740_sqe.fw | failed with error -2 | 假警报（27s 后重试成功） |
| pmic-spmi 0-0c/0-0d | probe failed -5 | 在册已知（多轮 boot 一致，无功能影响） |
| 应用商店「系统升级」提示 | 显示快照版本串 | UI 噪音：滚动发行版无 distro upgrade；apk 实测升级/降级候选均 0。**系统升级只走 UPGRADE.md** |
| **首会话（向导期）SIM 页「选择配置」点击无响应；走完向导进桌面后顶部白块遮挡 + 触摸不动** | plasma-mobile 6.8.3 × KF6 6.32 组合的首启会话缺陷（锁屏输入正常、NM 蜂窝自动连接正常 = 功能没病） | **走完向导后重启会话即愈**：`systemctl restart plasma-mobile.service`（若新会话起不来 = 旧 kwin/plasmashell 残留占 wayland-1，stop 后 kill 残件再 start）。日常 SIM 配置走「设置」页 |
| **自动亮度开关打开后无效果** | plasma-settings 写 kwinoutputconfig.json，kwin 6.8.3 不在线应用 | **重启会话（或 reboot）后即生效**——ALS 链路健康，无需修复 |
| **自动亮度/传感器 claim 间歇失效（冷 boot 后偶发）** | autologin 会话早于 iio-sensor-proxy 活实例 → kwin 首次 claim 落空且不重试 | **重启一次会话/整机即愈**。传感器本体无恙判据 = root `monitor-sensor` claim 出实时 lux。结构修法挂候补池 |
| **qcom-apm `CMD timeout` + `unhandled basic rsp`（boot 早期各一条）** | 内核 4-9s 处 APM READY 查询竞速 ADSP SPF | **良性竞态**：音频路径照常完成配置，声卡在册 + failed=0，勿追 |
| **r184 全新装机进桌面 ~1m43s（journal：wlan0 设备单元 90s 超时）** | `meizu-wowlan.service` 写死 `wlan0`，udev 已改名 `wlp1s0` → 90s job 超时拖住 multi-user；功能无损 | **✅ r115 根治**（multi-user 93.9→22.5s、graphical 102.1→36.6s）；r184 rootfs 装 r115+ 设备包即愈 |

（历史行留档：rmtfs/uim-selection 手工解封时代现象 r64/r65 起消失；modem-gnss 30s 失败环已根治并
disable（GNSS 改走 MM 补丁 + qrtr-wait 通道）；mm-dial boot-1 一条 chroot 烤链残留，boot-2+ 干净。）

## 通道速查

- root devshell：`tools/devsh.py`（NCM + nc :23）｜ Wi-Fi ssh：`user@192.168.10.248` / 1234 / root 走 `echo 1234 | sudo -S`
- 软进 fastboot：`systemctl reboot --reboot-argument=bootloader`（18d1:d00d）
- 宿主长构建：systemd-run（脚本已内置；work dir 单实例，防本机并发即可）

## 历史轮次

r61 首航（10-06）→ r66 首个 Release（10-07）→ r80 async flip + uhid（10-11）→ r84 phosh 发布面（10-12）→
r87 CI 云构建首发（10-14）→ **r91 = 7.3 stable rebase 首个 stable 发布面**（10-21）→ r95 bloff 摘除（11-19）→
r101-r131 蜂窝/花屏/RPMH/电池连环轮 → **r131 = 双 UI 件制首发**（11-24，fw r4 随包）→ r132-r156 相机/GN5/
工具链连环轮（11-25~11-28）→ r178/r179 音频 BBPE + r184 功耗/SY7808 + **r184 发布（12-10，fw tarball 仍 = r131
期字节）**。逐轮产物/sha 明细见 git log。ESP 自 v47 起仓内 gz 化。
