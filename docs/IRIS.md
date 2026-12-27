# Iris 视频编解码验证记录

2026-12-28，r200 #201，普通桌面用户，无临时插件优先级设置。按 sysfs 名称确认 qcom-iris-decoder 和 qcom-iris-encoder，本次分别为 video0 和 video1。

- 编码用 GStreamer videotestsrc 的 ball，NV12、1280×720、30 fps、60 帧，分别经 v4l2h264enc 或 v4l2h265enc、对应 parser 和 mp4mux 写文件。两份 MP4 拉回宿主后 SHA-256 一致，ffprobe -count_frames 各解出 60 帧，时长均为 2 秒。无需另移植 EVA 即可完成这两种编码。
- 解码用 filesrc → decodebin → fakesink sync=false。两份 MP4 各输出 60 帧。另用宿主 FFmpeg testsrc2 同规格生成 libvpx-vp9 和 libaom-av1 WebM（-cpu-used 8 -g 30 -crf 34 -b:v 0）。四路均自动选中 v4l2 解码器，输出 DMABuf NV12，收到 EOS。
- 首帧修复已安装。pmaports `bde7c814` 的 `gst-iris-meizu20-1.28.10-r0` 只替换 GStreamer 的 video4linux2 插件。机上 APK SHA-256 前缀 128d44d8，插件 e9c4fd54。原插件备份在 /var/lib/nura-iris。未改内核和固件。整包由 build-device 预编，apk 在设备包与 gst-plugins-good 同时在场时自动选入，完整镜像待验。升级 GStreamer 大版本前须重新检查补丁和依赖。
- 修复前 VP9/AV1 都是 59/60。Iris 固件给 VP9 先返回无数据、无错误指示的空输出，随后才返回有效关键帧。驱动将空输出标为 ERROR 并清零时间戳，GStreamer 按秒字段误删第 0 帧。插件对 Iris 解码器的空、零时间戳、非 LAST 错误输出先回收再取帧，避免扩成全黑首帧。AV1 则是单独提交 av1C 时固件报告 NO_OUTPUT 和 DATA_CORRUPT。仅当首个时间单元已完整包含相同配置字节时跳过重复提交。保留输入错误处理。
- 安装后普通用户默认 decodebin 四路均 60/60，显式硬解管线逐帧 PTS 与输入一致。各片按帧拼接可见 NV12 数据，SHA-256 与宿主 FFmpeg 软解一致（VP9 ed31e143，AV1 62210ea7，H.264 3f62dc8b，HEVC 15627323）。两种硬编复验各 60 帧。临时探针与机上测试文件已清理。
- 追加 1920×1080 60 fps、3840×2160 30/60 fps，每片 2 秒、8 位。宿主 testsrc2 分别经 libx264、libx265、libvpx-vp9、libaom-av1 编码，手机默认 decodebin 均选 V4L2。12 片各输出 120、60 或 120 帧，按帧拼接可见 NV12 的 SHA-256 均与 FFmpeg 软解一致。4K60 无同步、无哈希的解码管线从启动到 EOS 分别用时 0.351、0.328、0.658、0.627 秒。
- 同三档用 ball 生成并硬编 H.264、HEVC，六份 MP4 均由宿主 ffprobe 解出预期帧数、帧率与时长。4K60 在线生成并编码用时 3.21、3.30 秒，单独生成用时 3.19 秒。改用 12 帧预生成 NV12 循环送入 appsrc，120 帧编码封装分别用时 0.626、0.601 秒，拉回各解出 120 帧。
- 测试为合成短片、无头管线。未验持续实时性能、屏上播放、相机录像、录屏、音画同步或 10 位 HDR。
