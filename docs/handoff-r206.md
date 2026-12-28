# 魅族 20 · r206 · pstore 与 Gunyah 交接 · 2026-12-28

现机 Plasma Mobile r206 #207 / v151 / device r124 / 工具箱 r60。原 r203 根，boot_b 为实验 Mu e168d065，直接回退件 fffc760b。见[配对与验收](../MANIFEST.md)。r203 仍是草稿，云构建、推送和发布暂停。未获新授权不重启、挂睡或刷写。

## Gunyah VM 实机进度

Mu 分支 `codex/m2381-gunyah` 的 `935dbe6a` 已在机，旧分支及原工作树保留。用户授权本轮只刷 boot_b。启动诊断为 `app:id=0 idx=0|gh:dt=0|boot:loading|boot:loaded|boot:initrd`，分区读回和审计见 [MANIFEST](../MANIFEST.md)。无须重复本次验证，下一次设备操作另等授权。

BootShim 在看门狗 SMC 前用 x19 保存 x0，跳入 SEC 前恢复。SEC 建好映射后只在 m2381 的 Kernel 保留区内解析传入指针，校验对齐、长度、FDT 结构及资源字段，将结果放入 GUID HOB。NuraBoot 只记状态码。0 表示通过，1 至 7 依次为无 HOB、地址、树、hypervisor、VM ID、队列、中断异常。能力值不进日志。宿主 ASan/UBSan 测试覆盖三份 Flyme 树、救援树、边界及损坏样本。

**下一步**。HOB 仅供固件阶段使用。尚未向 Linux 传递资源，无 RM 请求、VM 设备或客户机。先设计有版本与长度校验的 EFI 配置表及早期内核接收，保持外置 DTB、救援项和看门狗行为。不要从运行中的 Linux 扫描旧 HOB 或沿用旧能力值。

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

### 下一步及验收边界

1. 已验 Mu 取得资源。保持缺项停用，不打印能力值，不搬整棵原厂树。
2. 通过独立 EFI 配置表传递最少字段，实验内核按本机 GIC 解析中断，不照抄原树 phandle。避免直接引入会影响 systemd 虚拟化识别的顶层节点。先做有超时及迟到应答清理的只读 RM 往返。三星 gh_rm_call 等待无超时，gh_rm_get_vmid 可命中缓存或 DT，均需留意。
3. 分别记录 RM 回包、设备注册、VM 文件描述符创建与关闭、最小 ARM64 客户机启动与退出。三星 probe 可直接注册 /dev/gunyah，gh_vm_start 才申请 VMID。前几项不能代替客户机实测。后续再考虑 crosvm。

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
