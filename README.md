# nura-meizu-m2381 — Nura (postmarketOS) on Meizu 20

> English version: [README.en.md](README.en.md)

> 一句话：把 Nura（postmarketOS edge + 主线内核）完整跑在魅族 20（m2381 / SM8550 / kalama）上的全流程项目——源码在哪、用哪个工具出哪个镜像、刷到哪个分区、怎么回滚，四件事一张图说完。
>
> 立项时间：**2026-09-20**（魅族 20 开线）；首个里程碑 = 2026-09-29 pmOS 于标准 UEFI 链完整启动。

## 免责与救砖（刷机前必读）

- **免责**：本项目按现状提供。刷机写入系统分区存在**变砖与数据全丢**风险，bootloader
  解锁本身也有安全与保修影响；验证过的基线只有 Flyme 12.6.0.0A + slot b 一种，其他版本
  行为未知。动手前请完整阅读 [docs/FLASHING.md](docs/FLASHING.md)，风险自负——作者不对
  任何设备损坏或数据损失负责。
- **救砖姿态 = 重刷即回家**：刷坏回不进系统时，用 fastboot 重刷 Release 的三件即可回家
  （都是当轮验证过的现役件，配方 → FLASHING §6）。历史回滚锚件自 r80 起不再随 Release
  发布；9008/EDL 线刷是最后通道，不在本项目范围内。
- **本项目不回原厂**：所有镜像都是本项目自建链（Mu-UEFI 固件 + ESP + pmOS rootfs）；
  魅族原厂层（XBL/ABL/super 里的 Flyme）本项目从不触碰、也不提供恢复。想回原厂 Flyme
  需自备官方完整线刷包走原厂通道，本项目不提供。

## 快速开始

镜像 = **Nura（postmarketOS edge）+ plasma-mobile 桌面**（默认 UI），刷完即完整系统：
内核包 + 设备包已烤进 rootfs；登录用户 `user`，密码 `1234`（root 命令用 `sudo`，同密码）。
Release 同时提供 **phosh 版 rootfs**（双 UI 件制，同轮互替，想用哪个刷哪个）。

**路径 A：下载即刷（推荐，无需构建）**——GitHub Release 下载三件套（boot + recovery +
rootfs，现役 Release = r184）与 `SHA256SUMS`，解压两个 gz 后四条命令：

```bash
sha256sum -c SHA256SUMS                 # 全 OK 才继续
fastboot flash boot_b      mu-r184-cc32bfb8.img                 # Mu-UEFI 固件（含设备树）
fastboot flash recovery_a  esp-recovery-v136.img                # ESP = 内核引导腿
fastboot flash userdata    meizu-meizu20-r184-plasma-mobile.img # rootfs（⚠清空全部数据）
fastboot set_active b && fastboot reboot
```

约 1 分钟起 plasma 桌面。**睡眠可直接用**：s2idle 空闲自动睡 + 电源键/RTC 唤醒，
睡眠期间 **WoWLAN 保持 WiFi 连接**（设备包自带服务，零配置），屏灭底噪 ≈0.58W。
**插 SIM 卡即自动注册上网**（数据面全自动；短信可收发，语音未通见状态表）。
首 boot 个别 unit 显示 failed / 向导期小毛病 = 已知非回归，对照
[MANIFEST.md](MANIFEST.md)「已知非回归失败」表，不用慌。

刷机前准备八项（BL 解锁 / Flyme 基线 / 回滚锚）与逐条验证、
回滚救砖 → **[docs/FLASHING.md](docs/FLASHING.md)「快速路径 A：Release 直刷」**。

**路径 B：自己构建**（想改源码 / 出新一轮）：

```bash
script/setup.sh            # 环境体检（钉子/工具链/回滚锚）
script/build-kernel.sh --bump   # 内核 rN+1（tarball→checksum→build）
script/verify.sh           # 交付链对拍（dtb↔FdtBlob 同源等）
script/flash-batch.sh --i-am-present   # 一车刷（需人在设备旁）
```

他机复刻（从零摆构建布局）：`export NURA_WORK=/<你的工作根>` → `script/setup.sh --clone`
（按 `config.sh` 的 PIN_*_GIT 拉四仓 + 官方 pmbootstrap）。

