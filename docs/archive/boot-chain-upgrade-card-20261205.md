# 启动链升级改造执行卡（2026-12-05 立项）✅✅ **战役全收官（2026-12-06 深夜 P5 残面清零）**

> 用户 12-05 拍板「都做」：①Mu 上游升级 ②initramfs 支持（解 TD-09）③引导菜单/多内核。
> 本卡 = 战役单一执行依据；每阶段独立可停、commit 不 push。推送/刷写窗口 = 用户。
> **收官态**：P5 = 内核 config 清理（r181/#182 上机：CONFIG_CMDLINE 摘 pmos.debug-shell +
> APKBUILD/设备包注释纠偏）+ initramfs 管线化（`script/build-initramfs.sh`，产物与在机
> 触发器产物逐字节同 793efde8）+ 文档/定版（DESIGN §2/FLASHING/UPGRADE/PIPELINE/TD-09/
> MANIFEST/AGENTS）；ESP v133（裸 `ada88603`）双腿上机全绿 + audit 21 项全绿。
> 坑册 = `apk add` 不带 `-u` 不升版本 / chroot apk 触发器不 fire / verify[4] 钉子口径
> 假红按定版先行消化 / boot.conf 复核拦下 root=/dev/sda22 倒退。

## 0. 一句话

把现役「Mu 2026/08 基线 + 无 cmdline/无 initrd + 单内核」的启动链，升级为
「Mu 同步上游 + 配置驱动 cmdline/initrd + 多内核条目（含失败回退）」，并解决
TD-09（`root=/dev/sda22` 烤死）。

## 0.1 审计结论（2026-12-05，零设备只读）

| 项 | 事实 |
|---|---|
| Mu 基线 | fork 分支 `meizu20-mars-port` 基于上游 `aed54edb`（Project Mu 2026/08，`Common/Mu v2026080000`）；上游 main = `147965d`，**领先 84 提交**（绝大多数 = 新增设备平台；共享面改动见下） |
| 共享面改动 | `Common/Mu`（b85fb37→1dc35b3）、`Common/Mu_OEM_Sample`、`Mu_Basecore`（bb55708→b4c49a7）、`Binaries`（指针变更）、SiliciumPkg：USB MassStorage 应用重写、KernelErrataPatcherLib 大改、BootManager 加 **USB 键盘 ConIn + BeforeConsole 即启 USB 控制器**、MsBootOptions 加 Mass Storage 条目 |
| 子模块未入库债 | 本地 `Mu_Basecore` 有一笔**父仓未提交**的 `42a4b0dd`（m2381: no-op ProtectUefiImage，T5 Data Abort 防御）→ CI 全新 clone 拿不到，本地/CI 固件不等价。本战役必须收编 |
| 引导实现 | `m2381.fdf` → `Include/DXE.inc`；BDS = `SiliconPkg/Library/BootManagerLib`；实际引导 = `PcBdsPkg/MsBootPolicy` 扫 ESP `\EFI\BOOT\BOOTAA64.EFI` → `EfiBootManagerBoot` |
| 菜单现状 | `Extra.fdf` 已含 `BootManagerMenuApp`（= `[Volume Up] Boot Manager` 的 UI）；但**无 Qualcomm KeypadDeviceLib**、DXE 未装 KeypadDeviceDxe ⇒ 音量键输入在 m2381 上从未验证；上游新加的 USB 键盘 ConIn 是我们可用的标准输入面 |
| cmdline 现状 | 内核 config：`CONFIG_CMDLINE` 有值、`CMDLINE_FROM_BOOTLOADER`/`FORCE` 均 **not set** ⇒ EFI stub 语义（`efi-stub.c:131`）= **有 LoadOptions 就用 LoadOptions，没有才用 built-in**。即：Mu 传 cmdline **无需改内核 config**（APKBUILD 注释里「CMDLINE_FORCE」是漂移，待顺手更正） |
| initrd 现状 | Mu 无 `EFI_LOAD_FILE2` / initrd 代码；ESP(100MiB) 只有 `BOOTAA64.EFI`(14.3MiB)。rootfs 里 `/boot/initramfs` 已存在（13.16MiB，镜像抽验），`/etc/fstab` 已用 `UUID=32e82d30-…` ⇒ 只缺「Mu 把 initrd 交给内核」 |
| 分区面 | boot_b = Mu；recovery_a = ESP(FAT32)；userdata = rootfs。ESP 余量 ≈ 85MiB，放 vmlinuz+initramfs+配置+多内核完全够 |
| EFI 变量 | 内核 `CONFIG_EFIVAR_FS=y` ⇒ 用户态可读写 EFI 变量，可做「启动成功标记」 |

