# nura-meizu-m2381 — 项目指南与状态（本仓单一事实源）

> ★**接续卡（2026-12-06 二次蒸馏：会话根 = 本仓）。叙事底档三棒（只读勿再更新）**：
> [docs/AGENTS-ARCHIVE-20261206.md](docs/AGENTS-ARCHIVE-20261206.md)（12-01~12-06
> 收官叙事：启动链 P1-P5 / 音频 DSP+SEL / Flyme 取证窗 / 转屏案 / 距离传感+北斗
> +GPS 回归案 / 拆仓+SV 门 r49 / 时钟轮 / GNSS 页 / 听筒 / org 审计）→
> [docs/AGENTS-ARCHIVE-20261201.md](docs/AGENTS-ARCHIVE-20261201.md)（11-27~11-30）→
> [docs/AGENTS-ARCHIVE-20261101.md](docs/AGENTS-ARCHIVE-20261101.md)（10-13~10-30
> + 带话四轮回信）；战役级叙事 = pmos_linux `docs/meizu20/experiment-log.md`。
> **新会话首跑三件**：
> 1. **记忆搬家**：本会话的记忆目录是空的（记忆按会话根绑定 key）。把旧库全量拷入：
>    `cp -a <旧记忆库目录>/. <本会话记忆目录>/`（两个目录的绝对路径 =
>    系统提示中的 memories 路径，**勿写进公开文档**），拷完复核 MEMORY.md 条目数
>    ≥40 才继续干活；**旧目录保留勿删（底档）**。
> 2. **主档必读**：pmos_linux 私有仓 `AGENTS.md` = 硬定律/硬性禁令/交互通道
>    与操作纪律/坑册的单一事实源（本文不复制）。
> 3. **任务链**：读下文「下会话入口」+「现态」两节。开工先跑开工惯例检查。
>    **每项独立可停，commit 不 push（推送窗口 = 用户）**。

## 这是什么 / 不是什么（边界，2026-10-06 定）

- **是**：魅族 20（m2381）跑 Nura/pmOS 的**控制面聚合仓**——构建/验证/刷写
  的脚本 + 版本钉 + 产物清单 + 教程文档。
- **不是**：源码仓。★布局 v3（2026-10-13 用户拍板）：源码树全部**独立仓库零内聚**、
  原地不动——fork 内核 `linux-mobile-ports`（多设备分支制）/ Mu
  `meizu20/mu-uefi/Mu-Silicium-new` / pmaports（K30+魅族多设备包源）/
  pmbootstrap + `.pmbootstrap`（通用基建），路径全钉在 `config.sh`；本仓的价值 =
  钉子表 + `setup.sh --clone` 远端复刻（每树皆有公共 GitHub 远端，CI = 新机器）。
  ｜ 知识库（叙事在 experiment-log，硬定律在 pmos 主档）。

## 目录地图

```
config.sh        唯一定位点：三树路径 + 现役版本(REL_*) + 设备通道（回滚锚已删 10-13）
script/          build-kernel / build-device / build-initramfs（管线 initramfs，P5 起）/ build-esp / build-mu / build-rootfs
                 verify（交付链对拍）/ flash-batch / readback / setup（体检） / device-audit（在机一键审计）
                 + build-rootfs-min.sh（nura-min 定长根镜像，iOS 尾环配套）
                 + upgrade.sh（apk 腿+ESP 腿原地升级，双验收）
                 + devselfcheck.sh（B1 设备侧自检：--light 纯只读/人工眼判档/
                   rtcwake 显式门[红线 -d /dev/rtc1]，结果落 /var/lib/nura-selfcheck）
                 + pmbootstrap-meizu.sh（wrapper，官方工具组合器）+ 配套 cfg
tools/           make-esp-recovery.sh + devsh/devpush/devpull（设备通道三件）
                 + abl-re/（启动链逆向复现脚本；配套 docs/BOOT-CHAIN-RE.md）
                 + audio/（mic-probe.sh 判据探针 + meizu20.m4 生产拓扑 +
                   tplg-build.sh 机侧构建 + MEIZU20-tplg-r98.bin）
docs/FLASHING.md 刷机教程（每步带验证点）——动手前必读
docs/PIPELINE.md 构建管线 + Phase-2 发布清单
MANIFEST.md      现役产物表 + 已知非回归失败（首 boot 看到别慌的三件）
artifacts/       本仓自产产物：mu 裸镜像 + esp .img.gz（100MiB 裸镜像不入 git）
docs/*-card-*.md 各轮执行卡（活区现役 = printk-regression-2min-card.md[7.4 轮复用
方法论]；其余已收官卡 ✅ 归档 docs/archive/；GN5 出帧调研无卡——随下轮立项再立）
```

## ▶ 下会话入口（2026-12-09 更新：①开机提速+功耗软配置 ✅ 收官，②cmdline 功耗锁实验顺延为下一项，暂不推送）

