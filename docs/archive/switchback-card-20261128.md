# 回切刷机卡（2026-11-28 一百三十四 Flyme 取证窗收官 · 用户自理版）
> **状态：✅ 已执行收官（回切代刷全绿 = #150/v103/mu-r148/1334 包，一百三十四尾段。2026-11-29 文档清理轮归档）**


> **现态**：slot b = Flyme（取证用，boot_b 已被 Flyme 覆盖；userdata = Flyme 数据）。
> **目标**：恢复 nura 现役三腿（mu-r148 + ESP v103 + userdata r138-plasma）→ apk 腿升到 r149。
> **纪律**：fastboot 单通道（两侧刷写互斥）；红线分区永不碰；本卡只碰 boot_b / recovery_a / userdata（三者均非红线）。
> 每步带验证点；卡根路径 = 仓根 `~/work/nura-meizu-m2381`。

## 0 · 进 fastboot

- 设备在 Flyme：`adb reboot bootloader`（或 关机后 电源+音量减）
- 验证：`fastboot devices` 出现序列号

## 1 · 三腿刷写（顺序无所谓，一条条来）

1. **boot_b**（Mu 引导，r148）：
   ```
   fastboot flash boot_b artifacts/mu-r148-95f9c7d2.img
   ```
2. **recovery_a**（ESP 腿，v103 = r149 内核）：
   ```
   gzip -dc artifacts/esp-recovery-v103.img.gz > /tmp/esp-v103.img
   fastboot flash recovery_a /tmp/esp-v103.img
   ```
   ⚠必须先 gunzip——fastboot 不吃 gz。
3. **userdata**（r138-plasma 回程镜像，本地裸件免解压直刷）：
   ```
   fastboot flash userdata artifacts/meizu-meizu20-plasma-mobile-local.img
   ```
   （4.98GB，几分钟；= gz sha `ec969644…` 同内容裸件，含 hexagonrpcd r8 清毒态 + r89 设备包）

## 2 · 切槽 + 重启

```
fastboot set_active b
fastboot reboot
```

## 3 · 首 boot 验收（FLASHING §5 精简版）

- devsh 连通（或 WiFi 起后 `ssh user@172.16.42.1`，密码 1234）
- `uname -v` = 期望 **`#150`**（v103 = r149 内核；在机原态是 #149+v102，这次 ESP 腿 v103 一并落）
- `apk info -e device-meizu-meizu20` 版本 = r89（镜像内建）
- failed 计数 = 0（modem-gnss 在册例外可忽略）

## 4 · apk 腿升级到现役 r149

- 宿主：`script/upgrade.sh --apk`（⚠真跑须显式 `--apk`；带上 linux r149 模块 + 全部包升级）
- 复验：`uname -v` 仍 `#150` + failed 计数 + keeper/MM/plasma active + 蜂窝/WiFi 正常

## 备注

- boot_b 的 Flyme 镜像被覆盖 = 预期；想再回 Flyme = 刷 Flyme 整包（非本卡范围）。
- recovery_a 原本可能是我们的 v102（Flyme 未必动它）——直接刷 v103 = 确定性操作，不必先读。
- userdata 刷写 = 全量清盘重刷 r138-plasma；刷完首 boot 走一遍设置向导即可。
- 混态说明：刷完 = r149 内核（#150）+ r138-era 模块混态，第 4 步 apk 腿完成后归位（r149 内核 + r149 模块）。
