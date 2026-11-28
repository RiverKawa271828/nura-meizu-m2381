# GN5 主摄轮 · 执行卡（2026-11-28 立）✅ **全线收官（2026-11-29）：ACK→出帧→GUI 取景→眼判全通，主战役里程碑达成**（残两面 AF/AWB = 候补池点名制，不复用本卡）

> **★现态速览（2026-11-29 文档清理轮补笔）**：阶段 0 逆向 ✅ → 阶段 1 写作 ✅（r146）→
> 阶段 2 上机窗 ✅（133）→ 阶段 3 Flyme 判别器 ✅（134：硬件活实锤）→ 阶段 4 复活轮 ✅
> **ACK 达成**（一百三十五：-110 真因 = 挂错总线，GN5 实总线 = **cci0 m1** 非 cci1 m1，
> §0.7 差异清单中总线行照 stock 已翻案）→ **残墙 = MIPI 零包**（一百三十六出帧差分轮：
> datarate 18 条 + CSID 0x208 + CPHY 写序两缺件修复上机 #157，判据面全绿仍零包 →
> **墙收束 = 传感器 TX↔PHY RX 锁定线域**）→ **一百三十七缺件定位（11-29 晨）：真缺件 =
> CSID `PHY_TYPE` 位**——stock `enable_csi2` 写 0x200 bit24 lane_type[C-PHY=1] + 0x204 bit6
> MISR_EN[=0x41]，主线 gen3 从不写；现机 r156 流窗读回 0x200=0x00402102（bit24=0）坐实；
> 靶 A `de_scramble` = stock 全树零写排除，靶 B/C 作废。**修复已落 fork `3b860f14a869`
> （仅 C-PHY 路径）未构建未上机（用户令找到就先收手）→ 下轮主件 = r157 出帧验证轮**
> （构建 → ESP v109 → verify → 双腿上机 → `/root/sweep/base.sh` 流窗读回预期
> 0x200=0x01402102 / 0x204=0x41 → **判据 = 0x240 total_pkts 递增**；仍零则 trio status
> 翻转实验 / T0 两段流 / T1 PLL 读回[`i2ctransfer -f` 必加]；详录 = experiment-log
> 一百三十七）。在机 = #157 + r156 + v108 + mu-r150 + device r90 + tools r17 + failed=0。
>
> **★终局（2026-11-29 晨 一百三十七·补段）：r157 出帧轮 ✅✅ 主摄首帧出图——24 轮零包墙破案收官**：r157/v109 上机 #158 failed=0 → cam-shot-rear **rc=0 满帧 15618240B**（此前全 rc=137 零字节）+ csid0 IRQ +11/10 帧 + RAW10 真实场景解码 + 3P9 真回归满帧 ✓；Heidelberg v9 独立撞车互证；⚠新雷 = 连发 <10s 多轮 → 看门狗复位 ×1（单发间隔 ≥10s 升硬律）；坑册 = verify[4] 钉子假红 + devsh 长链吞尾 + i2ctransfer `-f`。钉子 = r157 `3b860f14a869` + v109（裸 d4cb8a2c 读回精确命中）+ mu-r150 + device r90。残面 = 色彩/方向眼判 + GUI 链 + 寄存器落硅确认 + AF/OIS/OTP + p9 脚本一行修。详录 = experiment-log（一百三十七·补段）。**本卡使命完成 ✅ 归档候选。**

> **目标**：GN5 主摄（s5kgn5sp，50MP，0x8e5/0x7a，csiphy3 CPHY + **cci0 m1**[135 轮翻案；
> 立卡时误记 cci1 m1]）nura 侧驱动上机出图——**50MP 日用价值最高的相机**。
> **复燃前提优厚**：stock 满帧真值四件套全在案（11-27 取证轮实录）+ 113 轮 bin 全解
> 0 未解 + 3P9 配方包现成（cam-shot/驱动模板/mf 链）= 无 GD2 那种 FW 态之谜。
> 红线照旧；自刷授权（DTS 类）适用；**用户远程控制态先做宿主侧，上机/验证挂
> 用户在场窗（与闪光灯点亮窗拼车，一次上机双验收）**。

## 0 · 开工（下会话首跑三件照旧：记忆搬家 → pmos 主档 → 本卡 + AGENTS 现态）