1. **✅ 已收官（2026-12-09 凌晨，device r108-r112 + libcamera r3 上机全绿）**：
   - **开机提速 ✅**：桌面 **2m38.3s → 26.4s**（graphical.target，正中 ~30s 目标）。三件：①`cell-mm-rescue` WantedBy multi-user→graphical + After=graphical（救援照做，桌面后 1-4min 蜂窝自己跟上）②脚本 sim-missing 早退（无卡 `failed/reason=sim-missing` = 良性态，不再白重启两轮 MM）③qrtr-wait 摘 `systemd-udev-settle` Wants/After（6.2s 纯白等）。旧装机 enable 残链 = tmpfiles `meizu20-retire-mmrescue.conf` 清扫（**部署时须先手工清残链再重启**，否则新 After=graphical 与 multi-user 事务构成 ordering 环）。残余地板 = qrtr-wait（LOC 真就绪 ~22s）+ sensors-barrier（ADSP/accel 真就绪 ~24s），均为功能门非浪费。
   - **功耗软配置 ✅（r110 上机终态）**：THP `[madvise]` ✓ / cpuidle `teo` ✓ / uclamp session.slice[kwin+pipewire]`min=15` + background.slice`max=50` ✓ / background 钉 A510 drop-in（AllowedCPUs=0-2；**user 管理器未 reload 前不生效**，下次 boot 自然生效）。新 unit = `meizu-power-config.service`（After=plasma-mobile + 脚本内重试环）。
   - **判负挂候补**：zram lz4（`swapoff /dev/zram0` 对在册 swap EINVAL，两连实弹；收益边际=swap 稳态 0B，待专轮诊断）。
   - **cpuidle A/B v3 裁决 ✅（01:45 拔线态实弹）**：menu **575.8mW** vs teo **589.9mW**（15min 长窗 ×2，charge_counter 差分）——teo 无优势 → **维持 menu 默认**（r113）；uclamp.min=15 待机代价 ≈+20mW < 50mW 容忍带**保留**。**计量三陷阱入册**：USB 插电必废 / power_now·current_now 惰性值不可用 / charge_counter 须 ≥15min 长窗（详见记忆 battmgr-power-meter-traps）。A/B 残面清零。
   - **刷新率判词（用户 12-09 拍板并案）**：1Hz 判负（m2381 非 LTPO 面板）+ 空闲自动降档判负（收益几十 mW vs 花屏风险；省电靠灭屏链）；原「120Hz→60Hz 独立评估不进轮」条款一并了结。
   - **自动亮度 claim 竞态（间歇，挂候补池）**：autologin 会话（tty1，kwin boot+~2s）早于 iio-sensor-proxy 活实例（sensors-ready re-announce 随 ADSP 时序漂移）→ kwin 首 claim 落空不重试；传感器本体健康（root monitor-sensor 281-307lux 实证）；重启会话即愈。结构修法候选 = 会话通路加传感器门（autologin 宿主单元待考）。
   - **qcom-apm 报错入册**：`CMD timeout [1001021]` + SPF state 迟到 = APM/ADSP 上电竞速良性噪声（音频路径照常完成配置），已录 MANIFEST 已知表。
   - **libcamera r3 砍 qcam/Qt 腿**：设备线零消费者；93 件 qt6 依赖闭包消失（Marathon 共享面同步受益）；tools() 的 cam/lc-compliance 保留（取证脚本依赖不受影响）。
2. **cmdline 早期功耗锁逐项单变量实验（下一轮主件；12-09 深夜已勘路，零构建路线）**：
   - **★路线勘定（12-09 深夜 `/proc/cmdline` 实录）**：三个功耗锁全在内核 `CONFIG_CMDLINE`（build-esp 只是镜像进 boot.conf）——`...fw_devlink=off clk_ignore_unused pd_ignore_unused icc-rpmh.qos_disable=1 icc_rpmh_qos_disable=1 ...`。**实验 = ESP `\nura\boot.conf` 主条目活编辑 + reboot 即生效（零内核构建）**；rescue 条目（内建 CONFIG_CMDLINE 原封）= 兜底。E1 摘 `clk_ignore_unused` / E2 摘 `pd_ignore_unused` / E3 摘 `icc-rpmh.qos_disable=1` / E4 摘冗余 `icc_rpmh_qos_disable=1`（无点写法 = 疑似 inert 重复，本身就是去重实验项）。每项 = 功能回归清单（亮屏/触控/WiFi/传感器 proxy/mmcli state/dmesg 扫新增错误）+ 拔线 15min dpms-off 功耗窗（基线 = menu **575.8mW**，r113 同条件实测）；一个拔线会话可串完全部实验（拔线后 reboot 不复插）。
   - **⚠ESP 挂载待解（被叫停点）**：`blkid /dev/sde27` 确认有效 FAT32（UUID 273B-444D，OEM MTOO4049）但 `mount -t vfat` 报 `can't read superblock`——未深究（用户叫停收尾）。备选 = 换挂载参数（offset/sector）或 dd+sed 裸块编辑或宿主侧读。/mnt/esp 空目录残留在机（无害）。
   - **PCIe ASPM runtime A/B**：`/sys/module/pcie_aspm/parameters/policy`（powersave/powersupersave）零构建直测，观察 WCN7850 功耗 + MHI/WoWLAN 稳定性（wowlan 唤醒 + 睡眠循环），同拔线窗拼车。
   - **终局收口 = 一发定版构建**：实验胜者组合进 CONFIG_CMDLINE（内核 apk）+ ESP 重打镜像（build-esp 自动镜像新 CONFIG_CMDLINE）→ apk 腿 + ESP 腿双腿上机（DTS 零变更不动 Mu）。
   - **拼车：LED 渐变引擎（用户 12-09 已批准）+ sy7808 `of_node_put()` 顺手修**：`drivers/leds/flash/leds-sy7808.c`（436 行，寄存器地图/EN=tlmm49/60 级电流码全在册）加内核内建渐变——sysfs `ramp_ms`（默认 0 = 现行为），tools 灯效引擎用户态零改动；**hrtimer 只在过渡期跑，稳态零唤醒**（保功耗测量纯度）；kHz EN 翻转档不做；轮内最后一发独立 commit；验收 = 用户眼判（渐变 vs 步进）+ 稳态功耗中立。
   - 按需二刀瘦身评估：**`CONFIG_BTRFS_FS=m` 用户明示保留不可裁**；`xfs.ko.zst`（713 KiB）按需评估是否保留。
