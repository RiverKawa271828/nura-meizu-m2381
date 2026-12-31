# nura-meizu-m2381 项目指南

本仓管理魅族 20 的构建、验证、刷写与文档。内核、Mu、pmaports、meizu20-tools 和 pmbootstrap 各自独立维护，路径见 [config.sh](config.sh)。在对应仓修改源码。

## 开工与现态 · 2027-01-01

**先读[本轮接续卡](docs/MARATHON-BACKPORT.md)**。当前手机运行 Marathon，不操作。Nura r207 / v153 为云构建候选，工具箱 r62 接入共用更新器 r74。未完成整包验收、上机或发布。

下列为 r206 历史记录。原实机 Plasma r206 #207 / v151 / device r124 / 工具箱 r60。从 r203 原根升级，触控 AVDD 已改 L9B，RTC 挂睡前后实测通过。r204 挂睡两次通过，r205 已移回原厂 ramoops 地址，cold 留存未通过。临时 warm 请求后黑屏，已恢复 cold，勿重试或设为默认。虚拟机路线已放弃，VMID 回收未确认，勿重复申请。r206 已作为 Nura Final 发布，后续开发转 Marathon。

1. 先读私有 pmos_linux 仓 AGENTS.md 的交互、宿主和安全规则。记忆库已迁移，换环境时复核 MEMORY.md 至少 40 条，缺失时从旧库复制并保留底档，路径不入公开仓。
2. 读 [MANIFEST](MANIFEST.md) 的镜像配对与实机记录、[技术债](docs/TECH-DEBT.md)。从本仓运行 `export NURA_WORK="$(dirname "$PWD")"` 和 `script/setup.sh`，检查各仓分支、工作树及 pmbootstrap 并发。保留已有改动，尤其不要整树提交 pmaports。
3. 本轮 r206 为 Linux 7.4 #207，主项读 ESP 外置 DTB，救援项读现机 Mu 内置树。在机 boot_b 为实验 Mu bb74ea24，保留跳过 SD 初始化的修改。保留救援树及 e168d065、fffc760b、1ad82a74 回退件。旧脚本默认件不可用于候选机。候选验收使用 `script/device-audit.sh --candidate`。
4. 第一完整版功能范围已定。在机为 device r124、固件 r5、工具箱 r60（首启 r54 后单包升级）、libcamera r26、MM r6、callaudiod r2、81voltd r2、libfprint r111、NearDevil 和 Iris。现场测试与整包验收分开记录。在机仅 Plasma Mobile，勿重复刷写。r206 已公开发布，Plasma Mobile 与 Phosh 二选一，共用 ESP v152。

## 构建与验收

- [构建管线](docs/PIPELINE.md) 指明输入和顺序。内核从已提交的分支归档，源码变更先 commit 再 `script/build-kernel.sh --bump`。包源改动在对应仓提交，pmaports 用 `--no-verify`，六件设备文件按用户授权随构建资产分发，原件不进 Git。样片、取证和设备状态不得公开。
- 先构建设备包和全新 rootfs，再用其 UUID、initramfs 及同一内核 APK 生成 ESP。用 `script/verify.sh` 核对主项和救援项。全绿后按[刷机教程](docs/FLASHING.md)操作。历史同代升级参考[升级文档](docs/UPGRADE.md)。
- 写分区前核对设备、活动槽、授权及备份。fastboot 独占，按镜像长度读回。重装会丢失现场覆盖，首启核验包版本、模块路径、插件归属、服务和桌面。自动审计不能替代通话、解锁、拍照或唤醒实测。
- 每项独立可停。收尾对齐 config.sh、MANIFEST 和本文，私有主档只留一句现态，详细记录落 experiment-log。commit 不 push。

## 安全与取证

- 严禁直驱扬声器和振动马达。保持 CSPL 保护、校准和限幅。听筒 RCV 直通属于旁路，须逐案获得用户许可。右主喇叭损伤，换件前不作音质结论。
- 设备通道用 tools/devsh.py、devpush.py、devpull.py。无人值守时按 AMOLED 纪律灭屏，使用 `env -u DISPLAY kscreen-doctor --dpms off` 或 `on`。空闲功耗禁读 clk_summary，拔线长窗由设备自治，宿主不轮询 SSH。
- 相机单发相隔至少 10 秒，按硬件路径选镜。LOC 禁用 qmicli 单发、频繁建拆会话或 SIGKILL。NFC 勿带电解绑。保留 CONFIG_BTRFS_FS=m。自动挂睡由用户决定。

## 维护队列

