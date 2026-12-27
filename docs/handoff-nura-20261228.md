# r200 整包接续 · 2026-12-28

用户要求本轮收尾，下个会话继续。**未推送、未创建发布草稿、未启动云构建**。同一条最新版持续更新，下载仍为 r184。用户已授权验收通过后推送、云构建并发布，云端结果不回填仓库。不要再清空手机。

## 从这里继续

1. 先读 [实机记录](../MANIFEST.md)。本机 Plasma r200 #201 / ESP v139 / device r120 加向导 QML 现场修复。用户确认桌面触控、信号稳定及向导恢复，其余交互项沿用前轮实测。Wi-Fi 与蜂窝最终均 connected。没有新增贴耳熄屏逻辑，按用户决定仅保留原生支持。
2. pmaports `8ea51869` 已构建 device r121，APK 内 .trigger 与配方逐字节一致。未安装 r121，未重打含 r121 的根镜像。用 devpush 校验后在设备上以 `apk add --no-network /tmp/device-meizu-meizu20-1-r121.apk` 安装，核对版本、触发器、向导文件与审计。勿再用 apk policy 读取首启版本。新审计直接读安装数据库。升级前后确认通话空闲。
3. 先保留 v139 对应的本地 r120 根镜像，再从干净 chroot 重打 r121 Plasma，按[管线](PIPELINE.md)用新编号配对验证。用 debugfs 核对向导页面 **SHA-256 e9c3b9b0f4ad7cbdf0912225dd213890f106333e026e3c5a75b01cae84073bf2**。未修版本前缀 7d1e939b。r121 只对已知页面哈希替换事件处理器，实机已有修复会跳过，故必须查新镜像。检查锁屏 meizuFingerprintRing、Iris 和 NearDevil 包归属。验收后同步 REL_DEVICE_PKGREL。RTC 和电源键唤醒本轮未复测，挂睡期间勿拔线。
4. 云工作流为本轮草稿，仅做过 YAML 和 shell 语法检查。核对源码可获取性、冷仓、每个 UI 独立 ESP、上传验收。pmaports 工作树仍有大量其他移植变动，禁止整树提交。三仓只推已审提交，pmaports 显式 github/meizu20，工具箱 9cc9008 和本仓各自 master。内核 5d8c9f2b9a2f 已在远端。Mu 用验过的 1ad82a74，勿推 Mu 脏树。宿主用户单元中 gh 已登录。先用 ls-remote 复核，再按授权推送。
5. 本地 `artifacts/r200-inputs.tar.gz` 已保存，整包 SHA-256 66111a2b484d4d9807f82102977183daa0041f060d9df204bb30ebc774fbe0cb。六件设备文件经用户授权可公开，随构建资产分发，原件不进 Git。另含 Mu 和两个固定源码归档。先创建指向已推提交的 r200 草稿并上传此包，工作流 inputs_tag=r200。固件种子从 r184 获取（97d7b489），本地 artifacts 旧同名文件不匹配，勿误取。云构建通过后检查 SHA256SUMS 与全部资产，写发布说明再公开。禁止删除已有公开版本。

## 首启问题

向导进程开机后请求激活同一 APN 共 158 次，NetworkManager 报 new-activation，界面同时报 Operation already in progress。修复仅让手动切换数据开关和点击其他 APN 发出请求。现场用同一触发器改页面并重启向导，新进程重复激活为零，用户确认恢复。不改运营商参数和自动联网配置。
