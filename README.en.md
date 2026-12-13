# nura-meizu-m2381 — Nura (postmarketOS) on Meizu 20

> One line: a complete port of **Nura (postmarketOS edge + mainline Linux)** to the
> **Meizu 20 (m2381 / SM8550 / kalama)** — where the sources live, which tool builds
> which image, which partition each image flashes to, and how to roll back.
>
> Project started: **2026-09-20** (Meizu 20 line opened); first milestone 2026-09-29 —
> pmOS booting end-to-end on the standard UEFI chain.
>
> 中文版：[README.md](README.md) ｜ Detailed flashing guide (docs/) is currently Chinese-only.

## Disclaimer & rescue (read before flashing)

- **Disclaimer**: this project is provided as-is. Flashing system partitions carries a
  real risk of **bricking and total data loss**; unlocking the bootloader has security
  and warranty implications. The only validated baseline is **Flyme 12.6.0.0A + slot b**;
  any other firmware version is unverified. Read [docs/FLASHING.md](docs/FLASHING.md)
  (Chinese) end to end before touching anything — you flash at your own risk, and the
  authors are not liable for any damage or data loss.
- **Rescue = reflash the same release**: if a flash goes wrong and the device won't boot,
  re-flash the three images from the same Release via fastboot (all verified-good current
  files; recipe: FLASHING §6). Historical rollback anchors are no longer published with
  releases as of r84; EDL flashing remains a last-resort channel out of scope for this
  project.
- **This project never returns you to stock**: every image belongs to this project's own
  chain (Mu-UEFI firmware + ESP + pmOS rootfs); the stock layers (XBL / ABL / Flyme
  inside super) are never touched and never restored. Returning to stock Flyme requires
  the official full firmware package via the vendor channel — out of scope here.

## Quick start

The image = **Nura (postmarketOS edge) + the plasma-mobile desktop** (default UI), a
complete system out of the box: the kernel and device packages are baked into the
rootfs. Log in as `user`, password `1234` (use `sudo` with the same password for root).
The Release also ships a **phosh rootfs** (dual-UI release, same round, interchangeable).

**Path A: download & flash (recommended, no build needed)** — grab the three images
(boot + recovery + rootfs; current Release = r184) and `SHA256SUMS` from the GitHub
Release, gunzip the two `.gz` files, then four commands:

```bash
sha256sum -c SHA256SUMS                          # all OK before continuing
fastboot flash boot_b      mu-r184-cc32bfb8.img                 # Mu-UEFI firmware (device tree baked in)
fastboot flash recovery_a  esp-recovery-v136.img                # ESP = kernel boot leg
fastboot flash userdata    meizu-meizu20-r184-plasma-mobile.img # rootfs (⚠ wipes all data)
fastboot set_active b && fastboot reboot
```

The plasma desktop comes up in about a minute. **Suspend works out of the box**:
s2idle automatic idle suspend + power button / RTC wake, and **WoWLAN keeps the WiFi
connection alive while asleep** (the device package ships the service — zero config);
idle screen-off drain ≈ 0.58 W. **Pop a SIM in and cellular comes up automatically**
(registered + data fully automatic; SMS works, voice not yet — see the status table).
First-boot `systemctl --failed` entries / setup-wizard quirks are known non-regressions —
check the table in [MANIFEST.md](MANIFEST.md) (Chinese) instead of panicking.

Pre-flight checklist (unlocked bootloader / Flyme baseline / anchors), step-by-step
verification, and brick recovery → **[docs/FLASHING.md](docs/FLASHING.md)** (Chinese). **Upgrading an installed device** (no userdata wipe, data preserved) → **docs/UPGRADE.md** (Chinese).

**Path B: build it yourself** (to modify sources / cut a new release):

```bash
script/setup.sh                       # environment check (pins / toolchain / anchors)
script/build-kernel.sh --bump         # kernel rN+1 (tarball → checksum → build)
script/verify.sh                      # delivery-chain cross-check (dtb↔FdtBlob, etc.)
script/flash-batch.sh --i-am-present  # flash both legs (requires a human at the device)
```

Replicating the workspace elsewhere: `export NURA_WORK=/<your work root>` →
`script/setup.sh --clone` (pulls the four repos + official pmbootstrap per
`config.sh`).

> Common prerequisites for both paths: an **unlocked bootloader** (this project does not
> provide unlock methods — research that yourself) and a device where the **latest Flyme
> OTA has been fully applied (the OTA lands in slot b) with slot b active** — the only
> validated boot configuration (validation device = 12.6.0.0A landed in slot b; exact
> version / official download / MD5 in FLASHING §1). Slot-a boot, non-OTA devices and
> older versions are unverified; newer OTAs are unverified too — do not OTA blindly.

