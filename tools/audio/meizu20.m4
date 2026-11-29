# SPDX-License-Identifier: BSD-3-Clause
# Meizu 20 (m2381, SM8550) AudioReach topology — minimal bring-up set.
#
# Graph coverage (音频轮 2026-11-30 stock 真值表):
#   MultiMedia1 -> SEC_MI2S_RX        (CS35L45 x2: SPK@0x31 / RCV@0x30, i2c10)
#   MultiMedia3 <- TX_CODEC_DMA_TX_3  (TX 宏 PDM mic = stock 通话采集链, RXTX TX3)
#   MultiMedia4 <- VA_CODEC_DMA_TX_0  (VA 宏低功耗 mic, VA TX0)
#   （MM2/RX0 死图已删：wcd938x stock 全禁无耳机路径，无 DTS 链的图会让
#    MM2 pcm 创建 -22 且整卡 probe 失败——11-30 上机实证）
#
# Naming contract (do not "fix" either side):
#   - BE DAPM widget for the I2S link = "Secondary MI2S Playback"
#     (= kernel q6dsp-lpass-ports.c stream_name for SECONDARY_MI2S_RX;
#     DEVICE_SG_ADD name `Secondary' + $2 MI2S Playback template).
#   - Mixer kcontrol = "SECONDARY_MI2S_RX Audio Mixer" + MultiMedia1 item
#     (template bakes the internal route to "<BE_ID> Audio Mixer" - the
#     name is NOT free-form). UCM is the other half of this contract
#     (device package HiFi.conf cset lines).
#
# The trailing `110000' on every stream SG = LPASS_VER_COMPAT for this
# firmware generation: it flips container capability to the generic
# container (APM_CONTAINER_TYPE_ID_GC 0x0B001001). Kernel passes the
# value through verbatim; Meizu ADSP (kailua) does not take the legacy
# container form. Same knob liuqin (sm8475) needs.
#
# Build (see docs/meizu20/experiment-log.md 第2轮节):
#   m4 -I audioreach-topology meizu20.m4 > meizu20.conf
#   alsatplg -c meizu20.conf -o MEIZU20-tplg.bin
#   alsatplg -d MEIZU20-tplg.bin -o roundtrip.conf   # + grep asserts
# Kernel requests: qcom/sm8550/MEIZU20-tplg.bin
# (sc8280xp.c driver_name="sm8550" x DTS model="MEIZU20")
#
# audioreach-topology pin: b4c1510 (linux-msm, 2026-09 researched;
# copy kept beside this file for byte-stable rebuilds).

