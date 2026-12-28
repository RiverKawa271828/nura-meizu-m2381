# 魅族 20 上的 Nura

[English](README.en.md) · [下载镜像](https://github.com/RiverKawa271828/nura-meizu-m2381/releases/latest) · [刷机教程](docs/FLASHING.md) · [镜像清单](MANIFEST.md)

魅族 20（m2381，骁龙 8 Gen 2）的 Linux 移植。Mu-UEFI 引导主线 Linux 分支，用户空间采用 Nura（postmarketOS edge），默认桌面为 Plasma Mobile。本仓维护构建、刷写和验收脚本。

**r206 · Linux 7.4 · Plasma Mobile / Phosh**　以下介绍当前源码。可下载的版本与配套文件以 [Releases](https://github.com/RiverKawa271828/nura-meizu-m2381/releases) 为准。

## 免责与救砖

仅验证过解锁的 m2381、Flyme 12.6.0.0A、活动槽 b。**刷写 userdata 会清空全部数据，刷错分区可能导致设备无法启动。** 请先备份。项目按现状提供，风险由使用者承担。恢复 Nura 见[刷机教程第 6 节](docs/FLASHING.md)，恢复 Flyme 需自备官方线刷包。

## 安装

1. 按[刷机教程](docs/FLASHING.md)确认机型、槽位和 fastboot 连接。下载同一版的 Mu、ESP、一个桌面的根镜像和 `SHA256SUMS`，先校验，再解压。
2. 在机旁按教程逐项刷写并读回。Mu 写入 `boot_b`，ESP 写入 `recovery_a`，根镜像写入 `userdata`。不要混用不同轮次的文件。
3. 首次登录用 `user` 和 `1234`，请及时改密。用 `uname -v` 对照所下载版本的内核编号，再完成首启检查。跨版本安装前请先核对[升级限制](docs/UPGRADE.md)。

## 硬件支持

下表汇总历次实机结果，包括本轮现场更新。[镜像清单](MANIFEST.md)记录整包验收范围，[技术债](docs/TECH-DEBT.md)记录待复测问题。

| 硬件与功能 | 状态 | 已测范围与限制 |
|---|---|---|
| 显示 | 可用 | OLED，60–144 Hz 多档刷新、背光和自动亮度 |
| 触控 | 可用 | Goodix 多点触控 |
| 双击亮屏 | 可用 | Plasma 外壳设置中可切换 |
| GPU 加速 | 可用 | Adreno 740，Mesa freedreno、KWin 合成、UBWC |
| Wi-Fi | 可用 | 2.4 / 5 GHz，WoWLAN 保持连接 |
| 蓝牙 | 可用 | 音频输出、BLE 键鼠和手柄 |
| 蜂窝数据与短信 | 可用 | 5G 注册、自动联网、双卡切换、短信收发。受运营商支持限制 |
| 通话音频 | 可用 | 双向语音、听筒与免提切换、静音同步、挂断后播放 |
| 充电与电量计 | 可用 | USB PD 充电、电量与容量读数 |
| 扬声器播放 | 部分可用 | CS35L45 保护链在用。测试机右主喇叭受损，音质待换件复核 |
| 听筒 | 部分可用 | 通话可用，媒体播放响度受保护链限制 |
| 录音与麦克风 | 可用 | Mic1 / Mic2 可切换，双单声道，不能同时独立采集 |
| 视频硬解 | 可用 | Iris 自动选择 H.264、HEVC、VP9、AV1，最高实测 4K60 合成短片 |
| 视频硬编 | 部分可用 | Iris H.264、HEVC 通过 4K60 短片，持续录像和录屏待验 |
| 主摄 GN5 | 可用 | 实拍通过，近远对焦重复性待复测 |
| 广角 3P9 | 可用 | 取景与拍照通过 |
| 前摄 GD2 | 可用 | GRBG，室内实拍正常 |
| 景深 5E9 | 可用 | GBRG，已验证室内曲线，饱和度低于主摄 |
| 手电筒与闪光灯 | 可用 | SY7808，Plasma 快捷开关 |
| 灯环特效 | 可用 | 开机动画、呼吸、流光、骰子、摇动联动 |
| 传感器与转屏 | 可用 | SSC 传感器、自动转屏 |
| 距离感应 | 部分可用 | SSC 检测可用。Plasma Dialer 6.8.4 未提供通话贴耳熄屏，屏下 ToF 未接入 |
| 定位与指南针 | 可用 | 户外定位、各星座参与定位数、罗盘和水平仪 |
| 振动 | 可用 | AW8697，沿用系统反馈 |
| 指纹 | 可用 | QFS4008 双拇指录入、Plasma 锁屏解锁及开关 |
| NFC | 部分可用 | 开关、卡型和 UID 已验。普通 NDEF 实卡及同卡重贴待验 |
| 红外发射 | 可用 | 工具箱摩尔斯码，已观察 SOS 三短三长三短 |
| USB 网络 | 可用 | NCM 调试与文件传输 |
| USB-C OTG | 可用 | U 盘存储读写 |
| 挂睡与唤醒 | 部分可用 | s2idle 可用。曾遇睡中拔线复位和空闲挂睡唤醒失败 |
| zram | 可用 | 内核包提供 zram 和 zsmalloc 模块 |
| Docker | 可用 | 守护进程和容器运行通过 |
| Waydroid | 实验性 | 早期镜像验证，未预装 |
| WCD9385 / SoundWire | 未支持 | 原厂配置禁用，未接入模拟音频 |
| DP 视频输出 | 未支持 | 板上未装 FSA4480 |
| 深睡 MPM / AOSS | 未支持 | 当前使用 s2idle |
| UWB | 未支持 | NXP SR100 尚未接入 |

本机没有 3.5 mm 耳机孔和 SD 卡槽。

## 开发

从 [构建管线](docs/PIPELINE.md) 和 [启动设计](docs/DESIGN.md) 开始。源码分仓维护，[config.sh](config.sh) 记录路径和版本。构建需要配套的固件和设备输入包，取件与校验步骤见构建管线。

[内核](https://github.com/RiverKawa271828/linux-mobile-ports) · [Mu](https://github.com/RiverKawa271828/Mu-Silicium) · [设备二进制](https://github.com/RiverKawa271828/Device-Binaries) · [pmaports](https://github.com/RiverKawa271828/pmaports) · [工具箱](https://github.com/RiverKawa271828/meizu20-tools) · [GPLv3](LICENSE)

## 致谢

感谢 [Project Silicium](https://github.com/Project-Silicium/Mu-Silicium) 和 [silime](https://github.com/silime/linux) 的启动与内核工作，[shum-elli](https://github.com/shum-elli/meizu20-linux)、[UniXNU](https://github.com/UniXNU/QcomBaseband) 和 [leluo123](https://github.com/leluo123/m2468-mainline) 的蜂窝研究，以及 [meizu20-m2381](https://github.com/meizu20-m2381) 和 [meizu-m2381](https://github.com/meizu-m2381) 的同机适配资料。
