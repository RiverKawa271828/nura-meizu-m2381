# AGENTS 归档快照（2026-12-06 A2 蒸馏轮迁出；只读，勿再更新）

> 本文件 = nura AGENTS.md 于 2026-12-06 蒸馏轮迁出的**收官叙事原样快照**
>（12-01/04/05/06 为主，回溯含 11-30~12-01 时钟轮/GPS 轮/GNSS 页/听筒/org 审计/
> 音频 P1.5 块），迁出后主档只留边界+目录地图+现态+规则+候补池+工作流卡。
> 上一棒 = [AGENTS-ARCHIVE-20261201.md](AGENTS-ARCHIVE-20261201.md)（11-27~11-30）。
> 判词/坑册以本档为底档；长期规则以主档「现态/取证纪律/工程规则」为准。

## ▶ 启动链升级改造（2026-12-05 立项）—— ✅✅ P1-P5 全线收官（12-06 深夜 P5 残面清零）

- 执行卡 = [docs/boot-chain-upgrade-card-20261205.md](docs/boot-chain-upgrade-card-20261205.md)。
- **战果（12-05 实测）**：Mu 同步上游 84 提交（`147965d`；Common/Mu 1dc35b3 / Mu_Basecore b4c49a7 /
  Binaries 保持 036ba9f7）+ nura 配置引导：`\nura\boot.conf` → cmdline 由 Mu 传（`nura.boot=1`）、
  initrd 走 **EFI_LOAD_FILE2**（厂商媒体句柄；size 查询必须回 `EFI_BUFFER_TOO_SMALL`）、
  **root=UUID**（TD-09 实质解）+ **标准 UEFI BootManager**（默认条目自动启动；开机按住
  **音量上**进入「Please select boot device」菜单，音量键/电源键可用——stock ButtonsDxe 提供 SimpleTextIn）+ 每条目一个 Boot####
  （NuraBoot.efi 按 id 启动，失败自动走 BootOrder 回退）。
- 在机 = **#179 + mu-r178-a3f7a426 + ESP v130（recovery_a 926b0edd ✓）+ device r100 + fw r5**；
  回滚锚 = mu-r173-a4d74857 + ESP v122。
- 坑册：①设备路径直接 LoadImage → 内核 stub `EFI_UNSUPPORTED`，必须 SourceBuffer+BootPolicy TRUE+
  ParentHandle=NULL；②变量存储 RAM-backed（NV 不跨重启）⇒ Boot####/BootOrder 每次启动手工重建
  （unixnu `UniXNUDxe` 同法）；③内核 CONFIG_CMDLINE 的 `pmos.debug-shell` 有 initramfs 时会停 debug
  shell；④initrd 的 LoadFile2 不能装在 kernel image handle 上。
  **P5 ✅（12-06 深夜，无人值守授权内双腿上机）**：①内核 config 清理 = r181/#182
  （CONFIG_CMDLINE 摘 `pmos.debug-shell`[fallback 隐患根治；ESP sed 保留防漂移] +
  内核/设备包 APKBUILD 注释纠偏[「CMDLINE_FORCE carries root」漂移 + 设备包
  「Mu gaining initrd delivery」到期条款销案]；fork tip 75dfc65739a7 不动，ccache 7m51s）
  ②initramfs 管线化 = 新 `script/build-initramfs.sh`（rootfs chroot `apk add -u` 当轮内核
  + 手动 mkinitfs 兜底 → `artifacts/initramfs.img`）；★mkinitfs 输出确定性 = 管线产物与
  在机触发器产物逐字节同（793efde8 双侧互证）；chroot 内 apk 触发器不 fire = 兜底常态；
  pmOS 2.x initramfs 纯用户态无模块打包 ③build-esp.sh 缺省自动取管线产物 +
  TD-09 形态倒退告警（首出 v133 退回 root=/dev/sda22 被 boot.conf 复核拦下 →
  `--root UUID=` 重出）④verify.sh [6] = ESP↔管线 initramfs 同源对拍。
  上机判据全绿：#182 + root=UUID + nura.boot=1 + /proc/cmdline 无 debug-shell +
  Freeing initrd 13840K + device-audit 21 项全绿。
  坑册新增：`apk add` 不带 `-u` 对已装包不升版本（chroot 停 r138 实锤）；
  verify[4] 钉子口径假红 = 「定版先行再 verify」次序消化。

