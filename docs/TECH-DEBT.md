# 技术债表（唯一一份，2026-10-23 收拢建档）

> 本表 = 全项目临时做法/绕行/已知欠账的**唯一**集中地（此前散在接续卡、MANIFEST、
> 记忆库三处，现收拢于此，原处只留指针）。格式与去留规则照 android-mainline-port
> skill 的纪律 §2：每条写清做了什么、放哪、为什么、影响、**去掉的条件**。
> 规则：加临时做法与登记本表同一提交完成；"还没做的功能"不进本表（进接续卡排面）；
> 定期按影响排序挑下一批还债。
> 状态词：在册 / 已还 / 转永久。

## 一、技术债

| # | 债 | 在哪 | 为什么暂时需要 | 影响/风险 | 去掉的条件 | 状态 |
|---|---|---|---|---|---|---|
| TD-01 | `no_console_suspend` 保险件（内核 cmdline） | 内核包 cmdline，r72 起随包 | printk console 挂起路径上游回归（9e70a5e109a4），挂死=s2idle 睡死时代真凶；上游未修（7.3 复核） | 零成本保险件；副作用≈无 | **上游修复合入 stable + 本机连续多轮 Y 态实机验证稳定**。10-21 设备日 Y 态 3/3 全活 = 摘除候选（rc6 亦 3/3 未死 = 回归时序依赖，保险件零成本建议留），r92 轮留用户拍板 | 在册 |
| TD-02 | ath12k 0012 三件 carry（5G 频段修复族） | 内核 fork meizu20-t4b | 单 pdev freq range 回归（0d777aa2ca77）上游未修（v7.3 复核：Shenghan 系列全不在），不 carry 则 5G 塌缩 | 每次重放随车；语义 sanity 负担 | 上游合入 Shenghan 系列即摘 | 在册 |
| TD-03 | bloff=1 工程解（灭屏不让 DDIC 睡） | ~~device 包 preset / 设备日用态~~ 已摘：驱动 `bloff_default=false`（fork `2da7ac419574`，r95 起日用默认 = 真睡路径） | 唤醒花屏病根未根治前的日用绕行；**2026-11-19 D4-1 冷启等价化判过 + 科学解验收属实**（三形态×两时长×灭屏面全净）⇒ 工程解失必需性，用户拍板「摘除，现在做」 | 灭屏功耗面微变（AMOLED 真睡 sleep-mode 电流 vs 黑帧近零）；module_param 保留 = 运行时逃生门（`boe_meizu20.bloff_default=1` / `knob bloff`） | **已还**（r95/v75 上机 #96，新默认态 bloff=0 抽查全净） | **已还（2026-11-19）** |
| TD-04 | 在机 rootfs = CI r86-phosh（非发布面） | 设备现态 | 10-18 深夜刷回取证用；非 r91 发布面 | waydroid/flatpak 缺位、device r60（无 iio fork r3 闭合时曾热修）、fw r3 | 择时重刷 r91 rootfs（发布面 8 件制）即清账；不急 | **已还（11-19 回位直刷 r91-phosh rootfs，首 boot 验收全绿）** |
| TD-05 | apk 腿 `--allow-untrusted` 配方 | upgrade.sh / flash-batch 配方 | CI rootfs 烤 CI 临时钥（pmos@local-6acea657），本地钥（6aaed2ab）签的包必 UNTRUSTED 假绿（RC=99 零输出） | 绕过签名校验=信任链降级（仅本地升级腿）；换钥路径无人审计 | CI rootfs 改烤发布面本地钥，或包目录统一钥源后撤旗子 | 在册 |
| TD-06 | ~~NCM 网段漂移（172.16.42.x→10.42.0.x）~~ | ~~设备重启后；devsh 硬编码 172.16.42.1~~ | ~~NM 双系统残留行为~~ **2026-11-19 用户定谳：非 NM 漂移，是用户手动更改 USB 模式所致，设备行为正常** | 无（正常态） | 无需去债 | **关闭（根因 = 人工操作）** |
| TD-07 | ESP v71 同号异字节（CI gz `f08139e3` vs 本地 gz `6fe7811a`=#92 在机件） | Release r91 发布面 vs 在机 | CI ESP 推导撞号（v71 已被本地先建先钉占用，CI 又生成一份同号件） | 发布面 ESP 与在机 ESP 字节不同但同源同版本；读回验收口径已按"CI 件对 CI 件"记档 | 下次发布轮验证「max(release, pin)+1」推导防撞号后转记档 | 在册 |
| TD-08 | 内核 fork tarball（270MB）gitignore + pmaports 提交 `--no-verify` | pmaports APKBUILD 提交流程 | pre-commit 钩子要求 source= 全件入 index，但 tarball 不进仓 | 校验被绕过（checksum 由构建实证兜底）；新人不知情会困惑 | 无干净解（上游化已终判弃用）；保留惯例，靠本文档知会 | 转永久 |
| TD-09 | ~~Mu 链无 initramfs（root=/dev/sda22 烤死在 cmdline）~~ **✅ 已还（2026-12-05 启动链升级）**：Mu 传 cmdline（`\nura\boot.conf` → LoadOptions）+ initrd（EFI_LOAD_FILE2 厂商媒体句柄）+ ESP 内置 14.1MB initramfs；生效 cmdline = `root=UUID=32e82d30-…`（实测 `/proc/cmdline` + `Freeing initrd memory: 13840K`）。救援条目 = boot.conf `[1]`（无 initrd/built-in cmdline）+ 标准 UEFI BootManager 菜单 | ~~内核包 cmdline + Mu~~ 现 = `script/build-esp.sh` 生成 `\nura\boot.conf` + Mu `NuraBootLib` | ~~Mu 不传 initrd~~ 已传 | ~~换根分区/UUID 即废~~ 已 UUID 化 | 去债条件已满足；内核 CONFIG_CMDLINE 本体清理已随 r181 落地（debug-shell 摘除 + 内核/设备包 APKBUILD 注释纠偏，2026-12-06 P5） | **已还** |
| TD-10 | ~~**meizu-wfi.service = 开机 disable 全部深度 cpuidle 态**~~ **✅ 已还（2026-11-27，device r86 在机）**：包内原件随 r86 退场（APKBUILD 摘 source/preset enable + pkgrel 86）+ 机上 /etc mask 残链由 tmpfiles `meizu20-retire-wfi.conf` 首 boot 清扫实证 + fresh boot 深态即开（8 核 dis=0）+ 蜂窝/plasma/failed=0 无回归 + reboot 后 60s s2idle 复认干净 | ~~device 包 `meizu-wfi.service`~~ 无残留；恢复门 = 回装旧版包或手工 `echo 1 > …/cpuidle/state[1-9]*/disable` | 当年治「s2idle flakiness」——10-23 曾 3/4 挂死；**11-27 一百二十六实跑翻案：解禁态 30/60/120/300/600/600s = 7/7 全净（freeze+EBUSY 零复现，wowlan 开 = 日用形态）** | ~~待机功耗全案真凶~~ **收益已落袋**：屏灭底噪 0.9-1.1W → **0.58W 档**（中位 0.555W）；s2idle 睡态 **≈0.45W**（22min 库仑计窗实测，5×240s 循环）= 睡比醒省；tuned 翻案（只持 fd 未写限制，非禁睡锁无需处置） | **已还** | **已还（2026-11-27）** |
| TD-11 | ~~**数据面 IPA init 握手死窗**~~ **✅ 已还（2026-11-22 一百二十全案收官，#133 起在机）**：真凶 = **IPA IMEM 恒等映射缺口**（stock `qcom,additional-mapping <0x146a8000 0x146a8000 0x2000>` 主线化，fork `cf99fc7ad737` r131 DTS 恒等映射 + reserved_regions 实锤 direct）；「MM bearer dial = IPA fatal 炸弹」旧判词作废（缺映射时代测的），**MM 拨号形态 = 正解**（MM 自建 qmapmux0.0 + NM 标准接管，r80/r81 已固化全自动）；手工 DPM 链判负退役 | ~~ipa init retry / modem 固件域取证~~ 无残留；情报源 = shum-elli 下游仓三段式分析（WiFi 黑洞双凶同轮破） | — | — | **已还（2026-11-22）** |
| TD-13 | **充电阈值 `charge_control_limit` 写读恒 0**（firmware 域独立案，2026-11-25 改判候补） | 内核 qcom-battmgr 栈（`BATTMGR_CHG_CTRL_LIMIT_EN` opcode 路径） | set RC=0 但 get 缓存不更新 = firmware 对 opcode 无应答 + 上游 store 无条件 `return 0` 吞错（11-25 实测定谳，与 ×1000 单位修复连锁无关） | 充电保护上限功能缺失（不影响充电本体） | **破墙钥匙已到手（11-28 一百三十四）**：stock 同接口写读一致（写 3 收 3 / 还原 0 收 0 / max=4 档位制）→ 差异不在接口存在性，在写通道/固件域接受度；复燃 = 对拍 stock 内核 charge_control 下游驱动实现 vs 我方 qcom-battmgr store 路径 | 在册（候补池） |



