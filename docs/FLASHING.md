# 魅族 20 刷机与恢复

> **r206 安全提示**　默认启用的 devshell.service 提供无需认证的 TCP 23 root 入口，服务端未限定 USB 接口。旧版用户可在本机管理员终端执行 `sudo systemctl disable --now devshell.service`，关闭后原 devsh 通道失效。r125 设备包已移除该服务，不会自动配置 SSH。

仅适用于 m2381。**解锁和重装可能造成永久数据丢失，写错分区可能导致设备无法启动。** 先备份并保留同一发布的完整文件。需要保留数据时先读[升级限制](UPGRADE.md)。

## r207 候选与后续 ZIP

选同一前缀的 `.mu.img.zip`、`.esp.img.zip` 和一个桌面的 `.plasma-mobile.root.ext4.zst.zip` 或 `.phosh.root.ext4.zst.zip`，再取 SHA256SUMS。只在干净目录中操作。核对三条校验均为 OK 后，解开各 ZIP，再用 `zstd -d` 解开根镜像。Mu 对应 boot_b，ESP 对应 recovery_a，裸 .root.ext4 对应 userdata。不要把 ZIP 或压缩流直接写入分区。下方 r206 的旧文件名和 gzip 命令仅适用于旧版。

**Marathon 与 Nura 之间不支持保数据切换。** 首次安装 Nura 需完整备份。重装 userdata 会清除当前系统、目录槽和个人数据。用更新器时保留三个原始 ZIP，不执行解压和刷写步骤。

## 0. 选择镜像

从[发布页](https://github.com/RiverKawa271828/nura-meizu-m2381/releases)选择同一轮次的 Mu、共用 ESP、任选一份根镜像和 SHA256SUMS。下表列出 r206 命名。旧版文件名以对应发布页为准。页面未列出 r206 时，请使用对应标签下的教程，勿直接执行下方示例。

| 分区 | r206 文件 |
|---|---|
| boot_b | `mu-r200-1ad82a74.img` |
| recovery_a | `esp-recovery-v152.img.gz` |
| userdata | `meizu-meizu20-r206-plasma-mobile.img.gz` 或 `meizu-meizu20-r206-phosh.img.gz` |

两份根镜像共用同一 UUID 和 ESP，二选一写入 userdata。不要同时挂载两份同 UUID 的镜像。不同构建之间不可混用。Mu 内置树仅供救援。根镜像已含内核模块、设备包和固件，无需另刷 APK 或输入包。

## 1. 刷写前

- 确认 bootloader 已解锁，测试基线为 Flyme 12.6.0.0A、OTA 落 b 槽且 b 活动。其他布局和固件未验证。基线 OTA 的 MD5 为 `302128d514a2d30fadcdabc3c94e5b16`。
- 使用可靠 USB 数据线，电量大于 20%，宿主已安装 Android platform-tools。只连接目标机，关闭其他 fastboot 作业。
- 在空目录放入所选的三个文件和校验清单。下方以 Plasma Mobile 为例，选择 Phosh 时把所有文件名中的 `plasma-mobile` 换成 `phosh`。

```bash
set -e
sha256sum -c --ignore-missing SHA256SUMS
# 确认所选三件各有一条 OK，不能只有部分通过
gzip -t esp-recovery-v152.img.gz meizu-meizu20-r206-plasma-mobile.img.gz
gunzip -k esp-recovery-v152.img.gz meizu-meizu20-r206-plasma-mobile.img.gz
sha256sum mu-r200-1ad82a74.img esp-recovery-v152.img
```

## 2. 进入 fastboot

在机上执行 `sudo systemctl reboot --reboot-argument=bootloader`，或长按电源和音量减。宿主运行 `fastboot devices` 确认只有目标机，再运行 `fastboot getvar current-slot` 确认是 b。结果不同先停，不能靠改槽绕过基线检查。

## 3. 完整安装

逐条执行，确认每一步返回成功。已核验当前 Mu 与目标文件前段完全相同的机器可保留 boot_b。**最后一条 flash 会清空 userdata，包括用户配置和本地文件。**

```bash
fastboot flash boot_b mu-r200-1ad82a74.img
fastboot flash recovery_a esp-recovery-v152.img
fastboot flash userdata meizu-meizu20-r206-plasma-mobile.img
fastboot reboot
```

本地脚本 `script/flash-batch.sh --i-am-present` 默认写 Mu 和 ESP，使用 `--keep-boot-b` 可保留已核验的 Mu，仅刷 ESP。单独验证 Mu 时用 `--keep-recovery-a --boot-b <候选镜像>`，核对当前 ESP 及原 Mu 备份。两项保留参数互斥。脚本不写 userdata。Linux 7.4 的本地镜像须先通过[配对验证](PIPELINE.md)。

## 4. 读回验证

进入系统后用设备端 root 读取。Mu 只对比镜像长度，ESP 对比裸镜像。宿主执行以下命令生成设备端命令，再用第 7 节通道执行，对比完整 SHA-256。

```bash
mu=mu-r200-1ad82a74.img
esp=esp-recovery-v152.img
script/readback.sh "$(sha256sum "$mu" | cut -d' ' -f1)" \
  "$(sha256sum "$esp" | cut -d' ' -f1)" "$(stat -c%s "$mu")"
```

根分区在首启时会扩容并写入数据。比较 `blkid -p -s UUID -o value <根镜像>`、设备 `/proc/cmdline` 的 root 参数和已挂载根分区的 UUID，再核对包版本。

## 5. 首启验收

默认账号 `user`，密码 `1234`，登录后及时改密。检查桌面、触控、音量和无线。机上执行以下命令。

```bash
uname -v                         # r206 应为 #207
cat /proc/cmdline                # nura.boot=1、nura.entry=0、root=UUID 和外置 dtb
cat /proc/asound/cards
systemctl --failed
journalctl -b -p err --no-pager
```

构建机从仓根执行 `NURA_WORK="$(dirname "$PWD")" script/device-audit.sh --candidate`。检查内核、模块、传感器、CSPL 以及关键服务，按[清单](../MANIFEST.md)复核插件与功能。挂睡测试期间保持线缆连接。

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

## 6. 恢复 Nura

能进 fastboot 时先回查文件、槽位、读回和配对。只有 ESP 错误且根 UUID 匹配时可仅重刷 ESP。Mu 错误则恢复同轮 Mu。根镜像损坏需重新确认备份和清空授权，按第 3 节恢复。若无法进入 fastboot，停止写入并保留现场。恢复 Flyme 需原厂线刷包。

## 7. 通道速查

| 通道 | 用法 |
|---|---|
| 旧版 root devshell（有风险） | `tools/devsh.py`（NCM + nc :23，root，必须绑接口） |
| ssh | `sshpass -p 1234 ssh user@172.16.42.1`；root 命令走 `sudo`（密码 1234；**本机无 doas**） |
| 推/拉文件 | `tools/devpush.py` / `devpull.py`（devsh 嵌 heredoc 会产空文件，别用） |
| 插墙充时 | USB 网络断，走 WiFi（IP 会变，路由器后台看） |
| ping 不通 | 先查宿主 TUN 代理劫持（代理把流量抢走）：`ping -I <接口>` 绑接口绕过 |

## 8. 禁令（不解释，照做）

- 不刷：xbl/abl/tz/modem、dtbo_b、super、picasso 系；不擦 modemst1/2、persist。
- 常规安装和恢复均不写 misc。
- 一切写分区动作：用户在场 + 前台逐条 + 读回验证。
- 新 boot 镜像上机前：`verify.sh` 全绿。
