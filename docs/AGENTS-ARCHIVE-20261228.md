# nura-meizu-m2381 — 项目指南与状态（本仓单一事实源）

> **2026-12-28 视频编解码收官**。第一完整版功能范围到此为止。实机 r200 #201 / ESP v138 / device r119 加现场更新，Iris 四路硬解和两路硬编通过最高 4K60 的短片测试。下轮为整包和全新装机回归，公开基线仍为 r184。见[接续卡](docs/handoff-nura-20261227.md)。

> **2026-12-28 指纹收官**。QFS4008 双拇指录入和 Plasma 锁屏解锁通过。工具箱 9cc9008 已现场安装，含区域提示和解锁开关，待随整包纳入。见[接续卡](docs/handoff-nura-20261227.md)。

> **2026-12-28 红外收官**。Nura Plasma r200 #201 / ESP v138 / device r119 加现场覆盖。用户确认工具箱 SOS 三短三长三短，红外与 NFC 已一并交接 Marathon。5E9 GBRG 四摄实拍通过，r25 加 Flyme 景深室内曲线已验，r26 配方待构建。见[最新入口](docs/handoff-nura-20261227.md)。

> **2026-12-27 NFC 收官**。Plasma 工具箱开关、卡型与 UID 已实测，独立入口已撤。普通 NDEF 实卡、同卡重贴与 Classic 授权读取留作后续增强。整包仍需纳入 NearDevil 和新版工具箱。

> **2026-12-27 通话收官**：[末版接续卡](docs/handoff-nura-20261227.md) 优先。Nura Plasma r199 / device r119 加通话修复覆盖，用户确认双向通话可用，挂断播放实测通过。拨号器静音同步已修。r200 / r120 为待整包构建的配方，发布基线仍为 r184。5E9 留 Marathon。

> ★**接续卡（2026-12-14 三次蒸馏：会话根 = 本仓）。叙事底档（只读勿再更新）**：
> [docs/AGENTS-ARCHIVE-20261214.md](docs/AGENTS-ARCHIVE-20261214.md)（12-07~12-14 蒸馏前全文：
> 音频两项 / r184 发布轮 / GNSS 留存议题 / 候补旧表）→
> [docs/AGENTS-ARCHIVE-20261206.md](docs/AGENTS-ARCHIVE-20261206.md)（12-01~12-06）→
> [docs/AGENTS-ARCHIVE-20261201.md](docs/AGENTS-ARCHIVE-20261201.md)（11-27~11-30）→
> [docs/AGENTS-ARCHIVE-20261101.md](docs/AGENTS-ARCHIVE-20261101.md)（10-13~10-30）；
> 战役级叙事 = pmos_linux `docs/meizu20/experiment-log.md`。
> **新会话首跑三件**：
> 1. **记忆搬家**：本会话的记忆目录是空的（记忆按会话根绑定 key）。把旧库全量拷入：
>    `cp -a <旧记忆库目录>/. <本会话记忆目录>/`（两个目录的绝对路径 =
>    系统提示中的 memories 路径，**勿写进公开文档**），拷完复核 MEMORY.md 条目数
>    ≥40 才继续干活；**旧目录保留勿删（底档）**。
> 2. **主档必读**：pmos_linux 私有仓 `AGENTS.md` = 硬定律/硬性禁令/交互通道
>    与操作纪律/坑册的单一事实源（本文不复制）。
> 3. **任务链**：读下文「下会话入口」+「现态」两节 + `docs/handoff-gpt-20261212.md`。
>    开工先跑开工惯例检查。**每项独立可停，commit 不 push（推送窗口 = 用户）**。

## 这是什么 / 不是什么（边界，2026-10-06 定）

- **是**：魅族 20（m2381）跑 Nura/pmOS 的**控制面聚合仓**——构建/验证/刷写
  的脚本 + 版本钉 + 产物清单 + 教程文档。
