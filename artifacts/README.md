# artifacts/ — 本仓自产交付件（政策 + 现役清单）

**政策**：除 `unixnu-reader/` 外，本目录大件均 **不入 git**（`.gitignore`，2026-10-12
审查轮管家项）。文件只在本机保管；公共发布走 GitHub Release（`PIN_RELEASE_BASE`）。

## 现役（2026-12-01 音频残留清零轮后）

| 文件 | 说明 |
|---|---|
| `mu-r173-a4d74857.img` | **在机 boot_b 镜像**（本仓 `config.sh` 的 `REL_MU_IMG`）。DTB = VA DMIC 2.4MHz（mic 非零收官件）。boot_b readback `a4d74857…` 逐字节 ✓ |
| `esp-recovery-v117.img.gz` | **在机 recovery_a ESP**（`REL_ESP_IMG`；裸 `0c99b244` / gz `1e42a192`），内核 #166 |

## 诊断件（勿日用）

| 文件 | 说明 |
|---|---|
| `mu-rescue-txoff-469a7708.img` | **诊断/救砖件**：DTB 里 `lpass_txmacro` 节点 `status="disabled"` 的应急 Mu 镜像。用途 = TX 宏驱动 probe 顺序 bug 导致整机卡死早期 systemd 时的抢救路径（2026-12-01 事故：`NULL pointer dereference at 0x2b0`）。**平时不要刷**；救活后按 FLASHING 重刷正式件。 |

## 近几代留档（ESP 腿，可按 commit 重出）

`esp-recovery-v110`（r158）/ `v111` / `v112` / `v113`（r161，5E9 轮）/ `v114` /
`v115`（r163，音频轮）/ `v116`（r164）/ `v117`（现役）。更早的中间件已按
2026-12-01 清理轮删除（可由 fork 对应 commit + `script/build-esp.sh` 重出）。

## 重出方法

```sh
script/build-kernel.sh        # fork tip → apk（pmaports 需先 bump pkgrel）
script/build-esp.sh           # apk 内 vmlinuz-efi → ESP 100MiB FAT32 → gz
script/build-mu.sh            # 仅 DTS 变化时：FV DTB 唯一 DT 源
script/verify.sh              # 交付链对拍（三腿同源）
```
