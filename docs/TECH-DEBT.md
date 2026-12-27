# 技术债表（唯一一份，2026-10-23 收拢建档）

> 本表 = 全项目临时做法/绕行/已知欠账的**唯一**集中地。格式与去留规则照 android-mainline-port
> skill 的纪律 §2：每条写清做了什么、放哪、为什么、影响、**去掉的条件**。
> 规则：加临时做法与登记本表同一提交完成；"还没做的功能"不进本表（进接续卡排面/候补安排表）；
> 定期按影响排序挑下一批还债。状态词：在册 / 已还 / 转永久。
> **2026-12-14 蒸馏**：已还/关闭条目的全文（TD-03/04/06/09/10/11、候补 #1/#2/#9/#11/#13 等）
> 压缩为一行，全文逐字在 git 历史（本文件 904dd6b 版）可查。

## 一、技术债

| # | 债 | 在哪 | 为什么暂时需要 | 影响/风险 | 去掉的条件 | 状态 |
|---|---|---|---|---|---|---|
| TD-01 | `no_console_suspend` 保险件（内核 cmdline） | 内核包 cmdline，r72 起随包 | printk console 挂起路径上游回归（9e70a5e109a4），挂死=s2idle 睡死时代真凶；上游未修（7.3 复核） | 零成本保险件；副作用≈无 | **上游修复合入 stable + 本机连续多轮 Y 态实机验证稳定**。10-21 设备日 Y 态 3/3 全活 = 摘除候选（rc6 亦 3/3 未死 = 回归时序依赖，保险件零成本建议留），r92 轮留用户拍板 | 在册 |
| TD-02 | ath12k 0012 三件 carry（5G 频段修复族） | 内核 fork meizu20-t4b | 单 pdev freq range 回归（0d777aa2ca77）上游未修（v7.3 复核：Shenghan 系列全不在），不 carry 则 5G 塌缩 | 每次重放随车；语义 sanity 负担 | 上游合入 Shenghan 系列即摘 | 在册 |
| TD-05 | apk 腿 `--allow-untrusted` 配方 | upgrade.sh / flash-batch 配方 | CI rootfs 烤 CI 临时钥（pmos@local-6acea657），本地钥（6aaed2ab）签的包必 UNTRUSTED 假绿（RC=99 零输出） | 绕过签名校验=信任链降级（仅本地升级腿）；换钥路径无人审计 | CI rootfs 改烤发布面本地钥，或包目录统一钥源后撤旗子 | 在册 |
| TD-07 | ESP v71 同号异字节（CI gz `f08139e3` vs 本地 gz `6fe7811a`=#92 在机件） | Release r91 发布面 vs 在机（历史案） | CI ESP 推导撞号（v71 已被本地先建先钉占用，CI 又生成一份同号件） | 发布面 ESP 与在机 ESP 字节不同但同源同版本；读回验收口径已按"CI 件对 CI 件"记档 | 下次发布轮验证「max(release, pin)+1」推导防撞号后转记档 | 在册 |
| TD-08 | 内核 fork tarball（270MB）gitignore + pmaports 提交 `--no-verify` | pmaports APKBUILD 提交流程 | pre-commit 钩子要求 source= 全件入 index，但 tarball 不进仓 | 校验被绕过（checksum 由构建实证兜底）；新人不知情会困惑 | 无干净解（上游化已终判弃用）；保留惯例，靠本文档知会 | 转永久 |
| TD-13 | **充电阈值 `charge_control_limit` 写读恒 0**（firmware 域独立案，2026-11-25 改判候补） | 内核 qcom-battmgr 栈（`BATTMGR_CHG_CTRL_LIMIT_EN` opcode 路径） | set RC=0 但 get 缓存不更新 = firmware 对 opcode 无应答 + 上游 store 无条件 `return 0` 吞错（11-25 实测定谳，与 ×1000 单位修复连锁无关） | 充电保护上限功能缺失（不影响充电本体） | **破墙钥匙已到手（11-28）**：stock 同接口写读一致（写 3 收 3 / 还原 0 收 0 / max=4 档位制）→ 差异不在接口存在性，在写通道/固件域接受度；复燃 = 对拍 stock 内核 charge_control 下游驱动实现 vs 我方 qcom-battmgr store 路径 | 在册（候补池） |
| TD-03 | ~~bloff=1 工程解~~ | — | — | — | **已还（2026-11-19）**：驱动 `bloff_default=false`（fork `2da7ac419574`），日用灭屏走真睡路径；module_param 保留 = 运行时逃生门 | **已还** |
| TD-04 | ~~在机 rootfs = CI r86-phosh~~ | — | — | — | **已还（11-19）**：回位直刷发布面 rootfs | **已还** |
| TD-06 | ~~NCM 网段漂移~~ | — | — | — | **关闭（2026-11-19 用户定谳：非 NM 漂移，是用户手动更改 USB 模式，设备行为正常）** | **关闭** |
| TD-09 | ~~Mu 链无 initramfs~~ | — | — | — | **已还（2026-12-05 启动链升级）**：Mu 传 cmdline + initrd（EFI_LOAD_FILE2）+ root=UUID + 标准 BootManager；CONFIG_CMDLINE 清理随 r181 落地 | **已还** |
| TD-10 | ~~meizu-wfi.service = 开机禁全部深 cpuidle~~ | — | — | — | **已还（2026-11-27，device r86）**：包内件退场 + mask 残链 tmpfiles 清扫；收益落袋（屏灭 0.58W 档 / s2idle ≈0.45W） | **已还** |
| TD-11 | ~~数据面 IPA init 握手死窗~~ | — | — | — | **已还（2026-11-22，#133）**：真凶 = IPA IMEM 恒等映射缺口（fork `cf99fc7ad737` 主线化）；MM 拨号形态 = 正解 | **已还** |

