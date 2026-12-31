# 魅族 20 · Nura r207 源码候选 · 2027-01-01

**仅完成本地源码和离线验证。** [r206 Final](../MANIFEST.md) 仍为公开版本。当前手机运行 Marathon，本轮未接入手机、切槽、刷写、推送或发布。r207、#208 和 ESP v153 是候选编号，尚无配套整包或实机功耗结果。

## 输入和取舍

从 Nura 内核 `30810e1e`、pmaports `cf83e499`、工具箱 `d48ed55` 出发。已对照 Marathon 远端 `fork/meizu20-port` 的 [cab1bf932](https://github.com/RiverKawa271828/Marathon-Shell/tree/cab1bf932ceeecd0017cd4a640e04ccfade38626/devices/meizu/meizu20) 和 [正式包源](https://github.com/RiverKawa271828/Marathon-Shell/tree/cab1bf932ceeecd0017cd4a640e04ccfade38626/packaging/packages)。此前 df197c577 的试验结论以本表为准。Marathon r226、device r64、MM r8、工具箱 r73、Shell r621 也没有同批整包验收结论。禁止互装 APK。

| Nura 输入 | 已落地 | 边界与回退 |
| --- | --- | --- |
| pmaports `8f0b719a`，Linux 7.4-r207 | 保留 Nura 本地归档。正式补丁 39 份。内建 GENI，主树禁用 I2C8，驱动拒绝救援树中 0x880000 的旧节点。QFS 用 BOB2 → L4B 静态引用，仅 GPIO40 通知，GPIO41 保持输入。 | 早期 0000a–d 已由 Nura 内核覆盖。没有中间指纹覆盖层、0020、手动 PCIe 断电、0038 或 CX_AO 实验树。旧 Mu 和救援树不改。 |
| 同一内核的功耗改动 | DSI PHY 时钟、NB7 拔线、DP AUX、UFS QREF 独立 L1E、PCIe OPP 刷新和寄存器访问保护、无效 PMCSR 过滤、重扫 ASPM、ath12k 站点省电与 50 ms 上限、蓝牙 RX 唤醒、IBS 和 GENI TX 门控。 | 保留 s2idle、WoW D0 和 Btrfs 模块。AOSD/CXSD、睡中拔线复位仍未解决。GT9916 双击只在屏幕熄灭的手势模式下处理，M68 未设导航阈值。 |
| libcamera r27、固件 r6 | 加入镜头分段移动、GN5/OIS 共用供电延后、裁剪和数字增益。0079 是 0087 的前置，GN5 单独打开当前位置探测。AW8697 使用公开 RAM 库、限定波形、TRIG2 和驱动限幅。 | 首次进 1× 和 0.6× 切回仍可能有一次敲击，未证明 OIS 可用。保留反馈守护进程入口，未移入 Marathon 插件、应用权限或专属手势映射。无直驱。 |
| pmaports `6d778d0f`，device r125 | 删除默认无认证 devshell、重复槽标记、noswr、GENI 全局开关及手绑链、声卡补绑、旧网络救援和 NM 空生成器。由 qbootctl-systemd 单独标记，BlueZ 加载 uinput/uhid。只读 DSP 挂载按 GPT 校验。 | 面向全新根。旧版 r206 不会自动关掉已运行的服务。保留 Nura 固定大小最小镜像依赖的扩容遮罩。旧 upgrade.sh 拒绝新内核和设备包。 |
| 设备事件和用户会话 | 按 wiphy 注册启用 magic-packet，不再解开用户的睡眠屏蔽。主项用 nura.entry=0 限定 USB、IPA、UFS 策略。会话与后台 slice 出现时写入 15/50，保留 A510 限制。 | KWin 首次只认领一次 SensorProxy，Plasma 由自身依赖拉起最长约 30 秒的就绪等待。Phosh 不等该门槛。SSC 保留异步重试。 |
| 音频与 GNSS | UCM 先写 SPK 9599、RCV 8626 标定及校验值，再接双路 DSP_TX1。声卡事件触发静音读回。QRTR DMS/LOC 订阅有界等待，XTRA 完成确认后才替换缓存。 | 保留 Nura PulseAudio、callaudiod、通话前保护检查和 81voltd。没有直通回退。右主扬声器损伤，不作音质结论。 |
| ModemManager r8 和 device r125 | 保留原 GNSS 补丁，按主 GW 识别卡槽，限制 IPA QMAP 承载 MTU。rmtfs -s 启动基带，不叠加旧的 30 秒启动或中间版 IPA 等待。启动缺会话才补，插拔由 UIM 通知触发。WWAN 开、USIM 就绪且仍报 sim-missing 才联动重探 MM 与 81voltd。 | 单卡优先，双卡切换暂缓。数据交给 NM 按可用连接和 SIM 运营商选取，46002 用 cmnet，46015 用 cbnet，自动配置低优先级。原有手动配置另核。仅有效 Wi-Fi 上暂停数据承载检查并调整 DNS，门户或失联时恢复。重扫默认关闭。 |
| 工具箱 `15b77bb`，包 r61 | 自检读取机内 PHY 实际 WoWLAN 设置，保持单入口与版本无关。宿主同步改为读回。 | r73 更新器的目录槽方案可移植，r61 尚未集成。未加入 Hub、Pilot 或 Shell 专用逻辑。 |

## 保数据更新器适配判断

复核 Marathon cab1bf932 的 `packaging/packages/meizu20-tools/{planner,boottrial,bootmenu}.py` 和 `scripts/meizu20-update/README.md`。sysa、sysb、trial 是同一根分区内的目录。initramfs 按启动项绑定系统目录，共享 /home、/etc、/var。单份 userdata 不妨碍使用。启动文件不变时原系统还可走离线差异替换。r206 → r207 更换内核，需验证目录槽路线。

1. 复用预检缓存、中断清理、备份、菜单轮换和回退校验。先适配 Nura 镜像格式、发行标识、两种桌面及设备包名，拒绝混配 Marathon 镜像。
2. 在离线副本核对 Mu、100 MiB recovery_a 空间、nura/boot.conf、nura.boot 与 nura.entry、根 UUID 和 initramfs 挂载点。保留救援项，检查新系统启动参数与功耗服务条件一致。
3. 独立验证 r124 → r125 的维护脚本、共享 /etc 和服务链接迁移，尤其不能遗留 devshell。Marathon r48 → r64 允许清单不适用。验证中断、连续升级、回退及个人数据边界后再安排实机。当前不支持直接使用原版更新器。

## 离线证据

- 六个 APKBUILD 输入 SHA-512 核对通过。按 Nura 顺序在干净归档上以零模糊匹配应用补丁。标准 DTB 和 28 个驱动目标文件编译通过。用 `script/check-meizu20-dtb.sh` 核对 I2C8、六条必要 GENI 总线及三处供电引用。宿主缺 Rust 绑定生成工具，局部编译没有覆盖 Rust Binder。正式配方仍强制检查 Binder、GENI 和 Btrfs。
- MM 与 libcamera 在各自缓存源码上完整应用补丁。已用 Alpine aarch64 的 libqmi、libqrtr、glib、musl 交叉编译并链接 GNSS 和通话空闲助手。设备包在隔离目录展开了安装步骤，未执行 pmbootstrap 的 devicepkg 公共生成步骤。三份新增 udev 规则通过 `udevadm verify`。
- 运行 `script/test-backport.sh`。38 项 Nura 测试、11 项工具箱测试及启动、音频、DSP 三组脚本通过。包含合成 ext4 正反例、通话保护拒绝、SIM 插拔、门户和 DNS 回退、定位订阅及功耗采样。测试需要本地已授权的语音图输入。无真实混音器或调制解调器访问。
- 未构建完整 APK、rootfs、ESP，未执行硬件验收。首次正式构建前按[管线](PIPELINE.md)在独占工作目录核对六件输入、包版本、主项和救援项。未推送的提交无法由云端直接拉取。

## 下一次有授权的 Nura 设备窗口

1. **先取 r206 对照。** 只能在独立 Nura 窗口进行。r184 历史 15 分钟 501.5 mW，Marathon r222 全开 30 分钟 236.89 mW、APSS 89.74%。两者条件和计量不同，不能当作 r206 或 r207 的收益。
2. **候选启动。** 新根与同轮 ESP 绑定，先核对回退件、备份、授权。检查无调试监听、单次成功槽标记、总线、指纹、触控、旋转、音频保护及 IMS。使用已配置密钥并已核对主机身份的 SSH 账户，设置 `NURA_SSH_TARGET` 和 `DEVSHELL_IF` 后再做宿主候选审计。构建脚本不会自动启用 SSH 或安装密钥。
3. **优先测联网灭屏。** 对照相同桌面、温度、信号、亮度、卡和后台状态。设备自治运行 `tools/power/meizu20-idle.py --seconds 1800 --wait-unplug 180`，先灭屏、拔线并稳定，结束后取结果。宿主不轮询，不读 clk_summary。核对采样、电量计、计时器、APSS 和无线流量。驻留分解另用 `meizu20-residency.py`。先分开测内核和联网策略，再判收益。不要把单轮差值相加。
4. **回归。** 分别测 Wi-Fi 首包、重连和门户回切、蓝牙收发、单卡冷启及插拔、飞行模式恢复、IMS 通话与短信、四摄及主摄重新对焦、指纹和 PIN、反馈与 NFC。相机单发间隔至少 10 秒。挂睡另获窗口并保持 USB 连接，分开验 RTC 与电源键。
5. **判负。** 有 UIC、I/O、AER、启动失败、保护异常或通信回归即停。候选基线为 pmaports `cf83e499` 与工具箱 `d48ed55`。回退完整配套组合，不能单撤 GENI 或单装旧设备包。已构建时按仓库规则清理坏 APK、重建索引、逐包对拍。涉及写分区或数据恢复时另核授权。绝不恢复开放的调试服务。
