# CS35L45 DSP 保护链逆向参考（活档，2026-12-05 深夜态）

> 本文只作 DSP 取证参考。现行媒体和通话路径均须保留 CSPL 保护。历史旁路实验不得照做，当前操作见[音频手册](AUDIO-METHOD.md)。

> 本文 = CS35L45 扬声器保护（CSPL）逆向的单一事实源：架构、stock 答案键、我方实现、
> 开放悬案。执行叙事 = `docs/archive/audio-protection-revival-card-20261201.md`（§0.6–0.8 排面）；
> 战役叙事 = pmos experiment-log（一百四十三）。方法论（出声必需清单/UCM/tplg）=
> `docs/AUDIO-METHOD.md`，本文不复述。

## 1. 芯片与算法架构（本机实测量）

- **双 CS35L45**：SPK @ i2c7-0x31（右声道调参 right.bin）、RCV @ i2c7-0x30（left.bin）。
  HALO 核心 DSP，固件 = `cs35l45-{spk,rcv}-dsp1-spk-prot.wmfw`（v0.61.0，5 algorithms）
  + 同名 `.bin`（Y 内存参数 + 系数控件描述）。
- **CSPL**（Cirrus Smart & Protective Loudspeaker）= 保护算法本体，mailboxes 控制：
  - `DSP_VIRT1_MBOX_1` @0x11020 = host→DSP 命令；`DSP_MBOX_2` @0x11004 = FW 状态。
  - 命令族（cs35l45.h）：NONE=0 / PAUSE=1 / RESUME=2 / REINIT=3 / STOP_PRE_REINIT=4 /
    HIBERNATE=5 / OUT_OF_HIBERNATE=6；状态：RUNNING=0 / PAUSED=1 / RDY_FOR_REINIT=2 /
    HIBERNATE=3。
  - ⚠ i2c-dev 直读（i2ctransfer -f）在驱动占位态**返回全零假数据**（DEVID 读 0 实锤）
    ——寄存器级取证只能走 regmap debugfs（cached）或系数控件读数，勿信 i2c-dev。
- **XM 系数字位**（debugfs controls 表，alg 0xCD）：CSPL_ENABLE=0、CSPL_COMMAND=1、
  CSPL_STATE=2、CSPL_ERRORNO=3、CSPL_TEMPERATURE=4、CSPL_OVERSIGHT_GAIN=5、
  CAL_R=7、CAL_AMBIENT=8、CAL_STATUS=9、CAL_CHECKSUM=10、CAL_R_SELECTED=11、
  CAL_SET_STATUS=12；SPK_OUTPUT_POWER=0x4b、BDLOG_MAX_EXC=0x44。基址 0x2800808。
- **启动门槛**（ROG5 移植实证 + 本机）：CSPL init 需 XM 同时持有 CAL_R(7728..10454)、
  CAL_STATUS=1、CAL_CHECKSUM=CAL_R+1，**且必须在 start_core 之前就位**（init 一次性
  读取；运行中写 `cd CAL_*` 不触发重读，SEL 不变——12-01 实测 + 12-05 复证）。
- **★带电 init**（12-05 定谳）：CSPL init/select 需要**功放带电**（GLOBAL_EN on，
  init 要测 VMON/IMON/环境）。无流状态（无 GLOBAL_EN）的 DSP boot = 保护核 inert：
  SEL=0、遥测控件 disabled（读 EPERM/missing）、SPK_OUTPUT_POWER 播放中恒 0。
  判别法：对 V-RW 控件（如 RTLOG_ENABLE）写读回——读得回 = 读路径健康，零=真遥测。
- **遥测语义**：CSPL_STATE=0 只是「报告 RUNNING」不保证真在算（12-01 已证）；真活体 =
  OVERSIGHT_GAIN（0x00100000 = 1.0 中性；偏离 = 限幅动作）、TEMPERATURE 爬升、
  BDLOG_MAX_EXC 变化。**CAL_R_SELECTED = CSPL 实际选用的 Re** —— SEL≠CAL_R = 保护
  模型用错喇叭参数 = 限幅过狠（音量小+音质差，12-05 耳判实证）。

## 2. stock 答案键（vendor 源码级，m2381-gki-modules-src）