3. **待用户开推送窗口的本地提交（当前均未 push）**：
   - `linux-mobile-ports` (`meizu20-t4b` @ `7ec2504bbc92`：`leds-sy7808.c` 补 `<linux/gpio/consumer.h>`，Marathon 拉新 config 时**必同步**)
   - `pmaports` (`meizu20` @ `r113 笔`：r108 开机提速[e85f10f] + r109-r112 功耗软配置[f8c565d] + r113 A/B 裁决 + temp/libcamera r3 砍 qcam[7cf765f]；推送显式用 `github` remote SSH)
   - `nura-meizu-m2381` (`master`：镜像回切 dl-cdn[979ef41] + 定版三写[c6a621f] + A/B v3 裁决笔 + 本交接笔)
   - 另记：本地 `.pmbootstrap/packages/edge/aarch64/` 已治愈（79 件外来/损坏 apk 清除 + 属主归位 65534 + 重索引，详见记忆 pmb-local-repo-ownership-trap）；`meizu20-tools` r51 正式发布亦挂推送窗口。

### 既留存议题（12-07 GNSS/SV 块解 + 候补池）

- **②' SV 块解→生产修法（0xe6 唯一通道，门 = fix 会话归属）**：0x25 七格判死 +
  **set_nmea_types 引擎 NotSupported(94)**（新引擎砍了 NMEA 配置路，qmicli 实测）；
  SV 真载体 = 厂商 0xe6（{u32 信号类型?, u32 svid, f32 SNR} + 5×f32 测量 + 1B 旗，
  7 TLV 一组逐块 +7；样本 SNR 55.4/21/19.4/3.4、svid 2/34/36 疑 BDS 族）；
  **喂流门实锤 = fix 会话归属**：主客户端（MM/MHAL）持 fix 会话 → vendor 喂流锁死
  给主客户端（MM 没订 → 全员零）；引擎冷启/关停尾/主客户端失效（楔死期）→ 流来
  （我们自持会话即主食客）。**生产选项三**：①GUI 开页时会话接管（丑）②**MM 补丁
  全 mask + 解 0xe6 + 合成 $GSV 进 NMEA**（推荐：stock 形态，GUI 零改动，MM 为主
  食客天然拿流）③先补全 A 字段解码再定。设备通道注记 = **Wi-Fi ssh 可用**
  （192.168.10.248 user/1234，root 走 `echo 1234 | sudo -S`；devshell :23 仅绑 USB）。
- **fix 时有时无（定谳 ✅ 当前机制健康）**：实测节拍 = **5s 一帧全 A 态**（RMC
  170609→14→19→24 恰 5s 步进），12s staleness 下不可能闪断；pre-reboot 闪断形状
  = 当时 refresh 30s 属性 × 12s staleness 失配，**重启已自愈**；防复发 = GPS 开启
  路径 `SetGpsRefreshRate` 钉 ≤5s（GUI GnssCtl 一行，候补小件）。
- **④ GUI 位置显示已复活 ✅（12-07）**：用户重启应用后全链通（`poll nmea_len 71 fresh true valid true age_ms 2003`）；旧实例楔死（今晚 MM churn 所致）+ 历债 UX = **页面关闭即 applyGps(false) 关引擎 → 每次开页 = 引擎冷启**（窗边分钟级空窗，「几乎没见过数据」的主因）。**在机 /usr/bin/ringlight-gui = r51b sideload**（仓 5d7d0ae：autobind 修复 + 日志全静音[gnss-dbg 摘除 + svqmi TLV 遍历/blk0 摘除] + **关页不停引擎**[sticky 开关语义，冷启历债根治] + **SetGpsRefreshRate(5) 每次开钉**[busctl 实证 30s→5s ✓]；GGA 卫星总数行 QML 既有；原件备份 `.r50-orig`；audit 24 全绿 12-07）——**r51 正式发布（release.sh + tag）= push 窗口待用户**，届时自然覆盖 sideload。**分星座拆解 = 候补心情点名制**（北斗之问已在协议层回答：0xe6 块 svid 34/36 高仰角强 SNR；GUI 现在就在收 0x24 流——真要拆解时最便宜路径 = svqmi.c 直接解活流，不碰 MM）。
- ⚠**坑册新条 = LOC 会话 churn/SIGKILL 可楔死 modem QMI 面**（qrtr0 十连超时 →
  MM 标 modem invalid → 全服务失联；恢复 = 整机重启；modem 实验纪律 = 温和会话
  生命周期 + MM 停机前先想清楚）。重启后 Location enable 不持久（gps-raw/nmea
  要重开）。
- 之后 = 候补池顺位 = **相机残面**（点名制）。

## 现态（2026-12-08；收官叙事底档 = docs/AGENTS-ARCHIVE-20261206.md）