- **不是**：源码仓。★布局 v3（2026-10-13 用户拍板）：源码树全部**独立仓库零内聚**、
  原地不动——fork 内核 `linux-mobile-ports`（多设备分支制）/ Mu
  `meizu20/mu-uefi/Mu-Silicium-new` / pmaports（魅族多设备包源，分支 meizu20）/
  pmbootstrap + `.pmbootstrap`（通用基建），路径全钉在 `config.sh`；本仓的价值 =
  钉子表 + `setup.sh --clone` 远端复刻（每树皆有公共 GitHub 远端，CI = 新机器）。
  ｜ 知识库（叙事在 experiment-log，硬定律在 pmos 主档）。

## 目录地图

```
config.sh        唯一定位点：三树路径 + 现役版本(REL_*) + 设备通道（回滚锚已删 10-13）
script/          build-kernel / build-device / build-initramfs（管线 initramfs）/ build-esp / build-mu / build-rootfs
                 verify（交付链对拍）/ flash-batch / readback / setup（体检） / device-audit（在机一键审计）
                 + upgrade.sh（apk 腿+ESP 腿原地升级，双验收）+ devselfcheck.sh（B1 设备侧自检）
                 + pmbootstrap-meizu.sh（wrapper，官方工具组合器）+ 配套 cfg
tools/           devsh/devpush/devpull（设备通道三件）+ dev-ssh-proxy.py + make-esp-recovery.sh
                 + abl-re/（启动链逆向；配套 docs/BOOT-CHAIN-RE.md）
                 + audio/（mic-probe / dual-mono-verify[r115 复测] / earpiece-ladder[听筒五档] /
                   mic-takes[麦增益语音取样] / mic-level-probe + meizu20.m4 + tplg 构建）
docs/FLASHING.md 刷机教程（每步带验证点）——动手前必读
docs/CI-PITFALLS.md  云构建冷仓坑五条 + 发布轮附加口径（原工程规则 10 全文）
docs/handoff-gpt-20261212.md  待办全量接手包（P0-P4 分级 + 用户协作纪律；现态以其头部 12-14 更新块为准）
MANIFEST.md      现役产物表 + 已知非回归失败（首 boot 看到别慌）
docs/*-card-*.md 各轮执行卡（活区现役 = audio-boot-r115-card-20261212.md；其余已归档 docs/archive/）
```

## ▶ 下会话入口（2026-12-14 更新：**手机在 Marathon**；音频两件经 Marathon 候选构建推进；候补安排表见「候补池」）

- **手机现态 = Marathon `26121102`**（12-14 回执；Nura 最后一次装机 = 2026-12-12，构成见「现态」）。
  Marathon 侧：锁屏 10s 计时熄屏五连修复已进彼 shell `7ec8436eb`（本地候选 r603）；pmbootstrap
  3.13.0（work dir 已迁 version 9），交叉编译补丁保留。
- **包源对齐（12-14）**：pmaports `8f8bb4c` / 设备包 r116 / tools r51 / 内核 r184；**MM r3 孤儿 apk
  已隔离 + 重索引**（本地仓主包只剩 r2）；**device-audit 的 iio 期望已放宽**（当前 init 对应子包 + udev）；
  nura 官方包树已抓取至 `4f98e6c`（与 meizu20 分支全树合并 = 210 冲突路径，**现行构建继续用 meizu20 分支**）。
- **下轮顺序**：① 把 r115/r116 已验证的双单声道 + 听筒保护链工作点同步到 Marathon、核对 WoWLAN、
  与 Marathon 新版合成一次候选构建 → ② 用户刷机后采两路麦样本（`tools/audio/mic-takes.sh`，
  判读 = 正常说话 RMS −30~−20 dBFS / 大声峰值 < −3 dBFS 且 clips=0）+ 复听听筒 → ③ 全新镜像的
  RTC/电源键唤醒、Nura 应用层录音、整机审计等 **Nura 回装再验**。