出处 = `meizu20/meizu20-m1/m2381-gki-modules-src/meizu/{cs35l45,cirrus-calibration}`
（GKI 模块源归档；比运行时 dump 更硬）。两外仓（gki-build / baizhi958216-m2391）
零新料；m2391 = 主线 7.5 期形态（CSPL_MBOX PAUSE/RESUME/hibernate），仅作 rebase 参照。

1. **`DSP Set CAL_R/CAL_AMBIENT/CAL_STATUS/CAL_CHECKSUM`**（vendor wm_adsp.c:3612）=
   四个 SOC_SINGLE_EXT，put **只写驱动缓存**（wm_adsp.h:75-78 四字段），不碰硬件
   ⇒ stock 结构性无「运行中写 CAL」时序问题；`CAL_R` put 自动推 checksum=R+1；
   init 默认 8392/30/1（wm_adsp.c:10-12）。
2. **apply 时机** = `wm_halo_apply_calibration`（wm_adsp.c:3360）：DSP boot POST_PMU 内
   enable_core 后 / start_core 前，按控件名写 XM（WMFW_ADSP2_XM, alg 0xCD）；
   SPK_PROT 档只写 **R→STATUS→CHECKSUM**（不写 CAL_AMBIENT——那是 SPK_CALI/DIAG 固件
   档才有，带 readback 日志）；随后 `wm_coeff_sync_controls`。
3. **`CAL_SET_STATUS` 内核从不写**（stock 值 2 = HAL 写 coeff ctl；Set=2/Default=1）。
4. **stock DAPM**（vendor cs35l45.c:360-630）：`BBPE Enable` = DAPM 开关
   （BLOCK_ENABLES2=0x201C bit13，Entry→Exit 图）——我方 r178 的 Preload PRE_PMU
   前置写 = 等效简化（上机读回 0x2010 ✓）；`DSP1 Boot` supply(pole 200) = MEM_RDY +
   CCM_CORE_RESET + halo_start_core + **virt2 MBOX ACK 等 100ms** + GPIO 配置；
   loader PRE_PMU = booted 守卫(-EPERM) + PLL_FORCE_EN 置、POST_PMU = wm_adsp_event +
   PLL_FORCE_EN 清；fast-switch = DT `cirrus,fast-switch` 文件表 enum +
   "Fast Use Case Switch Enable" 上升沿；Amplifier Mode = {None,SPK,RCV} 三态
   （RCV=RCV_EN+BST关+HVLV LV+DRE off+13dBV）。
5. **fast-switch**（vendor cs35l45.c:823-975）：`cs35l45_do_fast_switch()` = 读
   txt（DT cirrus,fast-switch 文件表；m2381 = spk-music.txt/rcv-music.txt）→ 写
   `CSPL_UPDATE_PARAMS_CONFIG`（YM, 0xCD）→ `CSPL_COMMAND=8`（UPDATE_PARAM）→
   轮询 STATE==RUNNING 5×100µs。**st 用 UPDATE_PARAMS_CONFIG 首字 =
   `00 00 00 40 00 00 00 04 00 00 03 00`**（=64,4,768,1237 = spk-music 头）。
6. **cirrus_cali.c**（209 行）= `/dev/msm_cirrus_playback` misc + sysfs：6 校准字
   persist 私有槽（128B 文本 "v0..v5"，L=cal[2]/R=cal[5]，
   `resistance = cal×10000/0xD56000`）；ioctl 全不碰 DSP，纯协议层。

## 3. 我方实现态（r180 / fork 75dfc65739a7 / device r103）

- **S1 内核**：`DSP Set CAL_*` 四控件（缓存；CAL_R put 推 checksum）+ `dsp->pre_run`
  钩子（cs_dsp_run 内 enable_core 后/sync+start 前；**必须 unlocked 原语**
  cs_dsp_get_ctl+cs_dsp_coeff_write_ctrl——wm_adsp_write_ctl 自死锁）+
  boot 后 `cs35l45_dsp_cal_verify`（CSPL_STATE/CAL_R_SELECTED 日志）+
  `MODULE_IMPORT_NS("FW_CS_DSP")` + **force ctl->enabled=1**（75dfc657，见 §4 悬案）。