- [ ] 设备现态探测（devsh 连通 / uname #144 / failed 计数）——设备全程可不动
- [ ] 素材盘点：`vendor-dig/out/` GN5 解码产物（s5kgn5sp-*.regs/decoded）+
      stock dmesg（camera-rear）GN5 段 + stock FDT 节点 + marble 源码
      （/tmp/marble-kmd 若被清 = 重拉 Pzqqt/android_kernel_xiaomi_marble
      techpack/camera，sparse clone）

## 1 · 阶段 0 逆向（全宿主侧，零设备；产出 = 差异清单后才许写作）

1. **bin 复核**（s5kgn5sp-*.regs）：CPHY 面（lane_assign 0x210 + lane_enable
   0x2a = stock 实录）+ res 表（4080×3060@30 2PD 主档 + 其余档）+ PLL 块 +
   init/patch 组结构——**抽 stock 实录值与 bin 逐项对拍**（GD2 教训：bin PLL
   公式不可信，以 stock dmesg 配对为准）
2. **stock dmesg GN5 段**（camera-rear/dmesg）：START_PHYDEV 实录 =
   **CPHY, Datarate 5661696000, Settletime 7200000000** + acquire→START_DEV
   时序 + res index（4080×3060@30）——照 GD2 四件套格式落表
3. **stock FDT GN5 节点**：csiphy3 + cci1 + MCLK 哪路 + rails（pm8008 族）
   + gpio 面 + eeprom-src（GT24P128 之类）——照 GD2 时钟树对拍格式
4. **★CPHY 支持面钉死**（本轮头号技术点）：
   - 上游 camss `camss-csiphy-3ph-1-0.c` = 3-phase 硬件路径**在树**；
     查 csiphy3 是否已配 3ph 版本 + `csiphy_is_3phase`/lane 配置 CPHY 分支
   - **link-freq 语义**：stock Datarate 5661696000（波特率）→ V4L2 link-freq
     换算（CPHY 三相符号率与 DPHY DDR 不同；用 marble cam_csiphy_cphy_*
     + camx 源码对拍钉死）→ **DT×菜单交集律**（GD2 -ENOENT 教训：改菜单必
     同步 DT endpoint link-frequencies）
   - mf 链路规划：csiphy3→csid?→vfe rdi?（3P9 用 csiphy2→csid0→rdi0，
     GN5 换 csiphy3 后 csid/rdi 分配查上游拓扑）
5. **OIS/AF = ROHM BU63169GWZ**：**先跳过 OIS 定焦拍摄**（actuator 后件）；
     AF 若 3P9 链可平移再议

**产出 = 差异字节清单**（stock 真值 vs 3P9 模板逐项），即阶段 1 修改单。

### 0.7 · 差异字节清单 ✅（2026-11-28 阶段 0 收官，全宿主侧零设备）

**stock 四件套实录**（camera-rear/dmesg 会话1 @1870.7-1871.0）：
res index **1** = 4080×3060 2PD@30（0xff0×0xbf4）；csiphy3 **CPHY** acquire；
lane_assign **0x210** + lane_enable **0x2a**（reg 0x1014）；START_PHYDEV
Datarate **5661696000** / Settletime **7200000000**（settle_cnt 公式 /2e8 → **36**）；
IFE[2] 12pix 3pd 2rdi。时序 acquire→start ≈ 330ms。

**bin 复核**（s5kgn5sp-groups.txt，38 组 0 未解）：
- g1 = res-1 模式组 **775 条纯直写**（**零 FIFO 窗/零 patch**，比 GD2 简单一档）；
  页选 = **0xfcfc** 家族（非 3P9 的 0x6028）；窗口/VTS 0x16d0(5840)/HTS 0x2ac0(10944)。
- g15 = initSettings **1213 条**（含 id-lock 0x0000←0x0015 + FW patch 块 0xdcxx +
  两处 delay：0x6018 1ms / 0x6014 20ms → 分段数组实现）。
- g10/g11 = 流开关 0x0100←**0x0103**/0x0000（delay 5ms）；g12/g13 = 组保持（不用）。
- 10 档 res 全枚举：g0 8128×6120 / **g1 4080×3060** / g3 4080×2296 / g4 2240×1260 /
  g5 2040×1148 / g8 3520×2640 …；全档 0x0114=0x0301 0x0112=0x0a0a(RAW10)。
