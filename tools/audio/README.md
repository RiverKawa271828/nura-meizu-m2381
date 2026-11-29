# tools/audio — 音频轮仪器与素材（2026-11-30 立）

| 文件 | 用途 |
|---|---|
| `mic-probe.sh` | **设备侧**探针：钉 TX/VA 采集链 + 采集 + 样本统计 + 采集中密集采样 `state`/`hw_ptr`。判据只认样本非零（WAV 满长不算）。 |
| `tplg-build.sh` | **宿主侧**拓扑构建：m4 展开 → base64 推机 → 机侧 `alsatplg` 编译 → 拉回 bin + roundtrip + intf 对拍。（宿主机常缺 alsatplg，设备必带） |
| `meizu20.m4` | **生产拓扑源**（= 随 device r93 出包的 `MEIZU20-tplg.bin` 之源）。图：MM1→SEC_MI2S（CS35L45×2）+ MM3←TX3（RXTX/TX3，tx 宏 mic）+ MM4←VA/TX0（VA 宏）；MM2/RX0 死图已删。上游依赖 = audioreach-topology pin `b4c1510`（树在 `meizu20-m1/audio-topology/`）。 |
| `MEIZU20-tplg-r93.bin` | 生产 tplg 现役件留档（sha256 `792904d6…`；装机路径 `/usr/lib/firmware/qcom/sm8550/MEIZU20-tplg.bin`）。换 tplg 后**必须 reboot**（rebind 路径结构性坏，见坑册 5）。 |
| `meizu20-test-va-intf.m4` | **排除法素材**：MM3 设备图 intf 改 `LPAIF_INTF_TYPE_VA/CODEC_INTF_IDX_TX0` 的替身变体（其余与生产 `meizu20.m4` 一字不差）。2026-11-30 用它排除「DSP intf」嫌疑（仍 -EIO）。做新二分时可仿此形态做单变量变体。 |

外部配方参照：`docs/ref/shum-elli-HiFi-mic.conf.snippet`（shum-elli/meizu20-linux 的 UCM2 Mic
SectionDevice —— 其 mic 修复是「设备出现」级[SteamOS 缺 conf.d 软链接]，**非出声级**；
该 snippet 仅作 P2 UCM2 重写时的结构模板，且其 cset 指向 VA 域[旧链]，我方须改到 TX 宏图位）。

## 沿用的坑册（本轮实证）

1. **样本统计是唯一判据**：`arecord` 返回 0 且 WAV 满长 ≠ 有声音。
2. **MM3/MM4 连接控件**设 `1`；cget 显示 `on,off` 是正常态（route.sh 播放同族参照）。
3. **XX_DECn Volume 是带 mute 的 dB 控件**（-84dB 起），零值即静音 → 设 90。
4. **arecord 必须 `-c 2`**（`-c 1` 报 Channels count non available）。
5. **不能 unbind/rebind sound 卡替代 reboot**：拓扑重载路径会让 MM1 pcm 都 -22
   （结构性，11-30 实证）——换 tplg 一律 reboot。
6. **读 regmap debugfs 流窗**：`/sys/kernel/debug/regmap/6ae0000.codec-tx_macro/registers`；
   `0xC0-0xCC`（SWR_DMICn_CTL）流中显示 `XXXXXXXX` = 不可读（volatile/mark_dirty 待解）。
7. **devsh 长链吞尾 / 卡移除时会话死**：关键命令分步跑，长任务后台 + 落盘再拉。