- **听筒 RCV 直通改法**（`Amplifier Mode=RCV` + `DACPCM=ASP_RX1` + 0 dB）仍属「严禁直驱扬声器」
  范围，**实施前须用户逐案点头**；route.sh 在 RCV 模式下须跳过 RCV 的 DACPCM 哨兵与 RCV 数字音量回钉
  （执行卡 §8.3 + handoff P0-1）。
- **待办全量** = `docs/handoff-gpt-20261212.md`（P0-P4 分级；其 §1 现状表以本节 12-14 回执为准）+
  下方「候补池·候补安排」表。**推送状态**：未推 = nura `904dd6b…99ccaa5` 一串 + pmaports r116 一笔
  （fork / Mu / tools 已同步；判推送状态只认 `git ls-remote`，勿信本地 `git status` 的 ahead 计数）。
- 已收官底档 = 归档链（见顶部接续卡）。**主文档卫生**：轮次战报落 experiment-log / 归档，
  本档每季度或体量翻倍蒸馏一次（工程规则 8）。

**12-08~12-12 收官摘要**（详录 = AGENTS-ARCHIVE-20261214.md + experiment-log 一百四十九~一百五十二）：
①开机提速（桌面 2m38s → 26.4s；全新装机 102s → 36.6s[设备包 r115 起]）+ 功耗软配置 + cpuidle A/B 维持 menu；
②linux r184/#185 = cmdline 摘四项早期功耗锁（拔线灭屏待机 **575.8→501.5mW，−74.3mW**）+ SY7808 `of_node_put`
修复 + sysfs `ramp_ms` 渐变引擎（稳态 0 唤醒）；内核特化瘦身 apk **236→26.4 MiB**；
③**Release r184 已公网发布**（12-10，8 件资产，PIN_RELEASE_BASE = r184；CI 五坑通关 =
docs/CI-PITFALLS.md）；④音频 r115/r116：Mic 双单声道（下混损失 −6.5dB→≈0）+ 听筒 verb 375/3 +
route.sh CAL 哨兵假阳性修复；听筒/录音两症状未解决（定因与门见执行卡 §8）。

### 既留存议题（GNSS/SV 块解；全量 = AGENTS-ARCHIVE-20261214.md §A）

- **SV 真载体 = 厂商 0xe6**（0x25 七格判死；`set_nmea_types` 引擎 NotSupported）；**喂流门 = fix 会话归属**
  （主客户端 MM 持 fix 会话则 vendor 喂流锁死给 MM；我们自持会话 = 主食客）。
  生产修法推荐 = **MM 补丁全 mask + 解 0xe6 + 合成 `$GSV` 进 NMEA**（GUI 零改动）。
- ⚠**LOC 会话 churn/SIGKILL 可楔死 modem QMI 面**（qrtr0 十连超时 → MM 标 invalid；恢复 = 整机重启）；
  重启后 Location enable 不持久。GPS 开启路径 `SetGpsRefreshRate` 钉 ≤5s（GUI 已带，r51）。
- 设备通道 = **Wi-Fi ssh 可用**（192.168.10.248 user/1234，root 走 `echo 1234 | sudo -S`；devshell :23 仅绑 USB）。

## 现态（Nura 最后一次装机 = 2026-12-12；现势 = 手机在 Marathon，见「下会话入口」）

- **Nura 侧构成（12-12）**：`#185`（r184，fork tip `198938488d30`）+ v136（读回 `22ebd474` ✓）+
  mu-r178-a3f7a426（boot_b 读回须按镜像字节数读前段）+ r184 plasma rootfs `3bdef7de` + device r116 +
  fw r5 + tools r50（GUI r51b sideload）+ MM 1.25.95-r2 + libqmi 20261115 + iio 3.9-r8 + prox-guard active；
  `failed=0`。次锚 = mu-r173 + ESP v122。
- **内核特化（r182 起，Marathon 复用同一份 config+APKBUILD）**：收窄目标 `Image vmlinuz.efi modules
  qcom/sm8550-meizu-20.dtb`；config 裁 52 非高通平台驱动、关 `DEBUG_INFO`、摘四项早期功耗锁，新增
  UCLAMP/RCU_LAZY/TEO/PM_AUTOSLEEP/MGLRU/ZRAM(lzo-rle+lz4+zstd)/BT_LE/EROFS/WIREGUARD/BBR/
  MODULE_COMPRESS_ZSTD 等。fork 与 pmaports 已随 12-09 发布窗推送。