Full flashing tutorial (incl. brick recovery) → **[docs/FLASHING.md](docs/FLASHING.md)**
(Chinese). Build pipeline → [docs/PIPELINE.md](docs/PIPELINE.md) (Chinese). Boot-chain
design & image anatomy → [docs/DESIGN.md](docs/DESIGN.md) (Chinese). Current releases &
anchors → [MANIFEST.md](MANIFEST.md) (Chinese).

## Already installed? Upgrade without wiping (data preserved)

Day-to-day upgrades = **two-leg in-place upgrade**: install the new kernel apk (modules leg)
+ fastboot-flash the ESP (kernel leg). **userdata stays untouched** — /home, WiFi config and
installed apps are all preserved. A full userdata flash is only for first install / UI switch /
distro switch / brick recovery. The two commands and rollback → **[docs/UPGRADE.md](docs/UPGRADE.md)** (Chinese).

## Boot chain in 30 seconds

```
XBL → ABL → boot_b: Mu-UEFI (m2381Pkg, standard UEFI Boot Manager)
                 ├─ reads ESP \nura\boot.conf to pick an entry: default auto-boots; hold Volume Up = boot menu
                 ├─ launches kernel (EFI stub) + cmdline (root=UUID via LoadOptions) + initrd (EFI_LOAD_FILE2)
                 ↘ recovery_a: ESP (BOOTAA64.EFI = kernel, BootOrder fallback)    root = UUID (userdata, ext4)
Four independently updatable legs: boot_b = Mu image | recovery_a = ESP | apk = kernel modules | userdata = rootfs
```

- **boot_b (Mu image)**: chainloaded UEFI firmware with our device tree (FdtBlob) baked
  in, plus the NuraBoot config boot (reads `\nura\boot.conf` to deliver cmdline/initrd).
  Only reflashed when the DT changes.
- **recovery_a (ESP)**: 100MiB FAT32 = `BOOTAA64.EFI` (the kernel itself) +
  `\nura\boot.conf` (boot entry table) + `\nura\initramfs.img`. Reflashed on every
  kernel change.
- **apk (module leg)**: kernel package = vmlinuz + /usr/lib/modules. **Flashing the ESP
  is NOT a kernel upgrade — the two legs must move in the same round.**
- **userdata (rootfs)**: the pmOS root filesystem; untouched in daily use.

Why it looks this way, and what each image contains → **[docs/DESIGN.md](docs/DESIGN.md)**
(Chinese).

## Hardware status (2026-12-12 @ current #185 / r184 + ESP v136; current state only, history in the private experiment log)

### ✅ Working

| Item | Notes |
|---|---|
| Display | OLED, 60–144 Hz multi-rate + backlight/auto-brightness |
| Touch | Goodix touch IC; `meizu-touch.service` selective geni-i2c binding guard (i2c number drift across boots self-heals via glob retrigger) |
| GPU acceleration | Adreno 740 (freedreno/Mesa); kwin GL compositing + UBWC verified end to end (kwin/gamescope consumers); devfreq scaling normal (busy-accounting clamp round closed) |
| WiFi dual-band incl. 5G | WoWLAN keeps the link while asleep; 5G-scan single-pdev freq-range regression fixed (r33) |
| Bluetooth | incl. audio output + BLE HID keyboards/mice/gamepads |
| Charging + fuel gauge | PD charging; battery fuel-gauge µAh unit fixed |
| Speaker playback | CS35L45 protection-DSP chain in service (BBPE "grit" fixed, r178); quality acceptance on hold due to the right-speaker hardware damage (see ⚠ below); direct drive is a hard ban |
| Earpiece (receiver) | top receiver unit merged into the Speaker pair (RCV digital 375 / analog 3 boot pin persisted across reboots); ⚠ the current path gets capped by the protection DSP limiter and the user still reports low volume — the factory call shape (RCV-mode direct path) falls under the direct-drive ban and awaits per-case user approval (AGENTS / handoff P0-1) |
| Double-tap wake | plasma-native toggle (Settings → Shell → Double Tap to Wakeup); double-tap lights the screen from sleep |
| Recording / microphone | two onboard PDM mics on DMIC0/1: VA macro + TX3 port + 2.4 MHz PDM clock; UCM exposes Mic1/Mic2 as separate mono inputs; upstream 150 Hz HPF |
| Video hard-decode | H.264/HEVC/VP9 |
| Sensors + rotation | four sensor classes; rotation via magnitude gate / voting gate — no flips mid-motion |
| GNSS positioning + compass | ModemManager AFW patches + XTRA assistant; geoclue works out of the box; compass/spirit-level page in Meizu20-Tools |
| Vibration | AW8697 |
| Cellular | 5G NR registered + plug-in-and-go automatic data + dual-SIM switch + SMS (China Mobile card; the other card awaits VoLTE provisioning) |
| Camera | all four sensors capture: 3P9 wide = full plasma-camera GUI capture chain; GN5 main / GD2 front / 5E9 depth = full-frame raw captures; GUI framing directions OK; GD2+5E9 GUI red↔green swap pending tuning |
| Flashlight | dual SY7808 chips, wired into the plasma quick toggle |
| LED effects | Meizu20-Tools (boot animation / flow / breath / dice / shake) |
| zram | `zram.ko` + `zsmalloc.ko` shipped in the kernel package (verify.sh cross-check item; early-days miss closed) |
| Docker containers | Docker daemon + container runs verified working (early-round closure) |
| NCM USB network | debug channel (18d1:4ee1; devsh/devpush/devpull all ride this) |
| USB-C host/OTG | USB-storage main chain verified end to end; DP video out judged dead (see ✗) |
| Suspend | s2idle: automatic idle suspend + power button/RTC wake + WoWLAN keeps the link; screen-off idle ≈ 0.58 W, s2idle ≈ 0.45 W |

