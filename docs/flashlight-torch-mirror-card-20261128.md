# flashlight 快捷开关接线卡 — device r90 torch-mirror

> **状态：✅ 互相覆盖语义落地 + v4 空窗 bug 修复（用户实测报告，2026-11-28 深夜）｜⏳ 待用户 plasma 开关眼判**。
> 附随 r6 线（[meizu20-tools-r6-card](meizu20-tools-r6-card-20261128.md)）的用户追问
> 「plasma 的 flashlight 开关不能控制闪光灯，没接线吗？」。

## 1 · 定谳（源码级 + 设备实测）

plasma-mobile v6.8.3 `quicksettings/flashlight/flashlightutil.cpp` 选灯逻辑：

```c
udev_enumerate_add_match_sysname(enumerate, "*:torch");
udev_enumerate_add_match_sysname(enumerate, "*:flash");
// 首个 color=="white" 命中即 break；kauth helper 写其 brightness
```

- 本机 LED 四节点：`power-led` / `white:flash`（pm8550）/ `white:flash_1/2`
  （sy7808 活体）。glob 只沾 `white:flash` = **pm8550 死通道**（灯电流由
  SY7808 内部 boost 供，stock 时代判词 = 写它永黑）→ plasma 拨开关写死节点。
- 真灯 `white:flash_1/2` 不沾 glob（`:flash` 要求结尾），sysname 无法用户态
  改名；DT/内核/plasma-mobile 三条重路都不合适（相机线 owns 内核；
  plasma-mobile 全量重构建数小时级）。
- **brightness 写不发 uevent**（udevadm monitor 实测 0 条 change）→ udev
  RUN 镜像路线死。上游 master（6.9+）同样未修（glob 原样）。

## 2 · 修法 = 0.4s 轮询镜像（device r90 两件，pmaports `2b3199f`）

- `meizu-torch-mirror.sh`（/usr/lib/meizu20/）：读死节点 brightness，
  非零 → 镜像 torch level 17（=300mA stock 钳）到 flash_1/2 双芯；0 → 灭。
  rmmod 窗（ringlight ExecStartPre）自动重置重放；s2idle 冻结期零唤醒。
- `meizu-torch-mirror.service`：Type=simple + Nice 19 + CPUWeight 10，
  preset enable（fresh 装机开箱可用）。
- plasma 状态机自洽：torchEnabled 读死节点 brightness（镜像不回写死节点，
  防事件环）；rmmod 弹窗后驱动重置灯灭，plasma 下次拨动即恢复。

## 3 · 部署与实测（22:47）

- device r90 上机（`apk add /tmp/dev-r90b.apk` 直装 RC=0）+ 手工
  `systemctl enable --now meizu-torch-mirror.service`（preset 只作用新装机）。
- 实测：写 `white:flash/brightness=255` → ≤1s 内 flash_1/2 = **17/17 双芯
  点亮**；写 0 → 0/0 熄灭 ✓。plasma 开关眼判 = 用户。

## 4 · 坑册

- **devsh 长复合命令「假死」真剧**：session stdout 丢失但设备侧 shell 继续——
  尾部 `rm` 会照常执行（本轮 apk 被孤儿 shell 删掉 → 后续安装 "no such
  package" 假象）。律 = push→install→verify 拆小步、rm 永不与安装同命令。
- **`apk add -u <file>` 级联副作用**：-u 会顺带升级依赖到 repo 最新
  （alpine-release/vips 等 9 包）——单包精确安装用裸 `apk add <file>`。
- apk 孤儿占锁：锁主 = `systemd-inhibit --who=apk flock` 孤儿；下载期杀主
  进程安全，commit 期禁杀。
- pmaports pre-commit 有 checksum 卡口（改包内文件必须同步 sha512sums——
  官方 `pmbootstrap checksum` 在 systemd-run 下输出会被吞，手工 hashlib 直算
  兜底，照 r6 轮先例）。

## 4.5 · 灯光秀共存（v2，pmaports `299945b`，全场景实测）

