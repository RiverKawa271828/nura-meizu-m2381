#!/usr/bin/env bash
# device-audit.sh — 在机验收清单（固化 2026-12-06 转屏优化回归案）
#
# 背景：rootfs 重刷 = apk 侧全量回退到烤制时刻；upgrade 腿只补内核/device/fw，
# 其余本地包（iio/tools/libcamera 等）静默回退（12-06 实锤：iio 3.9-r8→r3，
# 旋屏优化丢失；modem-gnss 旧 unit 回魂重启环）。本脚本 = 重刷/大改后的一键验收。
#
# 判据（全只读，走 devsh 通道）：
#   1. 内核代际 #N == config REL_KERNEL_VER（#N = pkgrel+1 定律）
#   2. cmdline 含 nura.boot=1
#   3. 三主包 pkgrel == config REL_LINUX/DEVICE/FW_PKGREL
#   4. 其余本地包 installed rN == 本地仓最新 rN（自维护，不用抄版本号）
#   5. config ↔ 本地仓钉子对拍（防定版漂移）
#   6. iio 的 udev 和当前 init 对应子包 + 核验律（运行进程 exe md5 == 盘上）
#   7. fw 面件数（cirrus 6 件 + fast-switch txt 2 件）
#   8. 关键服务 active + failed==0 + modem-gnss 已禁
#   9. 音频 CSPL protection RUNNING 本 boot 在案
#
# 用法: script/device-audit.sh [--candidate]            # 人类可读表
#       退出码 0 = 全绿；1 = 有 FAIL（刷写/补装后复跑至全绿）
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT/config.sh"
DEVSH="python3 $ROOT/tools/devsh.py"
FAIL=0

say()  { printf '%-44s %s\n' "$1" "$2"; }
bad()  { printf '%-44s %s\n' "$1" "FAIL ($2)"; FAIL=1; }
ok()   { printf '%-44s %s\n' "$1" "PASS ($2)"; }
dq()   { $DEVSH --wait "${2:-15}" "$1" 2>/dev/null | grep -v '^\[iface='; }  # 滤 devsh 头行

case "${1:-}" in
	--candidate)
		# Candidate revisions come from the recipes. Keep release pins intact.
		recipe_rel() {
			local rev
			rev=$(sed -n 's/^pkgrel=\([0-9]*\)$/\1/p' "$PIN_PMAPORTS/device/downstream/$1/APKBUILD")
			[[ "$rev" =~ ^[0-9]+$ ]] || nura_die "无有效 pkgrel: $1"
			echo "$rev"
		}
		REL_LINUX_PKGREL=$(recipe_rel "$PKG_LINUX") || exit 1
		REL_DEVICE_PKGREL=$(recipe_rel "$PKG_DEVICE") || exit 1
		REL_FW_PKGREL=$(recipe_rel "$PKG_FIRMWARE") || exit 1
		REL_KERNEL_VER="#$((REL_LINUX_PKGREL + 1))"
		echo "== 在机验收（候选 APKBUILD + 本地仓）=="
		;;
	"") echo "== 在机验收（对照 config.sh + 本地仓）==" ;;
	*) echo "用法: $0 [--candidate]" >&2; exit 2 ;;
esac

if (( REL_DEVICE_PKGREL >= 125 )) && [[ -z ${NURA_SSH_TARGET:-} ]]; then
	nura_die "候选发行配置已移除 devshell，请先指定经认证的 NURA_SSH_TARGET"
fi

# ---- 1. 内核代际 ------------------------------------------------------
u=$(dq 'uname -v' | grep -o '#[0-9]*' | head -1)
[ "$u" = "$REL_KERNEL_VER" ] && ok "内核代际 uname -v" "$u" || bad "内核代际 uname -v" "got '$u', want $REL_KERNEL_VER"

# ---- 2. cmdline ------------------------------------------------------
if dq 'cat /proc/cmdline' | grep -q 'nura.boot=1'; then ok "cmdline nura.boot=1" "in"; else bad "cmdline nura.boot=1" "missing"; fi

