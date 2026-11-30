# 音频 P1.5 拓扑排除法素材（2026-11-30，已收官归档）

本目录 = 录音墙排查阶段的**单变量替身变体与历史 bin**，仅考古用。
现役生产件不在这里 → `tools/audio/meizu20.m4` + `MEIZU20-tplg-r98.bin`
（sha256 `4f1f5efd…`，10956B；与 device 包 `MEIZU20-tplg.bin` 逐字节相同）。

| 文件 | 内容 | 结论 |
|---|---|---|
| `MEIZU20-tplg-r93.bin` | r93 双链版（15900B，sha256 `792904d6…`）：MM3→TX3（设备子图 intf RXTX/TX3）+ MM4→VA_CODEC_DMA_TX_0 独立图 | 历史留档，**勿装机**；双链/MM4 图在 12-01 单链收官后已删 |
| `meizu20-test-va-intf.m4` | 11-30 排除法替身：仅把 MM3 设备子图 intf 改成 `LPAIF_INTF_TYPE_VA / CODEC_INTF_IDX_TX0`，其余与当时生产 m4 一字不差 | 当时仍 -EIO ⇒ 证明「intf 不是那轮墙的根因」（墙在 TX 宏时钟域）；后续 12-01 单链方案 intf 仍必须是 VA/TX0 |

## 背景（一句话）

11-30 的墙 = TX 宏 PDM 时钟（`SWR_DMICn_CTL` bit0 从不使能）；intf 替身实验排除了
DSP 接口嫌疑。12-01 定谳 mic 真形 = **VA 宏 codec + TX3 BE 名 + 拓扑设备子图
intf VA/TX0 + 2.4MHz PDM 时钟**（stock 录音值），600kHz 全零、2.4MHz 出真样本。

## 复现生产 bin

```sh
# 机上需 alsatplg（设备必带；宿主常缺）——
OUTBIN=/tmp/MEIZU20-tplg.check.bin OUTRT=/tmp/rt.conf \
  bash tools/audio/tplg-build.sh tools/audio/meizu20.m4
# 期望 sha256 前 8 位 = 4f1f5efd（2026-12-01 复核通过）
```
