# GD2 复燃轮 · 执行卡（2026-11-27 立；E 轮 = Flyme 取证弹药兑换主件）

> **背景**：GD2 前摄（s5kgd2sp03，I2C 0x10 / id 0x842 / cci1-m1 AON）nura 侧
> ACK/链路全绿但 **MIPI 零包**（传感器 TX↔csiphy4 lane 层断层，108~122 轮；
> settle/patch/组保持/时序六连矩阵全负 → 判词「缺口 = FW 过渡时 FW 内部态」挂候补）。
> **复燃条件「新外部参照」已达成**（Flyme 取证轮 11-27：stock 满帧在流实录到手）。
> **目标**：按 stock 真值重配我方 GD2 驱动 → 上机看 MIPI 出包 → 复燃 = 研究墙破。
> 红线照旧；自刷授权（boot_b/ESP 腿 DTS 类）；cam-shot 单发间隔 ≥10s。

## 0 · 前置（宿主侧，开工时）

- [ ] 设备现态探测：devsh 连通 / `uname -v`=#139 / failed 计数 / devsh root
- [ ] nura 侧 GD2 当前配置取证（对拍用）：fork `s5kgd2sp03.c` 的
      link-freq / lane / settle / res 表 + r125 模块参数族现状
      （no_boot/no_patch/patch_once/settle_ms/dbg_state 全 0644）
- [ ] stock 对照档在手：`~/work/meizu20-m1/flyme-forensics-20261127/
      camera-front/dmesg.txt`（GD2 START 段）+ AGENTS 现态四件套

## 0.5 · 逆向对拍（阶段 0，用户拍板「逆向先做」——真值产出后才许进打靶）

**疑点驱动**：nura bin 解码 PLL = 795.43MHz（113 轮），stock 实跑 datarate
1804.8Mbps = **bit clock 902.4MHz**（差 12%）。若 stock res index 1（3264×2448@30）
对应**另一 PLL 档**而我方 cam-shot 档绑 795.43M，则**传感器 PLL 恒错档**，
PHY 扫频全负即得解释（零包墙头号候选真凶）。

逆向挖点（全部宿主侧零设备依赖，材料在手）：
1. **bin res 表逐档全解**（camx_regs_decode.py）：每 res 档的 PLL/VCO/datarate/
   mipi 参数——锁定 3264×2448@30（index 1）档真值 vs 795.43M；顺带核对我方
   cam-shot 用档
2. **stock FDT GD2 节点时钟树**（camcc MCLK/CSI 时钟 + 电源轨 + 复位引脚）
   vs 我方 DT 逐项（115 轮「FDT 全等」是审计口径，此处按 E 轮疑点重核时钟域）
3. **stock 编排时序实录**（camera-front/dmesg GD2 段：acquire→lane→START_PHYDEV
   →START_DEV 的先后与间隔）vs 我方 cam-shot 序列逐步差分
4. **csiphy4 完整参数面**：hs_settle/lp_settle/时钟 lane 配置 + settle 换算口径
   （camx 源码树 118 轮 + **KMD camera.ko 11-27 取证拉回[私有区]——stock 内核
   执行真相：lane_assign/0x1014 写序列/hs_settle 核内换算/csid 配序全在此 ko，
   符号未 strip；118 轮 marble techpack KMD 源码当地图 + kalama ko 当答案键
   对照 RE**）→ 5,000,000,000 的口径与核内换算
5. **tuned bin**（com.qti.tuned.shinetech_s5kgd2sp03.bin）：ISP 面补全（非 MIPI
   面，随档收集）

**产出 = 差异字节清单**（逐项列出 stock 真值 vs 我方现配），该清单即阶段 1
打靶件的修改单——禁跳过本阶段直接上机。

## 1 · 对拍（先精确对拍四件套，禁想当然）