## 二、交叉印证线索（非债，待排程；2026-10-23 skill 审计产出入册）

来源 = `~/.agents/skills/android-mainline-port/`（高通主线移植经验库，~3000 行，
2026-10-23 全文审计）。**通用配方不可照搬（Mu 链/无 initramfs/Alpine 底），只取
交叉印证与新靶**；与硬定律冲突时以本仓 AGENTS 为准。

1. **S5 花屏 B-list 扩充（已落根治卡 §5）**：①VBIF AXI halt 握手（显示电源域掉电
   前缺失 ⇒ CTL 软复位永不完成——彼库已确认根因一例，`dsi_err status=4` 同
   marker）；②双 INTF 关闭顺序（先停 INTF 再清 CTL）+ DSI PHY 状态保存/恢复；
   ③恢复时序（先投票再开时钟；OPP -ERANGE 投票永久丢失 family）。
2. **ath12k 21s resume 线索**：彼库同症状案例根因 = **PCIe 在 s2idle 保留链路但
   驱动关掉了对应电源域**；确认手段 = kprobe 跟踪电源域/PCIe 挂起回调；修法 =
   社区 awake 路径 + 该 SoC 电源域标志。⚠彼库明令**运行中 rmmod/insmod ath12k
   属禁手**（固件二次上电失败可 panic）——我方"WiFi 睡后死重载模块"救急姿势有
   风险，记档勿当正式方案。