- **音频**：CSPL 保护链在役（SEL SPK 9599 / RCV 8626；DACPCM=DSP_TX1）。**硬禁令两条：严禁直驱扬声器
  （12-05）/ 严禁直驱振动马达（12-06）**，诊断旁路逐案请示。右主喇叭物理损伤（售后换件；换件前 SPK 路耳判
  被污染）。mic = VA 宏 2.4MHz + 双单声道（DEC1 镜像 DEC0，两麦不能同采已判负）；听筒 RCV 375/3 定谳
  （409 触发短路保护勿回）；⚠听筒被保护 DSP 限幅封顶（改法待用户点头，见入口）、DEC 增益 +6 dB 未调。
- **GPS/北斗**：户外 fix ✓；SV 门 = `gui/svqmi.c` 原生 AF_QIPCRTR 旁路（NURA 名 + stock 48-bit mask
  `0x00071220E060A24B`）；MM AFW 门已破（temp/modemmanager r2 + libqmi 地板）；NMEA 6s 节拍 → GUI
  staleness 12s；XTRA 注入照旧。
- **proximity**：stk_stk3a7x@SSC 白捡 + **prox-guard**（claim → near 防抖 800ms → dpms off）active；
  通话灭屏同通道预留（等 IMS）。
- **启动链 P1-P5 ✅**：Mu 传 cmdline（nura.boot=1）+ initrd EFI_LOAD_FILE2 + root=UUID + 标准 UEFI
  BootManager（音量上进菜单）；initramfs 管线化 `script/build-initramfs.sh`（输出确定性）。
- **拆仓（方案 C）**：meizu20-tools 独立仓（GPL-3.0；pmaports 钉其 Release tarball；发布 = 彼仓
  release.sh 一条龙，**一律 --dry-run 先行**）。
- **rootfs 重刷坑律**：重刷 = apk 侧全量回退到烤制时刻，upgrade 腿不覆盖的包全丢——Release rootfs 重打
  自然治愈；每次重刷后一键验收 = `script/device-audit.sh`（先 `export NURA_WORK=<宿主工作区根>`）。
  同族坑：preset/状态类修复升级路径不重放。
- **域一句话**：蓝牙 ✅｜WiFi 5G ✅｜蜂窝 = NM 标准形态在网（单 call 待 IMS）｜OTG ✅｜Iris 硬解 ✅｜
  GPU/时钟/睡眠功耗线收官｜DP 输出判负（fsa4480 未焊）｜QFS4008 双拇指录入与 Plasma 解锁通过（12-28）｜转屏 ✅ = iio 3.9-r8。
- **长期裁定**：AutoSuspend 保持关 = 用户手动取舍（勿再上报）；120Hz→60Hz 不独立评估；
  **7.4 rebase 等正式版**（rc 期不预演不改 fork）；`CONFIG_BTRFS_FS=m` 用户明示保留不可裁。
- **取证纪律（长期）**：空闲/功耗**禁读 `clk_summary`**；灭屏测功率只用 `kscreen-doctor --dpms off/on`
  （`env -u DISPLAY`）；**拔线长窗宿主严禁轮询 SSH**（10s 轮询注水 +107mW；设备侧 `systemd-run` 自治 +
  宿主全静默单次收数）；相机单发间隔 ≥10s（连发 = 看门狗复位）；LOC 取证禁 qmicli 单发。

## 现态·历史（归档索引）