## ▶ 下会话排面（2026-12-06 深夜更新）：**★音频 SEL 回落根治 ✅ 全链修复上机（用户拍板「修吧，之后我安排维修再测试」）**——①离线定谳（注入块落地 ✓ 但 r179 起死码[被 pre_run+sync 覆写]；「注入块未落地」假设证伪；fw r6 判负不打 = fw r5 原版 bin 终形；判词 = RE §4.1 + 坑册 9-13 + 解析器 cs35l45-wmfw-dump.py[Halo2 packed 线格式破解]）②设备窗活体三 bug 全落网（route.sh：cache 晚供[boot#1 pre_run=8392 journal 铁证]/verify 假绿[嵌套 $2 空参数→SEL 检查盲]/CAL 哨兵 cut 解析 no-op[r33 起]；kernel 链健康实锤：cache→boot→pre_run 9599→SEL 9599 流边界稳定）③**device r104-r107 修复上机**（cache-first[stock HAL 形态] + verify 显式传参+`: values=` 锚定 + 哨兵解析修复[heal=完整校准 boot] + 冷 boot 有界重试[route 跑在 PA 前，诚实验证首炮必败——r103 盲 verify 一直掩盖] + 校准脉冲 0.6s→3s[boot 吃 ~0.4s 后 init 挤不进带电窗，SEL 停 0 = 第四 bug] + DACPCM=DSP_TX1 进交付路径[第五机理：CSPL init 只在 DSP TX 进 DAPM 图时完成；旧失败态默认 ASP_RX2 = 字面直驱违 12-04]；pmaports `c32e92b`/`acaa9ab`/`c4e50a0`/`128e888`，纯 apk 腿零内核改动零刷写）④**上机验收全绿**：热重启 route 一炮过（RUNNING + telemetry 真值 SEL SPK 9599/RCV 8626 + DACPCM 双 DSP_TX1）+ 全新冷 boot boot#1 pre_run 直接 = 9599/8626（修复前同位置 = 双 8392）。在机 = **#181 + r180 + ESP v132 + mu-r178 不动 + device r107 + fw r5 + tools r44**；机上 bin = 原版锚（回程已恢复）。**残余（挂候补，待喇叭换件后）**：耳判主门 + 客观面（等响度+IMD，安静窗）+ S4 集成清单——SPK 路音质验收被右喇叭物理损伤污染（README 已注）。**README 已加右喇叭硬件损伤说明（12-06，中英双语）**。**Flyme 取证窗 ✅ 12-05/06 全收官**（判词 = meizu20-m1/flyme-window-capture-checklist-20261205.md + RE 文档 §4）：①stock 播放/暂停态 SEL 均不回落 ②stock bins=原版锚 ③persist 槽完好 ④130 配方通话活体全对上 ⑤**右主喇叭物理损伤定谳**（四轮耳判+三轮配平实测+thd 同点位劣化 13.5dB：35%PA −30.9→−17.4dB；修复=售后换件，换件前 SPK 路音质耳判被污染；归因=直驱过驱期）⑥指纹 qbt 全链规格+FOD(540,1766)@1080×2400 ⑦IR pwm_ir 活体+实出光 ⑧距离传感翻案 = STK3A7X@SSC（nura libssc 可及=新候补）⑨EVA 硬编实锤 ⑩相机 tuning 118MB 入库。**硬性禁令两条（已入主档禁令节）**：严禁直驱扬声器（12-05）+ 严禁直驱振动马达（12-06）；诊断旁路须逐案请示。**回程 ✅ 已毕**（12-06：首刷三件+upgrade 补腿全绿，readback 前段精确匹配；旧 rootfs 首刷缺 curl/tools 依赖坑 = FLASHING §3.5 已录）。启动链 P5 残面挂起；音频 P1.5 ✅；GNSS/指南针 ✅ r34。**★转屏优化回归案 ✅（12-06 用户报「转屏延迟优化貌似没了」→ 实锤 + 已修）**：在机 iio-sensor-proxy = **3.9-r3**（11-27 liuqin 稳定补丁版，早于旋屏优化 r4-r8）——真凶 = 12-06 晨回程刷 r138 rootfs（11-27 产物）把 apk 侧包一并回退，而 upgrade 腿只含内核/device/fw 不含 iio → 0007 幅值门+迟滞 / 0008 投票门+1s 运动静默全丢。**已修** = 本地仓 r8 五件子包齐装（r16 部署纪律）+ 核验律全过（installed=3.9-r8 / PID 7514 全新 / /proc/exe md5==盘上）。★新坑入册：**rootfs 重刷 = apk 侧全量回退到 rootfs 烤制时刻，upgrade 腿不覆盖的包（iio/tools/libcamera 等）全丢——下次 Release rootfs 重打时自然治愈；每次重刷后一键验收 = `script/device-audit.sh`**（对照 REL 钉子 + 本地仓最新 + iio 核验律 + 服务面/failed/modem-gnss/音频 RUNNING，全绿退出码 0；12-06 首役 21 项全绿）。**同族坑：preset/状态类修复升级路径不重放**（modem-gnss preset 有 disable 但回退态不重放 → 重启环回魂，已手工 disable+mask；fw txt 在 /lib/firmware 根不在 cirrus/ 子目录[grep 滤波假象]；hexagonrpcd inactive = 良态，传感器已由 libssc 进程内直连承担）。fw txt 虚惊（装在 /lib/firmware/ 根，非 cirrus/ 子目录，grep 滤波假象）。**排面安排（用户授权「你来安排」）**：转屏案闭环 ✅ → 启动链 P5 残面 ✅（12-06 深夜收官）→ **距离传感主件 ✅ + 北斗拼车 ✅ + GPS 回归案 ✅（12-06 午后，一百四十六）** → 候补池顺位推进 = **相机残面**（点名制）。

### ▶ 距离传感主件 + 北斗拼车 + GPS 回归案（2026-12-06 午后 ✅，残面挂用户窗；卡 = docs/proximity-beidou-card-20261206.md）
- **盘点判词 = proximity 传感器层白捡实锤**：stk_stk3a7x（IR prox+ALS combo）走 ADSP SSC → iio-sensor-proxy 3.9 SSC 版 → D-Bus 全线已通（ssccli FAR / monitor-sensor near:0 / ALS 145 lux 实证）；11-29「prox 缺席」判词收窄 = 仅内核 IIO ToF 缺席，**ToF 平移方向（vl53l1/ai11ba）作废销案**。缺件只在消费面（plasma 无 prox 消费者）。
- **主件 = prox-guard**（tools r45 新 C 守护）：claim prox → near 防抖 800ms → `kscreen-doctor --dpms off`（far 无动作）；**user unit + user-preset 自启**；掌心遮盖也灭屏 = 已知情取舍（关闭 = `systemctl --user disable --now prox-guard`）；通话灭屏 = 同通道预留（等 IMS）。上机 = active + "proximity claimed" + Near=0 基线 + 多 claimer 共存实证。
- **拼车 = 北斗星座分解**（同包 r45）：GnssCtl 直连 QMI LOC（libqrtr-glib+libqmi-glib 用户态 socket；AFW 门配方 MHAL/AFW TLV → MSB → START → `gnss-sv-info` 指示 0x25 分星座计数，**COMPASS=4 = 北斗**；室内 SV 表照出可验）；双 session 并存 = stock 形态，引擎主权归 MM GPS 开关；GnssPage Constellations 行活数据。
- **插案 = GPS 回归案（用户报障「很久没卫星/位置」）= rootfs 重刷 apk 回退族第二例**（12-06 晨回刷把 11-30 的补丁件 MM + libqmi 抹掉 → enable GPS 恒 QMI(46) AFW 门）→ **temp/modemmanager rebuild r2**（+ `depends += libqmi>1.38.0_git20261114` 版本地板）+ libqmi 20261115 + libelogind 255.24-r2 补装 + MM 重启 → **AFW 门破**（`successfully setup location gathering`）；**device-audit.sh 补三查**（MM 入包清单 / libqmi 地板 ≥20261115 / prox-guard user unit active）→ **24 项全绿**。
- **坑册五连**：.pc 名 = `qmi-glib`/`qrtr-glib`（写库名 = pkg-config 整段 flags 空 → 首个 include 假象报错）；arch=all 本地默认编宿主原生（显式 `build --arch aarch64`，规则 10 本地版）；沙箱 wrapper 提交即返（判完成只认产物落盘/单元状态）；env 前缀命令 devsh 通道空回（`runuser -u user -- env XDG_RUNTIME_DIR=… systemctl --user` 形态）；**QRTR 设备也要先 `qmi_device_open` 才能 allocate_client**（「Device must be open to send commands」，CDC-WDM 直觉漏步——SV client 首发即中，r46 修复）。
- 在机 = **#182 + r181 + v133 + mu-r178 + device r107 + fw r5 + tools r48[仓已出 r49=ef7e3eb4 未部署] + MM 1.25.95_git20261130-r2 + libqmi 1.38.0_git20261115 + iio 3.9-r8 + prox-guard active**；failed=0；commit 不 push。**用户眼判 ✅（12-06）**：prox near 遮盖灭屏（口袋模式达标）+ **GPS 户外 fix 实录**（窗边 lat 26.586/lon 104.831/alt 1835m/6 星，mmcli + 页面双通道见数）。**坑册 +2**：①引擎 NMEA 节拍 = 6s 一拍（三次 UTC 采样实锤）——GUI staleness 旧窗 3s < 节拍 = 活 fix 一半时间被判过期清掉（「显示一瞬间就没了」真凶，r47 窗改 12s = 2×节拍）②GUI 线程同步 D-Bus Get 每秒一跑 = 罗盘针潜在顿点（r48 改 QDBusPendingCallWatcher 异步 + in-flight 防重入，GPS 不再占罗盘刷新节奏；GPS/罗盘数据源本就独立：SSC 25Hz vs MM NMEA 6s）。**拆仓 ✅ + SV 门 r49 ✅（12-06 深夜，用户令「拆完继续修gps」+ 省开销收尾令）**：①**拆仓方案 C 落地** = meizu20-tools 独立仓（本地 ~/work/meizu20-tools + 公共远端 github.com/RiverKawa271828/meizu20-tools[GPL-3.0，master @ eeffed5 起链]）；打包 = pmaports APKBUILD source= 钉 **GitHub Release tarball URL**（tag v<pkgver>-r<pkgrel> 的确定性 git-archive 资产，字节稳定可 checksum——codeload archive 不可 checksum 故用 Release 资产）；r48 首发对拍 = 新形态重建 apk 与旧双拷**内容逐字节同**（仅 PKGINFO/签名异）→ pkgrel 不虚 bump；CI 免接线（rootfs 依赖解析自动构建 + source= 公共 URL 自包含）；发布仪式 = 新仓 script/release.sh 一条龙（commit→tag→Release 资产→APKBUILD bump→checksum→build；三 bug 实弹抓出已修：引号 sed/notes 劈参/tag 重推——**新律入册：发布/打包脚本一律带 --dry-run，验证走正式管线勿手搓裸 chroot**[裸 buildroot 缺 g++/linux-headers 折腾 1.5h 远超收益]）；nura 侧 = config.sh 钉 PIN_MEIZU20_TOOLS_DIR/GIT + setup.sh --clone 接线 + precheck + status-led 旧位指路 README（nura f8cbb01 / pmaports c87f20f+1ad29f6，**commit 不 push**；tools 仓已推 = 用户授权例外）②**GPS SV 门 r49** = gui/svqmi.c 原生 AF_QIPCRTR 旁路（NURA 名 + stock 48-bit mask 0x00071220E060A24B，QSocketNotifier 驱动；线格式真值 = 内核 net/qrtr + libqmi 源码双向定谳——无 qmux 头/flags 0-2-4/CTL 用户态模拟无 CID/REG_EVENTS 掩码线上 8 字节而 libqmi 类型 API 只有 32 位枚举 = 「塞不下」机理），libqmi LOC 客户退役（GUI 不再直链 libqmi，makedepends/depends 地板全摘）；离线帧自检 + chroot 编译自检 ✓（ringlight-gui rc=0；Qt6.12 activated 签名坑 = QSocketDescriptor 非 notifier 指针）；**Release v0.2.0-r49 已发布（tag @ ebb03bd，资产 188d03a1），r49 apk 落仓 sha8 ef7e3eb4（内容含 NURA 旁路 strings 实证）；在机仍 r48**。**下会话入口（用户已排）**：①开场 = A2 AGENTS.md 蒸馏（12-01/04/05/06 已收官叙事块迁 docs/AGENTS-ARCHIVE-20261206.md，主档只留边界+目录地图+现态+规则+候补池+工作流卡，目标 ≤800 行）②devpush gui/svqmi-test.c 编好的 aarch64 协议机 → GPS on 验证 SV 分星座（判据：LOC service 发现 + REG/OPMODE/START ok + SV 流 1/s；harness 二进制已随清扫删除，重编走正式管线）③r49 apk 腿部署 + device-audit ④GUI Constellations 行眼判挂用户窗。**D 阈值新律** = 每轮收官核查 MEMORY.md ≤120 行/AGENTS.md ≤800 行，超了就地蒸馏（本轮 MEMORY.md 已蒸馏 272→120）。

