# nura-meizu-m2381 — Nura (postmarketOS) on Meizu 20

> One line: a complete port of **Nura (postmarketOS edge + mainline Linux)** to the
> **Meizu 20 (m2381 / SM8550 / kalama)** — where the sources live, which tool builds
> which image, which partition each image flashes to, and how to roll back.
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
(boot + recovery + rootfs; current Release = r131) and `SHA256SUMS` from the GitHub
Release, gunzip the two `.gz` files, then four commands:

```bash
sha256sum -c SHA256SUMS                          # all OK before continuing
fastboot flash boot_b      mu-r131-f51b3b09.img                 # Mu-UEFI firmware (device tree baked in)
fastboot flash recovery_a  esp-recovery-v90.img                 # ESP = kernel boot leg
fastboot flash userdata    meizu-meizu20-r131-plasma-mobile.img # rootfs (⚠ wipes all data)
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
XBL → ABL → boot_b: Mu-UEFI (m2381Pkg) ──launches──→ mainline kernel (EFI stub/zboot)
                 ↘ recovery_a: ESP (BOOTAA64.EFI = kernel, U-Boot-style fallback)    root = /dev/sda22 (userdata, ext4)
Four independently updatable legs: boot_b = Mu image | recovery_a = ESP | apk = kernel modules | userdata = rootfs
```

- **boot_b (Mu image)**: chainloaded UEFI firmware with our device tree (FdtBlob) baked
  in. Only reflashed when the DT changes.
- **recovery_a (ESP)**: 100MiB FAT32, `\EFI\BOOT\BOOTAA64.EFI` = the kernel itself.
  Reflashed on every kernel change.
- **apk (module leg)**: kernel package = vmlinuz + /usr/lib/modules. **Flashing the ESP
  is NOT a kernel upgrade — the two legs must move in the same round.**
- **userdata (rootfs)**: the pmOS root filesystem; untouched in daily use.

Why it looks this way, and what each image contains → **[docs/DESIGN.md](docs/DESIGN.md)**
(Chinese).

## Hardware status (2026-11-29 @ current #157 / Release r131; current state only, history in the private experiment log)

**✅ Working**
Display (OLED, 60–144Hz multi-rate + backlight/auto-brightness) | touch | GPU
acceleration | WiFi dual-band incl. 5G (WoWLAN keeps the link while asleep) |
Bluetooth (incl. audio output + BLE HID keyboards/mice/gamepads) | charging (PD) +
fuel gauge (µAh unit fixed) | speaker playback (direct-drive path, clean audio;
earpiece reserved for calls) | video hard-decode (H.264/HEVC/VP9) | four sensor
classes + rotation (magnitude gate / voting gate — no flips mid-motion) | vibration
(AW8697) | **cellular: 5G NR registered + plug-in-and-go automatic data + dual-SIM
switch + SMS (China Mobile card; the other card awaits VoLTE provisioning)** |
**camera: rear wide 3P9 = full plasma-camera GUI capture chain (preview / shutter /
file / viewer)** | **flashlight (dual SY7808 chips, wired into the plasma quick
toggle)** | **LED effects via Meizu20-Tools (boot animation / flow / breath / dice /
shake)** | zram | Docker containers | NCM USB network (debug channel) | **suspend
(s2idle: automatic idle suspend + power button/RTC wake + WoWLAN keeps the link;
screen-off idle ≈ 0.58 W, s2idle ≈ 0.45 W)**.

**◐ In progress / experimental**
GN5 50MP main camera (**driver ACK achieved**; remaining wall = MIPI packets: the
sensor-TX↔PHY-RX lock domain, stock ground truth all on file) | GD2 front camera
(parameters pinned to stock, still zero packets = FW-internal-state domain, deep
backlog) | rear depth 5E9 (not started; recipe mirrors GN5) | Waydroid (proven
zero-patch on the r84 rootfs; not shipped in the plasma rootfs) | USB-C host/docks
(typec stack lit; spot-check on device).

**◐ Suspended (frozen battles with documented verdicts and revival paths)**
NFC (ST NCI chip alive, a80000 I3C mode verdict; **userspace removed by default**) |
GNSS (engine start GeneralError 46 = modem-internal PDS/EFS domain, not missing
firmware).

**✗ Not working**
Recording/microphone (SWR domain physical break; capture is healthy through three
layers — honest boundary) | call audio (modem voice-session layer = AGM voice
session, late-stage; prerequisite = carrier IMS provisioning) | fingerprint | DP
alt-mode video out (fsa4480 not populated on board — judged dead after final review)
| deep sleep / MPM-AOSS (late-stage; plain s2idle works, see ✅) | IR/UWB (identity
unconfirmed). Hardware absent: 3.5mm jack, SD slot.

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
| `r131` | `mu-r131-*.img`, `meizu-meizu20-r131-plasma-mobile.img.gz` | **Release round** = kernel package pkgrel, +1 per round. The three images of one round (boot / recovery / rootfs) **must be used together** — never mix rounds. From r86 the rootfs filename carries a UI suffix (e.g. `meizu-meizu20-r131-plasma-mobile.img.gz`; the phosh build differs only in the suffix) |
| `v90` | `esp-recovery-v90.img.gz` | **ESP version**, independent counter, +1 per kernel-leg change (no arithmetic link to r; v90 happens to pair with r131) |
| `#132` | `uname -v` on device | Kernel build number = **r + 1** (pkgrel+1 baked into the kernel). First verification point on device: seeing #132 proves the r131 kernel is really running |
| `f51b3b09` | `mu-r131-f51b3b09.img` | First 8 hex of the image's sha256 — anti-tamper + dd read-back comparison |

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
