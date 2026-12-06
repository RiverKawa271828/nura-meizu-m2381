# 执行卡 · 距离传感（STK3A7X@SSC）主件 + 北斗星座分解拼车（2026-12-06）✅ 已执行收官（同日：apk 腿五件上机 + audit 24 项全绿；§1-§3 全落；残面 = 用户窗眼判 + 通话灭屏接线等 IMS；详录 = pmos experiment-log 一百四十六）
> 状态：✅ 收官归档（2026-12-06）：prox-guard+北斗分解+GPS 回归案全上机全绿（用户眼判 prox/fix ✓）；残面（GUI Constellations 眼判+通话灭屏）→ AGENTS 候补池；部署细节以拆仓后形态（meizu20-tools 独立仓）为准。

> 排面来源 = 用户点名顺位「距离传感域 > 北斗星座分解 > 相机残面」；
> 翻案判词 = flyme-window-capture-checklist-20261205.md（prox 真身 = stk_stk3a7x
> IR prox+ALS combo 走 ADSP SSC，ToF 平移方向作废，ToF 留视频/景深它用）。
> 每项独立可停；commit 不 push（推送窗口 = 用户）。

## 0 · 盘点判词（2026-12-06 实测，开工第一查）

**传感器层早已全线贯通，「白捡」实锤**——缺件只在消费面：

- 栈形 = hexagonrpcd（rootpd + meizu-sensorspd on ADSP）→ SSC → **iio-sensor-proxy
  3.9 SSC 版**（`-Dssc-support=enabled` + libssc-dev；liuqin 稳定补丁 0003-0008 在册）
  → D-Bus `net.hadess.SensorProxy`。
- 实测四连：`ssccli --sensor proximity` 出 **FAR** 读数（libssc 侧活体）；
  `monitor-sensor` 出 **Has proximity (near: 0)**（D-Bus 侧活体）；
  **ALS 同源在役**（LightLevel 145 lux）；compass 37.5°。proxy 三 Has* 全 true。
- 旧判词收窄：11-29「proximity 整体缺席」只对 **内核 IIO ToF** 成立；SSC prox
  自 r50 时代就在（iio APKBUILD 注释「light/compass/proximity fine」在案）。
- 设备实证：stk_stk3a7x 四实例（ALS 0x33/34 + prox 0x51/52，wakeup/non-wakeup 各一），
  stock 消费者 = systemui ThresholdSensorImpl + Flyme keyguard PalmRejection。
- 消费面缺口：plasma-mobile 无 prox 消费者（kwin/plasma 不读 proximity）→
  口袋模式 + 通话灭屏前置 = 本轮主件。

## 0.5 · 插案 = GPS 无卫星/位置回归（用户报障，rootfs 重刷回退族第二例）

- **症状（用户 12-06）**：GNSS 页很久不出卫星数/位置。
- **定谳（上机实弹）**：`mmcli --location-enable-gps-*` 恒
  `QMI protocol error (46) GeneralError` = **AFW 门**。在役 MM =
  `1.25.95_git20261005-r0`（r138 rootfs 烤制的 edge 快照，**无 AFW 补丁**）；
  libqmi 亦回退到 `1.38.0_git20261005`（缺 set_client_string_id 符号）。
  11-30 装的补丁件 MM `1.25.95_git20261130` + libqmi `20261115` 全被
  12-06 晨 rootfs 重刷抹掉（upgrade 腿不含这两包）——与 iio r8→r3 同族；
  audit 之前不查这两包 = 漏网。
- **修法**：①temp/modemmanager rebuild（pkgrel 1→2，补 `depends += libqmi>
  1.38.0_git20261114` 版本地板——防 fresh 装机/重刷再踩符号缺失；apk 重出）
  + libqmi `_git20261115` 从 cache_apk_aarch64 补装 + apk 腿上机；②
  device-audit.sh 补三查：modemmanager 入包清单 + libqmi 地板（>=20261115）
  + prox-guard user unit active。③tools r45 depends 同加 libqmi 地板
  （GUI 直连 SV info 调同组符号，老 libqmi 会在动态链接期直接死）。
- **判据**：enable GPS 无 46 错 → SV info/位置数据回来（页内 + mmcli）。

## 1 · 主件 = prox-guard 口袋模式守护（meizu20-tools r45）

**形态**（每步都有实证前置）：

- `prox-guard.c`：glib/GDBus 小守护（用户态，零新特权面——D-Bus claim 走
  iio-sensor-proxy 既有 active-session 策略）。
  流程 = `ClaimProximity` → 订阅 PropertiesChanged `ProximityNear` →
  near 持续 **800ms 防抖** → `kscreen-doctor --dpms off`（近 2s 内不重发）；
  far = 无动作（退出灭屏交还用户电源键）；退出时 `ReleaseProximity`。
- `prox-guard.service` = **user unit**（WantedBy=graphical-session.target；
  user manager 已实证 `WAYLAND_DISPLAY=wayland-1` 可继承——kscreen-doctor
  as user 亲手验证过）+ `90-meizu20-tools.preset` enable（fresh 装机自启；
  在役机 = apk 后手动 `systemctl --user enable --now`）。