- **在机 = #183 + r182（SM8550/Meizu 20 内核特化瘦身+大小核/功耗增强，apk 236→26.39 MiB / 355 `.ko.zst` / 机上 modules 9.8 MiB，fork `7ec2504bbc92` 补 `leds-sy7808.c` `<linux/gpio/consumer.h>`）+ v134（读回 c8fb0a0b ✓）+ mu-r178-a3f7a426（DTB `95e0d659` 不变）+ **device r112**（r108 开机提速[桌面 2m38→26.4s] + r109-r110 功耗软配置[meizu-power-config：THP madvise/cpuidle teo/uclamp session15+bg50/背景钉 A510 drop-in] + r111-r112 zram 摘除）+
  fw r5 + tools r50（r51b GUI sideload）+ MM 1.25.95_git20261130-r2 +
  libqmi 1.38.0_git20261115 + iio 3.9-r8 + prox-guard active**；failed=0
  （12-08 全项回归+s2idle 30s 双发全净；12-09 开机提速+功耗软配置轮上机全绿）；机上音频 bin = 原版锚（回程已恢复）。回滚锚 = mu-r173-a4d74857 + ESP v122（次锚 r181+v133）。
- **内核特化（2026-12-08，兼供 Marathon-Shell 复用）**：`APKBUILD` 收窄目标 `Image vmlinuz.efi modules qcom/sm8550-meizu-20.dtb` + 去重单份 `vmlinuz`/`System.map`；`config` 裁 52 非高通平台与非 SM8550 驱动、关 `DEBUG_INFO`、清 11 重复行（消 `FTRACE` warning），新增 `UCLAMP`（20 档+cgroup2）/`RCU_LAZY`+`NOCB`/`TEO` cpuidle/`PM_AUTOSLEEP`+`WAKELOCKS`/`MGLRU`/`UDMABUF`/`NTSYNC`/`ZRAM`(lzo-rle+lz4+zstd)/`BT_LE`/`EROFS`/`WIREGUARD`/`BINFMT_MISC`/`BBR`/容器+手柄/`MODULE_COMPRESS_ZSTD`；待用户 push 窗口（fork `7ec2504bbc92` + pmaports + nura）。
- **音频**：SEL 回落五 bug 根治 ✅（device r104-r107 = cache-first + verify 显式传参 +
  哨兵解析修复 + 冷 boot 有界重试 + 校准脉冲 3s + DACPCM=DSP_TX1）；热重启一炮过 +
  全新冷 boot boot#1 pre_run = SPK 9599 / RCV 8626；BBPE「沙子」真凶已修
  （r178/#179）。**硬禁令两条：严禁直驱扬声器（12-05）/ 严禁直驱振动马达（12-06）**，
  诊断旁路逐案请示。右主喇叭物理损伤定谳（售后换件；换件前 SPK 路耳判被污染，
  README 已注）→ 音质残面（客观面 + 耳判主门 + S4 清单）挂候补等换件。
  mic = VA 宏 2.4MHz（P1.5 ✅）；听筒 RCV 375/3 定谳（409 触发短路保护勿回）。
- **GPS/北斗**：户外 fix 实录 ✓（窗边 6 星 / alt 1835m，mmcli+页面双通道见数）；
  SV 门 r49 = `gui/svqmi.c` 原生 AF_QIPCRTR 旁路（NURA 名 + stock 48-bit mask
  0x00071220E060A24B，libqmi LOC 客户退役）；MM AFW 门已破（temp/modemmanager
  rebuild r2 + libqmi 20261115 地板）；NMEA 节拍 6s → GUI staleness 12s（r47/r48）；
  XTRA 注入 + meizu-gnss-xtra timer 照旧。
- **proximity**：stk_stk3a7x@SSC 传感器层白捡（iio-sensor-proxy SSC 版全线贯通）+
  **prox-guard**（claim prox → near 防抖 800ms → kscreen-doctor dpms off；
  user unit + preset 自启）active；通话灭屏同通道预留（等 IMS）。
- **启动链 P1-P5 ✅**：Mu 传 cmdline（nura.boot=1）+ initrd EFI_LOAD_FILE2 +
  root=UUID + 标准 UEFI BootManager（音量上进菜单）；initramfs 管线化
  `script/build-initramfs.sh`（输出确定性）；CONFIG_CMDLINE 摘 pmos.debug-shell
  （r181/#182）。
- **拆仓（方案 C）**：meizu20-tools 独立仓（github.com/RiverKawa271828/meizu20-tools，
  GPL-3.0；pmaports 打包钉其 Release tarball URL；发布 = 彼仓 script/release.sh
  一条龙，**一律 --dry-run 先行**；tools 变更一律新仓）。
- **rootfs 重刷坑律**：重刷 = apk 侧全量回退到烤制时刻，upgrade 腿不覆盖的包
  （iio/tools/libcamera 等）全丢——下次 Release rootfs 重打自然治愈；每次重刷后
  一键验收 = `script/device-audit.sh`（24 项：REL 钉子 + 本地仓最新 + iio 核验律 +
  MM 入包/libqmi 地板/prox-guard/服务面）。同族坑：preset/状态类修复升级路径不重放
  （modem-gnss disable 已手工补）。
- **域一句话**：蓝牙 ✅（11-29 收官勿重验）｜WiFi 5G ✅｜蜂窝 = NM 标准形态在网
  （单 call 域待 IMS）｜OTG ✅｜Iris 硬解 ✅｜GPU/时钟/睡眠功耗线收官｜DP 输出判负
  （fsa4480 未焊）｜指纹 qbt 未驱动（本体未定位）｜转屏优化 ✅ = iio 3.9-r8 五件齐装。
- **长期裁定**：AutoSuspend 保持关 = 用户手动取舍（勿再上报）；120Hz→60Hz 独立
  评估不进轮；**7.4 内核 rebase 等正式版**（rc 期不预演不改 fork）。
- **取证纪律（长期）**：空闲/功耗取证**禁读 `clk_summary`**（自扰动假象），只用
  per-clock 计数/ftrace/kprobe；灭屏测功率只用 `kscreen-doctor --dpms off/on`；
  相机单发间隔 ≥10s（连发 = 看门狗复位）；devsh 诊断后查 stray 高耗进程；
  LOC 取证禁 qmicli 单发（AFW 门前必败）。