3. **廉价只读检查两枚（下个设备日顺手，各一条命令）**：①`systemd-detect-virt` +
   `hostnamectl`——Gunyah `/hypervisor` 节点若泄漏，systemd 判 vm（电源键行为、
   `ConditionVirtualization=no` 服务跳过；7.4 前瞻 gunyah 复查点相关读数应入档）；
   ②`wdctl` + systemd `RebootWatchdogSec`——systemd 默认 10min 会去开 Gunyah
   看门狗（上限 ~32s），普通重启可意外复位（硬定律 #10 只封了 qcom_wdt 内核腿，
   systemd 腿从未核过）。
4. **录音复燃（SWR）方法论互证**：彼库"穷举全失败 ⇒ 必有一个共同固定参数错"
   （他们那边 = DMA 通道掩码）与我方（六十九）BE intf 破案同构；复燃时先列共同
   固定参数再逐个验。wm_adsp 设备树设备只请求通用调参文件坑——我方直驱绕 DSP
   不受影响，记档。
5. **相机驱动轮纪律三条（抄入 s5k3p9 卡复燃时遵守）**：CCI 7/8 位地址换算（我方
   0x5a→0x2d 已互证）；执行器/传感器电压无本机寄存器证据不启用不猜档；新时钟
   控制器/相机驱动首上机必编模块、调试通道建立后手动加载。

## 三、放弃方案（NO-GO）集中地（带复燃条件）

