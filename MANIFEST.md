# MANIFEST — 现役产物 / 回滚锚 / 版本钉

> 每个发布轮更新「现役」表；锚点表只在变动时更新并同步 `config.sh` + FLASHING.md。
> 历史轮次明细 = 本仓 git log + 私有工作区 experiment-log，本表只保现役。

## 工作态（2026-11-28 晚 **GN5 出帧差分轮 ✅（一百三十六，无人值守授权内）双缺件修复上机 + 墙收束到线域**：本机 stock KMD 源码树到手（m2391-modules）= 真值源码级。**缺件① = CPHY datarate delta 18 条错档**（r146 移植取 marble sm7475 调参 ≠ 本机 sm8550 stock datarate_213_2p5Gsps；0x74/78/88/8C/6C/90 ×3 trio 全异，trio2 特例 0xA74=0x07）→ r154/v107 上机 #155 落硅验证 ✓ 仍零包；**缺件② = CSID CSI2 RX capture ctrl 0x208**（stock ver2 每次 RX 使能必写 LONG_PKT_EN + CPHY_PKT_EN[CPHY 时]；主线 gen3 从不写）+ csiphy CPHY stock 写序（复位内写表→使能位→common→datarate→lane 基表→出复位最后 + trio-status 检查）→ r156/v108 上机 **#157** 读回 2f4373cc 精确命中：0x208=0x2b002b5 落位 ✓ + trio 无 WARN（stock 健康域 0/8）✓ **仍零包**。仪器新代币 = 流中 i2c 直读（0x0100=0x0103/0x0114=0x0301/mclk2 19.2M 精确）+ devmem mmap 直读 csiphy3(0xacea000)/csid0(0xacb7000)（须流窗）+ **CSID CSI2 RX 计数器族**（0x240/244/248/22c）——判据面全绿但计数器全零（连错包无）⇒ **墙收束 = 传感器 TX 发射↔PHY RX 锁定线域**（下轮主件候选 = Flyme 窗 stock GN5 流的 PHY 全区活体 dump）。DPHY 回归 ✓ = 3P9 满帧 4/4。坑册 = devsh sleep 前台链 SIGHUP / pgrep 自咬 / --bump 双跳（r153/r155 空缺）/ mirror 502=代理节点病（cfg alpine→NJU + user manager 代理撤）/ 沙箱绕守卫 mknod EPERM / 跨树 hwreg 移植必须逐表对拍本机 stock。在机 = **#157 + r156 + v108 + mu-r150 + device r90（+torch-mirror 两件，flashlight 接线轮 11-28 深夜并行收官）+ fw r4 + meizu20-tools 0.2.0-r17（模式开关即总控[关=解除武装，无独立 Lights off] + 骰子/摇动联动 + 预览防摇劫；摇阈 Δ27m/s²×4+|a|≥20 + apk trigger 自动重启 + sensor-debug 插桩，11-29）+ iio-sensor-proxy 3.9-r8（temp/ fork +0007 幅值门/迟滞15 +0008 400ms 投票门/1s 运动静默 + apk trigger）+ failed=0**。详录 = experiment-log（一百三十六）+ 交接卡 meizu20-tools-r6-card / flashlight-torch-mirror-card / kirigami-ui-card（20261128））

