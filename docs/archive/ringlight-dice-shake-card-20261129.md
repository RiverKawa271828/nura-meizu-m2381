# ringlight-dice-shake-card-20261129 — ⓕ 丢骰子 + 摇动联动 + 旋屏灵敏度战役（meizu20-tools 0.2.0-r17 / iio-sensor-proxy 3.9-r8）

> **状态：✅ 全收官 + 用户验收通过（2026-11-29 深夜：旋屏手感 ✓ / 摇动语义定稿 ✓ /
> 灵敏度定稿 ✓；途中铁案 = 升级不重启进程致三轮阈值空转，根修 apk trigger +
> 指纹核验律，见 §8/§9）**。独立会话，相机线零接触。

## 0 · 设计决策（用户逐条拍板）

- **骰面编码 = 亮灯数即点数**（1-6 环上直接数灯，每掷随机旋转防重样）
- **翻滚 3s**（合法骰面闪切，40→150ms 递减减速）→ **闪三下每次 0.5s（亮 0.4+灭 0.1）**
  → **定格 5s → 自退**（一次性；journal `dice = N` = 免眼判验证通道）
- **开机/摇动分流**：「开机是开机的事」——摇动走新 `ringlight-live` 单元
  （600s 上限，dice 自退、其他效果长演），开机单元只管开机；两者 `Conflicts=`
  互斥防抢芯
- **摇动开关单独做**（Motion 卡），免密——密码保护灯与开机自启持久态，
  开关只是本地响应门（`/var/lib/ringlight/sensor` 文件，tmpfiles 用户可写）
- **Lights off 右侧加总开关**：checked = armed 态；取消 = Lights off、
  勾上 = masterOn 恢复上次模式（双向密码对称）；helper off **不再清 mode
  文件**（上次模式可恢复），GUI preview 恢复改回写文件原值（防灭灯态冲掉记忆）

## 1 · 关键探针事实（设计地基）

- **本机加速度计原始数据只有 libssc 一条通道**：无 IIO sysfs、无 input 加速度
  设备；plasma 旋屏 = iio-sensor-proxy 的 **ssc 后端**（udev 记录
  `IIO_SENSOR_PROXY_TYPE=ssc-accel`）→ 摇动检测直接链 **libssc 0.4.4**（proxy
  同款客户端库，LGPL，-dev 头文件在仓库）
- 旋屏阈值硬编码在 proxy 的 `orientation.c`（35° 切换门限 + 5° 同类迟滞），
  35~45° 静握区来回翻 = 「过灵」根因
- 本机 iio-sensor-proxy = pmaports **temp/ 自己的 fork**（3.9-r3，四枚 liuqin
  SSC 稳定性补丁 0003-0006 在身）→ 迟滞补丁 = 0007 叠加，pkgrel 4

## 2 · 实现（r11 全件）

| 件 | 内容 |
|---|---|
| `src/eff_dice.c` | 一次性序列；种子 time^pid^单调钟（GUI 连点不重样）；定格分 500ms 块响应 SIGTERM（r11：摇动重触发不再排队等满 5s） |
| `src/main.c` | `ringlight live` = 无开机节律运行模式（dice 自退，600s 单元上限） |
| `src/ringlight-sensor.c` | libssc accel（new_sync→open_sync→measurement 信号）→ 高通命中 3 次/350ms（Δ≥6 m/s²）→ 冷却 2.5s → `systemctl restart ringlight-live`；守卫序 = 开关缓存(1s) → 冷却 → armed 检查（`is-enabled` 退出码判，防 "disabled" 含 "enabled" 子串坑；r11 捕获子进程 stdout 防 journal 漏行）；启动重试 ~150s（sensorspd 会话晚到） |
| `ringlight-live.service` | Conflicts=boot；同款 rmmod/modprobe 编排；无 [Install]（永不自启） |
| `ringlight-boot.service` | +Conflicts=live（arm/preview 自动压停长演） |
| `led-helper` | arm 白名单 +dice；off = disable+停双单元**保留 mode 文件** |
| `50-ringlight.rules` | +按调用方放行（subject.systemUnitName==ringlight-sensor 且目标=live）——r6「动作粒度不可控」教训的正确姿势 |
| GUI | Dice 行（Repeater 复用）+ Motion 卡 FormSwitchDelegate（免密）+ Power 总开关（密码，Qt.binding 重挂）+ RingCtl sensorOn/sensorSet/masterOn + preview 恢复保文件原值 |
| 打包 | source= 25 项平铺；build 三编译线（引擎显式列表防 sensor 混链）；depends += libssc、makedepends += glib-dev libssc-dev libqmi-dev；preset +enable ringlight-sensor |

