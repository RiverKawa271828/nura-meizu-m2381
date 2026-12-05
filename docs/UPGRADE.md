# UPGRADE — 原地升级（不刷 userdata，数据全保留）

> 装机 = [FLASHING.md](FLASHING.md)（三件全刷，清数据）｜**升级 = 本文（两条腿，/home 与配置全保留）**。

## 心智模型（30 秒）

系统由四条独立腿组成，升级只动两条：

| 腿 | 内容 | 升级时 |
|---|---|---|
| **apk**（rootfs 内包） | 内核模块 + 用户态 | ✅ 装（步骤 1） |
| **recovery_a**（ESP） | 内核本体（`BOOTAA64.EFI`）+ `nura/boot.conf`（mainline/rescue 双条目）+ `nura/initramfs.img`（★2026-12-05 起三件套；initramfs 由 `build-initramfs.sh` 管线化产出，build-esp.sh 缺省自动取，不再依赖在机抽取） | ✅ 刷（步骤 2） |
| boot_b（Mu-UEFI） | 固件 + 设备树 | ❌ 不动（仅当 Release 说明标注「Mu 更新」才刷） |
| userdata（rootfs） | 根文件系统 + /home | ❌ 永不动 |

**启动链两句话（12-05 升级后）**：Mu（boot_b）读 ESP 的 `nura/boot.conf`，
默认条目自动启动（cmdline 由 Mu 传并打 `nura.boot=1` 标记，initrd 走
EFI_LOAD_FILE2，`root=UUID` 解 TD-09）；开机按住**音量上** = 标准 UEFI
「Please select boot device」菜单。`boot.conf` 的 cmdline 由 build-esp.sh
从内核 CONFIG_CMDLINE 自动镜像（含 root=UUID），所以 ESP 腿每次换内核都要重刷。

两条腿必须来自**同一个 Release**（内核二进制与模块同 apk 出产，天然配对）；
唯一硬纪律 = **步骤 1 和 2 之间不要重启**——中断了就补完另一条腿再重启。
（镜像解剖实证：rootfs 的 fstab/cmdline/模块目录/apk world 均无版本号绑定，
`/boot` 目录是 apk 装的副本、boot 链不读它；boot_b 只含设备树内容配对，
DTS 不变的轮次跨轮通用。）

## 升级两步

前提：电脑装了 fastboot；设备能进系统。apk/ESP 从**同一个新 Release** 页下载，
传到设备的通道随意（WiFi curl、scp、nc 均可，不规定）。

> **一键脚本（宿主侧）**：上面两步可由 `script/upgrade.sh --i-am-present` 自动走完
> （默认件 = config.sh 现役钉 + 本地包仓最新三包；通道 = devsh/devpush 绑 USB 接口；
> 含设备侧 sha 对拍、软进 fastboot、只刷 recovery_a、`uname -v` 与 dd 读回双验收；
> NCM 网段重启漂移自动重探，`--host` 可指定）。`--skip-apk` / `--skip-esp` = 单腿补完
> （升级翻车补腿用）。2026-10-19 固化 = 10-14 设备日手动首验路径的脚本化；**同日设备腿
> 首跑全绿**（apk r88 + ESP v69 → #89），首跑抓到 apk 腿 UNTRUSTED 假绿坑（CI rootfs
> 烤 CI 临时钥；apk add 超读窗假完成）双件根治 = `--allow-untrusted` + RC 标记回读。

```bash
# ── 步骤 1：装模块腿（设备上）─────────────────
# 把 linux-meizu-meizu20-*.apk（+ 本轮 Release 列出的 device/firmware apk）传到设备后：
sudo apk add --allow-untrusted ./linux-meizu-meizu20-7.3.0_rc6-rN.apk
# 装完**先别重启**。⚠ --allow-untrusted 必须带（2026-10-19 首跑坑）：CI 出的 rootfs
# 烤的是 CI 构建机现场生成的临时公钥（pmos@local-<CI 随机后缀>，本地无对应私钥），
# 本地 pmbootstrap 钥匙（pmos@local-6aaed2ab）签的包必报 UNTRUSTED 秒退 RC=99。
# 完整性由「推到设备后 sha256 对拍」保证（我们自己就是签发方）；flash-batch
# 时代配方即如此。

# ── 步骤 2：刷引导腿（电脑上）─────────────────
# 解压 Release 的 esp-recovery-vN+.img.gz 得到 .img，然后：
# （设备上）软进 fastboot：
sudo systemctl reboot --reboot-argument=bootloader
# （电脑上）刷 ESP：
fastboot flash recovery_a esp-recovery-vN+.img
fastboot reboot
```

