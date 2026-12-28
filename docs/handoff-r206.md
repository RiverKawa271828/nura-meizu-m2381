# 魅族 20 · r206 · pstore 与 Gunyah 交接 · 2026-12-28

现机 Plasma Mobile r206 #207 / v151 / device r124 / 工具箱 r60。原 r203 根，boot_b 为实验 Mu bb74ea24，直接回退件 e168d065。见[配对与验收](../MANIFEST.md)。r203 仍是草稿，云构建、推送和发布暂停。未获新授权不重启、挂睡或刷写。

## 下个会话先查 Flyme 原厂如何回收 VMID

用户指定下轮先解决 VMID 回收。本轮已收尾，等用户开工。先在宿主查原厂调用链，不重复申请、不猜号释放、不自行重启。历史设备授权不自动延续。

1. 从本机 Flyme 的 `gh_rm_drv.ko` 中 `gh_rm_vm_alloc_vmid`、`gh_rm_vm_dealloc_vmid` 和 `gh_rm_vm_reset` 向上追调用方。消息号和 4 字节请求已核对，重点查谁在何种状态下调用，正常退出与初始化失败是否走同一清理路径。
2. 分清动态分配和预留 VMID，核对原厂是否等待状态通知、如何处理 0xffffffff，以及有无固件确认回收的证据。仅有导出函数或清除本地记录不足以确认回收。[公开 RM 实现](https://github.com/quic/gunyah-resource-manager/blob/develop/src/vm_mgnt/vm_mgnt.c)允许从 LOAD 删除，不能外推本机。
3. 本轮未保存分配到的具体 ID，可能仍占用一个名额。先明确可验证的回收方案，再安排实机复验。客户机和 librevm 暂缓。

## Gunyah VM 实机进度

Mu 分支 `codex/m2381-gunyah` 的 `d59639a2` 已上机。只刷 boot_b，未换内核、ESP、根或救援树。主项 `gh:dt=0 tbl=1`，Linux 已确认收到当次资源。无需重刷或重复查询。见[配对](../MANIFEST.md)及[验证源码](../tools/gunyah/README.md)。

- **资源和通信通过**。BootShim 保存 x0，SEC 校验入口 FDT，NuraBoot 仅为主项发布 56 字节 EFI v1 配置表。临时 nura_rm 验证队列和中断描述，经旧版 HVC IDENTIFY 确认 API v1。一次本机 GET_STATUS 读到匹配的成功回包，vm_status=3（宿主运行中）。只用轮询，未验证 IRQ 送达。
- **Linux 对象通过**。临时 nura_vm 用 EFI 校验替代 DT 探测，沿用三星参考驱动的 VM 分配及文件操作。root 0600 的 /dev/gunyah 可创建带 CLOEXEC 的匿名 VM 文件。保留参数被拒，dup 后关闭原句柄仍有一个对象，最后关闭后对象数及模块引用归零。此构建禁用 VM ioctl 和 RPC，无 HVC/SMC 指令，不能启动客户机。
- **动态 VMID 申请成功，回收未确认**。同次启动，临时模块 `88ff7be` 只发一次 0x56000001，4 字节全零请求，成功回包的 ID 有效且不同于宿主。立即以该 ID、不同序号发送 0x56000002。匹配错误回包 0xffffffff，按[高通公开定义](https://github.com/quic/gunyah-resource-manager/blob/develop/include/rm_types.h)为未实现。模块初始化返回 −121，模块未驻留。未保留 ID 数值，无法据此定向查询或释放。该 ID 可能仍占用，不猜号、不重复申请、不开客户机。
- **现场**。临时文件及模块已清，系统 running，Plasma active，失败单元 0，taint 仍为 4100。候选审计 30/30 在申请前。没有借出内存、重启、改看门狗或刷写。本仓当前模块仅允许 GET_STATUS，申请路径只保留宿主测试。

## Gunyah VM 宿主初评

### 资源在哪里丢失

- 三份 Flyme 运行时 FDT 的 `/hypervisor` 下均有兼容 `qcom,resource-manager-1-0` 和 `qcom,resource-manager` 的节点。按两个 64 位数拆开 `reg`，TX 和 RX 各有三个不同值。两组中断描述在三个样本中一致，仍应随当次资源一起取得。没有证据证明 Mu 这条启动路径收到的内容与 Flyme 相同。
- [ABL 入口](BOOT-CHAIN-RE.md)以 x0 传 DTB。核对 SHA-256 后反汇编上一版 Mu fffc760b，解压载荷偏移 0x44 首次改写 x0，0x54 执行看门狗 SMC，之前未保存 x0。Mu 的 `Sec/AArch64/ModuleEntryPoint.S` 也复用 x0。仅改 DXE 已太晚。
- Linux 7.4 的 `drivers/firmware/efi/libstub/fdt.c` 在成功加载命令行 DTB 后跳过配置表 DTB。v151 主项走外置树，只改 Mu 内置树会漏掉主项。Mu 的 MemoryMapLib 已将从 0x80000000 起的 18 MiB 标为 NOMAP/Reserv，不能仅据 DTS 缺少同名节点断定内存被占用，实验前核对最终 EFI 内存图。

### 两份驱动与 7.4

在内核 `30810e1e` 归档副本上，以 r206 包配置为起点，打开 VIRT_DRIVERS 和相应内建驱动，保持 VIRTUALIZATION 关闭。宿主 Clang 24、ARM64、LLVM=1，olddefconfig 后未保留 Rust。仅测目标文件，未做整核链接或 APK 构建。

- [librevm 7.2](https://github.com/code002-2/librevm/tree/56918558e2c4303cda803a655ea716869c551b71/packaging/gunyah-driver-7.2) 的 02、03、04 可依次应用。内建编译在 vm_mgr.h 失败，7.4 缺少 `vma_interval_tree_foreach`，两处 `set_direct_map_*_noflush` 还需页数。另有标准 UID、现代 HVC 及 `/hypervisor` 下 `gunyah-resource-manager` 的匹配要求。
- [SM-X910 补丁](https://github.com/agcarbajo/ubuntu-galaxy-tab-s9-ultra/blob/bb521073994e17c2dbf1110e7d71d8c6d0ae5795/kernel/patches/gunyah-host-vm-manager.patch) 仅 mailbox Makefile 上下文不合。跳过该文件后按补丁原文追加 gunyah-msgq.o 规则，启用 GUNYAH、QCOM 平台、VCPU、IRQFD、IOEVENTFD。移走旧对象重新编译 `drivers/virt/gunyah/`、`arch/arm64/gunyah/` 和 `drivers/mailbox/gunyah-msgq.o`，共 11 个对象通过。优先参考其旧版传输部分。
- 原厂 gh_msgq.ko 的收发为 HVC #0x601b、#0x601c，gh_dbl.ko 可见 #0x6012、#0x6015，与三星旧版分支一致。该补丁仅在旧版 IDENTIFY 返回 v1 时才切换调用方式，若两次均未实现，上层仍可能放行。移植时遇到未知接口应停止。UID 匹配不能证明 IDENTIFY、内存授权或 vCPU 可用。

## pstore · 本轮停点

- **写入与留存**。r206 单条 2 级日志写入前后 console 签名有效，start 和 size 均从 0 增至 42，未读正文。一次同布局正常 cold 重启未经过 fastboot，约 25 ms 时八个旧签名全零。标记仅在上轮 journal，归档因空目录跳过。不要重复同一测试。panic 留存、睡中复位原因和 DDR 丢失阶段仍未确定。
- **复位路径**。现机 kernel.panic=120、download_mode=off。Gunyah 看门狗有驱动无平台设备，实测 UID 与主线要求不匹配。按主线格式只读 STATUS 成功，采样时关闭、未过期。原厂分别设置预警和复位时间，主线同时设置。未试控制、改时限、喂狗或看门狗复位。详见[接口对照](BOOT-CHAIN-RE.md#632-旧版-gunyah-看门狗兼容范围)。
- **若续做 pstore**，先分开评估本机限定的识别兼容和 panic 专用复位策略。主线 probe 会要求关闭看门狗，注册优先级为 0，单改 UID 无法复刻 Flyme。保持 cold，暂缓 Mu 两点采样，不主动触发崩溃。
- **现场**。两次临时诊断模块均已卸载，设备与宿主临时件已清理。本次启动 taint 为 4100，含外部模块标志。最后核对系统 running、DPMS Off。未更换内核、Mu 或 ESP。

本次实验前为本地 Mu `fffc760b`（Mu 提交 `19403b77`），原 Mu `1ad82a74` 可回退。新组合启动、触控、Wi-Fi 和候选审计 30/30 已通过。不要重复刷写。云端输入仍为旧版。Mu 源树中既有的 VolumeHandle 修正和子模块改动已保留，救援树构建差异见[构建管线](PIPELINE.md)。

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
