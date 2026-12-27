# 构建与验收

Linux 7.4 起，先生成根镜像，再制作与它配套的 ESP。每份根镜像都有自己的 UUID。即使同一天使用同一个内核构建 Plasma 和 Phosh，也要分别配对。

## 依赖与输入

在本仓根目录设置 `export NURA_WORK="$(dirname "$PWD")"`，运行 `script/setup.sh`。空宿主使用 `script/setup.sh --clone` 获取各源码树。路径、内核提交和包名见 [config.sh](../config.sh)。构建前阅读[冷仓注意事项](CI-PITFALLS.md)。

| 输入 | 核对方式 |
|---|---|
| 内核 | 从指定提交导出，按 pmaports APKBUILD 的顺序核验 tarball、配置和补丁。修改源码后先提交，再用 `build-kernel.sh --bump` |
| 固件 | 将发布件 `firmware-meizu-meizu20.tar.gz` 放进 pmaports 的 device/downstream/firmware-meizu-meizu20，核验 APKBUILD 的 SHA-512 |
| r200 附加输入 | `script/prepare-r200.sh r200-inputs.tar.gz` 核对整包和[逐件哈希](../script/r200-inputs.sha256)，装入指纹程序与固件、语音图和校准、工具箱与 NearDevil 源码包、已验 Mu |
| 救援树 | 本轮沿用 Mu 1ad82a74。由 `script/check-meizu20-mu-dtb.py` 检查内置 FdtBlob。禁止用主项 DTB 覆盖它 |

设备状态、指纹模板、原始分区读回、照片及录音不得进入输入包。已授权的六件设备文件只随构建资产分发，源码仓只放配方与校验值。

## 本机构建

pmbootstrap 工作目录只能有一个作业。通过宿主 systemd 用户单元执行，逐步确认单元退出成功和新产物落盘。以下示例在源码、固件和工具链就绪后使用。若内核未变且已验同版 APK，可复用。

```bash
export NURA_WORK="$(dirname "$PWD")"
script/setup.sh
script/build-kernel.sh
script/build-device.sh
script/pmbootstrap-meizu.sh -y zap
NURA_UI=plasma-mobile script/build-rootfs.sh
```

`zap` 清理旧 chroot，保留包缓存。绝不手删 chroot。根镜像必须是单分区裸 ext4。脚本从镜像读取 apk 数据库，核对内核、设备、固件、相机、指纹、通话和工具版本。Plasma 还须有 NearDevil 和 Iris。

## 配对

选一个未使用的 ESP 编号。下面以本地 v139 为例，最后一个参数是数字。脚本拒绝覆盖现有文件。

```bash
script/pair-rootfs.sh artifacts/meizu-meizu20-plasma-mobile-local.img \
  artifacts/mu-r200-1ad82a74.img 139
```

脚本提取根镜像 UUID 与 /boot/initramfs，从同版内核 APK 取 EFI 和主项 DTB，制作 FAT ESP 后执行 `verify.sh`。它会比较 APK、根镜像和 ESP 的 EFI、设备树、initramfs，检查模块、主项参数和救援项。救援项没有外加命令行和 initrd。

## 装机与发布

按[刷机教程](FLASHING.md)核对活动槽、授权和分区。重装后检查启动参数、桌面、模块来源、包版本、系统服务和插件归属，运行 `script/device-audit.sh --candidate`。用户可见的功能按[清单](../MANIFEST.md)另验。

云端通过手动工作流构建，先生成草稿。每个桌面只用对应的 ESP。逐件核对文件名、字节数、SHA-256 和 gzip 完整性后再发布。云端构建产生的哈希不能由本地值代替。历史 r184 升级包仅适用于当时的启动布局。