> **⚠ Hardware damage notice (2026-12-06)**: the right main speaker (SPK channel) is
> confirmed **physically damaged** — four rounds of listening tests + three balancing
> passes + a 13.5 dB same-point THD degradation (35% PA: −30.9 → −17.4 dB); attributed
> to the early direct-drive overdrive test period; repair = speaker replacement (service
> center). **Until the replacement, SPK-path audio quality cannot be objectively
> verified** (any listening judgment is contaminated by the damage), so
> **quality-side acceptance (CS35L45 DSP protection-chain effectiveness, the listening
> test gate) is on hold pending the replacement**. Functional aspects (sound output /
> routing / recording / volume control) are unaffected and work as usual.

### ◐ In progress / experimental

| Item | Notes |
|---|---|
| Waydroid | proven zero-patch on the r84 rootfs; not shipped in the plasma rootfs |

### ◐ Suspended (frozen battles with documented verdicts and revival paths)

| Item | Notes |
|---|---|
| NFC | ST NCI chip alive, a80000 I3C mode verdict, st21nfc driver sources archived; **userspace removed by default** |
| WCD9385/SoundWire codec | stock itself ships `wcd-disabled=1`; no 3.5mm jack and no USB-C analog audio on this board, so no user-visible feature target — recording uses the onboard VA-macro dual mics and does not depend on it |

### ✗ Not working

| Item | Notes |
|---|---|
| Call audio | modem voice-session layer = AGM voice session, late-stage; prerequisite = carrier IMS provisioning |
| Fingerprint | QFS4008 under-display ultrasonic, qbt stack, no mainline driver |
| Proximity (under-display ToF) | VL53L1 + Adaps dToF driver sources archived, port pending; near/far sensing itself already works (stk_stk3a7x via SSC, prox-guard pocket guard in service) |
| DP alt-mode video out | fsa4480 not populated on board — judged dead after final review |
| Video encode (EVA) | not driven on mainline (hard-DECODE H.264/HEVC/VP9 works, see ✅); stock EVA encoder confirmed, full eva-kernel sources archived, candidate-pool naming system |
| Deep sleep / MPM-AOSS | late-stage; plain s2idle works (see ✅) |
| IR / UWB | identity settled: IR = pwm_ir path, sources archived, port pending; UWB = NXP SR100 per the stock module list |

Hardware absent: 3.5mm jack, SD slot.

> Cellular userspace ships fully automated with the device package (plug in and go,
> NM standard form); NFC userspace removal by default remains a deliberate
> power/stability decision, not a missing feature.

## Three red lines (read before touching anything)

1. **Flashing requires a human present**: all partition writes go through
   `flash-batch.sh --i-am-present`.
2. **Never touch**: xbl/abl/tz/modem, dtbo_b, super, modemst1/2, persist, misc (except
   per-recipe zeroing).
3. **Two-leg rule**: a kernel change = apk (modules) + ESP (boot image) in the same
   round; flashing only one leg = a half-dead device.

## How to read the version numbers (Release filename cheat sheet)