# ---- 3-4. 包版本（主包按 config 钉；其余按本地仓最新）----------------
rel_of() {	# $1 = 包名 → 期望 rN
	case "$1" in
		linux-meizu-meizu20)   echo "r$REL_LINUX_PKGREL" ;;
		device-meizu-meizu20)  echo "r$REL_DEVICE_PKGREL" ;;
		firmware-meizu-meizu20) echo "r$REL_FW_PKGREL" ;;
		*) ls "$APK_DIR/$1"-[0-9]*.apk 2>/dev/null | sed 's/.*-\(r[0-9]*\)\.apk/\1/' | sort -V | tail -1 ;;
	esac
}
# apk policy refreshes remote indexes on a fresh boot. Read only the
# installed database, once, and never mistake repository versions for installed ones.
installed=$(dq "awk '/^P:/{p=substr(\$0,3)} /^V:/{print p,substr(\$0,3)}' /lib/apk/db/installed" 15)
installed_version() {
	awk -v name="$1" '$1==name {print $2}' <<<"$installed"
}
PKGS="linux-meizu-meizu20 device-meizu-meizu20 firmware-meizu-meizu20
      meizu20-tools iio-sensor-proxy libcamera libcamera-ipa hexagonrpcd
      modemmanager"
if [ "$REL_LINUX_PKGREL" -ge 200 ]; then
	PKGS="$PKGS 81voltd callaudiod libfprint"
	[ -z "$(installed_version plasma-mobile)" ] || PKGS="$PKGS neardevil"
	[ -z "$(installed_version gst-plugins-good)" ] || PKGS="$PKGS gst-iris-meizu20"
fi
for p in $PKGS; do
	want=$(rel_of "$p")
	got=$(installed_version "$p"); got=${got##*-}
	if [ -z "$want" ]; then bad "包 $p" "本地仓无 apk（先 build）"
	elif [ "$got" = "$want" ]; then ok "包 $p" "$got"
	else bad "包 $p" "installed '${got:-none}', want $want（apk add 本地仓补装）"; fi
done

# ---- 4.5 libqmi 版本地板（AFW 符号 floor；12-06 GPS 回归案）----------
# temp/modemmanager 的 AFW 补丁与 tools GUI 的 SV-info 直连都调
# set_client_string_id / set_client_type——20261005 快照没有这两个符号
# （MM 起不来 / GUI 动态链接死）。floor = 首个带符号的 20261115。
lq=$(installed_version libqmi)
if [ "$(printf '1.38.0_git20261115-r0\n%s\n' "$lq" | sort -V | tail -1)" = "$lq" ]; then
	ok "libqmi 版本地板（AFW 符号）" "$lq"
else
	bad "libqmi 版本地板（AFW 符号）" "installed '$lq', want >=1.38.0_git20261115（本地仓 cache_apk_aarch64 有件）"
fi

# ---- 5. config ↔ 本地仓钉子对拍 --------------------------------------
for pair in "device-meizu-meizu20:$REL_DEVICE_PKGREL" "linux-meizu-meizu20:$REL_LINUX_PKGREL" "firmware-meizu-meizu20:$REL_FW_PKGREL"; do
	p=${pair%%:*}; want="r${pair##*:}"
	repo=$(ls "$APK_DIR/$p"-*.apk 2>/dev/null | sed 's/.*-\(r[0-9]*\)\.apk/\1/' | sort -V | tail -1)
	[ "$repo" = "$want" ] && ok "期望版本↔本地仓 $p" "$repo" || bad "期望版本↔本地仓 $p" "repo=$repo, want=$want（定版漂移，三写未同步）"
done

# ---- 6. iio 子包 + 核验律 --------------------------------------------
miss=""
init=$(dq 'cat /proc/1/comm')
case "$init" in
	systemd) init_pkg=systemd ;;
	init|busybox|openrc-init) init_pkg=openrc ;;
	*) init_pkg= ;;
esac
if [ -n "$init_pkg" ]; then
	for s in "$init_pkg" udev; do
		[ -n "$(installed_version "iio-sensor-proxy-$s")" ] || miss="$miss $s"
	done
	[ -z "$miss" ] && ok "iio 子包齐装" "$init_pkg/udev" || bad "iio 子包齐装" "缺:$miss"
else
	bad "iio 子包齐装" "无法识别 PID 1: ${init:-无结果}"
fi
md5out=$(dq 'PID=$(pgrep -f "libexec/iio-sensor-proxy" | head -1); md5sum /proc/$PID/exe /usr/libexec/iio-sensor-proxy 2>/dev/null' | grep -oE '^[0-9a-f]{32}')
nline=$(echo "$md5out" | grep -c .); nuniq=$(echo "$md5out" | sort -u | wc -l)
[ "$nline" = "2" ] && [ "$nuniq" = "1" ] && ok "iio 核验律（运行 exe==盘上）" "md5 同 ×2" || bad "iio 核验律（运行 exe==盘上）" "lines=$nline uniq=$nuniq（升级未重启进程，apk trigger 失效？）"

