# meizu20-tools r20 执行卡 — GNSS/指南针页（GPS 开关 + 实时罗盘 + WGS-84/GCJ-02 双datum）
> 状态：✅ 收官归档（2026-12-06）：页面/罗盘/双 datum 全收官 + 北斗星座分解 ✅（12-06）；残面（SV 门 r49 部署+协议机验证+眼判）→ AGENTS「下会话入口」。

> 状态：✅ 代码/构建/落机/离线数据面验收完成（2026-12-01 凌晨）；
> **待用户真机会话眼判**（页面观感、开关手感、户外真 fix、指南针跟手）。
> 在机 = **meizu20-tools 0.2.0-r20**（device r97 / 内核 r163 未动）。

## 1 · 三个原计划判词被实测推翻/简化（省掉整条驱动线）

| 原排面假设 | 实测判词 |
|---|---|
| 需移植磁力计 IIO 驱动（mmc5633 + DT + CONFIG） | **不需要**。libssc 的 `rotv`（旋转矢量）在本机直接出数：`ssc_sensor_compass_new_sync/open` → `measurement` 给 azimuth（度）。ADSP 已把磁力计+陀螺融合好。原始 `mag` 也出数（≈80µT 量级正常）。**普通用户身份即可读**，无需任何权限面 |
| iio-sensor-proxy 可能要补 compass 暴露补丁 | **不需要**（走 libssc 直读，绕过 proxy/QtSensors 整层）；QtSensors 也无需 |
| 位置走 geoclue（QtPositioning geoclue2 插件） | **geoclue 在本机无法开 GPS**：它把 AGPS bit 与 GPS raw/nmea 放在同一次 `Location.Setup` 里，本引擎 AGPS 恒失败（`Failed to receive operation mode indication`）⇒ Enabled 永远 0。Qt 插件另有 `UnknownSourceError`（err=3）。**改为：我们自己开 GPS（只有 GPS bit），位置直接读 MM `Location` 属性的 `gps-nmea` 项并按 GGA 解析**——与 geoclue 拿的是同一份数据，少一个活动部件 |

## 2 · 实现要点

- **GPS 开关 = ModemManager `Location.Setup`**，只动 GPS bit（`3GPP` 小区定位原样保留）。
  polkit 动作 `org.freedesktop.ModemManager1.Location` 默认 `allow_active=yes` ⇒ **会话内免密**，零新特权面。
- **位置**：`gnssctl` 每 1s 读 MM `Location`（a{uv}）字典里的 `gps-nmea`（key=4），解析 `GGA`
  （lat/lon/alt/sats/HDOP→±m）。**staleness 判据**：MM 会保留最后一条 NMEA（关机/丢星后仍是旧值），
  所以只有当语句在 3s 内变化过才算 fix —— 室内实测稳定判 `fix=false`（不谎报旧坐标）。
- **指南针 = AsteroidOS asteroid-compass 的样式+转动逻辑移植**（GPL-3.0-or-later，
  见 QML 头注）：字母环整体 `rotation: -heading`，每个字形再 `rotation: +heading` 保持正立，
  顶部固定指针 = 机头朝向；`Behavior on rotation` + `RotationAnimation{Shortest}` = 走最短角。
- **整包许可改 GPL-3.0-or-later**（用户 11-30 夜拍板）：APKBUILD `license=` + 仓内 `LICENSE`
  （随包安装到 `/usr/share/licenses/meizu20-tools/`）+ 全部源文件 SPDX 头。
- **布局（用户 12-01 定）**：顶部 Location 开关 → 中部可动罗盘 → 底部数据（WGS-84 一组 +
  GCJ-02 一组，**每组都标 datum**；GCJ-02 用 Krasovsky 标准变换，仅中国框内生效，框外无偏移）。
  GCJ-02 数值已用北京天安门参考点自检（39.908692,116.397477 → 39.910095,116.403721，与公开实现一致）。

## 3 · 三个构建/运行坑（新入册）

1. **glib ↔ Qt `signals` 宏冲突**：`libssc-sensor.h` → gio `gdbusintrospection.h` 里有成员
   名为 `signals`，若 Qt 头先解析（`#define signals Q_SIGNALS`）直接编译失败
   `expected unqualified-id before 'public'` → **libssc 头必须最先 include**。
2. **libssc 没有 `extern "C"` 保护**：C++ 下 `ssc_sensor_compass_*` 会被 name-mangle，
   链接期 `undefined reference to ssc_sensor_compass_new_sync(_GCancellable*, _GError**)`
   → 头文件必须包 `extern "C" { }`。
