# MANIFEST — 现役产物 / 回滚锚 / 版本钉

> 每个发布轮更新「现役」表；锚点表只在变动时更新并同步 `config.sh` + FLASHING.md。
> 历史轮次明细 = 本仓 git log + 私有工作区 experiment-log，本表只保现役。

## 工作态（2026-12-09 **cmdline 早期功耗锁清理 + ASPM runtime + SY7808 渐变引擎与 of_node_put 修复轮 ✅（r184/#185 + ESP v136，fork `198938488d30`）**：①**ESP 4K UFS 挂载破案**：`FAT-fs: logical sector size too small for device`（4K UFS LUN 拒直挂 512B FAT32）→ `losetup -b 512` 活编辑 `\nura\boot.conf` 零构建推进实验；②**cmdline 四锁单变量全摘 ✅**：静态源码实锤 `icc-rpmh.qos_disable=1` 与 `icc_rpmh_qos_disable=1` 全树零引用（inert）→ 按风险升序 E3+E4 → E2(`pd_ignore_unused`) → E1(`clk_ignore_unused`) 逐项 reboot 回归全绿（含 s2idle 30s RTC1 准点唤醒/WiFi 自愈/背光回位）；③**拔线零触点功耗窗定谳 ✅**：三锁全摘后灭屏待机 **575.8mW(33mAh) → 501.5mW(29.00mAh/900s，−74.3mW / −12.9%)**；PCIe ASPM `powersupersave` 实测 **501.1mW(29.00mAh)** 与 `default`（WCN7850 link 六格 L0s/L1/L1.1/L1.2 已全开）零增量差，维持 `default`；**计量第 4 陷阱实锤**：10s 周期 SSH 轮询注水 +107mW（608.2mW/35mAh），必须设备侧自治 + 宿主全程静默；④**SY7808 双拼车 ✅**：`fd58d6a5d2d1` 修 probe `device_for_each_child_node` 二次 put 致每 boot `OF: ERROR of_node_put` underflow（实测清零）；`399afd077d13`+`198938488d30` 加 `/sys/class/leds/white:flash_{1,2}/ramp_ms`（默认 0=原行为，上限 10000ms，**3× 三通道微步细分 + 对称伽马 $u^2$ 曲线** + 寄存器差量缓存，hrtimer 仅过渡期跑、稳态亮/灭 `/proc/timer_list` 实测精确归 0，`devm` LIFO 清理兼容 `meizu20-tools` `rmmod/modprobe`）；⑤**定版双腿上机 ✅**：`#185` + `nura.boot=1` + `root=UUID` + `recovery_a` 读回 `22ebd474` 精确命中 + `failed=0` + `of_node_put=0` + 用户 `0ms/1200ms/500ms` 眼判通过。前情 = 2026-12-08 **SM8550/Meizu 20 内核特化瘦身 + 大小核/功耗增强轮 ✅（r182/#183 + ESP v134，fork `7ec2504bbc92`；apk 236→26.39 MiB / 355 `.ko.zst` / 机上 modules 9.8 MiB；Marathon-Shell 双边复用就绪）**。）

## 工作态·历史（2026-12-06 深夜补段 **拆仓 ✅（meizu20-tools 独立仓 + Release tarball URL 钉打包 + release.sh 一条龙）+ GPS SV 门 r49 ✅（gui/svqmi.c 原生旁路 NURA+48-bit mask；Release v0.2.0-r49 已发、apk 落仓 ef7e3eb4、在机仍 r48；协议机验证+部署=下会话入口）** ｜ 午后 **距离传感主件 ✅（传感器层白捡 + prox-guard 口袋守护上机）+ 北斗星座分解拼车 ✅（QMI LOC SV info 直连）+ GPS 回归案 ✅（AFW 门破）**：①**盘点判词 = proximity 传感器层早已全线贯通**（stk_stk3a7x IR prox+ALS combo 走 ADSP SSC → hexagonrpcd sensorspd → iio-sensor-proxy 3.9 SSC 版 → D-Bus；ssccli FAR + monitor-sensor near:0 + ALS 145 lux 四连实证；12-05 Flyme 窗翻案坐实——11-29「prox 缺席」只对内核 IIO ToF 成立，ToF 平移方向作废）→ 缺件只在消费面 = **prox-guard**（plasma 无 prox 消费者；新 C 守护 claim proximity → near 防抖 800ms → kscreen-doctor dpms off；user unit + user-preset 自启；通话灭屏 = 同通道预留等 IMS）②**北斗拼车** = GnssCtl 直连 QMI LOC（libqrtr-glib + libqmi-glib，AFW 门配方 REG_EVENTS[MHAL/AFW TLV]→MSB→START → `gnss-sv-info` 指示 0x25 分星座计数，QmiLocSystem GPS=1/GALILEO=2/SBAS=3/COMPASS=4/GLONASS=5；双 session 并存 = stock 形态，引擎主权仍归 MM GPS 开关）→ GnssPage Constellations 行活数据 ③**GPS 回归案（用户报障）= rootfs 重刷 apk 回退族第二例**：在役 MM = rootfs 烤制 edge 快照（无 AFW 补丁）+ libqmi 回退 20261005（缺 set_client_string_id）→ enable GPS 恒 QMI(46)——修 = temp/modemmanager rebuild r2（+ libqmi>1.38.0_git20261114 版本地板 depends）+ libqmi 20261115 补装 + MM 重启 → **AFW 门破**（`successfully setup location gathering`，无 46）；**device-audit.sh 补三查**（modemmanager 入包清单 / libqmi 地板 ≥20261115 / prox-guard user unit active）④新坑入册 = **libqmi-dev 的 .pc 名是 `qmi-glib`、libqrtr-glib-dev 是 `qrtr-glib`**（pkg-config 写库名 = 整段 flags 空 → libssc 头都找不到）+ **arch=all 包 pmbootstrap 默认编宿主原生**（MM 首跑编成 x86_64，规则 10 的 --arch aarch64 本地翻版）+ 环境变量前缀命令在 devsh 通道空回（用 runuser 形态）。上机 = apk 腿五件（tools r45 + libqmi 20261115 + MM r2 四件套）+ prox-guard active（claimed + Near=0 基线）+ GUI 二进制 ldd/offscreen 自检全过 + **device-audit 24 项全绿**。残面 = 用户窗眼判（prox near 物理遮盖 + 北斗数与 stock 对拍 + GNSS 页 SV 行）+ 通话灭屏接线（等 IMS）。在机 = **#182 + r181 + ESP v133 + mu-r178 不动 + device r107 + fw r5 + tools r45 + MM 1.25.95_git20261130-r2 + libqmi 20261115 + iio 3.9-r8**。详录 = experiment-log（一百四十六）；执行卡 = docs/proximity-beidou-card-20261206.md。）**

