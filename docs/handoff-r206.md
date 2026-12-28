# 魅族 20 · r206 · pstore 与 Gunyah 交接 · 2026-12-28

现机 Plasma Mobile r206 #207 / v151 / device r124 / 工具箱 r60。原 r203 根，boot_b 已单独升级至 Mu fffc760b。见[配对与验收](../MANIFEST.md)。r203 仍是草稿，云构建、推送和发布暂停。未获新授权不重启、挂睡或刷写。

## 下个会话 · 按用户安排先做 Gunyah 虚拟机

等用户开工，不继承本轮设备授权。建议在独立实验分支推进，不改在机日用基线。第一步在宿主对照 [librevm 的 7.2 驱动](https://github.com/code002-2/librevm/tree/56918558e2c4303cda803a655ea716869c551b71/packaging/gunyah-driver-7.2)和[三星 SM-X910 社区补丁](https://github.com/agcarbajo/ubuntu-galaxy-tab-s9-ultra/blob/bb521073994e17c2dbf1110e7d71d8c6d0ae5795/kernel/patches/gunyah-host-vm-manager.patch)，核对 Linux 7.4 兼容性及 Mu 如何传递当次启动的资源管理器信息。未移植或安装任何 VM 组件。

1. 现机 Linux 在 EL1。高通旧版 UID 四字已实测，见[启动链 §6.3.1](BOOT-CHAIN-RE.md#631-flyme-和-r206-从-panic-到复位)。不用重复查询。三星的旧版 HVC 和平台保护可参考，不能仅凭 UID 认定所有接口可用。
2. Flyme 的 `qcom,resource-manager` 已绑定 gh_rm_driver，v151 主项 DTB 没有 /hypervisor。参考驱动查找 gunyah-resource-manager。先确认本机当次启动的消息队列能力 ID 和中断来源，勿硬编码历史值、移用他机参数或直接套用三星私有调用。
3. 分开验收资源管理器通信、/dev/gunyah 注册、VM 对象创建与释放、最小 ARM64 客户机启动与退出。前三项成功不能证明客户机能运行。先验证底层，再考虑 crosvm 和界面。三星项目关闭了 Gunyah 看门狗，VM 方向不依赖本轮看门狗改动。

## pstore · 本轮停点

- **写入与留存**。r206 单条 2 级日志写入前后 console 签名有效，start 和 size 均从 0 增至 42，未读正文。一次同布局正常 cold 重启未经过 fastboot，约 25 ms 时八个旧签名全零。标记仅在上轮 journal，归档因空目录跳过。不要重复同一测试。panic 留存、睡中复位原因和 DDR 丢失阶段仍未确定。
- **复位路径**。现机 kernel.panic=120、download_mode=off。Gunyah 看门狗有驱动无平台设备，实测 UID 与主线要求不匹配。按主线格式只读 STATUS 成功，采样时关闭、未过期。原厂分别设置预警和复位时间，主线同时设置。未试控制、改时限、喂狗或看门狗复位。详见[接口对照](BOOT-CHAIN-RE.md#632-旧版-gunyah-看门狗兼容范围)。
- **若续做 pstore**，先分开评估本机限定的识别兼容和 panic 专用复位策略。主线 probe 会要求关闭看门狗，注册优先级为 0，单改 UID 无法复刻 Flyme。保持 cold，暂缓 Mu 两点采样，不主动触发崩溃。
- **现场**。两次临时诊断模块均已卸载，设备与宿主临时件已清理。本次启动 taint 为 4100，含外部模块标志。最后核对系统 running、DPMS Off。未更换内核、Mu 或 ESP。

现机为本地 Mu `fffc760b`（Mu 提交 `19403b77`），原 Mu `1ad82a74` 可回退。新组合启动、触控、Wi-Fi 和候选审计 30/30 已通过。不要重复刷写。云端输入仍为旧版。Mu 源树中既有的 VolumeHandle 修正和子模块改动已保留，救援树构建差异见[构建管线](PIPELINE.md)。

## 结论与下一步

- r206 主项触控 AVDD 已从 L14B 改为 L9B。用户确认 RTC 挂睡前后解锁、滑动和双指正常，PMIC 读回 L9B 开、L14B 关。随后单刷 Mu，启动管理器不再发出 SD 初始化事件。L8B 已关闭，L9B 开启，L14B 关闭，UFS 原根、显示和触控正常。上述挂睡实测使用旧 Mu，新 Mu 未重测挂睡。详见[板级对照](DTB-M2381-AUDIT.md)。NFC 供电和 mzversion 保留页待核。
- r204 的 0xa8000000 布局与解压后的 Mu 载荷重叠。r205 回到原厂 0xa5100000、2 MiB、no-map，保留七个记录槽及 console。v150、v151 仅主项启用 `ramoops.dyndbg=+p`。同布局 cold 重启后八个旧签名均为零，留存未通过，未验证 panic。不得再试 warm、主动触发崩溃、裸读 IMEM、写 PIL 或猜地址。见[启动链 §6.3](BOOT-CHAIN-RE.md#63-ramoops-地址与启动链)。
- 保留 r204 的 Wi-Fi 修改。r204 已验联网 RTC 约 34 秒和未关联电源键 430 秒，均保持两级 D0。未覆盖故障时长和功耗，自动复位原因未定。r206 联网 RTC 约 35 秒，Wi-Fi 已回连。
- 主项 v151 与 r206 模块配套，救援树未动。使用 `script/device-audit.sh --candidate`，等音频路由完成校准核验再判定。

## 下一轮按用户窗口逐项复验

- [ ] 首启向导、信号稳定、键盘。记录是否出现启动色块，勿为取证自行重启。
- [ ] Wi-Fi 联网、蓝牙、自动亮度、旋转、短信收发、定位、Waydroid。
- [ ] 双机通话核对上行、听筒、免提、静音与挂断后媒体恢复。保留 CSPL 保护，贴耳熄屏仅观察原生表现。
- [ ] 重新录入指纹，复验普通亮屏、灭屏超过 40 秒后亮屏、指纹与 PIN 回退。
- [ ] 确认通话空闲、会话已锁定，保持 USB 连接。默认根端口权限下复测电源键。确认一次短按亮屏、指纹验证恢复、Wi-Fi 回连。睡中勿拔线。
- [ ] Plasma Camera 四摄、GN5 对焦、5E9 色彩、视频录放。单发至少间隔 10 秒，按硬件路径选镜。
- [ ] 灯光秀、红外、NFC 实卡与重贴。勿带电解绑 NFC。

双卡与工具箱刷新率按用户决定暂缓。Marathon 已收到清单，需独立验收，不互装 APK。旧记录见[归档](archive/handoff-nura-20261228.md)。