| Mark | Example | Meaning |
|---|---|---|
| `r184` | `mu-r184-*.img`, `meizu-meizu20-r184-plasma-mobile.img.gz` | **Release round** = kernel package pkgrel, +1 per round. The three images of one round (boot / recovery / rootfs) **must be used together** — never mix rounds. From r86 the rootfs filename carries a UI suffix (e.g. `meizu-meizu20-r184-plasma-mobile.img.gz`; the phosh build differs only in the suffix) |
| `v136` | `esp-recovery-v136.img.gz` | **ESP version**, independent counter, +1 per kernel-leg change (no arithmetic link to r; v136 happens to pair with r184) |
| `#185` | `uname -v` on device | Kernel build number = **r + 1** (pkgrel+1 baked into the kernel). First verification point on device: seeing #185 proves the r184 kernel is really running |
| `cc32bfb8` | `mu-r184-cc32bfb8.img` | First 8 hex of the image's sha256 — anti-tamper + dd read-back comparison |

Design details and the #N law → [docs/DESIGN.md](docs/DESIGN.md) (Chinese); which
version is current → [MANIFEST.md](MANIFEST.md) (Chinese).

## Layout principles & source repositories

This repo holds only the **control plane** (scripts + docs + anchor manifest). Source
trees stay where they are, pinned by `config.sh`; the vendor blob archive
(meizu20_linux, ~29G) never enters git.

| Repo | URL | Contents | Branch |
|---|---|---|---|
| This project (control plane) | <https://github.com/RiverKawa271828/nura-meizu-m2381> | build/verify/flash scripts + version pins + docs + Release | master |
| Kernel fork | <https://github.com/RiverKawa271828/linux-mobile-ports> | fork of torvalds/linux, Meizu 20 incremental commits | meizu20-t4b |
| Mu-UEFI firmware | <https://github.com/RiverKawa271828/Mu-Silicium> | fork of Project-Silicium/Mu-Silicium, m2381Pkg | meizu20-mars-port |
| Mu Binaries | <https://github.com/RiverKawa271828/Device-Binaries> | Mu device-binaries submodule (pinned `036ba9f7`) | main |
| pmaports | <https://github.com/RiverKawa271828/pmaports> | kernel/device/firmware packages + hexagonrpcd patches | meizu20 |

The toolchain is the official pmbootstrap (gitlab.postmarketos.org, pulled automatically
by `setup.sh --clone`). Replication: clone this repo → `export NURA_WORK=/<work root>` →
`script/setup.sh --clone` (pulls the four repos + pmbootstrap per `PIN_*_GIT`; anchors
via `--fetch-release`).

## Governance

- Versioning: `#N = pkgrel + 1` (check directly via `uname -v` on device); package state
  committed with every change; checksum before every build.
- Hard laws and operational discipline live in a private workspace repo's AGENTS.md
  (not public); referenced here, never duplicated.
- Project name: `nura-meizu-m2381` (lowercase kebab; machine references always use it).

## Acknowledgments

- [shum-elli/meizu20-linux](https://github.com/shum-elli/meizu20-linux) — downstream
  adaptation distro for our r91; primary intelligence source for the cellular
  data-plane breakthrough (TD-11 IPA IMEM identity mapping) and the MM dialing form.
- [UniXNU/QcomBaseband](https://github.com/UniXNU/QcomBaseband) — key intel for the
  cellular data plane: DPM Open Port truth values and the WDS lifecycle state machine.
- [leluo123/m2468-mainline](https://github.com/leluo123/m2468-mainline) — Meizu 21 Note
  mainline port; cellular userspace helpers and bind-mux/DMS recipes (pieces collected
  under `tools/cellular/` originate there).
- [Project-Silicium/Mu-Silicium](https://github.com/Project-Silicium/Mu-Silicium) —
  upstream basis of the m2381Pkg UEFI firmware (our fork `meizu20-mars-port`; mars
  initial support by silime's early work).
- [silime](https://github.com/silime/linux) — early Meizu 20 mainline research and
  boot-chain baseline.
- [meizu20-m2381](https://github.com/meizu20-m2381) — the Meizu 20 GKI 6.18 / Android 17
  line's vendor driver source collection (modules repo, 8805 files): the SY7808 flash
  reconstruct closed our register-map reverse-engineering residue; AW8697 factory effect
  tables/calibration, NFC (st21nfc), IR (pwm_ir), video encode (EVA) and dual
  under-display ToF proximity drivers all come from there. Its upstream
  [baizhi958216/android_kernel_meizu_m2391](https://github.com/baizhi958216/android_kernel_meizu_m2391)
  also provided the exact stock camera-kernel truth source.
- [meizu-m2381](https://github.com/meizu-m2381) (PixelOS 17 line) — same-device
  intelligence cross-checks: s2idle deep-sleep fingerprints, AW8697 factory RAM waveform
  mapping/gain semantics, fingerprint = QFS4008 under-display ultrasonic.
- Upstream Linux / [postmarketOS](https://postmarketos.org) / Alpine — `drivers/net/ipa`,
  `rmnet` kernel pieces and the pmbootstrap toolchain base.