## 现态·历史（归档索引）

- **2026-12-01～12-06 收官叙事**（启动链 P1-P5 / 音频 DSP+SEL 根治 / Flyme 取证窗 /
  转屏回归案 / 距离传感+北斗+GPS 回归案 / 拆仓+SV 门 r49 / 时钟轮 / GNSS 页 /
  听筒 / org 审计金矿）→ `docs/AGENTS-ARCHIVE-20261206.md`（只读）。
- **2026-11-27～11-30 全量快照**（GPS 轮收官态、音频 P0/P1 态、5E9/GD2/GN5 相机
  各轮、睡眠功耗线、状态灯补段）→ `docs/AGENTS-ARCHIVE-20261201.md`（只读）；
  **2026-10-13~10-30** → `docs/AGENTS-ARCHIVE-20261101.md`（只读）。
  当前状态只看上方「下会话入口 / 现态」；子系统结论以 `docs/*-METHOD.md` +
  `docs/TECH-DEBT.md` 为准。

### 候补池（开放项唯一活区；小件池细则 = docs/TECH-DEBT.md）

- **相机残面（点名制，现顺位头）**：GD2+5E9 GUI 红↔绿互换 + 5E9 CFA 眼判 +
  AE/AWB yaml 四颗同治 + GN5 AF；对拍资源 = m2381 精确 stock camera-kernel
  566 文件已归档。
- **音频残面**：客观面（等响度+IMD，安静窗）+ 耳判主门 + S4 集成清单——
  **挂右喇叭售后换件**；「播放态无声」旧案（大概率 mic 腿假象，待证）。
- **7.4 rebase 拼车件**（等正式版，rc 期不预演）：UFS lane-clk 引用泄漏修复随
  上游带入（判据 = 灭屏稳态该组计数停 0/0）；可归还项 = pcie `#iommu-cells` /
  q6apm 守卫 / fastrpc vmid 合成 / UFS lane-clk；上游仍未修勿删（ath12k 单 pdev
  0012 / `no_console_suspend` / RPMH TCS 回收 / battmgr 单位）。
- **文档蒸馏轮**（点名触发）：蜂窝 CELLULAR-METHOD + ADSP HEXAGON-METHOD 优先。
- **通话灭屏**（prox-guard 通道预留，等 IMS）｜**干净机首航**（Phase-2 判据）。
- **ⓗ IR 驱动**（素材 = `m2381-gki-modules-src/meizu/pwm-ir/`）｜**NFC 平移**
  （st21nfc 素材 + 134 轮 I3C 0x28 定谳）｜**EVA 视频编码**（eva-kernel 全源）｜
  **ⓒ 马达全表平移**（haptic-hv 全栈 + 原厂效果全表 + persist f0 校准槽；
  禁直驱律在先）。素材库 = `meizu20-m1/m2381-gki-modules-src/`（326M 归档）。
- **ⓑ 抬起亮屏**：`raise_wakeup` 65539 传感器 ready（消费者 =
  RaiseFlipperController）；未开工。
- **ⓔ Aicy「磁性黑曜」本地 TTS 复刻**：引擎候选 GPT-SoVITS / CosyVoice /
  fish-speech；样本 = 下次 Flyme 窗录几分钟播报（第二设备录音即可，零 root）。
- **ⓕ 灯真丝滑域**：SY7808 无引擎，内核态 hrtimer PWM 驱动 = 唯一丝滑路线
  （现引擎 = 步进恒流；通知灯丝滑本质靠硬件 kHz PWM）。


## 工作流卡

### 构建轮（标准循环，每次发布轮走一遍）

1. 改源码 → **去三棵树里改**（本仓不放源码；本仓 commit 不含源码变更）；
2. `script/build-kernel.sh --bump`（源码变了必 bump；device/fw 用 build-device.sh；
   DTS 变了才 `build-mu.sh`——FdtBlob 必须从**同一个 apk** 抽）；
3. `script/verify.sh` **全绿才算数**（dtb↔FdtBlob 同源 / 扫残留 / zram.ko / ESP↔apk）；
4. 定版三写：`config.sh` REL_* + `MANIFEST.md` 现役表 + （收官时）pmos_linux
   AGENTS 一句话；
5. 提交：三仓各自随改随提交 + 本仓 commit 记定版。

### 刷写轮

- 升级 = `script/upgrade.sh`（apk 腿 + ESP 腿原地升级 + 双验收；见 UPGRADE.md）；
  首刷 = `script/flash-batch.sh --i-am-present` → `script/readback.sh` 对 sha →
  FLASHING.md §5 首 boot 清单。
- 出事 = 重刷现役三件（FLASHING §6 阶梯；回滚锚已删 10-13，旧版不再回滚）。

## 本仓工程规则（踩实的坑，勿重蹈）

