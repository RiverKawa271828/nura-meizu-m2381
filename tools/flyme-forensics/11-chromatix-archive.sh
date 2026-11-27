#!/system/bin/sh
# 11-chromatix-archive.sh — /vendor/etc/camera 全量归档（A 件发灰调参 stock 参照）
# 用法: sh 11-chromatix-archive.sh
# 取证卡: docs/flyme-forensics-card-20261129.md §W-2.5
OUT=/data/local/tmp/forensics
mkdir -p "$OUT"

# 1) 整目录 tar.gz（chromatix/tuning XML + flash 电流配置同源）
tar cf - /vendor/etc/camera 2>/dev/null | gzip > "$OUT/vendor-camera-cfg.tar.gz"
SZ=$(wc -c < "$OUT/vendor-camera-cfg.tar.gz")
echo "archive-bytes=$SZ" > "$OUT/chromatix-meta.txt"

# 2) 清单（防半截流判读：tar -t 校验 + 逐文件列表）
tar tzf "$OUT/vendor-camera-cfg.tar.gz" > "$OUT/chromatix-listing.txt" 2>/dev/null
N=$(wc -l < "$OUT/chromatix-listing.txt")
echo "listing-count=$N" >> "$OUT/chromatix-meta.txt"

# 3) 闪光电流速查（W-2.4 直接回答「电流多大」）
grep -rinE "torch|flash" /vendor/etc/camera 2>/dev/null | grep -iE "current|ma\b|mA" \
	> "$OUT/flash-current-grep.txt" 2>/dev/null

# 4) 大小完整性自检（gzip -t 等价 = 第二次解包校验）
if tar tzf "$OUT/vendor-camera-cfg.tar.gz" >/dev/null 2>&1; then
	echo "integrity=OK" >> "$OUT/chromatix-meta.txt"
else
	echo "integrity=FAIL" >> "$OUT/chromatix-meta.txt"
fi

echo "CHROMATIX-ARCHIVE-DONE bytes=$SZ files=$N"
