#!/usr/bin/env python3
"""Read-only companion to meizu20-idle.py. Run on the phone as root.

Take two snapshots, with no polling or network output between them. Run
separately from the power baseline. Does not request suspend or change radios.
"""
import argparse
import json
import os
from pathlib import Path
import re
import time


def read(path):
    try:
        return path.read_text().rstrip()
    except OSError:
        return None


def snapshot(root=Path("/")):
    debug = root / "sys/kernel/debug"
    platform = root / "sys/bus/platform/devices"
    counters, state = {}, {}

    def fields(folder, names, prefix, target):
        for name in names.split():
            value = read(folder / name)
            if value is not None:
                target[f"{prefix}.{name}"] = int(value) if value.isdecimal() else value

    fields(root / "sys/class/power_supply/qcom-battmgr-bat", "status charge_counter", "bat", state)
    fields(root / "sys/class/power_supply/qcom-battmgr-usb", "online", "usb", state)
    fields(root / "sys/power/suspend_stats", "success", "suspend", counters)
    for policy in (root / "sys/devices/system/cpu/cpufreq").glob("policy*"):
        fields(policy, "scaling_governor", policy.name, state)
    fields(root / "sys/power", "mem_sleep", "system", state)
    icc = read(debug / "interconnect/interconnect_summary")
    state["icc_available"] = icc is not None
    for line in (icc or "").splitlines():
        parts = line.split()
        if len(parts) == 4 and parts[1].isdigit() and parts[2:] != ["0", "0"]:
            state["icc." + ".".join(parts)] = True
    summary = read(debug / "pm_genpd/pm_genpd_summary")
    state["genpd_available"] = summary is not None
    state["active_consumers"] = sorted(set(re.findall(r"^\s+(\S+)\s+active\s+(\d+)", summary or "", re.M)))
    for name in ("apss", "aosd", "cxsd", "modem", "adsp", "cdsp"):
        raw = read(debug / "qcom_stats" / name)
        if raw is None:
            state[name] = "unavailable"
            continue
        for field, value in re.findall(r"^(Count|Accumulated Duration):\s*(\d+)", raw, re.M):
            counters[f"{name}.{field}"] = int(value)
    ddr = read(debug / "qcom_stats/ddr_stats") or ""
    for mode, count, ticks in re.findall(
            r"DDR LPM Stat Name:(0x[0-9a-f]+)\s+count:(\d+)\s+Duration \(ticks\):(\d+)", ddr):
        counters[f"ddr.{mode}.entries"] = int(count)
        counters[f"ddr.{mode}.ticks"] = int(ticks)
    for freq, ticks in re.findall(r"DDR Freq (\d+)Mhz:.*?\(ticks\):(\d+)", ddr):
        counters[f"ddr.{freq}MHz.ticks"] = int(ticks)
    for domain in ("power-domain-cluster", "cx", "mx", "mmcx", "pcie_0_gdsc", "usb3_phy_gdsc"):
        folder = debug / "pm_genpd" / domain
        fields(folder, "current_state perf_state", domain, state)
        for line in (read(folder / "idle_states") or "").splitlines():
            parts = line.split()
            if len(parts) >= 4 and re.fullmatch(r"S\d+", parts[0]):
                for key, value in zip(("ms", "usage", "rejected", "above", "below", "s2idle"), parts[1:]):
                    if value.isdecimal():
                        counters[f"{domain}.{parts[0]}.{key}"] = int(value)
    for name in ("898000.serial", "a9c000.serial", "1c00000.pcie", "a600000.usb", "88e8000.phy"):
        folder = platform / name / "power"
        fields(folder, "control runtime_status runtime_usage runtime_active_kids wakeup", name, state)
        fields(folder, "runtime_suspended_time", name, counters)
    for name in ("gcc_qupv3_wrap2_s6_clk", "gcc_pcie_0_pipe_clk", "gcc_pcie_0_aux_clk"):
        fields(debug / "clk" / name, "clk_prepare_count clk_enable_count", name, state)
    for folder in (debug / "bluetooth").glob("hci*/ibs"):
        name = folder.parent.name
        fields(folder, "tx_vote rx_vote tx_ibs_state rx_ibs_state tx_idle_delay wake_retrans",
               name, state)
        fields(folder, "ibs_sent_sleeps ibs_recv_sleeps ibs_sent_wakes ibs_recv_wakes "
               "ibs_sent_wake_acks ibs_recv_wake_acks votes_on votes_off idle_tx_gates", name, counters)
    # Read PCI core policy from its cached link state. Config space and
    # current_link_speed would access hardware during an idle measurement.
    wlan = root / "sys/bus/pci/devices/0000:01:00.0"
    if read(wlan / "vendor") == "0x17cb" and read(wlan / "device") == "0x1107":
        fields(wlan / "link", "l0s_aspm l1_aspm l1_1_aspm l1_2_aspm l1_1_pcipm l1_2_pcipm clkpm",
               "wlan.link", state)
        fields(wlan / "power", "runtime_status control wakeup", "wlan", state)
    fields(platform / "898000.serial/power", "wakeup_count wakeup_active_count",
           "898000.serial", counters)
    for path in debug.glob("pcie@*/link_transition_count"):
        if path.parent.name == "pcie@1c00000" and state.get("1c00000.pcie.runtime_status") == "suspended":
            continue
        for mode, n in re.findall(r"^(L[0-9.s]+) transition count: (\d+)", read(path) or "", re.M):
            counters[f"{path.parent.name}.{mode}"] = int(n)
    # The compositor and its helpers share a truncated comm. Keep each PID
    # separate and include the start time so a restart cannot fake a delta.
    ticks_per_second = os.sysconf("SC_CLK_TCK")
    for proc in (root / "proc").glob("[0-9]*"):
        comm = read(proc / "comm")
        if comm in ("plasmashell", "kwin_wayland", "phosh", "phoc"):
            group = "shell"
        elif comm in ("plasma-discover", "gnome-software", "flatpak", "flatpak-system-", "apk", "packagekitd"):
            group = f"package.{comm.rstrip('-')}"
        else:
            continue
        stat = (read(proc / "stat") or "").rpartition(") ")[2].split()
        if len(stat) < 20 or not stat[19].isdecimal():
            continue
        key = f"{group}.{proc.name}.{stat[19]}"
        # Process-wide utime + stime, including worker threads. The status
        # switches below describe only the main thread.
        if stat[11].isdecimal() and stat[12].isdecimal():
            counters[f"{key}.cpu_ms"] = (int(stat[11]) + int(stat[12])) * 1000 // ticks_per_second
        if group != "shell":
            continue
        status = read(proc / "status") or ""
        for field, count in re.findall(r"^(voluntary|nonvoluntary)_ctxt_switches:\s*(\d+)", status, re.M):
            counters[f"{key}.{field}"] = int(count)
    for path in (root / "sys/class/net").glob("*"):
        if path.name.startswith(("wl", "qmapmux")):
            fields(path, "carrier", path.name, state)
            fields(path / "statistics", "rx_packets tx_packets rx_bytes tx_bytes", path.name, counters)
    for line in (read(root / "proc/interrupts") or "").splitlines():
        if ":" not in line or not re.search(r"\bce2\b|898000|arch_timer", line, re.I):
            continue
        irq, rest = line.split(":", 1)
        counts = re.match(r"(?:\s+\d+)+(?=\s)", rest)
        if counts:
            counters[f"irq.{irq.strip()}.{rest.split()[-1]}"] = sum(map(int, counts[0].split()))
    return state, counters