3. **libssc 只能用主线程**：其 sync 助手明确 `g_main_context_iteration(g_main_context_default())`
   （`libssc-common.c`）。放 worker 线程 → `g_main_context_push_thread_default(default)` 触发
   GLib 断言且 open 永久卡死（实测只打了 "worker start" 就没了）。**正解 = 主线程 + 30ms QTimer
   泵 `g_main_context_iteration(nullptr,FALSE)`**（经典 Qt/GLib 桥，页面打开期间才跑）。
4. 小坑：**本机 ModemManager 1.25.95（temp 补丁版）没有 `Manager.GetDevices`**
   （`No such method`）→ 探头枚举改为按 `/Modem/0..3` 试探 `Properties.Get(Enabled)`。

## 4 · 离线验收实录（rooffscreen + 落机）

- 指南针：`compass: ready`，`heading` 跨多轮实测 53.9°→7.9°（随手转机变化，证明在跑）。
- GPS 开：MM `Enabled` 70（含 GPS raw+nmea）→ 解析出 MM 缓存 NMEA 的坐标/高度（已脱敏，约 1800m 级）/6 星。
- staleness 生效后：室内 = `fix=false`、数据全 "—"、横幅「Searching for satellites…」（不谎报）。
- GPS 关：`Enabled` 70 → 64（GPS bit 清掉，其余不动），notice「GPS off (cell-id location untouched)」。
- 页面 QML 无 TypeError/引用错误（Kirigami/FormCard/Icon.Label 全解析通过）。

## 4.5 · r21 补段（用户真机反馈：动画卡顿 + 与安卓机差 14°）

- **卡顿根因 = rotv 只有 5 Hz**（实测 census：rotv 5 Hz / mag·accel·gyro 各 25 Hz；
  libssc 的 `sample-rate` 是只读属性，改不了）。修 = ①C++ 一阶低通（unwrapped，α=0.55）
  去抖 ②QML `Behavior` 从定长 `RotationAnimation` 改 **`SmoothedAnimation`**
  （velocity 600 / maximumEasingTime 260）——每来一个样本重定目标，不再「走完-停-再跳」。
- **14° 偏差取证**：写探针对比 `rotv` 与原始磁力计（`atan2`），关系恒定
  （静止 12s 内 rotv 70.0 / mag 派 291.1，差恒 -221°≡+139°→换轴向后 = rotv 与 mag 自洽），
  **不是 libssc 算法 bug**；偏差来自 ADSP 磁北参考 + 本机装配/校准偏置 + 两机并排互扰/赤纬。
  处置 = 新增**用户校准**：罗盘下方「Set current direction as north」把当前朝向钉成北
  （offset 存 QSettings，持久）+「Reset offset」；另建议先画 ∞ 字做 ADSP 磁校准。
- 经纬度偏差：WGS-84 组是 GNSS 原始，国内地图/安卓机通常显示 GCJ-02，
  对拍要用页面的 **GCJ-02 组**；±5m 级差异属正常 GPS 误差。

## 4.6 · r22-r24 补段（用户第二轮反馈：仍不丝滑 + 与小米/苹果差 75°+ + 北斗）

- **丝滑（r22, 定案 r24）= 双速率融合**：rotv 5 Hz 是硬上限（只读属性），但 **mag/accel/gyro 都是 25 Hz**。
  做法 = 每来一个 mag 样本取**相对角速度**（`atan2(-mx,my)` 在 40ms 内对倾角不敏感）积分进 heading，
  每来一个 rotv 样本（5Hz）把积分值以 0.6 增益拉回权威方位角 → **25 Hz 手感 + 5 Hz 精度**。
  噪声门（|Δ|>0.12° 才积分，静止不抖）+ **漂移钳（偏离最后 rotv >10° 立即夹回）**——r22 首版没钳，
  实测 3s 内跑偏 11°，r24 钳后静止 10s 稳定在 355.5±0.1。
- **标定 UI（r22-r24）**：罗盘下方「Compass calibration」卡 = 三步说明（画 ∞ 字 → 对准已知方向 →
  Set north／拖滑块）+ **Heading offset 滑块（-180..180，1°步进，持久化 QSettings）** + Reset。
  用户实测同一朝向：小米 85°E / 苹果 91°E / 我方 10°（≈ +75~81° 常值偏置），滑块可直接补。
