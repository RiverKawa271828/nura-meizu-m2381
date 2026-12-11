#!/usr/bin/env bash
# readback.sh — 刷写后分区级读回对 sha（生成在设备 root shell 里跑的命令）
#
# 用法: readback.sh <boot_b_sha> <recovery_a_sha> [boot_b镜像字节数]
# 本脚本不直接连设备（通道形态多变），打印可在设备侧 root shell（nc :23
# devshell / ssh+sudo）原样粘贴的命令，dd 分区级读回 | sha256sum 对拍。
# 铁律：刷写时长不算证据，只看读回。
# ★boot_b 同层比对（2026-12-12 实锤）：分区 96 MiB 而 Mu 镜像仅 ~1.1 MB，
#   整分区 sha 永远对不上镜像（后段是历史残留）。必须传第三参 = 镜像字节数，
#   只读前段对拍：`readback.sh <sha> <sha> $(stat -c %s mu-rXXX.img)`。
set -euo pipefail
[ $# -ge 2 ] && [ $# -le 3 ] || { echo "用法: readback.sh <boot_b_sha256> <recovery_a_sha256> [boot_b镜像字节数]"; exit 2; }
B="$1"; R="$2"; N="${3:-}"
cat <<EOF
# —— 在设备 root shell 执行（busybox ash 兼容）——
# 分区名 → 设备节点映射每次启动可能漂移，先探明再 dd：
ls -l /dev/disk/by-partlabel/boot_b /dev/disk/by-partlabel/recovery_a

BB=\$(readlink -f /dev/disk/by-partlabel/boot_b)
RA=\$(readlink -f /dev/disk/by-partlabel/recovery_a)
SZ=\$(blockdev --getsize64 \$BB)

EOF
if [ -n "$N" ]; then
	cat <<EOF
head -c $N \$BB | sha256sum
# 期望前 8 位: ${B:0:8}（boot_b 前 $N 字节 = 镜像长度；分区共 \$SZ 字节，后段不作数）
EOF
else
	cat <<EOF
dd if=\$BB bs=4096 | sha256sum
# 期望前 8 位: ${B:0:8}
# ⚠未传镜像字节数：分区大于镜像时此行必然对不上，改传第三参重跑
EOF
fi
cat <<EOF

dd if=\$RA bs=4096 | sha256sum
# 期望前 8 位: ${R:0:8}

# 坑：ssh user 身份读 /dev 会得空 sha（权限）——必须 root shell。
EOF
echo "[i] 对上了 = 刷写成功；对不上 = 重刷该分区（FLASHING.md §3.6）"