## 工作态·历史（2026-12-06 深夜 **启动链 P5 残面 ✅ 全收官（启动链战役 P1-P5 完结）**：①内核 config 清理 r181 上机 #182（CONFIG_CMDLINE 摘 `pmos.debug-shell`[有 initramfs 时停 debug shell 不挂根的 fallback 隐患] + APKBUILD/设备包注释纠偏[12-05 起 Mu 传 cmdline+initrd，CONFIG_CMDLINE = rescue 条目 fallback；「CMDLINE_FORCE carries root」漂移销案]；纯 config 轮 fork tip 75dfc65739a7 不动，ccache 7m51s）②initramfs 构建管线化（新 `script/build-initramfs.sh`：rootfs chroot `apk add -u` 当轮内核 + 手动 mkinitfs 兜底 → `artifacts/initramfs.img`；★mkinitfs 输出确定性 = 管线产物与在机触发器产物**逐字节同**[793efde8 双侧互证]；chroot 内 apk 触发器不 fire = 手动兜底常态；**新坑 = `apk add` 不带 `-u` 对已装包不升版本**[chroot 停 r138 实锤]；pmOS 2.x initramfs = 纯用户态无内核模块打包）③build-esp.sh 缺省自动取管线产物 + TD-09 形态倒退告警（首出 v133 退回 root=/dev/sda22 被 boot.conf 复核拦下 → `--root UUID=` 重出）④verify.sh 新增 [6] = ESP↔管线 initramfs 同源对拍。**上机双腿全绿**：#182 ✓ + `root=UUID=32e82d30-…` + `nura.boot=1` + /proc/cmdline 无 debug-shell + `Freeing initrd memory: 13840K` + device-audit 21 项全绿。在机 = #182 + r181 + ESP v133 + mu-r178 不动 + device r107 + fw r5 + tools r44 + iio 3.9-r8。回滚锚 = mu-r173-a4d74857 + ESP v122（旧链）或 v130/v132（新链次锚）。)**

---

## 工作态·历史（2026-12-04 **音频 DSP 保护轮收尾（r178/#179，未收官）**：真凶 = **BBPE**（`BLOCK_ENABLES2` bit13，stock `0x2010` / 我们 `0x0010`）——I2C 直读实证（DEVID 验协议），临时写 `0x2010` 后用户耳判「干净很多」；r178（fork `f8a8ceb580aa`）把 BBPE 写在 DSP `Preload` **PRE_PMU**（启动前），修掉 r177 在 `GLOBAL_EN` POST_PMU 整寄存器写把 CSPL 校准清掉（`CAL_R_SELECTED=0`、`CSPL_OVERSIGHT_GAIN=0` → 保护静音、无声）的事故。fast use case（`03697b7a51d8` + fw r5 `spk-music.txt`/`rcv-music.txt`）已上机；`ATTENUATION` 已证为 host 系数（wmfw flags 无 V）⇒ 旧「保护未限幅」排除作废。**用户裁定（12-04）：不搞直驱（只诊断）、只对齐上游/stock 做法**；route.sh 校准验证（volatile 读 + PA 占功放）仍会 fallback 直驱，DSP 路径下轮按 stock HAL 时序/上游 7.4-7.5 BPE 重做。上机 = **#179 + r178 模块 + ESP v122（recovery_a 读回 `27398090` ✓）+ mu-r173 不动 + device r100 + fw r5**。)**

