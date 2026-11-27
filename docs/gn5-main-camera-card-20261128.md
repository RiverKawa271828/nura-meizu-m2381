# GN5 主摄轮 · 执行卡（2026-11-28 立；下会话主件）

> **目标**：GN5 主摄（s5kgn5sp，50MP，0x8e5/0x7a，cciphy3 CPHY + cci1）nura 侧
> 驱动上机出图——**50MP 日用价值最高的相机**。**复燃前提优厚**：stock 满帧真值
> 四件套全在案（11-27 取证轮实录）+ 113 轮 bin 全解 0 未解 + 3P9 配方包现成
> （cam-shot/驱动模板/mf 链）= 无 GD2 那种 FW 态之谜。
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