12-07~12-14 → `docs/AGENTS-ARCHIVE-20261214.md`｜12-01~12-06 → `…20261206.md`｜
11-27~11-30 → `…20261201.md`｜10-13~10-30 → `…20261101.md`（均只读）。
当前状态只看「下会话入口 / 现态」；子系统结论以 `docs/*-METHOD.md` + `docs/TECH-DEBT.md` 为准。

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
| 5 | **灯效与文档**。灯效已通过临时程序真机计时，随下一次机型工具升级复验观感。文档先整理蜂窝和 ADSP。 | `alternate` 的 CPU 占用下降且节拍稳定，`flow` 过渡连续。两份方法文档列明已验证配方和取证入口。 |
| 外部条件 | **音质残面**等右主喇叭换件；**传感器就绪等待**等独立开机优化轮；**7.4 rebase** 等正式版；**mkinitfs 3.x** 随升级单独闭合 PAS 兼容；**通话灭屏**等 IMS。 | 音质用安静环境和耳判复核。启动相关变更需全新镜像冷启动验证。 |
| 按问题复现 | **其余技术债**见技术债表 §四。iw 判读配合审计修订；睡中拔线复位配合电源轮单测；`temp.json` 等大输入缓冲支持；首次刷机后通道消失保留现场证据。 | 每项有对应复现、单独修复及回归结果。 |
| 独立立项 | **新驱动和体验项**继续留在素材池。按设备窗口逐项安排 EVA、马达、抬起亮屏和 TTS。 | 开工时为所选单项补基线、验证步骤和回退方式。 |

- **素材库** = `meizu20-m1/m2381-gki-modules-src/`（326M：IR[meizu/pwm-ir] / NFC[st21nfc+134 轮 I3C
  0x28 定谳] / EVA 全源 / 马达 haptic-hv 全栈[禁直驱律在先] / 抬起亮屏 raise_wakeup 65539）。
  TTS 引擎候选 GPT-SoVITS / CosyVoice / fish-speech（样本 = 下次 Flyme 窗录）。
- **7.4 rebase 拼车件**（等正式版）：UFS lane-clk 引用泄漏修复随上游带入（判据 = 灭屏稳态该组计数停 0/0）；
  可归还项 = pcie `#iommu-cells` / q6apm 守卫 / fastrpc vmid 合成 / UFS lane-clk；上游仍未修勿删
  （ath12k 单 pdev 0012 / `no_console_suspend` / RPMH TCS 回收 / battmgr 单位）。
- 灯效整包复验（七项撤忙等，呼吸组内同档，工具仓 `8dbcff7`）= `docs/TECH-DEBT.md` §四 #15；kHz EN 翻转 PWM 档不做。

## 工作流卡

### 构建轮（标准循环，每次发布轮走一遍）

1. 改源码 → **去三棵树里改**（本仓不放源码；本仓 commit 不含源码变更）；**fork 必须先 commit 再构建**
   （tarball = git archive 分支 ref）。
2. `script/build-kernel.sh --bump`（源码变了必 bump；device/fw 用 build-device.sh；
   DTS 变了才 `build-mu.sh`——FdtBlob 必须从**同一个 apk** 抽）；
3. `script/verify.sh` **全绿才算数**（dtb↔FdtBlob 同源 / 扫残留 / zram.ko / ESP↔apk）；
4. 定版三写：`config.sh` REL_* + `MANIFEST.md` 现役表 + （收官时）pmos_linux AGENTS 一句话；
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
   ④ build-esp 必须等 build-kernel 单元**真完**再跑（沙箱背景调用不等待，吃过旧 vmlinuz 假件）；
   ⑤ 管道下跑 build 脚本 = systemd-run 前台等待失效且输出被吞——判完成必须轮询单元状态或产物落盘；
   ⑥ **连续两次 wrapper 调用 = 两个单元并发**（守卫已改纳秒级单元名；纪律 = 前一步单元真完再发下一步）；
   ⑦ **中途杀构建 = 留粘挂载**（清理：宿主单元内 `sudo umount -R <chroot_native/dev>` → 复核
   `mount | grep -c pmbootstrap/chroot` = 0 → 再构建）。pmbootstrap 3.11.1 无 `--lax`；`zap -a` 配 `-y`。
