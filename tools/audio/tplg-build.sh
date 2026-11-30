#!/usr/bin/env bash
# tplg-build.sh — AudioReach 拓扑构建（宿主 m4 → 机侧 alsatplg → 拉回 bin）
#
# 用法: tplg-build.sh [m4 文件]        # 缺省 = meizu20.m4 同目录的规范版
#
# 为什么要在机侧编：宿主沙箱/开发机常常没有 alsatplg（本机实测缺），
# 而设备上必带（alsatplg 1.2.16）。本轮（11-30）定型的两段式通道：
#   宿主 m4 -I <audioreach-topology> → conf → base64 单行推机 → alsatplg 编 →
#   base64 拉回 bin + roundtrip 反编译（对拍 intf 值用）。
#
# 判读要点：
#   - "undefined source widget/stream '<BE> Capture'" / "undefined sink ..." 是
#     **旧构建同款的良性噪音**（warn.txt 在档）——只要 bin 产出且大小合理即可。
#   - "failed to write data -5 / I/O error" = 真失败：多半是残留死图
#     （如 MM2/RX0 无对应 DTS 链 → 卡重探 -22 整卡失败，11-30 实证）。
#   - 验尸 bin：roundtrip.conf 里 device<N>.codec_dma_tx1 的
#     AR_TKN_U32_MODULE_HW_IF_TYPE / HW_IF_IDX（1/4 = RXTX/TX3，3/1 = VA/TX0）。
#
# 环境：需要 devsh.py（USB NCM 通道，172.16.42.1:23）
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
DEVSH="${DEVSH:-$HERE/../devsh.py}"
TOPO="${TOPO:-$HOME/work/meizu20/meizu20-m1/audio-topology}"
M4="${1:-$TOPO/meizu20.m4}"
OUTBIN="${OUTBIN:-$TOPO/MEIZU20-tplg.bin}"
OUTRT="${OUTRT:-$TOPO/roundtrip.conf}"

[ -f "$M4" ] || { echo "m4 不存在: $M4"; exit 2; }
[ -f "$TOPO/audioreach-topology/audioreach/audioreach.m4" ] || { echo "audioreach-topology 不在 $TOPO"; exit 2; }

echo "[1/4] m4 展开"
m4 -I "$TOPO/audioreach-topology" "$M4" > /tmp/tplg-build.conf
echo "     conf $(wc -c < /tmp/tplg-build.conf) bytes"

echo "[2/4] 推机"
B64=$(base64 -w0 /tmp/tplg-build.conf)
python3 "$DEVSH" "echo $B64 | base64 -d > /tmp/tplg-build.conf; wc -c /tmp/tplg-build.conf" | tail -1

echo "[3/4] 机侧 alsatplg"
python3 "$DEVSH" 'rm -f /tmp/tplg-build.bin; alsatplg -c /tmp/tplg-build.conf -o /tmp/tplg-build.bin 2>&1 | grep -vE "undefined (source|sink) widget" | tail -3; ls -la /tmp/tplg-build.bin; alsatplg -d /tmp/tplg-build.bin -o /tmp/tplg-build.rt.conf >/dev/null 2>&1 && echo rt-ok' | tail -4

echo "[4/4] 拉回"
python3 "$DEVSH" 'base64 /tmp/tplg-build.bin' 2>/dev/null | grep -E "^[A-Za-z0-9+/=]+$" | tr -d '\n' | base64 -d > "$OUTBIN"
python3 "$DEVSH" 'base64 /tmp/tplg-build.rt.conf' 2>/dev/null | grep -E "^[A-Za-z0-9+/=]+$" | tr -d '\n' | base64 -d > "$OUTRT"
echo "     bin: $OUTBIN ($(stat -c%s "$OUTBIN") bytes, sha256 $(sha256sum "$OUTBIN" | cut -c1-8))"
echo "     rt : $OUTRT"
echo "[*] intf 对拍："
awk '/codec_dma_tx1_tuples/,/^}/' "$OUTRT" | grep -E "HW_IF_TYPE|HW_IF_IDX" | sed 's/^/     /'
echo "[*] 装机（可选，需 reboot 生效）："
echo "     cp $OUTBIN /usr/lib/firmware/qcom/sm8550/MEIZU20-tplg.bin   # 在设备上执行"
