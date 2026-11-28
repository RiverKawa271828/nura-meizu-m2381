# 状态灯 · 环闪 LED 用户态控制（ⓕ 立项起手料，2026-11-29 一百三十五轮演示收官）

环形闪光灯 6 颗（2×SY7808）用户态直写走马灯，演示实录用户眼判「顺了」。

## 硬件真值（135 轮活体仲裁 + 用户数灯校准）

- 两芯 i2c：**A 芯 = bus5 @0x63，B 芯 = bus6 @0x63**（总线号跨 boot 可漂移，
  正解 = 按 client 名 5-0063/6-0063 现探；总线漂移案例见 AGENTS 坑册）
- **物理灯位（顶点 1 顶 4 底顺时针 1-6）↔ 寄存器映射（用户数灯校准，★A 芯 sink 顺序与 B 镜像）**：

| 物理灯 | 芯 | sink | 使能 | torch 电流 |
|---|---|---|---|---|
| 1 | B(bus6) | L1 | 0x01 bit0 | 0x06 |
| 2 | A(bus5) | **L3** | **0x05 bit7** | 0x08 |
| 3 | B(bus6) | L2 | 0x01 bit1 | 0x07 |
| 4 | A(bus5) | L1 | 0x01 bit0 | 0x06 |
| 5 | B(bus6) | L3 | 0x05 bit7 | 0x08 |
| 6 | A(bus5) | L2 | 0x01 bit1 | 0x07 |

- torch mode = 0x01 bit3 常驻；单点亮灯 = mode bit + 该 sink 使能位（0x01/0x05），
  其余使能位清零；0x05 bit7 与 0x01 通道位独立
- 亮度 = 电流码（0x06/07/08 + 0x05[6:0]，60 级 ×17.58mA）：**code 1 = 17.6mA 低亮**、
  code 16 ≈ 300mA（stock 手电筒真值）、code 59 ≈ 1A = 过温保护秒灭禁用
- 前置 = `rmmod leds_sy7808`（leds class 无 fd 钉秒卸；用完 modprobe 回装）

## 用法

```sh
sh chase.sh 01 0.15   # code=01(17.6mA) 步进=0.15s；顺时针 1→6 追逐
```

## ⓕ 下会话研究线（用户拍板挂候补）

1. **渐变/呼吸**（软件 PWM 路已通：60 级电流码 = 亮度阶梯，逐码扫即呼吸；
   C + i2c-dev ioctl 直写可到 µs 级平滑；busybox sh 循环 ~20ms/步够 2-3s 呼吸周期）
2. **硬件呼吸模式待查**：0x00/0x09/0x0B-0x0F 寄存器未探（读回无 NACK 即有内容；
   SY7808 datasheet 不在档，寄存器地图全靠 REA+活体）
3. 完整三层：驱动 sink 拆分（每 sink 独立 led_classdev）→ systemd boot 自检服务
   （走马灯至 multi-user 转 Result 常亮/灯语报错）→ plasma Kirigami「状态灯」app
   （模式/亮度/灯语编码展示）