include(`audioreach/audioreach.m4')
include(`audioreach/stream-subgraph.m4')
include(`audioreach/device-subgraph.m4')
include(`util/route.m4')
include(`util/mixer.m4')
include(`audioreach/tokens.m4')
#
dnl Playback MultiMedia1 -> SEC_MI2S_RX (CS35L45 SPK/RCV)
STREAM_SG_PCM_ADD(audioreach/subgraph-stream-vol-playback.m4, FRONTEND_DAI_MULTIMEDIA1,
	`S16_LE', 48000, 48000, 2, 2,
	0x00004001, 0x00004001, 0x00006001, `110000')
dnl Capture MultiMedia3 <- TX_CODEC_DMA_TX_3 (TX macro PDM mic, stock 通话链)
dnl Capture MultiMedia4 <- VA_CODEC_DMA_TX_0 (VA macro low-power mic)
STREAM_SG_PCM_ADD(audioreach/subgraph-stream-capture.m4, FRONTEND_DAI_MULTIMEDIA3,
	`S16_LE', 48000, 48000, 1, 2,
	0x00004003, 0x00004003, 0x00006020, `110000')
STREAM_SG_PCM_ADD(audioreach/subgraph-stream-capture.m4, FRONTEND_DAI_MULTIMEDIA4,
	`S16_LE', 48000, 48000, 1, 2,
	0x00004007, 0x00004007, 0x00006060, `110000')
dnl 【音频轮 11-30：MM2/RX0 死图删除——wcd938x stock 全禁（无耳机路径），
dnl DTS 无对应 dai-link ⇒ 卡重探时 MM2 pcm 创建 -22 整卡失败（上机实证）】
dnl Secondary MI2S Playback device SG (widget name must stay `Secondary')
DEVICE_SG_ADD(audioreach/subgraph-device-i2s-playback.m4, `Secondary', SECONDARY_MI2S_RX,
	`S16_LE', 48000, 48000, 2, 2,
	LPAIF_INTF_TYPE_LPAIF, I2S_INTF_TYPE_SECONDARY, SD_LINE_IDX_I2S_SD0, DATA_FORMAT_FIXED_POINT,
	0x00004004, 0x00004004, 0x00006030, `SECONDARY_MI2S_RX')
dnl TX3 capture device SG (TX macro PDM mic, stock 通话链)
dnl 【2026-11-30 音频轮定谳翻案：intf 复归 RXTX TX3。A0 时代改 VA/TX0 是在
dnl 「DTS=TX3 口 + va macro」混搭语境下的补偿——真形态 = TX3 口 ↔ tx macro
dnl （stock tx_dma_tx3 dai-link + 129 通话 TX DMIC MUX1/2 活体）。
dnl VA/TX0 域改由 MultiMedia4 独立图承担（VA_CODEC_DMA_TX_0=110）。】
DEVICE_SG_ADD(audioreach/subgraph-device-codec-dma-capture.m4, `TX_CODEC_DMA_TX_3', TX_CODEC_DMA_TX_3,
	`S16_LE', 48000, 48000, 1, 2,
	LPAIF_INTF_TYPE_RXTX, CODEC_INTF_IDX_TX3, 0, DATA_FORMAT_FIXED_POINT,
	0x00004006, 0x00004006, 0x00006050)
dnl VA TX0 capture device SG (VA macro low-power mic)
DEVICE_SG_ADD(audioreach/subgraph-device-codec-dma-capture.m4, `VA_CODEC_DMA_TX_0', VA_CODEC_DMA_TX_0,
	`S16_LE', 48000, 48000, 1, 2,
	LPAIF_INTF_TYPE_VA, CODEC_INTF_IDX_TX0, 0, DATA_FORMAT_FIXED_POINT,
	0x00004008, 0x00004008, 0x00006070)
dnl
dnl Mixer kcontrols — naming is a CHAIN constraint: the device subgraph
dnl template bakes an internal route "deviceN.logger1 -> <BE_ID> Audio
dnl Mixer", so the mixer widget MUST be named "<BE_ID> Audio Mixer"
dnl (template-native). UCM cset lines are the matching other half
dnl (device package HiFi.conf): 'SECONDARY_MI2S_RX Audio Mixer MultiMedia1'.
STREAM_DEVICE_PLAYBACK_MIXER(SECONDARY_MI2S_RX, ``SECONDARY_MI2S_RX'', ``MultiMedia1'')
STREAM_DEVICE_PLAYBACK_ROUTE(SECONDARY_MI2S_RX, ``SECONDARY_MI2S_RX Audio Mixer'', ``MultiMedia1, stream0.logger1'')
STREAM_DEVICE_CAPTURE_MIXER(FRONTEND_DAI_MULTIMEDIA3, ``TX_CODEC_DMA_TX_3'')
STREAM_DEVICE_CAPTURE_ROUTE(FRONTEND_DAI_MULTIMEDIA3, ``MultiMedia3 Mixer'', ``TX_CODEC_DMA_TX_3, device120.logger1'')
STREAM_DEVICE_CAPTURE_MIXER(FRONTEND_DAI_MULTIMEDIA4, ``VA_CODEC_DMA_TX_0'')
STREAM_DEVICE_CAPTURE_ROUTE(FRONTEND_DAI_MULTIMEDIA4, ``MultiMedia4 Mixer'', ``VA_CODEC_DMA_TX_0, device110.logger1'')
