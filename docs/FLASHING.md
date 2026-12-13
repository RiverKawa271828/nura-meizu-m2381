# 刷机教程（Meizu 20 / m2381 · Nura 线）

> **已装机升级**（不刷 userdata、数据保留）→ [UPGRADE.md](UPGRADE.md)；本文 = 装机/救砖。

> 原则：**每一步都带「怎么确认成功了」**；刷写时长不算证据，只看读回。
> ⚠ 刷机写入系统分区，存在变砖与数据全丢风险——动手前把 Release 三件 + `SHA256SUMS`
> 下载校验好，风险自负（完整免责见 README「免责与救砖」）。
> 命令里的路径以 `config.sh` / `MANIFEST.md` 为准；脚本都在 `script/`。

---

## 0. 认识四件产物（先分清再动手）

| 产物 | 是什么 | 刷到哪 | 什么时候需要动 |
|---|---|---|---|
| `mu-rXX-YYYYYYYY.img` | Mu-UEFI 固件镜像（内含设备树 FdtBlob） | **boot_b** | 设备树/Mu 代码变了 |
| `esp-recovery-vNN.img.gz` | 100MiB FAT32 ESP：`BOOTAA64.EFI` = 内核 + `nura/boot.conf`（mainline/rescue 双条目）+ `nura/initramfs.img`（仓内 gz 化，刷写自动解压） | **recovery_a** | 每次换内核 / 换 initramfs / 改 boot.conf |
| `linux-meizu-meizu20-*.apk` | 内核 vmlinuz + 全部模块 | 机上 `apk add` | 每次换内核（与 ESP 同轮！） |
| `device/firmware-*.apk` | 用户态胶水 + 固件 blob | 机上 `apk add` | 改了包内容 |
| `meizu-meizu20.img` | pmOS rootfs（含同轮内核+设备包，刷完即完整系统） | **userdata** | 重装系统；Release 直刷随包提供（gz） |

> 每件产物内部组成与构建方式详解 → [DESIGN.md](DESIGN.md)；构建命令 → [PIPELINE.md](PIPELINE.md)。

启动链：`XBL → ABL → boot_b(Mu) → 标准 UEFI BootManager 菜单 → nura 条目(NuraBoot.efi) → 内核(+initrd, root=UUID) → rootfs`；
recovery_a 是 Mu 的引导介质（ESP）。默认自动启动第一个条目；开机按住音量上进入「Please select boot device」：音量上/下选择、电源键确认；
条目来自 `nura/boot.conf`（每项一个 Boot####，失败自动落到下一条目）。

**两腿铁律**：换内核 = ESP 腿 + apk 模块腿，同轮完成。只刷 ESP 不装 apk = 内核新模块旧；
只装 apk 不刷 ESP = 引导旧内核配新模块。两种半死状态都会让你怀疑人生。

---

## 快速路径 A：Release 直刷（下载即刷，无需构建）

> 适用 = 只想把系统跑起来的人：GitHub Releases 下载三件套 → fastboot 三条命令 → 完整系统。
> 三件是**同轮配对**（rootfs 内的内核模块 = ESP 里的内核 = 同一版），别混搭旧 Release 的件。
> 想自己构建 / 改源码 → 走路径 B（§3 起）。

### A-1 刷机前准备（逐项过完再插线）