## 工作态（2026-11-29 **GN5 复活轮 ✅（一百三十五）主件达成 = GN5 ACK 实锤**：①**-110 真因 = 挂错总线**——stock FDT cam-sensor0 父节点 = cam_cci0 + cam-name C0_M1 ⇒ 真总线 = cci0 m1（gpio112/113，上游 cci0_1_default 现成），r146 误挂 cci1 m1（AON，GD2 同总线）→ 0x3d 无物应答 NACK 恒真；titan gdsc 假说/六要素排除案全是对着错总线打的；②**r150 三腿上机 = 原生 boot 期 probe `identify try 0: ret=0 val=0x8e5` 一次命中**（读回双对拍 boot_b=sde43 deff56b1 / recovery_a=sde27 374c5b85 精确命中）+ 拼车 = sy7808 第三 sink 修复（m2391 stock 源码钉死：每芯 3 sink，第三使能 = 0x05 bit7 + LED3 flash 电流 = 0x05[6:0] 60 级码，torch 电流 0x06/07/08 r149 已对 → 2/5 破案）；③r151 = csiphy CPHY 时钟推导修复（link_freq/4 = DPHY 数学，GN5 CPHY 2830.8M/4=708M 超表 → STREAMON -22；修 = CPHY 恒 400M stock 真值）→ 管线干净上电（400M/400M + CPHY settle36 全 stock）；④**T3 残墙 = MIPI 零包**（csid0 IRQ 仅 +1/流边界，两发坐实；GD2 同类深墙，下轮差分 = stock ACQUIRE→START_DEV 345ms 时间线逐项）；⑤顺手 = 相机 GUI 潜伏回归破案（GN5 probe 恒败挡 camss notifier complete → 全图零链接 →「没有设备」；no_probe=1 保险过渡后撤）+ 设备死机一次（rmmod/wp 竞态窗口嫌疑 + ABL 翻槽 = #新内核+旧DT 混搭态，set_active b 复位）+ 坑册（分区节点本 boot = /dev/sdeNN 无 /dev/block 层；rmmod 三重钉 = unbind+wp stop；apk add 只换盘不换内存模块）。在机 = **#152 + r151 模块 + v105 + mu-r150-deff56b1 + device r89 + fw r4 + failed=0**。torch 6 灯修与相机 app 恢复均待用户眼判。详录 = experiment-log（一百三十五））

## 工作态（2026-11-27 **相机残面轮 ✅（一百二十八：④图标打不开破案 = dma_heap 权限 + ①旋转全案 270 定谳 + touch 假 failed 消音，双刷写两 reboot）**：**④真凶 = `/dev/dma_heap/*` 0600 root:root 且 systemd 262 上游零规则** → 用户会话 libcamera「Could not open any dma-buf provider」→ SoftwareIsp 禁 → plasma-camera 转圈自杀（127 轮「预览出画」全是 devsh root 拉起 = 权限失败被系统性掩盖）；修 = device **r87** `73-meizu20-dma-heap.rules`（video 0660，镜像 video4linux 惯例）→ 用户侧预览出画 30 帧实证；**①旋转 = 驱动暴露 V4L2_CID_CAMERA_ORIENTATION/_SENSOR_ROTATION 只读控制**（libcamera 0.8.0 CameraSensorLegacy 只读控制 default、无 fwnode 回退，fork `04d52720bf7f`）+ DT orientation=<1>/rotation=<270>（90 眼判 = 侧转修好但上下颠倒 → 270 定谳，fork `df96b0421841`）→ plasma-camera 应用实证「Camera offset orientation: 270」；**r137 留档**（rotation=90 一段轮）；**②「CFA 一行修」作废 = 命名撞车误判**（4 字符 GBRG ≡ V4L2 SGBRG10，驱动标签本来就对；复古感主嫌 = 无调参 yaml AE/AWB，待眼判复核）；**touch retrigger 地址不可知化**（cci 子总线编号跨 boot 漂移实证 0-002d/2-002d 同日两 boot；deferred 自愈 = 主机制 + 段尾 exit 0）→ failed=0 全清；**#139 + v96 + mu-r138-3f909a93 在机**，读回双对 ✓。相机 GUI 残面 = 色彩 yaml 候补 + 拍照落盘复测；详录 = experiment-log 一百二十八 → ）

## 工作态（2026-11-28 **GN5 主摄轮·宿主侧全案 ✅（备件态；上机/点亮挂用户在场窗）**：内核 **r146**（fork `b81e0caf59a1` = s5kgn5sp.c 50MP 主摄驱动 + **camss CPHY 分支移植**[marble 2.1.3 hwreg；可信度验证 = 其 DPHY 表与我在役 lane_regs_sm8550 逐值全等 = 同代硅] + DT GN5 节点/csiphy3 endpoint）+ ESP **v101**（裸 `cf012c0a`/gz `9977080f`）+ mu-r146-ed2754e4；verify 全绿（dtb 同源 70bdb6bd / ESP↔apk f28635e4 / 期望 #147）。stock 四件套 = res index 1 4080×3060 2PD@30 + csiphy3 CPHY + lane 0x210/0x2a + Datarate 5661696000 + settle 36；bin = g1 775 条纯直写（零 FIFO 窗）+ g15 1213 条 init 含 FW patch；**link_freq 语义钉死 = Datarate/2（Datarate = per-lane 线速率，3P9 标定法）**。构建插曲 = mirror/dl-cdn 间歇断四连（checksum 卡口）→ **http_proxy 注入 user manager 解**（代理节点切换后全量下载实证）。残件 = 上机窗（GN5 probe/cam-shot-rear + 闪光灯拼车点亮）→ ）

