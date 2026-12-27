> 📚 2026-12-28 归档。仅保留当时的记录和测试方法。当前版本见[清单](../../MANIFEST.md)，操作以[项目指南](../../AGENTS.md)为准。

# Nura 末版接续卡 · 2026-12-27

## 2026-12-28 · 视频编解码收官，第一完整版待整包

实机 Plasma r200 #201、ESP v138、device r119 加现场更新。pmaports `bde7c814` 的 gst-iris-meizu20 1.28.10-r0 已安装，控制仓 `beab929` 已纳入预编和镜像检查。普通用户默认硬解 H.264、HEVC、VP9、AV1 各 60/60 帧，显式硬解时间戳及可见 NV12 数据通过对照，H.264、HEVC 硬编各 60 帧。以上为 720p30 基线。补测 1080p60、4K30、4K60 合成短片，四路硬解逐片 NV12 校验一致，两路硬编文件均完整。详见 [MANIFEST](../../MANIFEST.md#iris-视频编解码)。屏上播放、录像、录屏和长时间实时性能未验，留后续维护。

本轮结束。下轮由用户启动，汇总通话、NearDevil、红外、指纹、工具箱、相机 r26 和 Iris 等现场更新，构建第一完整版，干净装机后核验插件归属、整机审计及实机回归。睡中拔线复位仍按[技术债 §四 #8](../TECH-DEBT.md)留存，当前版本未复测。公开基线仍为 r184，推送和发布另等用户窗口。

## 2026-12-28 · Plasma 指纹收官

现场工具箱 9cc9008。Fingerprint unlock 经 polkit 确认，按用户控制 kde-fingerprint PAM 认证。锁屏测试模式已验证关闭后停止指纹验证、开启后恢复等待按压，两枚模板保留，收官时开关开启。当前 Plasma 未提供专用指纹振动，按用户决定沿用系统默认反馈。Marathon 解锁动画交由上游处理。

QFS4008 已用 Marathon 助手录入右拇指并通过 Plasma 原生锁屏认证。工具箱 8cefe97 现场安装，Fingerprints 页走 polkit auth_self、HAL --arm-enroll 和 fprintd，已录手指禁选。录入和锁屏共用 Marathon 圆圈，竖屏 1080×2400 面板中心 (540,1796)，直径 190。锁屏 Loader 已在 408×906 逻辑视口加载，随后 HAL 命中且 Plasma 解锁。用户确认通过工具箱录入左拇指并成功解锁。圆圈加粗与光晕增强已在 Nura 现场安装（工具箱 289cc0f），Marathon 2f3137b0c 待构建。备份在 /var/lib/nura-fp-tools。整包须更新工具箱源码钉并带上安装脚本和触发器。Marathon 保持原生设置和锁屏。

## 2026-12-28 · 5E9 调色收尾

Nura 在 r25 上现场覆盖 5E9 YAML，保留九个白点和原厂单位矩阵，取 Flyme sm8550_lce_S5K5E9YX04_rear_main 的 gamma15_ipe_v2（0x47，无闪光、DRC 1、lux index 220–340、5350 K），三通道相同，257 点压到 18 点，归一化最大插值误差 0.00685 以内。实际 Flyme 场景选档未确认。Marathon 可参考 Nura 的 s5k5e9yx04.yaml，SHA256 前缀 6820743190bf。Nura r26 配方待构建，手机仍为 r25 加覆盖。

红蓝包装按 RGB 极差中位数记录，主摄 153/143，景深手调第二版 154/118，原厂室内曲线 122/81。红区蓝通道为零占比从 27% 降到 0.4%。分次拍摄，景深偏淡可接受，手调矩阵撤回。本轮到此结束。

## 2026-12-28 · Nura 四摄实拍回执，5E9 GBRG 通过

Nura 实机 libcamera 与 libcamera-ipa 从 r23 升到 r25，现场更新配置，普通用户加载 5E9 独立 YAML。按硬件路径选镜，每路取第 20 帧，间隔超过 10 秒。5E9 日志 Input 2592x1944-GBRG-10-CSI2P stride 3248。同场 GN5 和 5E9 上蓝下红一致，白纸近中性，景深偏紫消失，饱和度低于主摄。3P9 红蓝正常，GD2 前摄室内成像正常。Marathon 可沿用 GBRG 配方，彼端整包待验。下方待拍描述为历史。

## 2026-12-28 · 5E9 景深颜色

- 5E9 的两路绿在对角线上。白色笔记本的参考白点拟合偏向 GRBG，但同场 GN5 的蓝、红包装在 GRBG 下变成棕黄、蓝，明确排除 GRBG。以硬件路径选镜，枚举号会变。GN5 为 ac15000/bus1/3d，5E9 为 ac16000/bus0/10。
- libcamera r25 的 0072 只在设备配置启用 `software_isp.s5k5e9yx04_gbrg` 且型号为 `s5k5e9yx04`、输入为 `SRGGB10_CSI2P` 时把 SoftISP 统计和去马赛克输入改成 GBRG。GD2 仍为 GRBG。未改 RAW 标记、内核或其他镜头的白平衡。5E9 独立 YAML 使用 Flyme 后置 lce 的九个 refPtV1 白点和 RAW10 黑电平 64。
- Nura 配方为设备包 r120 加 libcamera 和 libcamera-ipa r25，Marathon 为设备包 r36 加 libcamera r25。两树的补丁序列不同，不要互装 APK。原始样片、原厂二进制和构建目录不入仓。
- Nura aarch64 r25 已构建，尚未安装或实拍。手机保留 r23 和原配置，测试目录已清。r24 是已排除的 GRBG 试验版。接手后用本地 pmbootstrap 的 packages/edge/aarch64 下 r25 两包，配套 device/downstream/device-meizu-meizu20/libcamera-configuration.yaml。可先隔离验证，确保普通用户读到新配置和 s5k5e9yx04.yaml。不要用枚举号。5E9 完整路径为 `/base/soc@0/cci@ac16000/i2c-bus@0/camera-sensor@10`，主摄为 `/base/soc@0/cci@ac15000/i2c-bus@1/camera-sensor@3d`。实拍间隔至少 10 秒，确认场景就绪再拍。检查日志 Input 2592x1944-GBRG-10-CSI2P stride 3248，再比对红蓝及中性色。未校准增益换算，元数据 1024 不能当作实际 1024 倍。此前“等 Marathon”已交回 Nura。

## 12-28 红外发射已验收，等 Marathon 的 5E9 景深修复

- 原厂 ir_pwm 用 GPIO87、GCC_GP2_CLK（20），2 mA，发射选 gcc_gp2，空闲 GPIO 下拉，无独立供电属性。原厂另有 TE1 备选，Nura 上机前该脚未被占用。pmaports 39d2b42a 的 7.4-r200 在 0015 后加 0016，GP2 从 19.2 MHz 分出 36/38 kHz，独立 meizu-ir 发射驱动接 LIRC。单个载波脉冲上限 9 ms。活动会话由 60-meizu20-ir.rules 获得 /dev/meizu-ir。
- 实机原地升级，先安装内核包，再取回本机 /boot 下的 EFI、DTB 和新生成的 initramfs，逐件验哈希。verify.sh 用相同根 UUID 的 /boot 读回快照验证通过。只刷 recovery_a，主项启动 #201，读回 a971a3f5，Mu 未动。未重刷根分区，旧 Plasma 本地根镜像仍为 r199。整包时重新生成对应 ESP。
- 工具箱 7ec2fe9 在 Plasma 现场覆盖，备份在 /var/lib/nura-ir。Infrared 支持编辑英文、数字或直接输入点划。默认 SOS，点长 100 ms，划长 300 ms，每 20 ms 发 4 ms 的 38 kHz 脉冲。普通用户 ir-ctl 及页面发送通过，编辑 A B、停止通过，结束 GP2 enable_count=0、GPIO87 空闲。用户用相机确认三短三长三短。载波频率为时钟读回，未用仪器测量。已交接 Marathon 的 NURA-IR-NFC-20261228.md。
- 设备仍用 r119 加现场覆盖。终版整包需纳入红外规则、NFC、NearDevil 和新版工具箱源码，沿用通话修复，等 Marathon 解决 5E9。下文 r199 为历史记录。

## 12-27 NFC · 本轮收官

- Nura r199 #200 / device r119 本次启动已枚举 nfc0。nfc、nci、nxp_nci、nxp_nci_i2c 均加载，磁盘四件 SHA-256 与 r199 APK 逐件一致。两边 0014 补丁同哈希。未混装、解绑或刷机。
- 原机未装 neard。补 neard、neard-systemd 0.20-r0，普通桌面用户可经系统 D-Bus 控制 org.neard.Adapter。无卡时 Powered 和 Polling 开关读回通过。r120 工作树同步依赖、udev 启动与默认关闭配置。udevadm verify 通过，模拟 add 命中 neard.service，尚未整包冷启动验证。
- 首次扫描见 tag0，内核 MIFARE 掩码 0x04、ATQA 0004、SAK 08、UID 长 4，符合 Classic 1K 兼容卡特征。neard 报 Error while reading NFC bytes，未读出内容，未写卡。移卡后下电再开，短贴与持续贴卡均未见新事件。Polling=true，nfctool 列表空，GET_TARGET 仍返回旧参数，不能据此判重贴成功。测试窗内未见内核 NFC 超时或挂死。结束确认 Powered=false、Polling=false、RF Mode=None。
- 再次上电扫描后换第二张卡，目标列表从空变为 tag1，IRQ 从 45 增至 50。ATQA 0004、SAK 08、UID 长 4，同样符合 Classic 1K 兼容卡特征。neard 再报读取错误，未写卡。已证实下电后能重新发现目标，首卡重贴失败原因未定。
- Plasma 6.8.4 现场试装 [KDE nfc-integration](https://invent.kde.org/vkrause/nfc-integration) master（源码包 SHA-256 前缀 5cc65fcd1c23）。安装 qt6-qtconnectivity-nfc 6.12.1-r0，隔离编译的 KDED 模块、QML 插件、通知配置、Plasma 小部件为散装件。kded_neardevil 已加载且自启动配置开启。已按用户要求移除 NearDevil 独立桌面入口，保留 KDED 和 QML 插件。
- 工具箱 r53 现场覆盖 Main.qml、NfcPage.qml、NfcSwitch.qml，原首页备份在 /var/lib/nura-neardevil。首页 NFC 入口进入二级页。开关实机点击、返回重进保留扫描状态及外部切换同步均通过，结束 Powered/Polling 均为 false。开关交给 NearDevil，读卡见下条。待整包提供 NearDevil 和新版工具箱源码，未验证重启及 NDEF 通知。
- 工具仓 `0321cfe` 已覆盖实机 ringlight-gui 和 NfcPage.qml，原件备份在 /var/lib/nura-neardevil。二级页只读监听内核 nfc0 目标，按目标编号匹配 neard 记录。实卡新事件 tag3、tag4 均识别 Classic 1K 兼容卡，UID 长 4、ATQA 0004、SAK 08。两次 neard 均读失败，不据此判空卡。未认证、未写卡。移卡后已关闭射频，关态重开页面无旧卡。测试数据覆盖卡型、文本、网址、名片和跨卡隔离。普通 NDEF 标签待读卡实测，工具源码尚未发布或更新整包版本钉。
- 留存项：普通 Type 2 标签、同卡重贴及扫描恢复，有合适实卡再对照发现事件和 IRQ。熄屏唤醒、带卡关闭、系统应用 Classic 读写未验。旧版带卡下电有死锁记录，勿带电解绑。
- Marathon-Shell 的 devices/meizu/meizu20/HANDOFF.md 12-26 节及 dc1df3ddb 记录 r198 临时配套加载 r199 四件，AF_NFC 诊断完成 CUID 第 4 块写入、重贴读回和恢复。无需重复写卡。

## 12-27 灯效 · 已交接 Marathon

工具仓本地 `ee323f2` 含 GNSS 和七项灯效，真机临时验证后已清理，未替换在机 r53。组内同亮已确认，7 档峰值偏亮、过渡有台阶，5 档已判负撤回。常亮电流换算更正见工具仓灯环指南 §3，保留原限幅。Marathon 接手卡在其仓 `devices/meizu/meizu20/NURA-RINGLIGHT-20261227.md`，整包待同步。详见 [技术债 §四 #15](../TECH-DEBT.md)。

## 12-27 GNSS · 分星座参与定位数

实机 ModemManager r6，工具箱 r53 加本地 GUI 与 QML 覆盖。位置报告的 Satellites Used 按全局 SV ID 去重，GGA 给总数和实测 HDOP，PNURA 给各星座计数。r5 首句触发刷新导致错帧，r6 同批发布。页面按时间、总数对拍，实测 20 和 27 两帧通过。后续整包需纳入工具箱源码更新。窗台偏北约 27 米仍待开阔地对照。

## 12-27 晚 · 用户已确认真实上行有声，拨号器静音同步已修

实拨接通约 39 ms 后自动解除静音，切免提后双路仍为 0x24。挂断后测得 930/1470 Hz 测试音。用户确认对端有声。随后发现 Plasma Dialer 缓存 mute=true，CallAudio MicState=1，硬件已开。temp/callaudiod 已升 0.1.99-r2，设备包依赖同步。实机已替换守护进程并重启服务。状态变化后合并刷新 DialerUtils.fetchMute。实机离线验证了系统输入切换、拨号器静音/解除、静音中退出通话模式和快速切换，三方状态一致。用户确认通话修复，通话项收官。静音同步通过实机接口验证，未另做屏幕目检。

实机 APK 仍登记内核 r199、设备包 r119。已在 7.4.0 的 updates/nura-voice 加载 snd-q6apm 与 snd-soc-sc8280xp，另装 voice-tx.cal、两份双声道 TX 起始配置的 MZV 和修过的 callaudiod。原模块仍在 kernel 目录，原语音图与守护进程备份在设备 /var/lib/nura-voice-199。pmaports 候选为内核 r200（0015）、设备包 r120、temp/callaudiod 0.1.99-r2。模块覆盖仅供当前内核验证，正式升级需撤覆盖，重新 depmod 并核对 modinfo -n。原厂校准文件只在本地，禁止加入公开仓。尚未整包构建或推送。

- 原版真通话接通后 MicState=0，两路 VA PATH_CTL=0x34。手动解除后 0x24，对端仍无声。重启后复现 PipeWire 输入未静音、CallAudio 缓存仍为 OFF。修复空闲状态同步后，离线 SelectMode、MuteMic、取消静音实测双路 0x24 → 0x34 → 0x24。通话、媒体增益均为 90。
- 原厂 kalama_mtp 双麦 TX 图的 ACDB PERSIST 查询返回 32264 字节，含 0xb000003f 和 0xb00000b1 两张 VCPM 0x08001163 表。原驱动仅发普通配置。补丁在 VSID 后注册，单独保留 DMA 区，在关图前注销。DSP 确认两张表注册成功。首次 TX 格式从单声道修到与后续端点一致的双声道。用户已确认对端有声，未单独测量编码器前电平。
- 原通话退出后两功放 REFCLK_INPUT 均残留 0x430，媒体测试音丢失。释放 sysclk 覆盖后，媒体播放读回均为 0x370。离线听筒 → 免提 → off 后，麦克风实测 930/1470 Hz 幅度约 828/1608，接近切换前 839/1637。CSPL 保护在役，路由最终 off。录音列表已从现存两条文件重建，用户确认第二条回放清晰。

## 后续整包工作

当前在机版本为 Plasma 7.4-r199 #200、ESP v137、设备包 r119 加上述覆盖。旧 rootfs 仍为 r117。本地语音图、校准表、指纹 HAL、探针和固件校验通过。后续需构建 r200、r120、callaudiod r2，补 NearDevil 配方并更新工具箱 r53 的旧源码钉。原厂文件保留私有。5E9 由 Marathon 单独跟进。以下为本次修复前的审计和构建记录，历史待办以本节为准。

## 12-27 整机审计与 Marathon 差异

运行 `NURA_WORK="$(dirname "$PWD")" bash script/device-audit.sh --candidate`，对照候选配方和本地仓，25 项通过、系统失败单元 0。默认模式仍对照旧发布钉。距离属性由 busctl 返回 `b true`，已兼容布尔类型前缀。Wi-Fi 与蜂窝均显示 connected，蓝牙、NFC 和 GN5 对焦执行器已枚举，fprintd 能返回一个设备，HAL 在运行。这些检查只覆盖枚举与服务状态。

- **相机已修复**。故障时 Plasma 用户可用 V4L2，但无 system DMA heap 使用权，SoftISP 初始化失败，预览仅得 RAW。设备包 r118 在 73-seat-late 前为 system heap 添加 uaccess，仍限制 DSP/CMA。临时规则验证时 GN5、3P9、5E9、GD2 各有 30 帧预览；安装 r118、撤临时规则、重载 udev 后默认 5E9 再过 30 帧。尚待冷启、拍照保存、切镜及对焦实测。
- **通话音频移植前记录（已由上方 r119 更新）**。Marathon 12-26 备份 r27 的 meizu-call-audio 在役。Nura 有 81voltd、ModemManager、callaudiod，缺路由服务和两份语音图。候选 r34 依赖 org.marathonos.Audio，需改接 Plasma CallAudio，适配实际用户会话、静音和媒体恢复。保留功放保护，勿照搬试验增益。
- **启动与功耗**。Marathon 按控制器查 PM8008 子设备，Nura 仍写死 .1/.2，本次两者都绑定成功。传感器屏障超时 300s 与 Marathon 35s、功耗服务顺序和会话栈各有差异。hexagonrpcd、iio-sensor-proxy 与 ModemManager 的本地补丁哈希相同，发行修订号不同。
- 整包后复验双指与重启解锁、无线重连、挂睡唤醒、相机拍照切镜对焦、通话和 NFC。发布窗口由用户决定。


用户要求本轮暂停，下会话再继续。目标是尽量对齐 Marathon 后收尾 Nura，此后主力转 Marathon。已授权构建、刷写和覆盖 userdata，用户确认数据已处理。**新镜像实机测试通过后才提交、推送**。本轮没有提交、推送或写手机。刷机前复核目标、槽位、设备窗口互斥和刷机红线。

## 历史记录 · Marathon 基线

上轮参考本地 Marathon-Shell `157f76d73`（7.4 r199、设备包 r30）。暂停时 HEAD 仍在该处，工作树已有新交接、APKBUILD、HiFi.conf、通话脚本、两份语音图和 voice-meter 目录。先读彼仓 devices/meizu/meizu20/HANDOFF.md 末尾、VOICE-AUDIO.md 和工作树差异，核对最新真机与打包文件。工具链和包名以当前本地文件为准。

- 12 月 26 日手机运行内核包 r199，apk 登记 r198、设备包 r27。运行态与包登记分开核对。指纹双指登记和重启解锁在 Marathon 已通过，命中率有波动。
- Marathon-Shell 的 temp/nura-handoff-20261226 保存了运行记录、包清单、音频日志、差异和分区备份，仅供本地使用。冷启动校准六连败，优先用彼仓最新音频路由和通话服务，保留功放保护。Plasma 需接 CallAudio、PulseAudio 和实际用户会话，失联静音，双机测试需用户配合。
- 现机修正版 Mu 的 boot_b 备份已通过 Marathon 救援树哈希校验。保留该 Mu，先读回复核。主项外置 DTB，救援项内置树、空 cmdline、无 initrd。Nura 主项须取新根镜像 UUID。禁止照搬 Marathon 的 recovery_a 或直接用本仓旧 Mu。

## 历史记录 · 构建前工作树

1. pmbootstrap 已快进至 3.13.1，保留 pmb/build/init.py 原有本地补丁。pmaports 从本地 3848257f 起，在工作树应用 Nura main 011f6d54 相对共同快照 6185bfab 的部分差异，尚未完成合并。复核 systemd 基础包及 treescan 修复、libcamera、本地其他设备覆盖和未跟踪文件。不要整树盲加。pmbootstrap 工作目录单实例。
2. pmaports 内核候选 7.4-r199，基于 config.sh 的 PIN_LINUX_COMMIT，移入 14 个补丁和配置。已核对本地 git archive 的 commit 和 SHA-512。上轮停在 native chroot 安装 LLVM 依赖，已停止进程并卸载挂载。尚无 r199 APK。先确认源归档和工作区，再以 NURA_WORK 指向工作区根，运行 script/build-kernel.sh --no-tarball。核对 Rust Binder、交叉编译、模块和配置。旧版 r184 发布钉保留，config.sh 候选 PKGVER 已改，勿混刷。
3. Mu 树只改了 NuraBootLib.c 的 FileDevicePath 参数，增量编译产物 mu-r184-0c5248a8.img 仅供比较。主仓 build-kernel.sh、build-rootfs-min.sh 和 config.sh 有草稿。**ESP 外置 DTB 组装、FAT 读回、rootfs 与 APK 对拍、救援树独立校验尚未改完**。旧 verify.sh 仍要求 Mu 与主树一致。新旧镜像不要混用。
4. 设备包 r117 草稿已移入传感器就绪、WoWLAN、NFC 绑定和相机配置。仅复制了 81voltd 和 libfprint 配方。仍需处理指纹 HAL/TA 完整性与 fprintd、通话服务和图、相机库及三路调校、工具版本及依赖。逐项核对源码、校验和、包版本和镜像实际文件。
5. 新镜像通过主项与救援项、读回、桌面与无线、音频通话、双指重启、相机、NFC、传感器与挂睡回归后，更新版本表、清理文档，按用户授权提交推送。保留原有未推工作，逐仓核对远端。发布窗口另计。

## 12-27 续构建 · Plasma 宿主候选

手机仍在 Marathon，实机为 7.4.0-tx3。对齐参照为 Marathon r199 的主设备树和 r30 的在机设备包，工具取 r53，暂留 Nura 的 PulseAudio 路由。此次未刷机，未提交推送。上文旧的内核构建暂停点已过。

- pmbootstrap 已生成 linux 7.4-r199、device 1-r117、firmware 1-r5。内核 16 项输入按 source 顺序重排校验值，保留原校验。主 DTB 与 Marathon 备份同哈希，Rust Binder、EFI DTB loader、指纹试验模块在包。内核包装脚本运行中改过脚本，返回时读偏移错位，pmbootstrap DONE，后续真实 APK 及镜像校验通过。
- 相机 libcamera r23、三路调校、libfprint r111、HAL 与签名固件、81voltd r2、工具 r53 均已进候选。保留旧 chroot 备份，重新构建 Plasma。发布前须处理本地 HAL、探针和签名固件的可复刻来源，不要把二进制盲加入公开仓。
- 本地 artifacts/meizu-meizu20-plasma-mobile-local.img、initramfs-r199.img（直接抽自该镜像）、esp-recovery-v137.img.gz。主项用新 UUID 和外置 DTB，救援项内置树。verify.sh 7.4 传 NURA_WORK、NURA_MU_READBACK（交接备份 boot_b.img）、NURA_ROOTFS_IMG、NURA_CANDIDATE_ESP。已对拍内核、DTB、initramfs、UUID 与救援树。未改变 r184 发布基线。旧版刷写脚本仍指向发布件，禁止直接混用。
- 下一步在切机窗口复核当前 Mu、槽位和镜像，保留现机 Mu。待测 Plasma 首启、无线、传感器、挂睡、相机、双指及重启、NFC 和音频。通话用户态对接另留，Marathon r34 仍是试验工作树。