def compare(before, after):
    return {k: after[k] - before[k] if after[k] >= before[k] else "reset"
            for k in before.keys() & after.keys()}


def screen_off(usb, root=Path("/")):
    base = root / "sys/class/power_supply"
    states = [read(p) or "" for p in (root / "sys/kernel/debug/dri").glob("*/state")]
    active = re.findall(r"^\s*active=(\d+)", "\n".join(states), re.M)
    if not active or any(v != "0" for v in active):
        return False
    online = read(base / "qcom-battmgr-usb/online")
    if usb:
        return online == "1"
    return online == "0" and read(base / "qcom-battmgr-bat/status") == "Discharging"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seconds", type=int, default=600)
    parser.add_argument("--delay", type=int, default=60, help="time to reach the requested screen-off state")
    parser.add_argument("--usb", action="store_true", help="measure a plugged-in screen-off control")
    args = parser.parse_args()
    if args.seconds < 1 or args.delay < 0:
        parser.error("invalid duration")

    deadline = time.monotonic() + args.delay
    while not screen_off(args.usb):
        if time.monotonic() >= deadline:
            raise SystemExit("no matching screen-off window")
        time.sleep(2)
    time.sleep(15)
    if not screen_off(args.usb):
        raise SystemExit("unstable start")
    start = time.clock_gettime(time.CLOCK_BOOTTIME)
    initial, before = snapshot()
    time.sleep(args.seconds)
    if not screen_off(args.usb):
        raise SystemExit("invalid end state")
    final, after = snapshot()
    elapsed = time.clock_gettime(time.CLOCK_BOOTTIME) - start
    print(json.dumps(dict(elapsed_s=elapsed, start_boottime_s=start, initial=initial, final=final,
                          delta=compare(before, after), missing=sorted(before.keys() ^ after.keys())),
                     sort_keys=True, indent=2))


if __name__ == "__main__":
    main()