2. **pipefail 下 `grep -q` 会吃 SIGPIPE 假阴性**（大列表早退 rc141）——verify 类检查用 `grep … >/dev/null` 读全量。
3. **版本单一出处 = 本仓 config.sh + MANIFEST.md**；pmos_linux AGENTS 只留一句话级现态——两头详记必漂移；
   历史战报只进归档/experiment-log，主文档不追记战报。
4. 产物命名：`mu-r<PKGREL>-<sha8前8>.img` / `esp-recovery-vNN.img`；**#N=pkgrel+1** 定律（上机 `uname -v` 直接对）。
   **读回同层**（12-12 实锤）：boot_b 分区 96 MiB 而 Mu 镜像 ~1.1 MB → `readback.sh` 必须传第三参（镜像字节数）
   按前段读；设备包 apk 文件名不带 `-aarch64` 后缀。
5. **红线继承**（全在 FLASHING.md §8）：写分区必须 `--i-am-present`；只碰 boot_b/recovery_a；
   xbl/abl/tz/modem/dtbo_b/super/modemst/persist 永不碰；刷写时长不算证据，只看 dd 读回；**fastboot 单通道**
   （两侧刷写必须互斥）。**⚠11-20 用户拍板豁免：DTS 变更类刷写（boot_b Mu + ESP 腿）= 授权无人值守自刷**
   （apk 腿本来可 solo；红线分区照旧永不碰；无人值守轮按灭屏纪律执行）。
6. **本机并发**：pmbootstrap work dir 单实例，构建前确认无并发构建（`setup.sh` 已带该检查）。
7. 仓库命名纪律：全小写 kebab `nura-meizu-m2381`；机器引用一律此名。
8. **主文档卫生（2026-11-01 立律；11-06 扩充为每轮惯例）**：AGENTS.md 只存「结构 + 现态 + 规则」，轮次战报落
   experiment-log / 归档；每季度或体量翻倍时蒸馏一次。**每轮收官 = 文档清理顺手项**：①MANIFEST/config.sh/AGENTS
   现态三处对拍防漂移；②已收官/被取代的卡头部补 ✅/📚 状态行 + `git mv` 进 `docs/archive/`；③仓根/临时件清扫；
   ④本条在 commit 收官信息里带回执。
9. **判负回滚 = 源码回退 + 仓清理双必须（2026-11-27 实锤）**：判负只回 pmaports 源码而留坏 apk 在本地仓 =
   全新装机版本选举必中招。回滚三件套 = 删坏 apk（nobody 属主）+ `pmbootstrap index` 全量重索引 + sweep
   （repo 版本 vs pmaports 源版本逐包对拍）。⚠`pmbootstrap chroot -- sh -c '…'` 的 `-c` 会被 argparse 吃掉——
   用官方 `pmbootstrap index` 命令；新镜像 debugfs 抽验清单必须含关键服务二进制的包版本。
10. **云构建冷仓坑五条** → 全文迁入 **docs/CI-PITFALLS.md**（arch=all 预编 / 悬空链接守卫 / clone 重试 /
    pmbootstrap 改名双漂移 / 补丁 CRLF；发布轮附加口径同文）。改 CI/workflow/打包前必读。
11. **公开仓禁带取证图片/raw 与隐私串（2026-11-29~12-01 四轮清洗先例）**：取证图片/raw 只进私有区勿入仓；
    隐私五类（GPS 坐标/设备序列号/蓝牙 MAC/WAN IP/宿主 home 绝对路径）工作树与全历史必须为零；
    边界（用户拍板）：192.168.10.x 局域网段 / 公网 carrier DNS / 设备密码 1234 保留不属隐私。
    判据 = `git rev-list --objects --all | grep -E '\.(png|raw)$'` 与 `git log --all -S'<串>'` 必须为空。
    四轮清洗全史（filter-repo / force-push / 备份 bundle / 旧 SHA 失效清单）= AGENTS-ARCHIVE-20261214.md §A 规则 11。