## 工作态（2026-11-27 **RPMH 收兵轮 + GUI 相机缓冲双修 ✅（相机线③ + 用户所见报错破案，同日多构建）**：内核 **r133**（fork `79a4a228c09d` = rpmh 超时收兵——`rpmh_write_batch`/`rpmh_write`/`rpmh_read` 超时后主动回收卡死 TCS（镜像 tx_done 序列 + req[] 先置 NULL 防迟 IRQ UAF），把「一次 RPM 不应答 → 全平台 icc 饥荒[UFS 冻结/sysrq-b 救砖]」降级为「一次 10s 停顿 + 相机打开报错」；死锁链源码级钉死 = bcm-voter AMC 提交超时留 TCS 占用 + `rpmh_rsc_send_data` 无限等 + `qcom_icc_bcm_voter_commit` 持 icc_lock；案发取证 = 11-22 boot -15 journal 尾段尽、栈面全靠源码重建）→ #134 上机 + **r136**（`CONFIG_CMA_SIZE_MBYTES` 回滚 32：512 尝试轮[r134/v93 上机 #135]实锤本平台早期分配窗放不下 = `cma: Failed to reserve 512 MiB`，32 = 恰卡 0xf0800000 缝隙的天然上限）+ **libcamera 99990.8.0-r2**（pmaports temp/libcamera 刷新上游 0.8.0 + 0003 补丁 = DmaBufAllocator 堆序 system 挪队首——原序首开即独占零回退，reserved=CMA 32MB 池 < SoftwareIsp 全分辨率输出缓冲 61.7MB = plasma-camera「configuration not valid」真凶；系统堆实测 61.7MB 健康，IOMMU 平台无需物理连续）+ ESP **v94**（裸 `6c1e000e`/gz `0700ce47`）上机（DTS 不变 ⇒ mu-r131 续用）→ GUI 复测战果 = experiment-log 一百二十七 → ）

## 工作态（2026-11-25 **电池遥修 + 蜂窝 UI/上游回归轮 ✅ + P3 蜂窝标准化加演 ✅（同日晚，无人值守→用户在场）**：内核 r132（fork `24df27f74fc4` SM8550 charge_count mAh→µAh ×1000 变体门控；**DTS 不变 ⇒ Mu 不重编**）+ ESP **v91**（裸 `b80fb8b2`/gz `db0ac0c8`，读回 ✓）双腿上机 **#133 实测**：`charge_counter=3,994,000 µAh`/`energy_now=17.58Wh` 修复实证 + upower 历史复活；充电阈值写读仍 0 = **firmware 域独立案**（非本连锁，TD-13 残面改判候补）。设备包 **r78→r81**：r78 = qrtr0 摘出 NM unmanaged（plasma-nm CellularModem 需 NM ModemDevice）+ cbnet/cmnet profile 入包 ⇒ UI 开关活/APN 可配；**P2 上游回归全通**（NM 拨号全链：MM bearer→qmapmux0.0 IP→表 1430 路由→ping/HTTP 实弹，"NM 不认 qmapmux"旧判词翻案 = r75 conf 才是 blocker）；**★单 call 域定谳**：mm-dial 占线时 NM 激活 = `call-already-present` 且带走旧 bearer（双死）⇒ 互斥；r79 = mm-dial BP 抓取修；**P3（用户拍板「跟着上游来」）= r80+r81：数据面交还 NM 标准形态**——profile autoconnect=true + mm-dial boot 退役[preset flip + retire-mmdial tmpfiles] + cell-switch 尾改 NM 跟卡 + **cell-mm-rescue oneshot**（补 mm-dial 内嵌 boot 救援的隐性依赖：MM×qcom-soc boot 竞速常态落 failed/power-off）；实验定谳：WiFi 掉线 NM 路由晋升主表 = failover 原生可用，DNS 断粮走 systemd 上游 FallbackDNS 兜底实证；reboot 全验：rescue 自启→NM 自连→ping -I 3/3 @39ms。移动卡 slot1 在网纯上游形态交回。叙事 = 执行卡 battery-cellular-ui-card-20261125；Release r131（Latest）不变 → ）