- 判据：①服务起 + claim 成功（journal）；②**用户窗眼判** = 手掌遮传感器顶部
  → 屏灭，移开不自动亮（电源键可亮）；③双击亮屏手势在遮盖态被再灭（口袋语义）。
- 通话灭屏前置：IMS/voice session 未通（在案），本守护 = 同通道预留——
  未来接 call state 门控即可，无需新传感器面。
- 已知取舍（记档）：掌心遮盖会灭屏（Android 同语义口袋/防误触二合一）；
  不想要 = `systemctl --user disable --now prox-guard`。ALS 自动亮度消费面
  （powerdevil）不在本轮（ALS 通道已通，纯设置项）。

## 2 · 拼车 = 北斗星座分解（同一包 r45）

**判词前置**（素材全在手）：引擎四星座全通（129 轮 stock 四星座室内定位成功）；
本引擎 NMEA-only GP talker → 唯一正路 = QMI LOC **GNSS SV info 指示（msg 0x25）**。

- 通道 = GnssCtl 直连 QMI LOC（**用户态 AF_QIPCRTR 可开实证**；libqmi 1.38
  在役含全套 `qmi_indication_loc_gnss_sv_info_*` API；libqrtr-glib 1.4.0 在仓）。
- 配方（GPS 轮 AFW 门 + MM 补丁 API 形态）：
  `qrtr_bus_new` → 找含 `QMI_SERVICE_LOC(0x10)` 的 node → `qmi_device_new_from_node`
  → `qmi_device_allocate_client` → **REG_EVENTS（mask =
  POSITION_REPORT | GNSS_SATELLITE_INFO(1<<1) | ENGINE_STATE，TLV0x10="MHAL" +
  TLV0x11=AFW）→ SET_OPERATION_MODE(MSB) → START**（缺 AFW 名/类型 ⇒ START
  恒 QMI(46) GeneralError，11-30 实锤）→ `gnss-sv-info` 信号分星座计数。
- 星座枚举：QmiLocSystem GPS=1 / GALILEO=2 / SBAS=3 / **COMPASS=4（北斗）** /
  GLONASS=5；元素含 elevation/azimuth/**snr dBHz**。
- 生命周期：页面开 + GPS 开 → 起；页面关 / GPS 关 → STOP + release（引擎主权
  仍归 MM 的 GPS 开关，我们只加一个旁听 session，双 session 并存 = stock 同态）。
- glib main context = 复用罗盘那把 8ms 泵（同页同上下文，libssc 主线程约束兼容）。
- **判据**：室内即可验（11-30 实录：室内 54 星 SNR 全 0 但 **SV 表在册**——
  分星座计数照出，SNR=0 是环境非故障）；室外窗边 = SNR ~40 dBHz；
  与 stock 星座表粗对拍挂用户窗。
- 展示：GnssPage「Constellations」占位行（旧文案「no per-system breakdown」）
  改活数据 = `GPS n · GLONASS n · BeiDou n · Galileo n`。

## 3 · 步骤（独立可停）

1. [ ] prox-guard.c + prox-guard.service + preset → APKBUILD（source 扁平同序 +
   位置配对 checksums；abuild 3.18 坑册）+ pkgrel 44→45（两拷同步：nura 树 =
   canonical，pmaports aport byte-identical）。
2. [ ] GnssCtl QMI LOC + GnssPage 行（makedepends += libqrtr-glib-dev；libqmi-dev
   已在）。
3. [ ] 构建：`NURA_WORK=/home/ri/work script/pmbootstrap-meizu.sh build
   device/downstream/meizu20-tools`（沙箱必带 NURA_WORK；判完成只认 apk 落盘）。
4. [ ] 部署 = apk 腿（`--no-network` 路径）+ 在役会话 `systemctl --user daemon-reload
   && enable --now prox-guard`。
5. [ ] 验收：monitor-sensor / prox-guard journal / SV 计数室内出数 /
   device-audit 21 项回归。
6. [ ] 用户窗：prox near 眼判 + 北斗数对拍。
7. [ ] 收官三写 + docs 清理 + experiment-log。

## 4 · 坑册预载（本轮直接相关）

- abuild 3.18 checksums **按位置配对** source=；新文件同加两处同序。
- devsh 复合命令拆小步；apk add 用裸 add（`-u` 级联升级坑）。
- wrapper 单元内 HOME 空 → NURA_WORK 必带；判完成只认产物落盘。
- libssc/glib 头必须先于 Qt 头 + extern "C"（main.cpp 已有先例，libqmi 头同列）。
- pkill -x（pkill -f 自咬）；SV info 判读：SNR 0 = 环境。
- 外部 runuser 不能复刻 logind 会话（127 轮）——用户眼判必须本人。

## 5 · 边界

- 只碰 apk 腿（meizu20-tools 包）；零内核/零 ESP/零红线分区。
- ToF（vl53l1/ai11ba）方向作废不开工（stock 真值翻案）；悬浮留档。
- 残面预挂：通话灭屏接线（等 IMS）、GUI 开关（如用户要）、ALS 自动亮度（设置项）。