- **Datarate 语义钉死**（3P9 标定法）：camx Datarate = 每 lane 线速率
  （3P9: 1471.94M ≈ payload×1.0525/4 实证）；GN5 CPHY = 2477 MSpS/lane×16/7
  （marble 表 2.5GSpS 档 bandwidth 5700M ≥ 5661.7M 首个命中档）。
  **link_freq = Datarate/2 = 2830848000 Hz**（V4L2 DDR 半率约定平移，文档注明 CPHY
  物理语义 = per-trio payload rate/2）；pixel_rate = link_freq×2×3lane/10bpp
  = 1698508800（fps 换算 ≈26.6 vs 30 nominal = VTS margin，非墙）。

**stock FDT GN5 节点**：cci1 **m1**（AON，GD2 同总线）/ MCLK2=tlmm**102**（cam2_default
主线现成）/ RESET=tlmm**118** / csiphy-sd-index **3** / 19.2M；轨 = **VIO pm8008i_l5 /
VDIG pm8008i_l2 / VANA pm8008i_l7**（VAF pm8008j_l7 = AF/OIS 独立轨，先跳）；
flash-src = camera-flash0（sy7808_0）；AF/OIS/OTP 三子件挂 cci1 m1（先跳）；
position yaw 180×roll 90 → rotation=<270>（rear 家族同 3P9）。
stock csiphy3 @acea000 = csiphy-v2.1.2 + shared-clks <1 0 0 0>（与 csiphy2/4 同款
= 无需 AON 特判，GD2 csiphy4 先例）。

**★CPHY 支持面钉死（头号技术点）**：
- fork 3ph 驱动 = 纯 DPHY（settle 公式 + gen2 lane 表），**CPHY 需自移植**。
- 移植源 = marble 2.1.3 hwreg（kalama 族）；**可信度验证命中**：其 DPHY lane0
  序列与 fork 在役 lane_regs_sm8550 逐值全等（0x8E/0xFE/0x01/0x0F/0x0A/0x60/
  0xB8/0x0C/0x52）⇒ 同代硅，3ph CPHY 表可信。
- lane 基址图：DPHY 0x000/0x400/0x800/0xC00 + CLK 0xE00；**CPHY 0x200/0x600/0xA00**
  （stride 0x400 同族交错）；lane_enable 位序 = DPHY BIT(2n) + CLK BIT(7)，
  **CPHY BIT(2n+1)**（0x2a = CPHY lanes 0/1/2 ✓）。
- 寄存器模型：0x1000=SW reset（enter 0x01 / exit 0x02→0x00→0x0E+3ms）；
  **0x1014 = LANE_ENABLE**（= fork CTRL5 同址 ✓）；0x1018←0x01（=fork CTRL6 ✓）；
  0x101C←**0x7A**（fork CTRL7 写 0x02 = DPHY 差异点，CPHY 照 marble 0x7A）；
  0x1084←0x00；per-lane 基表 28 条（settle 补丁 0x20C/0x208 +0x400n）+
  **2.5GSpS delta 8 条/lane**（0x270←0x00/0x274←0x03/0x278←0x20/0x288←0x20/
  0x28C←0x30/0x26C←0x3D/0x290←0x02/0x214←0x00，+0x400n）+ 0x108C←0x00。
- settle：`cphy_settle_cnt` 模块参数 **default 36**（stock 7.2e9/2e8；0=回退
  spec 公式）。DPHY 路径零改动（3P9/GD2 回归保护）。
- **mf 链规划**：csiphy→csid = 全 mesh 链接（camss_link_entities）→ GN5 走
  **csiphy3→csid0→vfe0 rdi0**（3P9 同款，cam-shot-rear.sh 只换 phy/尺寸/sensor 名）。

