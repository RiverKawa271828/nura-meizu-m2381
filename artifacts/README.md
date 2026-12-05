# artifacts/ — 本仓自产交付件（政策 + 现役清单）

**政策**：除 `unixnu-reader/` 外，本目录大件均 **不入 git**（`.gitignore`，2026-10-12
审查轮管家项）。文件只在本机保管；公共发布走 GitHub Release（`PIN_RELEASE_BASE`）。

## 现役（2026-12-06 启动链 P5 收官轮后）

| 文件 | 说明 |
|---|---|
| `mu-r178-a3f7a426.img` | **在机 boot_b 镜像**（本仓 `config.sh` 的 `REL_MU_IMG`）。12-05 启动链升级版：Mu 同步上游 84 提交 + NuraBoot 配置引导（boot.conf/cmdline/initrd）+ 标准 UEFI BootManager。`mu-r173-a4d74857.img` = 回滚锚（旧链，无 nura 引导）；r178-r181 DTB 逐字节同（`95e0d659`）⇒ 免重编 |
| `esp-recovery-v133.img.gz` | **在机 recovery_a ESP**（`REL_ESP_IMG`；裸 `ada88603` / gz `a11de71d`），内核 #182（r181，P5 config 清理）；2026-12-06 双腿升级读回 `ada88603` ✓。`v132`（裸 `404e3229`，r180）= 次锚 |
| `initramfs.img` | **initramfs 管线产物**（`build-initramfs.sh`，sha `793efde8`，~14MB；build-esp.sh 缺省自动取）。mkinitfs 输出确定性 = 与在机 `/boot/initramfs` 触发器产物逐字节同。gitignore 不入库，可随时按配方重出 |

## 诊断件（勿日用）

| 文件 | 说明 |
|---|---|
| `mu-rescue-txoff-469a7708.img` | **诊断/救砖件**：DTB 里 `lpass_txmacro` 节点 `status="disabled"` 的应急 Mu 镜像。用途 = TX 宏驱动 probe 顺序 bug 导致整机卡死早期 systemd 时的抢救路径（2026-12-01 事故：`NULL pointer dereference at 0x2b0`）。**平时不要刷**；救活后按 FLASHING 重刷正式件。 |

## 近几代留档（ESP 腿，可按 commit 重出）

`esp-recovery-v110`（r158）/ `v111` / `v112` / `v113`（r161，5E9 轮）/ `v114` /
`v115`（r163，音频轮）/ `v116` / `v117` / `v118`（r174）/ `v122`（r178，旧链锚）/
`v130`（r180 启动链升级版，次锚）/ `v131` / `v132`（r180，上次现役）。
本轮中间件 v119-v121（r175-r177）已按 2026-12-04 收尾轮删除（可由 fork 对应
commit + `script/build-esp.sh` 重出）。

## 重出方法

```sh
script/build-kernel.sh --bump # fork tip → apk（源码变了必 bump；纯 config 轮也 bump）
script/build-initramfs.sh     # rootfs chroot → artifacts/initramfs.img（P5 起）
script/build-esp.sh           # apk vmlinuz-efi + initramfs → ESP 100MiB FAT32 → gz
script/build-mu.sh            # 仅 DTS 变化时：FV DTB 唯一 DT 源
script/verify.sh              # 交付链对拍（含 [6] ESP↔管线 initramfs 同源）
```