- 魅族工具箱「整机自检」已接入，说明见独立仓 `meizu20-tools/docs/self-check.md`。手机端仅一个自检入口，开始时统一授权，不绑定包版本。严格版本核对留在宿主。保留宿主候选审计及人工复验。
- GPIO96 极性修正后 RTC 与电源键均能唤醒内核。r124 同源脚本已验单按亮屏及挂睡后指纹解锁，睡中拔线复位另案处理。干净宿主从公开输入复刻还需解决私有文件来源，不能用本机重装代替。
- 后续按设备窗口做 NDEF 实卡与重贴、GNSS 开阔地对照、相机 AE/AWB 与 GN5 对焦、灯效及持续视频测试。其余条件与关闭标准见[技术债](docs/TECH-DEBT.md)。
- Marathon 复制共用设备文件，修改后同步通知。两边补丁序列不同，禁止互装 APK。SteamOS 线自行对齐版本。跨仓交接不含发布授权。

## 文档入口

[中英文首页](README.md) · [启动设计](docs/DESIGN.md) · [云构建](docs/CI-PITFALLS.md) · [相机](docs/CAMERA-PORTING.md) · [音频](docs/AUDIO-METHOD.md) · [挂睡](docs/SUSPEND-S2IDLE.md) · [面板](docs/PANEL-CORRUPTION.md) · [ABL](docs/BOOT-CHAIN-RE.md) · [XBL](docs/XBL-RE.md)

[12 月 27–28 日实机记录](docs/archive/handoff-nura-20261227.md)和[蒸馏前全文](docs/AGENTS-ARCHIVE-20261228.md)只供追溯。旧快照按日期向前索引，禁止改写。历史中的待办与授权不自动延续。

## 本仓工程规则（踩实的坑，勿重蹈）

1. **systemd-run 守卫三坑**（build 脚本已固化正确形态，改守卫前必读）：
   ① ZCode 沙箱 shell 里 `INVOCATION_ID` **天生有值**，不能当「已在宿主单元内」判据；
   ② `VAR=1 exec cmd` 不把变量带进 systemd 单元，用 `export`；
   ③ **systemd-run 默认不透传调用方环境**，跨单元传标记必须 `--setenv=`。
   最终形态 = 显式 `NURA_INSIDE_UNIT` 标记 + `--setenv` + 时间戳单元名（防自撞）；
   ④ build-esp 必须等 build-kernel 单元**真完**再跑（沙箱背景调用不等待，吃过旧 vmlinuz 假件）；
   ⑤ 管道下跑 build 脚本 = systemd-run 前台等待失效且输出被吞——判完成必须轮询单元状态或产物落盘；
   ⑥ **连续两次 wrapper 调用 = 两个单元并发**（守卫已改纳秒级单元名；纪律 = 前一步单元真完再发下一步）；
   ⑦ **中途杀构建 = 留粘挂载**（清理：宿主单元内 `sudo umount -R <chroot_native/dev>` → 复核
   `mount | grep -c pmbootstrap/chroot` = 0 → 再构建）。pmbootstrap 3.11.1 无 `--lax`；`zap -a` 配 `-y`。
2. **pipefail 下 `grep -q` 会吃 SIGPIPE 假阴性**（大列表早退 rc141）——verify 类检查用 `grep … >/dev/null` 读全量。
3. **版本单一出处 = 本仓 config.sh + MANIFEST.md**；pmos_linux AGENTS 只留一句话级现态——两头详记必漂移；
   历史战报只进归档/experiment-log，主文档不追记战报。
4. 产物命名：`mu-r<PKGREL>-<sha8前8>.img` / `esp-recovery-vNN.img`；**#N=pkgrel+1** 定律（上机 `uname -v` 直接对）。
   **读回同层**（12-12 实锤）：boot_b 分区 96 MiB 而 Mu 镜像 ~1.1 MB → `readback.sh` 必须传第三参（镜像字节数）
   按前段读；设备包 apk 文件名不带 `-aarch64` 后缀。
5. **红线继承**（见 docs/FLASHING.md §8）：写分区必须 `--i-am-present`；日常只碰 boot_b/recovery_a，清空 userdata 须另获明确授权；
   xbl/abl/tz/modem/dtbo_b/super/modemst/persist 永不碰；刷写时长不算证据，只看 dd 读回；**fastboot 单通道**
   （两侧刷写必须互斥）。**⚠11-20 用户拍板豁免：DTS 变更类刷写（boot_b Mu + ESP 腿）= 授权无人值守自刷**
   （apk 腿本来可 solo；红线分区照旧永不碰；无人值守轮按灭屏纪律执行）。
6. **本机并发**：pmbootstrap work dir 单实例，构建前确认无并发构建（`setup.sh` 已带该检查）。
7. 仓库命名纪律：全小写 kebab `nura-meizu-m2381`；机器引用一律此名。
8. **主文档卫生（2026-11-01 立律；11-06 扩充为每轮惯例）**：AGENTS.md 只存「结构 + 现态 + 规则」，轮次战报落
   experiment-log / 归档；每季度或体量翻倍时蒸馏一次。**每轮收官 = 文档清理顺手项**：①MANIFEST/config.sh/AGENTS
   现态三处对拍防漂移；②已收官/被取代的卡头部补 ✅/📚 状态行 + `git mv` 进 `docs/archive/`；③仓根/临时件清扫；
   ④本条在 commit 收官信息里带回执。