## 0.2 目标架构

```
XBL → ABL → boot_b(Mu, 同步上游)
              └─ BDS → NuraBoot（新组件，m2381Pkg）
                    ├─ 读 ESP \nura\boot.conf（条目表：title/kernel/initrd/cmdline/default）
                    ├─ 选条目（默认 0；EFI 变量记录 last-good/attempts）
                    ├─ LoadImage(kernel, LoadOptions=cmdline)
                    ├─ 装 EFI_LOAD_FILE2(LINUX_EFI_INITRD_MEDIA_GUID) → StartImage
                    └─ 失败 → 下一候选（回退链）
              └─ 保留 MsBootPolicy 旧路径作 fallback（volume-up UEFI 菜单仍可列出条目）
```

- ESP 布局（新增）：
  ```
  \EFI\BOOT\BOOTAA64.EFI        # 兼容旧路径 = 默认内核（保留）
  \nura\boot.conf               # 条目表（文本）
  \nura\kernels\vmlinuz-a.efi
  \nura\kernels\vmlinuz-b.efi
  \nura\initramfs-a.img
  ```
- cmdline 示例（去烤死）：
  `root=UUID=32e82d30-ea1c-4bd2-99e3-e474e10631c3 rootwait rw …`（保留现有其余参数）
- 成功标记：内核/用户态写 EFI 变量 `nura-boot-ok`（含条目 id）；Mu 侧 attempts++，
  连续失败 > N（默认 2）自动切下一条目。首版可只做「StartImage 失败回退」，
  跨重启回退在 P4.

## 1. 阶段与判据

### P1 Mu 同步上游（宿主，零设备）
1. 建立同步分支 `sync-upstream-20261205`（**merge 上游 main，不 rebase**：fork 是公开
   分支，rebase 需 force-push；merge 冲突面小且保留我方 Blob pin）。
2. 冲突处置：
   - `Common/Mu` / `Common/Mu_OEM_Sample`：取上游。
   - `Mu_Basecore`：取上游 `b4c49a7`，再复查 `MemoryProtection.c` 是否已修
     DO_NOT_PROTECT 属性清屏问题；未修则把 `42a4b0dd` 的语义补丁**干净重打**
     （禁止整文件 CRLF 重写）并提交到子模块 + 父仓指针入库。
   - `Binaries`：**保留我方 pin `036ba9f7`**（stock mars blob 不动；改动 = 换 stock 驱动，
     风险不可控）。若上游新代码硬依赖新 Binaries，再单列评估。
   - T-A4（禁 KernelErrataPatcher）与上游重写冲突：保留禁用语义，提交信息注明上游版本。
3. 构建：`script/build-mu.sh --no-sync`（DTB 未变）→ `script/verify.sh` 全绿。
4. 判据：产物 FD ≤ 0x300000；`Mu-m2381` 正常产出；`verify` 对拍过；**不刷机**。

### P2 cmdline 交付（宿主 + 设备腿）
1. `NuraBoot` 组件落地（m2381Pkg）：扫 ESP、读 `\nura\boot.conf`、用
   `EfiBootManagerBoot`/`LoadImage` 传 LoadOptions。
2. 先只传 cmdline（不传 initrd），条目 = 默认内核。
3. 判据（上机）：`/proc/cmdline` 出现配置串且 **root 仍可挂**；失败可回旧路径。

### P3 initramfs 交付（解 TD-09）
1. Mu：LoadFile2 实现（内存加载 initrd → 装协议 → StartImage）。
2. `build-esp.sh`/`tools/make-esp-recovery.sh` 扩展：ESP 收 `\nura\*`（vmlinuz +
   initramfs + boot.conf）；initramfs 来源 = 同轮 rootfs 镜像 `/boot/initramfs`
   （或机侧生成后回灌）。