## 二、交叉印证线索（非债，待排程；2026-10-23 skill 审计产出入册）

来源 = `~/.agents/skills/android-mainline-port/`（高通主线移植经验库）。**通用配方不可照搬
（Mu 链/无 initramfs/Alpine 底），只取交叉印证与新靶**；与硬定律冲突时以本仓 AGENTS 为准。

1. **S5 花屏 B-list 扩充（已落根治卡 §5）**：①VBIF AXI halt 握手（显示电源域掉电前缺失 ⇒ CTL 软复位
   永不完成——彼库已确认根因一例，`dsi_err status=4` 同 marker）；②双 INTF 关闭顺序（先停 INTF 再清
   CTL）+ DSI PHY 状态保存/恢复；③恢复时序（先投票再开时钟；OPP -ERANGE 投票永久丢失 family）。
2. **ath12k 21s resume 线索**：彼库同症状案例根因 = **PCIe 在 s2idle 保留链路但驱动关掉了对应电源域**；
   确认手段 = kprobe 跟踪电源域/PCIe 挂起回调。⚠彼库明令**运行中 rmmod/insmod ath12k 属禁手**
   （固件二次上电失败可 panic）——我方"WiFi 睡后死重载模块"救急姿势有风险，记档勿当正式方案。
3. **廉价只读检查两枚（下个设备日顺手，各一条命令）**：①`systemd-detect-virt` + `hostnamectl`——
   Gunyah `/hypervisor` 节点若泄漏，systemd 判 vm（电源键行为、`ConditionVirtualization=no` 服务跳过）；
   ②`wdctl` + systemd `RebootWatchdogSec`——systemd 默认 10min 会去开 Gunyah 看门狗（上限 ~32s），
   普通重启可意外复位（硬定律 #10 只封了 qcom_wdt 内核腿，systemd 腿从未核过）。
4. **录音复燃（SWR）方法论互证**：彼库"穷举全失败 ⇒ 必有一个共同固定参数错"与我方（六十九）BE intf
   破案同构；复燃时先列共同固定参数再逐个验。wm_adsp 设备树设备只请求通用调参文件坑——我方直驱绕 DSP
   不受影响，记档。
5. **相机驱动轮纪律三条（复燃时遵守）**：CCI 7/8 位地址换算（我方 0x5a→0x2d 已互证）；执行器/传感器电压
   无本机寄存器证据不启用不猜档；新时钟控制器/相机驱动首上机必编模块、调试通道建立后手动加载。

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
| 两颗麦同采（DEC1 独立采集） | 12-12 判负（采集 PCM 槽位固定 DEC0/DEC1，DEC1 恒等 DEC0 的 DMIC） | 无（硬件槽位结构） |
| PipeWire `audio.position=[FL NA]` 声道映射 | 12-12 判负（单声道流不回升还搞全零；此栈 UCM 无 ChanMap 键） | 上游 alsa-lib/UCM 引入声道映射键 |

## 四、候补小件（低优拼车池）

1. ~~用户第一小时审计清单~~ **✅ 已落地（11-06）** = FLASHING §5。
2. ~~设备侧自检脚本~~ **✅ 已落地（11-06）** = `script/devselfcheck.sh`（真机首跑 11-19 --light：4 过/2 警/1 败）。
6. **devselfcheck 判读器 iw 6.17 格式适配**（11-19 首跑发现）：新版 iw 频点行带小数点 + wowlan show
   输出格式变 ⇒ A7 假阴性 FAIL + A2 WARN（5G 实测频点全在位）。适配后 A2/A7 应双绿。
