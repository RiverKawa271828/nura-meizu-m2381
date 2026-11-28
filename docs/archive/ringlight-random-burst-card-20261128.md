# ringlight-random-burst-card-20261128 — ⓕ 随机模式开局爆亮根修（meizu20-tools 0.2.0-r9）

> **状态：✅ 根因实锤 + r9 上机 + 播种残留实弹验证通过（采样零违例）；残面 = 用户眼判**。
> 承接用户验收 r8 时顺手报障：「随机模式开头出现一颗或几颗灯珠特别亮，设计是最低亮度」。

## 1 · 根因（两处，均在代码层实锤）

| # | 位置 | 机理 |
|---|---|---|
| 1 | main.c 引导序列 | 旧 = `sinks_clear(); enables_set(1);`——`enables_set(1)` 在效果首帧前**全 sink 使能（0x0B）**，此刻亮度 = torch 电流寄存器 0x06/07/08 里的**上一次残留码**。残留来源 = torch-mirror 还芯重放 torch 17（≈300mA）或呼吸峰值 L6 等；残留谁高谁爆亮。135 轮「全亮同帧」判词只见到 L1 残留的温和形态，没挖到寄存器残留层 |
| 2 | eff_random.c | `c[]` 跨轮共享且**首轮未初始化**（UB）——未选中灯沿用栈垃圾码直接 `sink_set`，可整轮卡在任意亮度直到被选中；r5 的「0-800ms 错峰起闪」没覆盖这条 |

`i2cget` 直接读寄存器取证被驱动绑址挡住（Resource busy，show 才 rmmod 夺芯）——
未硬闯；机理靠源码链闭环 + 修复后实弹验证补证。

## 2 · 修复（r9）

- **main.c**：引导改 `enables_set(0); torch_gate(1);` = **从全暗出发 + 只立
  torch 模式位**（sink_set 先写电流后开使能的既有顺序保证效果灯永远按自己的
  档位亮，不吃残留）。旧 `enables_set(1)` 的真实职责（立模式位 + 预热缓存）
  由 torch_gate 等价承担，副作用（全亮瞬间）消除。
- **eff_random.c**：`c[]` 零初始化 + 每轮对未选中灯显式写 0（残留/垃圾码
  双杀）。
- 其余效果（chase/flow/breath/alternate/breath2）全帧全量赋值，无此患；
  alternate/breath2 自带 sinks_clear 亦无恙。

## 3 · 实弹验证（播种残留 17 + 10Hz 寄存器采样，全部通过）

流程：rmmod 夺芯 → 双芯播种 0x06/07/08=0x11（17 ≈ 300mA）、0x01=0x00 →
采样器 10Hz 盯 0x01/0x06 → `timeout 6 ringlight random` → 还原 + modprobe。

- **全程零条「使能位亮 + 电流=17」**——爆亮机理态彻底不可达；
- 首帧前 `0x01=0x08`（只立模式位、全暗）驻留 ~1.9s，残留 17 在寄存器里躺平无副作用；
- 每次闪烁点亮采样均为 `0x09/0x00`、`0x0a/0x00` 形态 = 电流已先改写 ✓；
- 退出 clean（0x00/0x00）+ 双树 r9 + 在机 failed=0、torch-mirror active、
  双 brightness=0 归位。
- 顺手小坑：probe 后 LED 节点名 = `white:flash_1/2`（撞名改名），用
  `grep -c sy7808` 验节点存在 = 永远 0（我误报过一次「驱动没回来」）。
- devsh 前台长链 SIGHUP 坑一次虚惊（136 轮在册；本轮 rt.log 实际完整，
  下次长脚本直接上 systemd-run 一体脚本形态）。

## 4 · 用户眼判清单

1. GUI 行点击预览 random（或 CLI `ringlight random`）→ 开头应**全暗起**
   （无任何爆亮/闪粒），随后随机灯珠按最低档闪烁。
2. 开手电筒再关、随即开 random → 开头同样全暗（残留免疫）= 根修判据。

## 5 · 版本

- meizu20-tools **0.2.0-r9**（apk 27417B sha512 `b3f2a7e8…`，pmos@local 直装 ✓）
- 变更 = src/main.c + src/eff_random.c（C 引擎；GUI/QML 无涉，Kirigami r7/r8 不动）