## 工作态·历史（2026-11-29 晚 **5E9 景深轮 ✅ 首帧一次通过（r161/v113/mu-r161/#162）+ GD2 GUI 颜色取证定性**：S3 5E9（s5k5e9yx04，最后一颗）全案收官——bin 全档解码（**159 条记录全 8-bit** dataType=1，GD2 5 条 8-bit 对照实证解码器判读；stream-on = `0x0101←0x03 + 0x0100←0x01` 双 CCI_REG8 顺序不可换；无 patch/FIFO 窗/PLL kick；init 45 条 + mode 51 条 verbatim）+ stock FDT 节点级解析（**cci1 m0 = gpio114/115 普通 cci_i2c mux**[上游 cci1_0_default 原样]，与 GD2 m1=208/209 aon_cci 同控制器异 master 异 pin 域；MCLK3=tlmm103/RESET=tlmm119/轨 vio=pm8008i_l6 1.8V+vdig=pm8008j_l1 1.2V+vana=pm8008i_l4 2.8V/csiphy1 DPHY 2-lane 876.8M→438.4M）→ s5k5e9yx04.c 驱动（GD2 骨架）+ DT（cci1_i2c0+port@1）+ config → **r161/v113/mu-r161 三腿 verify 全绿 + 上机 #162**（recovery_a 读回 `0fc33654` + boot_b `ea9fe5bd` 双精确命中 + failed=0）→ **5E9 probe 首发命中 `val=0x559b`**（vdda deferred 14s 自愈常态）→ **cam-shot-5e9 rc=0 满帧 6,314,112B**（bpl 3248=16 对齐 ×1944；csiphy1 settle=30 spec 推导 lane_mask=0x83 num_data=2 一次通过，**零包墙未复现 = 8-bit 头号坑规避成功**）+ 帧内容真实（100% 非零/行均值均匀无撕裂）+ **3P9 回归满帧 30/30 rc=0**。CFA 初始标 SRGGB10（公开驱动默认），**四变体眼判定谳挂用户窗**。**GD2 GUI 红→绿取证定性（本轮拼车）**：libcamera 0.8.0 RGGB/CSI2 静态路径 **源码级+精确重放级双排除结构性 bug**（debayer 10P 四格式分支纯红图全正确/statsGBRG10PLine0 swapLines_ 数学自洽/gray-world AWB 正常）；GD2 raw 直采四位置统计健康（R/G=0.75 B/G=0.61 无 IR 泄漏）；pmOS 三 patch（0001 sizes/0002 quad-bayer 白名单 imx371/0003 dma_heap）均不触 RGGB 颜色 → **不打无实证补丁（禁猜律）**，红→绿真凶 = 用户在场窗一次 GUI 日志取证（LIBCAMERA_LOG_LEVELS=Debayer:DEBUG 抓 input/output format + gains；外部 runuser/sudo 无法复刻 logind 会话 = QtMultimedia「Failed to find any cameras」掩蔽）。下一颗 = 四摄齐 ✓（残面：5E9 CFA 眼判 + GD2 GUI 颜色取证 + AWB/AE 调参 yaml[以后] + GN5 AF[以后]）。）

## 工作态·历史（2026-11-29 傍晚 **GD2 前摄半收官：r160/v112/#161 + GUI 颜色留 5E9 轮**：用户 GUI 实测（r160）方向正确（FRONT/90°），但颜色 **红→绿** = libcamera 0.8.0 software ISP 的 RGGB/CSI2 路径（kernel `SRGGB10`/`pRAA` 正确；`BayerFormat::RGGB+Packing::CSI2`；`DebayerCpu` RGGB 方法 / `SwStatsCpu` statsGBRG10PLine0+swapLines_=true 嫌疑；3P9/GN5 pGAA/GBRG 正常）。前摄已定：8-bit stream-on + RGGB/srggb + 按 stock binned 3264×2448（full-res 6528×4896 暂不暴露）+ FRONT/90°（fork `f0d9765b726d`/`058bf000299d`/`cbe06e2c31f3`）；r160/v112 上机 #161（recovery_a c0e6f598 命中）+ 3P9 回归 20,258,304 + GD2 直采 9,987,840B。~~颜色修 = pmaports temp/libcamera 补丁~~ **→ 5E9 轮取证改判：静态路径双排除无结构性 bug，不打补丁；真凶取证挂用户窗**。下一颗 = 5E9（✅ 已收官）。证据 = `~/work/meizu20/meizu20-m1/gd2-firstframe-20261129/` + `rgb-cfa-20261129/`（不含用户照片）。）

## 工作态·历史（2026-11-29 晨 **GN5 缺件定位+出帧轮 ✅✅（一百三十七）：CSID C-PHY 协议译码器缺件修复 → 主摄首帧出图**：本地 stock 源码级差分（零联网）钉死**真缺件 = CSID CSI2 RX `PHY_TYPE` 位**——stock `cam_ife_csid_hw_ver2 enable_csi2` 写 0x200 bit24 lane_type[C-PHY=1] + 0x204 bit6 MISR_EN[=0x41]，主线 gen3 从不写（csid-340/680/gen2 三代只定义不使用）；r156 现机流窗读回 0x200=0x00402102（bit24=0）坐实；原排面靶 A `de_scramble` = stock 全树零写**排除**（联网调研轮作废）。修复 = fork `3b860f14a869`（仅 lane_cnt==3 C-PHY 路径 + s5kgn5sp vdda2 关断卫生件）→ **r157/v109 双腿上机 #158**（apk sha 92ff7cf0 双对拍 + ESP 读回 d4cb8a2c 精确命中 + failed=0）→ **GN5 主摄首帧出图**：rc=0 满帧 15618240B（此前 24 轮全 rc=137 零字节）+ csid0 IRQ +11/10 帧突发 + RAW10 解码真实场景（键盘网格/桌面/亮窗，直方图健康）+ 3P9 DPHY 真回归满帧 20258304 ✓（cam-shot-p9.sh = 实体发现 bug 假红[ent 误选 s5kgn5sp → 4080×3060 对 4640×3480 = -32 EPIPE]，非内核回归；真回归用 cam-shot.sh 原版）。**上游互证** = Heidelberg qcom camss C-PHY 系列 v9（2026-07，lore `20260729-qcom-cphy-v9`，R-b Bryan O'Donoghue/Frank Li）CSID bit24=1 修法与我方独立撞车（其测试域 sdm845 gen2，未到 gen3/sm8550——我方 = gen3 C-PHY 首份实绩；其 bus-type 判定 = 形态对齐候选）。⚠新雷 = 相机连发（间隔 <10s ×多轮）→ 整机挂死看门狗复位 ×1（05:11，112 轮 csiphy async 域死锁同族实锤；寄存器落硅确认未取得）。坑册 = verify[4] 钉子口径假红（config 钉旧 ESP 对新 apk；手工同层对拍 ae92362e 全等洗白，定版三写后全绿）/ devsh 长链输出吞尾（落盘文件再拉）/ i2ctransfer 读被驱动占用地址须 `-f`。**眼判回执 ✅（用户 plasma-camera 活体）= GUI 链通 + 方向正常[270 ✓] + CFA=GBRG 正确[驱动 SGBRG10 标签本来就对]；残两面立项 = AF（BU63169GWZ RE）+ AWB（调参 yaml 两颗同治）**；⚠regconf 取证脚本 = 已证杀手勿再跑（两次看门狗复位真凶候补，连发雷降级未证）。在机 = **#158 + r157 + v109 + mu-r150 + device r90 + fw r4 + tools r19 + iio 3.9-r8 + failed=0**。详录 = experiment-log（一百三十七））