### 音频 DSP 轮·深夜态（2026-12-05；experiment-log 一百四十三 + docs/CS35L45-DSP-RE.md）
- **在机 = #181 + r180 + ESP v132（读回 `404e3229` ✓）+ mu-r178 不动 + device r103 + fw r5**；机上 bin = 注入版（spk 9599/rcv 8626）；fast-switch txt 在位。
- **已落地**：S1 stock「DSP Set」校准进内核（三连补丁 bb11065041eb / NS 导入 / 75dfc657 force-enabled）+ S2 route.sh r103（DSP Set + fallback 反转 + 带电 CSPL init 0.6s 静音脉冲 + DACPCM/CAL 双哨兵）+ 升级面追新（UPGRADE/upgrade.sh/FLASHING §5）+ 注入器入库（tools/audio/cs35l45-cali-inject.py）+ thd-probe IMD 模式。
- **S3 无人值守面部分绿**：CSPL 活体（OVERSIGHT/TEMP/BDLOG/**SET_STATUS=2**）+ 睡醒循环存活 + 回归 mic 93761/钉值/failed=0 ✓；**SEL 回落悬案 → 12-06 全案破获**：verify 时 9599、播放态 8392 → ①注入块落地 ✓ 但 r179 起死码（被 pre_run+sync 覆写）②route.sh 三 bug（cache 晚供/verify 假绿[嵌套 $2]/哨兵 cut 解析 no-op）→ r104/r105 修复上机全绿——详见排面节 + RE §4.1/§4.2。
- **Flyme 窗判读目标**（RE 文档 §4）：①stock 播放态 SEL/Set 组/fast-switch 共存形态（stock 的 SEL 是否也回落？）②stock bin md5 vs 原版锚 c3b4d6ea ③HAL 校准时序 ④出厂校准槽全值。
- **对拍资产**：meizu20-m1/linux-dsp-side-r180.txt（我方 r180 全态 16KB）+ 清单文件 + docs/CS35L45-DSP-RE.md（架构/答案键/坑册十三条 + §4.2 设备窗验证）+ tools/audio/cs35l45-wmfw-dump.py（wmfw/bin 解析器）。
- ~~**fw r6（注入版入包）挂起**~~ **判负不打（12-06）**：注入无效果（被覆写），fw r5 原版 bin = 终形；机上 bin 已确认 = 原版锚（回程重刷时恢复，免操作）。
- **残面**：客观面（等响度+IMD，安静窗）+ 耳判主门 + S4 集成清单 + 「播放态无声」旧案（大概率 mic 腿假象，待证）。

### ★2026-12-04 收尾判词（用户裁定：不搞直驱，只对齐上游做法）
- **真凶 = BBPE**（`BLOCK_ENABLES2` bit13，stock `0x2010` / 我们 `0x0010`）：
  I2C 直读实证（DEVID 验协议）；临时写 `0x2010` 用户耳判「干净很多」；
  r178（fork `f8a8ceb580aa`）把 BBPE 写在 DSP `Preload` PRE_PMU（启动前），
  修掉 r177 的 `GLOBAL_EN` POST_PMU 整寄存器写清 CSPL 校准
  （`CAL_R_SELECTED=0`/`CSPL_OVERSIGHT_GAIN=0` → 保护静音、无声）。
- **已证伪/翻案**：`ATTENUATION` = host 系数（wmfw flags 无 V）⇒ 旧
  「保护未限幅」排除作废；PLL_FORCE_EN 只在固件加载期；fast use case
  （`03697b7a51d8`+fw r5）是 stock parity，但不是「沙子」的 audible 根因。
- **未结**：route.sh 校准验证（volatile 读 + PA 占功放）仍 fallback 直驱；
  DSP 路径的「越放越沙」残留未验收；**直驱只诊断，不做交付**。
- **下轮做法**：按 stock HAL 时序/上游 7.4-7.5 BPE 系列重做 DSP 路径
  （BBPE 在 setup；CAL 用 stock `DSP Set` 语义；fast use case 在 path
  enable；`DACPCM=DSP_TX1` 最后切；校准前确保 DSP `running=N`）；
  route.sh 的启动/验证按上游形态重写，不用 I2C/手动 hack 交付。
  细节 = 卡 §0.2/§0.4/§0.5/§0.6。
- 在机 = **#179 + r178 模块 + ESP v130 + mu-r178-a3f7a426 + device r100 + fw r5**（12-05 启动链升级：默认自动启动，音量上进 BootManager；cmdline+initrd+root=UUID 生效）
  （recovery_a 读回 `926b0edd`[v130]；BBPE 读回 `0x08002010`）。
- **内核 7.4 rebase = 等正式版（用户 12-04 拍板）**：7.4 仍在 rc 期
  （本地已拉 v7.4-rc5 对拍，rc6 未出）——rc 期不预演、不改 fork，正式版后一次做。
  已核可归还项：pcie `#iommu-cells`（上游 `5121d76cb9dd`）、q6apm 守卫
  （`ef7062864c05`）、fastrpc vmid 合成 hack（上游 `9e47ad9c562e` 标准形态，
  我们 DTS 已是该 shape）；UFS lane-clk（`f07317a8d57f`）随 rebase 兑现。
  上游仍未修（勿删）：ath12k 单 pdev 频段 0012 / `no_console_suspend` /
  RPMH TCS 回收 / battmgr 单位与 `charge_control`。

### ★下会话主件（用户 2026-12-01 拍板）= 播放「人声杂音/颗粒」根治 → 复活 CS35L45 原厂保护链（C 路）
- **判词（12-01 实测，非猜）**：一切客户端（flatpak Elisa / mpv / pacat）都「人声发毛」= **扬声器被过驱动（削顶）**，不是数据链 bug。机载麦纯音判据：PA 50% 时 **THD+N −7.5 dB**（3rd 谐波 −10.7），35% 时 **−30.9 dB**（3rd −48.7）→ 3 dB 电平差对应 38 dB 失真跳变。
- **为什么 Android 同硬件干净**：stock 的扬声器振幅/热保护跑在**功放 DSP**（`cs35l45-spk-dsp1-spk-prot.wmfw` + Meizu 自己的 `...\piano-noise\...\right.bin`），我们「直驱」把它整层绕开；直驱态 DSP 根本没运行（`DSP1 Protection * STATE` 读即 `EPERM`）。
- **已排除（勿重跑）**：数字链路（0 缺口/满 16-bit/8 路满载仍净）、重采样（48k 原生 + speex-float-10）、内容 >16 kHz（低通版同）、PA 周期粒度（50→20 ms）、增益/垫片重排、功放错误中断（short/global/boost/DSP watchdog 全 0）、PLL（仅起流 unlock）、~~保护环限幅（ATTENUATION=0x7fffff≈1.0）~~ **12-04 翻案：ATTENUATION 是 host 系数（wmfw flags 无 V），不能用来排除；见卡 §0.2/§0.4**。
- **C 路现场（12-01）**：①与 stock 混音器对拍（`~/work/meizu20-m1/flyme-forensics-20261127/audio-post/mix-controlC0.txt`，418 控件）→ `DSP_RX5/6/7` 语义错（ERR_VOL/VDD_BATTMON/TEMPMON vs stock VDD_BATTMON/VDD_BSTMON/CLASSH_TGT）**已按 stock 改正**；②切 `DACPCM Source=DSP_TX1` 固件正常加载但输出**雪花噪**（纯音 fund≈0）；③再写 stock 的 `cd CAL_R=9599/CAL_CHECKSUM=9600/CAL_AMBIENT=30` → 变**静音** ⇒ 保护算法按 Re 判异常即静音，**CAL_R 必须逐机实测**；④主线 `cs35l45.c` 有 cs_dsp/HALO 与 calibration-error IRQ，但**无校准流程**，也不暴露 stock 的 `DSP Set`/`Preload`/`Boot` 控件。
- **执行卡 = [docs/audio-protection-revival-card-20261201.md](docs/audio-protection-revival-card-20261201.md)**（步骤/判据/仪器 `tools/audio/thd-probe.sh` 全在内）；**用户已明确「不压音量、修好才算」**，别用降音量当交付。
- **12-01 离线轮（历史）**：UCM 每次 Speaker 都 `cset DACPCM=1/2` 把 DSP 踢出
  链路（「保护没效果」的真相）——已由 device r100 修（UCM 不碰 DACPCM），
  r100 已上机（「已构建未装」作废）。r100 的 route.sh 校准/验证在有流或 PA
  占功放时仍会失败并 fallback 直驱；按 12-04 裁定这只是诊断态，不算交付。
  旧计划/测试卡 = docs/round-plan-audio-dsp-validation-20261201.md /
  docs/audio-dsp-path-test-card-20261201.md（判据已按 12-04 收尾更新）。
  **纪律新增**：devsh 诊断后查 stray R 进程（本轮两个裸 shell 吃 2 核顶到 95°C）。

### 音频 P1.5 ✅ 收官（2026-12-01）——mic 非零；同日完成「历史残留清零」轮
- **成果**：`arecord -D hw:MEIZU20,2` 出非零样本（10s：nonzero 73082 / max 5806 /
  RMS 109）；板载实麦 2 颗（DMIC0/1；DMIC2/3 悬空、DMIC4/5 无 pinctrl）。真形 =
  **VA 宏 codec + BE 名 TX3 + 拓扑设备子图 intf `VA/TX0` + PDM 时钟 2.4MHz**
  （= stock 录音值 `qcom,tx-dmic-sample-rate=0x249f00`；600kHz 全零）。DTS =
  `va-dai-link`（TX3 ↔ vamacro，删 tx-dai-link）；UCM = 上游 pattern **Mic1/Mic2
  两个单声道 SectionDevice**（device r99）；HPF 150Hz 按上游不动（歌低频被削是
  设计，非缺陷）。
- **残留清零（2026-12-01 第二轮）**：①**三件插桩全部 revert**（`f04472876bbd`
  tx 宏 DMICCLK / `16413a7ee4af` va 宏 VADMIC / `8c803b298fd1` audioreach+q6apm），
  行为修复（PDM 时钟使能 / VA 全局复位释放 / probe 顺序）全留 → fork `0e1ad129387b`；
  ②DTS 判词：`qcom,tx-dmic-sample-rate` **keep**（stock 真值 + tx 宏 probe 读它；
  tx 宏保持 dtsi 默认 enabled、无 pinctrl/status override、不在卡内——无 tx-dai-link，
  卡上无 TX DMIC 控件），VA 注释定稿（2.4M = stock 录音时钟；600k 非录音时钟）；
  ③tplg：生产 `meizu20.m4` ↔ `MEIZU20-tplg-r98.bin` 机侧重建逐字节同（sha
  `4f1f5efd`，含 MM3→TX3 BE + intf VA/TX0），r93 双链 bin 与 va-intf 替身归档
  `docs/archive/audio-tplg-exclusion-20261201/`；④device 包 r99 在机与仓库逐字节
  一致（HiFi.conf/route.sh/sndcard-bind.sh/tplg 四项 md5 对拍），**无 MM4/pcm3c
  死引用、无需 bump**；⑤artifacts 只留 `mu-r173` + **`mu-rescue-txoff-*` 诊断件**
  （勿日用，用途 = tx 宏 probe oops 救砖；见 `artifacts/README.md`），旧 mu/ESP
  中间件已清；⑥文档 = AUDIO-METHOD §0/§1.1/§1.2/§1.3/§2.1/§2.4/§2.5/§7/§8/§9/§10
  翻案（「mic 域 = TX 宏」判词作废，「stock 录音 = SWR 域」判词作废）。
- **上机验收（2026-12-01，双腿升级）**：**#175 + r174 模块 + ESP v118**（recovery_a
  读回 `f0000c3d` ✓）+ mu-r173 未动（DTB 逐字节同 `95e0d659` ⇒ 免重编）；failed=0；
  插桩日志 0 条（模块 `strings` 也无 probe 串）；mic 4s nonzero **103447 / max 473**；
  播放钉值 RCV 375/3 + SPK 409/3 + stream 12740（route 日志）；默认 sink=meizu-spk /
  默认 source=Mic1；`TX DMIC` 控件 0 个（tx 宏不在卡内，与判词一致）。
- **复燃/坑册**：mic 探针 = `tools/audio/mic-probe.sh`（判据只认样本统计，WAV
  满长不算）；换 tplg 必须 reboot（unbind/rebind 拓扑重载路径结构性坏）；`/dev/mem`
  直写 LPASS 宏寄存器 = 整机复位；事故（tx 宏 probe 顺序 oops 卡早期 systemd）=
  记忆 `lpass-tx-macro-two-traps-probe-order-dapm-adc` /
  `lpass-macro-devmem-write-resets-device`；P1.5 全量根因链 = AUDIO-METHOD §7。


### 主件 A = ~~灭屏后 MDP 时钟不关~~ ✅ 已收口（11-30，翻案：测量工件，**不是缺陷**）
- **判词**：原读数来自 `clk_summary` **自扰动**——`clk_summary_show → clk_pm_runtime_get_all → mdss_runtime_resume → clk_bulk_enable` 临时拉起 mdss 使能 mdp/pll，读完 put → `mdss_runtime_suspend` 回落（ftrace 双栈实证：enable 栈顶 = `cat` 进程，disable = kworker）。同一时刻 **per-clock 计数器（无副作用）= 0/0**：`mdp_clk / mdp_clk_src / lut / vsync / byte0 / pclk0 / esc0 / disp_cc_pll0` 全 0，`ae00000/ae01000/ae94000/ae95000` 全 suspended。⇒ **MDP 无泄漏，0.4W 差额头号嫌疑作废**；`clk_ignore_unused` 只跳过 boot 期 disable_unused 扫描、不增加计数，摘它对本项无意义。
- **纪律（新增，长期有效）**：空闲/功耗取证**禁读 `clk_summary`**（自扰动），只用 per-clock `clk_enable_count/prepare_count`（逐个 cat）或 ftrace/kprobe。注意 clk tracepoint 只在 0↔1 边沿触发，计数已 >0 时须用 kprobe（`p:xxx func` + `stacktrace` trigger）。
- 记忆 = `clk-summary-self-perturb-trap-20261130`；旧取证条目已加翻案标注。

### 主件 B（新线索，处置已定）= UFS lane-clk 引用泄漏 → **挂待办，7.4 rebase 带入，等上游修复（11-30 用户拍板）**
- **实测**：灭屏稳态 `gcc_ufs_phy_axi_clk / unipro_core / rx_lane0_sync / tx_lane0_sync / ref_clk / pad_clkref_en` **同值累积**（17.9h = 5879，≈8/min，HW=Y，而 `ufshc` 已 runtime-suspended）；60s 内 `ufshcd_setup_clocks` on/off 26/26 严格配对仍净增 10 ⇒ 泄漏在「第二引用」，不在 core 开关。
- **上游定论**：`scsi: ufs: ufs-qcom: Enable only lane clocks in lane clock APIs`（Nitin Rawat V2 2026-09-09，patchwork **Accepted**，7.4 队列）：`ufs_qcom_init_lane_clks()` 用 `devm_clk_bulk_get_all()` 抓到节点**全部**时钟，lane API 对整组做 bulk enable/disable（且旧代码无 already-enabled 守卫、hibern8 条件 PRE/POST 不对称）⇒ 多出的引用永不减，**低功耗态 CXO 关不掉**。我们 7.3 基线（rc6 2026-10-04）不含此修复。
- **处置**：**不做本地 backport**；7.4 rebase 时随上游带入（待办已入候补池）。判据 = rebase 后灭屏稳态这组计数停在 0/0 不再增长，再量功耗 A/B。
- 记忆 = `ufs-clk-enable-count-leak-20261130`。
- **纪律**：灭屏测功率只用 `kscreen-doctor --dpms off/on`（勿手写背光节点）；相机单发间隔 ≥10s。

### 主件 A（11-30 深夜收官）= GPS/GNSS ✅ 解决（标准路线：ModemManager 补丁 + XTRA 助手；device r96）
- **①重启环止血 + 根因**：`systemctl mask modem-gnss`（mask 前 NRestarts=2304）；**StartLimit 未生效定谳 = 键名过时**（unit 写 `StartLimitInterval=`/`StartLimitBurst=`，systemd ≥230 只认 `StartLimitIntervalSec=`/`StartLimitBurst=`）→ pmaports `soc-qcom/modem-gnss.service` 改键名 + 两条 qmicli 加 `-`（失败非致命），commit `49689c3`。
- **②AFW 门（qmicli 单跑永远失败的真因）**：SM8550 LOC 引擎 = **AFW-gated + NMEA-less**。正确序 = `REG_EVENTS(mask, Client String ID="MHAL" TLV 0x10, Client Type=AFW=1 TLV 0x11)` → `SET_OPERATION_MODE` → `START`；缺名/类型 ⇒ START 恒 `QMI(46) GeneralError`；`--loc-set-nmea-types` 恒 `QMI(94) NotSupported`（NMEA-less 正常）。上游依据 = Catcrafts/ModemManager `5d7c3663`（SM7635 同族）；libqmi ≥1.40 有字段但 qmicli 不透出。
- **③XTRA 是 fix 必要件**：同位置裸冷启动 5 分钟零 fix；注入公开 XTRA（`http://xtra1.gpsonextra.net/xtra3grc.bin`，27KB/12h 更新；`LOC_INJECT_PREDICTED_ORBITS_DATA` format XTRA=0、900B×31 片）后 **12 秒出 fix**（`status=0`，acc 3.5m，alt ~1830m）。
- **④NMEA 自合成 → geoclue 零配置**：位置报告 → `$GPGGA`/`$GPRMC` → unix socket **`/run/gnss-share.sock`**（gnss-share 包自带 `/etc/geoclue/conf.d/gnss-share.conf` `[network-nmea]` 已指向它）→ `where-am-i` 实测 lat/lon/alt 正确。
- **⑤修法（用户 11-30 拍板「按上游标准，不留技术债」）**：位置交回 **ModemManager**（标准组件）——`temp/modemmanager` 打 Fairphone 下游补丁（AFW 注册 + position-report→NMEA；补丁非上游合并，唯一现成方案，已 rebase 到 1.25.95 并适配本机 libqmi 命名 `set_client_string_id`，删掉 1.25.95 已重构的 `mm_location_cache_update_from_nmea`）。实测 `mmcli --location-status` 出现 **gps-raw/gps-nmea/agps-msa/agps-msb**，`--location-get` 出真 fix，geoclue 走 **modem-gps** 源直接可用。device r97 另加 `meizu-gnss-qrtr-wait`（`Before=ModemManager`，等 QRTR LOC 服务出现再起 MM——修冷启动「首探无 GPS 能力」竞态，实测冷启动后能力表即含 gps-raw/gps-nmea）；device 包只留 `meizu-gnss-xtra`（oneshot 注入 XTRA，Linux 无上游等价物，注明为 AGPS 扩展；curl 重试 + 失败重启，修掉 boot 早期 DNS 报错）+ timer（boot 90s / 12h）；preset 仍禁 `modem-gnss`（本引擎不适用）与 `gnss-share`（无 /dev/gnss0）。自研 `meizu-gnss-loc` 守护（r94/r95）已删——它是 MM 补丁的等价物，留着才是技术债。
- **⑥环境判据（重要）**：室内深处（WiFi -36dBm 贴路由）54 星 SNR 全 0.0（扫过 SV 29B 记录全部偏移无 SNR 样字段）⇒ **SNR 0 是环境不是故障**；窗边 max_snr≈40 dBHz 即 fix。**GPS 定位必须有天空视野，室内 aid 也救不了（XTRA 只解决星历/时间，不解决遮挡）**。
- **纪律**：LOC 取证别再用 qmicli 单发（AFW 门前必败）；用 `/tmp/loc_client`（C）或 `/tmp/loc_raw.py`（纯 Python AF_QIPCRTR，indication **flg=4**，msg id reg 0x21/start 0x22/opmode 0x4A）。`pkill -f loc_client` 会杀掉 ssh 会话自身（命令行含同串）→ `pkill -x`。记忆 = `gnss-afw-gate-20261130`。

### 主件 B = meizu20-tools GNSS/指南针页 ✅ **大捷收官（r34，2026-12-01；用户「收官，大捷」）**
- **需求（用户 11-30 原话）**：经纬度 + 海拔、可关闭 GPS、**指南针随手机转动**；下方显示经纬/海拔。
- **布局（用户 12-01 定稿）**：顶部 Location/GPS 开关 → 中部可动罗盘 → 底部数据，**WGS-84 与 GCJ-02 两组都展示且每组标 datum**（GCJ-02 = Krasovsky 标准变换，仅中国框内生效，已用天安门参考点自检）。
- **★三个原假设被实测推翻（省掉整条驱动线）**：①**磁力计不用移植** —— libssc 的 `rotv`（ADSP 融合后的旋转矢量）在本机直接出 azimuth，普通用户可读；②iio-sensor-proxy / QtSensors 整层不用碰；③**geoclue 在本机开不了 GPS**（它把 AGPS bit 与 GPS 位放同一次 `Location.Setup`，本引擎 AGPS 恒失败 ⇒ Enabled 恒 0；Qt geoclue2 插件另报 `UnknownSourceError`）⇒ 改我们自己开 GPS（只 GPS bit）+ **直读 MM `Location` 的 `gps-nmea` 按 GGA 解析**（同一份数据，少一个活动部件）。
- **实现**：`gnssctl`（C++）＝ MM `Location.Setup` 开关（polkit `org.freedesktop.ModemManager1.Location` 默认 allow_active=yes ⇒ **免密**，只动 GPS bit 不动 3GPP）+ 1s 轮询 NMEA（**staleness 3s 判据**：MM 会留最后一条 NMEA，室内实测稳定判 `fix=false` 不谎报旧坐标）+ libssc 罗盘；罗盘样式**移植 AsteroidOS asteroid-compass**；整包许可改 **GPL-3.0-or-later**（APKBUILD + 仓内 LICENSE + 全源 SPDX 头）。
- **★罗盘丝滑定根因（r25-r26，用户两轮「卡」的终极答案）**：①**环在动画、字母不跟**（字母 `+heading` 是瞬时值，转动时相对表盘抖）= 观感主因 → 环与字母共享单一平滑角度；②**显示节奏被传感器绑架**（实测喂到 QML 只有 **15 次/秒**，pump 提到 8ms 也不变 = 传感器侧上限）→ 8ms(≈120Hz，对齐面板) 定时器做角度指数插值，显示与传感器解耦。融合层 = rotv 5Hz 回拉 + 磁力计 ≈10Hz 相对角速度积分（噪声门 0.12° + 偏离 rotv >10° 钳回）。
- **用户裁定（12-01）= 不要 heading 偏置**（滑块/Set north/Reset 已删，只留「About the compass」画 ∞ 字说明）。
- **★方向不准终极根因（r29 定谳）= 读错源**：SSC `rotv` 在本移植偏 ~69°；**原始磁力计 + 加速度倾斜补偿才准**（实测 93.6° vs 参考机 85/91 vs rotv 24.5°）⇒ 罗盘改为自算，25 Hz 原生。
- **3D 倾斜表盘已按用户要求撤回 2D**（「太丑」）；**水平仪**（用户加）：左竖直 pitch / 底横 roll，管长 = 罗盘直径、贴边、无文字；左管气泡方向翻正一次。
- **坑（本轮新增，长期有效）**：①脚本改文件必须 **assert 锚点存在**（r31 裸 replace 静默 no-op → 水平仪恒 0/0 白跑一轮）②**渲染循环别用 `FrameAnimation`**（依赖动画驱动，用户会话里不触发 → 盘冻住；墙钟 Timer 才稳）③`FormSliderDelegate` 标题属性是 **`label`** 不是 `text`（用错整页 load 失败）。
- **坑（新入册）**：glib `gdbusintrospection.h` 的 `signals` 成员 vs Qt `signals` 宏 → **libssc 头必须最先 include**；libssc 头无 `extern "C"` → C++ 链接期 undefined；**libssc 只能主线程**（其 sync 迭代 `g_main_context_default()`，worker 线程会永久卡死）→ 主线程 + 30ms QTimer 泵 GLib context；本机 MM 1.25.95 **没有 `Manager.GetDevices`** → 按 `/Modem/0..3` 试探。
- **离线验收实录**：罗盘 `ready` + heading 随手转机变化（53.9°→7.9°）；GPS 开 → MM Enabled 70（含 GPS raw+nmea）、GPS 关 → 64（仅 GPS bit 清除）；室外缓存 NMEA 能解出坐标/高度（已脱敏，约 1800m 级）/6 星，室内 staleness 生效判 no-fix。
- **残面**：①户外真 fix 眼判（用户自测，需天空视野）②**北斗星座分解挂待办**（用户 12-01 问）：
  本引擎 NMEA 只出 `$GPRMC`+`$GPGGA`（GP talker，无 GSV/GSA），MM `gps-raw` 只有汇总字段 ⇒ 现状**无法**按星座展示。
  可行路线 = **走 QMI LOC 卫星信息指示**（`QMI_LOC` 的 GNSS SV info report，libqmi `QmiClientLoc`），
  复用 GPS 轮已有的 AFW 注册配方（`/tmp/loc_client` 骨架）→ 出 GPS/GLONASS/BeiDou/Galileo 分星座卫星数；
  判据 = 与 stock Android 星座表粗略对拍。工作量 = 一个 libqmi 小助手 + 页面一行展示。详录 = `docs/gnss-compass-page-card-20261201.md`。
- 历史假设（留档，勿再按此开工）：~~磁力计 IIO 驱动移植（mmc5633 + DT + SSC 双占用冲突）~~ 作废；~~geoclue 出位置~~ 作废。

### 已由用户裁定（11-30 深夜，翻案前面「待拍板」口径）
- **AutoSuspend 保持关 = 用户手动关的**：理由 = 从挂起唤醒时**亮屏比较慢**，日用难受；用户后续自己再试再定夺。⇒ **0.5W 底噪是已知取舍，不是缺陷，以后别再当「配置漏开」上报**。真有一天要开，前置 = 先把「唤醒→亮屏可见」时延压下来（历史 resume 0.43s 只是内核侧，观感慢在面板上电 + kwin 重绘）。
- **120Hz→60Hz**：留独立小评估，不进本轮。
- **时钟轮已收口（11-30，本会话）**：MDP 时钟翻案（clk_summary 自扰动，非缺陷）+ UFS lane-clk 引用泄漏挂 7.4 rebase（用户拍板不本地 backport）。下轮主件 = GPS/GNSS（用户 11-30 收官时点名）；音频 P1.5 照旧并列。

- **音频 P1.5 已收官（2026-12-01）**：MM3 TX3 采集墙 = PDM 时钟档位（2.4MHz 出真数据）+ mic 域 = VA 宏（非 TX 宏）；「intf 已排除」旧判词作废——拓扑设备子图 intf **必须 VA/TX0**（RXTX/TX3 = hw_ptr 恒 0）。残余清零轮同日完成，详见上方「音频 P1.5 ✅ 收官」块 + AUDIO-METHOD §7。
- **拼车 = P2 UCM2 全量重写**（HiFi verb Speaker/Earpiece 工作点 csets[375/3、409/3、12740] + Mic device[shum-elli snippet = 骨架模板，改图位 CapturePCM hw,3/2] + VoiceCall 预埋[129 配方]；route.sh 漂移环退役 + 控件数重验律；破音余量评估拼车）→ **P3 PipeWire 迁移**（PA 退役；remap/默认 sink/滑条重校准；UCM2 conf.d 跨发行版自检）→ **P4 USB DAC 直插澄清**（snd-usb-audio 标准件预期零工作；USB-C 模拟音频硬件缺席结案：fsa4480 未焊+usbc-audio=0+wcd 全禁三证）→ **P5 收官**（AUDIO-METHOD §1.1/§1.3/§7 大翻案修订 + experiment-log 一百四十二）
- **文档蒸馏轮（11-29 挂账不变，音频轮后点名触发）**：蜂窝 CELLULAR-METHOD + ADSP HEXAGON-METHOD 优先；判据/候选见下方「文档蒸馏轮」节。拼车候补（点名制）：~~GPS mask 位级比对~~ **已并入排队次件「GPS 复燃」**（答案键 = 129 轮 `mQmiMask 0x71220e060a24b`）｜~~Ⓐ tools IP 详情页~~ ✅（0.2.0-r44 已落地）｜ⓗ IR 驱动（素材 = m2381-gki-modules-src/meizu/pwm-ir/）
- **相机残面（用户拍板以后做）**：GD2+5E9 GUI 红↔绿互换 + 5E9 CFA 眼判 + AE/AWB yaml + GN5 AF；对拍资源 = m2381 精确 stock camera-kernel 566 文件已归档
- **★meizu20-m2381 org 审计（11-29 深夜用户点名调研）= 源码金矿入库**：GKI 6.18/Android17 第三方线（架构与我们主线 7.3+Mu 零交集；build.py/bridge drivers/fastmod/downstream 栈**勿用**）；modules 仓 8805 文件 shallow clone **326M 已归档 `meizu20-m1/m2381-gki-modules-src/`**——①**sy7808 驱动重构源码**（cam_flash_meizu_sy7808.c/h，其方反编译 stock camera.ko 重写，含 Flyme 工厂协议全表）= **LED RE 残面终结，无需 Flyme 窗**；对拍活体判词：寄存器角色全吻合（6/7/8=torch 三 sink / 3,4=flash[clamp1..30→(29+1)×17.58≈527mA≈500mA spec 自洽] / 5=第三电流、init={1,0}{10,15}{3..8,0}），**一处差异 = torch 模式位其 RE 0x8 / 我方活体 0xC 亦亮**（bit2=flash 标志位多置无害，LED 线复燃顺手复核）；②NFC 素材 = st21nfc.c+st54spi_gpio.c（配 134 轮 I3C 0x28 定谳可开工平移）；③IR = meizu/pwm-ir/pwm_ir.c；④视频编码 = eva-kernel 全源（msm_cvp/EVA 大件素材）；⑤m2381 精确 camera-kernel = 相机判词对拍资源；⑥**新发现硬件域 = 双 ToF 距离感应**（vl53l1 = ST VL53L1X stmvl53l1「proximity sensor」默认<300mm/1s 屏下 prox + ai11ba = Adaps dToF `adaps,ai11ba_i2c` chip 0xa118/0xa11b ~400 行）——**我方 proximity 整体缺席**（IIO 空+无驱动；无感因通话被 IMS 阻塞+口袋误触无人归因）→ **新候补 = 距离传感域**：平移 ai11ba（最易）或 vl53l1（ST 骨架）→ iio-sensor-proxy prox 通道 → 口袋模式+通话灭屏前置；⑦219 模块全名单 = stock inventory（qbt_handler.ko 指纹仅 UAPI 头，驱动本体未定位）；⑧**camera.ko 129 版记账**：已随 flyme-forensics-20261127/28 归档消失（非用户本意，盘上/回收站零副本）——**需求已被 sy7808 源码终结，无需再拉**（OTA 黄金包 `meizu20-m1/backups/flyme-ota-b-20261002/images/super.img` 可提取备查）；⑨**振动线 ⓒ 升级素材** = meizu/haptic-hv 全栈源码（aw869x.c 芯片驱动[我们 aw8697 同族] + haptic_core.c 114K 效果框架 + **原厂效果全表 meizu_effects.h**：RAM 效果 50+ 条[旧 org 行为推断 TICK=11/CLICK=13/HEAVY=3 全命中：21000=11/20200=13/30900=3，扩到全量含复合序列 31003={129,3,139,3}] + RTP 铃振动 80 条具名映射[sim_ring/sms_ring/闹钟等，bin 本体在 vendor] + 增益语义[默认 128，>128 折半+1，"play gain stop_ms" 接口] + **f0 校准 = persist 私有槽 72/64B**）——ⓒ 从「三条映射推断平移」升级为「全量原厂效果表平移」；⑩**听筒线数据集齐（11-30 深夜实测，挂候补后优化）**：听筒 = CS35L45 RCV amp（kalama-meizu.inc `cs35l45_rcv` 前缀），**主线 cs35l45 驱动自带 Amplifier Mode 控件**（enum {SPK,RCV}，SPK 模式 boost 开——**驱动侧零缺口，设备控件实测在册**：`RCV Amplifier Mode`/`RCV Analog PCM Volume`/`RCV Digital PCM Volume`/`RCV DACPCM Source`）；我方听筒小声真凶 = 音量栈（**非模式**：RCV 本就 SPK 模式）：RCV Digital 251(≈-39.5dB) vs SPK 409(0dB) + Analog 1(13dB) vs 3(19dB)——实测拉平（analog 3 + digital 409）**用户确认「听筒当扬声器」成**，唯满档微破音（调参起试点 = digital 350）；后测时输出跑到扬声器 = 裸 amixer 改控件与 pipewire/路由打架，**正式修法必须走 UCM**；stock 参照 = 129 施工图语义全对上（RCV DACPCM Source=ASP_RX1 / Amplifier Mode RCV(idle=SPK) / Gain 13dB / Volume 817-913）；运行时值**定谳调参 = RCV digital 375 / analog 3**（409 满档微破音且**随后输出跳扬声器 = RCV amp short-error protection 跳闸实锤**——pmaports `meizu-audio-route.sh` r30 历史注释在案：409-direct 触发保护，251/1 = 当年安全值；375 = 跳闸点下 8.5dB 余量）；**用户验收（11-30）**：音量足 / 微破音非满档问题 / 很舒服。**持久化已落地**：机侧 `/usr/lib/meizu20/meizu-audio-route.sh` 五处 pin 同改 + 服务重启护航生效（boot pin = 375/3，重启不再回退）+ pmaports `51be031` 同源 commit（HiFi.conf Speaker verb + route.sh；Earpiece verb 保持 251/1 保守档）——**UCM 不装（用户拍板 11-30：直驱 pin 架构无需；历史卡顿/杂音 = r41/r42 through-DSP 判词与 UCM 无涉）**；r91 bump 随下轮打包。**音频余项全部挂下会话**（用户拍板）：破音残余/保护余量评估、通话路由预埋（Voice 场景 RCV mode 251/1 stock 配方——真出声前置 = IMS+voice session 线未通）。
- **蓝牙 ✅ 收官（11-29 深夜实测）**：驱动链全通（hci_uart/btqca/btbcm 模块 Live + hci0 `REDACTED-MAC`）+ bluez active + Powered: yes（用户开关）+ 空口 8s 实扫见 8 设备（收发健康）+ journal 零 error；**端到端判词 = 用户此前实测鼠标/键盘/手柄/音频全正常**；配对库空 = r138 重刷常态（用时重配即可）。从「未验收」域移除，未驱动硬件面余 = 指纹（大件，qbt 驱动本体未定位）/IR ⓗ/NFC/视频编码 EVA/GNSS 判负挂起。
- **▶ 音频轮（11-30 → P1.5 12-01 收官，历史档）**：P0 真值审计三点仍有效（①stock 音频 techpack 源码在 `meizu20-m1/m2381-gki-modules-src`，gki-build 仓勿用 ②WCD9385/SWR 挂起档销案：stock `wcd-disabled=1` + swr-dmic 全 disabled ③DTS dai-link 必须贴 stock 形态）；**「mic 域 = TX 宏」判词已作废**（真形 = VA 宏，见上方收官块）。P1 流程雷仍有效 = fork 必须 commit 后再 build-kernel（tarball = git archive 分支 ref）。旧挂账三件：RCV 375/3 已落包；破音余量 / 通话预埋 → P2。

## 现态（2026-12-04 **音频 DSP 保护轮收尾（r178/#179）：BBPE 真凶已修；DSP 路径未验收；用户裁定不搞直驱/只对齐上游**）：
- **罗盘 = 自己算**（★关键翻案）：ADSP 的 SSC `rotv` 在本移植**偏约 69°**（实测同一时刻 rotv 24.5° vs 原始磁力计倾斜补偿 93.6°，用户两台参考机读 85/91）⇒ 弃用 rotv，改 **mag+accel 倾斜补偿**：`Bh = B - (B·ĝ)ĝ`，`heading = atan2(-Bh.x, Bh.y)`，25 Hz 原生、实测与参考机吻合（83~87°）。
- **渲染** = 8ms 墙钟 Timer + 角速度前馈 + 比例修正（`FrameAnimation` 在用户会话里**不触发**，r27-r31 冻盘事故）；**2D 表盘**（3D 倾斜版用户嫌丑已撤）；独立控件 `CompassDial.qml`（Canvas 刻度画一次 + 环形字母 + 固定指针）。
- **两支气泡水平仪**：左=竖直（pitch，气泡方向已翻正）、底=横（roll），**管长填满槽位 = 罗盘直径**、贴边、无文字。
- **GPS 开关已实证非摆设**：开 → MM `Enabled=70` 且 GGA 时间戳每 5s 前进（引擎在跑）；关 → `64`、GGA 冻结（引擎停）。位置 = MM `gps-nmea` 解析 GGA + 3s staleness（旧值不谎报）+ WGS-84/GCJ-02 双 datum。
- 在机 = **#182 + r181 + v133（读回 ada88603 ✓）+ mu-r178-a3f7a426 + device r107 + fw r5 + tools r45 + MM 1.25.95_git20261130-r2 + libqmi 20261115 + prox-guard active + iio 3.9-r8**（12-06 P5 双腿：r181 config 清理 + v133 initramfs 管线化版；12-05 启动链升级收官：Mu cmdline/initrd 交付 + root=UUID + 标准 UEFI BootManager；DSP 路径音质验收挂喇叭换件，**直驱只诊断且已立硬禁令**）。音频 P1.5 与非回归保持；残面 = DSP 路径上游对齐（卡 §0.4/§0.5）。**北斗星座分解 ✅ 12-06 午后收官**（见排面节距离传感块）。详见 `docs/gnss-compass-page-card-20261201.md`。