- **S2 route.sh**（r103）：DSP Set 调用（Preload 三段舞退 `--legacy`）+ fallback 反转
  （失败=标志文件不自动直驱）+ **带电 CSPL init**（0.6s 静音 PA 脉冲供电后验证）+
  三哨兵（DACPCM / CAL_R_SELECTED 自愈 / 音量）。UCM 零改动（r100 判词）。
- **bin 校准注入**（12-01 配方，`tools/audio/cs35l45-cali-inject.py`）：WMDR 追加
  XM item（type=5/ADSP2_XM, id=0xCD, ver=0x814E0000, offset=28=word7, len=16B,
  data=R/AMBIENT/STATUS/CHECKSUM 大端）。在机已注入（spk 9599 / rcv 8626）。
  ✅ **12-06 离线定谳：注入块完全落地**（格式/寻址/加载三重证明，见 §4.1）；
  **但 r179 起为死码**——每次 boot 被 pre_run+sync 覆写（见 §4.1 时序）。fw r6
  （注入版入包）**判负不打**：保持 fw r5 原版 bin = stock 对齐；机上注入版无害
  （被覆写），设备窗顺手恢复原版。

## 4. SEL 回落悬案（12-05 Flyme 窗采证 → 12-06 离线终审定谳）

0. **窗内活体（播放态 + 暂停态双采，tinymix 全量 421 控件）**：
   - **stock SEL 不回落**：播放态 CAL_R_SELECTED = 9599/8626 = CAL_R，**暂停态也
     保持不回落**（XM 持有校准跨流起灭；TEMPERATURE 播放中爬升、暂停回落=遥测活）。
     ⇒ 回落到 8392 = **纯我方** reload 路径行为：每次 reload 被打回 bin 默认
     —— 首要嫌疑不变（ADSP2_XM 注入块 vs HALO region 类型），但已可拿窗内拉回的
     **stock 原版 wmfw/bin 直接解析 region 类型定谳**（存 flyme-forensics-20261205/）。
   - **stock 播放全链绿**：CSPL_STATE=RUNNING / ERRORNO=0 / SET_STATUS=2（HAL 写）/
     BBPE On / fast-switch On(spk-music.txt) / 双 amp Amplifier Mode=SPK；
     OVERSIGHT_GAIN=1.0 中性（满音量快照无限幅动作）。
   - **③ 关闭**：stock bins = 原版锚逐字同（spk prot `c3b4d6ea` / rcv prot
     `5700b016` / wmfw `6d1234f4`，三档固件共用一 wmfw）。无「用错 blob」问题。
     新增资产 = **cali/diag 两档固件**（校准/诊断专用，bin 各异）+ 10 个
     fast-switch 场景 txt（spk/rcv × music/game/movie/voice/music-out）。
   - **persist 出厂槽完好**：`[1 8627 8626 | 1 9600 9599]`（L=RCV/R=SPK）+
     resistance 13Ω——9008 整刷没碰它；**我方注入值 = 出厂真值**。校准读取通道 =
     `/sys/devices/virtual/misc/msm_cirrus_playback/{calibration_data,resistance}`。
   - **新发现编排层**：ADSP 侧 `capi_cirrus_sp.so`（/vendor/lib/rfsa/adsp）+
     PAL `handleCirrusSpDelta`（切 delta 前后静音扬声器，logcat 实录）⇒ stock
     保护链 = wmfw CSPL + ADSP capi + PAL 编排三层，我方此前只对标了 wmfw 层。
   - **stock 读数技法（长期有效）**：stock **无 debugfs**（只 tracefs）⇒ XM 读数
     走 **ALSA byte 控件 `cspl_XM_struct_t`（612B）tinymix 全量 dump**；
     字段映射 = dump word d ↔ alg word d+2（CAL_R/CHECKSUM/R_SELECTED 三锚标定，
     OVERSIGHT=0x00100000/AMBIENT=23°C/SET=2 全落位互证）。
   - **★用户新事实：stock 现在也沙沙**（stock 时代参照记忆 = 干净）+ stock 软件
     变量全绿 ⇒ 「沙沙」主导假设翻回**喇叭物理损伤**（过驱测试期 50% PA
     THD −7.5dB 长期研磨）。判别双验：①Flyme 上蓝牙耳机放同曲（干净=硬件，
     仍沙=源/感知）②回 nura 后 thd-probe A/B 对 12-01 基线（当时 35% PA
     −30.9dB）。

