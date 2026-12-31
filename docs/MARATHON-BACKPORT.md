# 魅族 20 · Nura r207 源码候选 · 2027-01-01

**源码与离线验证通过，云构建只上传草稿。** [r206 Final](../MANIFEST.md) 仍为公开版本。当前手机运行 Marathon，本轮未接入手机、切槽、刷写或公开发布。r207、#208 和 ESP v153 是候选编号，尚无配套整包或实机功耗结果。

## 输入和取舍

从 Nura 内核 `30810e1e`、pmaports `cf83e499`、工具箱 `d48ed55` 出发。已对照 Marathon 远端 `fork/meizu20-port` 的 [cab1bf932](https://github.com/RiverKawa271828/Marathon-Shell/tree/cab1bf932ceeecd0017cd4a640e04ccfade38626/devices/meizu/meizu20) 和 [正式包源](https://github.com/RiverKawa271828/Marathon-Shell/tree/cab1bf932ceeecd0017cd4a640e04ccfade38626/packaging/packages)。此前 df197c577 的试验结论以本表为准。Marathon r226、device r64、MM r8、工具箱 r73、Shell r621 也没有同批整包验收结论。禁止互装 APK。

| Nura 输入 | 已落地 | 边界与回退 |
| --- | --- | --- |
| pmaports `8f0b719a`，Linux 7.4-r207 | 保留 Nura 本地归档。正式补丁 39 份。内建 GENI，主树禁用 I2C8，驱动拒绝救援树中 0x880000 的旧节点。QFS 用 BOB2 → L4B 静态引用，仅 GPIO40 通知，GPIO41 保持输入。 | 早期 0000a–d 已由 Nura 内核覆盖。没有中间指纹覆盖层、0020、手动 PCIe 断电、0038 或 CX_AO 实验树。旧 Mu 和救援树不改。 |
| 同一内核的功耗改动 | DSI PHY 时钟、NB7 拔线、DP AUX、UFS QREF 独立 L1E、PCIe OPP 刷新和寄存器访问保护、无效 PMCSR 过滤、重扫 ASPM、ath12k 站点省电与 50 ms 上限、蓝牙 RX 唤醒、IBS 和 GENI TX 门控。 | 保留 s2idle、WoW D0 和 Btrfs 模块。AOSD/CXSD、睡中拔线复位仍未解决。GT9916 双击只在屏幕熄灭的手势模式下处理，M68 未设导航阈值。 |
| libcamera r27、固件 r6 | 加入镜头分段移动、GN5/OIS 共用供电延后、裁剪和数字增益。0079 是 0087 的前置，GN5 单独打开当前位置探测。AW8697 使用公开 RAM 库、限定波形、TRIG2 和驱动限幅。 | 首次进 1× 和 0.6× 切回仍可能有一次敲击，未证明 OIS 可用。保留反馈守护进程入口，未移入 Marathon 插件、应用权限或专属手势映射。无直驱。 |
| pmaports `6d778d0f`，device r125 | 删除默认无认证 devshell、重复槽标记、noswr、GENI 全局开关及手绑链、声卡补绑、旧网络救援和 NM 空生成器。由 qbootctl-systemd 单独标记，BlueZ 加载 uinput/uhid。只读 DSP 挂载按 GPT 校验。 | 面向全新根。旧版 r206 不会自动关掉已运行的服务。保留 Nura 固定大小最小镜像依赖的扩容遮罩。旧 upgrade.sh 拒绝新内核和设备包。 |
| 设备事件和用户会话 | 按 wiphy 注册启用 magic-packet，不再解开用户的睡眠屏蔽。主项与目录槽用 nura.entry=0 或 2 限定 USB、IPA、UFS 策略。会话与后台 slice 出现时写入 15/50，保留 A510 限制。 | KWin 首次只认领一次 SensorProxy，Plasma 由自身依赖拉起最长约 30 秒的就绪等待。Phosh 不等该门槛。SSC 保留异步重试。 |
| 音频与 GNSS | UCM 先写 SPK 9599、RCV 8626 标定及校验值，再接双路 DSP_TX1。声卡事件触发静音读回。QRTR DMS/LOC 订阅有界等待，XTRA 完成确认后才替换缓存。 | 保留 Nura PulseAudio、callaudiod、通话前保护检查和 81voltd。没有直通回退。右主扬声器损伤，不作音质结论。 |
| ModemManager r8 和 device r125 | 保留原 GNSS 补丁，按主 GW 识别卡槽，限制 IPA QMAP 承载 MTU。rmtfs -s 启动基带，不叠加旧的 30 秒启动或中间版 IPA 等待。启动缺会话才补，插拔由 UIM 通知触发。WWAN 开、USIM 就绪且仍报 sim-missing 才联动重探 MM 与 81voltd。 | 单卡优先，双卡切换暂缓。数据交给 NM 按可用连接和 SIM 运营商选取，46002 用 cmnet，46015 用 cbnet，自动配置低优先级。原有手动配置另核。仅有效 Wi-Fi 上暂停数据承载检查并调整 DNS，门户或失联时恢复。重扫默认关闭。 |
| 工具箱 `71505d6`，包 r62 | 自检读取机内 PHY 实际 WoWLAN 设置，保持单入口与版本无关。宿主同步改为读回。 | 接入 r74 共用后端与 Kirigami 更新页。未加入 Hub、Pilot 或 Shell 专用逻辑。 |

## 共用更新器与云构建

Nura pmaports `2ec6b0df` 固定 Marathon r74 `2104a62579e09149d6b87bb2464bacfcecbf5569` 六个原始文件，逐字节对照通过。以 nura 配置打包，不能在运行时切换发行版。Nura 工具箱 r62 只开放同桌面的目录槽升级。独立授权检查和安装，工具箱随系统一起交付。旧 Marathon 的固定布局只用于其历史恢复。两边不互装 APK。

- r207 是首个写入 /usr/lib/nura-release 的候选。r206 和 Marathon 都不能通过改名保数据切换过来。首次使用需完整备份、安装和授权。共享 /etc、/home、/var 的变化不随回退撤销。见[升级说明](UPGRADE.md)。
- 对同一提交重跑策略、共享服务、中断、缓存、取消重试及备用槽验证。v151 ESP 普通文件五轮 sysa、sysb、trial、sysa、sysb，第一和第四轮回退及模拟中断恢复与原件逐字节一致。两桌面合成 ext4 与实际 Mu、ESP 副本完成 ZIP 演练。拒绝混桌面、错误机型包、异常 DTB 与错误 UUID。工具箱新增 C++ 控制器经 Qt 6 moc 和语法检查，页面用模拟 Kirigami 容器无屏加载，未做实机认证、写入或升级。
- [构建管线](PIPELINE.md) 只上传共享 Mu、ESP 和两个桌面根的四个 ZIP 及 SHA256SUMS。云端新根还须通过 APK 元数据、服务清单、完整后端、启动参数、模块和双桌面配对检查。首次全量验收和今后跨版本实机升级分开记录。

## 离线证据

- 六个 APKBUILD 输入 SHA-512 核对通过。按 Nura 顺序在干净归档上以零模糊匹配应用补丁。标准 DTB 和 28 个驱动目标文件编译通过。用 `script/check-meizu20-dtb.sh` 核对 I2C8、六条必要 GENI 总线及三处供电引用。宿主缺 Rust 绑定生成工具，局部编译没有覆盖 Rust Binder。正式配方仍强制检查 Binder、GENI 和 Btrfs。
- MM 与 libcamera 在各自缓存源码上完整应用补丁。已用 Alpine aarch64 的 libqmi、libqrtr、glib、musl 交叉编译并链接 GNSS 和通话空闲助手。设备包在隔离目录展开了安装步骤，未执行 pmbootstrap 的 devicepkg 公共生成步骤。三份新增 udev 规则通过 `udevadm verify`。
- 运行 `script/test-backport.sh`。38 项 Nura 测试、11 项工具箱测试及启动、音频、DSP、分发四组脚本通过。包含合成 ext4 正反例、通话保护拒绝、SIM 插拔、门户和 DNS 回退、定位订阅及功耗采样。测试需要本地已授权的语音图输入。无真实混音器或调制解调器访问。
- 未构建完整 APK、rootfs、ESP，未执行硬件验收。首次正式构建前按[管线](PIPELINE.md)在独占工作目录核对六件输入、包版本、主项和救援项。云端通过 Nura 包源读取共用后端快照，无需检出 Marathon 开发分支。

## 下一次有授权的 Nura 设备窗口

1. **先取 r206 对照。** 只能在独立 Nura 窗口进行。r184 历史 15 分钟 501.5 mW，Marathon r222 全开 30 分钟 236.89 mW、APSS 89.74%。两者条件和计量不同，不能当作 r206 或 r207 的收益。
2. **候选启动。** 新根与同轮 ESP 绑定，先核对回退件、备份、授权。检查无调试监听、单次成功槽标记、总线、指纹、触控、旋转、音频保护及 IMS。使用已配置密钥并已核对主机身份的 SSH 账户，设置 `NURA_SSH_TARGET` 和 `DEVSHELL_IF` 后再做宿主候选审计。构建脚本不会自动启用 SSH 或安装密钥。
3. **优先测联网灭屏。** 对照相同桌面、温度、信号、亮度、卡和后台状态。设备自治运行 `tools/power/meizu20-idle.py --seconds 1800 --wait-unplug 180`，先灭屏、拔线并稳定，结束后取结果。宿主不轮询，不读 clk_summary。核对采样、电量计、计时器、APSS 和无线流量。驻留分解另用 `meizu20-residency.py`。先分开测内核和联网策略，再判收益。不要把单轮差值相加。
4. **回归。** 分别测 Wi-Fi 首包、重连和门户回切、蓝牙收发、单卡冷启及插拔、飞行模式恢复、IMS 通话与短信、四摄及主摄重新对焦、指纹和 PIN、反馈与 NFC。相机单发间隔至少 10 秒。挂睡另获窗口并保持 USB 连接，分开验 RTC 与电源键。
5. **判负。** 有 UIC、I/O、AER、启动失败、保护异常或通信回归即停。候选基线为 pmaports `cf83e499` 与工具箱 `d48ed55`。回退完整配套组合，不能单撤 GENI 或单装旧设备包。已构建时按仓库规则清理坏 APK、重建索引、逐包对拍。涉及写分区或数据恢复时另核授权。绝不恢复开放的调试服务。