## 工作态（2026-11-24 **Release r131 已上线 Latest** = 8 件制：双 UI rootfs（plasma-mobile `b18a6be1` / phosh `fcd6c662`）+ mu `f51b3b09` + ESP v90 gz `037c8dfb`（CI 同号异字节；在机本地件裸 `6efc31e0`）+ fw r4 tarball `97d7b489` + linux r131 apk `7156e527` + upgrade-r131.zip + SHA256SUMS；CI run 45225314330。云构建三雷已清：systemd 262.2-r0 usrmerge 断包（上游 r2 自愈）/ Mu NuGet 对 runner 稳定失败（NuGet 缓存种子草稿 `mu-nuget-seed` + workflow `nuget_seed_tag`）/ Mu 分支被 UniXNU 接线污染（远端存档 `unixnu-wiring-20261030`，本地树 force 回主分支）。种子草稿 `fw-r4-seed`/`mu-nuget-seed` 保留供后续发布轮复用。叙事 = experiment-log 一百二十一 + 补记；以下为四件轮原始记录 → ）

| 件 | 版本 | sha8 | 刷写目标 |
|---|---|---|---|
| 内核 apk | 7.3.0_**rc6**-r**156**（11-28 出帧差分轮两连：r156 = CSID CSI2 RX capture ctrl 0x208 补写[CPHY_PKT_EN，stock ver2 语义；主线 gen3 从不写] + csiphy CPHY stock 写序[复位内写表+出复位最后+trio-status 检查，fork `c207e22049ae`]；r155 号段空缺[--bump 双跳]；r154 = CPHY datarate delta stock 2.5GSpS 真值[18 条错档修，marble≠本机，fork `e8e5ea1f7489`]；r152 = sy7808 mode 语义[2428a75ecc2f]；r151/r150 留档）（11-29 GN5 复活轮四连：r152 = **sy7808 mode 语义翻案**[torch=0x8/flash=0xC，133 REA 判词反了；0x05 bit7=LED3 使能 + 0x05[6:0]=LED3 电流；**torch/strobe 双 6/6 用户眼判收官**，fork `2428a75ecc2f`]；r151 = csiphy CPHY 时钟推导修复[link_freq/4 是 DPHY 数学 → CPHY 恒 400M stock 真值，`69028051d62b`] = STREAMON -22 墙破；r150 = **总线定谳[GN5 → cci0 m1，fork `2b96c39e4802`]** + sy7808 第三 sink 首修[`82bc774e018c`] = **GN5 ACK 实锤轮**；r149 及更早 = 上机窗四连留档[r146 驱动+CPHY+DT 首件 `b81e0caf59a1` / r147 settle 75ms+仪装 `1e9cf5bd4e30` / r148 vaf 轨判别 `6163116dfcf5` / r149 torch 修复 `17dd840af7e2`]；**11-29 上机 = #152 内核 + r151 模块全绿，apk 腿 --no-network**） | 在机 apk（模块文件 live） | 机上 apk add |
| ESP | **v108**（r156 内核腿，**11-28 上机 recovery_a，reboot 后 #157 实测 ✓**；裸 `2f4373cc` / gz `66233265`；v107 = r154 件留档[裸 dbffe96f，过机]；v106 = r152 留档[f864f6fe]；v105/v104 更早留档） | 2f4373cc（裸） | recovery_a |
| Mu 镜像 | **mu-r150-deff56b1**（GN5 复活轮 DT 件 = cci0 m1 总线修正，**在机 boot_b**，FdtBlob `d67dc98b` 与 r150 apk 同源[Mu 树 `dc9922ab`]；mu-r148-95f9c7d2 = 上一代留档；**读回 ✓ 限长截取对拍[boot_b = sde43，deff56b1 命中]**；r151 无 DT 变更免重编） | deff56b1 | boot_b |
| 设备包 / 固件包 | **r90**（11-28 flashlight 接线轮：+meizu-torch-mirror 两件[plasma glob 选灯唯一命中 pm8550 死通道 → 轮询守护镜像真灯；r91 = megapixels conf/Padding 余项]；r89 = 11-27 机上直装件收编——koko/gwenview/kalk/qrca + gnss-share 两件 + ofono + megapixels + i2c-tools/v4l-utils/strace + libcamera/libcamera-ipa 显式化；r88 = +xwayland 留档；r87 = dma_heap udev 规则[video 0660，用户会话 libcamera 全灭真凶④破案] + touch retrigger glob 化[cci i2c 编号跨 boot 漂移]；r86 = TD-10 去债留档；r85 = 启动序修复留档）/ **r4**（11-19，已随 r131 发布；11-27 随 r89 轮 --force 重打同内容） | 在机 apk live | 机上 apk add |
| libcamera | **99990.8.0-r2**（11-27：pmaports temp/libcamera 刷新上游 0.8.0 + 0003 system-heap-first 补丁 = GUI 相机缓冲真凶修复） | 在机 apk live | 机上 apk add |
| rootfs | **仓内回程件 meizu-meizu20-r138-plasma-mobile.img.gz**（11-27 一百三十重打版：内核 r138 + 设备包 r89 + **hexagonrpcd 0.4.0-r8**[r9 孤儿坏件清除后] + libcamera r2 + 直装收编 + edge 基础包当日态含 webengine 6.140.0-r3[用户人肉下载入本地仓]；裸 4979687424B / gz 1242737060B，sha256 `ec969644…`，gzip -t + debugfs 全量版本对拍过；本地裸件 `meizu-meizu20-plasma-mobile-local.img` 免解压直刷；⚠旧 gz sha 040e6437 = **含毒 r9 已作废勿刷**）｜ Release 面 = r131 双 UI（plasma `b18a6be1` / phosh `fcd6c662`，2026-11-24 上线；本 gz 为下一 Release 的 plasma rootfs 天然候选） | ec969644（gz） | userdata |
| 上机期望 | `uname -v` → **#157**（**11-28 r156 实测 ✓**：#157 + 读回 2f4373cc 精确命中 + failed=0 + GN5 ACK boot 期原生 + 3P9 满帧 4/4 回归 ✓：v106 ESP + r152 模块全同步 + failed=0 + 1334 包 + GN5 ACK boot 期原生 try0 ×3 连验）+ CMA 池 32MB + libcamera 99990.8.0-r2 + hexagonrpcd **0.4.0-r8** + `/dev/dma_heap/*` = root:video 0660 + IPA `146a8000 direct` + **GN5 面（复活轮 ✅ ACK 达成）**：boot 期原生 `identify try 0: ret=0 val=0x8e5` 一次命中[cci0 m1；OF_FULLNAME ac15000/i2c-bus@1] + media 图三传感器单链接 + **残墙 = MIPI 零包**（STREAMON 干净上电 400M/400M + CPHY settle36 全 stock，csid0 IRQ 仅 +1/流边界；GD2 同类深墙，下轮差分 = stock ACQUIRE→START_DEV 时间线）+ **闪光灯面**：torch 第三 sink 已修（0x05 bit7 + reg5 电流码；6 灯待用户眼判）+ ⚠GN5 probe 失败类回归教训：任一传感器节点 probe 硬失败 = 全图零链接（camss notifier 全有全无律，GUI 相机失明） | — | — |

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