| 件 | 版本 | sha8 | 刷写目标 |
|---|---|---|---|
| 内核 apk | 7.3.0_**rc6**-r**184**（**在机 #185**，fork tip `198938488d30`：CONFIG_CMDLINE 摘 `clk_ignore_unused`/`pd_ignore_unused`/双 inert `icc*qos_disable`[灭屏待机 575.8→501.5mW，−74.3mW] + `leds-sy7808.c` 修 `of_node_put()` underflow[`fd58d6a5d2d1`] + sysfs `ramp_ms` 3×三通道微步/对称伽马 $u^2$ 渐变引擎[`399afd077d13`+`198938488d30`，稳态 0 唤醒]；继承 r182 特化瘦身 26.4 MiB / 355 `.ko.zst`；sha8 `ed6d5125`；r182 = 特化瘦身锚 `e16b2736`；更早 = git log） | ed6d5125（在机 live） | 机上 apk add |
| ESP | **v136**（r184 定版内核 `vmlinuz-efi` `7bde1c45` + `\nura\boot.conf` 双条目[主条目 `root=UUID=32e82d30-…` 且已摘四项功耗锁] + initramfs 14.1MB[管线产物 `793efde8`]；**2026-12-09 recovery_a 实测读回 `22ebd474`**；裸 `22ebd474` / gz `b96a6152`；v134 = r182 次锚[裸 c8fb0a0b]；v133 = r181[裸 ada88603]；v130 = 启动链升级版[裸 926b0edd]；v122 = 旧链锚[裸 27398090]） | 22ebd474（裸） | recovery_a |
| Mu 镜像 | **mu-r178-a3f7a426**（**在机 boot_b 不动**；上游同步 + nura 配置引导 + 标准 BootManager；旧 `mu-r173-a4d74857` = 回滚锚；`mu-rescue-txoff-469a7708` = 诊断救砖件，勿日用） | a3f7a426 | boot_b |
| 设备包 / 固件包 | **r116**（12-12：route.sh CAL 哨兵假阳性修复[r104 起开机后前 ~10 分钟内放音即误报 SEL decayed 并重启 SPK 保护 DSP]；**r115 音频面 Nura 侧复测 ✅**[Mic 双单声道：单声道流下混损失 −6.5 dB → ≈0；Earpiece verb 375/3 落点 ✓；全新装机开机 102→36.6s]）；听筒仍小声 = 保护 DSP 限幅封顶[原厂通话用 RCV 模式直通，改法待用户点头]、录音增益待语音实测——见 docs/audio-boot-r115-card-20261212.md §8；前情 = **r115**（12-12：①UCM Earpiece verb 375/3[原 251/1 低 37 dB] ②Mic1/Mic2 双单声道[DEC1 镜像 DEC0] ③meizu-wowlan 摘 wlan0 设备单元依赖）；前情 = **r113**（12-09：cpuidle A/B v3 裁决收口[menu 575.8mW 胜 teo 589.9mW，维持 menu]；前情 = **r112**（12-09：开机提速轮 r108[rescue 后台化 WantedBy=graphical+sim-missing 早退+qrtr-wait 摘 udev-settle，桌面 2m38→26.4s] + 功耗软配置轮 r109-r110[meizu-power-config oneshot：THP madvise/cpuidle teo/uclamp session.min=15+background.max=50+background.slice 钉 A510=cpu0-2 drop-in] + r111-r112[zram lz4 分支摘除=swapoff EINVAL 判负挂候补]；旧装机 rescue enable 残链 = tmpfiles meizu20-retire-mmrescue.conf 清扫；power-config 新装 preset enable）/ **r5**（+`spk-music.txt`/`rcv-music.txt` fast use case；r4 = 11-19 蜂窝，已随 r131 发布） | 在机 apk live（route.sh 在机↔仓 sha 逐字同） | 机上 apk add |
| libcamera | **99990.8.0_git20261118-r3**（12-09：**砍 qcam/Qt 腿**——设备线只装 libcamera+libcamera-ipa，qcam 零消费者；qt6-qttools-dev 曾把 93 件 qt6 全家拉进依赖闭包[TUN 劣化期 DNS 瞬态 × apk.static 死连接 = 下载地狱]；tools() 的 cam/lc-compliance 保留；pkgrel r2 时代 = 99990.8.0 补丁三件） | 在机 apk live | 机上 apk add |
| meizu20-tools | **0.2.0-r51**（12-09 发布窗正式发 v0.2.0-r51[release.sh 一条龙]：`5d7d0ae` GUI 日志静音 + sticky GPS 开关[关页不停引擎] + SetGpsRefreshRate(5) 开页钉 30s→5s + `f870fba` breath v14[6×微步]/breath2 v2[3×微步+伽马 u²]；pmaports _rel=51 钉 tarball sha `a607abbe`；r49/r50 起 = gui/svqmi.c 原生 AF_QIPCRTR SV 旁路[NURA+48-bit mask] + libqmi 直链退役 + svqmi-test 协议机入包；**源码仓 = github.com/RiverKawa271828/meizu20-tools**） | tarball sha `a607abbe`（**在机 = r51b sideload**[5d7d0ae 编译件]，正式 r51 apk 由下轮 apk 腿覆盖；r50 期 device-audit 24 全绿 12-07） | 机上 apk add |
| rootfs | **仓内回程件 meizu-meizu20-r138-plasma-mobile.img.gz**（11-27 一百三十重打版：内核 r138 + 设备包 r89 + **hexagonrpcd 0.4.0-r8**[r9 孤儿坏件清除后] + libcamera r2 + 直装收编 + edge 基础包当日态含 webengine 6.140.0-r3[用户人肉下载入本地仓]；裸 4979687424B / gz 1242737060B，sha256 `ec969644…`，gzip -t + debugfs 全量版本对拍过；本地裸件 `meizu-meizu20-plasma-mobile-local.img` 免解压直刷；⚠旧 gz sha 040e6437 = **含毒 r9 已作废勿刷**）｜ Release 面 = **r184**（2026-12-10 上线：双 UI rootfs[plasma `3bdef7de` / phosh `bb202cd3`] + mu cc32bfb8 + ESP v136 `c92ea6e0` + linux r184 apk `8cf7701b` + fw tarball `97d7b489` + upgrade zip `e27c773b`；r131 = 上一发布面） | ec969644（gz） | userdata |
| 上机期望 | `uname -v` → **#185**（**2026-12-09 cmdline 功耗锁+LED 渐变轮实测 ✓**：r184/v136 双腿；`root=UUID` + `nura.boot=1` + recovery_a 读回 `22ebd474` + `failed=0` + `of_node_put=0` + 灭屏拔线待机 501.5mW[−74.3mW] + `ramp_ms` 3×微步/伽马 $u^2$ 眼判通过/稳态 timer=0 + 显示/触控/5G Wi-Fi/音频 CSPL/SSC 传感器全绿） | — | — |

