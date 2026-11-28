# meizu20-tools r6 交接卡 — ⓕ 状态灯 GUI 特权桥重构 + Lights off 反馈案

> **状态：✅ 全收官 + 用户验收通过（2026-11-28 深夜，复测五步全过）**。
> 本卡 = 本轮唯一详档（experiment-log 不动，防相机线冲突；用户可择机折账）。
> 全程零接触相机线（内核 r156/#157、模块、ESP v108、camss fork 均未碰）。

## 1 · 报障与三 bug 定谳（用户在场实证）

用户报障「boot 开灯测试通过，但工具里 Lights off 点击了没用」+ 补充拍板
「选择灯光模式要输 root 密码才能启用；关闭也应该一样（防误触）」。

| # | bug | 定谳证据（journal boot -1/0） |
|---|---|---|
| 1 | Lights off「没用」 | boot 动画 graphical+10s 自灭（12:34:28）→ GUI 12:36:46 才开 → stop 一个 inactive unit = 真空转，界面零反馈。boot -1 里 12:33:02 灯亮时点它**成功过**（Stopping/Stopped 实录）——按钮本身通，语义/反馈缺失 |
| 2 | GUI 开关 enable 从来是坏的 | 12:33:08 `polkitd: FAILED to authenticate ... manage-unit-files [systemctl enable ringlight-boot.service]` + GUI `Failed to enable unit: Access denied`。polkit 规则只放行 manage-units（restart/stop），**manage-unit-files 无法按 unit 精确放行**（abuild 同款教训：动作粒度太粗）→ 首刷态（preset 默认关）GUI 永远无法点亮开机动画 = 潜伏杀手级。本轮 boot 测试能过纯属 unit 早已 root 手工 enabled |
| 3 | QML line-14 `TypeError: of null` | load 期绑定调 `ringctl.currentMode()` 报 null → Switch 初始选中态坏。修复 = 全部状态走 C++ Q_PROPERTY（NOTIFY）+ Component.onCompleted refresh，QML 零 load 期方法调用 |

## 2 · r6 设计（按用户拍板「开和关都需要密码」）

- **特权桥重构**：弃 systemd enable/disable polkit 动作（粒度不可控），改
  **pkexec 根助手 + 自定义 polkit action**：
  - `led-helper`（/usr/lib/ringlight/，0755）：`arm <effect>` = 写 mode 文件 +
    enable + restart；`off` = 写 "off" + disable + stop（master 关，跨 reboot
    保持暗）。unit 文件操作全部收进这一个脚本 = polkit 面恰好一个动作。
  - `org.meizu20.tools.policy`：action `org.meizu20.tools.led-control`，
    `auth_admin` **每次都弹密码**（无 keep 缓存，对称防误触）。
  - `50-ringlight.rules` 原样保留 = 行点击预览的 restart 免密通道（10s 临时、
    不改状态，非「开关」）。
- **UI 状态只认密码成功后的回执**：Q_PROPERTY bootMode + NOTIFY；select/
  lightsOff 用异步 QProcess 等 pkexec 退出码，取消/失败 → UI 原样（顺带修了
  「UI 先说谎」问题）。成功后开关组/状态行即时变化 = 真反馈。
- **`ringlight boot` 读到 "off" 直接 exit 0**（不碰 i2c）。
- **preset 回归默认关**（首刷暗）+ tmpfiles 默认 mode 内容改 "off"。
- 升级不迁移状态：file 里旧值原样保留（本次机上 = random→被旧实例搅成 flow）。

## 3 · 构建四连坑（本包首次真正走通 pmbootstrap 通道）

