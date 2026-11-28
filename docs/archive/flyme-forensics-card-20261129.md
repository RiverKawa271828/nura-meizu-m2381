# Flyme 取证窗 · 执行卡（2026-11-29 立；用户刷回 slot a 后通知开工）
> **状态：✅ 收官（11-28 一百三十四执行完毕：GN5 终审 = 硬件活 + 闪光灯全图 + TD-13 钥匙 + NFC 定谳 + ⓑ 立项，详录 = experiment-log 一百三十四；下个 Flyme 窗候选[stock GN5 PHY 活体 dump]另立新卡。2026-11-29 文档清理轮归档）**


> **触发条件**：用户已自行切回 Flyme（slot a）并通知「开工」。
> **总目标**：①GN5 硬件判决终审 ②闪光灯灯组驱动全图（stock 侧互证 + 2/5 轴判决
> + stock 电流真值）③查漏补缺快扫。**预计 15-25 分钟用户配合**；回切 = set_active b。
> 探针脚本族 = tools/flyme-forensics/（11-27 加固版 + **本轮新预写三支**）：
> `05-gn5-verdict.sh <TAG>`（GN5 终审：dmesg 段+genpd+camcc+**camx dump 内容校验重试**）/
> `11-chromatix-archive.sh`（vendor camera cfg 整包+完整性自检+电流速查）/
> `12-gap-sweep.sh`（ⓑ判决+TD-13+deep 参照+NFC+trigger 拓扑）；复用 `10-torch-probe.sh <A|B|C>`
> 状态快照 + `99-collect.sh` 收包。**11-27 翻案：camxdump = 0 字节空文件**（采集器只录了
> 11KB 路径清单）→ 本轮 camx dump 必须相机会话活跃时读 + 逐文件大小校验（05 脚本已内置）。

## 0 · 通道与准备

- [ ] `adb devices` — 已授权（11-27 窗授权过本宿主；弹窗则用户确认）
- [ ] Flyme 重启清 /data/local/tmp（坑册）→ 重跑 `tools/flyme-forensics/00-prep-static-bins.sh`
      + 重建 `/data/local/tmp/forensics`
- [ ] 探针纪律 = android-sysfs-forensics-traps 全档：**haptic_hv ram_update 勿读
      （panic）**/ MMIO regmap clock-controller 勿读（SERROR）/ debugfs 手动 mount
      不跨 boot / **CONFIG_I2C_CHARDEV 未开 = stock 无 i2cdetect** / mksh 无进程替换

## 1 · W-1 GN5 判别器终审（头号，~3 分钟）

1. **用户操作**：打开 stock 相机 → 后摄主摄（默认档）→ 确认预览出画
2. **取证**（预览态）：
   - `dmesg | grep -iE "s5kgn5|CAM_START_DEV|CAM_ACQUIRE_DEV"` 全段落盘
   - `/d/pm_genpd/pm_genpd_summary` 抓 titan_top_gdsc 态（相机运行中 vs 待机）
   - START_PHYDEV 段（Datarate/Settletime/lane）+ csiphy3 上电段全截
   - ★执行 = `sh 05-gn5-verdict.sh gn5-live`（预览中）+ `... gn5-idle`（待机对照）两态
3. **判读矩阵**：
   - `CAM_START_DEV Success for s5kgn5sp` → **硬件活** → 我方缺件成立 → 转 W-1b：
     截 stock GN5 会话**完整 power sequence**（acquire→power→probe→start 全时间线）
     与 r148 探针窗逐项差分，找缺失元素（重点：camx 对 titan gdsc/cam_clk-supply
     的处理序 + 上电与 probe 的时序关系）
   - 无 ACK / probe abort → **硬件判决落地**（GN5 轮收官：传感器死亡，驱动资产
     保留待换件/新参照）
4. **注意**：若 stock 相机默认开的是别的档（广角），切到 1x 主摄再抓

## 2 · W-2 闪光灯灯组驱动全图（~10 分钟）

1. **stock leds 盘点**：`ls /sys/class/leds/` + sy7808 族节点全属性
   （期望形态：torch_0/flash_0/torch_1/flash_1 = stock FDT led-names；实际以
   现场为准——sy7808 驱动注册名可能带 max 变体）
2. **分节点点亮**（用户目击每发，间隔清晰报灯号）：对每个 torch 节点
   `echo <低值> > brightness` 5 秒 × 4 节点 → **stock 驱动侧的芯片-灯位映射**
   与我方 A={6,4}/B={1,3} 互证；**重点观察 2 号（右上）5 号（左下）**
3. **stock 相机闪光全路径**：相机开闪光拍一张（or 常亮 torch 档）→ 用户目击：
   **6 灯是否全亮**？+ dmesg 全段（camx flash → kernel 驱动活动）