| 参数 | stock 真值（11-27 实录） | nura 侧当时 | 差异字节 |
|---|---|---|---|
| Datarate | **1,804,800,000 bps**（= bit clock 902.4M/lane，link-freq 451.2M） | 扫频网格 12 档 link-freq 200-950M（= datarate 400-1900M，1804.8 在覆盖内但**逐档试过均零包**） | 待查实配值 |
| lane_assign / lane_enable | **0x3210 / 0xd5**（csiphy 寄存器 0x1014，与我方同款地址） | ? （查驱动 lane 配置源） | 待查 |
| Settletime | **5,000,000,000**（5s；stock camx 传参口径） | 试过 settle 1s / 8s 判负；**5s 值从未试过** | 待查 |
| 分辨率/fps | **3264×2448@30**（res index 1 = 8MP binning） | ? （查 bin 解码 res 表用档） | 待查 |
| PHY 路 | csiphy4 DPHY（同 nura） | csiphy4 ✓ 同 | 无 |

⚠注意：nura 侧当时扫频「逐档零包」与 stock 单档满帧矛盾 → **差异面大概率不在
datarate 单参数**，重点对 lane_assign/lane_enable 位形（0xd5 vs 我方 4lane 配置）
与 settle 传参口径（stock camx 5s = 大数直传，驱动内可能还有换算）。

## 2 · 打靶（阶梯制，每步上机验 csid 中断 delta；**前置 = 阶段 0 逆向产出**）

1. **r126 全真值件**：fork GD2 驱动按**逆向差异清单**+stock 四件套硬编（PLL 档 /
   settle 5s 口径 / 3264×2448@30）→ 构建 → 上机 → cam-shot GD2 单发 →
   `journalctl -k` csid4 中断 delta（≥数百/SOF 流）= 出包
2. **lane 位形变体**（若 1 负）：0xd5 逐位拆（0x80|0x55 = enable+4lane？对照
   nura csiphy 3P9 现役 lane 配置[3P9 满帧=基线]做位形差分）
3. **settle 口径变体**（若 2 负）：settle 参数换算面取证（stock camx 源码
   settleCalc vs KMD cam_csiphy 核内换算——118 轮源码树在手）
4. **FW 过渡态对照**（若 1-3 全负）：stock 与我方 init→START 全序列寄存器差分
   （r125 dbg_state 快照 + stock dmesg 无更多寄存器面 → 退到排 boot 序列编排差分）
5. **决策点**：1-4 全负 = GD2 判词回到「FW 内部态」，挂深候补（勿无限恋战）；
   任一步出包 = 研究墙破 → 清理扫频残料 → GD2 进 libcamera（后件）

## 3 · 验收判据

- **复燃 = cam-shot GD2 rc=0 满帧**（红盒/白纸场景）+ csid4 IRQ delta 健康流
- 次级 = 出包但数据异常（stride/fmt）→ 走 111 轮 stride 对账法（HW bpl 实值）
- 全负 = 零改动收兵（r126 留档或回滚，AGENTS 记判词 + 挂深候补）

## 4 · 雷区继承（GD2 轮旧账）

- hub_3 竞态（手踢 `echo 98c000.i2c > .../geni_i2c/bind`，r69+ 已自动踢，留意复发）
- 长曝连拍后立即重发 = csiphy 上电 async 域 D 态死锁（sysrq-b 救砖；单发间隔 ≥10s）
- camss 流挂 D 态 = 流进程禁 kill（sysrq-b 才救回）
- CCI 地址必过 CCI_REG16 宏（位宽编码，裸地址 = -EINVAL）
- res 组 patch 自洽页选但组间共享页态，插序列必审尾页（r122 事故）
- pm8008i 竞态（cell2 NO-DRIVER）挂 r72 候补，GD2 上电遇雷即记录勿恋战

## 5 · 顺带件（E 轮刷写/等待窗）

- sy7808 RE 残面推进（F 轮前置；宿主侧，零设备依赖）——若 E 提前收官可转 F
- accel claim 小案（C；零设备依赖，D-Bus 取证）
- r90 MP 收尾（B）——主件级，排面顺延