## 3 · 验证实录

- **dice 一次性序列**（live 单元）：00:32:25 起 → 00:32:30 `dice = 4` →
  00:32:35 exit clean，节拍与设计逐秒吻合
- **Conflicts**：live(flow) active → restart boot → live 瞬间 inactive ✓
- **摇动实弹**（用户）：开关经 GUI 置 on（免密 ✓）→ 三次摇掷 dice 3/2/2
  全落 journal，冷却与免密 restart 全通
- GUI offscreen rc=143；failed=0；mode 文件无损
- **apk3 小坑**：升级后 `apk info | head -1` 显示的是仓里可用版（Alpine r2），
  安装真值以 `apk policy` 为准（installed = r4/r11 ✓）

## 4 · 旋屏迟滞（temp/iio-sensor-proxy 3.9-r4）

- 0007 = `orientation.c`：**基阈值 35° 不变 + 10° 离开迟滞**（换向需对侧旋转
  超 45°），35~45° 静握不再翻；0003-0006 不碰 orientation.c，上下文干净
- 构建上机一次过，proxy active + HasAccelerometer=true；**手感眼判挂用户**
  （嫌仍灵/过钝 → 只动 THRESHOLD_HYSTERESIS 一个常数重出 r5）

## 5 · 眼判清单（残面）

1. GUI：Dice 行预览（免密）掷一次；Motion 开关关→摇动不响应、开→摇动触发
2. 摇动 dice：翻滚 3s → 闪三下 → 定格 5s → 自动灭；连摇重掷
3. 摇动其他模式（flow 等）：长演至 600s 上限/再摇重开/Lights off 收
4. 总开关：灭灯→开关勾上恢复上次模式（弹密码）；亮着→取消=全灭（弹密码）
5. 旋屏手感：35~45° 静握应钉住不翻；换向需明显倾斜

## 6 · 调参位（眼判不满意时动这里）

- 摇动灵敏度（r15 狠化）：`ringlight-sensor.c` HIT_DELTA(40 m/s² ≈ 4g 摆幅)/
  HIT_MAG(30 ≈ 3g 绝对)/HIT_COUNT(6)/HIT_WINDOW_MS(700)/COOLDOWN_MS(2500)——
  走路步频是孤立 1-2g 短脉冲凑不齐 6 发 3g+；狠摇 3-8g 畅通
- 骰子节奏：eff_dice.c 顶部宏（TUMBLE_MS/BLINK_*/HOLD_MS）
- 旋屏：temp/iio-sensor-proxy 0007（幅值门 [0.25,1.5g] + 迟滞 15）+
  **0008 v2 = HOLD_MS(400) 时间投票 + QUIET_MS(1000) 运动静默**（运动刷新
  last_motion + 清候选，提交须静默 1s 且候选稳 400ms），pkgrel 顺延

## 7 · r12/r13 迭代段（用户实测四连反馈）

1. **「点击预览没反应」破案** = 摇动/预览互劫（狂摇掷骰中点行 → boot 预览被
   下一记摇动的 live 重启压停）→ daemon 新守卫 **boot active 让路**（r12）。
2. **off 期间摇动**：r12 我做了 dice 豁免 → **r13 用户翻案定稿 = 撤销**——
   「骰子也是灯光特效，只是带实用属性」→ **Lights off 禁止一切灯光**（唯一
   域外灯 = 手电筒，独立驱动本就不受管）。
3. **总开关删除**（r13）：模式开关本身 = 互斥单选总控（开一 = 开机秀，全灭 =
   无秀），Lights off 回归纯按钮；helper off 保留 mode 文件的语义不变
   （重臂 = 按任意模式开关）。