1. **★注入块落地性定谳（2026-12-06 离线终审，stock wmfw/bin + fork 源码 + 设备
   debugfs 活体三方对拍；解析器 = `tools/audio/cs35l45-wmfw-dump.py`）**：
   - **落地证实（三重）**：①格式层——cs35l45 注册 5 个 DSP mem region
     （PM/XM/YM PACKED + XM/YM UNPACK24，cs35l45.c:1719），bin item type=5 有专属
     UNPACK24 窗；halo wmfw setup 为每算法建 4 个 alg region（type 5/0x11/6/0x12
     @同 base，cs_dsp.c:2148），(type=5, alg=0xCD) 必命中；版本不匹配仅 WARN。wmfw
     解码：alg[0] id=0xCD xm_base=0x202 ym_base=0x27（Halo2 packed 线格式破解后
     五路互证：vendor=2/fw=0x4FA00/v0.61.0/n_algs=5 + F204/F205/F206/F20B base 与
     debugfs 活体逐一吻合）。②寻址层——bin item offset=**裸字节**尾加
     （`reg=region_to_reg(mem,base)+offset`，cs_dsp.c:2367-2369）⇒ 注入块写址 =
     0x2800000+0x202×4+28 = **0x2800824 = 活体 CAL_R 寄存器精确命中**，16B =
     CAL_R/AMBIENT/STATUS/CHECKSUM 四词全中；stock bin 自身 item[1]（YM off 408B
     = word102 = CSPL_CONFIG 位址）同语义自证。③加载层——内核 bin item 步进 =
     4B 对齐 `(len+20+3)&~3`（cs_dsp.c:2412）⇒ stock 尾部 0x00 = item[4] 对齐
     pad（非游离字节），stock/注入版 bin 均干净收尾 load 成功。
   - **但 r179 起注入 = 死码**：boot 序 = power_up[wmfw load → **bin load（注入
     9599 入 XM）**] → cs_dsp_run[enable_core → **pre_run（cache→ctl cache）** →
     **sync_controls（推 XM）** → start_core → CSPL init 读 XM]。pre_run+sync 在
     bin 之后、init 之前**每次覆写** ⇒ 注入值活不过同一次 boot。r178 时代（无
     pre_run）注入是唯一写者（当年 verify 9599 全靠它，机制真实有效）；r179 起
     被 S1 覆写。「首要嫌疑 = 注入块未落地（region 类型不匹配静默跳过）」**整体
     证伪**。
   - **SEL 回落 8392 根因收窄 = boot 时驱动 cache 是默认值**：铁证 = r180 boot
     日志 `calibration set for boot: CAL_R=8392 STATUS=1 CHECKSUM=8393`（boot 期
     amps 触发的 DSP boot，route.sh DSP Set 尚未跑 → pre_run 写默认 triple）。
     r180（75dfc657）已修 enabled 门一面；**残余 = 播放 boot 的 cache 供值时序**
     （为何那次 boot cache 回 8392：候选 = boot 期竞态 / 哨兵重校准值 / 模块态
     重置）。**下设备窗判据 = 播放 boot journal 的 pre_run 行 CAL_R 值**（一眼定
     cache 态）+ boot 全 timeline（amps boot vs route.sh DSP Set vs 播放）。
2. ~~stock 播放态活体~~ ✅ 已采（见 §4.0）；历史三态 dump 证据空缺已补。
3. ~~stock bin md5~~ ✅ 关闭：= 原版锚。
4. ~~fw r6（注入版 bin 入包）~~ **判负不打**（12-06）：注入无效果（被覆写），
   真值供给唯一正道 = DSP Set cache（stock HAL 语义：path enable 前供值）；fw r5
   原版 bin 即终形（机上 bin 已确认 = 原版锚 c3b4d6ea/5700b016，12-06 回程重刷
   时已恢复）。

## 4.2 设备窗验证（12-06 深夜：kernel 链健康实锤 + route.sh 三 bug 全落网 + r104/r105 修复）