| # | 准备项 | 说明 / 确认方式 |
|---|---|---|
| 1 | 设备 = 魅族 20（m2381），**bootloader（BL）已解锁** | **本项目不提供解锁 BL 方法，请自行研究**；未解锁时 `fastboot flash` 一律被拒 |
| 2 | **最新 Flyme OTA 已整包更新（更新落在 b 槽）+ b 槽活动** | `fastboot getvar current-slot` → `b`；验证机 = 12.6.0.0A OTA 落 b 槽。a 槽启动/未 OTA/旧版形态均未验证勿盲试；OTA 下载/MD5 → §1 |
| 3 | 电量 > 20%；好线插宿主 USB 口 | 刷一半没电 = 直接 §6 救砖 |
| 4 | 宿主装 Android platform-tools | 终端 `fastboot --version` 能跑即可 |
| 5 | 下载 Release 三件 + `SHA256SUMS`：boot（`mu-r*.img`）/ recovery（`esp-recovery-*.img.gz`）/ rootfs（`meizu-meizu20-*.img.gz`） | `sha256sum -c SHA256SUMS` 全 OK 才继续 |
| 6 | 解压两个 gz | `gunzip esp-recovery-*.img.gz meizu-meizu20-*.img.gz` |
| 7 | ⚠ **刷 userdata = 清空全部数据**，要保数据先备份 | rootfs gz ~1.1G / 裸 ~4.4G，刷写约 2 分钟，途中别拔线 |

> 历史回滚锚件（`t-b2-*` / `esp-recovery-v4d` / `mu-r57-*`）已于 2026-10-13 删除
> （用户拍板：旧版 bug 多，不再回滚）——刷坏就重刷 Release 现役三件回家（A-3/§6）。

### A-2 三件齐刷

```bash
fastboot devices                          # 有设备号才继续；空输出 = 还没进 fastboot（§2）
fastboot flash boot_b      mu-r184-cc32bfb8.img                 # Mu-UEFI 固件（含设备树）
fastboot flash recovery_a  esp-recovery-v136.img                # ESP = 内核引导腿
fastboot flash userdata    meizu-meizu20-r184-plasma-mobile.img # pmOS rootfs（模块腿已烤入，免 apk 步骤；想要 phosh 就换同轮 -phosh 件）
fastboot set_active b                                 # 激活 b 槽
fastboot reboot
```

> 文件名以 Release 页为准（tag 与 MANIFEST 现役轮对齐）。**只刷一腿或混旧版 = 半死状态**（§0 两腿铁律）。

### A-3 刷完验收与回滚

- 重启后 ~1 分钟 plasma 桌面起来；首启自动扩容占满整盘属正常；登录 `user` / `1234`。
- **睡眠可直接用**：s2idle 空闲自动睡 + 电源键/RTC 唤醒，睡眠期间 WoWLAN 保持 WiFi
  连接（设备包自带 `meizu-wowlan.service`，零配置）。
- **插 SIM 卡即自动注册上网**（蜂窝全自动：MM enabled + NM autoconnect + keeper 自愈；
  短信可收发；语音未通见 README 状态表）。
- 验收清单照 **§5** 过一遍（示例：r184 件期望 `uname -v` = `#185`，即 pkgrel+1）。
- `systemctl --failed` 里的非零项先对照 MANIFEST「已知非回归失败」表（首 boot 三件
  竞态 / 首会话白块等），不用慌。
- **正常直刷不需要动 misc**：ABL 重试计数在 boot_x 的 GPT 属性位（`set_active b`
  已重置预算；机上 qbootctl 起机后自动 mark successful），misc 与直刷链路无关。
  只有「循环落 fastboot」时才按 §6 阶梯清 misc（清 bootonce）——平时勿写。
- 刷坏了（起不来/读回对不上）：重刷 Release 现役件回家——单腿不对重刷单腿，整套不对
  按 A-2 三件全重刷（阶梯见 §6）：

```bash
fastboot flash boot_b      mu-r184-cc32bfb8.img
fastboot flash recovery_a  esp-recovery-v136.img
fastboot set_active b && fastboot reboot
```

---

## 1. 前置检查

**适用基线（先对上再动手）**：
- **bootloader 已解锁**——本项目不提供解锁 BL 方法，请自行研究；未解锁时写分区一律被拒；
- 全流程只在 **「最新 Flyme OTA 已整包更新（OTA 落 b 槽）+ b 槽活动」** 的零售机上验证过
  （验证机 = 12.6.0.0A）——关键不是版本号本身，而是「OTA 更新落 b 槽、从 b 槽启动」这个形态；