- **北斗**：接收机/引擎是四星座（GPS/GLONASS/BeiDou/Galileo，stock 全通），但**本引擎 NMEA 只输出
  `$GPRMC`+`$GPGGA`（GP talker，无 GSV/GSA）**，MM 的 gps-raw 也只有汇总字段 ⇒ **无法做按星座分解**。
  页面已加一行如实说明，不编造。
- 坑：`FormSliderDelegate` 的标题属性是 **`label`** 不是 `text`（用错 → 整页 load 失败 +
  pageOpened/pageClosed 走一轮导致 ready 闪成 false）。

## 4.7 · r25-r26 补段（用户：偏置不要了 + 动画仍不丝滑，要根因）

- **偏置功能撤除**（用户 12-01：第一版就好，不需要偏置）：`headingOffset` / `setNorth` /
  滑块 / Reset 全删；只保留「About the compass」一段说明（画 ∞ 字、远离磁源）。
- **不丝滑的两个真根因（已修）**：
  1. **环在动、字母不动**：r20-r24 给外环加了 `Behavior on rotation`，但每个字母的
     `rotation: +heading` 是瞬时值 ⇒ 转动时字母相对表盘抖（这是「卡」的观感主因）。
     修 = **环与字母共享同一个平滑角度** `compassItem.head`。
  2. **刷新手感被传感器节奏绑架**：实测喂到 QML 的 heading 只有 **15 次/秒**
     （不是假设的 25-30；pump 提到 8ms 也不变 ⇒ 传感器侧上限）。逐样本动画
     = 「走完-停-等下一个」。修 = **8ms（≈120Hz，对齐面板）定时器做角度指数插值**，
     显示与传感器解耦。
- 工具账：`Main-test.qml` 里数 `onHeadingChanged` 频率 + 记录 maxDelta，是这次定根因的关键仪器。

## 4.8 · 收官（2026-12-01 用户判定）

- 用户：卡顿好了很多 → 罗盘/GPS 双双可收官。r26 = 收官件。
- **偏置功能已撤**（用户不要），只保留「About the compass」画 ∞ 字说明。
- **北斗星座分解 = 可做，挂待办**：本引擎 NMEA 只出 RMC/GGA（无 GSV/GSA），MM gps-raw 只有汇总 ⇒
  唯一正路 = **QMI LOC 的 GNSS SV info 指示**（libqmi `QmiClientLoc`，复用 GPS 轮 AFW 注册配方
  `/tmp/loc_client` 骨架）→ 分星座卫星数；判据 = 与 stock Android 星座表粗略对拍。

## 4.9 · r27-r29 补段（快转卡顿 + 方向不准：罗盘重写）

- **方向不准的根因（实测坐实）= 读错了源**：同一时刻手机平放，
  原始 mmc56x3x + 加速度倾斜补偿算出的朝向 **93.6°**，libssc `rotv` 给的是 **24.5°**，
  而用户两台参考机读 85° / 91° ⇒ **SSC 旋转矢量在本移植上是错的**（内部磁校准不生效/语义为游戏旋转矢量），
  **原始磁场是对的**。
- **罗盘重写（r27-r29）**：
  - C++ 抛弃 rotv，改 **mag+accel 倾斜补偿**：`Bh = B - (B·ĝ)ĝ`，`heading = atan2(-Bh.x, Bh.y)`，
    25 Hz 原生（不再需要 5Hz 融合），实测 93.1° 与参考机吻合。
  - **渲染环 = FrameAnimation(vsync, 逐帧) + 角速度前馈 + 比例修正**（C++ 估算 vel 随样本下发）；
    `CompassDial.qml` 成为独立控件：环/字母/读数全部绑同一个 `disp`，不可能失步；
    刻度用 Canvas 画一次后整体旋转（不再是几十个 QML item）。
  - **3D 化（r29，用户要求「像安卓那样跟水平仪动」）**：C++ 从加速度计出 `pitch/roll`，
    `CompassDial` 对表盘做 X/Y 轴 3D 旋转 ⇒ 表盘随手机倾斜。**符号方向待用户真机眼判**
    （不对就翻 `angle` 的正负号）。
- 参考：没有现成的「3D 倾斜 QML 罗盘」可直接抄——Qt 官方 `sensorsshowcase/compass.qml` 是 2D 旋转，
  Qt 论坛 surface-level 帖只给气泡水平仪数学，BriFuture/Compass 是 QtCanvas3D+gl-matrix 的桌面 3D 玩具；
  结论 = 用 Qt Quick 自带 3D `Rotation`（无需 QtQuick3D 依赖）自己搭。