| 方案 | 判词 | 复燃条件 |
|---|---|---|
| 上游化（主线贡献） | 用户 10-14 终判弃用（Nura AI 政策 + boot 链非标结构性冲突）；fork=终态 | 无（用户终判） |
| 0xC4 旋钮（zero_clkout_timing） | 10-19 排雷表 #13 终审洗清 | 无（单变量终审） |
| DSC 内容值轴（flbo/initial_lines/bit17 旋钮） | 10-21 首枪 A/B 判负 | 新证据 = DDIC 要第三种值的实测（参考魅族 22 flbo=15 单字段迭代法） |
| 标准命令域全部主机可达维度 | H1+内容值双判负清零 | 无；病根收缩到 vendor 专有域/非命令维度 |
| rc7 rebase 演练 | 10-19 收官勿重做 | 无（正式轮 10-21 已收官） |
| 路线 D（花屏） | 早期判负勿再提 | 无 |
| NCM 漂移修 | 无需（TD-06 记配方即可） | devsh 动态发现成本降为零时 |
| ath12k B 路（睡眠 hook rmmod） | 挂起待点名；⚠skill 禁手（运行中重载可 panic） | 上游/社区 awake 路径补齐后再议 |
| stock 唤醒 DCS 抓取 | 窗口已关（设备回 pmOS 后失效） | 设备再回 Flyme 且用户点名 |
| 蜂窝复燃贵路（modem_dtb / 内部 NV/EFS） | S3 终判挂起止损；EFS 四分区已双侧哈希存档 | 用户点名 + 大后期预算 |
| DP 外接输出 | 10-06 判负终审（fsa4480 未焊，硬件断） | 换机 |
| Sailfish OS 移植 | 纯调研挂起（高通主线零先例 + Mesa×A740 未验证） | 用户点名 |
| Arch 线（alarm） | 10-09 放弃全删 | 从零评估，勿引旧路径 |
| KVM/虚拟化 | Gunyah 占 EL2，⛔ | gunyah 摘除成功后 |

## 四、候补小件（低优拼车池）

1. ~~**用户第一小时审计清单**~~ **✅ 已落地（11-06 离线轮 B3）**：固化 = FLASHING §5
   「用户第一小时审计清单」（语言/键盘/时区/联网/浏览器/音量/亮度/电源键/主机名/apk
   可用，GUI 路径逐项带判据）。
2. ~~设备侧自检脚本~~ **✅ 已落地（11-06 离线轮主件 A）= `script/devselfcheck.sh`**：
   自动七项只读（uname 对期望/wowlan show 直读/cpuidle 锁/failed 分型/GPU busy_deltas
   钳零/iio/WiFi 5G）+ 人工眼判四项 + rtcwake 显式门（红线 `-d /dev/rtc1`）；
   结果落 `/var/lib/nura-selfcheck/` 自动与上一份对比。✅ **真机首跑 11-19**（--light：
   4 过/2 警/1 败；判读器两坑记档见条 6）。
6. **devselfcheck 判读器 iw 6.17 格式适配**（11-19 首跑发现，小件）：新版 iw 频点行
   `5180.0 MHz` 带小数点 + wowlan show 输出格式变 ⇒ A7 假阴性 FAIL（5G 实测频点全在
   位）+ A2 WARN。适配后 A2/A7 应双绿。
3. **干净机首航**：发布面成立判据（第二台机器/容器从零 setup→build→flash）——
   项目自 10-07 起在册的遗留，恰 = skill 第 7 步完成标准；排队等条件（第二台机器
   或容器）。
7. **Gunyah VM 通道移植**（11-19 评估轮，用户拍板「以后再说」）：硬件/固件面全通
   （stock FDT 自带 gunyah-hypervisor-1.0 全套节点）；缺口 = 主线驱动已删需旧版
   （6.8 时代 v1.0 语义，SM8550 = 原参考平台）树外移植 + DT 节点（⚠主线
   sm8550.dtsi 无 gunyah_hyp_mem 保留区不补会雷）+ crosvm 打包 + librevm quirks
   平移。中型战役，评估全文 = 记忆 meizu20-gunyah-vm-feasibility。