> 两条路径共同前提：**bootloader 已解锁**（本项目不提供解锁 BL 方法，请自行研究）+ 设备为
> **最新 Flyme OTA 已整包更新（更新落在 b 槽）+ b 槽活动**——这是唯一验证过的启动形态
> （验证机 = 12.6.0.0A 落 b 槽；精确版本/官方下载/MD5 见 FLASHING §1）。a 槽启动/未 OTA
> 机型未验证；未来更新的 OTA 同样未验证，勿盲升。

刷机详细教程（含回滚救砖）→ **[docs/FLASHING.md](docs/FLASHING.md)**；**已装机升级**（不刷 userdata、数据保留）→ **[docs/UPGRADE.md](docs/UPGRADE.md)**。
构建管线详解 → [docs/PIPELINE.md](docs/PIPELINE.md)；启动原理与镜像解剖 → [docs/DESIGN.md](docs/DESIGN.md)；启动链逆向深档（ABL 反汇编级 + 复现脚本）→ [docs/BOOT-CHAIN-RE.md](docs/BOOT-CHAIN-RE.md)；睡眠/s2idle 破案全集（printk 挂死 / 取证通道 / 唤醒链 / WoWLAN）→ [docs/SUSPEND-S2IDLE.md](docs/SUSPEND-S2IDLE.md)；面板花屏 case 包（掉电唤醒马赛克 / 移植者排雷表）→ [docs/PANEL-CORRUPTION.md](docs/PANEL-CORRUPTION.md)；音频 bring-up 方法论（直驱路线 / probe 竞态 / 出声必需清单）→ [docs/AUDIO-METHOD.md](docs/AUDIO-METHOD.md)；现役产物与锚点 → [MANIFEST.md](MANIFEST.md)。

## 已装机？升级不重刷（数据全保留）

日常升级 = **两条腿原地升级**：装新内核 apk（模块腿）+ fastboot 刷 ESP（引导腿），
**userdata 不动**——/home、WiFi 配置、装过的应用全保留。全量重刷 userdata 只用于
首次安装 / 换 UI / 换发行版 / 救砖。两步命令与回滚 → **[docs/UPGRADE.md](docs/UPGRADE.md)**。

## 启动链 30 秒

```
XBL → ABL → boot_b: Mu-UEFI (m2381Pkg, 标准 UEFI BootManager)
                 ├─ 读 ESP \nura\boot.conf 选条目：默认条目自动启动，按住音量上 = 进启动菜单
                 ├─ 送核 = 内核（EFI stub）+ cmdline（root=UUID，LoadOptions）+ initrd（EFI_LOAD_FILE2）
                 ↘ recovery_a: ESP (BOOTAA64.EFI = 内核，BootOrder 备援)    root = UUID (userdata, ext4)
四条腿各自独立更新：boot_b = Mu 镜像 ｜ recovery_a = ESP ｜ apk = 内核模块腿 ｜ userdata = rootfs（日常升级只动 ESP + apk 两条 → UPGRADE.md）
```

- **boot_b（Mu 镜像）**：链载 UEFI 固件，内含我们的设备树（FdtBlob）+ NuraBoot 配置引导
  （读 `\nura\boot.conf` 交付 cmdline/initrd）。DT 变了才需要重刷。
- **recovery_a（ESP）**：100MiB FAT32 = `BOOTAA64.EFI`（内核本体）+ `\nura\boot.conf`
  （启动条目表）+ `\nura\initramfs.img`。换内核刷它。
- **apk（模块腿）**：内核包 = vmlinuz + /usr/lib/modules。**刷 ESP ≠ 换模块，两腿必须同轮走**。
- **userdata（rootfs）**：pmOS 根文件系统，日常不动。

为什么长这样、每件镜像内部是什么 → **[docs/DESIGN.md](docs/DESIGN.md)**（启动链原理与镜像解剖）；
启动链完整逆向（stock ABL 反汇编级结论、为什么直刷必死、Mu/BootShim 如何工作、在你设备上的复现指南）→ **[docs/BOOT-CHAIN-RE.md](docs/BOOT-CHAIN-RE.md)**。