## 4.10 · r30-r31 补段（3D 回退 + 两个水平仪 + GPS 开关实证）

- **3D 表盘回退**（用户：太丑）→ 回 2D 定版；**方向 bug 的修复保留**（mag+accel 自算，实测 86.8° 与参考机一致）。
- **新增两个气泡水平仪**（用户要求「左侧+下方，顺便同时测多个传感器」）：
  - 左 = 竖直管，pitch（前后倾），下方标注角度；底 = 横管，roll（左右倾），右侧标注角度
  - 数据 = 加速度计原始（`pitch = atan2(-ay, √(ax²+az²))`、`roll = atan2(ax, az)`，平放 (0,0,+9.8) → 0/0）
  - 新控件 `BubbleLevel.qml`（管+中心刻线+气泡，±45° 满量程夹紧）
- **GPS 开关实证（用户问「是不是摆设」）**：开 → `Enabled=70` 且 GGA 时间戳 5s 内 +5s（引擎在跑）；
  关 → `Enabled=64`、`enabled: agps-msb`、GGA **冻住不动**（引擎停）。⇒ 开关真实控制高通 GNSS 引擎，
  不是摆设；残留 agps-msb 位是早期 geoclue 尝试留下的辅助位，无引擎、不耗 GNSS 电。

## 4.11 · r32 补段（两个真 bug：水平仪不动 / 罗盘不转）

- **水平仪不动 = 我的补丁静默失败**：r31 里 `pitch/roll` 的计算那段 python 替换没有 assert，
  实际没插进 `on_acc_sample`，属性恒为 0 ⇒ 两支水平仪永远居中。r32 修好，实测平放
  `pitch=-0.22 / roll=-0.90`（与加速度计 (-0.15,0.05,9.82) 自洽）。
- **罗盘不转 = FrameAnimation 在用户会话里不跑**：r27 把墙钟 Timer 换成 `FrameAnimation`
  （本意 vsync 更顺），结果对话框/会话侧它从不触发 ⇒ dial 的 `disp` 冻在初始值。
  r32 换回 **8ms Timer + 角速度前馈**（r25-r26 已验证过的那条路），实测 `disp` 跟随 target
  （86.7 → 87.0 → 收敛）。
- **布局（用户要求）**：左侧竖管高度 = 罗盘直径、底部横管宽度 = 罗盘直径，都与罗盘同心居中；
  角度读数：左下 pitch、底部中间「pitch x° · roll y°」。
- 教训：**改文件后必须 assert 锚点存在**（这次是裸 replace 静默 no-op 导致整轮白跑）；
  **渲染循环别用 FrameAnimation 这种依赖动画驱动的东西**，墙钟 Timer 更稳。

## 6 · 收官（2026-12-01 用户「收官，大捷」）

**最终件 = tools r34**。定版要点：

| 项 | 定版 |
|---|---|
| 罗盘算法 | **自己算**：mag+accel 倾斜补偿（`Bh = B-(B·ĝ)ĝ`、`atan2(-Bh.x,Bh.y)`），**弃用 SSC rotv**（本移植偏 ~69°） |
| 罗盘渲染 | 2D 表盘，8ms 墙钟 Timer + 角速度前馈 + 比例修正（`FrameAnimation` 不触发，禁用）；`CompassDial.qml` 独立控件 |
| 水平仪 | 左竖直 pitch / 底横 roll，管长 = 罗盘直径、贴边、无文字；pitch 气泡方向已翻正 |
| GPS 开关 | MM `Location.Setup`，开=70/关=64，GGA 时间戳随之走/停（实证非摆设） |
| 位置 | MM `gps-nmea` → GGA，1s 轮询 + 3s staleness，WGS-84 + GCJ-02 双 datum |
| 许可 | 整包 GPL-3.0-or-later |

残面（挂待办）：北斗星座分解（QMI LOC SV info）。

## 5 · 残面

- 户外真 fix 眼判（需天空视野，用户自测）。
- 若户外 ins 显示 HDOP 换算的 ±m 偏乐观，可在 `pollPosition()` 里换 HDOP 系数（当前 ×5）。
- 固件侧待办不变：UFS lane-clk 7.4 rebase、MM3 TX3 -EIO 音频线。
