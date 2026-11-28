# GN5 复活轮 · 执行卡（2026-11-28 立；下会话主件 = 用户 11-28 验收后排定）

> ✅ **已执行收官（2026-11-29，一百三十五）**：主件达成 = **GN5 ACK 实锤**（-110 真因 = 挂错总线：
> stock cam-sensor0 父节点 cam_cci0 + cam-name C0_M1 ⇒ cci0 m1 gpio112/113，r146 误挂 cci1 m1 AON；
> r150 上机原生 boot probe `try 0 ret=0 val=0x8e5` ×2 验证）。T1 = titan 开仍 -110（错总线，判读作废）；
> T2 固化 = 不需要（cci power-domain + xfer runtime PM 原生覆盖）；拼车 = sy7808 第三 sink 破案
> （m2391 stock 源码：0x05 bit7 使能 + 0x05[6:0] LED3 flash 电流码；torch 0x06/07/08 已对）→ r150 落地；
> 新墙 = csiphy CPHY 时钟推导（link_freq/4=DPHY 数学 → -22，r151 修 = CPHY 恒 400M）→ 管线干净上电；
> **T3 残墙 = MIPI 零包**（csid0 IRQ +1/流边界 ×2，GD2 同类深墙）→ 下会话差分 = stock ACQUIRE→
> START_DEV 345ms 时间线逐项（材料在案，禁猜参数）。在机 = #152 + r151 + v105 + mu-r150-deff56b1。
> 详录 = experiment-log（一百三十五）。

> **目标**：GN5 主摄在 nura 上 probe 复活（-110 → ACK 0x8e5@0x7a），进阶到出帧眼判。
> **判决背景**：134 窗 Flyme 终审 = stock 同机 ACK+满帧（`CAM_START_DEV Success for s5kgn5sp`）
> → **-110 硬件死亡判词作废，我方缺件成立**。头号嫌疑 = titan gdsc/cam_clk-supply 处理序。
> 差分材料全在案，本卡自包含可开工。

## 0 · 现态与材料（开工先核）

- 设备 = **#150 + r149 模块 + v103 + mu-r148 + device r89 + fw r4 + failed=0**（11-28 回切终验全绿；
  ⚠首向导未走 = WiFi 未配，apk 腿须 `--no-network`；向导后首会话白块 = 已知非回归，重启会话即愈）
- 我方 GN5 资产 = s5kgn5sp.c（2862 行，fork `b81e0caf59a1` 起）+ camss CPHY 分支 + DT GN5 节点
  + cam-shot-rear.sh（机上 /root/bin）+ 仪装沉淀：keep_power / no_probe / identify retry 3×50ms / settle 75ms
- stock 差分材料 = `~/work/meizu20-m1/flyme-forensics-20261128/forensics/`：
  - `gn5-gn5-live/`（dmesg 全段含 ACQUIRE→START_DEV 时间线 + clk-camcc 全树 + genpd 对照 + camxdump 49 件）
  - `gn5-gn5-idle/`（待机对照）+ `fdt-stock.bin`（791776B，与 10-19 档案同源）
  - r148 探针窗材料 = 卡 gn5-main-camera-card-20261128 §0.7 + experiment-log 一百三十三
- stock 会话真值（r146 逆向逐项全等背书）= res 1 / 4080×3060 2PD@30 / csiphy3 **CPHY** /
  lane_assign 0x210 + lane_enable 0x2a / Datarate 5661696000 / Settletime 7200000000 → settle 36 /
  mclk2 19.2MHz live enable=1 / `First SOF in EPCR frame_id:1`

## 1 · 主攻 = titan gdsc 处理序差分（头号嫌疑）

- **已知**：nura 侧 `cam_cc_titan_top_gdsc off` = mclk 传播闸（camss 强制 resume 即活，gpio102 翻转实证）；
  stock GN5 节点 `cam_clk-supply = titan_top_gdsc`（camx 在 power sequence 里拉起）= **主线 sensor 系统性缺口**；
  stock genpd 无相机域（camx 直控 cam_cc 门，不走 genpd）——我方 genpd 可见 titan。