**历史实验件判词（叙事细节 = git log + PANEL-CORRUPTION §6，本表不追记）**：
- **r88/v69**（`msm.zero_clkout_timing` 旋钮，10-19 上机）→ **0xC4 洗清**（排雷表 #13 终审）+ bloff 结构性免疫实锤（PANEL §5④/§6 条 1）+ upgrade.sh UNTRUSTED 假绿坑根治。
- **r90/v70**（`msm.msm_dsc_stock_content` 旋钮，10-21 上机 A/B）→ **内容值轴判负**（控臂 6/6 花 / 治疗臂 2/2 花，PANEL §6 条 4）→ S5 RE 升主线。

- **r92/v72**（D4 三件拼车轮，10-29 构建 → **11-19 上机 A/B 判负**：D4-2/3/4 + knob stock 可达态真睡×5 用户眼判 **5/5 全花**——D4-2 RD_PTR 门控 / D4-3 PPS 后置 / D4-4 LP sanity 全部零疗效，标准命令域主机可达维度排除面闭合[含 D4 内核件]，病根收缩 = 非命令维度[重载语境] → D4-1 升主线，PANEL §6 条 9）。
- **r93/v73**（D4-1 无背光修复版，11-19 上机）→ 冷启/RTC 唤醒通路实证但**真睡醒后屏黑**（DDIC 断电亮度锁存归零无人重写）→ 背光恢复补丁升 r94，本版退役。
- **r94/v74**（D4-1 完整版，11-19 上机）→ **判过 + 科学解验收属实**（三形态×两时长×灭屏面全净）；pmaports 拼车 KPROBES/KPROBE_EVENTS/FTRACE/PM_QOS + 摘 KVM/F2FS 死件（config 陈旧重复行坑两连记档）。
- **r95/v75**（bloff 摘除轮，11-19 用户拍板）→ 日用灭屏改走真睡路径（`bloff_default=false`），新默认态 bloff=0+pps_late=1 上机抽查全净；**TD-03 已还**。

**r92/v72 D4 三件拼车轮（2026-10-29 设备日预备轮；验证件不上机不发布照 r88/v69 先例）**：
fork `c7abcd61`（D4-2 = m2582 fb4e8c5d 移植：RDPTR 注销门控 PANEL_DEAD +
frame-done 84ms 平值[dpu_encoder.c + dpu_encoder_phys_cmd.c]）+ `bfc79f41`
（D4-3 = wake_pps_late default=true[P2=stock 语义，缝 5] + D4-4 = 冷启 sanity
0x0A 改 LP 读[stock ESD 语义]）+ pmaports pkgrel 92 → apk **r92**（vmlinuz
`c1583825`）+ ESP **v72**（裸 `37e3f9c7` / gz `18fd54a0`；v72↔r92 手工对拍
c1583825 同源）。verify 全绿（[1] dtb 同源 c061acd9 / [4] c1583825 / 期望
**#93**）。上机排程 = **rootcure-window-card-20261101.md**（★花屏腿加门：
等 21 Note 仓开源对拍再修，11-05 用户拍板；构建坑 = build-esp 须等
build-kernel 单元真完，详见 config.sh v72 行）。