3. **干净机首航**：= 候补安排表 #1（AGENTS.md 候补池，2026-12-14 起顺位头）。
7. **Gunyah VM 通道移植**（11-19 评估，用户拍板「以后再说」）：硬件/固件面全通（stock FDT 自带全套节点）；
   缺口 = 主线驱动已删需旧版树外移植 + DT 节点（主线 sm8550.dtsi 无 gunyah_hyp_mem 保留区）+ crosvm
   打包。中型战役，评估全文 = 记忆 meizu20-gunyah-vm-feasibility。
8. **s2idle 睡中拔线 = 硬复位 3/3**（11-19 实锤）：候选域 = typec/ucsi/pmic-glink wake IRQ 深 suspend
   语境崩溃；复现配方 = rtcwake 长睡中拔线；判别 = RTC 唤醒同态全净。独立小战役。
10. **temp.json 刷屏根治 = hexagonrpcd 解码器 >256B 输入缓冲支持**：语义取证已结案（apps_std 层无条件拒写）；
    0006 写通道补丁**判负回滚**（写开放行后 PD 后续 >256B 输入缓冲 RPC 撞硬上限 → sensorspd 重启环 →
    ADSP 风暴 → 整机重启 ×4）。**去债两步**：①iobuffer 解码器大输入缓冲支持 → ②重开 0006。无害留机照旧。
12. **libcamera SimplePipeline 冷启首开 `csiphy2→csid0` EBUSY 谜**（11-22）：冷启首开相机可能失败一次；
    复燃 = DEBUG 级冷启复现 + `media_pad_remote_pad_first` 前态残留取证。
14. **r163 首刷后 ~30min「全通道黑」自愈事件**（2026-11-30，未定谳）：归类「慢 boot 或硬重启」二选一未定；
    后续 r164-r174 多次升级未再复现，非阻塞。复现则最小 DTS 二分（tx/va 节点候选）。
15. **灯效待整包复验**（2026-12-27，meizu20-tools `2e0e306`）。`alternate` 和 `flow` 改用单调时钟绝对休眠。
    在机 #200 临时程序对照，`alternate` 约 2 秒内用户态 CPU 时间从 2.00 s 降至 0.00 s（显示精度 0.01 s），
    5 个休眠目标相隔 400 ms。`flow` 每格加两帧，100 个休眠目标相隔 20 ms，每格仍为 60 ms，
    各帧亮度档位总和为 6，单灯最高 3。两项均干净退出，驱动恢复，两路亮度归零。
    工具仓 `a59fd26` 移除其余五项忙等，随机灯按实际亮灭事件调度，骰子中断不再报点。
    真机各 2 秒，random / breath / breath2 / chase / dice 用户态 CPU 时间分别由
    2.00 / 0.18 / 0.20 / 0.04 / 0.12 s 降到计时显示 0.00 s。
    用户反馈呼吸灯组内不均、单珠早灭。工具仓 `8dbcff7` 改为普通六灯同档、交替奇偶各组三灯同档，
    淡出至 1 档后统一关灯。宿主 252 个停止时点通过，真机各 6 秒正常退出，驱动恢复、两路归零。
    用户确认组内一致性可接受，但 7 档峰值刺眼、过渡不够平滑。5 档混合曲线试验台阶感更强，已撤回，
    未打包。保留 7 档源码作为对照，亮度与平滑度待解决。设备仍为 r53，整包另验流光和交替节拍。
16. **切换 initramfs 生成工具时核对模块黑名单**（12-27 复核）。Nura 本地 Plasma r199 镜像为
    `postmarketos-mkinitfs 2.12.2-r1`，根盘 /usr/lib 和 /etc 下均无 `modprobe.d/no-firmware.conf`。
    Marathon 的 `mkinitfs 3.12.9` 曾在根盘屏蔽 `qcom_q6v5_pas`，影响 ADSP、基带等。
    仅加 modules-load.d 在该环境实测无效。仅在切换工具或引入对应配置时核对有效黑名单，
    参考 Marathon 设备包 post-install 的同名覆盖与冷启动验证。当前 Nura 无需改动。
17. **全新 rootfs 空闲挂睡「醒不来」一例（2026-12-12，用户确认 = 唤醒失败，原因未查明；r184 发布面未解）**：
    首次开机 ~16 分钟空闲进 s2idle 后电源键唤不醒，强制重启（pstore 空）。同晚 5 次开机未复现也未排除。
    下轮首测（先于音频复测）：`rtcwake -m freeze -d /dev/rtc1 -s 30`（RTC 定时唤醒）+ 灭屏后电源键唤醒；
    历史参照 = 唤醒链 10-09 收官 + `no_console_suspend` 在位（TD-01）。
    **12-12 用户处置**：Plasma 关自动挂睡（用户级、不随包走——**全新装机仍会自动挂睡**）。
    去掉的条件 = 全新 rootfs 上 RTC 唤醒与电源键唤醒各实测通过一次（已入 AGENTS 候补安排当前轮）。
