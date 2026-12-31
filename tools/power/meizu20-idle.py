#!/usr/bin/env python3
"""Read-only Meizu 20 Doze audit. Run as root on the phone with the screen off.

    python3 meizu20-idle.py --seconds 600

Keep USB unplugged. Output only at the end to avoid waking Wi-Fi over SSH.
Use the charge counter for long runs. Short runs have 1 mAh quantization.
To start over USB, run under systemd-run as root with --wait-unplug 180.
Disconnect and turn off the display. Retrieve output with journalctl -u UNIT.
"""
import argparse
from pathlib import Path
import re
import statistics
import time

BAT = Path("/sys/class/power_supply/qcom-battmgr-bat")
DEBUG = Path("/sys/kernel/debug")
PLATFORM = Path("/sys/bus/platform/devices")
SOC = ("apss", "modem", "adsp", "cdsp", "aosd", "cxsd")
DEVICES = ("3f40000.ipa", "1d84000.ufshc", "a600000.usb", "a9c000.serial", "898000.serial",
           "ae00000.display-subsystem", "ae95000.phy", "af00000.clock-controller",
           "3d00000.gpu", "1c00000.pcie")


def read(path):
    try:
        return path.read_text(errors="replace").strip()
    except OSError:
        return ""


def screen_off():
    states = [read(p) for p in DEBUG.glob("dri/*/state")]
    active = re.findall(r"^\s*active=(\d+)", "\n".join(states), re.M)
    return bool(active) and all(v == "0" for v in active)


def unplugged():
    online = read(BAT.parent / "qcom-battmgr-usb/online")
    return online == "0" and read(BAT / "status") == "Discharging"


def wait_for_idle(timeout):
    deadline = time.monotonic() + timeout
    since = None
    while time.monotonic() < deadline:
        if unplugged() and screen_off():
            if since is None:
                since = time.monotonic()
            if time.monotonic() - since >= 15:
                return
        else:
            since = None
        time.sleep(2)
    raise SystemExit("Timed out waiting for 15 seconds unplugged with display off")


def sample():
    if not screen_off():
        raise SystemExit("Invalid window: display active or DRM state unavailable")
    if not unplugged():
        raise SystemExit("Invalid window: USB connected or discharge state unavailable")
    ma = -int((BAT / "current_now").read_text()) / 1000
    return ma, int((BAT / "voltage_now").read_text()) / 1e6


def driver_state():
    """Read references, not current draw. Avoid waking devices for register dumps."""
    state = {}
    for domain in ("mmcx", "mdss_gdsc", "mdss_int2_gdsc"):
        path = DEBUG / "pm_genpd" / domain
        mode = read(path / "current_state")
        if mode:
            state[domain] = f"{mode} vote={read(path / 'perf_state') or '?'}"
    for name in ("disp_cc_mdss_ahb_clk", "disp_cc_mdss_ahb_clk_src"):
        clk = DEBUG / "clk" / name
        prepared = read(clk / "clk_prepare_count")
        if prepared:
            state[name] = f"prepare={prepared} enable={read(clk / 'clk_enable_count')}"
    orientation = read(Path("/sys/class/typec/port0/orientation"))
    if orientation:
        state["typec.orientation"] = orientation
    for name in DEVICES:
        power = PLATFORM / name / "power"
        usage = read(power / "runtime_usage")
        if usage:
            state[name] = f"{read(power / 'runtime_status')} usage={usage}"
    for dev in Path("/sys/bus/i2c/devices").glob("*-00??"):
        name = read(dev / "name")
        if name in ("cs35l45", "gt9916", "sy7808", "nb7vpq904m", "aw8697", "nxp-nci-i2c"):
            state[f"{name}.{dev.name}"] = read(dev / "power/runtime_status")
        if name == "gt9916":
            mode = read(dev / "gesture_mode")
            if mode:
                state["gt9916.gesture_mode"] = mode
    for line in read(DEBUG / "regulator/regulator_summary").splitlines():
        fields = line.split()
        if len(fields) >= 2 and fields[0] in (
            "4-005d-avdd", "4-005d-vddio", "qfs4008-trial-fp", "6-001c-vcc",
            "display_panel_vddio", "display_panel_vci", "display_panel_vdd",
        ):
            state[fields[0]] = f"regulator use={fields[1]}"
    return state