**r91/v71 7.3 stable rebase 正式轮（2026-10-21 宿主段收官，零设备；待设备日双腿上机）**：
fork `meizu20-t4b` 重放到 v7.3 stable（tag `091b0638` → commit `c03c1a14507d`），
**99 提交零冲突**（演练 98 + 首枪旋钮 1；合流点 a90ee4305c4a = rc6 基线；sanity 四件
全绿[panic 吸收 0 / ath12k 挂点 186/205/213/250 原行号 / 双旋钮在位 / diff 面 106 文件
逐文件全等]）；锚 = `archive/t4b-rc6-final` + `archive/pre-73-meizu20-t4b`（同指旧 tip
`26ab9bf3e442`）。两实质复核 = **printk 上游未修**（rc7→stable 仅 5f339c46f153
nbcon kthread 早启件，非挂起路径 ⇒ `no_console_suspend` 留）+ **ath12k 0012 三件
carry 全留**（Shenghan freq-range 修复不在 v7.3）。pmaports `972412f` → apk **r91**
（sha8 `df13faa6`；内核 release = **7.3.0**，模块目录 /usr/lib/modules/7.3.0/，Mu 链
无 initrd 无牵连）+ ESP **v71**（裸 `0a102220` / gz `6fe7811a`）。verify [1]-[3][5]
绿；[4] 红 = 发布面钉子口径（v68 vs 工作态 v71），手工对拍 v71↔r91 vmlinuz
`4aad92b3` 逐字节同源非真红。构建 26min（06:00 DONE）。**10-21 深夜上机实锤**：
upgrade.sh 显式双腿全绿（**#92** + 读回 0a102220 对 ✓）；回归清单全绿 = 真睡
rtcwake resume 0.228-0.232s + 电源键秒醒（眼判）+ 音频三服务 active + 出声（眼判）+
GPU 钳零件 busy_delta_us 真空闲 5 连读恒 0 + 传感器 proxy 在会话总线 + QS 开关在
（眼判）+ WiFi 5G 扫描见 REDACTED-SSID（实连无凭据记档）+ failed=0；**printk 流程卡第一测
= Y 态 3/3 全活**（按卡判据 = 上游已修候选；摘 CONFIG_CMDLINE 件留用户拍板另开轮，
在册注：rc6 亦 3/3 未死 = 回归时序依赖，保险件零成本建议留）；waydroid = 现底无
预装跳过记档；收尾 console_suspend 已复 N + bloff_default=Y 日用态确认。


**r81 回归回执**（10-11 晚，steamos 线）：EFI↔apk vmlinuz 5cb94ebd 双侧互证；zstd sqsh 直挂
（gzip 重压 workaround 撤）；RTC 用户态三件下线后时钟正确 + timedatectl 首次读出 RTC；
彼侧 qbootctl v0.2.2 设备端现编落地（fastboot 停车根除，SLOT b Successful=1 重启重标 ✓）。
※勘误（10-11 深夜定谳）：v62 裸镜像 8 位前缀 = **b41b8888（原手记无误，全量
b41b88889cadf6060e35…）**——「b41b8889cadf」系连排四个 8 丢一位的转抄病，当轮勘误
本身勘错，全谱手记已改回；build-esp.sh 出货 gz 反推（单一真值源）做法照旧。

**r84 收官回执**（10-12，GPU/IFPC 轮 =（八十六）判过）：EFI↔apk vmlinuz 01ddbb77 双侧互证 +
本机复核全等；真空闲钳零 PASS（busy_delta 恒 0）+ 静态 UI 220 单档 94.8% + GPU 温
39-41°C + 七条回归全绿；payload[0]=SUCCESS 但 ifpc 恒零 =「ack 不执行」[FW 行为态]——
内核线收官，全量 = pmos_linux `docs/meizu20/gpu-idle-devfreq-round-20261011.md` §13。

**回退配对**：内核 r86 + ESP v67（裸 2ad63003 / gz 444dec3f；CI 同号件 gz dc8bed66 异字节同版本）+ device r60（= #87 在机验证过的一代，10-13/10-14 两轮实机绿）；再退 = r84 + v65（裸 463efc45 / gz 00d2d5f9）+ device r60（= Release r84 在役件；r87 发布件上线并验收前勿销）。

## 发布面现役产物（2026-11-24 @ r131；= Release r131 已发布 Latest；CI run 45225314330；发布真值 = CI SHA256SUMS）

| 件 | 版本 | 发布件 sha8 | 刷写目标 |
|---|---|---|---|
| 内核 apk | 7.3.0_**rc6**-r**174**（**在机 #175**，fork tip `0e1ad129387b` = 音频残留清零：三件 P1.5 插桩 revert（`f04472876bbd`/`16413a7ee4af`/`8c803b298fd1`）+ DTS 注释定稿（DTB 与 r173 逐字节同 `95e0d659`）；r173 = mic 非零（VA PDM 2.4MHz = stock 录音值）；r163-r172 = 音频 P1.5 中间件；r161 及更早 = git log） | 在机（模块文件 live） | 机上 apk add |
| 固件 tarball | **r4 首次随 Release 发布**（81→82MB，+modem_pr mcfg/so 158 件） | 97d7b489 | — |
| Mu 镜像 | **mu-r173-a4d74857**（**在机 boot_b**；DTB = VA DMIC 2.4MHz，mic 非零收官件；r174 的 DTB 与它逐字节同 `95e0d659` ⇒ 本轮未重编；`mu-rescue-txoff-469a7708` = 诊断救砖件，勿日用） | a4d74857 | boot_b |
| ESP | **v118**（r174 内核腿，**2026-12-01 recovery_a 实测 #175**；裸 `f0000c3d` / gz `127b0818`；v117 = r165 留档[裸 0c99b244/gz 1e42a192]；v115/v113/v110 更早留档） | f0000c3d（裸） | recovery_a |
| rootfs ×2（双 UI 件制） | `meizu-meizu20-r131-plasma-mobile.img.gz`（**默认 UI**）+ `meizu-meizu20-r131-phosh.img.gz`（同轮互替） | b18a6be1 / fcd6c662 | userdata |
| 升级包 | upgrade-r131.zip = 内核 apk + ESP v90 + UPGRADE.md | 2ee9d1d7 | 升级腿 |