用户问：「灯光演示期间手动点 flashlight 会怎样？」物理答案 = **零冲突**：
- 演示 = 裸 i2c（ringlight 先 rmmod leds_sy7808，leds 节点整个消失，芯片独占）；
  flashlight 写的是 pm8550 死节点（与 sy7808 模块无关、永在场）→ mirror 转投
  flash_1/2 时**节点缺席，写静默失败** → 演示丝毫无扰、零 i2c 竞争。
- v1 缺口：演示结束 ExecStopPost modprobe 重初始化（torch 清零）后 mirror 不再
  动作 → 「plasma 说开、灯却灭」卡死态。**v2 修 = 每 ~4.8s 重申当前值**：
  演示期写了白写（仍零干扰）；演示结束节点一回来 torch 自动恢复 plasma 所信。
- 实测全场景：255→17/17 ✓ → 踢 ringlight-boot（mid-show 节点=0 实锤）→ 秀毕
  **17/17 自动恢复**（ringlight inactive 后 ~5s 内）✓ → 写 0→0/0 灭 ✓。

## 4.6 · 互相覆盖语义（v3，pmaports `5aad18d`，双向实测）

用户拍板「灯光秀和 flashlight 应该能互相覆盖」= 后写者胜：

- **flashlight 覆盖灯光秀**（v3 新增）：演示期 torch 转 ON 的写失败即检测到
  秀占用 → mirror `systemctl stop ringlight-boot`（root 免 polkit；SIGTERM
  干净清灯 → modprobe 回装 → 下个轮询 ≤0.4s 应用 torch）。实测：开演 +2s 点
  手电 → 秀在 **+6s 被终止**（自然寿命 ~16s）→ torch 17/17 接管 ✓。
  「灭」不触发终止（无覆盖意图）。
- **灯光秀覆盖 flashlight**（物理固有 + v2 重申）：rmmod 瞬间夺芯片 = torch
  中断；秀是瞬态，秀毕 torch 按 plasma 所信回归（实测 mid-show 节点 0 →
  秀毕 17/17 ✓）。选「回归」而非「取消」= plasma tile 状态忠实不撒谎。
- 附着语义：Meizu20-Tools 的 GUI 预览同属 ringlight-boot → 同样可被
  flashlight 打断；已武装的开机模式不受影响（只死瞬态预览）。

## 4.7 · v4 空窗修复（pmaports `d8dd4cc`，用户实测报告驱动）

用户报：torch 亮着选秀 → 秀毕后有较长灭灯空窗才见 torch 回归（v2 无此现象）。
根因 = **v3 把覆盖触发器误挂在了周期重申路径上**：秀前旧态 torch 的重申写失败
被当成「手电要盖过秀」→ ~4.8s 就把刚选的秀掐死（后动作者应赢！= v3 违反自己
的语义）+ 恢复再等下一个 4.8s 边界 = 双重等待。v4 = 双旗拆意图：
- `force`（fresh 用户变化）：写失败才允许 stop 秀（覆盖语义保留）；
- `retry`（旧态恢复/秀等待）：只重试、**永不杀秀**；写失败改逐 tick（0.4s）
  快速重试，秀毕恢复 = 秀自身 modprobe 时间 +≤0.8s（v3 的 ~5s 空窗消失）。
实测：①原 bug 场景 = 秀 **Started 23:03:29 → Deactivated 23:03:39 整 10s
自然寿命**（v3 会 ~5s 杀）→ 秀毕 torch 回归 ✓；②覆盖回归 = 秀起 +2s fresh
点手电 → 秀 ~+4s 终止 → torch 17/17 ✓。

## 5 · 残面

- plasma 开关眼判（用户）；arm→开机动画与 torch 并发语义（rmmod 窗内 plasma
  拨动 = 状态丢失，重拨恢复）已验路径可接受。
- 上游根治候补：plasma-mobile glob 放宽（`*:flash*`）或按 LED_FUNCTION_FLASH
  属性选灯——未来 plasma-mobile 升级窗顺手提 patch。