8. **s2idle 睡中拔线 = 硬复位 3/3**（11-19 设备窗实锤，面板路径无关）：候选域 =
   typec/ucsi/pmic-glink wake IRQ 深 suspend 语境崩溃；复现配方 = rtcwake 长睡中
   拔线；判别 = RTC 唤醒同态全净。独立小战役，与 D4-1/花屏无涉。
9. ~~**s2idle freeze 活锁 waker 识别**~~ **✅ 失必需关闭（2026-11-27 一百二十六）**：meizu-wfi
   解禁 + tuned 翻案（非禁睡锁）后 30/60/120/300/600/600s rtcwake 阶梯 = 7/7 全净，
   freeze+EBUSY 零复现——活锁前提消失，waker 猎捕（netconsole 通道债一并注销）不再排程。
10. **temp.json 刷屏根治 = hexagonrpcd 解码器 >256B 输入缓冲支持**（11-26 一百二十四改判）：语义取证已结案（apps_std 层无条件拒写开，先拒再解析路径，上游 master 同态）；0006 写通道补丁**判负回滚**——写开放行后 PD 后续校准/配置推送的 >256B 输入缓冲 RPC 撞解码器硬上限（`Large (>256B) input buffers aren't implemented`）→ sensorspd 重启环 → ADSP 风暴 → 整机重启 ×4（设备已回 r8，刷屏基线 980 行/boot 无害回归）。**去债两步**：①iobuffer 解码器大输入缓冲支持（独立件）→ ②重开 0006（写通道本体已判过：dirent 白名单 + FWRITE (1,1,1,0) 可行）。无害留机照旧。
11. ~~**camss 上电 → RPMH 平台死锁（GUI 相机路径阻断）**~~ **✅ 已根治（2026-11-27 一百二十七）**：
   fork `79a4a228c09d` 收兵补丁（rpmh 超时后按地址回收卡死 TCS + req[] 先 NULL 防迟 IRQ
   UAF，r133 上机）把「一次 RPM 不应答 → 全平台 icc 饥荒[UFS 冻结 sysrq-b 救砖]」降级为
   「一次 10s 停顿 + 相机打开报错」；GUI 相机路径另由 libcamera 堆序补丁（temp/
   99990.8.0-r2）打通，预览出画实证。风险纪律解除。
12. **libcamera SimplePipeline 冷启首开 `csiphy2→csid0` EBUSY 谜**（11-22 同轮）：首轮
   init 两连 `Failed to setup link ... Resource busy`，pkill 后次轮 disable→enable 仲裁
   全绿（链路/格式/管线 matched 均通）。当前影响 = 冷启首开相机可能失败一次；复燃 =
   DEBUG 级冷启复现 + `media_pad_remote_pad_first` 前态残留取证。
13. ~~**battery 遥测单位 bug（`charge_counter`/`energy_now` 少 ×1000）→ upower 历史全丢**~~ ✅ **已修上机（2026-11-25 r132 轮，#133 实证）**：
    - 主诉求全闭合：`charge_counter=3,994,000 µAh`（修前 3941）、`energy_now=17,577,594 µWh`
      ≈17.58Wh（修前 17360）、upower `energy-full=17.973Wh` + 真实 time-to + history 滚动恢复；
      修法 = fork `24df27f74fc4`（SM8550/MEIZU 变体门控 `charge_count *= 1000`，`qcom_battmgr.c`
      BATT_CHG_COUNTER 单点缩放，ENERGY_NOW 派生自愈）。功耗首测取消（用户 11-25 口径：
      花屏修复后功耗明显下降）。
    - **残面（改判独立项 = 上表 TD-13）**：`charge_control_end_threshold` 写读仍 0——与 ×1000 连锁
      **无关**（11-25 实测定谳）：该路径 = get 回内存缓存 / set 走 `BATTMGR_CHG_CTRL_LIMIT_EN`
      opcode；写 RC=0 但缓存不更新 ⇒ firmware 对 opcode 无应答 + 上游 store 无条件 `return 0`
      吞错。11-24 的"阈值回读 0 = 同一连锁"推断作废。**破墙钥匙（11-28 一百三十四）**：
      stock 同接口写读一致（写 3 收 3 / max=4 档位制）→ 复燃 = stock 内核 charge_control
      下游驱动对拍，详见 TD-13 行。
