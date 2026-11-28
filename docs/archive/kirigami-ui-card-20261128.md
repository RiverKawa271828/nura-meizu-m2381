# kirigami-ui-card-20261128 — ⓕ Kirigami 内嵌 + 灯光秀二级菜单化（meizu20-tools 0.2.0-r7→r8）

> **状态：✅ 代码/构建/部署/冒烟全收官（r7 用户眼判「选项没了」→ r8 修复件在机；残面 = 用户眼判）**。
> 独立会话与相机线并行零接触（内核 r156/#157、模块、ESP v108、camss fork 均未碰；
> experiment-log 不动防冲突，用户可择机折账）。
> 承接：r6 卡残面「Kirigami 内嵌美化（现为独立窗口）」；用户令「灯光秀页面做成
> 二级菜单，以后可能添加不止灯光秀的功能」。

## 1 · 样式定案：plasma-settings 同款（Kirigami 6 + FormCard）

用户问「样式与 plasma mobile 设置对齐？还是有更好的选择？」→ **对齐 = 最优选**：
plasma-settings 本体就是 Kirigami + FormCard，设备跑 plasma-mobile（kirigami
6.32.0 + kirigami-addons 1.15.0 在机实证），这就是平台母语，没有更好的选择。
全组件 API 逐件读设备真源码后落码（禁猜参数律）：
`FormCardPage`（= ScrollablePage，children 落 ColumnLayout）/ `FormCard`
（default property = delegates + autoSeparators）/ `FormButtonDelegate`
（text/description/icon/**trailing** 槽位，1.12+，我们 1.15 可用）/
`FormHeader`（放卡上方不做卡内子件）/ `Kirigami.InlineMessage`。
推页通道 = `applicationWindow().pageStack.push()`（Kirigami 内核 strings 实证
同款；Page.qml 无 pageStack/applicationWindow QML 属性，勿再找）。

## 2 · 结构（r7）

- **gui/Main.qml**（RingLight.qml 退役改名）：`Kirigami.ApplicationWindow` +
  `pageStack.initialPage` = MenuPage（FormCardPage，title Meizu20-Tools），
  FormCard 内一入口一工具；入口 description 动态显示开机动画态
  （`ringctl.bootMode`）。后续工具 = 加一个 FormButtonDelegate 即可。
  图标 = `weather-clear`（breeze 在机实证；light/lamp/bulb 族不存在）。
- **gui/LightShowPage.qml**：InlineMessage 状态横幅 + FormHeader「Boot
  animation」+ FormCard（autoSeparators + Repeater 六模式行）+ FormHeader
  「Power」+ FormCard（Lights off）。
- **模式行 = FormButtonDelegate + trailing Switch**：行点击 = 预览 10s 免密，
  行尾 Switch = arm（Switch 消费自身点击，两 affordance 互不串扰）；
  untoggle 不驻留（`checked = Qt.binding(...)` 重挂，r6 契约原样）；
  pragma ComponentBehavior: Bound + `required property var modelData`（模型
  从 ListElement 换 JS 数组——ListElement 值位不能放 qsTr() 调用）。
- **r6 交互契约零变更**：预览免密 / arm、Lights off 每次弹密码 / UI 只认密码
  成功回执（Q_PROPERTY bootMode + NOTIFY）/ Component.onCompleted refresh。
- main.cpp 只改 load 路径 `/usr/share/ringlight/Main.qml` + 头注。

## 3 · 打包（APKBUILD r7）

- pkgrel 7；pkgdesc 提 Kirigami GUI；**首挂 `depends="kirigami kirigami-addons"`**
  （运行时 QML 模块声明，上游标准形态；makedepends 不变——QML 运行时导入无编译期依赖）。
- source=：RingLight.qml → Main.qml + LightShowPage.qml（平铺律不变）；
  树根符号链接同步换（两树）；install 两行。
- checksums 21 项全量重算，**source=/sha512sums 逐位置配对程序化自检 ✓**
  （r6 三连失败真凶的防复发检查，已可作惯例）。
- 双树 byte-identical 对拍 ✓（diff -r 除 abuild-scratch）。

## 4 · 构建与部署

- wrapper 构建：`export NURA_WORK=… && script/pmbootstrap-meizu.sh build
  meizu20-tools --arch aarch64`。**管道下跑 = systemd-run 前台等待失效复发**
  （规则 #1⑤：管道只拿到守卫行 rc=0）→ 判完成只认产物落盘 + 轮询单元态，
  journal 取 `edge/meizu20-tools: Done!`。1m38s 完成。
- apk = 27263B sha512 `736424bae134…`（本地仓）；devpush sha 对拍 ✓。
- **坑（r6 卡记载作废）：`apk add file:///tmp/x.apk` 被本机 apk3 拒收**
  （"no such package: world[file:///tmp/tools7.apk]" = file:// 被当仓库路径）；
  **裸路径 `apk add /tmp/tools7.apk` 通** ✓。
- offscreen 冒烟：`QT_QPA_PLATFORM=offscreen timeout 6 ringlight-gui` →
  **rc=143（跑满 6s 被 timeout 杀）= QML 加载健康**（失败形态 = 秒退 rc=1），
  stderr 零 QML 报错。⚠devsh 复合命令 stdout 丢失坑复发（连 cat 都空）→
  两步法（先跑后取）。
- 在机态：meizu20-tools-0.2.0-r7 ✓，/usr/share/ringlight/{Main,LightShowPage}.qml ✓
  （RingLight.qml 随包移除），旧 GUI 实例无残留，mode=flow + unit enabled
  无损延续（升级不迁移态，r6 口径），failed=0。

## 5 · 用户眼判清单（残面）

1. 抽屉开 Meizu20-Tools → 应见 plasma-settings 风格主菜单，单条目
   「Light Show」（描述行显示 `Boot LED animation: flow`）。
2. 点条目 → 二级页（可返回）：顶部状态横幅 `Boot animation: flow` +
   六模式卡 + Power 卡。
3. 行点击 = 预览（免密，10s 自熄）；行尾 Switch = 弹密码 arm；
   Lights off = 弹密码全灭（状态横幅/开关组/主菜单描述行联动更新）。

## 6 · 残面/候补（不挡任何线）

- 用户眼判（上节）；呼吸 v8/流光/开关最终眼判 + reboot 全验照旧挂。
- 后续工具入主菜单 = FormButtonDelegate 一条 + 独立二级页（架构余量已留）。

## 7 · r8 修复段（用户眼判「boot animation 里的选项没了」）

- **诊断实锤（qmlscene 对照复现，先判据后修复）**：Repeater 内写
  `component ModeDelegate: …` 类型声明**不会**被当成 delegate——Repeater
  默认属性只收实例；T1（声明式）children=1（只有 Repeater 自身，零行生成）
  vs T2（直写 delegate 实例）children=4（Repeater+3 项）。r7 症状精确对上：
  区块/横幅/Power 卡（直写件）都在，六模式行（Repeater 件）全无。
- **修复 = 直写 `FormCard.FormButtonDelegate { required property var
  modelData … }` 作 Repeater delegate**（r6 旧 GUI 同款模式，本机验证过整月）；
  inline component 若要用必须声明在文件顶层 + `delegate: X {}`。
- **冒烟盲区入册**：offscreen 冒烟只验「QML 加载健康」（rc=143 = 事件循环
  存活），验不出「内容有没有」——视觉/内容面判据只能真机眼判。
- r8 = pkgrel 8 + LightShowPage.qml 新 sha；apk 27377B sha512
  `5f30097a43f1…` 上机直装 ✓（装机 QML md5 `58954906…` 与 dev 树一致 ✓ +
  旧 `component ModeDelegate` 声明确认已随包消失）+ offscreen 冒烟 rc=143 ✓；
  r7 留档 = apk sha512 `736424bae134…`（含缺陷件）。