4. **Lights 行 off/on 文字**随总开关一并撤销。
5. **旋屏 v2**（3.9-r5）+ **摇阈 v2**（r12）：见 §6 调参位新值。
6. 全链实弹：用户摇掷二十余把全落 journal（dice 1-6 全见过）；live/boot
   Conflicts 互斥、预览防摇劫、off 禁灯逻辑按新语义在案。

## 8 · r14 终态段（用户连续实测反馈的三连收紧）

1. **Lights off 按钮删除**（语义终态）：模式开关的**关闭方向改为真生效**——
   熄灭已武装开关 = 解除武装 + 停一切（含 live 场）；无模式时摇动静默 =
   armed 守卫天然行为（用户原话：「正常逻辑就是摇动了，但因为没有选模式，
   所以不亮」）。状态横幅改「No mode armed / Armed: X」。
2. **proxy 0008 = 400ms 时间投票门**（iio-sensor-proxy.c）：实锤上游
   `accel_changed_func` **单采样即提交** → 新朝向须稳定 400ms 才发 D-Bus
   （Android 三件套补齐最后一块）→ 3.9-r6。
3. **摇阈三重收紧**：Δ25 m/s²（≈2.5g 摆幅）+ 每命中绝对 |a|≥18 + 窗口
   300ms（delta 抓快摆、绝对值筛轻拍，双条件才计命中）。
4. 构建插曲：r14 重写 QML 后忘重算 checksums → abuild 卡口按位拦下
   （r6 真凶预防网正常工作）→ 重算即过。

## 9 · 铁案收网段（r15→r17，用户「毫无改善」引出的结构性大鱼）

- **用户实测四连否决**（r15 上机后：毫无改善/拿起就触发/摇动鬼畜）与阈值
  物理极限矛盾（拿起 ≈ 1-2g 根本过不了 3g 门）→ **进程指纹取证**
  （ExecMainStartTimestamp + /proc/PID/exe md5）：
  - ringlight-sensor = PID 50537，**昨晚 00:32 启动**（r10！）——三轮阈值全空转
  - iio-sensor-proxy = PID 934，**昨日 22:35 启动**（r3！）——0007/0008 全没跑
  - **apk 升级只换文件不重启进程** + 子包钉死依赖孤儿清除（r4 起 proxy 的
    -systemd/-udev 每次升级被卸，unit 文件一度消失，PID 934 裸奔 r3 代码）
  - 双说谎源：`apk policy`（装了 ≠ 跑着）+ `systemctl is-active`（残留态）
- **根修三连**：①双包 **apk trigger**（tools→try-restart ringlight-sensor /
  proxy→try-restart 自身）；②**部署纪律** = proxy 主包三件子包齐装（单加主包
  = 孤儿清除，永不单飞）；③**指纹核验律** = 部署后必查
  ExecMainStartTimestamp > apk 安装时刻 且 /proc/PID/exe md5 == 盘上文件
- **triggers 首役实弹验证 ✓**：r17/r8 升级零手动干预、双 PIDs 全新（03:02:48）
- **验收终局**：旋屏手感 ✓（幅值门+迟滞+投票+静默四件套真跑后一次过）；
  摇动力度 -1/3（Δ27/|a|20/×4，r15 的 40/30/6 用户判过分）在机待手感终判；
  数据先行通道 = touch /var/lib/ringlight/sensor-debug → journal 1Hz 采样流

## 附：11-29 秀长翻案（r19）——live 摇动秀改 10s 定长自灭

> 用户实测报障「选 flow 摇动后灯不自动灭」。取证判词：**机制无病，设计不对**——
> `ringlight-live` 内存态 `RuntimeMaxUSec=10min` 正常生效（03:33:08 起、03:33:14 摇、
> 03:43:14 熔丝准点 `Failed with result 'timeout'` 灯灭）；flow/breath/random 等
> 循环效果在 live 路径**无自终逻辑**，只有 dice 会自己退 → 摇一次亮十分钟。用户拍板：
> **上限 10s，骰子除外**。

