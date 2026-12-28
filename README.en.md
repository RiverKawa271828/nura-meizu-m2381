# Nura on the Meizu 20

[中文](README.md) · [Download images](https://github.com/RiverKawa271828/nura-meizu-m2381/releases/latest) · [Flashing guide](docs/FLASHING.md) · [Image manifest](MANIFEST.md)

This Linux port targets the Meizu 20 (m2381, Snapdragon 8 Gen 2). Mu-UEFI boots a mainline Linux fork with Nura (postmarketOS edge) and Plasma Mobile by default. This repository contains the build, flashing and verification scripts.

**r206 · Linux 7.4 · Plasma Mobile / Phosh** — This page describes the current source tree. Check [Releases](https://github.com/RiverKawa271828/nura-meizu-m2381/releases) for available images and matching files.

## Risks and recovery

Testing covers an unlocked m2381 with Flyme 12.6.0.0A and slot b active. **Flashing userdata erases all data. Writing the wrong partition can leave the phone unbootable.** Back up first. Use at your own risk. See [section 6 of the flashing guide](docs/FLASHING.md) for Nura recovery. Restoring Flyme requires a separate factory image.

## Installation

1. Follow the [flashing guide](docs/FLASHING.md) to check the model, active slot and fastboot connection. Download Mu, the ESP, one desktop image and `SHA256SUMS` from the same release. Verify before decompressing.
2. Stay with the phone and follow the guide for each write and readback. Mu goes to `boot_b`, the ESP to `recovery_a` and the root filesystem to `userdata`. Never mix files from different builds.
3. Sign in as `user` with password `1234` and change it promptly. Check the kernel build number against the release notes with `uname -v` and complete the first-boot checks. Check the [upgrade restrictions](docs/UPGRADE.md) before changing versions.

## Hardware support

Results include updates tested on the phone before integration. See the [manifest](MANIFEST.md) for clean-install results and [known issues](docs/TECH-DEBT.md) for pending checks.

| Feature | Status | Tested scope and limits |
|---|---|---|
| Display | Working | OLED, 60–144 Hz modes, backlight and automatic brightness |
| Touch | Working | Goodix touchscreen |
| Double-tap wake | Working | Toggle in Plasma shell settings |
| GPU acceleration | Working | Adreno 740, Mesa freedreno, KWin compositing and UBWC |
| Wi-Fi | Working | 2.4 / 5 GHz and WoWLAN |
| Bluetooth | Working | Audio output and BLE input devices |
| Cellular data and SMS | Working | 5G registration, automatic data, SIM switching and SMS. Carrier support varies |
| Voice calls | Working | Two-way audio, speaker switching, mute sync and playback after calls |
| Charging and fuel gauge | Working | USB PD, charge and capacity reporting |
| Speakers | Partial | CS35L45 protection active. Damage to the test phone’s right speaker limits quality assessment |
| Earpiece | Partial | Calls work. Protection limits media volume |
| Recording and microphones | Working | Selectable Mic1 / Mic2 with dual mono, no simultaneous independent capture |
| Video decoding | Working | Automatic Iris H.264, HEVC, VP9 and AV1 decoding on synthetic clips up to 4K60 |
| Video encoding | Partial | Iris H.264 and HEVC tested on short 4K60 clips. Sustained recording and screen capture untested |
| GN5 main camera | Working | Capture verified. Repeated near/far autofocus tests pending |
| 3P9 wide camera | Working | Preview and capture verified |
| GD2 front camera | Working | GRBG, indoor capture verified |
| 5E9 depth camera | Working | GBRG, indoor curve tested. Lower saturation than the main camera |
| Torch and flash | Working | SY7808 with Plasma quick toggle |
| LED ring | Working | Boot animation, breathing, chase, dice and shake effects |
| Sensors and rotation | Working | SSC sensors and automatic rotation |
| Proximity | Partial | SSC works. Plasma Dialer 6.8.4 lacks in-call proximity blanking. No under-display ToF |
| GNSS and compass | Working | Outdoor fixes, satellites used per constellation, compass and level |
| Haptics | Working | AW8697 with system feedback |
| Fingerprint | Working | QFS4008 enrollment for both thumbs, Plasma unlock and toggle |
| NFC | Partial | Toggle, card type and UID verified. Physical NDEF tags and repeat detection pending |
| Infrared transmitter | Working | Toolbox Morse sender, SOS pattern observed |
| USB networking | Working | NCM debugging and file transfer |
| USB-C OTG | Working | USB mass storage |
| Suspend and wake | Partial | s2idle works. Resets on unplug and an idle wake failure have been observed |
| zram | Working | Kernel package includes zram and zsmalloc |
| Docker | Working | Daemon and containers tested |
| Waydroid | Experimental | Tested on an earlier image, not preinstalled |
| WCD9385 / SoundWire | Unsupported | Disabled in factory configuration, no analog audio path |
| DisplayPort output | Unsupported | FSA4480 absent on this board |
| MPM / AOSS deep sleep | Unsupported | Uses s2idle instead |
| UWB | Unsupported | NXP SR100 driver integration pending |

The phone has no 3.5 mm jack or SD card slot.

## Development

Start with the [build pipeline](docs/PIPELINE.md) and [boot design](docs/DESIGN.md). [config.sh](config.sh) tracks paths and versions. The pipeline lists the required firmware and device input archives and how to verify them.

[Kernel](https://github.com/RiverKawa271828/linux-mobile-ports) · [Mu](https://github.com/RiverKawa271828/Mu-Silicium) · [Device binaries](https://github.com/RiverKawa271828/Device-Binaries) · [pmaports](https://github.com/RiverKawa271828/pmaports) · [Toolbox](https://github.com/RiverKawa271828/meizu20-tools) · [GPLv3](LICENSE)

## Acknowledgments

Thanks to [Project Silicium](https://github.com/Project-Silicium/Mu-Silicium) and [silime](https://github.com/silime/linux) for boot and kernel work, [shum-elli](https://github.com/shum-elli/meizu20-linux), [UniXNU](https://github.com/UniXNU/QcomBaseband) and [leluo123](https://github.com/leluo123/m2468-mainline) for cellular research, and [meizu20-m2381](https://github.com/meizu20-m2381) and [meizu-m2381](https://github.com/meizu-m2381) for device references.