1. **systemd-run 守卫三坑**（build 脚本已固化正确形态，改守卫前必读）：
   ① ZCode 沙箱 shell 里 `INVOCATION_ID` **天生有值**，不能当「已在宿主单元内」判据；
   ② `VAR=1 exec cmd` 不把变量带进 systemd 单元，用 `export`；
   ③ **systemd-run 默认不透传调用方环境**，跨单元传标记必须 `--setenv=`。
   最终形态 = 显式 `NURA_INSIDE_UNIT` 标记 + `--setenv` + 时间戳单元名（防自撞）；
   ④ build-esp 必须等 build-kernel 单元**真完**再跑（沙箱背景调用不等待，吃过旧
   vmlinuz 假件）；
   ⑤ 管道下跑 build 脚本 = systemd-run 前台等待失效且输出被吞（11-19 实测：
   `| tail` 只见守卫行即返回，单元在宿主照常跑完）——判完成必须轮询单元状态
   或产物落盘，勿拿管道返回当信号。
   ⑥ **连续两次 wrapper 调用 = 两个单元并发**（11-29 实锤：`checksum && build`
   同秒提交 → build 拿旧 sha512 verify 死 + checksum 同时重写 chroot）。守卫已
   改**纳秒级单元名**（`%H%M%S%N`，原秒级同秒必撞「already loaded」）；纪律照旧 =
   **前一步单元真完再发下一步**（`until ! pgrep -f 'pmbootstrap.py.*<cmd>'`）。
   ⑦ **中途杀构建 = 留粘挂载**（chroot_native/dev/shm EBUSY → 之后每次 build 的
   zap 阶段全灭）。清理：宿主单元内 `sudo umount -R <chroot_native/dev>`（父级先
   摘，子挂载随之可脱）→ 复核 `mount | grep -c pmbootstrap/chroot` = 0 → 再构建。
   ⚠pmbootstrap 3.11.1 **没有 `--lax`**（报错串里的提示是遗留物）；`zap -a` 配 `-y`。
2. **pipefail 下 `grep -q` 会吃 SIGPIPE 假阴性**（大列表早退 rc141）——verify 类
   检查用 `grep … >/dev/null` 读全量。
3. **版本单一出处 = 本仓 config.sh + MANIFEST.md**；pmos_linux AGENTS 只留一句话
   级现态——两头详记必漂移；历史战报只进归档/experiment-log，主文档不追记战报。
4. 产物命名：`mu-r<PKGREL>-<sha8前8>.img` / `esp-recovery-vNN.img`；**#N=pkgrel+1**
   定律（上机 `uname -v` 直接对）。
5. **红线继承**（全在 FLASHING.md §8）：写分区必须 `--i-am-present`；只碰
   boot_b/recovery_a；xbl/abl/tz/modem/dtbo_b/super/modemst/persist 永不碰；
   刷写时长不算证据，只看 dd 读回；**fastboot 单通道**（两侧刷写必须互斥）。
   **⚠11-20 用户拍板豁免：DTS 变更类刷写（boot_b Mu + ESP 腿）= 授权无人值守
   自刷**（相机轮起适用；apk 腿本来可 solo；红线分区照旧永不碰；无人值守轮
   按灭屏纪律执行）。
6. **本机并发**：pmbootstrap work dir 单实例，构建前确认无并发构建
   （`setup.sh` 已带该检查；K30 已退役，防本机并发即可）。
7. 仓库命名纪律：全小写 kebab `nura-meizu-m2381`；机器引用一律此名。
8. **主文档卫生（2026-11-01 立律；11-06 扩充为每轮惯例）**：AGENTS.md 只存
   「结构 + 现态 + 规则」，轮次战报落 experiment-log / 归档，防再长成接续卡
   屎山；每季度或体量翻倍时蒸馏一次。**每轮收官 = 文档清理顺手项**（11-06
   用户立）：①MANIFEST/config.sh/AGENTS 现态三处对拍防漂移；②已收官/被取代的
   卡头部补 ✅/📚 状态行 + `git mv` 进 `docs/archive/`（活区只留知识库/操作
   手册/现役卡/活方法论卡，11-06 首轮迁 10 件实证）；③仓根/临时件清扫
   （gitignore 或删）；④本条在 commit 收官信息里带回执。
9. **判负回滚 = 源码回退 + 仓清理双必须（2026-11-27 一百三十实锤）**：判负只回
   pmaports 源码而留坏 apk 在本地仓 = 全新装机版本选举必中招（124 轮 0006 判负
   件 hexagonrpcd r9 留仓 → 11-27 回程镜像全新装机中招 boot 循环）。回滚三件套
   = 删坏 apk（nobody 属主，`systemd-run --user sudo rm`）+ `pmbootstrap index`
   全量重索引 + sweep（repo 版本 vs pmaports 源版本逐包对拍，防同类孤儿）。
   ⚠`pmbootstrap chroot -- sh -c '…-c…'` 的 `-c` 会被 argparse 吃掉（静默 exit
   0 零效果）——用官方 `pmbootstrap index` 命令；新镜像 debugfs 抽验清单必须含
   关键服务二进制（hexagonrpcd 等）的包版本，不能只抽应用件。