**改动（r18→r19，两处代码 + 一处单元链）**
| 文件 | 改动 |
|---|---|
| `src/core.c` | 新增 `ringlight_live_arm(show_ms)`（只设 deadline，不轮询 graphical）；`should_stop()` 的 `g_cap` 判定加 `g_cap &&` 守卫（**否则 live 路径 g_cap=0 → `now>=0` 恒真 → 秀首帧即退**，r18 实弹抓到的自身 bug） |
| `src/main.c` | `LIVE_SHOW_MS=10000`，`live` 分支武装；`BOOT_CAP_MS` **300000→60000**（开机动画熔丝；正常 boot 走 graphical+10s，60s 只咬「桌面永不起来」） |
| `meizu20-tools.trigger` | 补 `systemctl daemon-reload`（包发货 unit 文件，不回载则 PID 1 留旧定义） |

**全上限审计（10s 尺）**：live 秀 = 10s ✓｜dice = 9.5s 自退（豁免）✓｜boot 正常 =
graphical+10s ✓｜boot 熔丝 = 60s ✓｜GUI 行点击预览/武装 = restart boot 单元 →
graphical 已活即 +10s ✓｜`ringlight <effect>` 直呼 = 开发者通道无上限（保留，Ctrl-C）。

**实弹验收（#157 在机，#157 内核未动）**：r19 上机 → `systemctl restart ringlight-live`
→ journal `04:00:34 Started / 04:00:44 exit clean` = **整 10s 自退**，`Deactivated
successfully`（非 timeout failed）；`lsmod leds_sy7808`=2、torch/flash 节点在、
`systemctl --failed`=0、`ringlight-sensor` active。

**本轮构建坑（全是我方操作失误，非环境退化）**：①checksum 与 build 并发提交
（`systemd-run` 不等待）→ build 拿旧 sha512 必死；②杀构建留 `chroot_native/dev/shm`
粘挂载 → 之后每次 build 卡 zap umount（解 = `sudo umount -R <dev 父级>`）；③pmbootstrap
3.11.1 无 `--lax`、`zap -a` 需 `-y`；④wrapper 单元名秒级同秒撞名 → 已改纳秒。
r18 废件（秀瞬间自退）已删仓 + `pmbootstrap index` 重扫。

### 附二：r19 的发布链验收（2026-11-29，Release r156 云构建四跑；暴露一条 r11 起潜伏的打包缺陷）

r19 首次进云构建即炸，**根因与 r19 改动无关，是 r11 遗留的入库缺陷**：

```
cp: cannot stat '.../meizu20-tools/eff_dice.c': No such file or directory
```

- aport 根目录的 `source=` 用 basename **符号链接**指向 `src/*.c`（绕 abuild 3.18
  checksums 按 basename 配对的限制）；
- pmaports 的 `.gitignore` 第 118 行有 `**/src/`（abuild 解包目录的固有规则）；
- r11 加 `eff_dice` / `ringlight_sensor` 时只 `git add` 了根链接，**漏了
  `git add -f` 两个 src 目标文件**（r6 首建 src/gui 时是记得 `-f` 的）；
- ⇒ 本地永远能编（文件在磁盘上），全新 clone 里链接悬空 → pmbootstrap 的
  `cp -rL` 报 `cannot stat` → 40 分钟后整轮报废。**典型「在我机器上好好的」。**

**修复两件**：pmaports `9bb1c67`（`git add -f` 补入两文件 + 复核 aport 内无其他
悬空链接、无被忽略必需件）；nura `a57ac7a`（`build-device.sh` 加 **[0/4] 悬空
符号链接守卫**——构建前 1 秒判死，替代 40 分钟后的 cp 报错）。

**顺带在同期买的另外两条 CI 教训**（与本包无关，已入 AGENTS 工程规则 10）：
① 新增 `arch="all"` 本地依赖必须 `--arch aarch64` 预编（libcamera 漏 → native 求
不存在的 `gcc-x86_64`）；② clone 步必须带重试（GitHub 侧偶发挂死 480s）。

**状态**：r19 在机（#157 + r156 内核未动），发布暂停（用户拍板相机线优先）；
重发布前置已清，`gh workflow run build-release.yml` 即可。