受控实验（devsh + journal 实时）：

- **kernel 链健康**：手动 `DSP Set 9599` → Preload 0/1 → 静音脉冲 → journal
  `pre_run CAL_R=9599` → SEL 活读 `0x25,0x7f`=9599，**连打两次流边界脉冲后
  SEL 稳定 9599 不衰减**——「CSPL reinit 衰减」也是假象（衰减态 = 从未吃上
  正确 cache 的 boot）。r178 时代（无 pre_run）注入是唯一写者 = 当年 verify
  9599 全靠它，机制真实；r179 起被 pre_run+sync 覆写 = 死码。
- **route.sh bug ①（cache 晚供）**：cset 循环里 AMP Enable/Firmware toggle
  先触发 boot（00:13:33 journal：boot#1 pre_run = **8392** 默认值），9599 之后
  才写 = 只进驱动私有缓存、永不达 DSP（cd CAL_R cache 实读 0x20c8=8392 为证；
  全 journal 仅 2 条 pre_run = pulse 没触发第二次 boot）。
- **route.sh bug ②（verify 假绿）**：`verify_amp()` 里嵌套函数引用 `"$2"` =
  **自身空参数** → SEL 检查退化为「输出含 values= 即过」→ 报 RUNNING 的同一秒
  遥测 SELECTED=0x20c8（00:13:34 journal 双行对照）。`dsp_is` 还被 amixer 的
  元件宽度行（`; ...values=4`）污染 → r104 改为锚 `: values=` 行 + 显式传参。
- **route.sh bug ③（哨兵 no-op）**：spec 解析 `cut -d: -f6-9/-f10/-f11` 对
  5 字段 spec 全切空 → dsp_set_cal 空参数即 return 1 → **r33 起「自愈」从未
  真跑过**（每次哨兵开火 journal 零 pre_run 为证）。r104 改显式字段（十进制
  派生 hex）。
- **修复（pmaports r104 `c32e92b` + r105 `acaa9ab` + r106 `c4e50a0` + r107 `128e888`，纯 apk 腿零内核改动）**：
  ①cache-first（DSP Set 提前到 mixer loop 之前 = stock HAL 形态）②verify 显式
  传参 + `: values=` 锚定 ③哨兵解析修复（heal = 完整校准 boot：cache + Preload
  0/1 + 带电脉冲）④r105 冷 boot 有界重试（route 跑在 PA 之前，诚实验证下首炮
  必败——r103 的盲 verify 一直在掩盖这一步；6 次 ×45s 等 PA 起来收敛）⑤r106
  **校准脉冲 0.6s→3s**——冷 boot journal：每发 attempt 都 boot 且 cache 正确
  （pre_run 9599/8626 逐发在案），但 **CSPL init 挤不进带电窗**（0.6s 脉冲被
  boot 吃掉 ~0.4s，GLOBAL_EN 中途断 → SEL 停 0；内核 boot 即读 SEL=0 也是
  同一佐证），init 完成与否变成脉冲时机彩票；3s 静音让 verify 轮询落进带电窗。⑥r107 **DACPCM=DSP_TX1 进交付路径**（第五机理：CSPL init 只在 DSP TX 路径进 DAPM 图时完成——mux 在别处时流只上电功放，init 永不结束 SEL 恒 0[fast-switch「CSPL running」是 stale RUNNING 报告]；实测钉 DACPCM+一发脉冲 = SEL 9599/8626 即刻落位。旧「校准成功才切 DACPCM」自败[校准本身就完成不了]且失败时留默认 ASP_RX2 = 字面直驱，违 12-04 禁令——r107 在 mixer loop 钉死 DSP_TX1 = 交付恒为保护链）。
- **上机验收（12-06）**：r104 部署后热重启 route → 双 amp SEL 真值
  SPK 9599 / RCV 8626（telemetry 报真值）+ DACPCM 双 DSP_TX1 + RCV 重试路径
  实打实落 boot（journal `01:44:39 pre_run CAL_R=8626`）；**全新冷 boot
  boot#1 pre_run 直接 = 9599/8626**（对照修复前同位置 = 双 8392）。

## 5. 坑册（本轮新增）

