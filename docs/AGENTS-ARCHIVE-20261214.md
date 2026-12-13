# AGENTS 归档档（2026-12-14 蒸馏轮迁出；只读）

> 出处：nura 主档蒸馏轮（用户 12-14 令「精简整理各仓的文档，让 GPT 拿到最新信息，也省点 token」）。
> 性质：**逐字快照，移动归档，非删除**——§A = 蒸馏前 `AGENTS.md` 全文（含 12-14 接手回执与候补安排表）；
> §B = 同时从 `MANIFEST.md` 迁出的「工作态·历史」长块与 r88–r95 / r91 rebase / r81 / r84 / r131 发布面 / 回滚锚各段。
> 内容以迁出时点为准（版本号/在机形态已被 12-14 现态取代处，考古注意时效）。
> ⚠隐私脱敏一处：§A 规则 13 的宿主 SSH key 绝对路径已按规则 11 改写为 `~/.ssh/id_ed25519`（其余逐字）。
> **现状永远看主档 `AGENTS.md` + `config.sh` + `MANIFEST.md`；本档只供考古与禁重复实验取证。**
> 更早归档：AGENTS-ARCHIVE-20261206 → 20261201 → 20261101；战役级叙事 = pmos_linux `docs/meizu20/experiment-log.md`。

## §A 蒸馏前 AGENTS.md 全文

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
                 + dev-ssh-proxy.py（早启动期 ssh 转发：devshell :23 未监听时用）
                 + abl-re/（启动链逆向复现脚本；配套 docs/BOOT-CHAIN-RE.md）
                 + audio/（mic-probe.sh 判据探针 + dual-mono-verify.sh[r115 复测]
                   + mic-level-probe.sh[麦增益语音三档] + meizu20.m4 生产拓扑 +
                   tplg-build.sh 机侧构建 + MEIZU20-tplg-r98.bin）
