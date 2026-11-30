#!/system/bin/sh
# 08-voice-list-netmon.sh — Aicy 音色名单接口定位：设置页打开窗全量连接面采样
# 用法: sh 08-voice-list-netmon.sh   （启动后 40 秒窗内请打开 Aicy 音色设置页）
OUT=/data/local/tmp/forensics
D="$OUT/voice-list"
mkdir -p "$D"
date > "$D/meta.txt"

# 0) 基线（窗前连接面，供差分）
ss -tnp 2>/dev/null | sort -u > "$D/ss-baseline.txt"
logcat -c 2>/dev/null

# 1) 40 秒全量连接采样（0.5s 一次，不过滤进程——音色页可能由 settings/云服务发起）
: > "$D/ss-sample.txt"
i=0
while [ $i -lt 80 ]; do
	ss -tnp 2>/dev/null >> "$D/ss-sample.txt"
	sleep 0.5
	i=$((i+1))
done
sort -u "$D/ss-sample.txt" > "$D/ss-window.txt"

# 2) 窗内新连接 = 差分（去掉基线已存在的远端:端口对）
awk '{print $4"->"$5}' "$D/ss-baseline.txt" | sort -u > "$D/baseline-pairs.txt"
awk '{print $4"->"$5}' "$D/ss-window.txt" | sort -u > "$D/window-pairs.txt"
comm -13 "$D/baseline-pairs.txt" "$D/window-pairs.txt" > "$D/ss-new-pairs.txt"

# 3) logcat 全量（找 URL/接口线索）+ DNS 行
logcat -d > "$D/logcat-full.txt" 2>/dev/null
grep -iE "voice.meizu|voiceclone|voicelist|voice_list|getVoice|aicy.*voice|http" "$D/logcat-full.txt" \
	| grep -iE "url|host|request|api" > "$D/logcat-urls.txt" 2>/dev/null

echo "VOICE-LIST-DONE new-pairs=$(wc -l < $D/ss-new-pairs.txt) urls=$(wc -l < $D/logcat-urls.txt)"