**Release r131 = <https://github.com/RiverKawa271828/nura-meizu-m2381/releases/tag/r131>**（2026-11-24
上线 Latest；8 件 = 直刷三件[boot/ESP/双 UI rootfs] + 固件 tarball + 内核 apk + upgrade zip + SHA256SUMS；
CI 内建上传字节数逐件对拍 + gzip -t + verify 全绿）。**升级口径 = apk 腿 + ESP 腿原地升级**
（`script/upgrade.sh`，⚠真跑须显式 --apk/--esp）——rootfs 全量重刷仅换 UI/换发行版/从零装机/救砖。
**回退配对**：r91 + v71 + device r63（#92 实机绿，10-21 上机）；r87 + v68 更早存档未删。

## 回滚锚（已删，2026-10-13）

> 2026-10-11 起锚三件不随 Release 发布；**2026-10-13 用户拍板：T 时代旧版 bug 太多，
> 不再回滚——本地锚三件（t-b2 d4928661 / esp-v4d 3b106f07 / mu-r57 4640ebb5）与
> `rollback.sh`、config.sh ANCHOR_* 一并删除**。
> 救砖路径唯一 = 重刷现役三件（flash-batch.sh + r84 rootfs，见 FLASHING §6 阶梯）。
> 当前时代的次级回退对（手动刷，文件在仓：`artifacts/mu-r64-686a4c0f.img` +
> `artifacts/esp-recovery-v46.img.gz`（裸 0d4796ed）+ device r51）。

## 已知非回归失败（首 boot 看到**不用慌**；phosh r84 首立 + plasma r138 起续录）