- **修法（已备）**：sensor driver power_on 里经图遍历（endpoint→csiphy→parent camss）
  `pm_runtime_resume_and_get(camss)`——把 titan gdsc 经 camss runtime 拉起；备选 = DT 补 supply + probe 强制 enable。
- **实验阶梯**：
  - **T0 基线复测**：现状 probe（预期 -110；确认知晓在机态）
  - **T1 活体验证**：camss 强制 resume（`echo on > /sys/bus/platform/devices/acb7000.isp/power/control`）
    + keep_power 状态下 probe → **ACK = 缺件实锤**（titan 假说判过）→ 转 T2
  - **T2 固化**：驱动内实现（r150）→ 上机 probe ACK 无需手工 sysfs
  - **T3 出帧**：cam-shot-rear.sh 单发（间隔 ≥10s）→ 眼判色彩/方向（3P9 配方包现成）
- **判读**：T1 仍 -110 = titan 非唯一缺件 → 转轨：对照 stock power sequence 全时间线（材料在案）逐项差分
  （轨序/reset 时序/patch 前置），禁猜参数（相机逆向优先律）

## 2 · 拼车 = 闪光灯 2/5 判决（顺手件）

- **底档**：stock 手电筒/相机闪光 6 灯全亮（134 用户目击）→ 2/5 硬件活；我方 torch 只亮 4。
- **两候选**：
  1. **sy7808 JOINT(0x08) 语义**：我方 torch 写 code 进 0x08（leds-sy7808.c:152）——若 0x08 = 联合模式开关
     （非电流寄存器），写错可能压死某通道；先做 **camera.ko REA 快照复查**（私有区 camera-ko-sy7808）
     对拍 stock enable/torch 序列到底写不写 0x08、写什么值（**零刷写，宿主侧先做**）
  2. **pmic camx 序列**：手电筒设备 0101 疑 = cam_flash_pmic（pm8550 flash 硬件可能活，leds class 死≠硬件死）；
     复现 = REA cam_flash_pmic 初始化序列 → nura 侧试完整 INIT 序
- **电流真值**（FDT 活体）= torch 300mA / flash 500mA×400ms per chip；双芯齐发 = 1A/400ms
- 判决矩阵：JOINT 修一发（r150 模块腿热装即可验，无需三腿）→ 眼判 2/5 是否亮

## 3 · 交付链

- **改源必先 commit 再 build**（r117 空 bump 事故律）→ r150 模块腿热装验 JOINT/闪光；
  GN5 若 T2 固化 = 三腿（apk r150 + ESP v104 + mu 视 DTS 变更）→ verify 全绿 → 上机 → 眼判
- 版本钉 = REL_LINUX 150 / ESP v104 / mu（视 DTS）；#N = pkgrel+1；定版三写（config/MANIFEST/AGENTS）
- verify 注意：ESP↔apk 对拍 / dtb 同源 / FdtBlob 从同一 apk 抽

## 4 · 雷区继承（全档）

- **离线 apk add = `--no-network`**（新 rootfs 零 WiFi 时 index 刷新 DNS 死循环占锁；锁尸 = kill + rm lock）
- 分区定位 = **boot_b = sde43（96MiB）/ recovery_a = sde27（100MiB）**（by-name 不存在；尺寸+sha 内容对拍）
- 插线态电流差分失效（系统吃 VBUS）→ 眼判唯一仪器；csiphy D 态流进程禁 kill；单发间隔 ≥10s
- wrapper upgrade.sh rc=2 竞速 → 手工两步腿；devsh 1.2s 输出窗截断长命令回显 → 后台跑+轮询
- 红线分区永不碰；fastboot 单通道

## 5 · 挂起件（不挡路）

- ⓔ Aicy 磁性黑曜开源本地复刻（下次 Flyme 窗：内录取屏 3-5 分钟样本 + mitmproxy+Magisk CA 抓 voice_id）
- GN5 eeprom（GT24P128）：GN5 复活后走 nura i2c-dev 自读
- GD2 复燃门 = camx StreamOn RE（深候补，材料不在档维持原判）