3. cmdline 切 `root=UUID=…`；内核包注释同步（去掉「Mu 不传 initrd/cmdline」旧描述）。
4. 判据（上机）：`dmesg` 见 initramfs 运行；根按 UUID 挂载；断电换盘/换 rootfs
   不再依赖分区号；`/proc/cmdline` 含配置串。

### P4 多内核 + 回退（设备腿）
1. `boot.conf` 多条目：默认项 + 备选项；Mu 按序尝试，`StartImage` 失败即下一个。
2. 跨重启回退：EFI 变量 attempts/last-good + 用户态 `nura-boot-ok` 守护
   （systemd oneshot，写 efivarfs）；连续失败切备选。
3. 交互菜单：
   - 先验「上游 USB 键盘 ConIn」在 m2381 是否可用（OTG 键盘进 `BootManagerMenuApp`）。
   - 音量键 = 需移植 Qualcomm `KeypadDeviceLib`（PMIC SDAM/GPIO，参考 stock
     `ButtonsDxe` 的 VOL+/VOL-/POWER 轮询），**单列子项**，不阻塞 P4 主体。
4. 判据（上机）：两个不同内核条目都能被选中启动；把默认项故意弄坏 → 自动落到备选；
   重启后 last-good 生效。

### P5 收尾
- 文档：DESIGN.md §2.1/§2.2、FLASHING.md、UPGRADE.md、TD-09 状态、AGENTS 现态；
- MANIFEST/config.sh 定版；产物 = new mu + ESP；`script/verify.sh` 全绿；
- commit（不 push）。

## 2. 刷写面与红线

- P1 只读宿主；P2 起需要设备腿：boot_b（Mu）+ recovery_a（ESP）双件同轮；
  apk 腿仅当内核/config 变更。
- 红线照旧：只碰 boot_b / recovery_a；写分区必须 `--i-am-present`；xbl/abl/tz/
  modem/dtbo_b/super/modemst/persist 永不碰；fastboot 单通道。
- ESP 变大仍 < 100MiB；若未来超限 → 扩 ESP（需同步改刷写与备份流程，单独立项）。

## 3. 风险与对策

| 风险 | 对策 |
|---|---|
| Common/Mu 大版本 bump 行为变化（UFS/USB/变量） | P1 只构建不刷；上机前保留旧 mu-r173 回刷件；首刷双腿带旧 ESP 对照 |
| Mu_Basecore 补丁在新区基上不再适用/已修 | 先读上游 `MemoryProtection.c` 再决定重打或删除；判据 = T5 场景不再 fault |
| Binaries 保持旧 pin 与新上游代码不兼容 | 构建期暴露即评估；优先局部补 pin，不整体换 blob |
| initramfs 内容与内核版本错配 | ESP 的 initramfs 必须从**同轮 rootfs/内核**抽取（verify 增对拍项） |
| 菜单输入面不可用（无 keypad） | 主路径 = 配置 + 超时 + 失败回退（无需输入）；交互菜单降级为 USB 键盘/后续 keypad 移植 |
| 启动失败回退误判（内核 panic 但 StartImage 返回成功） | 用 EFI 变量成功标记 + watchdog 次数；首版明确「StartImage 失败」语义边界 |

## 4. 产物与版本

- 版本号：本战役不改内核 pkgrel 时，Mu 产物仍按 `mu-r<PKGREL>-<sha8>` 命名
  （r178 轮内 = `mu-r178-*`）；内核/cfg 变更时随 `build-kernel.sh --bump` 进 r179。
- 每阶段独立 commit：Mu 树 1 提交/阶段；本仓 1 提交/阶段（卡 + 脚本/文档）。

## 5. 进度

- [x] P1 上游同步 + 构建验证（Mu `sync-upstream-20261205` merge 84 提交；产物 mu-r178-17723cf6；verify 全绿）
- [x] P2 cmdline 交付（2026-12-05 上机）：Mu `d11a5118` + ESP v123；**实机 `/proc/cmdline` 含
      `nura.boot=1`，failed=0**
      - 关键坑（新入册）：内核 EFI stub 在本链上**不接受按设备路径直接 `LoadImage`**
        （StartImage 返回 `EFI_UNSUPPORTED`）；必须照 `EfiBootManagerBoot` 的形态 →
        **读文件到内存 + `LoadImage(TRUE, …, SourceBuffer, Size)` + 手动设
        `LoadedImage.LoadOptions`（UTF-16）+ `ParentHandle=NULL`**。
      - Release 构建 DEBUG 被编掉 ⇒ 诊断走 EFI 变量 `NuraBootDiag-6e757261-…`
        （efivarfs 可读），终值 `boot:loaded`。