9. **判负回滚 = 源码回退 + 仓清理双必须（2026-11-27 实锤）**：判负只回 pmaports 源码而留坏 apk 在本地仓 =
   全新装机版本选举必中招。回滚三件套 = 删坏 apk（nobody 属主）+ `pmbootstrap index` 全量重索引 + sweep
   （repo 版本 vs pmaports 源版本逐包对拍）。⚠`pmbootstrap chroot -- sh -c '…'` 的 `-c` 会被 argparse 吃掉——
   用官方 `pmbootstrap index` 命令；新镜像 debugfs 抽验清单必须含关键服务二进制的包版本。
10. **云构建冷仓坑五条** → 全文迁入 **docs/CI-PITFALLS.md**（arch=all 预编 / 悬空链接守卫 / clone 重试 /
    pmbootstrap 改名双漂移 / 补丁 CRLF；发布轮附加口径同文）。改 CI/workflow/打包前必读。
11. **公开仓禁带取证图片/raw 与隐私串（2026-11-29~12-01 四轮清洗先例）**：取证图片/raw 只进私有区勿入仓；
    隐私五类（GPS 坐标/设备序列号/蓝牙 MAC/WAN IP/宿主 home 绝对路径）工作树与全历史必须为零；
    边界（用户拍板）：192.168.10.x 局域网段 / 公网 carrier DNS / 设备密码 1234 保留不属隐私。
    判据 = `git rev-list --objects --all | grep -E '\.(png|raw)$'` 与 `git log --all -S'<串>'` 必须为空。
    四轮清洗全史（filter-repo / force-push / 备份 bundle / 旧 SHA 失效清单）= AGENTS-ARCHIVE-20261214.md §A 规则 11。
13. **pmaports 的 origin = 官方上游，推送永远显式用 `github` remote**（remote 名各仓不统一，批量操作前先
    `git remote -v` 逐仓对拍）。**github 推送首选 SSH**（钥匙 = 宿主 `~/.ssh/id_ed25519`，已验证
    RiverKawa271828）：HTTP 腿经隧道曾被坏节点注入重定向/认证框（SSH 协议免疫）。沙箱侧取消工具调用 ≠
    停宿主单元（验证以 SSH ls-remote 为准）。
14. **等待脚本化（artifact-watch，2026-12-06 用户立）**：长构建/安装/发布的等待 = **一个**自包含后台 `until`
    监控脚本盯**最终产物**（判据带新鲜度，防旧产物假绿），agent 只发起一次、收一次结果——**禁止反复 peek、
    禁止多路并行等待器**；判完成只认产物落盘。
15. **临时 systemd 单元禁 `After=` 桌面侧（2026-12-12 自伤入册）**：挂进 multi-user 的实验单元若
    `After=plasma-mobile.service` 即成 ordering cycle，systemd 破环 = 删掉 plasma-mobile 启动任务 → 无桌面无 PA。
    要「等 PA」就在脚本里轮询 `pactl info`。重启前 `journalctl -b | grep "ordering cycle"`；
    测量结果突然变坏先查自己刚挂的探针。
16. **`alsaucm set _disdev` 在独立进程里是静默空操作**（不认 PA 启用的设备）：隔离一路只能显式 `amixer cset`
    该功放的 AMP 开关并回读确认。

## 协作纪律（用户历次纠偏合辑；来源细节 = pmos 主档「操作方针」+ 归档档）

- **汇报克制**：不夸大、不一惊一乍；实质进展如实报，没有就说没有；少废话。
- **长操作前一句话交代**（干什么/多久/需不需要用户）；用户给症状后只走最短修法路径，
  验证性 soak、引导式大脚本、顺手的探针都算旁支，要做先问。
- **先查证再动手**：能读回就不推断（刷写成败看 dd 读回；单次空采样/间接旁证不得当结论，更不得据此改代码）。
- **一切从简**：已验证配方直接复用；基础事实用最便宜动作实测；一次性实验不写脚本。
- **修法优先上游/标准形态**；硬件参数能逆向就逆向，禁猜；连败 2-3 轮即停，给用户选项而非自行加轮。
- **轮次开工与收尾**：交接落盘即停，开工时机归用户；每轮收官做文档清理（规则 8）；灭屏纪律仅无人值守任务
  适用；commit 不 push。
- 用户对「故障前最后变更」的时间线陈述优先于文档归因，当作第一待验假设。