# ---- 7. fw 面件数 ----------------------------------------------------
n=$(dq 'ls /lib/firmware/cirrus/ 2>/dev/null | wc -l; ls /lib/firmware/spk-music.txt /lib/firmware/rcv-music.txt 2>/dev/null | wc -l')
c=$(echo "$n" | head -1); t=$(echo "$n" | tail -1)
[ "$c" = "6" ] && ok "fw cirrus 件数" "6" || bad "fw cirrus 件数" "got $c, want 6"
[ "$t" = "2" ] && ok "fw fast-switch txt" "spk+rcv" || bad "fw fast-switch txt" "got $t, want 2"

# ---- 8. 服务面 -------------------------------------------------------
if (( REL_DEVICE_PKGREL >= 125 )); then
	if dq 'for phy in /sys/class/ieee80211/phy*; do case "$(readlink -f "$phy")" in */1c00000.pcie/*) LC_ALL=C iw phy "${phy##*/}" wowlan show;; esac; done' | grep -F 'wake up on magic packet' >/dev/null; then
		ok "WoWLAN" "magic-packet"
	else
		bad "WoWLAN" "未读到机内无线网卡唤醒设置"
	fi
fi
dead=""
units=(ModemManager iio-sensor-proxy meizu-audio-route ringlight-sensor)
if (( REL_DEVICE_PKGREL < 125 )); then units+=(meizu-wowlan); else units+=(meizu-sim-watch meizu-net-standby); fi
for u2 in "${units[@]}"; do
	[ "$(dq "systemctl is-active $u2" 4 | tail -1)" = "active" ] || dead="$dead $u2"
done
[ -z "$dead" ] && ok "关键服务 active" "MM/proxy/route/ringlight" || bad "关键服务 active" "非 active:$dead"
nf=$(dq 'systemctl --failed --no-legend | wc -l' | tail -1)
[ "$nf" = "0" ] && ok "failed 单元" "0" || bad "failed 单元" "count=$nf"
pg=$(dq 'busctl get-property net.hadess.SensorProxy /net/hadess/SensorProxy net.hadess.SensorProxy HasProximity' 8 | tail -1)
pg=${pg#b }
[ "$pg" = "true" ] && ok "距离传感器在役（SensorProxy HasProximity）" "true" || bad "距离传感器在役（SensorProxy HasProximity）" "'$pg'（r52 起口袋熄屏归 shell/桌面栈，工具侧只要求传感器驱动在役）"
gn=$(dq 'systemctl is-enabled modem-gnss' 8 | tail -1)
[ "$gn" != "enabled" ] && ok "modem-gnss 已禁" "$gn" || bad "modem-gnss 已禁" "enabled（r96 判词要求禁；preset 升级路径不重放，手工 disable+mask）"

# ---- 9. 音频 CSPL RUNNING 本 boot 在案 -------------------------------
if dq 'journalctl -b --no-pager -u meizu-audio-route' | grep -q 'CSPL protection RUNNING'; then
	ok "音频 CSPL protection RUNNING" "本 boot journal 在案"
else
	bad "音频 CSPL protection RUNNING" "本 boot 未见（route 失败或未跑完，看 journalctl -u meizu-audio-route）"
fi

# BusyBox test -w can miss ACLs. Open the actual nodes as the active user.
camera_access=$(dq 'session=$(loginctl show-seat seat0 -p ActiveSession --value)
[ -n "$session" ] || exit 1
name=$(loginctl show-session "$session" -p Name --value)
[ -n "$name" ] && [ "$(id -u "$name")" != 0 ] || exit 1
runuser -u "$name" -- sh -c "exec 3<>/dev/dma_heap/system 4<>/dev/media0 5<>/dev/video0; echo OK"' 8 | tail -1)
[ "$camera_access" = OK ] && ok "相机节点访问" "活动用户可打开 media/video/system heap" || bad "相机节点访问" "检查活动会话与 DMA heap 权限"

echo "== 结论 =="
if [ "$FAIL" = 0 ]; then
	echo "全绿 ✅ — 在机态与钉子一致"
else
	echo "有 FAIL ❌ — 修复后复跑（补装 = devsh 'apk add --no-network /tmp/<apk>'；本地仓件名见上）"
fi
exit "$FAIL"