- 其他形态**未验证**：a 槽启动、未 OTA 机型、回退旧版都没试过；上一版 OTA 实测**起不来**
  （启动链绑 OTA 后的 XBL/ABL 固件基线）；更新的 OTA 版本同样未验证，**勿盲升**；
- 动手前先把设备 OTA 到最新稳定版并确认 b 槽活动（`fastboot getvar current-slot` → `b`）；OTA 落 a 槽的机行为未知，勿当小白鼠。

**基线 OTA 下载**（官方页）：<https://www.flyme.com/firmwarelist-195.html#3>

| 项 | 值 |
|---|---|
| 版本 | Flyme **12.6.0.0A**（稳定版） |
| 大小 | 6349 MB |
| MD5 | `302128d514a2d30fadcdabc3c94e5b16` |
| 发布时间 | 2026-06-30 |

> ✅ 该 MD5 已与本项目验证基线原件**逐字节比对一致**（本地实算 md5sum 命中）——
> 从这个页面下到的就是全程验证用的那一份。下载后先 `md5sum <包>` 核对再动手。

```bash
script/setup.sh          # 钉子/工具链全绿才继续
fastboot devices         # 空输出 = 设备还没进 fastboot（看 §2）
```

- 他机复刻：`export NURA_WORK=/<你的工作根>` 后跑 `script/setup.sh --clone`
  （四仓 + 官方 pmbootstrap 自动摆位）。
- 电量 >20%（刷一半没电 = 直接进 §6 救砖）。
- 数据线插宿主 USB 口（NCM 通道在系统侧，fastboot 在 bootloader 侧，都走这根线）。

## 2. 进 fastboot 的两条路

| 方式 | 操作 | 确认 |
|---|---|---|
| 软进（系统活着） | 机上 `systemctl reboot --reboot-argument=bootloader` | USB 枚举 `18d1:d00d` |
| 硬进（黑屏/死机） | 长按 **电源 + 音量减**（黑屏救砖组合） | 同上；极深死机 = 等电掉光落 9008 |

> 坑：ABL 重试计数每 ~7 次开机耗尽会自己落 fastboot——那不是坏事，是救你。
> 循环落 fastboot 先 `fastboot flash misc misc-zero.img`（清 bootonce）再重启。

## 3. 常规一车刷（内核轮标准流程）

### 3.1 刷 boot_b + recovery_a

```bash
script/flash-batch.sh --i-am-present
# 默认取 config.sh 的 REL_MU_IMG / REL_ESP_IMG；
# 可用 --boot-b / --recovery-a 指定单刷某一腿
```
脚本会打印刷写计划并要求输 `yes`；只碰 boot_b / recovery_a，别的分区碰都不碰。

### 3.2 重启进系统

```bash
fastboot reboot
```
确认：屏幕亮 → plasma 桌面起来（首 boot ~1 分钟；phosh 件同款）。

### 3.3 装 apk 双包（模块腿 + 用户态包）

系统起来后走 NCM/WiFi 通道把 apk 推过去再装：

```bash
# 通道：ssh user@172.16.42.1（密码 1234；host key 变了加 -o UserKnownHostsFile=/dev/null）
scp linux-meizu-meizu20-7.3.0_rc6-rN.apk device-meizu-meizu20-1-rM.apk user@172.16.42.1:/tmp/
ssh user@172.16.42.1
sudo apk add --allow-untrusted /tmp/linux-*.apk /tmp/device-*.apk   # 提示输密码 = 1234
```

> 纪律：**主包+子包同装**（只装主包会挤掉 -systemd/-udev 子包，unit 消失 = D-Bus 激活全灭）；
> 装完 `sudo systemctl daemon-reload`；设备 apk 仓库不可达告警属正常。