1. checkpatch ≠ 编译自检（7.3 习语 `snd_kcontrol_chip`；首发白死一跑）。
2. cs_dsp 符号 = `FW_CS_DSP` 命名空间，须 `MODULE_IMPORT_NS`（modpost 拦截）。
3. `wm_adsp_write_ctl` 拿 pwr_lock；cs_dsp_run 语境（pre_run）必须用 unlocked 原语
   cs_dsp_get_ctl + cs_dsp_coeff_write_ctrl（后者的 EPERM 检查只拦 VOLATILE，
   无 W 位也能写）。
4. `Firmware:Protection` cset 自带 boot（wm_adsp toggle_preload）⇒ 控件写入序必须
   早于 Firmware put（否则首次 boot 用默认值）。
5. 无流 boot（无 GLOBAL_EN）CSPL init 挑不起来（§1 带电 init）。
6. i2c-dev 直读（i2ctransfer -f）在驱动占位态返回全零假数（DEVID=0 实锤）；
   寄存器取证 = regmap debugfs / 系数控件 / V-RW 写读回判别。
7. cs_dsp_coeff_sync_controls 只推 `enabled && set && !volatile`；`ctl->set` 在
   cs_dsp.c:834（写入）置位、:1082 清位（路径待查）。
8. devsh 默认读窗 6s 截断长命令（--wait 显式）；shell 哨兵勿用 `pgrep -f` 自匹配
   模式；wm_adsp ctl 名匹配 = strncmp 前缀（"CAL_R" 也匹配 "CAL_R_SELECTED"，
   cs_dsp_get_ctl 取列表首个——写 CAL_R 时若列表序不利会写错控件，未证伪）。
9. **wmfw region 头 = `[offset:3B LE][type:1B][len:4B LE]`**（cs_dsp.c:1606-1607
   同一 union 双读：offset=le32&0xffffff / type=be32&0xff）——按「4B 大端 type」读
   会得到 0x38000005 这类错位假值。
10. **Halo2 packed 线格式 = 12B 组 3×BE32 寄存器装 4×24bit 词**（R0=w0低24+w1高8 /
    R1=w1低16+w2低16 / R2=w2高8+w3全24；解码式见解析器文件头）——按 3 字节均匀
    切会得到 <<4 错位值。破解法 = 已知真值（fw id/vendor/版本/n_algs）暴力锚定。
11. **bin item offset 与 ctl offset 单位不同**：bin item offset = **裸字节**尾加
    （cs_dsp.c:2367-2369，region_to_reg 之后）；ctl offset = **词**（在
    region_to_reg 内乘 stride）。混用 = 写址差 stride 倍。
12. **内核 bin item 步进 = 4B 对齐 `(len+20+3)&~3`**（cs_dsp.c:2412）——不对齐步进
    解析会把 item pad 当游离字节，误判「文件尾不齐 → 注入会 EOVERFLOW」假警报；
    stock bin 尾部 0x00 实为 item[4] 对齐 pad（Windows 工具 NUL 尾）。
13. cs35l45 DSP mem region 同时注册 packed(0x10/0x11/0x12) 与 UNPACK24(type5/6)
    双窗（cs35l45.c:1719）——type5 item 不是「无家可归」，勿凭 HALO 常识判死。

## 6. 资源与仪器

- 仪器：`tools/audio/thd-probe.sh`（纯音 THD+N + IMD 双音 1k+7k 模式）；
  `tools/audio/cs35l45-cali-inject.py`（bin 注入器）；
  `tools/audio/cs35l45-wmfw-dump.py`（wmfw/bin 结构解析器：region 表 / alg 表 /
  item 寻址对拍 + Halo2 packed 解码，12-06 定谳仪器）；`tools/audio/mic-probe.sh`。
- stock 真值源（窗内补齐播放态）：HAL XML（mixer_paths_meizu_stub.xml）+ vendor
  源码（本文 §2）+ 418 三态 dump（1127 版已丢失盘上零副本，窗内重采）+
  audio HAL .so（窗内拉取，RE 校准时序）。
- 本机对拍半边：`meizu20/meizu20-m1/linux-dsp-side-r180.txt`（r180 boot 全态）。
