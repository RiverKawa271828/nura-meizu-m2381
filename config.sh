#!/usr/bin/env bash
# nura-meizu-m2381 — 全局钉子（唯一定位点）
#
# 东西搬家只改这里。Phase-2（公开发布）时把 PIN_*_GIT 换成公共 URL，
# setup.sh 即可在任何机器复刻本布局；本机阶段 PIN_*_GIT 留空 = 用本地路径。
#
# 本文件只被 source，不直接执行。

# ---- 工作区 ----
# ★布局 v3（2026-10-13 用户拍板）：源码树全部保持独立仓库（多设备共享/通用基建），
#   零物理内聚——nura = 控制面（本钉子表 + script/ + docs/ + artifacts/），
#   他机/CI 复刻 = setup.sh --clone 按 PIN_*_GIT 远端重建（每树皆有公共远端）。
NURA_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# 源树工作区根（export NURA_WORK=/path 或改下行默认）；默认 = ~/work。
# 沙箱注意：沙箱 HOME ≠ 宿主 HOME，沙箱里跑依赖源树钉子的脚本须 export
# NURA_WORK=<宿主工作区根>（systemd-run 重入单元内 HOME 正确，自愈）。
NURA_WORK="${NURA_WORK:-$HOME/work}"

# ---- 源码树（独立仓库，本地现役路径；公共 clone URL 见下方 PIN_*_GIT）----
PIN_LINUX_DIR="${NURA_LINUX_DIR:-$NURA_WORK/linux-mobile-ports}"          # fork 内核树（★独立多设备树，勿搬进本仓）
PIN_LINUX_BRANCH="meizu20-t4b"
PIN_MU_DIR="${NURA_MU_DIR:-$NURA_WORK/meizu20/mu-uefi/Mu-Silicium-new}"   # Mu 树（独立多设备树）
PIN_MU_BRANCH="meizu20-mars-port"
PIN_PMAPORTS="${NURA_PMAPORTS_DIR:-$NURA_WORK/pmos_linux/pmos/pmaports}"  # pmaports fork（K30+魅族多设备包源）
PIN_PMAPORTS_BRANCH="meizu20"   # 11-27 由 phoenix 改名（phoenix = K30 代号化石，K30 已退役；远端默认已切+旧名已删）
PIN_PMB_WRAPPER="${NURA_PMB_WRAPPER:-$NURA_ROOT/script/pmbootstrap-meizu.sh}"  # 已收编本仓
PMB_CHECKOUT="${NURA_PMB_CHECKOUT:-$NURA_WORK/pmos_linux/pmos/pmbootstrap}"    # 官方 pmbootstrap（setup.sh --clone 补齐；通用工具独立树）
PMB_WORK="${NURA_PMB_WORK:-$NURA_WORK/pmos_linux/pmos/.pmbootstrap}"           # work dir（K30 已退役 10-09；单设备线独占，防本机并发即可）
PIN_TOOLS="${NURA_TOOLS_DIR:-$NURA_ROOT/tools}"                                # make-esp-recovery.sh / devsh 三件 / svprobe.c（已收编本仓；status-led 旧位只剩指路）
PIN_MEIZU20_TOOLS_DIR="${NURA_MEIZU20_TOOLS_DIR:-$NURA_WORK/meizu20-tools}"    # 机型工具独立仓（2026-12-06 拆仓方案 C：环形灯/GUI/prox-guard 全树；打包 = pmaports meizu20-tools APKBUILD 钉其 Release tarball）

# ---- 公共仓 URL（Phase-2；setup.sh --clone 按此摆位，空 = 不启用）----
PIN_LINUX_GIT="https://github.com/RiverKawa271828/linux-mobile-ports"        # fork torvalds/linux → 推分支 meizu20-t4b（基点 58785836 = 主线 7.3 merge window，只传 79 个增量 commit）
PIN_MU_GIT="https://github.com/RiverKawa271828/Mu-Silicium"                  # fork Project-Silicium/Mu-Silicium → 推分支 meizu20-mars-port
PIN_MU_BINARIES_GIT="https://github.com/RiverKawa271828/Device-Binaries"     # 已建 fork；main 已强推至钉住的 036ba9f7（= silime「mars: Initial support」，10-07 推送窗口）
PIN_PMAPORTS_GIT="https://github.com/RiverKawa271828/pmaports"               # 已建独立仓（10-07 推送窗口；pmOS 官方在 GitLab，GitHub 无镜像 fork 可用）；分支 11-27 phoenix→meizu20
PIN_MEIZU20_TOOLS_GIT="https://github.com/RiverKawa271828/meizu20-tools"     # 机型工具独立仓（12-06 拆仓方案 C；master；发布 = script/release.sh 一条龙 tag+Release tarball）

# ---- Release（Phase-2；setup.sh --fetch-release 按此拉现役件/锚三件）----
PIN_RELEASE_BASE="https://github.com/RiverKawa271828/nura-meizu-m2381/releases/download/r184"  # 发布面（2026-12-10 r184 上线 = 8 件制：双 UI rootfs[plasma-mobile 3bdef7de / phosh bb202cd3] + mu cc32bfb8 + ESP v136 gz c92ea6e0 + fw tarball 97d7b489[与 r131 期字节全同：r5 的 spk/rcv txt 是独立 source 件，tarball 未重打] + linux r184 apk 8cf7701b + upgrade-r184.zip e27c773b；CI run 48343888300 六跑通关，tag r184→501db0a；r131 = 上一发布面；fw tarball 与现役 APKBUILD sha512 507b6119 同件（双算法哈希），下轮 CI 免种子草稿；大件上传验收 = gzip -t + 资产字节数逐件对拍[CI 内建]，发布真值 = SHA256SUMS]）