docs/FLASHING.md 刷机教程（每步带验证点）——动手前必读
docs/PIPELINE.md 构建管线 + Phase-2 发布清单
MANIFEST.md      现役产物表 + 已知非回归失败（首 boot 看到别慌的三件）
artifacts/       本仓自产产物：mu 裸镜像 + esp .img.gz（100MiB 裸镜像不入 git）
docs/*-card-*.md 各轮执行卡（活区现役 = printk-regression-2min-card.md[7.4 轮复用
方法论]；其余已收官卡 ✅ 归档 docs/archive/；GN5 出帧调研无卡——随下轮立项再立）
```

## ▶ 下会话入口（2026-12-12 更新：⓪**听筒限幅定因 / 录音增益待用户**（r115 复测通过、r116 哨兵修复）进行中[12-12 晚第二次交接]，①开机提速+功耗软配置 ✅，②cmdline 早期功耗锁+ASPM+SY7808 ✅，③r184 发布轮 ✅：**r184 已公网发布上线**[PIN_RELEASE_BASE = r184]）

> ★**接手包（2026-12-12 交接快照）= docs/handoff-gpt-20261212.md**：待办全量按 P0（下轮只做听筒 + 录音两件）/ P1 顺手 / P2 发布面前置 / P3 候补 / P4 长期挂起分级，附用户工作纪律（记忆库外的 agent 读不到记忆，随包带走）；首轮收官时归档。

> **2026-12-14 接手回执**：用户已把手机刷回 Marathon，报告开机 32 秒。Marathon 真机日志确认设置向导中有五次由锁屏 10 秒计时器触发的熄屏，修复在 Marathon Shell `7ec8436eb`，纳入本地候选 r603。Nura 下次构建使用 pmbootstrap 3.13.0（`50ced16`），共享工作目录已迁移到版本 9，原交叉编译补丁保留。魅族包源 `8f8bb4c`、设备包 r116、机型工具 r51 和内核 r184 已对齐；本地仓隔离了无对应源码的 ModemManager r3，重建索引后主包只剩 r2。审计只要求当前 init 对应的 iio 子包及 udev。Nura 官方包树已抓取至 `4f98e6c`，与魅族分支的全树合并有 210 个冲突路径，现行构建继续用魅族分支。听筒和录音仍按下方的测试条件推进。

> **下轮顺序**。手机留在 Marathon `26121102`。先把 r115/r116 已验证的双单声道和听筒保护链工作点同步到 Marathon，核对 WoWLAN，并与 Marathon 新版合成一次候选构建。用户刷机后采两路麦克风样本、复听听筒。全新镜像的 RTC/电源键唤醒、Nura 应用层录音和整机审计等 Nura 回装再验。此前 Marathon 云端候选已取消。逐项验收后从活跃待办撤下，保留版本和结果。

0. **◐ 进行中（执行卡 = docs/audio-boot-r115-card-20261212.md；Nura 实机步骤见 §6）**：
   - **r115 音频面在 Nura 复测通过**：Mic 双单声道（单声道流下混损失 −6.5 dB → ≈0）、Earpiece verb 落点 375/3、全新开机 36 s（`/usr/lib` 单元首次真实生效）。给 Marathon 的回执可发（卡 §7）。
   - **用户仍报「听筒声音小 / 录音声音小」**（本轮主目标，未解决）：
     - 听筒定因 = 现行路径（SPK 模式 + 升压 + 保护 DSP rcv-music 调音）被限幅器封顶（耳判 + 麦录电平不随档位走）；够响须照原厂通话形态改（`Amplifier Mode=RCV` + `DACPCM=ASP_RX1` 直通 + 0 dB）——**绕过保护 DSP，属「严禁直驱」范围，待用户逐案点头**；若获准，route.sh 的 DACPCM 哨兵须在 RCV 模式下跳过 RCV。
     - 录音：原厂硬件 DEC 增益 0 dB、靠 ADSP 软件补，我们没有这层（现役 +6 dB 未调）；**增益待用户约 20 秒语音实测**（`tools/audio/mic-takes.sh`）。
     - **PA 的 Mic1 源在全新装机上处于静音（非用户所为，来源未证实）** ⇒ 应用层录音全零；已手动解除（用户级，重刷即失），复发则抓触发者。
   - **旁支 r116 ✅**：`meizu-audio-route.sh` CAL 哨兵假阳性（r104 起期望串格式错 → 开机后前 ~10 分钟内放音即把 SPK 保护 DSP 拆 3 秒重启）修复并装机验证；pmaports 已 commit 未 push（用户 12-12 确认保留）。
   - 判负/候补：两颗麦不能同采（槽位固定 DEC0/DEC1）；sensors-ready 的 `sleep 20` 白等（17 s 就绪，可省 ~10 s 开机，未改）；s2idle 唤醒失败一例仍挂（用户已关自动挂睡，见卡 §4）。
1. **✅ 已收官（2026-12-09 凌晨，device r108-r113 + libcamera r3 上机全绿）**：
   - **开机提速 ✅**：桌面 **2m38.3s → 26.4s**（graphical.target）；`cell-mm-rescue` 后台化 + sim-missing 早退 + qrtr-wait 摘 `systemd-udev-settle`。
   - **功耗软配置 + cpuidle A/B v3 ✅（r113 终态）**：THP `[madvise]` / uclamp session`min=15`+bg`max=50` / background 钉 A510 drop-in；A/B v3 拔线 15min 窗 menu **575.8mW** 胜 teo **589.9mW** → 维持 menu；zram lz4 判负挂候补（swapoff EINVAL）；刷新率 1Hz/空闲降档并案判负；libcamera r3 砍 qcam/Qt 腿（93 件 qt6 依赖闭包清零）。自动亮度 claim 竞态挂候补；qcom-apm 良性噪声入 MANIFEST。
2. **✅ 已收官（2026-12-09，linux r184 / #185 + ESP v136，fork tip `198938488d30`，DTB `95e0d659` 不变免重编 Mu）**：
   - **ESP 4K UFS 挂载破案**：`mount -t vfat /dev/sde27` 报 `logical sector size too small`（4K UFS LUN 拒直挂 512B FAT32）→ **`losetup -b 512` 建 512B loop** 活编辑 `\nura\boot.conf` 一炮打通（详见记忆 esp-recovery-4k-ufs-loop512）。
   - **cmdline 早期功耗锁逐项全摘 ✅**：静态源码实锤 `icc-rpmh.qos_disable=1` 与 `icc_rpmh_qos_disable=1` 全树零引用（inert）→ 风险升序 E3+E4 → E2(`pd_ignore_unused`) → E1(`clk_ignore_unused`) 逐项 reboot 回归全绿（含 s2idle 30s RTC1 准点唤醒/WiFi 自愈/背光回位）。
   - **拔线零触点功耗窗定谳 ✅**：三锁全摘后灭屏待机 **575.8mW (33mAh) → 501.5mW (29.00mAh/900s，−74.3mW / −12.9%)**；PCIe ASPM `powersupersave` 实测 **501.1mW (29.00mAh)** 与 `default`（WCN7850 link 六格 L0s/L1/L1.1/L1.2 已全开）零增量差，维持 `default`。**计量第 4 陷阱实锤**：宿主 10s 周期 SSH 轮询注水 +107mW（608.2mW/35mAh），功耗窗须设备侧 `systemd-run` 自治 + 宿主全程静默单次收数（已补入 battmgr-power-meter-traps）。
   - **SY7808 双拼车 ✅**：①`fd58d6a5d2d1` 修 probe `device_for_each_child_node` 二次 put 致每 boot `OF: ERROR of_node_put` underflow（实测清零，0.93s 后 `dmesg --level=err` 空）②`399afd077d13`+`198938488d30` 加 `/sys/class/leds/white:flash_{1,2}/ramp_ms`（默认 0=原行为，上限 10000ms，**3× 三通道微步细分 + 对称伽马 $u^2$ 曲线** + 寄存器差量缓存，hrtimer 仅过渡期跑、稳态亮/灭 `/proc/timer_list` 实测归 0，`devm` LIFO 清理兼容 `meizu20-tools` `rmmod/modprobe`）；双腿上机 `#185` + `recovery_a` 读回 `22ebd474` 命中 + 用户 `0ms/1200ms/500ms` 眼判通过。
   - 留存可选评估：**`CONFIG_BTRFS_FS=m` 用户明示保留不可裁**；`xfs.ko.zst`（713 KiB）未动，按需后续评估。
3. **✅ r184 发布轮收官（2026-12-09/10；CI run `48343888300` 六跑通关，r184 已公网发布上线）**：
   - 通关之路 = 连修五层环境/打包雷（详见规则 10④⑤ + ①四处预编 + workflow 注记）：①pmbootstrap work_version 8→9 ②官方域名 postmarketos.org→nura.eco（workflow + setup.sh + 本地 pmaports 补 `nura` remote）③modemmanager r2 补预编（arch=all 第 4 件）④Mu 补丁 CRLF 被 text=auto 吃掉（`*.patch -text` + renormalize + `--ignore-whitespace`）⑤staging 步 `$UP` 未定义（r156 化石，升级包目录从未实跑过）。
   - 推送清账 ✅：tools tag `v0.2.0-r51` + pmaports `2a7b2db`（tools r51 bump）+ nura 修复链 `ad2e15d…501db0a`。
   - **tools r51 正式发布 ✅**：release.sh 一条龙 v0.2.0-r51（tarball `a607abbe` 与 pmaports 钉对拍全等；checksum 步轮询竞态无害，end-state 已验证）。
   - **fw 种子草稿通道 ✅ 已闭环 + 理由修正**：`seed-fw-r5` 草稿用毕已删；⚠事后实锤 **97d7b489(sha256) 与 APKBUILD 507b6119(sha512) = 同一文件双算法哈希**——r131 资产本就满足 sha512（tarball 自 r131 未重打，r5 的 spk/rcv txt 是独立 source 件），种子实为冗余（无害，通道验证价值）；当时只对了哈希前缀未拉真件对拍 = 教训入册。
   - **r184 已公网发布 ✅（2026-12-10 用户拍板，GD2 门一并明示放行）**：8 件资产（mu cc32bfb8 + ESP v136 + linux r184 apk + 双 UI rootfs plasma `3bdef7de`/phosh `bb202cd3` + fw tarball + upgrade-r184.zip + SHA256SUMS）；tag r184→`501db0a`；PIN_RELEASE_BASE 已切 r184；MAIFEST/镜像回切 dl-cdn 注记同轮更新。
   - 候补的顺序和开工条件见下方「候补安排」。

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
- **④ GUI 位置显示已复活 ✅（12-07）**：用户重启应用后全链通（`poll nmea_len 71 fresh true valid true age_ms 2003`）；旧实例楔死（今晚 MM churn 所致）+ 历债 UX = **页面关闭即 applyGps(false) 关引擎 → 每次开页 = 引擎冷启**（窗边分钟级空窗，「几乎没见过数据」的主因）。**在机 /usr/bin/ringlight-gui = r51b sideload**（仓 5d7d0ae：autobind 修复 + 日志全静音[gnss-dbg 摘除 + svqmi TLV 遍历/blk0 摘除] + **关页不停引擎**[sticky 开关语义，冷启历债根治] + **SetGpsRefreshRate(5) 每次开钉**[busctl 实证 30s→5s ✓]；GGA 卫星总数行 QML 既有；原件备份 `.r50-orig`；audit 24 全绿 12-07）——**r51 正式发布 ✅（12-09 release.sh 一条龙 v0.2.0-r51 + pmaports bump r51）**，在机 r51b sideload 由下轮 apk 腿自然覆盖。**分星座拆解 = 候补心情点名制**（北斗之问已在协议层回答：0xe6 块 svid 34/36 高仰角强 SNR；GUI 现在就在收 0x24 流——真要拆解时最便宜路径 = svqmi.c 直接解活流，不碰 MM）。
- ⚠**坑册新条 = LOC 会话 churn/SIGKILL 可楔死 modem QMI 面**（qrtr0 十连超时 →
  MM 标 modem invalid → 全服务失联；恢复 = 整机重启；modem 实验纪律 = 温和会话
  生命周期 + MM 停机前先想清楚）。重启后 Location enable 不持久（gps-raw/nmea
  要重开）。
- GNSS 下一轮的开工条件见下方「候补安排」。

## 现态（Nura 最后一次装机为 2026-12-12；收官叙事底档 = docs/AGENTS-ARCHIVE-20261206.md）

- **在机 = #185 + r184（cmdline 摘四项早期功耗锁[拔线灭屏待机 575.8→501.5mW，−74.3mW] + `leds-sy7808.c` 修 `of_node_put()` underflow + sysfs `ramp_ms` 3×微步/伽马 $u^2$ 渐变引擎[稳态 0 唤醒]，fork tip `198938488d30`；继承 r182 SM8550 特化瘦身 26.4 MiB / 355 `.ko.zst`）+ v136（读回 22ebd474 ✓）+ mu-r178-a3f7a426（DTB `95e0d659` 不变）+ **device r116（12-12 装机 = r115 + route.sh 哨兵假阳性修复[卡 §8.6]；12-12 三件重刷：rootfs = r184 全新 plasma 件 `3bdef7de`，读回 boot_b `a3f7a426`[按镜像字节数读前段]/recovery_a `22ebd474` ✓；r115 = 听筒 verb 375/3 + Mic 双单声道 + wowlan 摘 wlan0 依赖[开机 102→36.6s]，r115 音频面 Nura 侧复测 ✅[卡 §8.1]）**（前情 r113 = r108 开机提速 + r109-r113 功耗软配置[THP madvise/menu cpuidle/uclamp session15+bg50/背景钉 A510 drop-in]）+
  fw r5 + tools r50（r51b GUI sideload）+ MM 1.25.95_git20261130-r2 +
  libqmi 1.38.0_git20261115 + iio 3.9-r8 + prox-guard active**；failed=0
  （12-09 cmdline 功耗锁+SY7808 渐变轮上机全绿）；机上音频 bin = 原版锚（回程已恢复）。回滚锚 = mu-r173-a4d74857 + ESP v122（次锚 r182+v134）。
- **内核特化（2026-12-08/09，兼供 Marathon-Shell 复用）**：`APKBUILD` 收窄目标 `Image vmlinuz.efi modules qcom/sm8550-meizu-20.dtb` + 去重单份 `vmlinuz`/`System.map`；`config` 裁 52 非高通平台与非 SM8550 驱动、关 `DEBUG_INFO`、清 11 重复行、摘四项早期功耗锁，新增 `UCLAMP`（20 档+cgroup2）/`RCU_LAZY`+`NOCB`/`TEO` cpuidle/`PM_AUTOSLEEP`+`WAKELOCKS`/`MGLRU`/`UDMABUF`/`NTSYNC`/`ZRAM`(lzo-rle+lz4+zstd)/`BT_LE`/`EROFS`/`WIREGUARD`/`BINFMT_MISC`/`BBR`/容器+手柄/`MODULE_COMPRESS_ZSTD`；fork `198938488d30` + pmaports `b88bf72` 已随 12-09 发布窗推送（12-12 `git ls-remote` 复核同步；本地远程跟踪引用陈旧，判推送状态勿信 `git status` 的 ahead 计数）。
- **音频**：SEL 回落五 bug 根治 ✅（device r104-r107 = cache-first + verify 显式传参 +
  哨兵解析修复 + 冷 boot 有界重试 + 校准脉冲 3s + DACPCM=DSP_TX1）；热重启一炮过 +
  全新冷 boot boot#1 pre_run = SPK 9599 / RCV 8626；BBPE「沙子」真凶已修
  （r178/#179）。**硬禁令两条：严禁直驱扬声器（12-05）/ 严禁直驱振动马达（12-06）**，
  诊断旁路逐案请示。右主喇叭物理损伤定谳（售后换件；换件前 SPK 路耳判被污染，
  README 已注）→ 音质残面（客观面 + 耳判主门 + S4 清单）挂候补等换件。
  mic = VA 宏 2.4MHz（P1.5 ✅）；听筒 RCV 375/3 定谳（409 触发短路保护勿回）。**⚠12-12 晚：听筒经保护 DSP 被限幅封顶（用户仍报小声），原厂通话用 RCV 模式直通——改法待用户点头（卡 §8.3）；DEC 增益未调（卡 §8.4）。**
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
  per-clock 计数/ftrace/kprobe；灭屏测功率只用 `kscreen-doctor --dpms off/on`
  （须 `env -u DISPLAY`），**拔线长窗期间宿主严禁轮询 SSH**（10s 轮询注水 +107mW，
  须设备侧 `systemd-run` 自治 + 宿主全静默单次收数）；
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

#### 候补安排（2026-12-14）

当前轮优先验 Marathon 新候选、收 Nura 两项音频，以及复验全新装机挂睡唤醒。
下表给出后续设备窗口的顺序。可在宿主独立完成的工作穿插安排。

| 顺序 | 项目和开工条件 | 验收 |
| --- | --- | --- |
| 1 | **干净机首航**。下次 Nura 构建用第二套宿主环境，从公开源码和资产开始。先完成宿主构建，刷机与既定 Nura 设备窗口合并。 | 有完整的 setup → build → flash 记录，全新镜像进入桌面并跑完真机审计。 |
| 2 | **相机**。等用户在机旁。先用同一色卡和固定照明确认前摄 GD2 与后置景深 5E9 的通道顺序，再单独做四颗模组的 AE/AWB 和 GN5 对焦。若同一轮遇到 libcamera 冷启首开 EBUSY，单独保留首次失败日志。 | 两颗模组在 GUI 与原始帧上的颜色通道一致；AE/AWB 在固定场景有前后对照；GN5 能重复完成近远对焦。 |
| 3 | **屏灭功耗对照**。等两边都有通过基本验收的镜像及换系统窗口。对照相同无线、供电、温度和挂睡设置，由设备落盘，宿主静默。 | 拿到可复测的 Marathon/Nura 同条件功耗数据，并分别记录屏灭空闲和实际挂睡。 |
| 4 | **GNSS 分星座卫星列表**。等可户外定位的设备窗口，先跑现有定位基线，再从 ModemManager 持有的会话验证 `0xe6` 和 `$GSV`。 | 分星座列表与解码数据对应，定位更新、关开页面和重连均通过。 |
| 5 | **灯效与文档**。在宿主独立准备，灯效随下一次机型工具升级验证。文档先整理蜂窝和 ADSP。 | `alternate` 的 CPU 占用下降且节拍稳定，`flow` 过渡连续。两份方法文档列明已验证配方和取证入口。 |
| 外部条件 | **音质残面**等右主喇叭换件；**传感器就绪等待**等独立开机优化轮；**7.4 rebase** 等正式版；**mkinitfs 3.x** 随升级单独闭合 PAS 兼容；**通话灭屏**等 IMS。 | 音质用安静环境和耳判复核。启动相关变更需全新镜像冷启动验证。 |
| 按问题复现 | **其余技术债**见技术债表 §四。iw 判读配合审计修订；睡中拔线复位配合电源轮单测；`temp.json` 等大输入缓冲支持；首次刷机后通道消失保留现场证据。 | 每项有对应复现、单独修复及回归结果。 |
| 独立立项 | **新驱动和体验项**继续留在素材池。按设备窗口逐项安排 IR、NFC、EVA、马达、抬起亮屏、指纹和 TTS。 | 开工时为所选单项补基线、验证步骤和回退方式。 |

- **功耗方案对标 Marathon（用户 12-12 提点，未立项）**：Marathon 用 doze + 功耗控制，用户称明显比我们省电——**未取证、未量测**。
  立项时的第一步 = 同条件 A/B（屏灭空闲窗，设备侧 `systemd-run` 自治计量，宿主全静默）；我们自己关掉自动挂睡后的屏灭空闲功耗**也还没有数**。
- **相机残面**：GD2+5E9 GUI 红↔绿互换 + 5E9 CFA 眼判 +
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
- **ⓕ 灯真丝滑域**：SY7808 内核纯恒流渐变引擎（sysfs `ramp_ms`，3×三通道微步+对称伽马
  $u^2$，稳态 0 唤醒）已于 r184 收官；`meizu20-tools` 呼吸灯 `breath` v14（6×微步）/
  `breath2` v2（3×微步）同步升级上机（`f870fba`）；其余灯效升级待办（`flow` 帧间微步
  滑行插值 + `alternate` 撤 `sleep_spin`）见 `docs/TECH-DEBT.md` #15；kHz EN 翻转 PWM 档不做。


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
   定律（上机 `uname -v` 直接对）。**读回同层**（12-12 实锤）：`boot_b` 分区
   96 MiB 而 Mu 镜像 ~1.1 MB，整分区 sha 永远对不上 → `readback.sh` 必须传
   第三参（镜像字节数）按前段读；设备包 apk 文件名不带 `-aarch64` 后缀。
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
    `build-device.sh` 显式 `--arch aarch64` 预编**（现役四处：hexagonrpcd /
    iio-sensor-proxy / libcamera / modemmanager；libcamera 是 device r89 加
    依赖时漏的，modemmanager r2 是 12-07 AFW 轮加依赖时漏的[12-09 run
    48305564348 三连实锤，同族第 4 例]）。
    ② **aport 符号链接 + `**/src/` gitignore = 漏入库**：source= 用 basename
    链接指向 src/*.c 时，新 src 文件忘记 `git add -f` → 本地能编、clone 里悬空
    → `cp -rL: cannot stat` 整轮报废（r11 加 dice/sensor 时两件漏了）。守卫 =
    `build-device.sh [0/4]` 悬空链接检查（1 秒判死）。
    ③ **clone 步必须带重试**：GitHub 侧偶发挂死（同一 commit 上轮 4 min 通、
    本轮 480 s 卡满 exit 124）。现 = 3×300s + 20s 间隔 + 失败清目标目录。
    ④ **pmbootstrap 上游「改名」双漂移**（2026-12-09 run 48302667634 +
    48304114659 两连实锤）：CI 拉最新 master 撞两件——(a) 3.13.0 要
    work_version 9（旧 seed=8）→ 交互问句 EOFError；修 = seed 数字跟随 CI
    警告目标值。(b) 3.13.0 按新官方域 gitlab.nura.eco/nura/pmaports.git 解析
    pmaports remote 名，旧域 postmarketos.org 匹配不上 → RuntimeError；修 =
    workflow pmos remote 与 pmbootstrap clone URL 全换新域（两 URL 实测在线）
    + 本地 pmaports 补 `nura` remote（新域）供未来本机升级免疫。凡官方改名
    升级，先想到 work_version + remote URL 清单双漂移。
    ⑤ **补丁文件 CRLF 被文本规范化吃掉**（2026-12-09 run 48320962896 实锤）：
    `.gitattributes` 的 `text=auto` 把 Mu_Basecore 构建期补丁 blob 规范成 LF，
    EDK2 CRLF 源上下文失配 → 冷 checkout `git apply` 双败；本地 worktree 陈旧
    CRLF 字节掩护正打路径（假绿）。修 = `*.patch -text` + 补丁原始字节重入库
    （须 `git add --renormalize`）+ 补丁循环 `--ignore-whitespace` 兜底 + 败时
    显形 git 态。判 CI 类问题一律 pristine worktree + 索引 blob 模拟，勿信
    本地文件字节。
    ▶ **发布窗（2026-12-09 用户拍板开启）：r184 云构建进行中**（tools r51 正式发
    + pmaports bump `2a7b2db` + fw r5 种子草稿通道 `seed-fw-r5`[CI 成功后删]；
    产出 = DRAFT r184，公网发布 = 用户拍板）。⚠11-29 旧门「前摄 GD2 解决 =
    发布必要条件」仍开放未决——公网发布前与用户对齐；GD2 残面在候补池。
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
13. **pmaports 的 origin = 官方上游（gitlab.postmarketos.org → Nura/nura.eco），推送永远显式用 `github` remote**（2026-12-07 实弹：批量推送脚本一律 `push origin` 把我们的 meizu20 分支推到官方 GitLab，认证挂起 66s 弹给用户——幸无写权限零落盘，官方分支表 grep meizu = 0 实锤。同类雷 = 各仓 remote 名不统一：nura/tools 的 origin = 用户 github，pmaports 的 origin = 上游；批量操作前先 `git remote -v` 逐仓对拍）。**github 推送首选 SSH（git@github.com，钥匙 = ~/.ssh/id_ed25519（宿主侧，路径脱敏） 已验证 RiverKawa271828）**：12-07 午夜起 HTTP 腿经隧道被坏节点注入 gitlab.nura.eco 重定向/401 认证框（SSH 协议无重定向可注入，免疫）。注意：沙箱侧取消工具调用 ≠ 停宿主单元，unit 会把活干完（验证以 SSH ls-remote 为准）。
14. **等待脚本化（artifact-watch，2026-12-06 用户立）**：长构建/安装/发布的
    等待 = **一个**自包含后台 `until` 监控脚本盯**最终产物**（apk 落盘+mtime
    新鲜度 / rc-flag 文件 / Release 资产可拉 / checksum 行落 APKBUILD），
    agent 只发起一次、收一次结果——**禁止 agent 侧反复 peek 进度、禁止
    多路并行等待器**（12-06 tools r49 轮实锤：qemu 293 包 45 分钟安装被
    拆成几十次短轮询圈 + 20 余个并行等待器建了又停 = token 大出血）。
    规则 1⑥「判完成只认产物落盘」的轮询一律下沉进脚本内；判据必须带
    新鲜度（启动 marker mtime 对比 / 先删旧 flag），防旧产物假绿。
15. **临时 systemd 单元禁 `After=` 桌面侧（2026-12-12 自伤入册）**：挂进 multi-user 的实验/
    探针单元若 `After=plasma-mobile.service`（或任何排在 meizu 单元之后的服务）即成
    ordering cycle，systemd 破环方式 = **删掉 plasma-mobile 的启动任务** → 无桌面无 PA →
    route 音频校准 6 连败 `DSP PATH FAILED`。要「等 PA」就在脚本里轮询 `pactl info`；
    让功放保持唤醒这类辅助动作用 devsh 发起的 `setsid` 普通后台进程。重启前
    `journalctl -b | grep "ordering cycle"`；测量结果突然变坏先查自己刚挂的探针。
16. **`alsaucm set _disdev` 在独立进程里是静默空操作**（不认 PulseAudio 启用的设备，
    2026-12-12 实锤）：关完 `SPK AMP Enable Switch` 仍 on，「只测听筒」变成扬声器+听筒
    一起响。隔离一路只能显式 `amixer cset` 该功放的 AMP 开关并回读确认。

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
| **进行中执行卡（听筒限幅定因 / 录音增益待定 / r116 哨兵修复；2026-12-12 晚第二次交接，下轮入口 = §6）** | docs/audio-boot-r115-card-20261212.md |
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

## 带话：Marathon-Shell 线（同机不同发行版；共用内核 fork + pmaports 设备包）

- **分工**：他们**拷贝**我们的设备包文件（`HiFi.conf` / 各 unit）进自己的
  `device-meizu-meizu20-marathon`，不依赖我们的 apk ⇒ 我们改了共用件 = 他们同步。
  音频两项的回执要点 = docs/audio-boot-r115-card-20261212.md §7（**待 Nura 侧复测
  通过后再发**）。
- **内核**：他们未改源码/config（config 与我们逐字节同；源码 = 我们 fork 的 Release
  tarball），只是用同一输入重编过。
- **网卡名**：全新装机上两边都是 `wlp1s0`（udev 默认命名）；`wlan0` 只在旧开发机上
  存在过——他们的单元注释「Nura 用 wlan0」已过时。
- **他们踩过、我们迟早会踩**：mkinitfs 3.x 起 rootfs 带 `no-firmware.conf` 黑名单
  `qcom_q6v5_pas`（见 docs/TECH-DEBT.md）。
- 带话请求 ≠ 推送/发布授权（同下条 steamos 线律）。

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


----

## §B 同时自 MANIFEST.md 迁出的历史块（逐字）

## 工作态·历史（2026-12-06 深夜补段 **拆仓 ✅（meizu20-tools 独立仓 + Release tarball URL 钉打包 + release.sh 一条龙）+ GPS SV 门 r49 ✅（gui/svqmi.c 原生旁路 NURA+48-bit mask；Release v0.2.0-r49 已发、apk 落仓 ef7e3eb4、在机仍 r48；协议机验证+部署=下会话入口）** ｜ 午后 **距离传感主件 ✅（传感器层白捡 + prox-guard 口袋守护上机）+ 北斗星座分解拼车 ✅（QMI LOC SV info 直连）+ GPS 回归案 ✅（AFW 门破）**：①**盘点判词 = proximity 传感器层早已全线贯通**（stk_stk3a7x IR prox+ALS combo 走 ADSP SSC → hexagonrpcd sensorspd → iio-sensor-proxy 3.9 SSC 版 → D-Bus；ssccli FAR + monitor-sensor near:0 + ALS 145 lux 四连实证；12-05 Flyme 窗翻案坐实——11-29「prox 缺席」只对内核 IIO ToF 成立，ToF 平移方向作废）→ 缺件只在消费面 = **prox-guard**（plasma 无 prox 消费者；新 C 守护 claim proximity → near 防抖 800ms → kscreen-doctor dpms off；user unit + user-preset 自启；通话灭屏 = 同通道预留等 IMS）②**北斗拼车** = GnssCtl 直连 QMI LOC（libqrtr-glib + libqmi-glib，AFW 门配方 REG_EVENTS[MHAL/AFW TLV]→MSB→START → `gnss-sv-info` 指示 0x25 分星座计数，QmiLocSystem GPS=1/GALILEO=2/SBAS=3/COMPASS=4/GLONASS=5；双 session 并存 = stock 形态，引擎主权仍归 MM GPS 开关）→ GnssPage Constellations 行活数据 ③**GPS 回归案（用户报障）= rootfs 重刷 apk 回退族第二例**：在役 MM = rootfs 烤制 edge 快照（无 AFW 补丁）+ libqmi 回退 20261005（缺 set_client_string_id）→ enable GPS 恒 QMI(46)——修 = temp/modemmanager rebuild r2（+ libqmi>1.38.0_git20261114 版本地板 depends）+ libqmi 20261115 补装 + MM 重启 → **AFW 门破**（`successfully setup location gathering`，无 46）；**device-audit.sh 补三查**（modemmanager 入包清单 / libqmi 地板 ≥20261115 / prox-guard user unit active）④新坑入册 = **libqmi-dev 的 .pc 名是 `qmi-glib`、libqrtr-glib-dev 是 `qrtr-glib`**（pkg-config 写库名 = 整段 flags 空 → libssc 头都找不到）+ **arch=all 包 pmbootstrap 默认编宿主原生**（MM 首跑编成 x86_64，规则 10 的 --arch aarch64 本地翻版）+ 环境变量前缀命令在 devsh 通道空回（用 runuser 形态）。上机 = apk 腿五件（tools r45 + libqmi 20261115 + MM r2 四件套）+ prox-guard active（claimed + Near=0 基线）+ GUI 二进制 ldd/offscreen 自检全过 + **device-audit 24 项全绿**。残面 = 用户窗眼判（prox near 物理遮盖 + 北斗数与 stock 对拍 + GNSS 页 SV 行）+ 通话灭屏接线（等 IMS）。在机 = **#182 + r181 + ESP v133 + mu-r178 不动 + device r107 + fw r5 + tools r45 + MM 1.25.95_git20261130-r2 + libqmi 20261115 + iio 3.9-r8**。详录 = experiment-log（一百四十六）；执行卡 = docs/proximity-beidou-card-20261206.md。）**

## 工作态·历史（2026-12-06 深夜 **启动链 P5 残面 ✅ 全收官（启动链战役 P1-P5 完结）**：①内核 config 清理 r181 上机 #182（CONFIG_CMDLINE 摘 `pmos.debug-shell`[有 initramfs 时停 debug shell 不挂根的 fallback 隐患] + APKBUILD/设备包注释纠偏[12-05 起 Mu 传 cmdline+initrd，CONFIG_CMDLINE = rescue 条目 fallback；「CMDLINE_FORCE carries root」漂移销案]；纯 config 轮 fork tip 75dfc65739a7 不动，ccache 7m51s）②initramfs 构建管线化（新 `script/build-initramfs.sh`：rootfs chroot `apk add -u` 当轮内核 + 手动 mkinitfs 兜底 → `artifacts/initramfs.img`；★mkinitfs 输出确定性 = 管线产物与在机触发器产物**逐字节同**[793efde8 双侧互证]；chroot 内 apk 触发器不 fire = 手动兜底常态；**新坑 = `apk add` 不带 `-u` 对已装包不升版本**[chroot 停 r138 实锤]；pmOS 2.x initramfs = 纯用户态无内核模块打包）③build-esp.sh 缺省自动取管线产物 + TD-09 形态倒退告警（首出 v133 退回 root=/dev/sda22 被 boot.conf 复核拦下 → `--root UUID=` 重出）④verify.sh 新增 [6] = ESP↔管线 initramfs 同源对拍。**上机双腿全绿**：#182 ✓ + `root=UUID=32e82d30-…` + `nura.boot=1` + /proc/cmdline 无 debug-shell + `Freeing initrd memory: 13840K` + device-audit 21 项全绿。在机 = #182 + r181 + ESP v133 + mu-r178 不动 + device r107 + fw r5 + tools r44 + iio 3.9-r8。回滚锚 = mu-r173-a4d74857 + ESP v122（旧链）或 v130/v132（新链次锚）。)**

---

## 工作态·历史（2026-12-04 **音频 DSP 保护轮收尾（r178/#179，未收官）**：真凶 = **BBPE**（`BLOCK_ENABLES2` bit13，stock `0x2010` / 我们 `0x0010`）——I2C 直读实证（DEVID 验协议），临时写 `0x2010` 后用户耳判「干净很多」；r178（fork `f8a8ceb580aa`）把 BBPE 写在 DSP `Preload` **PRE_PMU**（启动前），修掉 r177 在 `GLOBAL_EN` POST_PMU 整寄存器写把 CSPL 校准清掉（`CAL_R_SELECTED=0`、`CSPL_OVERSIGHT_GAIN=0` → 保护静音、无声）的事故。fast use case（`03697b7a51d8` + fw r5 `spk-music.txt`/`rcv-music.txt`）已上机；`ATTENUATION` 已证为 host 系数（wmfw flags 无 V）⇒ 旧「保护未限幅」排除作废。**用户裁定（12-04）：不搞直驱（只诊断）、只对齐上游/stock 做法**；route.sh 校准验证（volatile 读 + PA 占功放）仍会 fallback 直驱，DSP 路径下轮按 stock HAL 时序/上游 7.4-7.5 BPE 重做。上机 = **#179 + r178 模块 + ESP v122（recovery_a 读回 `27398090` ✓）+ mu-r173 不动 + device r100 + fw r5**。)**

## 工作态·历史（2026-11-29 晚 **5E9 景深轮 ✅ 首帧一次通过（r161/v113/mu-r161/#162）+ GD2 GUI 颜色取证定性**：S3 5E9（s5k5e9yx04，最后一颗）全案收官——bin 全档解码（**159 条记录全 8-bit** dataType=1，GD2 5 条 8-bit 对照实证解码器判读；stream-on = `0x0101←0x03 + 0x0100←0x01` 双 CCI_REG8 顺序不可换；无 patch/FIFO 窗/PLL kick；init 45 条 + mode 51 条 verbatim）+ stock FDT 节点级解析（**cci1 m0 = gpio114/115 普通 cci_i2c mux**[上游 cci1_0_default 原样]，与 GD2 m1=208/209 aon_cci 同控制器异 master 异 pin 域；MCLK3=tlmm103/RESET=tlmm119/轨 vio=pm8008i_l6 1.8V+vdig=pm8008j_l1 1.2V+vana=pm8008i_l4 2.8V/csiphy1 DPHY 2-lane 876.8M→438.4M）→ s5k5e9yx04.c 驱动（GD2 骨架）+ DT（cci1_i2c0+port@1）+ config → **r161/v113/mu-r161 三腿 verify 全绿 + 上机 #162**（recovery_a 读回 `0fc33654` + boot_b `ea9fe5bd` 双精确命中 + failed=0）→ **5E9 probe 首发命中 `val=0x559b`**（vdda deferred 14s 自愈常态）→ **cam-shot-5e9 rc=0 满帧 6,314,112B**（bpl 3248=16 对齐 ×1944；csiphy1 settle=30 spec 推导 lane_mask=0x83 num_data=2 一次通过，**零包墙未复现 = 8-bit 头号坑规避成功**）+ 帧内容真实（100% 非零/行均值均匀无撕裂）+ **3P9 回归满帧 30/30 rc=0**。CFA 初始标 SRGGB10（公开驱动默认），**四变体眼判定谳挂用户窗**。**GD2 GUI 红→绿取证定性（本轮拼车）**：libcamera 0.8.0 RGGB/CSI2 静态路径 **源码级+精确重放级双排除结构性 bug**（debayer 10P 四格式分支纯红图全正确/statsGBRG10PLine0 swapLines_ 数学自洽/gray-world AWB 正常）；GD2 raw 直采四位置统计健康（R/G=0.75 B/G=0.61 无 IR 泄漏）；pmOS 三 patch（0001 sizes/0002 quad-bayer 白名单 imx371/0003 dma_heap）均不触 RGGB 颜色 → **不打无实证补丁（禁猜律）**，红→绿真凶 = 用户在场窗一次 GUI 日志取证（LIBCAMERA_LOG_LEVELS=Debayer:DEBUG 抓 input/output format + gains；外部 runuser/sudo 无法复刻 logind 会话 = QtMultimedia「Failed to find any cameras」掩蔽）。下一颗 = 四摄齐 ✓（残面：5E9 CFA 眼判 + GD2 GUI 颜色取证 + AWB/AE 调参 yaml[以后] + GN5 AF[以后]）。）

## 工作态·历史（2026-11-29 傍晚 **GD2 前摄半收官：r160/v112/#161 + GUI 颜色留 5E9 轮**：用户 GUI 实测（r160）方向正确（FRONT/90°），但颜色 **红→绿** = libcamera 0.8.0 software ISP 的 RGGB/CSI2 路径（kernel `SRGGB10`/`pRAA` 正确；`BayerFormat::RGGB+Packing::CSI2`；`DebayerCpu` RGGB 方法 / `SwStatsCpu` statsGBRG10PLine0+swapLines_=true 嫌疑；3P9/GN5 pGAA/GBRG 正常）。前摄已定：8-bit stream-on + RGGB/srggb + 按 stock binned 3264×2448（full-res 6528×4896 暂不暴露）+ FRONT/90°（fork `f0d9765b726d`/`058bf000299d`/`cbe06e2c31f3`）；r160/v112 上机 #161（recovery_a c0e6f598 命中）+ 3P9 回归 20,258,304 + GD2 直采 9,987,840B。~~颜色修 = pmaports temp/libcamera 补丁~~ **→ 5E9 轮取证改判：静态路径双排除无结构性 bug，不打补丁；真凶取证挂用户窗**。下一颗 = 5E9（✅ 已收官）。证据 = `~/work/meizu20/meizu20-m1/gd2-firstframe-20261129/` + `rgb-cfa-20261129/`（不含用户照片）。）

## 工作态·历史（2026-11-29 晨 **GN5 缺件定位+出帧轮 ✅✅（一百三十七）：CSID C-PHY 协议译码器缺件修复 → 主摄首帧出图**：本地 stock 源码级差分（零联网）钉死**真缺件 = CSID CSI2 RX `PHY_TYPE` 位**——stock `cam_ife_csid_hw_ver2 enable_csi2` 写 0x200 bit24 lane_type[C-PHY=1] + 0x204 bit6 MISR_EN[=0x41]，主线 gen3 从不写（csid-340/680/gen2 三代只定义不使用）；r156 现机流窗读回 0x200=0x00402102（bit24=0）坐实；原排面靶 A `de_scramble` = stock 全树零写**排除**（联网调研轮作废）。修复 = fork `3b860f14a869`（仅 lane_cnt==3 C-PHY 路径 + s5kgn5sp vdda2 关断卫生件）→ **r157/v109 双腿上机 #158**（apk sha 92ff7cf0 双对拍 + ESP 读回 d4cb8a2c 精确命中 + failed=0）→ **GN5 主摄首帧出图**：rc=0 满帧 15618240B（此前 24 轮全 rc=137 零字节）+ csid0 IRQ +11/10 帧突发 + RAW10 解码真实场景（键盘网格/桌面/亮窗，直方图健康）+ 3P9 DPHY 真回归满帧 20258304 ✓（cam-shot-p9.sh = 实体发现 bug 假红[ent 误选 s5kgn5sp → 4080×3060 对 4640×3480 = -32 EPIPE]，非内核回归；真回归用 cam-shot.sh 原版）。**上游互证** = Heidelberg qcom camss C-PHY 系列 v9（2026-07，lore `20260729-qcom-cphy-v9`，R-b Bryan O'Donoghue/Frank Li）CSID bit24=1 修法与我方独立撞车（其测试域 sdm845 gen2，未到 gen3/sm8550——我方 = gen3 C-PHY 首份实绩；其 bus-type 判定 = 形态对齐候选）。⚠新雷 = 相机连发（间隔 <10s ×多轮）→ 整机挂死看门狗复位 ×1（05:11，112 轮 csiphy async 域死锁同族实锤；寄存器落硅确认未取得）。坑册 = verify[4] 钉子口径假红（config 钉旧 ESP 对新 apk；手工同层对拍 ae92362e 全等洗白，定版三写后全绿）/ devsh 长链输出吞尾（落盘文件再拉）/ i2ctransfer 读被驱动占用地址须 `-f`。**眼判回执 ✅（用户 plasma-camera 活体）= GUI 链通 + 方向正常[270 ✓] + CFA=GBRG 正确[驱动 SGBRG10 标签本来就对]；残两面立项 = AF（BU63169GWZ RE）+ AWB（调参 yaml 两颗同治）**；⚠regconf 取证脚本 = 已证杀手勿再跑（两次看门狗复位真凶候补，连发雷降级未证）。在机 = **#158 + r157 + v109 + mu-r150 + device r90 + fw r4 + tools r19 + iio 3.9-r8 + failed=0**。详录 = experiment-log（一百三十七））

----

**历史实验件判词（叙事细节 = git log + PANEL-CORRUPTION §6，本表不追记）**：
- **r88/v69**（`msm.zero_clkout_timing` 旋钮，10-19 上机）→ **0xC4 洗清**（排雷表 #13 终审）+ bloff 结构性免疫实锤（PANEL §5④/§6 条 1）+ upgrade.sh UNTRUSTED 假绿坑根治。
- **r90/v70**（`msm.msm_dsc_stock_content` 旋钮，10-21 上机 A/B）→ **内容值轴判负**（控臂 6/6 花 / 治疗臂 2/2 花，PANEL §6 条 4）→ S5 RE 升主线。

- **r92/v72**（D4 三件拼车轮，10-29 构建 → **11-19 上机 A/B 判负**：D4-2/3/4 + knob stock 可达态真睡×5 用户眼判 **5/5 全花**——D4-2 RD_PTR 门控 / D4-3 PPS 后置 / D4-4 LP sanity 全部零疗效，标准命令域主机可达维度排除面闭合[含 D4 内核件]，病根收缩 = 非命令维度[重载语境] → D4-1 升主线，PANEL §6 条 9）。
- **r93/v73**（D4-1 无背光修复版，11-19 上机）→ 冷启/RTC 唤醒通路实证但**真睡醒后屏黑**（DDIC 断电亮度锁存归零无人重写）→ 背光恢复补丁升 r94，本版退役。
- **r94/v74**（D4-1 完整版，11-19 上机）→ **判过 + 科学解验收属实**（三形态×两时长×灭屏面全净）；pmaports 拼车 KPROBES/KPROBE_EVENTS/FTRACE/PM_QOS + 摘 KVM/F2FS 死件（config 陈旧重复行坑两连记档）。
- **r95/v75**（bloff 摘除轮，11-19 用户拍板）→ 日用灭屏改走真睡路径（`bloff_default=false`），新默认态 bloff=0+pps_late=1 上机抽查全净；**TD-03 已还**。

**r92/v72 D4 三件拼车轮（2026-10-29 设备日预备轮；验证件不上机不发布照 r88/v69 先例）**：
fork `c7abcd61`（D4-2 = m2582 fb4e8c5d 移植：RDPTR 注销门控 PANEL_DEAD +
frame-done 84ms 平值[dpu_encoder.c + dpu_encoder_phys_cmd.c]）+ `bfc79f41`
（D4-3 = wake_pps_late default=true[P2=stock 语义，缝 5] + D4-4 = 冷启 sanity
0x0A 改 LP 读[stock ESD 语义]）+ pmaports pkgrel 92 → apk **r92**（vmlinuz
`c1583825`）+ ESP **v72**（裸 `37e3f9c7` / gz `18fd54a0`；v72↔r92 手工对拍
c1583825 同源）。verify 全绿（[1] dtb 同源 c061acd9 / [4] c1583825 / 期望
**#93**）。上机排程 = **rootcure-window-card-20261101.md**（★花屏腿加门：
等 21 Note 仓开源对拍再修，11-05 用户拍板；构建坑 = build-esp 须等
build-kernel 单元真完，详见 config.sh v72 行）。

**r91/v71 7.3 stable rebase 正式轮（2026-10-21 宿主段收官，零设备；待设备日双腿上机）**：
fork `meizu20-t4b` 重放到 v7.3 stable（tag `091b0638` → commit `c03c1a14507d`），
**99 提交零冲突**（演练 98 + 首枪旋钮 1；合流点 a90ee4305c4a = rc6 基线；sanity 四件
全绿[panic 吸收 0 / ath12k 挂点 186/205/213/250 原行号 / 双旋钮在位 / diff 面 106 文件
逐文件全等]）；锚 = `archive/t4b-rc6-final` + `archive/pre-73-meizu20-t4b`（同指旧 tip
`26ab9bf3e442`）。两实质复核 = **printk 上游未修**（rc7→stable 仅 5f339c46f153
nbcon kthread 早启件，非挂起路径 ⇒ `no_console_suspend` 留）+ **ath12k 0012 三件
carry 全留**（Shenghan freq-range 修复不在 v7.3）。pmaports `972412f` → apk **r91**
（sha8 `df13faa6`；内核 release = **7.3.0**，模块目录 /usr/lib/modules/7.3.0/，Mu 链
无 initrd 无牵连）+ ESP **v71**（裸 `0a102220` / gz `6fe7811a`）。verify [1]-[3][5]
绿；[4] 红 = 发布面钉子口径（v68 vs 工作态 v71），手工对拍 v71↔r91 vmlinuz
`4aad92b3` 逐字节同源非真红。构建 26min（06:00 DONE）。**10-21 深夜上机实锤**：
upgrade.sh 显式双腿全绿（**#92** + 读回 0a102220 对 ✓）；回归清单全绿 = 真睡
rtcwake resume 0.228-0.232s + 电源键秒醒（眼判）+ 音频三服务 active + 出声（眼判）+
GPU 钳零件 busy_delta_us 真空闲 5 连读恒 0 + 传感器 proxy 在会话总线 + QS 开关在
（眼判）+ WiFi 5G 扫描见 REDACTED-SSID（实连无凭据记档）+ failed=0；**printk 流程卡第一测
= Y 态 3/3 全活**（按卡判据 = 上游已修候选；摘 CONFIG_CMDLINE 件留用户拍板另开轮，
在册注：rc6 亦 3/3 未死 = 回归时序依赖，保险件零成本建议留）；waydroid = 现底无
预装跳过记档；收尾 console_suspend 已复 N + bloff_default=Y 日用态确认。


**r81 回归回执**（10-11 晚，steamos 线）：EFI↔apk vmlinuz 5cb94ebd 双侧互证；zstd sqsh 直挂
（gzip 重压 workaround 撤）；RTC 用户态三件下线后时钟正确 + timedatectl 首次读出 RTC；
彼侧 qbootctl v0.2.2 设备端现编落地（fastboot 停车根除，SLOT b Successful=1 重启重标 ✓）。
※勘误（10-11 深夜定谳）：v62 裸镜像 8 位前缀 = **b41b8888（原手记无误，全量
b41b88889cadf6060e35…）**——「b41b8889cadf」系连排四个 8 丢一位的转抄病，当轮勘误
本身勘错，全谱手记已改回；build-esp.sh 出货 gz 反推（单一真值源）做法照旧。

**r84 收官回执**（10-12，GPU/IFPC 轮 =（八十六）判过）：EFI↔apk vmlinuz 01ddbb77 双侧互证 +
本机复核全等；真空闲钳零 PASS（busy_delta 恒 0）+ 静态 UI 220 单档 94.8% + GPU 温
39-41°C + 七条回归全绿；payload[0]=SUCCESS 但 ifpc 恒零 =「ack 不执行」[FW 行为态]——
内核线收官，全量 = pmos_linux `docs/meizu20/gpu-idle-devfreq-round-20261011.md` §13。

**回退配对**：内核 r86 + ESP v67（裸 2ad63003 / gz 444dec3f；CI 同号件 gz dc8bed66 异字节同版本）+ device r60（= #87 在机验证过的一代，10-13/10-14 两轮实机绿）；再退 = r84 + v65（裸 463efc45 / gz 00d2d5f9）+ device r60（= Release r84 在役件；r87 发布件上线并验收前勿销）。

## 发布面现役产物（2026-11-24 @ r131；= Release r131 已发布 Latest；CI run 45225314330；发布真值 = CI SHA256SUMS）

| 件 | 版本 | 发布件 sha8 | 刷写目标 |
|---|---|---|---|
| 内核 apk | 7.3.0_**rc6**-r**174**（**在机 #175**，fork tip `0e1ad129387b` = 音频残留清零：三件 P1.5 插桩 revert（`f04472876bbd`/`16413a7ee4af`/`8c803b298fd1`）+ DTS 注释定稿（DTB 与 r173 逐字节同 `95e0d659`）；r173 = mic 非零（VA PDM 2.4MHz = stock 录音值）；r163-r172 = 音频 P1.5 中间件；r161 及更早 = git log） | 在机（模块文件 live） | 机上 apk add |
| 固件 tarball | **r4 首次随 Release 发布**（81→82MB，+modem_pr mcfg/so 158 件） | 97d7b489 | — |
| Mu 镜像 | **mu-r173-a4d74857**（**在机 boot_b**；DTB = VA DMIC 2.4MHz，mic 非零收官件；r174 的 DTB 与它逐字节同 `95e0d659` ⇒ 本轮未重编；`mu-rescue-txoff-469a7708` = 诊断救砖件，勿日用） | a4d74857 | boot_b |
| ESP | **v118**（r174 内核腿，**2026-12-01 recovery_a 实测 #175**；裸 `f0000c3d` / gz `127b0818`；v117 = r165 留档[裸 0c99b244/gz 1e42a192]；v115/v113/v110 更早留档） | f0000c3d（裸） | recovery_a |
| rootfs ×2（双 UI 件制） | `meizu-meizu20-r131-plasma-mobile.img.gz`（**默认 UI**）+ `meizu-meizu20-r131-phosh.img.gz`（同轮互替） | b18a6be1 / fcd6c662 | userdata |
| 升级包 | upgrade-r131.zip = 内核 apk + ESP v90 + UPGRADE.md | 2ee9d1d7 | 升级腿 |

**Release r131 = <https://github.com/RiverKawa271828/nura-meizu-m2381/releases/tag/r131>**（2026-11-24
上线 Latest；8 件 = 直刷三件[boot/ESP/双 UI rootfs] + 固件 tarball + 内核 apk + upgrade zip + SHA256SUMS；
CI 内建上传字节数逐件对拍 + gzip -t + verify 全绿）。**升级口径 = apk 腿 + ESP 腿原地升级**
（`script/upgrade.sh`，⚠真跑须显式 --apk/--esp）——rootfs 全量重刷仅换 UI/换发行版/从零装机/救砖。
**回退配对**：r91 + v71 + device r63（#92 实机绿，10-21 上机）；r87 + v68 更早存档未删。

## 回滚锚（已删，2026-10-13）

> 2026-10-11 起锚三件不随 Release 发布；**2026-10-13 用户拍板：T 时代旧版 bug 太多，
> 不再回滚——本地锚三件（t-b2 d4928661 / esp-v4d 3b106f07 / mu-r57 4640ebb5）与
> `rollback.sh`、config.sh ANCHOR_* 一并删除**。
> 救砖路径唯一 = 重刷现役三件（flash-batch.sh + r84 rootfs，见 FLASHING §6 阶梯）。
> 当前时代的次级回退对（手动刷，文件在仓：`artifacts/mu-r64-686a4c0f.img` +
> `artifacts/esp-recovery-v46.img.gz`（裸 0d4796ed）+ device r51）。