**修改单（阶段 1 落地项）**：
1. `drivers/media/i2c/s5kgn5sp.c`（照 s5k3p9sx.c）：id 0x8e5@0x0000（slave 0x7a
   → DT 7-bit 0x3d）；DATA_LANES 3；页选 0xfcfc；单 mode = g1 775 条 verbatim；
   init = g15 1213 条分三段（两 delay 处切）；link_freq 单值 2830848000；
   mbus = SGBRG10（3P9 GBRG 实证先例，首光眼判定谳）；
   **power_on 照 bin 序 = vana(1ms)→vdig→vio→reset assert(10ms)→mclk(10ms)→release**
   （与 3P9 vio-first 不同，NACK 则翻转候补）。
2. `camss-csiphy-3ph-1-0.c`：CPHY 分支（num_data==3 判别）照 marble 2.1.3 全序列。
3. DT：&cci1_i2c1 s5kgn5sp@3d 节点（MCLK2/cam2 pinctrl/tlmm118/pm8008i l5l2l7/
   rotation 270）+ &camss port@3（csiphy3_in，data-lanes <0 1 2> 无 clock-lanes =
   CPHY 约定，link-frequencies 2830848000）。
4. `tools/camera/cam-shot-rear.sh`（照 cam-shot.sh：csiphy3→csid0→rdi0，4080×3060）。
5. Kconfig/Makefile 补 s5kgn5sp 条目。

## 2 · 阶段 1 写作 + 构建（宿主侧）

- `s5kgn5sp.c`（照 s5k3p9sx.c 模板 + CPHY 差异）：按清单硬编 stock 真值；
  CCI 地址过 CCI_REG16 宏（位宽编码雷）；res 表按 bin
- DT：GN5 节点（csiphy3 CPHY + cci1 + MCLK + rails）——照 stock 翻译成主线
  binding 形态（GD2/3P9 同款手法）
- `cam-shot-rear.sh`（照 cam-shot.sh 模板，链路 csiphy3→csidX→rdiX）
- 构建 r146+（**天然包含 sy7808 EN 修复 1bd1f91b0eaf**）→ ESP/Mu 腿 →
  verify 全绿 → 备件态
- ⚠改源必先 commit 再 build（r117 死包教训）；--bump 在手改 pkgrel 之上再+1
  （数字跳位无害，判完成只认产物落盘 + 内容实证）

## 3 · 阶段 2 上机窗（用户在场验证；闪光灯拼车）

1. 三腿上机（upgrade.sh --apk r146 --esp v10x → fastboot boot_b mu-r14x）
2. **boot 自动 probe sy7808 = 可能闪一下（预期内）**——用户知悉即可
3. **拼车点亮窗**：dmesg ACK 验证 → torch 低档 `echo 2 > white:flash/brightness`
   （~35mA）→ 眼判 + 电流差分（qcom-battmgr-bat）→ flash strobe 一发 =
   **S2 长案终审**
4. GN5：probe/ACK 验证 → cam-shot-rear 单发（间隔 ≥10s）→ csid IRQ delta
   判出包 → 出图后色彩/方向眼判（3P9 GBRG 教训：真线序实证定谳）
5. 收官：S2 判词 + GN5 判词双落账（experiment-log + AGENTS + 记忆）

## 4 · 雷区继承（相机轮旧账全档）

- DT×菜单交集律：改 link_freq 菜单必同步 DT endpoint（GD2 -ENOENT）
- camss 流挂 D 态 = 流进程禁 kill（sysrq-b 救）；timeout -s KILL 唯一门
- 长曝连拍后立即重发 = csiphy 上电 async 域 D 态死锁；单发间隔 ≥10s
- hub_3 竞态（手踢 bind；r69+ 自动踢，留意复发）
- CCI 地址必过 CCI_REG16 宏；res 组 patch 自洽页选（r122 事故）
- geni i2c hub 适配器号漂移（hub_3=5/hub_2=6 同款坑，别按固定编号找）
- /proc/interrupts grep 勿带尾空格 pattern；csid 计数跨相机累计误读
- pm8008i 竞态（cell2 NO-DRIVER，r72 候补未还）——GN5 上电遇雷记录勿恋战
- CMA 池 32MB = SoftwareIsp 缓冲上限（61.7MB 案）；GN5 全分辨率 4080×3060
  走 SoftwareIsp 可能撞 CMA——cam-shot 直采（rdi 路径）不受影响，GUI 面
  独立评估
- 用户远程控制态：上机/点亮全部挂在场窗；宿主侧构建/写作可无人值守