### 3.4 dd 读回对 sha（刷写成功的唯一证据）

`flash-batch.sh` 结束时会打印两个期望 sha。生成设备侧命令：

```bash
script/readback.sh <boot_b_sha> <recovery_a_sha>
# 把打印出来的命令粘到设备 root shell（root 通道 = nc :23 devshell，见 §7）
```

> 坑：用 `ssh user` 身份直接 dd /dev 会得空 sha（权限假象）——必须 root shell。

### 3.5 首轮特殊补装（仅重刷 userdata 后）

**蜂窝无需任何补装**：链腿（rmtfs/uim-selection/MM 件/qc 分解件等十三腿）r65 起已进
设备包 depends，rootfs 自动带齐；数据面 = NM 标准形态自动拨号（profile
autoconnect + boot 救援件在包）——插 SIM 卡即自动注册上网。
NFC 用户态默认摘除照旧（设备包 mask，README 状态表）。

**⚠ 旧代 rootfs 首刷 + 新 apk 腿 = 依赖缺口（2026-12-06 实战）**：r138-plasma rootfs
早于 `meizu20-tools`/`curl`（device r97 起的新依赖），设备侧镜像仓库不可达（正常噪音）
⇒ upgrade.sh apk add 会 rc=3。解法 = 依赖包随 --apk 一起推：tools/fw 从本地包仓，
curl/libcurl 从 Alpine 镜像直下 aarch64 apk（`pmbootstrap chroot apk fetch` 不行——
native chroot = x86_64 架构错）。同坑适用于任何「rootfs 构建时间 < 依赖引入时间」的首刷。

### 3.6 读回对不上？

只对不上的那一腿重刷（`--boot-b` 或 `--recovery-a` 单刷），再读回。连续两次对不上 = 换线/换口，
再不行按 §6 阶梯重刷现役三件回家，别恋战。

## 4. 两条短路径

- **只换内核（DT 没动）**：`build-kernel.sh --bump` → `build-initramfs.sh`（管线化 initramfs，P5 起）→ `build-esp.sh` → 刷 recovery_a + 装 apk。**不刷 boot_b**。
- **只换 DT（DTS 变了）**：内核重打后 **必须重编 Mu**（`build-mu.sh`，FdtBlob 从同 apk 抽）→ 刷 boot_b。
  —— 忘同步 FdtBlob = 上机还是旧设备树，这类事故血泪在册（（四十九））。
- **只换 rootfs**：`build-rootfs.sh` → `fastboot flash userdata <img>`（⚠ §3.5 补装件清零）。

## 5. 首 boot 验收清单（刷完必过一遍）

```bash
ssh user@172.16.42.1 'uname -v'                    # ① #N = pkgrel+1（示例 r184 → #185）
ssh user@172.16.42.1 'grep -o "nura.boot=1" /proc/cmdline'   # ② 新启动链生效（Mu 经 boot.conf 传了 cmdline；缺 = 进了 rescue 条目）
ssh user@172.16.42.1 'cat /proc/asound/cards'      # ③ 卡名 MEIZU20 注册
ssh user@172.16.42.1 'ls /sys/class/backlight'     # ④ 背光在
ssh user@172.16.42.1 'systemctl --failed'          # ⑤ 非零项对照 MANIFEST「已知非回归失败」表
journalctl -b | grep -iE "error|fail" | head       # ⑥ 无新红
```
触摸划两下、音量键、WiFi 能连上。全过 = 收工；有红 = 记 journal，回滚，慢慢查。

### 用户第一小时审计清单（首 boot 清单过后、交机前过一遍）

GUI 路径为主，逐项过；有异常先记 journal 再说，勿当场恋战。

