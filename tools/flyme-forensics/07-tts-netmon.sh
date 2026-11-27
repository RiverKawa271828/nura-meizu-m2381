#!/system/bin/sh
# 07-tts-netmon.sh — Aicy TTS 云/本地判定：播报窗网络连接 + logcat 双抓
# 用法: sh 07-tts-netmon.sh   （启动后 45 秒窗内请唤 Aicy 让它播报一句话）
OUT=/data/local/tmp/forensics
D="$OUT/tts-netmon"
mkdir -p "$D"
date > "$D/meta.txt"

# 0) 清 logcat + 记 PID 快照
logcat -c 2>/dev/null
pidof com.meizu.voiceassistant > "$D/pid-voiceassistant.txt" 2>/dev/null
pidof com.flyme.aicymanager > "$D/pid-aicymanager.txt" 2>/dev/null
pidof com.flyme.voiceinteract > "$D/pid-voiceinteract.txt" 2>/dev/null
cat "$D"/pid-*.txt > "$D/pids.txt"

# 1) 45 秒网络采样（ss 每 0.5s，抓三包进程的 TCP 连接）
: > "$D/ss-sample.txt"
i=0
while [ $i -lt 90 ]; do
	ss -tnp 2>/dev/null | grep -E "voiceassistant|aicymanager|voiceinteract" >> "$D/ss-sample.txt"
	sleep 0.5
	i=$((i+1))
done
sort -u "$D/ss-sample.txt" > "$D/ss-unique.txt"

# 2) logcat 全量（TTS/引擎/AIUI/aisound 关键行）
logcat -d > "$D/logcat-full.txt" 2>/dev/null
grep -iE "aisound|aiui|tts|synth|voice.*play|speaker" "$D/logcat-full.txt" \
	> "$D/logcat-tts.txt" 2>/dev/null

# 3) audio flinger 现场快照（若播报恰在窗口内）
dumpsys media.audio_flinger > "$D/audioflinger.txt" 2>/dev/null

echo "TTS-NETMON-DONE ss=$(wc -l < $D/ss-unique.txt) logcat-tts=$(wc -l < $D/logcat-tts.txt)"
