# 魅族 20 镜像与实机验收

[下载与 SHA256SUMS](https://github.com/RiverKawa271828/nura-meizu-m2381/releases) · [构建管线](docs/PIPELINE.md) · [刷机与读回](docs/FLASHING.md)

## r207 · 云构建候选 · 2027-01-01

内核基线 30810e1e，pmaports 2ec6b0df，工具箱 71505d6。计划 Linux r207 #208、device r125、固件 r6、libcamera r27、MM r8、工具箱 r62、ESP v153。使用共用更新器 r74 的 Nura 配置。整包和实机验收待完成。当前手机运行 Marathon。下文为历史 Nura 记录。见[回移与验收顺序](docs/MARATHON-BACKPORT.md)。

## r206 · Nura Final · Plasma Mobile / Phosh

Linux 7.4-r206 #207、device r124、固件 r5、工具箱 r60。共用 `mu-r200-1ad82a74.img` 和 `esp-recovery-v152.img.gz`，userdata 从 `meizu-meizu20-r206-plasma-mobile.img.gz` 和 `meizu-meizu20-r206-phosh.img.gz` 中选一份。两份根使用同一轮 UUID。两套云端配对校验均通过，下载后按发布页 SHA256SUMS 核验。下方现机原根升级与实验 Mu 不代表云端整包验收。

## 在机 r206 · Gunyah RM 往返与 VM 对象（2026-12-28）

虚拟机路线已放弃，[验证记录归档](docs/archive/gunyah-vm-r206.md)。保留在机组合及回退件。

原 Plasma r206 #207 / v151 / device r124 / 工具箱 r60。仅更新 boot_b 至实验件 `mu-r206-bb74ea24.img`，1,110,016 字节，SHA-256 `bb74ea24c636eadce1629f2ed7a3402892481595895be130719b975e7957b8fb`。Mu 本地分支 `codex/m2381-gunyah` 提交 `d59639a2`。救援树摘要不变，直接回退件为下方 e168d065。未纳入云端输入。

活动槽 b。刷前核对原件，刷后 boot_b 按长度读回匹配，recovery_a 全分区仍为 v151。原 UFS 根正常，主项 `gh:dt=0 tbl=1`。Linux 临时模块解析 EFI 表成功，旧版 API v1，单次 GET_STATUS 匹配回包，宿主 VM 状态 3。CSPL 保护运行后候选审计 30/30。同次启动另测受限 VM 管理模块，创建、复制及最后关闭 VM 句柄通过。两模块均已卸载，未保留设备节点，该阶段未申请固件 VMID 或运行客户机。未复测救援启动、触控和挂睡。见[接续卡](docs/archive/handoff-r206.md)。

同次启动后续只测一次动态 VMID。申请成功，立即释放收到匹配错误回包 0xffffffff，回收未确认。未配置内存或启动客户机，临时模块未驻留，系统仍运行。未再刷写。上述 30/30 为本次申请前的结果。后续只读比对 hyp_b 与备份一致，内嵌 RM 对宿主 DEALLOC 和 RESET 均返回未处理。RESET 仅离线核对，未向实机发送。

## r206 · Gunyah 启动资源检查（2026-12-28）

原 Plasma r206 #207 / v151 / device r124 / 工具箱 r60。仅更新 boot_b 至本地实验件 `mu-r206-e168d065.img`，1,110,016 字节，SHA-256 `e168d065e1e9c074469e9f25066e9539f828d4d6aa13c272a53886b4f887bf2c`。Mu 实验分支 `codex/m2381-gunyah` 提交 `935dbe6a`，构建另用已验救援树。直接回退件为下方 fffc760b，保留 1ad82a74。未更新云端输入。

活动槽 b，刷前核对原 Mu 与 ESP。刷后按镜像长度读回匹配，recovery_a 全分区仍匹配 v151，原 UFS 根和主项正常。NuraBootDiag 主项返回 `gh:dt=0`，仅确认 Mu 取得当次 RM 描述。系统 running，Plasma 活跃，音频路由自动重试后候选审计 30/30。未重验触控、挂睡或救援项启动。见[接续卡](docs/archive/handoff-r206.md)。

## r206 · Mu 跳过 SD 初始化（2026-12-28）

在下方 r206 #207 / v151 原根组合上，只更新 boot_b。实机 Mu `mu-r206-fffc760b.img`，SHA-256 `fffc760b4c49185c3e628c5ef6a32e6d7a431636fbe069bdaa5480ceadaf647c`。Mu 提交 `19403b77` 取消 m2381 启动管理器的 SD 初始化事件，未移除 SdccDxe 驱动。原 Mu `1ad82a74` 保留作回退。构建输入差异见[构建管线](docs/PIPELINE.md)。

boot_b 按镜像长度读回匹配，recovery_a 仍为 v151，原 UFS 根及主项正常。L8B 从开启变为关闭，触控使用的 L9B 保持开启。用户确认显示、解锁、滑动和双指正常，候选审计 30/30。新 Mu 未复测挂睡，未测功耗变化。

## r206 · GT9916 供电修正（2026-12-28）

Plasma Mobile #207，device r124、固件 r5、工具箱 r60。内核 `30810e1efcec`，pmaports `cf83e499`。仅将主项触控 AVDD 从 L14B 改为 L9B。原根单包升级，按在机 /boot 快照和原 UUID 验证，未制作全新根。v151 沿用 v150 启动参数，Mu 1ad82a74 与救援树未改。boot_b 镜像长度和 recovery_a 裸镜像读回均匹配。

| 文件 | SHA-256 |
|---|---|
| linux-meizu-meizu20-7.4-r206.apk | `f245d5706c063e96bdddf1c4385802adbc3637cf16ac82e7c0e6986b4bee3e28` |
| esp-recovery-v151.img（解压后） | `3746be60f5332d1197328949015919277ff62a61cb9bc74f2acc0e71ae1a0ac8` |

RTC 挂睡约 35 秒，前后 PMIC 均为 L9B 开、L14B 关，用户确认解锁、滑动、双指操作正常。Wi-Fi 回连，候选审计 30/30。见[接续卡](docs/archive/handoff-r206.md)和[板级对照](docs/DTB-M2381-AUDIT.md)。

## r205 · 原根升级（2026-12-28）

Plasma Mobile #206，device r124、固件 r5、工具箱 r60。内核 `616801183148`，pmaports `854a2e09`。原根内核升级，用机上 /boot 快照和实测根 UUID 复核，未制作全新根。主项保留 v149 的 `ramoops.dyndbg=+p`，Mu 1ad82a74 救援树未改。boot_b 镜像长度与 recovery_a 裸镜像读回均匹配。音频路由自行重试后审计 30/30。详见[当时接续卡](docs/archive/handoff-r205.md)及[板级对照](docs/DTB-M2381-AUDIT.md)。

| 文件 | SHA-256 |
|---|---|
| linux-meizu-meizu20-7.4-r205.apk | `9f13acbd581b2ea9b3a4a5c8a23d8e3a3c3c39ee817b1930b5d5e7850828fefb` |
| esp-recovery-v150.img（解压后） | `3fec2cf69e2509be90712a238e121782bf56b76773cbf9d5c879c5c7285e042d` |

r204 诊断项 v149（裸镜像 `6c175f8fa1da729180581ced88559bc33beebf8e0488d334e2eafb3a6f5fb1f4`）确认旧址与启动载荷重叠。r205 仅将 ramoops 改为原厂地址和 no-map。正常冷重启后旧签名仍全部为零，跨重启留存未通过。

## r204 · 原根升级（2026-12-28）

Plasma Mobile #205，device r124、固件 r5、工具箱 r60。内核 `82f0cbc2cff2`，pmaports `00393d87`。保留 Mu 1ad82a74 和原根，单升内核，使用机上 /boot 快照和原 UUID 校验 v148。boot_b 前段、recovery_a 裸镜像读回一致，主项外置 DTB，候选审计 30/30。此配对未制作全新根镜像。

| 文件 | SHA-256 |
|---|---|
| linux-meizu-meizu20-7.4-r204.apk | `59cab75db7bd3f8b438d19014207028bf50a346d469068488eb0d31b02f549ea` |
| esp-recovery-v148.img（解压后） | `6ec49cabd22445d849198227e8a5b63273a5c9ffa9722ded48a6cc5d037dbd53` |

联网 RTC 约 34 秒和未关联电源键 430 秒均保持两级 PCI D0，设备恢复各 0.424 秒。原长睡时长未覆盖。ramoops 记录槽已启用，正常重启后未检出 console 标记。另一次临时 warm 请求未自动返回，用户长按电源恢复，默认 cold、审计 30/30。详见[当时接续卡](docs/archive/handoff-r204.md)。

## r203 · 工具箱 r60（2026-12-28）

**r203 已撤回为草稿，原标签与附件保留。** 当时为 Plasma Mobile #204、device r124、固件 r5、ESP v144，仅单升工具箱。工具仓 `d48ed55`，pmaports `aa9375e9`。手机保留单一整机自检入口，开始时一次授权，不携带发布版本清单。实机只读助手 57/57、宿主候选审计 30/30。网络页改为可见时异步查询，慢查询期间退出验证通过。在机内核仍为 `515d2a7d9feb`。pstore 和 PCIe 本地源码候选截至 `82f0cbc2cff2`，未打包或上机，自动重启原因未定。

## r203 · 工具箱 r56（2026-12-28）

Plasma Mobile #204、device r124、固件 r5、ESP v144，原根单升工具箱。源码 `4945cf3`，pmaports `75fef600`。默认日常自检不读版本清单，装机验收对照 Nura r203 / tools r56。用户点按授权后日常自检 57/57，装机验收 55/56 尚待独立核验 IIO 文件。宿主候选审计 30/30。尚未重发镜像。

## r203 · 工具箱 r55（2026-12-28）

在下述全新装机基础上只升级工具箱。Linux #204、device r124、固件 r5、ESP v144 不变。工具箱源码 `c2dae01`，pmaports `959c6cd2` 在原归档上应用本地补丁。手机离线自检 31 项，30 项通过，普通用户不可读 IIO 进程文件，1 项无法判定。同期宿主候选审计 30/30，已核对该进程与磁盘文件。两端项目划分不同，交互复验仍待进行。

## r203 全新装机（2026-12-28）

Plasma Mobile，Linux 7.4-r203 #204，device r124，固件 r5，ESP v144。三件套校验通过，保留同版 Mu，写入 recovery_a 与 userdata。Mu 按镜像长度和 ESP 按裸镜像长度读回均匹配。主项 nura.entry=0 加载外置 DTB，启动参数和已挂载根 UUID 均与新镜像一致，根分区已扩容。

首启审计 30/30，失败单元 0。KWin、Plasma、81voltd 在役，IMS 与蜂窝数据已连接。向导和锁屏哈希符合预期，Iris 与 NearDevil 插件归属正确，挂睡服务使用正式配置。交互项目见[复验清单](docs/archive/handoff-r206.md)，下方历史结果单独保留。

## r203 原地升级（2026-12-28）

Linux 7.4-r203 #204，内核源 `515d2a7d9feb`，内核包 `e8bfde3f`，device r124（pmaports `42eda281`）。原根配本地 ESP v143，保留 Mu。boot_b 按镜像长度与 recovery_a 完整读回匹配，哈希前缀分别为 1ad82a74、bed92b05。桌面就绪后候选审计 30/30。

PCIe 根端口 GPIO96 改为低电平唤醒，两版成品 DTB 仅此一处差异。默认根端口唤醒权限下，RTC 定时 30 秒，s2idle 进入至退出 31.96 秒。用户确认亮屏后指纹解锁。两次电源键唤醒分别为 17.30 秒和 22.12 秒，均由 pmic_pwrkey 唤醒内核。三次 GPIO96 中断计数均为零，Wi-Fi 回连，IMS 承载已连接。未更改自动挂睡。

**单按亮屏与指纹解锁已现场通过。** r123 下短按能唤醒内核，但 KWin 重新接入按键前已错过事件。仅修亮屏后，挂睡前的指纹验证取消并报释放忙，亮屏后没有新的验证。r124 在 Plasma 已锁定且 fprintd 运行时于挂睡前停止该服务，保留 HAL，恢复后按需激活。仅在唤醒源为 pmic_pwrkey 时请求活动会话亮屏。未改 PIN、模板或自动挂睡。

同源临时脚本经 systemctl suspend 实测 18.67 秒，用户确认一次按键亮屏并指纹解锁，Wi-Fi 回连。睡前仍有释放忙日志，恢复后 VerifyStart 和验证交付均已确认。正式包安装后核对脚本、服务路径并撤掉临时覆盖，候选审计 30/30，未再手测。RTC 对照在加脚本之前完成。

全新 Plasma 根镜像 r123 配 v146，r124 配 v147。两版仅做静态核验，主项、救援项、向导和锁屏均通过。v147 内两个脚本及服务配置与 r124 APK 一致。不得与原根 v143 或新装 v144 互换。

## 上一版内核 r202（2026-12-28）

Linux 7.4-r202 #203（内核 `515d2a7d9feb`，pmaports `49028eac`），device r123，本地 ESP v142。保留原根分区与 Mu，按机上 UUID 和 initramfs 配对，核验 EFI、DTB 和 snd-q6apm 模块。Mu 与 recovery_a 完整读回哈希匹配对应镜像长度，前缀分别为 1ad82a74 和 4d8701c9。

APM 首次查询被拒后重试一次成功，未再等满 5 秒。声卡注册，两路 CSPL 校准值匹配，审计 30/30。启动时 QRTR 通告失败和触控 I²C 短时超时列为观察项。Wi-Fi、蜂窝和 IMS 已连接。此轮未复测通话。

### 交互与挂睡复验

用户确认蓝牙、自动亮度、自动旋转、短信收发、Waydroid 和定位正常。贴耳不熄屏，按用户决定仅保留原生支持。双卡与工具箱刷新率调节暂缓。

在机 device r122 已现场应用 r123 锁屏修复。灭屏超过 40 秒后，首次亮屏重新启动指纹验证，用户确认解锁成功。随后原地升级至 r123（pmaports `5e62380f`），安装触发器与源码一致，锁屏与向导页面 SHA-256 前缀分别为 6e2c9589 和 e9c3b9b0，候选审计 30/30。全新镜像结果见 r203。

默认配置下两次 s2idle 分别约 1.52 秒、2.16 秒，均由 PCIe GPIO96 提前唤醒。保持 Wi-Fi 连接，临时关闭根端口唤醒后，挂睡约 30.37 秒，由 RTC 唤醒，用户确认亮屏和指纹解锁正常。已恢复根端口唤醒权限。后续复验见 r203。

## r201 显示修复（2026-12-28）

Linux 7.4-r201 #202（内核 `0de406b26aa6`，pmaports `56599fea`），device r122，本地 ESP v141。保留 v140 装机的根分区和 Mu。机上 EFI、DTB、initramfs 与配对输入一致，主项与救援项验证通过。Mu 按镜像长度、recovery_a 全分区读回匹配，SHA-256 前缀分别为 1ad82a74、a99a92e9。v141 仅供这次原地升级，不与旧版全新根镜像混用。

面板自动恢复改用正常断电复位路径。一次启动从 0x0c 恢复到 0x9c，用户确认桌面前无色块。音频 DSP 首次就绪查询超时，随后就绪，功放保护重试后运行。复审 30/30。Marathon 只核对补丁适用性，尚未上机。升级 r202 前，用户确认指纹解锁、灯光秀、NFC、红外、四摄及对焦通过。

## 本地 Plasma 全新装机（2026-12-28）

Linux 7.4-r200 #201、device r122、固件 r5、本地 ESP v140。pmaports `2b14c1ba` 保留 r121 向导修复，移除缺少机型配置的 MegaPixels，保留 Plasma Camera 26.08.3-r0。干净根镜像内向导页面 SHA-256 前缀 e9c3b9b0，锁屏指纹提示在位，Iris 与 NearDevil 插件包归属正确。主项与救援项静态验证通过。

保留 boot_b，Mu 按镜像长度读回，recovery_a 全分区读回，完整 SHA-256 分别与 1ad82a74、435f7d51 开头的镜像相符。首启主项外置 DTB，命令行和挂载根 UUID 均与新镜像一致。候选审计 30/30，失败单元为零，语音模块来自正式内核目录，NearDevil 已加载，普通用户可枚举 Iris 四解两编。81voltd 自启，IMS 和蜂窝数据自动连接。用户确认向导、信号、桌面触控和实拨正常。启动时出现色块，进入桌面后自行恢复，见[接续卡](docs/archive/handoff-nura-20261228.md)。

## v139 全新装机验收（2026-12-28）

Plasma r200 #201、device r120、固件 r5、ESP v139。保留原机 Mu，按镜像长度读回前缀 1ad82a74，recovery_a 全分区读回 2b920a7e，完整哈希均匹配。主项根 UUID 与新 ext4 一致。整机审计 30 项通过，失败单元为 0，CSPL 保护正常。两路语音模块来自内核正式目录。

桌面和触控由用户确认，Wi-Fi、蜂窝均已连接。四摄、红外、蓝牙、NFC、指纹枚举正常，NearDevil 已加载，锁屏指纹提示在位，普通用户能识别 Iris 四解两编。实拨、双指解锁、四摄实拍与视频短片沿用前轮结果。未复测挂睡唤醒。

首启向导重复激活 APN，造成信号图标跳动和页面卡顿。现场修复后用户确认两项恢复。

### 通话复测与原地升级（2026-12-28）

r120 首启时 81voltd 已自启，IMS 连接在向导反复激活 APN 期间被取消，三次去电未接通。通话空闲时重启 81voltd 后 IMS 恢复，下一次去电接通，用户确认双向有声。尚未验证重启后自动建立 IMS。

随后原地升级至 device r121，触发器与配方一致，向导页面保持修复版，候选审计 30 项通过，IMS、蜂窝数据与 Wi-Fi 均连接。v139 仍配原始 r120 根镜像。r121 全新根镜像的向导哈希已核对，最终刷写采用上方 r122 配对。

## 整包前的实机基线（2026-12-28）

Nura Plasma 7.4-r200 #201（APK 752a9aef），ESP v138（裸 a971a3f5，gzip c1e46ba9），device r119 加红外规则、工具箱 9cc9008 和此前用户态覆盖。主项外置 DTB，沿用 Mu，原地升级后 recovery_a 读回一致。实机 SOS 出光、QFS4008 双拇指录入和锁屏解锁均已确认。此项只记录原地升级结果。

### 首次整包组成

| 组件 | 版本及验收依据 |
|---|---|
| 引导 | 保留现机 Mu，boot_b 全分区 SHA-256 前缀 e6fdf830。ESP 主项取新根 UUID、外置 DTB 和 initramfs |
| 电话 | device r120、81voltd r2、callaudiod r2，核对语音图、TX 校准及正式内核模块路径 |
| 工具箱 | 首启 r54，源码 9cc9008。在机已升 r60，提供中英文一键自检。含指纹、红外、NFC、灯效和分星座定位统计 |
| 用户空间 | 固件 r5、ModemManager r6、libfprint r111、libcamera 与 IPA r26、NearDevil、gst-iris-meizu20 1.28.10-r0 |

### Iris 视频编解码

四种硬解和两种硬编通过最高 4K60 合成短片测试。完整数据、首帧修复和测试范围见[Iris 记录](docs/IRIS.md)。通话、指纹、相机、NFC 和红外的现场证据见[归档](docs/archive/handoff-nura-20261227.md)。

## 镜像配对

内核包 7.4-r203 对应 `uname -v` 的 #204。Mu 取镜像长度核对前段，主项 DTB 和 initramfs 取自与根镜像配套的 ESP。每次生成 ext4 后重新核对 UUID，不凭内核编号或相同的 ESP 版本号混装。发布文件和完整校验值以同一 Release 的 SHA256SUMS 为准。

## 旧镜像的首启问题

这些条目用于故障对照。新镜像若有失败单元，先查本次日志，不能直接套用旧结论。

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
