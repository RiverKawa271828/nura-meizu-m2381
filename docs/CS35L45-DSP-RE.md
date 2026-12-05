# CS35L45 DSP 保护链逆向参考（活档，2026-12-05 深夜态）

> 本文 = CS35L45 扬声器保护（CSPL）逆向的单一事实源：架构、stock 答案键、我方实现、
> 开放悬案。执行叙事 = `docs/audio-protection-revival-card-20261201.md`（§0.6–0.8 排面）；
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
  ⚠ **尚未确认解析落地**（见 §4 悬案 3）；fw 包（r5）仍带原版 bin（c3b4d6ea）——
  任何固件包重装会冲掉机上注入版，durable 化（fw r6）等窗内数据定谳后再打。

## 4. 开放悬案（12-05 深夜态；Flyme 窗目标）

1. **★SEL 回落之谜**：route verify 时 SEL=9599（多次、含 retry boot），随后播放态
   SEL=8392（默认值）。已知事实链：
   - pre_run 写缓存 → cs_dsp_coeff_sync_controls 推送；force enabled=1 后仍回落
     （75dfc657 无效）→ 非（或不只是）enabled 门。
   - debugfs ctl 态（r180 播放中）：CAL_R=dirty、CAL_STATUS=clean、CAL_CHECKSUM=dirty
     ⇒ **sync 部分失败/被后续 reload 重置**（set 标记语义 = cs_dsp.c:834 写置位、
     :1082 清位——待查 :1082 所属路径）。
   - 关 fast-switch（txt 挪走）SEL 仍 8392 ⇒ 非 UPDATE_PARAM clobber（但当时的
     A/B 只测了「无声」没测 SEL，**证据不闭环**）。
   - cd 直写（running 态）cache=9599 但 SEL 不变 ⇒ CSPL 只在 init/reinit 读校准。
   - 注入版 bin 存疑：若 HALO wmfw 的 alg region 只有 HALO_XM_PACKED 型，
     ADSP2_XM 型注入块会静默跳过（find_alg_region NULL）⇒ XM 永远回到 bin 默认
     8392-triple ⇒ **每个 reload 都把校准打回默认** —— 与全部观察相容，待验证。
   - 「SEL=9599 的 verify 读数」来源存疑：verify 读数与后续 8392 的矛盾未解。
2. **stock 播放态活体**（历史三态 dump 全非播放态 = 证据类空缺）：Flyme 播放中
   SEL/Set 组/fast-switch/UPDATE_PARAMS_CONFIG 长什么样、SEL 是否也「回落」、
   stock 用什么顺序让校准与 UPDATE_PARAM 共存 —— 一窗定谳。
3. **stock bin md5**：若 ≠ 原版锚 c3b4d6ea = 我们一直在用错 blob。
4. fw r6（注入版 bin 入包）与 route 状态机终形 = 窗内数据后收口。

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

## 6. 资源与仪器

- 仪器：`tools/audio/thd-probe.sh`（纯音 THD+N + IMD 双音 1k+7k 模式）；
  `tools/audio/cs35l45-cali-inject.py`（bin 注入器）；`tools/audio/mic-probe.sh`。
- stock 真值源（窗内补齐播放态）：HAL XML（mixer_paths_meizu_stub.xml）+ vendor
  源码（本文 §2）+ 418 三态 dump（1127 版已丢失盘上零副本，窗内重采）+
  audio HAL .so（窗内拉取，RE 校准时序）。
- 本机对拍半边：`meizu20/meizu20-m1/linux-dsp-side-r180.txt`（r180 boot 全态）。