仅当本轮 Release 说明标注「**Mu 更新**」时，步骤 2 加一条：
`fastboot flash boot_b mu-rN-*.img`（可与 recovery_a 同一次 fastboot 会话里刷）。

## 验收

重启后第一件事：

```bash
uname -v                # ① 应显示 #N = 新内核 pkgrel + 1（如 r85 → #86）
cat /proc/cmdline       # ② 应含 nura.boot=1 与 root=UUID=…（= Mu 真在传 cmdline）
```

①对上、②含 `nura.boot=1` 即成（②缺 = 进了 rescue 条目或 boot.conf 没读到——
音量上确认菜单，或对拍 ESP 内容：host 侧 `mcopy -i esp.img ::nura/boot.conf -`）。
smoke：`systemctl --failed` 为 0 + 音频/触控正常。

## 回滚

升级翻车（新内核有问题）→ 下载**上一轮 Release** 的 apk + ESP，按同样两步刷回去
（顺序无关，两腿之间别重启的纪律不变）。历史 Release 全部保留在 GitHub Releases 页
（现役之外另有上一轮存档）。

**锚点配对语义（12-05 起有效）**：回滚锚 = 旧链配对（mu-r173 + ESP v122）与
新链配对（mu-r178 + ESP v130+）各自成对；**不要混刷**——新 Mu 读不到旧格式 ESP
的 boot.conf 时走内建 cmdline（无 initrd，能进但非现役形态）；旧 Mu 完全无视
`nura/boot.conf`（自动用内建 cmdline，同样非现役形态）。

最坏情况（系统都进不去）→ [FLASHING.md](FLASHING.md) §6：fastboot 三件全量重刷回家
（⚠ 清 userdata 数据，最后手段）。

## FAQ

- **「装完 apk 忘了刷 ESP 就重启了」**：重新走一遍步骤 1+2 即可（大概率还能正常进系统，
  旧内核配新模块或反之都可能半死——别慌，两腿补齐就好；进不去走回滚）。
- **「应用商店提示系统升级，版本看着还是降级」**：UI 噪音，忽略。滚动发行版没有
  distro upgrade，商店列不出也做不了（日志可证）；它显示的快照版本串（v20260805-…）
  与 `edge` 语义不同才显得像降级，apk 实测升级/降级候选均为 0。系统升级只按本文走。
- **「boot_b 到底刷不刷」**：永远以本轮 Release 说明为准。没提 = 不刷（近几轮 DTS 零改动，
  mu 镜像一直沿用，看 SHA256SUMS 里 mu 件 hash 是否变化即可）。
- **「为什么两腿要同轮」**：ESP 里的 `BOOTAA64.EFI` = 内核本体，apk 里的
  `/lib/modules/` = 模块；两者来自同一个 apk 才能互相咬合（上机验证点 `#N = pkgrel+1`）。
  12-05 起 ESP 还带 `nura/boot.conf`（cmdline 由 build-esp.sh 从该内核的
  CONFIG_CMDLINE 自动镜像）与 `nura/initramfs.img`——跨轮混 ESP 同样是旧 cmdline
  配新内核的隐患，所以 ESP 必须与新 apk 同轮。
- **「开机进了『Please select boot device』菜单」**：开机瞬间按住了音量上（标准
  UEFI BootManager，12-05 起）。不按键 = 默认条目自动启动；菜单里音量键选择、
  电源键确认，选错条目（rescue）会进无 initramfs 的内建 cmdline 形态。
