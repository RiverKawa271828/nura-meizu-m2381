# 构建与验收

> [r207 候选](MARATHON-BACKPORT.md) 已在包源升版。先跑 `script/test-backport.sh`，安装提供 fdtget 的 device-tree-compiler。首次构建直接运行 `script/build-kernel.sh`，不要重复 --bump。全新根配套 ESP v153。云端需先能取得本地固定提交。下文的 v152 对应 r206。

Linux 7.4 起，先生成根镜像，再制作与它配套的 ESP。r206 云构建按 r184 的交付方式提供一个 ESP 和两个可选桌面。每次构建生成一个新 UUID，临时 pmbootstrap 补丁只在格式化 pmOS_root 镜像时传入该 UUID。Plasma Mobile 和 Phosh 在两次 zap 后分别构建，核对各自的 fstab 和桌面包。由 Plasma 根制作 v152，Phosh 根也必须通过同一 ESP 的完整校验。两份镜像只能择一安装。本地独立构建仍须单独配对。

## r207 起的候选分发格式

保留原来的内核和设备包构建。云端为两个根指定同一轮随机 UUID，分别验证它们的 EFI、DTB 和 initramfs 与共用 ESP 一致。根镜像写入 `/usr/lib/nura-release`，第一行为 `NURA_M2381=00000207`，第二行为 `DESKTOP=plasma-mobile` 或 `DESKTOP=phosh`。版本号取内核包修订号，同一修订号重打包不能用于升级。镜像检查还核对 APK 数据库、systemd 服务清单、工具箱页面和更新器源码。

`script/package-nura.py` 接收空缺的目标目录、统一前缀、Mu 原件、内部压缩 ESP 及已配对的裸根。每个 ZIP 只含同名去掉 .zip 的单个文件。Mu 和 ESP 直接存放，根用 zstd -10 压缩。发布目录只放四个 ZIP 和 SHA256SUMS。内核 APK 是中间件，固件种子沿用 r184，r200-inputs.tar.gz 取自 r206，历史附件不得删除。发布新版本时不要把构建输入的来源改成缺少这些文件的新标签。

共用后端由 Marathon 维护。pmaports 工具箱包固定六个原始文件及提交号，构建时执行 `build.py --profile nura`。用 `script/sync-meizu20-updater.py MARATHON_DIR TOOLBOX_APORT` 逐字节核验，只有显式指定 `--import-commit` 才导入新提交。导入后重跑上游离线测试及 `python3 -IB script/test-nura-updater.py APP.pyz ESP.img`，不要对手机分区执行测试。

## 依赖与输入

在本仓根目录设置 `export NURA_WORK="$(dirname "$PWD")"`，运行 `script/setup.sh`。空宿主使用 `script/setup.sh --clone` 获取各源码树。路径、内核提交和包名见 [config.sh](../config.sh)。构建前阅读[冷仓注意事项](CI-PITFALLS.md)。

| 输入 | 核对方式 |
|---|---|
| 内核 | 从指定提交导出，按 pmaports APKBUILD 的顺序核验 tarball、配置和补丁。修改源码后先提交，再用 `build-kernel.sh --bump` |
| 固件 | 将发布件 `firmware-meizu-meizu20.tar.gz` 放进 pmaports 的 device/downstream/firmware-meizu-meizu20，核验 APKBUILD 的 SHA-512 |
| r200 附加输入 | `script/prepare-r200.sh r200-inputs.tar.gz` 核对整包和[逐件哈希](../script/r200-inputs.sha256)，装入指纹程序与固件、语音图和校准、工具箱与 NearDevil 源码包、已验 Mu |
| 救援树 | r200 输入包仍为 Mu 1ad82a74。本地 r206 另测 Mu fffc760b、e168d065、bb74ea24，沿用同一救援树。由 `script/check-meizu20-mu-dtb.py` 检查内置 FdtBlob。禁止用主项 DTB 覆盖它 |

设备状态、指纹模板、原始分区读回、照片及录音不得进入输入包。已授权的六件设备文件只随构建资产分发，源码仓只放配方与校验值。

在机实验件 bb74ea24 使用 Mu 本地分支 `codex/m2381-gunyah` 的 `d59639a2`，仅主项发布 EFI 表。隔离构建沿用下述方法，从 e168d065 提取并核验相同救援树。

上一实验件 e168d065 使用 Mu 本地分支 `codex/m2381-gunyah` 的 `935dbe6a`。在隔离目录基于 19403b77，单独提交 VolumeHandle 修正，复用本地子模块及构建依赖，FdtBlob 从已验 fffc760b 的 FFS RAW 段提取并按上述摘要核对。使用 `.venv/bin/python build_uefi.py -d m2381 -r RELEASE`，输出再次核对内置救援树。主分支与默认构建输入未变。实验件不作发布输入。

本地 Mu 测试件的启动管理器修改见 Mu 提交 `19403b77`。构建时保留了此前在用的 `NuraBootLib.c` 中 `FileDevicePath (Config->VolumeHandle, ...)` 修正、Mu_Basecore 补丁和 SHA-256 以 `3eecc701` 开头的救援树。当前 Mu 仓默认 FdtBlob 与此树不一致。先在隔离目录核对基线和 [救援树摘要](../script/mu-fdtblob.sha256)，禁止直接运行默认的 DTB 同步。该测试件未纳入发布输入。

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

云端通过手动工作流构建，先生成草稿。两个桌面共用该轮 ESP。逐件核对文件名、字节数、SHA-256、ZIP 和 zstd 完整性。工作流只上传到空草稿，公开发布另行授权。云端构建产生的哈希不能由本地值代替。历史 r184 升级包仅适用于当时的启动布局。
