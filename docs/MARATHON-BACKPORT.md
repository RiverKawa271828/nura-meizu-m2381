# 魅族 20 · Marathon 优化回移评估 · 2026-12-31

**仅源码交接。** [Nura r206 Final](../MANIFEST.md) 保持已发布状态。本轮未移植、构建、推送或操作实机。Marathon 通知时正式镜像已发起构建，尚未验收。下列实测均来自 Marathon 分项记录。后续实验须另开窗口，不在当前 Marathon 实机上执行。

对照 Nura 控制仓 `0588a4a`、内核 `30810e1e`、pmaports `cf83e499`、工具箱 `d48ed55` 与 Marathon [固定设备文档](https://github.com/RiverKawa271828/Marathon-Shell/tree/df197c5770906d07875a12e90630d55c5f76ab17/devices/meizu/meizu20)、[固定包源](https://github.com/RiverKawa271828/Marathon-Shell/tree/df197c5770906d07875a12e90630d55c5f76ab17/packaging/packages)。下列编号只指 Marathon。先查 Nura 内核树及 APKBUILD 实际应用的补丁，按函数和 DTS 节点取差异，在各自仓重打包，禁止互装 APK。共用设备文件变更后同步通知。

## 首要目标 · 降低联网灭屏功耗

先测 r206 原样基线，再固定同一套 Plasma 根、无线条件和后台服务，分组验证内核与 DTB，配套更新模块及启动文件。第一轮不依赖新桌面、工具箱、MM 或相机栈。先排除服务重启、桌面定时唤醒等干扰，分别记录平均功耗、APSS 驻留、无线流量和恢复表现。功耗差值若落在基线波动内，暂不判定收益。

1. **先做联网时能生效的内核改动。** 0017 修正 ath12k 接收省电策略的回调，先确认当前连接已请求省电、重关联后仍生效。再单测 0036 的非 MLO STA 空闲计时上限，核对延迟、丢包与回连。0022 单独核对固件启动后链路由 x2 缩至 x1 时 OPP 带宽是否跟随。以上均不要求先释放空 PCIe 端口。
2. **按灭屏和拔线状态拆分。** 0018 将 DSI PHY 接口时钟的准备与释放绑定到运行时电源管理，复验连续亮灭屏、花屏和唤醒。0020 仅将 QFS 诊断中断改为按需开启，保留指纹检测边沿，先于 0037 合并并复验解锁。0021 在 Type-C 断开时释放 NB7 供电请求，复验正反插与模式恢复。0023 还有设备包规则依赖，单列对照。0019 双击唤醒会改变交互行为，暂不混入基线。
3. **再做下表的供电与唤醒链。** QFS 标签修复须早于 UART 节点变化，UFS QREF 须早于空端口断电。最后才对照设备包的 IPA、DNS 和联网检查策略。无需等双卡或更新器移植完成才测内核收益。

## 1 · 供电与唤醒依赖

按下表逐组验证。每组先检查补丁应用、标准 DTB 的供电引用、模块与 initramfs、ESP 主项及救援项配对。保留原救援树和回退件。实测新增存储错误、失联、指纹服务循环重启或唤醒失败即停，回退该组。保留 s2idle 和 r206 的系统挂睡 WoW D0 策略，参见 [TD-14](TECH-DEBT.md)。

| 顺序 | linux-meizu-meizu20 r223 差异与依赖 | 在 Nura 上的通过条件 |
| --- | --- | --- |
| 1 | 先移 0037。r206 的 QFS4008 试验驱动含数字 phandle 覆盖，新增 UART 节点会改变编号。同步调整驱动、Kconfig 和板树，用 BOB2 → L4B → fp-supply 标签引用，去掉旧覆盖。 | 反编译确认供电指向，核对 HAL 无重启，录入、灭屏解锁和 PIN 回退均正常。 |
| 2 | 0028–0030 的 binding、QMP UFS PHY 和 DTS 成组移植。QREF 独立请求 L1E，避免依赖 PCIe 的最后一票。保留 PHY L1D 和 PLL L3E。 | 先验启动、读写、Hibern8 和恢复，再改变 PCIe 状态。无新增 UIC、I/O 或文件系统错误。 |
| 3 | 先审 0031 的通用 PCI 改动，PMCSR 读取失败或全 1 时不判 PME，也不写回；有效 PME 仍须响应。在 0022 基础上评估 0024 空总线释放、0034 重扫恢复 ASPM。0024 要求 UFS 空闲且下游为空，不能用于在线强拆 WLAN。 | 分别验空端口挂起与恢复、重扫后 L1.2、关联后流量和真实唤醒。核对挂起累计时间、AER、网关及 Wi-Fi 回连。不要把空端口结果算作联网收益。 |
| 4 | 0032 UART RX 下降沿唤醒 → 0033 QCA IBS 空闲 → 0035 GENI TX。双向 IBS 投票释放且发送排空才门控 TX，在 DMA 前恢复，保留 RX。 | 蓝牙重连、双向收发、音频首包、空闲后唤醒和 Wi-Fi 共存，复查指纹。 |
| 5 | USB/DP 将 0023 与 r48 的 75-meizu20-idle-pm.rules 配对。逐项评估 meizu-power-config.sh 的 UFS、IPA 延时。 | 先验插拔、数据与来电，再分别验证 RTC、电源键、指纹和联网恢复。挂睡中不拔线。0038 的 cx-* 试验树不进默认项。 |

在原始基线、内核改动后和第 2 节待机策略改动后分别测联网长窗。参照 IDLE-INVESTIGATION.md 和 [scripts/power](https://github.com/RiverKawa271828/Marathon-Shell/tree/df197c5770906d07875a12e90630d55c5f76ab17/scripts/power)，同信号、同无线状态、同采样条件下先测 r206 再逐项对照。设备自治，拔线灭屏，宿主不轮询，不读 clk_summary。记录放电、电压、电流、APSS 驻留和丢网情况。r222 一次全开联网 30 分钟为 236.89 mW、APSS 89.74%，不能外推到 r223 或 Nura。同轮全开基线的 5 分钟均值在 228.18–262.20 mW 间波动。关闭单项无线的差值包含路由和后台活动变化，不能相加或当成补丁收益。AOSD/CXSD 仍未解决。

## 2 · 先建蜂窝会话，再调联网待机

- **启动与卡槽。** 对照 Nura MM r6、device r124 的 cell-keeper、旧救援单元与启用链接。保留 GNSS 修改，移入 modemmanager-meizu20 r7 的 mm-shared-qmi.c 主 GW 逻辑槽映射。取 device-meizu-meizu20-marathon r48 的 meizu-wait-ipa，等 IPA version 最多 5 秒，超时放行语音和短信。避免双守卫并行。
- **会话恢复。** 对照 cell-keeper.sh 和 meizu-sim-watch。已有主会话不切换，双卡补副会话，单卡缺主会话才初始化唯一在位卡。QMI 插拔事件触发有界复查，稳定缺会话 10 秒后尝试一次。仅在 USIM 就绪、WWAN 已开且 MM 仍报 sim-missing 时重探。核对 MM 与 81voltd 联动，最终联动版仍待冷启和实插复测。
- **数据选路。** 参考 [modem.rs](https://github.com/RiverKawa271828/Marathon-Shell/blob/df197c5770906d07875a12e90630d55c5f76ab17/crates/marathon-shell-native/src/modem.rs#L2749)，按当前 SIM、运营商及 NM 设备 AvailableConnections 交集选配置，不能取首条。无匹配时不激活其他卡。46002 显式 cmnet 曾通过绑定蜂窝接口的 HTTPS，自动 APN 曾卡在准备状态，不全局强制 cmnet。
- **验证顺序。** 无卡、锁卡、单卡两槽、双卡主副互换、单卡热插拔 → IMS、通话、短信 → 错卡配置排首位时的数据连接及绑定接口 HTTPS → Wi-Fi 与蜂窝回切。最后才移 meizu-net-standby，先确认 NM 和 resolved 接口可用。仅 Wi-Fi 自身通过联网检查时暂停蜂窝检查并调整 DNS，门户、断网或服务重启须恢复。Wi-Fi 曾有一次四次握手超时，重启沿用原密码恢复，原因未定。

## 3 · 相机与触感可独立验证

**GN5。** 对照 GN5-AF-HAPTICS.md。在现有 GT9764 绑定、镜头连接和 dw9768 供电处理上，先取 0039 的首次写焦点才启用、从最后成功 DAC 位置分段移动，再取 0040 的 s5kgn5sp 枚举时延后 GN5/OIS 共用 L7J 上电。分别验冷启动、枚举和首次开流。随后给 Nura libcamera r26 移入 0087 的当前位置探测算法，仅在 s5kgn5sp.yaml 打开 `scan-from-current: true`。按硬件路径检查首次 1×、近远重新对焦、0.6× 切回 1×、清晰度与其他镜头回归，单发间隔至少 10 秒。Marathon 开机及重新对焦已无敲击，首次进入或切回仍偶发一次。共享电源不能证明 OIS 已实现。

**AW8697。** 对照 HAPTICS.md 和最终 0004。Nura 已有受限 FF_CUSTOM，先核对 firmware r5 与 r6 的公开 aw_170hz.bin 安装目标 `awinic/meizu20-aw8697.bin`，校验 RAM 读回与能力位。再审固定波形白名单、31003 双振序列、可选 TRIG2 与 GO 回退、停止和异常清理。最终源码旁路上限 0x60，工厂升压路径上限 0x80，13 号不升压；旧试验记录不能代替最终源码。Nura 先保留现有限幅，升压另审。只走受保护的驱动接口，禁止直驱和任意波形。

Plasma 与 Phosh 分别接入自身反馈层，防止重复触发，不复制临时插件、应用权限或授权规则。逐项核对 Marathon 已试映射，指纹成功 3、失败 31003、PIN 与菜单划过 10、锁定 13、导航 11、切镜 12。核验单次触发、停止、无超时和锁屏权限。

## 4 · 更新器最后单评

仅参考 meizu20-tools r71 包目录的 boottrial.py、planner.py、toolbox.py 等对中断状态、候选校验、备用槽证明及回退的处理。Nura r60 使用 Mu boot_b、ESP recovery_a 和单份 userdata，不能假定存在 Marathon 的 sysa/sysb。先用离线副本模拟中断、摘要不符、模块与 ESP 错配、恢复重入；缺少可验证的备用目标时禁用试切换。保留 Nura 自检与授权边界。Hub、Pilot 和桌面专用 QML 不纳入共用设备包。