| # | 项 | 怎么验 | 判据 |
|---|---|---|---|
| 1 | 语言/键盘 | 设置里选语言；锁屏/搜索框唤出屏幕键盘（Stevia） | 能打出字 |
| 2 | 时区 | `timedatectl set-timezone Asia/Shanghai`（或设置内） | 时间与本地一致（boot 早期日志旧日期 = rtc1 旧值已知噪音，NTP 后自正） |
| 3 | 联网 | 设置 → WiFi 连家中热点 | 连上并出网 |
| 4 | 浏览器 | 开浏览器访问任意网页 | 渲染 + 触屏滚动正常（无预装就 `sudo apk add` 一个，顺便验 apk 腿） |
| 5 | 音量 | 音量键 + 设置滑条 | 扬声器出声（工作点出厂已钉，配方 = AUDIO-METHOD §2） |
| 6 | 亮度 | 亮度滑条拖全行程 | 亮暗随动；自动亮度 = kwin 学习曲线用户自留调教，勿预置 |
| 7 | 电源键 | 短按灭屏/点亮 | 响应正常 |
| 8 | 主机名 | `sudo hostnamectl set-hostname <名>` | 终端提示符/网络可见名生效 |
| 9 | apk 可用 | 终端 `sudo apk update && sudo apk add mpv` | 仓库可达、装包成功（装包走 CLI，GUI 商店已摘） |
| 10 | 顺带 | 转屏随手翻一下、充电口插一下 | 屏随动（ADSP boot+75s 才全就绪）、充电符出 |

> 商店「系统升级」提示 = UI 噪音（滚动发行版无 distro upgrade），忽略，系统升级只走
> UPGRADE.md；其余异常先对 MANIFEST「已知非回归」表。此清单 = 离线轮 B3（11-06）固化。

## 6. 刷坏自救阶梯

> 回滚锚件（t-b2/esp-v4d/mu-r57 与 `rollback.sh`）已于 2026-10-13 删除——用户拍板
> 旧版 bug 多，没必要退历史版本；救砖 = 重刷现役三件回家。

```bash
# 公开路径 = 用 Release 现役件重刷（A-2 同款，可单腿）：
fastboot flash boot_b      mu-r184-cc32bfb8.img       # 或 recovery_a / userdata 对应件
```

阶梯（从轻到重）：
1. 软进 fastboot，重刷出事的那条腿（读回验证，§3.6）；
2. 整套不对劲 → 三件全重刷 + `set_active b`；
3. 循环落 fastboot → `fastboot flash misc misc-zero.img`（misc-zero.img 自制：
   `fastboot getvar partition-size:misc` 拿大小 → `truncate -s <size> misc-zero.img` 全零即可）；
4. 黑屏无 USB → 硬进（电源+音量减）；
5. 9008/EDL = 最后通道（线刷配方在私有工作区仓，**9008 进出必须叫用户**）。

> 灭屏纪律：无人值守任务才灭屏（AMOLED 烧屏保护）；刷机是有人在场的活，屏幕亮着正常。

## 7. 通道速查

| 通道 | 用法 |
|---|---|
| root devshell | `tools/devsh.py`（NCM + nc :23，root，必须绑接口） |
| ssh | `sshpass -p 1234 ssh user@172.16.42.1`；root 命令走 `sudo`（密码 1234；**本机无 doas**） |
| 推/拉文件 | `tools/devpush.py` / `devpull.py`（devsh 嵌 heredoc 会产空文件，别用） |
| 插墙充时 | RNDIS 断，走 WiFi（IP 会变，路由器后台看） |
| ping 不通 | 先查宿主 TUN 代理劫持（代理把流量抢走）：`ping -I <接口>` 绑接口绕过 |

## 8. 禁令（不解释，照做）

- 不刷：xbl/abl/tz/modem、dtbo_b、super、picasso 系；不擦 modemst1/2、persist。
- misc 只按配方清零，不平时乱写。
- 一切写分区动作：用户在场 + 前台逐条 + 读回验证。
- 新 boot 镜像上机前：`verify.sh` 全绿。