4. **电流真值**：①dmesg 找电流日志（camx flash 常带 current 打印）；
   ②`/vendor/etc/camera/` 下 chromatix/flash config grep torch/flash current
   （**直接回答「电流用多大」**）；③FDT 声明对照（torch max 300mA/flash max
   1000mA per chip）→ 实际值落在哪
5. **chromatix 全量归档**（A 件发灰调参的 stock 参照 = 金矿）：
   ★执行 = `sh 11-chromatix-archive.sh`（整包 tar.gz + tar -t 完整性自检 + 电流速查
   grep 内置）→ `adb pull /data/local/tmp/forensics/vendor-camera-cfg.tar.gz` 回私有区
6. **led trigger 接线**：`cat /sys/class/leds/*/trigger` = stock 触发器拓扑
7. **logcat 参照**：闪光发射时 `logcat -d | grep -iE "flash|torch|lights"` =
   HAL 侧路径（哪个服务驱动）
8. **2/5 轴判决矩阵**：
   - stock 分节点能点亮 2/5 → 我方驱动缺通道映射（比对 stock 节点行为差分）
   - stock 相机全闪亮 6 灯但分节点只有 4 → HAL 编排层差异（多芯片协同路径）
   - stock 怎么打都不亮 2/5 → **2/5 硬件死亡**（与 GN5 同窗判决，模块级损伤
     画像成立——两个证据互相印证）
6. 顺手：strobe 一发对照（我方 1A/400ms vs stock 观感）

## 3 · W-3 查漏补缺快扫（~5 分钟，机会主义）

- **ⓑ 抬起亮屏判决**（一句命令）：`dumpsys sensorservice | grep -iE "raise|65539|meizu"`
  = ADSP 传感器表 → meizu 私有传感器（type 65539）存在与否 = ⓑ 是否立项定谳
- **TD-13 充电阈值参考**：`ls /sys/class/power_supply/battery/`（stock 充电保护
  接口：charge_limit/charging_enabled 类节点）+ `dumpsys battery` + Flyme 设置里
  「充电保护」页存在性 → stock 怎么写充电上限 = TD-13 的 firmware 域参照
- **deep 睡眠参照**：`cat /sys/power/mem_sleep /sys/power/suspend_stats/success
  /sys/power/wake_lock`（stock 用 s2idle 还是 deep + 统计）→ deep 档未测案的
  stock 对照
- **NFC 身份**：`dmesg | grep -iE "nfc|nq"` + /sys 域 → nura NFC 候补池前置情报
  （芯片型号/总线/固件名）
- 其余候补池（通话音频/GNSS/编码器/传感器矩阵/SWR 麦域/多档刷新率）= 11-27 窗
  已全量归档，**勿重做**
- 有意外新发现只记档不深挖（窗口纪律）

## 3.5 · 宿主侧作业（开窗前/后，零设备）

- **GD2 复燃门廉价再入**：复检 11-27 归档 `camxdump_sys_kernel_debug_camera*`
  （~/work/meizu20-m1/flyme-forensics-20261127/）——GD2 前摄流态的 csiphy/寄存器
  dump 是否已含「FW 交互面」真值（T3 墙的 stock 对照可能已在手上，勿重复取证）
- **ⓒ haptics RAM 映射升级（另案作业）**：数据源 = stock 内核镜像（OTA 备份
  meizu20_linux 资产离线解包 aw8697 驱动 RAM 表），非本窗任务
- **GN5 eeprom（GT24P128 AF/AWB 校准）**：stock 无 i2c-dev 不可取；正路 =
  GN5 复活后走 nura i2c-dev 自读（挂起）

## 4 · W-4 回切（收尾必做）

1. 重启进 fastboot（电源+音量减 或 adb reboot bootloader）
2. `fastboot set_active b` → `fastboot reboot` → nura 回归
3. 验收：devsh 连通 + `uname -v` = **#149** + failed 计数 = 0 + keeper/MM/plasma
   active + ESP 腿提醒（v103 备件态未刷，下次上机窗自然带上）

## 5 · 判决落账（回 nura 侧后）

- GN5 判词 + 2/5 判词 + stock 电流/灯组全图 → experiment-log 一百三十四
- 记忆更新（flash-led-map / gn5-round-plan / titan-gdsc 三件联动）
- 若「我方缺件」成立 → 缺失元素定向修复排下一轮（titan/camss-wake 修法已备
  见记忆 titan-gdsc-mclk-gate-20261128）
- AGENTS 排面改定

## 雷区继承（全档）

- DT×菜单交集律 / csiphy D 态（流进程禁 kill）/ 单发间隔 ≥10s —— Flyme 侧不适用
  但回 nura 后复测闪光时适用
- Fastboot 单通道；红线分区照旧永不碰；set_active 切换 = 无损操作
- 用户在场窗纪律：灭屏仅无人值守任务适用（本窗全程在场无须灭屏）
