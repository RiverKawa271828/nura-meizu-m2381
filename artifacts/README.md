# 本地构建产物

版本、用途和校验记录见 [MANIFEST](../MANIFEST.md)，生成步骤见[构建管线](../docs/PIPELINE.md)。

- `meizu-meizu20-*-local.img` 是可直接刷写的裸 ext4。重建前保留所需的上一份镜像。
- `esp-recovery-v*.img.gz` 解压后用于 recovery_a，读回比较裸镜像。Linux 7.4 主项绑定同轮根 UUID。
- `initramfs-r*.img` 从对应根镜像的 /boot 抽取。不要从旧轮次取件。
- `mu-r*.img` 是 boot_b 镜像，按文件长度核对分区前段。设备完整读回只在私有区保存。
- `SHA256SUMS` 只对同一批构建产物有效。发布时以下载页的清单为准。

除已有 unixnu-reader 研究档外，大件不入 Git。