| 现象 | 形态 | 定性 |
|---|---|---|
| **首 boot 三 unit failed**（meizu-dsp-mount / qbootctl / qbootctl-meizu） | `systemctl --failed` 3 件：「no dsp partition found」/「Failed to open bootdev dir」 | **全新刷写 userdata 后首 boot 独有竞态**：units 跑早于块设备枚举；boot-2 起全自愈 failed=0 + qbootctl 正常重标（10-14 CI rootfs 首刷实测）。传感器首 boot 缺 /mnt/dsp 一次，`systemctl start meizu-dsp-mount` 即补。OSK Stevia 同型（×6 败后 Started 收敛，锁屏可用）。候补修 = 三 unit 排序加固 |
| journal 早期时间戳 | 标着旧日期（如 Oct 06） | **rtc1 旧值未同步**：NTP 前内核时钟 = RTC 存值，早期日志全错标；勿当旧 boot 日志读。WiFi+NTP 后恢复；写回闭环待复验 |
| DPU「no encoder found for crtc 0」 | *ERROR* ×2-3 条，仅 boot 早期 | 窗口性噪音：面板 cold-enable restart 自愈窗口撞上合成器 vblank 请求（dpu_crtc.c:192/282）；运行期零刷，勿追 |
| a740_sqe.fw | failed with error -2 | 假警报（27s 后重试成功；silime 时代已定性） |
| pmic-spmi 0-0c/0-0d | probe failed -5 | 在册已知（多轮 boot 一致，无功能影响） |
| 应用商店「系统升级」提示 | 显示快照版本串如 v20260805-… | UI 噪音：滚动发行版无 distro upgrade，商店列不出（journal: failed to get upgrades），快照标签 vs edge 的版本串观感差；apk 实测升级/降级候选均 0。**忽略之，系统升级只走 UPGRADE.md** |
| **首会话（向导期）SIM 页「选择配置」点击无响应；走完向导进桌面后顶部白块遮挡 + 触摸不动** | plasma-mobile 6.8.3 × KF6 6.32 组合的首启会话缺陷（11-27 一百三十实测：plasma 栈与旧机同为 6.8.3 无更新可升；锁屏输入正常 = 输入链没病；NM 蜂窝数据全程自动连接正常 = 功能没病） | **走完向导后重启会话即愈**：`systemctl restart plasma-mobile.service`（若新会话起不来 = 旧 ksmserver/kwin 残留占 wayland-1，stop 服务 + kill -9 user 会话 kwin_wayland/plasmashell/ksmserver/startplasma 残件再 start）。向导 done 后重启预期不再复发；SIM 配置日常走「设置」页（NM 链路健康） |
| ~~**modem-gnss.service 每 30s 失败一次（Restart=on-failure 环）**~~ | **✅ 已根治（2026-11-30 GPS 轮）**：StartLimit 用了过时键名（`StartLimitInterval` vs `StartLimitIntervalSec`）→ 限流从未生效；NMEA types 的 94 NotSupported 是 NMEA-less 引擎正常表现。GNSS 本体也打通：AFW 门 + XTRA + MM 补丁（temp/modemmanager）+ device r97 | 本机 `modem-gnss` 已 disable（本引擎不适用），改由 `meizu-gnss-qrtr-wait` + ModemManager（补丁版）+ `meizu-gnss-xtra` 注入接管；`mmcli --location-get` / geoclue 实测出 fix |
| **自动亮度开关打开后无效果** | plasma-settings 把 `autoBrightnessCurve` 写进 kwinoutputconfig.json，但 kwin 6.8.3 不在线应用该键（100 次会话内唯一一次设置 = 一次性坑） | **重启会话（或 reboot）后即生效**——ALS 链路健康（net.hadess.SensorProxy lux 实时读数走 ADSP/SSC 通道），无需任何修复 |
| **自动亮度/传感器 claim 间歇失效（冷 boot 后偶发）** | autologin 会话（tty1，boot+~2s 起 kwin）早于 iio-sensor-proxy 活实例（sensors-ready 在传感器落地时 re-announce，时序随 ADSP 快慢漂移）→ kwin 首次 claim 落空且不重试（在册行为） | **重启一次会话/整机即愈**（重试时序命中则自愈）。传感器本体无恙判据 = root `monitor-sensor` claim 出实时 lux（12-09 夜 281-307lux 两例实证）。结构修法候选（挂候补池）= 会话通路加传感器门（getty/autologin 单元 Before 门禁，待考 autologin 宿主单元） |
| **qcom-apm `CMD timeout for [1001021]` + `unhandled basic rsp`（boot 早期各一条）** | 内核 4-9s 处 APM READY 查询竞速 ADSP SPF 服务：超时一条后响应迟到即达（`SPF state response arrived: state=1`），音频路径照常完成配置（bedais i2s media format 全落） | **良性竞态记档**（12-09 夜定性）：qcom 音频 APM 上电竞速噪声家族；声卡在册 + failed=0，勿追 |
| **mm-dial.service boot-1 失败一条（boot-2+ 不再出现）** | chroot 烤链残留：r75 时代 preset=enable 把 /etc wants 链接烤进复用 rootfs chroot → 新镜像 boot-1 事务先于 tmpfiles 排队 → boot-1 拉起一次（单 call 域下 NM 赢，mm-dial FAIL 留痕）；tmpfiles retire-mmdial 清链后 boot-2+ 干净 | **不处置**（boot-1 噪音自愈）；rootfs chroot 清烤链挂候补小件（下次动 chroot 时顺手） |
| **r184 全新装机进桌面 ~1m43s（journal：`Timed out waiting for device /sys/subsystem/net/devices/wlan0`）** | `meizu-wowlan.service` 写死 `wlan0` 设备单元，udev 已把网卡改名 `wlp1s0` → 90s job 超时拖住 `multi-user.target`；功能无损（超时后照常起，WoWLAN 正常） | **✅ r115 根治**（单元不再依赖网卡设备单元：multi-user 93.9→22.5s、graphical 102.1→36.6s）；r184 rootfs 装 r115 设备包即愈，r184 镜像本身未重打 |

（历史行留档：rmtfs activating / uim-selection start-limit-hit = 蜂窝用户态手工解封时代现象，
r64/r65 起链腿入包自动化后不见；postmarketos-zram-swap failed 仅 r<60 内核，r60 起修复。）

## 通道速查

- root devshell：`tools/devsh.py`（NCM + nc :23）｜ ssh：`user@172.16.42.1` / 1234 / root 走 `sudo`（密码 1234，本机无 doas）
- 软进 fastboot：`systemctl reboot --reboot-argument=bootloader`（18d1:d00d）
- 宿主长构建：systemd-run（脚本已内置；K30 已退役，work dir 独占，防本机并发即可）

## 历史轮次

r61 首航（10-06）→ r63/r64 录音轮 → r65 pm8008 → r66 fsa4480 摘除（10-07，首个 Release）→
r72 首传半截流撤回（10-08，教训入流程）→ r80 async flip + uhid（10-11，Release 上线）→ r84 phosh 首个 phosh 发布面 + r66 删除（10-12，专注 phosh 拍板）→
r85 waydroid netd 策略路由 v4 半层（10-13，config-only）→ r86 v6 补全（IPV6_MULTIPLE_TABLES/SUBTREES，
上机四连通）→ **r87 waydroid 预装 + phosh 商店 flatpak + 摘 discover（10-14，CI 云构建 #22 首发轮，
Release 上线 Latest；未发布代次 r85/r86 随本记录在案）** → **r91 = 7.3 stable rebase 首个 stable
发布面（10-21，phosh 单 UI；99 提交零冲突重放，内核 release = 7.3.0）** → r95 bloff 摘除（11-19，
灭屏走真睡路径）→ r101-r131 蜂窝/花屏/RPMH/电池连环轮（11-19~11-24，含 TD-11 根修 + D4-1 花屏
科学解 + RPMH 收兵 + 相机 GUI 双修）→ **r131 = 双 UI 件制首发（11-24，plasma 默认 + phosh，
fw r4 首发随包，8 件制）** → r132-r156 相机/GN5/工具链连环轮（11-25~11-28，相机 GUI 全链 + GN5
ACK + sy7808 全破 + Meizu20-Tools r17）；逐轮产物/sha 明细见 git log。ESP 自 v47 起仓内 gz 化（v43–v45 裸镜像已退役出史）。
逐轮产物/sha 明细见 git log。ESP 自 v47 起仓内 gz 化（v43–v45 裸镜像已退役出史）。
