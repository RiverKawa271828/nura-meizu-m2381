# tools/audio — 音频轮仪器与素材（2026-11-30 立）

| 文件 | 用途 |
|---|---|
| `mic-probe.sh` | **设备侧**探针（收官版）：钉生产单采集链（VA DEC0=VA_DMIC / DMIC MUX0=DMIC1 / vol 90 / AIF1_DEC0=on / MM3 mixer）+ `arecord hw:0,2` + 样本统计。判据只认样本非零（WAV 满长不算）。 |
| `tplg-build.sh` | **宿主侧**拓扑构建：m4 展开 → base64 推机 → 机侧 `alsatplg` 编译 → 拉回 bin + roundtrip + intf 对拍。（宿主机常缺 alsatplg，设备必带） |
| `meizu20.m4` | **生产拓扑源**（= device r98 出包 `MEIZU20-tplg.bin` 之源，sha256 `4f1f5efd…`，10956B）。图：MM1→SEC_MI2S（CS35L45×2）+ MM3←TX3 BE（codec = VA 宏 DMIC，设备子图 intf `VA/TX0`）；MM2/RX0/MM4 死图已删。上游依赖 = audioreach-topology pin `b4c1510`（树在 `meizu20-m1/audio-topology/`）。 |
| `MEIZU20-tplg-r98.bin` | **生产 tplg 现役件**（sha256 `4f1f5efd…`，10956B；装机路径 `/usr/lib/firmware/qcom/sm8550/MEIZU20-tplg.bin`；device r98 出包，r99 沿用——内容未变）。2026-12-01 复核：用本目录 `meizu20.m4` 在机侧 `alsatplg` 重建，sha 逐字节相同。换 tplg 后**必须 reboot**（rebind 路径结构性坏，见坑册 5）。 |

历史排除法素材（r93 双链 bin、va-intf 替身 m4）已归位
`docs/archive/audio-tplg-exclusion-20261201/`（含结论与复现命令）。

外部配方参照：`docs/ref/shum-elli-HiFi-mic.conf.snippet`（shum-elli/meizu20-linux 的 UCM2 Mic
SectionDevice —— 其 mic 修复是「设备出现」级[SteamOS 缺 conf.d 软链接]，**非出声级**；
该 snippet 仅作 P2 UCM2 重写的结构模板；其 cset 指向 VA 域，与我方收官形态一致
（Mic1/Mic2 = VA DEC0/DMIC mux，device r99 已按上游 pattern 落地）。

## 沿用的坑册（本轮实证）

1. **样本统计是唯一判据**：`arecord` 返回 0 且 WAV 满长 ≠ 有声音。
2. **MM3 连接控件**设 `1`；cget 显示 `on,off` 是正常态（route.sh 播放同族参照）。
3. **XX_DECn Volume 是带 mute 的 dB 控件**（-84dB 起），零值即静音 → 设 90。
4. **arecord 必须 `-c 2`**（`-c 1` 报 Channels count non available）。
5. **不能 unbind/rebind sound 卡替代 reboot**：拓扑重载路径会让 MM1 pcm 都 -22
   （结构性，11-30 实证）——换 tplg 一律 reboot。
6. **读 tx 宏 regmap debugfs 流窗**：`/sys/kernel/debug/regmap/6ae0000.codec-tx_macro/registers`
   的 `0xC0-0xCC`（SWR_DMICn_CTL）流中显示 `XXXXXXXX` = 不可读（volatile/mark_dirty 待解）
   ——该宏已不在卡内，仅作 WCD/通话链复燃时的参考。
7. **devsh 长链吞尾 / 卡移除时会话死**：关键命令分步跑，长任务后台 + 落盘再拉。
8. **开机后首次 arecord 可能 EBUSY**（wireplumber/PA 正在枚举设备，PCM 处于瞬时占用）；
   `pcm2c/sub0/status` = `closed` 时重试一次即通，不是驱动/拓扑故障（2026-12-01 实测）。