13. **pmaports 的 origin = 官方上游，推送永远显式用 `github` remote**（remote 名各仓不统一，批量操作前先
    `git remote -v` 逐仓对拍）。**github 推送首选 SSH**（钥匙 = 宿主 `~/.ssh/id_ed25519`，已验证
    RiverKawa271828）：HTTP 腿经隧道曾被坏节点注入重定向/认证框（SSH 协议免疫）。沙箱侧取消工具调用 ≠
    停宿主单元（验证以 SSH ls-remote 为准）。
14. **等待脚本化（artifact-watch，2026-12-06 用户立）**：长构建/安装/发布的等待 = **一个**自包含后台 `until`
    监控脚本盯**最终产物**（判据带新鲜度，防旧产物假绿），agent 只发起一次、收一次结果——**禁止反复 peek、
    禁止多路并行等待器**；判完成只认产物落盘。
15. **临时 systemd 单元禁 `After=` 桌面侧（2026-12-12 自伤入册）**：挂进 multi-user 的实验单元若
    `After=plasma-mobile.service` 即成 ordering cycle，systemd 破环 = 删掉 plasma-mobile 启动任务 → 无桌面无 PA。
    要「等 PA」就在脚本里轮询 `pactl info`。重启前 `journalctl -b | grep "ordering cycle"`；
    测量结果突然变坏先查自己刚挂的探针。
16. **`alsaucm set _disdev` 在独立进程里是静默空操作**（不认 PA 启用的设备）：隔离一路只能显式 `amixer cset`
    该功放的 AMP 开关并回读确认。

## Phase-2 发布面（✅ 已全落地；仅剩干净机首航）

- Release 直刷 = 发布唯一形态（现役 **r184**，8 件资产；锚三件自 r80 起不随发布，救砖 = 重刷现役三件）；
  内核/固件 apk 随发布；固件 tarball 必随发布。
- **大件上传验收 = 本地 gzip -t + 资产字节数逐件对拍**（r72 半截流教训；SHA256SUMS 只证传输一致不证写完）。
- **剩余 = 干净机首航**（候补安排 #1）。细节 = PIPELINE.md §Phase-2。

## 文档地图

| 想干什么 | 看哪 |
|---|---|
| **待办全量 / 用户协作纪律（接手包）** | docs/handoff-gpt-20261212.md |
| **进行中执行卡（音频两项；下轮入口 = §6）** | docs/audio-boot-r115-card-20261212.md |
| 第一次上手 / 刷机 / 升级 | README.md → docs/FLASHING.md / docs/UPGRADE.md |
| 启动链原理 / 镜像组成详解 | docs/DESIGN.md |
| 启动链逆向深档 / ABL RE / 复现脚本 | docs/BOOT-CHAIN-RE.md + tools/abl-re/ |
| XBL 镜像解剖 / 会话语境定谳 | docs/XBL-RE.md |
| 睡眠/s2idle 破案 | docs/SUSPEND-S2IDLE.md |
| 面板花屏 case 包 | docs/PANEL-CORRUPTION.md |
| 音频 bring-up 方法论 / DSP 逆向深档 | docs/AUDIO-METHOD.md / docs/CS35L45-DSP-RE.md |
| 摄像头移植手册 / 广角+前摄作战图 | docs/CAMERA-PORTING.md / docs/CAMERA-3P9-GD2.md |
| 技术债唯一出处（去债条件 / NO-GO / 候补小件） | docs/TECH-DEBT.md |
| 云构建 / CI 冷仓坑 | docs/CI-PITFALLS.md |
| 出一车产物 / 现役该刷哪个版本 | docs/PIPELINE.md + script/ ｜ MANIFEST.md（config.sh 为准） |
| 已收官轮次卡 / 历史研究档 | docs/archive/（考古用，勿接排面） |
| 接续卡历史快照 | docs/AGENTS-ARCHIVE-2026*.md（见顶部链） |
| 硬定律 / 战役叙事全量 | pmos_linux 私有仓 AGENTS.md + docs/meizu20/experiment-log.md |