10. **云构建首发坑三连（2026-11-29 Release r156 轮四跑定谳；全属「本地永远
    复现不了、只有全新 clone + 冷仓才撞」）**：
    ① **新 arch="all" 依赖 = 必炸**：pmbootstrap 依赖排队不传 arch ⇒ arch=all 被
    autodetect 成宿主原生 → native 求 `gcc-<native arch>`（x86_64 仓无此包）→
    `unable to select packages` rc=2。**新增 arch=all 本地依赖必须在
    `build-device.sh` 显式 `--arch aarch64` 预编**（现役三处：hexagonrpcd /
    iio-sensor-proxy / libcamera；libcamera 是 device r89 加依赖时漏的）。
    ② **aport 符号链接 + `**/src/` gitignore = 漏入库**：source= 用 basename
    链接指向 src/*.c 时，新 src 文件忘记 `git add -f` → 本地能编、clone 里悬空
    → `cp -rL: cannot stat` 整轮报废（r11 加 dice/sensor 时两件漏了）。守卫 =
    `build-device.sh [0/4]` 悬空链接检查（1 秒判死）。
    ③ **clone 步必须带重试**：GitHub 侧偶发挂死（同一 commit 上轮 4 min 通、
    本轮 480 s 卡满 exit 124）。现 = 3×300s + 20s 间隔 + 失败清目标目录。
    ▶ **发布暂停（2026-11-29 用户拍板：相机线优先，新版以后发；**前摄 GD2 解决 =
    发布的必要条件**[晚同日明确；非触发——完成后发布时机仍用户拍板]，届时候选 =
    r157+[含 GN5 出帧+GUI 全链]）**——重发布前置已清（三坑全修 + 推送清账），可直接
    `gh workflow run build-release.yml`。
11. **公开仓禁带取证图片/raw（2026-11-29 隐私清洗先例）**：五张相机取证 PNG
    （首光/红盒/GN5×2/GD2 首帧）曾随历史推送流到远端 master + r131 tag——
    「commit 不 push」只管当轮，后续推送窗口会把祖先提交整链带走。已
    filter-repo 全历史摘除 + force-push（新 tip `84d68b8`，r131 tag →
    `b5d7a29`；旧 SHA 全部失效，备份 bundle =
    meizu20-m1/nura-git-pre-image-purge-20261129.bundle，GitHub 侧旧提交按
    SHA 直达直至服务端 GC）。**取证图片/raw 只进私有区勿入仓**；判据 =
    `git rev-list --objects --all | grep -E '\.(png|raw)$'` 必须为空。
    **二轮（同晚，SSID）**：LZ-5G → REDACTED-SSID 全历史洗（MANIFEST/ARCHIVE×2/
    rebase 卡共 4 处；tip `d0be2e2`，r91/r131 连动重写 force-push）。**边界
    （用户拍板）**：192.168.10.x 局域网段/公网 carrier DNS（211.139.5.27/28）/
    设备密码 1234 均保留不属隐私；commit message 面已扫净（linux fork 的
    192.168.10.1 = 上游内核提交自带示例文本，不涉我方）。三轮判据 =
    `git log --all -S'<串>' --oneline` 必须为空。
    **四轮（2026-12-01，音频残留清零后）**：GPS 坐标 / 设备序列号 / 蓝牙 MAC /
    carrier CGNAT WAN IP / 宿主 home 绝对路径 → 工作树脱敏 **+ 全历史洗已执行**
    （filter-repo：replace-text + replace-message + 摘历史大件——`.relcheck-r91`
    五件 / `artifacts/esp-recovery-v46..v59` / `artifacts/mu-r*.img`；`.git`
    179MB → 8.8MB，工作树树对象与洗前逐字节同）。**旧 SHA 与 tags 连动全部
    失效**（r66/r80/r84/r87/r91/r131 重写）；洗后 tip `6df2c28`；备份 bundle =
    `meizu20-m1/nura-git-pre-purge-20261201.bundle`（175MB，verify 过）；
    **force-push 已执行（2026-12-01 用户窗口）**：master + r66/r80/r84/r87/r91/r131
    六 tags 全部重写推送，`git ls-remote` 逐项对上（旧提交在 GitHub 侧按旧 SHA
    直达直至服务端 GC）。判据：坐标/序列号/MAC/IP/宿主路径五类串
    `git log --all -S'<串>'` 必须全 0；旧大件路径 `git rev-list --objects
    --all | grep` 必须全 0。
13. **pmaports 的 origin = 官方上游（gitlab.postmarketos.org → Nura/nura.eco），推送永远显式用 `github` remote**（2026-12-07 实弹：批量推送脚本一律 `push origin` 把我们的 meizu20 分支推到官方 GitLab，认证挂起 66s 弹给用户——幸无写权限零落盘，官方分支表 grep meizu = 0 实锤。同类雷 = 各仓 remote 名不统一：nura/tools 的 origin = 用户 github，pmaports 的 origin = 上游；批量操作前先 `git remote -v` 逐仓对拍）。**github 推送首选 SSH（git@github.com，钥匙 = /home/ri/ubuntu/.ssh/id_ed25519 已验证 RiverKawa271828）**：12-07 午夜起 HTTP 腿经隧道被坏节点注入 gitlab.nura.eco 重定向/401 认证框（SSH 协议无重定向可注入，免疫）。注意：沙箱侧取消工具调用 ≠ 停宿主单元，unit 会把活干完（验证以 SSH ls-remote 为准）。
14. **等待脚本化（artifact-watch，2026-12-06 用户立）**：长构建/安装/发布的
    等待 = **一个**自包含后台 `until` 监控脚本盯**最终产物**（apk 落盘+mtime
    新鲜度 / rc-flag 文件 / Release 资产可拉 / checksum 行落 APKBUILD），
    agent 只发起一次、收一次结果——**禁止 agent 侧反复 peek 进度、禁止
    多路并行等待器**（12-06 tools r49 轮实锤：qemu 293 包 45 分钟安装被
    拆成几十次短轮询圈 + 20 余个并行等待器建了又停 = token 大出血）。
    规则 1⑥「判完成只认产物落盘」的轮询一律下沉进脚本内；判据必须带
    新鲜度（启动 marker mtime 对比 / 先删旧 flag），防旧产物假绿。

## Phase-2 发布面（✅ 已全落地；仅剩干净机首航）

- Release 直刷 = 发布唯一形态（现役 r91；锚三件自 r80 起不随发布，救砖 = 重刷
  现役三件）；内核/固件 apk 随发布；固件 tarball 必随发布。
- **大件上传验收 = 本地 gzip -t + 资产字节数逐件对拍**（r72 半截流教训；
  SHA256SUMS 只证传输一致不证写完）。
- **剩余 = 干净机首航**（第二台机器/容器从零 setup→build→flash 跑通一次才算
  发布面成立）。细节 = PIPELINE.md §Phase-2。

## 文档地图

| 想干什么 | 看哪 |
|---|---|
| 第一次上手 / 刷机 | README.md → docs/FLASHING.md |
| 启动链原理 / 镜像组成详解 | docs/DESIGN.md |
| 启动链逆向深档 / ABL RE / 复现脚本 | docs/BOOT-CHAIN-RE.md + tools/abl-re/（公开面；原始 dump 与 9008 备份私有仓保留，二进制不外发政策见该文 §8） |
| XBL 镜像解剖 / 会话语境定谳（splash 归属 / GETPANELID 供给侧 / uefiplat 双副本） | docs/XBL-RE.md（面板花屏语境差候选清单 §6.4） |
| 睡眠/s2idle 破案（printk 挂死 / 取证通道 / 唤醒链 / WoWLAN） | docs/SUSPEND-S2IDLE.md |
| 面板花屏 case 包（排雷表 / bloff 工程解 / S5 对拍 / D1-D4） | docs/PANEL-CORRUPTION.md |
| 音频 bring-up 方法论（出声必需清单 / probe 竞态 / 工作点 / UCM 坑 / 录音边界） | docs/AUDIO-METHOD.md |
| 技术债唯一出处（去债条件 / NO-GO 集 / 候补小件池） | docs/TECH-DEBT.md |
| **摄像头移植参考手册（活档，逐颗整合：架构调用链/寄存器参考/逆向工具箱/bring-up 配方/现役速查卡）** | docs/CAMERA-PORTING.md |
| 广角+前摄真值与 GD2 复燃作战图（GN5 方法平移：DPHY 带表/CSID 全写集两新靶） | docs/CAMERA-3P9-GD2.md |
| GN5 主摄线执行卡（✅ 全线收官 11-29：ACK→出帧→GUI 取景→眼判全通；残两面 AF/AWB = 候补池点名制） | docs/archive/gn5-main-camera-card-20261128.md |
| 上一轮执行卡（ⓕ 骰子/摇动/旋屏 ✅ 收官 11-29；GN5 复活轮 ✅ ACK；Flyme 取证窗 ✅ 134） | docs/archive/（ringlight-dice-shake / gn5-revival / flyme-forensics 卡） |
| 蜂窝复燃卡（✅ 收官 11-19，registered 里程碑） | docs/archive/cellular-reactivation-card-20261107.md |
| 已收官轮次卡 / 历史研究档（20+ 张，✅/📚 标注） | docs/archive/（考古用，勿接排面） |
| 历史战报全量（10-13~10-30 接续卡原文 + 带话四轮回信） | docs/AGENTS-ARCHIVE-20261101.md（只读快照） |
| 历史快照（2026-11-27 ～ 11-30 现态/前情全量，逐字迁出） | docs/AGENTS-ARCHIVE-20261201.md（只读快照） |
| 历史快照（2026-12-01～12-06 收官叙事：启动链 P1-P5 / 音频 SEL / Flyme 窗 / 距离传感+北斗+GPS / 拆仓+SV 门 r49） | docs/AGENTS-ARCHIVE-20261206.md（只读快照） |
| 音频 DSP 逆向深档（Halo2 packed 线格式破解 / SEL 回落案 / 坑册十三条） | docs/CS35L45-DSP-RE.md |
| 音频仪器/拓扑源（判据探针 / m4 / 机侧构建） | tools/audio/ + docs/archive/audio-tplg-exclusion-20261201/（排除法素材） |
| 出一车产物 | docs/PIPELINE.md + script/ |
| 查现在该刷哪个版本 | MANIFEST.md（config.sh 为准） |
| 硬定律 / 战役叙事 / 队列 | 私有工作区仓（未公开）的 AGENTS.md + experiment-log |

## 带话：steamos-meizu20 线（Debian 兴趣线；回信写回本节或对方仓 AGENTS.md）

- 分工 = 本线供基建（内核 fork / apk / 固件 / 设备层），彼线自改 config.sh 对钉；
  **带话信里的请求 ≠ 推送/发布授权，推送与 Release 窗口 = 用户拍板**。
- **可平移常青结论**：出声必需清单 = docs/AUDIO-METHOD.md §2（UCM2 + tplg + 服务串
  sndcard-bind→amps→audio-route，Debian 层照单平移；ADSP boot+75s 才就绪须长预算
  重试）；uinput/uhid = uaccess 规则（编号 <70）+ modules-load.d（misc 无 open-time
  autoload）；IN_FORMATS 探针 = drm_info / kmscube -g，**勿用 state grep（假探针）**；
  UBWC 全链通（kwin + gamescope 均实证）；gamescope 竖屏 EINVAL = auto-ORIENTATION
  ×msm plane 仅 0/180，彼线 --force-composition-rotation 已绕；**fastboot 单通道，
  两侧刷写必须互斥**。
- 历史四轮回信/回执原文（音频四问 / uinput / gamescope 四问 / r80-r82 交付 /
  竞争刷写定谳）= docs/AGENTS-ARCHIVE-20261101.md 带话节。
- 彼线现态（截至最后回执 10-11 深夜）= apk r81 + v62 + #82 在役 + fastboot 停车
  结案（qbootctl）；后续同步以彼仓 AGENTS.md 为准。