| 坑 | 判词 |
|---|---|
| wrapper 在 systemd-run 单元里 `pmbootstrap: not found` | 单元 `$HOME` 空态 → `NURA_WORK` 默认值失效走了 PATH 回落；**调用必须 `export NURA_WORK` 显式钉** |
| pmbootstrap 拒拷 `src/`（"Not copying src, looks like a leftover from abuild"） | 内建护栏；C 源必须显式进 source= |
| abuild 3.18 子目录源文件不可用 | `filename_from_uri = ${1##*/}` 按 **basename** 键控 checksums → source=/checksums 全部扁平 + 树根放 deref 符号链接（13 个：core.c→src/core.c 等） |
| ★checksums 位置配对（真凶，三连失败同点） | `default_fetch`：`set -- $sha512sums` **按位置**消费哈希对 source——checksums 块必须与 source= 逐行同序；我曾按「aux 在前 + 字母序」排列 → service(3) 被 desktop(3) 的哈希校验恒 FAILED。「1 of 1 computed checksums did NOT match」= 逐文件单条 -c 形态 |

工程侧顺手账：systemd-run 单元 stdout 进 **journal 不进客户端**（管道下更是全吞
——判完成只认产物落盘/单元态）；devsh 复合命令 stdout 丢失但设备侧完整跑完
（本次 apk add「假失败」实为已完成+自清理，判态只看设备实态勿信空输出）。

## 4 · 落盘账

- **nura** `b852e2b`（r6 全部源码 + APKBUILD + README §10 + 13 符号链接）
  ｜ **pmaports** `9099bd0`→`79d3dc4`→`e83e10e`→`73afddf`（双树
  byte-identical 对拍 ✓；src/gui 首次入库防未跟踪件再丢）
- **apk** = 本地仓首个 meizu20-tools：`meizu20-tools-0.2.0-r6.apk`（26767B，
  sha512 `6c58cf61…`；pmbootstrap 构建，pmos@local 签名，设备直装
  `apk add file://` **免 --allow-untrusted 过签** ✓）
- **设备现态（22:22 部署后）**：apk r6 ✓ / led-helper ✓ / policy ✓ /
  QML md5 `1471f874…` = 仓内一致 ✓ / preset 新版 ✓ / polkit 已重启载入新 action ✓ /
  unit **enabled**（升级路径未触发 preset-disable，用户此前武装态延续）/
  mode 文件 = **flow**（r5 旧 GUI 实例 11s 恢复定时器+apk trigger try-restart
  搅动所致，无害）/ failed 计数未增。
- ⚠ 旧 r5 GUI 实例可能仍开着——**复测前先关掉重开** Meizu20-Tools（新二进制
  + 新语义生效）。

## 5 · 用户复测清单（✅ 已验收通过 2026-11-28 深夜；原判据留档）

1. **重开 GUI**（关掉旧实例）→ 顶部状态行应显示 `Boot animation: flow`
   （mode 文件现值），random 历史态已被搅掉属预期；journal 无
   `TypeError: of null` = bug3 修复实证。
2. **拨任一开关（arm）** → 应弹密码框（"Authentication is required to change
   the LED ring settings"）→ 输入后：灯立即播该效果 + 开关保持选中 + 状态行更新
   = bug1/bug2 修复实证（此前 enable 必被拒）。
3. **行点击（预览）** → 不弹密码，播 10s 自动熄，选中态不变。
4. **Lights off** → 弹密码 → 灯（若在播）立即灭 + **全部开关变暗** + 状态行
   `Boot animation: off` = 反馈闭环。
5. **reboot** → 开机**无灯**（off 已 disable）→ 再拨开关 arm 一次 → reboot →
   开机动画 10s 后自熄 = boot 全链语义终验（排面②项）。
   ⚠ 当前前置态 = enabled + flow：若不先做第 4 步，本 reboot 会亮 flow 动画
   ——也是有效判据（10s 自熄 + 三层防长亮）。

## 6 · 残面/候补（不挡发布）

- Kirigami 内嵌美化（现为独立窗口）｜内核态 hrtimer PWM（真丝滑域）｜
  leds-sy7808 of_node_put 泄漏｜device r90 收尾（meizu20-tools depends 已挂，
  r90 apk 随下轮出车）。
- device r89 depends 的是 meizu20-tools（未钉 pkgrel）——回程镜像重打前把本地
  仓 r6 纳入（本仓已有，自然命中）。