## 发布面现役产物（2026-10-21 @ r91；= Release r91 已发布 Latest；CI run 39511226412；发布真值 = CI SHA256SUMS）

| 件 | 版本 | 发布件 sha8 | 刷写目标 |
|---|---|---|---|
| 内核 apk | 7.3.0_rc6-r**91**（**7.3 stable 重放轮**：99 提交零冲突；内核 release=**7.3.0**） | d2f0c51b（CI）/ df13faa6（本地同轮件，异字节） | 机上 apk add |
| 设备包 apk | 1-r**63**（depends +iio-sensor-proxy 闭合；waydroid 五件/flatpak 商店 r61-r62 起全继承） | 2013b691（本地构建补传件，在机实装 RC=0） | 机上 apk add |
| 固件 tarball | r3（零改动，与 r72 原件同串） | 29c1ee88 | — |
| Mu 镜像 | **mu-r91-350386e0**（DTS = FdtBlob c061acd9 同源，CI 构建） | 350386e0 | boot_b |
| ESP | **v71**（r91 内核腿；同号异字节：CI gz `f08139e3`[发布件] / 本地 gz `6fe7811a`[裸 0a102220，**#92 在机件**]；CI 内 verify[4] 配对 ✓） | f08139e3（CI 发布件） | recovery_a |
| rootfs 镜像 | r91 同轮（--single-partition；内含 r91 + device r63 + fw r3 + **iio fork r3** + waydroid 五件 + flatpak 商店；phosh） | 29490177（875.8MB，`meizu-meizu20-r91-phosh.img.gz`） | userdata |
| 升级包 | upgrade-r91.zip = 内核 apk + ESP v71 + UPGRADE.md | a05d57f1 | 升级腿 |

**Release r91 = <https://github.com/RiverKawa271828/nura-meizu-m2381/releases/tag/r91>**（2026-10-21
上线 Latest；8 件 = 直刷三件 + 固件 tarball + apk 两件[内核 CI/设备本地补传] + upgrade zip + SHA256SUMS；
**验收口径 = 用户令直发[全量下载回读豁免]**：CI 内建上传字节数逐件对拍 ✓ + 生成时 gzip -t + CI verify 全绿
[[1] DTB≡c061acd9 / [4] ESP↔apk 配对 / [5] 期望 #92] + CI 日志证据[iio fork 预编 01:10 → device r63
01:13[depends 闭合取 fork]→ rootfs r91-phosh 01:21 顺序链]；rootfs debugfs 内容级未回读[豁免]）。
**回退配对**：r87 + v68 + device r62（#88 实机绿，10-14 两轮）；再退 r84 + v65（未删）。

期望 uname：`7.3.0_rc6-r91` → **#92**（10-21 深夜本地件双腿升级实测 ✓，读回 0a102220 对；CI 件同源异字节同 #92）。

## 回滚锚（已删，2026-10-13）

> 2026-10-11 起锚三件不随 Release 发布；**2026-10-13 用户拍板：T 时代旧版 bug 太多，
> 不再回滚——本地锚三件（t-b2 d4928661 / esp-v4d 3b106f07 / mu-r57 4640ebb5）与
> `rollback.sh`、config.sh ANCHOR_* 一并删除**。
> 救砖路径唯一 = 重刷现役三件（flash-batch.sh + r84 rootfs，见 FLASHING §6 阶梯）。
> 当前时代的次级回退对（手动刷，文件在仓：`artifacts/mu-r64-686a4c0f.img` +
> `artifacts/esp-recovery-v46.img.gz`（裸 0d4796ed）+ device r51）。

## 已知非回归失败（首 boot 看到**不用慌**；=（八十七）phosh r84 实测清单）

| 现象 | 形态 | 定性 |
|---|---|---|
| **首 boot 三 unit failed**（meizu-dsp-mount / qbootctl / qbootctl-meizu） | `systemctl --failed` 3 件：「no dsp partition found」/「Failed to open bootdev dir」 | **全新刷写 userdata 后首 boot 独有竞态**：units 跑早于块设备枚举；boot-2 起全自愈 failed=0 + qbootctl 正常重标（10-14 CI rootfs 首刷实测）。传感器首 boot 缺 /mnt/dsp 一次，`systemctl start meizu-dsp-mount` 即补。OSK Stevia 同型（×6 败后 Started 收敛，锁屏可用）。候补修 = 三 unit 排序加固 |
| journal 早期时间戳 | 标着旧日期（如 Oct 06） | **rtc1 旧值未同步**：NTP 前内核时钟 = RTC 存值，早期日志全错标；勿当旧 boot 日志读。WiFi+NTP 后恢复；写回闭环待复验 |
| DPU「no encoder found for crtc 0」 | *ERROR* ×2-3 条，仅 boot 早期 | 窗口性噪音：面板 cold-enable restart 自愈窗口撞上合成器 vblank 请求（dpu_crtc.c:192/282）；运行期零刷，勿追 |
| a740_sqe.fw | failed with error -2 | 假警报（27s 后重试成功；silime 时代已定性） |
| pmic-spmi 0-0c/0-0d | probe failed -5 | 在册已知（多轮 boot 一致，无功能影响） |
| 应用商店「系统升级」提示 | 显示快照版本串如 v20260805-… | UI 噪音：滚动发行版无 distro upgrade，商店列不出（journal: failed to get upgrades），快照标签 vs edge 的版本串观感差；apk 实测升级/降级候选均 0。**忽略之，系统升级只走 UPGRADE.md** |
| **首会话（向导期）SIM 页「选择配置」点击无响应；走完向导进桌面后顶部白块遮挡 + 触摸不动** | plasma-mobile 6.8.3 × KF6 6.32 组合的首启会话缺陷（11-27 一百三十实测：plasma 栈与旧机同为 6.8.3 无更新可升；锁屏输入正常 = 输入链没病；NM 蜂窝数据全程自动连接正常 = 功能没病） | **走完向导后重启会话即愈**：`systemctl restart plasma-mobile.service`（若新会话起不来 = 旧 ksmserver/kwin 残留占 wayland-1，stop 服务 + kill -9 user 会话 kwin_wayland/plasmashell/ksmserver/startplasma 残件再 start）。向导 done 后重启预期不再复发；SIM 配置日常走「设置」页（NM 链路健康） |
| **modem-gnss.service 每 30s 失败一次（Restart=on-failure 环）** | pmOS 上游「定位引擎配置」oneshot 撞我方 modem PDS 固件闸门（引擎锁可设 / NMEA 设置 NotSupported 94 → exit 1）——GNSS 定位本身 = 大后期档（GeneralError 46 家族；复燃靶 = 取证轮 mQmiMask 0x71220e060a24b） | **用户拍板不处置**（一百三十：之后本来就是要修的）；本机已掩蔽（可逆，`systemctl unmask modem-gnss && systemctl restart modem-gnss` 还原）——掩蔽只静音刷屏，不挡复燃修复 |
| **自动亮度开关打开后无效果** | plasma-settings 把 `autoBrightnessCurve` 写进 kwinoutputconfig.json，但 kwin 6.8.3 不在线应用该键（100 次会话内唯一一次设置 = 一次性坑） | **重启会话（或 reboot）后即生效**——ALS 链路健康（net.hadess.SensorProxy lux 实时读数走 ADSP/SSC 通道），无需任何修复 |
| **mm-dial.service boot-1 失败一条（boot-2+ 不再出现）** | chroot 烤链残留：r75 时代 preset=enable 把 /etc wants 链接烤进复用 rootfs chroot → 新镜像 boot-1 事务先于 tmpfiles 排队 → boot-1 拉起一次（单 call 域下 NM 赢，mm-dial FAIL 留痕）；tmpfiles retire-mmdial 清链后 boot-2+ 干净 | **不处置**（boot-1 噪音自愈）；rootfs chroot 清烤链挂候补小件（下次动 chroot 时顺手） |

（历史行留档：rmtfs activating / uim-selection start-limit-hit = 蜂窝用户态在役时代现象，
现役 rootfs 蜂窝摘除态 + 未装四件套时不见；postmarketos-zram-swap failed 仅 r<60 内核，r60 起修复。）

## 通道速查

- root devshell：`tools/devsh.py`（NCM + nc :23）｜ ssh：`user@172.16.42.1` / 1234 / root 走 `sudo`（密码 1234，本机无 doas）
- 软进 fastboot：`systemctl reboot --reboot-argument=bootloader`（18d1:d00d）
- 宿主长构建：systemd-run（脚本已内置；K30 已退役，work dir 独占，防本机并发即可）

## 历史轮次

r61 首航（10-06）→ r63/r64 录音轮 → r65 pm8008 → r66 fsa4480 摘除（10-07，首个 Release）→
r72 首传半截流撤回（10-08，教训入流程）→ r80 async flip + uhid（10-11，Release 上线）→ r84 phosh 首个 phosh 发布面 + r66 删除（10-12，专注 phosh 拍板）→
r85 waydroid netd 策略路由 v4 半层（10-13，config-only）→ r86 v6 补全（IPV6_MULTIPLE_TABLES/SUBTREES，
上机四连通）→ **r87 waydroid 预装 + phosh 商店 flatpak + 摘 discover（10-14，CI 云构建 #22 首发轮，
Release 上线 Latest；未发布代次 r85/r86 随本记录在案）**；
逐轮产物/sha 明细见 git log。ESP 自 v47 起仓内 gz 化（v43–v45 裸镜像已退役出史）。