## 硬件状态（2026-12-12 @ 现役 #185 / r184 + ESP v136；本表只保现态，进度叙事在私有工作区 experiment-log）

### ✅ 可工作

| 项目 | 说明 |
|---|---|
| 显示 | OLED，60–144Hz 多档刷新 + 背光/自动亮度 |
| 触控 | Goodix 触控 IC；`meizu-touch.service` 定向 geni-i2c 绑定护航（i2c 编号跨 boot 漂移自愈，retrigger glob 化） |
| GPU 加速 | Adreno 740（freedreno/Mesa）；kwin GL 合成 + UBWC 全链实证（kwin/gamescope 双消费者）；devfreq 调频正常（busy 会计钳零件轮已收官） |
| WiFi 双频含 5G | 睡眠保连接（WoWLAN）；5G 扫描单 pdev 频段回归已修（r33） |
| 蓝牙 | 含音频输出 + BLE HID 键鼠/手柄 |
| 充电 + 电量计 | PD 充电；电池电量计 µAh 单位已修 |
| 扬声器播放 | CS35L45 保护 DSP 链在役（BBPE「沙子」已修，r178）；音质验收因右喇叭硬件损伤暂停（见下 ⚠）；直驱 = 硬禁令 |
| 听筒（Earpiece） | 顶部听筒单元已并入 Speaker 对箱（RCV digital 375 / analog 3 boot pin 持久化）；⚠现行路径经保护 DSP 被限幅封顶，用户仍报小声——原厂通话形态（RCV 模式直通）属直驱禁令范围，改法待用户逐案点头（AGENTS / handoff P0-1） |
| 双击亮屏 | plasma 原生开关（设置 → Shell → Double Tap to Wakeup），灭屏双击点亮 |
| 录音/麦克风 | 板载双麦 DMIC0/1：VA 宏 + TX3 端口 + 2.4MHz PDM 时钟；UCM 暴露 Mic1/Mic2 两个单声道输入；HPF 150Hz 上游原样 |
| 视频硬解 | r200 加 gst-iris-meizu20，GStreamer 自动选择 Iris，H.264/HEVC/VP9/AV1 最高实测 4K60 短片，见[实测条件](MANIFEST.md#iris-视频编解码) |
| 视频硬编 | r200 实测 Iris H.264/HEVC 均可生成 4K60 MP4 短片，尚未验证相机录像和录屏 |
| 传感器 + 转屏 | 传感器四类；转屏幅值门/投票门，动中不乱翻 |
| GNSS 定位 + 指南针 | ModemManager AFW 补丁 + XTRA 助手，geoclue 直接可用；罗盘/水平仪页在 Meizu20-Tools |
| 震动 | AW8697 |
| 蜂窝 | 5G NR registered + 插卡即用全自动数据 + 双卡切换 + 短信收发（移动卡；广电卡待 VoLTE 开通） |
| 相机 | 四摄全齐出帧：3P9 广角 GUI 拍照全链 + GN5 主摄/GD2 前摄/5E9 景深直采满帧；GUI 取景方向已正；GD2+5E9 GUI 颜色互换挂优化待办 |
| 手电筒/闪光灯 | SY7808 双芯，plasma 快捷开关已接线 |
| 状态灯特效 | Meizu20-Tools（开机动画/流光/呼吸/骰子/摇动联动） |
| zram | `zram.ko` + `zsmalloc.ko` 随内核包在列（verify.sh 对拍项，早年缺件已销账） |
| Docker 容器 | Docker 守护 + 容器运行实测可用（早轮收官项） |
| NCM USB 网络 | 调试通道（18d1:4ee1，devsh/devpush/devpull 三件走此通道） |
| USB-C host/OTG | U 盘存储主链实测全通；DP 视频外接判负（见 ✗） |
| suspend | s2idle：空闲自动睡 + 电源键/RTC 唤醒 + WoWLAN 保链路；屏灭底噪 ≈0.58W，s2idle 睡态 ≈0.45W |

> **⚠ 硬件损伤说明（2026-12-06）**：右主喇叭（SPK 通道）已定谳**物理损伤**——四轮耳判 +
> 三轮配平实测 + THD 同点位 13.5dB 劣化（35% PA：−30.9 → −17.4 dB），归因 = 早期直驱
> 过驱测试期研磨，修复 = 售后换件。**换件前 SPK 路音质无法客观实测**（任何耳判都被该损伤
> 污染），因此**音质类验收（CS35L45 DSP 保护链效果、耳判主门）暂停，待换件后验证**；
> 功能面（出声 / 路由 / 录音 / 音量控制）不受影响，照常可用。

### ◐ 攻坚中/实验态

| 项目 | 说明 |
|---|---|
| Waydroid | r84 rootfs 实证零补丁跑通；plasma rootfs 未随装 |

### ◐ 挂起（战役冻结、判决与素材都在档，复燃有路径）

| 项目 | 说明 |
|---|---|
| NFC | ST NCI 芯片活体实锤，a80000 I3C 模式定谳，st21nfc 驱动素材在档；**用户态默认摘除** |
| WCD9385/SoundWire 编解码 | stock 自身 `wcd-disabled=1`；本板无 3.5mm、USB-C 模拟音频缺席，无用户可见功能目标——录音走板载 VA 宏双麦，不依赖它 |

### ✗ 不可工作

| 项目 | 说明 |
|---|---|
| 通话音频 | modem 语音会话层 = AGM voice session，远期；前置 = 运营商 IMS 订阅 |
| 指纹 | QFS4008 屏下超声，qbt 栈，主线无驱动 |
| 距离感应（屏下 ToF） | VL53L1 + Adaps dToF 驱动素材在档待平移；近距感应本体已可用（stk_stk3a7x@SSC，prox-guard 口袋守护在役） |
| DP 视频外接 | 板上未焊 fsa4480，判负终审 |
| 深睡 MPM/AOSS | 大后期；普通 s2idle 已可用（见 ✅） |
| IR/UWB | 身份已定：IR = pwm_ir 路径素材在档待移植；UWB = NXP SR100，stock 模块名单坐实 |

硬件不存在：3.5mm 耳机孔、SD 卡槽。

> 蜂窝用户态已随设备包全自动化（插卡即用，NM 标准形态）；NFC 用户态默认摘除仍是
> 拍板形态（省电与稳定），不是功能缺失。

## 三条红线（先读再动手）

1. **刷机需用户在场**：所有写分区动作走 `flash-batch.sh --i-am-present`。
2. **不碰的分区**：xbl/abl/tz/modem、dtbo_b、super、modemst1/2、persist、misc（除非按配方清零）。
3. **两腿铁律**：换内核 = apk（模块）+ ESP（引导）同轮；只刷一条腿 = 半死状态。

## 版本号怎么看（Release 文件名速查）

| 记号 | 例子 | 含义 |
|---|---|---|
| `r184` | `mu-r184-*.img`、`meizu-meizu20-r184-plasma-mobile.img.gz` | **发布轮次** = 内核包 pkgrel，每出一轮 +1。同轮三件（boot / recovery / rootfs）**必须配对使用**，别混搭旧轮。r86 起 rootfs 件名带 UI 后缀（如 `meizu-meizu20-r184-plasma-mobile.img.gz`；phosh 版同名异后缀） |
| `v136` | `esp-recovery-v136.img.gz` | **ESP 版本**，独立计数，每换一次内核腿 +1（与 r 轮无换算关系，v136 恰好陪 r184） |
| `#185` | 上机 `uname -v` | 内核编译号 = **r + 1**（pkgrel+1 烤进内核）。上机第一验证点：看到 #185 = r184 内核真的在跑 |
| `cc32bfb8` | `mu-r184-cc32bfb8.img` | 镜像 sha256 前 8 位，防伪 + 刷后 dd 读回对拍用 |

设计细节与 #N 定律原理 → [docs/DESIGN.md](docs/DESIGN.md)；现役各件对应哪版 → [MANIFEST.md](MANIFEST.md)；**升级操作 → [docs/UPGRADE.md](docs/UPGRADE.md)**。

## 布局原则与源码仓库

本仓只聚**控制面**（脚本 + 文档 + 锚点清单）。源码树原地不动、按 `config.sh` 钉子引用；
厂商资产（meizu20_linux，~29G）永不入 git。

| 仓 | 地址 | 内容 | 分支 |
|---|---|---|---|
| 本项目（控制面） | <https://github.com/RiverKawa271828/nura-meizu-m2381> | 构建/验证/刷写脚本 + 版本钉 + 文档 + Release | master |
| fork 内核 | <https://github.com/RiverKawa271828/linux-mobile-ports> | fork torvalds/linux，魅族 20 增量 commit | meizu20-t4b |
| Mu-UEFI 固件 | <https://github.com/RiverKawa271828/Mu-Silicium> | fork Project-Silicium/Mu-Silicium，m2381Pkg | meizu20-mars-port |
| Mu Binaries | <https://github.com/RiverKawa271828/Device-Binaries> | Mu 设备二进制 submodule（钉 `036ba9f7`） | main |
| pmaports | <https://github.com/RiverKawa271828/pmaports> | 内核/设备/固件三包 + hexagonrtc 补丁 | meizu20 |

工具链用官方 pmbootstrap（gitlab.postmarketos.org，`setup.sh --clone` 自动拉取）。
复刻路径：clone 本仓 → `export NURA_WORK=/<工作根>` → `script/setup.sh --clone`（按
`config.sh` 的 `PIN_*_GIT` 拉齐上述四仓 + pmbootstrap，回滚锚用 `--fetch-release` 补齐）。

## 治理

- 版本纪律：`#N = pkgrel + 1`（上机 `uname -v` 直接对）；包状态随改随提交；构建前 checksum。
- 硬定律与操作纪律的单一事实源在私有工作区仓的 AGENTS.md（未公开），本仓不复制、只引用。
- 项目名 `nura-meizu-m2381`（全小写 kebab；机器引用一律此名，人读标题随意）。

## 致谢

- [shum-elli/meizu20-linux](https://github.com/shum-elli/meizu20-linux) —— 本仓 r91 的下游增量适配
  发行版；蜂窝数据面（TD-11）破案的头号情报源：**IPA IMEM 恒等映射缺口**（stock
  `qcom,additional-mapping` 的主线化修法）与 MM 拨号形态实证——映射修复与数据面
  打通直接受其诊断指引。
- [UniXNU/QcomBaseband](https://github.com/UniXNU/QcomBaseband) —— 蜂窝数据面破案的关键情报源：
  DPM Open Port 端口真值与 WDS 生命周期状态机（iPad 基带 QMI 结构的公开整理）。
- [leluo123/m2468-mainline](https://github.com/leluo123/m2468-mainline) —— 魅族 21 Note 主线移植：
  蜂窝 userspace 白嫖件（bind_all/data_daemon/modem_daemon/mux_matrix）与 bind-mux/DMS 配方
  （`tools/cellular/` 内收编件出处同仓）。
- [Project-Silicium/Mu-Silicium](https://github.com/Project-Silicium/Mu-Silicium) —— m2381Pkg
  UEFI 固件的上游基础（本仓 fork `meizu20-mars-port`；mars 初始支持出自 silime 的早期工作）。
- [silime](https://github.com/silime/linux) —— 魅族 20 早期主线研究与启动链基点。
- [meizu20-m2381](https://github.com/meizu20-m2381) —— 魅族 20 GKI 6.18 / Android 17 移植线
  的 vendor 驱动源码集（modules 仓 8805 文件）：SY7808 闪光灯重构源码终结了寄存器地图逆向
  残面，AW8697 原厂效果全表/校准配方、NFC（st21nfc）/IR（pwm_ir）/视频编码（EVA）/屏下
  双 ToF 距离感应等驱动素材与 219 模块 stock 全名单皆出自该仓；其上游
  [baizhi958216/android_kernel_meizu_m2391](https://github.com/baizhi958216/android_kernel_meizu_m2391)
  的 stock 内核源码亦为相机 C-PHY 参数对拍的真值来源。
- [meizu-m2381](https://github.com/meizu-m2381)（PixelOS 17 移植线）—— 同机情报交叉印证：
  s2idle 深睡指纹、AW8697 原厂 RAM 波形映射/增益语义、指纹 = QFS4008 屏下超声定谳。
- 上游 Linux / [postmarketOS](https://postmarketos.org) / Alpine —— `drivers/net/ipa`、`rmnet`
  内核件与 pmbootstrap 工具链底座。