14. **r163 首刷后 ~30min「全通道黑」自愈事件（2026-11-30，未定谳）**：音频 P1.5 轮首次
   刷 r163 后约半小时整机全通道黑（屏/USB/WiFi），随后自愈；当时未做最小 DTS 二分。
   按当前证据归类为「慢 boot 或硬重启」二选一未定；复现配方 = 同代际首刷后观察
   boot 时长与 `last reboot`/pstore；复现则最小 DTS 二分（tx/va 节点为候选面）。
   非阻塞：后续 r164-r174 多次双腿升级未再复现。
15. **meizu20-tools 其余灯效丝滑化与省 CPU 待办（2026-12-09）**：`breath` v14（全环 6× 微步+伽马 $u^2$）与 `breath2` v2（180° 反相 3× 微步+伽马 $u^2$）已升级上机（`meizu20-tools` `f870fba`）；`chase`/`alternate`/`random`/`dice` 为离散开关语义无需微步升级。留存待办：①`flow`（彗星 `{3,2,1,0,0,0}` 60ms/步）可在相邻灯位间加 2~3 帧亮度插值实现连续滑行彗星；②`eff_alternate.c` 仍在用 `sleep_spin()`（100% 占单核空转），改 `sleep_hybrid()` 或统一升级为 `clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME)` 可将运行态 CPU 占用从 ~7% 进一步压至 <1%。
16. **mkinitfs 3.x 的 PAS 黑名单会打到我们（2026-12-12，Marathon 线先踩）**：mkinitfs 3.12.9 起
    `/usr/lib/modprobe.d/no-firmware.conf` 也进 **rootfs**，拉黑 `qcom_q6v5_pas`；udev 按别名
    加载被静默跳过、`systemd-modules-load` 拒载 deny-listed 项 ⇒ ADSP/mpss/cdsp 全不起。
    我们现在是 `postmarketos-mkinitfs 2.12.2`（r184 rootfs 实测无此文件，PAS 正常），
    **升级 mkinitfs 到 3.x 的那个轮次必须同轮处理**。修法二选一（Marathon 用前者）：
    设备包放空的 `/etc/modprobe.d/no-firmware.conf` 盖住；或 modules-load.d 按名加载。
17. **全新 rootfs 上空闲挂睡「醒不来」一例（2026-12-12，用户确认 = 唤醒失败，原因未查明）**：r184 三件
    重刷后首次开机在 03:56:07（开机后约 16 分钟空闲）进入 `PM: suspend entry (s2idle)`，之后按电源键
    唤不醒，用户长按电源强制重启（04:14:46 全新开机；该 boot 日志止于挂睡入口，pstore 为空）。
    同晚后续 5 次开机都未撑到空闲挂睡点，**既未复现也未排除**。
    下轮首测（先于音频复测）：`rtcwake -m freeze -d /dev/rtc1 -s 30`（RTC 定时唤醒是否有效）+ 灭屏后
    按电源键能否唤醒；历史参照 = 唤醒链 10-09 收官（记忆 meizu20-wakechain-ath12k-platform-reset）、
    `no_console_suspend` 保险件在位（TD-01）。若是全新装机才有的形态，同 §16 归入「开发机状态掩盖」族。
    **12-12 用户处置**：在 Plasma 电源管理关掉自动挂睡（`powerdevilrc` `AutoSuspendIdleTimeoutSec=0`，用户级、
    不随包走——**全新装机仍会自动挂睡，本条对发布面仍未解决**）。去掉的条件 = 全新 rootfs 上 RTC 唤醒与
    电源键唤醒各实测通过一次。