- [x] P3 initramfs 交付（2026-12-05 上机全通）：Mu `6cd39558` + ESP **v127**
      - 判据实测：`root=UUID=32e82d30-…` 在 `/proc/cmdline`；`dmesg` = `Freeing initrd
        memory: 13840K`；`/proc/1/comm` = systemd；failed=0。
      - 两个坑：①LoadFile2 必须装在 **厂商媒体设备路径专用 handle**（`LocateDevicePath`
        只认这个）②size 查询（Buffer=NULL）必须回 **EFI_BUFFER_TOO_SMALL**（Linux stub
        的契约；回 SUCCESS 会被静默当成"无 initrd"）。
      - 第三个坑：内核 CONFIG_CMDLINE 自带 `pmos.debug-shell`，有 initramfs 时会让
        pmOS initramfs 停在 debug shell 不挂根 ⇒ build-esp 的 cmdline 里摘掉
        （内核 config 本体清理留 P5 内核轮，避免本轮 bump）。
      - 第一次上机（ESP v124，root=UUID）**失败黑屏**：根因 = LoadFile2 装错句柄。
        内核 `efi_load_initrd_dev_path()` 走 `LocateDevicePath(LoadFile2, 厂商媒体 dp)`，
        协议必须装在「设备路径 = MEDIA_DEVICE_PATH/MEDIA_VENDOR_DP + LINUX_EFI_INITRD_MEDIA_GUID」
        的**专用 handle** 上；装在 kernel image handle 上 = stub 看不见 → 无 initrd →
        `root=UUID` 挂不上 → panic。
      - 修法已入 Mu `8085818d`；重试版 ESP v125 保持 `root=/dev/sda22`（安全档：initrd
        失败也能起），initrd 生效判据 = dmesg `Run /init as init process` /
        `Freeing initrd memory`。
- [x] P4 多内核/回退（2026-12-05 上机）：**标准 UEFI BootManager**（默认条目自动启动；开机按住音量上进入
      「Please select boot device」菜单），一份 `nura: <title>` / 条目；NuraBoot.efi 按 OptionalData
      的条目 id 启动；实测回退链：`nura: broken` 失败 → 自动落 `nura: pmOS mainline`。
      - 输入面已证实可用：stock `ButtonsDxe` **提供 `SimpleTextIn`**（音量键/电源键），
        先前「无 keypad」判断是我 GUID 字节序查错所致，作废。
      - 变量存储 **RAM-backed**（NV 写不跨重启，UnixNU 同结论）⇒ Boot####/BootOrder 每次
        启动由 `NuraDeviceBootManagerLib` 手工重建（照 `UniXNUDxe` 的 EFI_LOAD_OPTION 序列化）。
      - ~~跨重启启动成功标记~~ 不适用（同上，变量不持久）；「失败回退」= BDS 按 BootOrder
        继续下一条目，已实测。
- [x] P5 收尾（2026-12-06）：①文档 = DESIGN §2.1/§2.2（initramfs 管线来源）、FLASHING
      §4（只换内核短路径 + build-initramfs 步）、UPGRADE（ESP 三件套行 + 管线注记）、
      PIPELINE（流程图 + initramfs 环节）、TECH-DEBT TD-09（config 清理尾巴销案）、
      MANIFEST + config.sh 定版（r181/v133/#182）、AGENTS 现态、README 硬件状态节改表格
      （中英双语）②产物 = r181 apk + ESP v133（裸 ada88603 / gz a11de71d）+ verify 全绿
      （[1]-[6]，[6] = 新增 ESP↔管线 initramfs 同源）③上机双腿全绿（#182 + root=UUID +
      nura.boot=1 + 无 debug-shell + Freeing initrd 13840K + device-audit 21 项全绿）
      ④commit（pmaports `0128cee` + nura 本笔；push 随 12-06 用户窗口）