## 带话：Marathon-Shell 线（同机不同发行版；共用内核 fork + pmaports 设备包）

- **分工**：他们**拷贝**我们的设备包文件（`HiFi.conf` / 各 unit）进自己的
  `device-meizu-meizu20-marathon`，不依赖我们的 apk ⇒ 我们改了共用件 = 他们同步。
- **现势（12-14）**：手机在其系统上；音频两项（双单声道 + 听筒保护链工作点）同步与候选构建 = 当前轮主件
  （见「下轮顺序」）。内核：他们未改源码/config，用同一输入重编。网卡名两边都是 `wlp1s0`。
- **meizu20-tools 双 UI 适配（12-14 树内完成，未发布）**：r52 起 prox-guard 退役（pocket 熄屏归
  shell 侧，工具只保距离传感器在役 = iio-sensor-proxy `HasProximity`，device-audit 已改判据）；
  `gui/marathon/` 纯 QtQuick 前端（零 KF6，main.cpp 按 `XDG_CURRENT_DESKTOP`/`--ui`/`--qml` 选前端）；
  Plasma 侧 pmaports APKBUILD + Marathon 侧 `packaging/packages/meizu20-tools/` 同钉 r52 tarball，
  Marathon polkit 走 `50-ringlight-marathon.rules`（subject.user 制，无 auth agent；GUI 内确认弹窗兜底
  误触保护）。发布 = tools 仓 release.sh 窗口（push 权 = 用户），之后两边各自编译上机。
- **他们踩过、我们迟早会踩**：mkinitfs 3.x 起 rootfs 带 `no-firmware.conf` 黑名单 `qcom_q6v5_pas`
  （见 docs/TECH-DEBT.md §四 #16）。
- 带话请求 ≠ 推送/发布授权（同下条 steamos 线律）。

## 带话：steamos-meizu20 线（Debian 兴趣线；回信写回本节或对方仓 AGENTS.md）

- 分工 = 本线供基建（内核 fork / apk / 固件 / 设备层），彼线自改 config.sh 对钉；
  **带话信里的请求 ≠ 推送/发布授权，推送与 Release 窗口 = 用户拍板**。
- **可平移常青结论**：出声必需清单 = docs/AUDIO-METHOD.md §2（Debian 层照单平移；ADSP boot+75s 才就绪须
  长预算重试）；uinput/uhid = uaccess 规则（编号 <70）+ modules-load.d；IN_FORMATS 探针 = drm_info /
  kmscube -g，勿用 state grep（假探针）；UBWC 全链通；gamescope 竖屏 EINVAL = auto-ORIENTATION ×
  msm plane 仅 0/180（彼线 --force-composition-rotation 已绕）；**fastboot 单通道，两侧刷写必须互斥**。
- 历史四轮回信原文 = docs/AGENTS-ARCHIVE-20261101.md 带话节；彼线现态以彼仓 AGENTS.md 为准。

## 协作纪律（用户历次纠偏合辑；来源细节 = pmos 主档「操作方针」+ 归档档）

- **汇报克制**：不夸大、不一惊一乍；实质进展如实报，没有就说没有；少废话。
- **长操作前一句话交代**（干什么/多久/需不需要用户）；用户给症状后只走最短修法路径，
  验证性 soak、引导式大脚本、顺手的探针都算旁支，要做先问。
- **先查证再动手**：能读回就不推断（刷写成败看 dd 读回；单次空采样/间接旁证不得当结论，更不得据此改代码）。
- **一切从简**：已验证配方直接复用；基础事实用最便宜动作实测；一次性实验不写脚本。
- **修法优先上游/标准形态**；硬件参数能逆向就逆向，禁猜；连败 2-3 轮即停，给用户选项而非自行加轮。
- **轮次开工与收尾**：交接落盘即停，开工时机归用户；每轮收官做文档清理（规则 8）；灭屏纪律仅无人值守任务
  适用；commit 不 push。
- 用户对「故障前最后变更」的时间线陈述优先于文档归因，当作第一待验假设。