# ---- 包身份 ----
# 实机候选 7.4-r200 / #201 / ESP v138，REL_* 仍指公开 r184。
PKGVER="7.4"
PIN_LINUX_COMMIT="5d8c9f2b9a2f0097580f6e97e8babde2828e1496"
PKG_LINUX="linux-meizu-meizu20"
PKG_DEVICE="device-meizu-meizu20"
PKG_FIRMWARE="firmware-meizu-meizu20"
APK_DIR="${NURA_APK_DIR:-$PMB_WORK/packages/edge/aarch64}"   # 随 PMB_WORK 推导（CI 重定向 /mnt 时自动跟随）

# ---- 现役版本（随每个发布轮更新）----
REL_LINUX_PKGREL="184"     # ★r184（2026-12-09，fork tip 198938488d30）：①CONFIG_CMDLINE 摘四项早期功耗锁（clk_ignore_unused/pd_ignore_unused/双 inert icc*qos_disable），拔线零触点灭屏待机 575.8→501.5mW（−74.3mW/−12.9%），s2idle 30s 与全项回归零异常 ②leds-sy7808.c 修 probe of_node_put() refcount underflow（fd58d6a5d2d1，dmesg 报错清零）③leds-sy7808.c 加 sysfs ramp_ms 渐变引擎（399afd077d13+198938488d30：3×三通道微步+对称伽马 u² 曲线，默认 0=原行为，hrtimer 仅过渡期跑/稳态 0 唤醒，眼判通过）；DTB 95e0d659 不变免重编 Mu；apk sha8 ed6d5125；上机 #185 全绿（r182 = SM8550 特化瘦身 236→26.39 MiB）
REL_DEVICE_PKGREL="116"    # ★r116（2026-12-12）= meizu-audio-route.sh CAL 哨兵假阳性修复（r104 起期望串 0x%08x 与控件四字节串永不匹配 → 开机后前 ~10 分钟内放音即误报 SEL decayed 并把 SPK 保护 DSP 拆 3 秒重启；修 = be4 + 校准失败显形）；r115（12-12）= ①UCM Earpiece verb 251/1→375/3 ②Mic1/Mic2 双单声道（DEC1 镜像 DEC0）③meizu-wowlan 摘 wlan0 设备单元依赖（全新 rootfs 开机 102→36.6s）；r115 音频面 Nura 侧复测 ✅，听筒限幅/录音增益待用户（docs/audio-boot-r115-card-20261212.md §6/§8）；r113 = cpuidle A/B v3 裁决收口（拔线态 15min 长窗×2：menu 575.8mW vs teo 589.9mW，teo 无优势 → 维持 menu 默认，脚本只写保险；uclamp.min=15 待机代价 ≈+20mW < 50mW 容忍带保留）；r112 = 功耗软配置轮收口（r108 开机提速[桌面 2m38→26.4s]+r109-r110 meizu-power-config+r111-r112 zram 摘除）；r107 = DACPCM=DSP_TX1；更早留档
REL_FW_PKGREL="5"          # r5 = + spk-music.txt/rcv-music.txt（stock HAL fast use case 参数）；r4 = 11-19 蜂窝复燃（+modem_pr；已随 r131 发布）
REL_MU_IMG="$NURA_ROOT/artifacts/mu-r178-a3f7a426.img"     # ★2026-12-05 启动链升级 = Mu 上游同步（merge 147965d）+ nura 配置引导（cmdline/initrd/LoadFile2）+ 标准 UEFI BootManager（Boot Manager 首项 + 每配置条目一个 Boot####）；在机 boot_b readback a3f7a426 ✓；默认自动启动 + 音量上进标准 BootManager；旧在机 mu-r173-a4d74857 = 回滚锚（无 nura 链）；mu-rescue-txoff-469a7708 = 诊断件
REL_ESP_IMG="$NURA_ROOT/artifacts/esp-recovery-v136.img.gz"  # ★v136 = r184 定版内核（vmlinuz-efi sha 7bde1c45）+ boot.conf 双条目（主条目 root=UUID=32e82d30-… 且已摘四项早期功耗锁，TD-09 语义保持）+ initramfs（管线产物 793efde8）；裸 22ebd474（2026-12-09 recovery_a dd 读回精确命中）/ gz b96a6152；v134 = r182 次锚（裸 c8fb0a0b）；v133 = r181（裸 ada88603）；v130 = 启动链升级版（裸 926b0edd）；v122 = 旧链锚
REL_KERNEL_VER="#185"      # 期望代际（pkgrel+1 ⇒ r184 → #185）

# ---- 回滚锚 ----
# 已删（2026-10-13 用户拍板：T 时代旧版 bug 多，不再回滚）；rollback.sh 一并删除。
# 救砖路径唯一 = flash-batch.sh 重刷现役三件（boot_b mu-r69 + recovery_a v65 + r84 rootfs）。

# ---- 设备通道 ----
DEV_IP="172.16.42.1"
DEV_USER="user"
DEV_PASS="1234"

nura_die() { echo "FATAL: $*" >&2; exit 1; }
nura_require() { [ -e "$1" ] || nura_die "钉子失效：$1 不存在（改 config.sh）"; }
nura_precheck() {
	nura_require "$PIN_LINUX_DIR"; nura_require "$PIN_MU_DIR"
	nura_require "$PIN_PMAPORTS";  nura_require "$PIN_PMB_WRAPPER"
	nura_require "$PIN_TOOLS"
	nura_require "$PIN_MEIZU20_TOOLS_DIR"
}