def snapshot():
    result = {}
    for domain in ("mmcx", "mdss_gdsc", "mdss_int2_gdsc", "cx", "mx", "power-domain-cluster"):
        idle = read(DEBUG / "pm_genpd" / domain / "total_idle_time")
        match = re.fullmatch(r"(\d+)\s+ms", idle)
        if match:
            result[f"genpd.{domain}.idle_ms"] = int(match[1])
    cluster = read(DEBUG / "pm_genpd/power-domain-cluster/idle_states")
    for state, usage, rejected in re.findall(r"^(S\d+)\s+\d+\s+(\d+)\s+(\d+)", cluster, re.M):
        result[f"cluster.{state}.entries"] = int(usage)
        result[f"cluster.{state}.rejected"] = int(rejected)
    for path in Path("/proc").glob("[0-9]*/status"):
        status = read(path)
        name = status.splitlines()[0].split()[-1] if status else ""
        if name in ("marathon-fp-hal", "ringlight-senso", "fprintd", "qfs4008-tee-pro",
                    "plasmashell", "kwin_wayland", "phosh", "phoc"):
            match = re.search(r"^voluntary_ctxt_switches:\s*(\d+)", status, re.M)
            if match:
                result[f"voluntary-switches.{name}.{path.parent.name}"] = int(match[1])
    ddr = read(DEBUG / "qcom_stats/ddr_stats")
    for freq, ticks in re.findall(r"DDR Freq (\d+)Mhz:.*?\(ticks\):\s*(\d+)", ddr):
        result[f"ddr.{freq}MHz.ticks"] = int(ticks)
    for name in SOC:
        raw = read(DEBUG / "qcom_stats" / name)
        for field, suffix in (("Count", "entries"), ("Accumulated Duration", "ticks")):
            match = re.search(rf"^{field}: (\d+)", raw, re.M)
            if match:
                result[f"{name}.{suffix}"] = int(match[1])
    for node in DEVICES:
        power = PLATFORM / node / "power"
        if read(power / "runtime_status") in ("active", "suspended"):
            ms = read(power / "runtime_suspended_time")
            if ms.isdigit():
                result[node + ".suspended_ms"] = int(ms)
    for path in DEBUG.glob("pcie@*/link_transition_count"):
        for state, count in re.findall(r"(L[\d.s]+) transition count: (\d+)", read(path)):
            result[f"{path.parent.name}.{state}"] = int(count)
    for iface in Path("/sys/class/net").glob("qmapmux*"):
        for field in ("rx_packets", "tx_packets"):
            value = read(iface/"statistics"/field)
            if value.isdigit():
                result[iface.name+"."+field] = int(value)
    for name in ("rx_packets", "tx_packets"):
        value = read(Path("/sys/class/net/wlp1s0/statistics") / name)
        if value.isdigit():
            result["wlp1s0." + name] = int(value)
    interrupts = read(Path("/proc/interrupts")).splitlines()
    ncpu = len(interrupts[0].split()) if interrupts else 0
    for line in interrupts[1:]:
        fields = line.split()
        counts = fields[1:1 + ncpu]
        if not counts or not all(x.isdigit() for x in counts):
            continue
        if re.search(r"goodix|finger-|\bipc$|nxp-nci|ce2$|glink-smem|arch_timer|ufshcd", line, re.I):
            result[f"irq.{fields[0][:-1]}.{fields[-1]}"] = sum(map(int, counts))
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--seconds", type=int, default=600)
    parser.add_argument("--wait-unplug", type=int, default=0, metavar="SECONDS",
                        help="wait for 15 s of unplugged screen-off time before sampling")
    args = parser.parse_args()
    seconds = args.seconds
    if seconds < 1:
        parser.error("--seconds must be positive")
    if args.wait_unplug < 0 or 0 < args.wait_unplug < 17:
        parser.error("--wait-unplug must be zero or at least 17 seconds")
    if args.wait_unplug:
        wait_for_idle(args.wait_unplug)
    samples = [sample()]
    initial = driver_state()
    start = time.clock_gettime(time.CLOCK_BOOTTIME)
    charge = int((BAT / "charge_counter").read_text())
    before = snapshot()
    while True:
        remaining = start + seconds - time.clock_gettime(time.CLOCK_BOOTTIME)
        if remaining <= 0:
            break
        time.sleep(min(5, remaining))
        samples.append(sample())
    if not screen_off() or not unplugged():
        raise SystemExit("Invalid window: display or power state changed")
    after = snapshot()
    delta = charge - int((BAT / "charge_counter").read_text())
    elapsed = time.clock_gettime(time.CLOCK_BOOTTIME) - start
    final = driver_state()
    ma = statistics.mean(i for i, _ in samples)
    mw = statistics.mean(i * v for i, v in samples)
    print(f"{elapsed:.1f} s, charge delta {delta} uAh")
    if any(i <= 0 for i, _ in samples):
        print("Non-discharging current samples detected, sampled power unavailable")
    else:
        print(f"Sampled {ma:.1f} mA / {mw:.1f} mW")
    if elapsed >= 900 and delta > 0:
        avg = delta * 3.6 / elapsed
        volts = statistics.mean(v for _, v in samples)
        print(f"Counter average {avg:.1f} mA, estimated {avg * volts:.1f} mW")
    for key in sorted(before.keys() & after.keys()):
        diff = after[key] - before[key]
        if diff < 0:
            print(key, "counter reset")
        elif key.endswith(".ticks"):
            # SM8550 sleep stats use the 19.2 MHz architectural counter.
            if diff or not key.startswith("ddr."):
                print(key.removesuffix(".ticks"), f"residency {100 * diff / (19_200_000 * elapsed):.1f}%")
        elif key.endswith(".idle_ms"):
            print(key.removesuffix(".idle_ms"), f"idle {diff / (10 * elapsed):.1f}%")
        elif key.endswith(".suspended_ms"):
            print(key.removesuffix(".suspended_ms"), f"suspended {diff / (10 * elapsed):.1f}%")
        else:
            print(key, diff, f"({diff / elapsed:.2f}/s)")
    for key in sorted(initial.keys() | final.keys()):
        print(key, "start/end", initial.get(key, "?"), "->", final.get(key, "?"))
    # clk_summary takes runtime PM references on every clock provider.
    for name in ("gcc_qupv3_wrap1_s7_clk", "gcc_usb30_prim_master_clk",
                 "disp_cc_mdss_mdp_clk", "gcc_ufs_phy_ice_core_clk"):
        clk = DEBUG / "clk" / name
        if clk.exists():
            print(name, "final prepare/enable", read(clk / "clk_prepare_count"),
                  read(clk / "clk_enable_count"))


if __name__ == "__main__":
    main()
