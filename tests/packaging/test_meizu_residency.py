"""Fixture-only tests for the two-snapshot idle diagnostic."""
import importlib.util
import os
from pathlib import Path
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[2] / "tools/power/meizu20-residency.py"
spec = importlib.util.spec_from_file_location("residency", SCRIPT)
probe = importlib.util.module_from_spec(spec)
spec.loader.exec_module(probe)


class ResidencyTest(unittest.TestCase):
    def test_layers(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            debug = root / "sys/kernel/debug"
            for path, value in [
                (debug / "interconnect/interconnect_summary",
                 "  1c00000.pcie  7  0  500000\n  idle  7  0  0"),
                (debug / "pm_genpd/pm_genpd_summary", "    898000.serial    active  64   SW"),
                (debug / "qcom_stats/ddr_stats",
                 "DDR LPM Stat Name:0xd0\tcount:1\tDuration (ticks):55\n"
                 "DDR Freq 547Mhz:\tCP IDX:2\tcount:1\tDuration (ticks):12"),
                (debug / "qcom_stats/cxsd", "Count: 0\nAccumulated Duration: 0"),
                (debug / "pm_genpd/power-domain-cluster/idle_states", "S1 200 3 1 0 2 0"),
                (debug / "bluetooth/hci0/ibs/tx_vote", "N"),
                (debug / "pcie@1c00000/link_transition_count", "L1.2 transition count: 13"),
                (root / "proc/interrupts", " 42:  11  17  0 GICv3 23 Edge ath12k-ce2"),
            ]:
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(value)
            state, counters = probe.snapshot(root)
            self.assertTrue(state["icc.1c00000.pcie.7.0.500000"])
            self.assertNotIn("icc.idle.7.0.0", state)
            self.assertEqual(state["active_consumers"], [("898000.serial", "64")])
            self.assertEqual(counters["ddr.0xd0.ticks"], 55)
            self.assertEqual(counters["ddr.547MHz.ticks"], 12)
            self.assertEqual(state["apss"], "unavailable")
            self.assertEqual(state["hci0.tx_vote"], "N")
            self.assertEqual(counters["cxsd.Count"], 0)
            self.assertEqual(counters["power-domain-cluster.S1.rejected"], 1)
            self.assertEqual(counters["pcie@1c00000.L1.2"], 13)
            self.assertEqual(counters["irq.42.ath12k-ce2"], 28)

    def test_shell_pid_reuse_and_cellular_bytes(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            proc = root / "proc/1623"
            proc.mkdir(parents=True)
            (proc / "comm").write_text("plasmashell\n")
            (proc / "status").write_text("voluntary_ctxt_switches:\t40\nnonvoluntary_ctxt_switches: 2\n")
            stat = "1623 (plasmashell) S " + "0 " * 18
            (proc / "stat").write_text(stat + "123 0")
            net = root / "sys/class/net/qmapmux0.0/statistics"
            net.mkdir(parents=True)
            (net / "rx_bytes").write_text("651\n")
            _, before = probe.snapshot(root)
            self.assertEqual(before["shell.1623.123.voluntary"], 40)
            self.assertEqual(before["shell.1623.123.nonvoluntary"], 2)
            self.assertEqual(before["qmapmux0.0.rx_bytes"], 651)
            (proc / "stat").write_text(stat + "456 0")
            _, after = probe.snapshot(root)
            self.assertNotIn("shell.1623.123.voluntary", probe.compare(before, after))

    def test_package_cpu_and_exit(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            proc = root / "proc/777"
            proc.mkdir(parents=True)
            (proc / "comm").write_text("plasma-discover\n")
            fields = ["S"] + ["0"] * 18 + ["4321"]
            fields[11] = "20"
            fields[12] = "10"

            def sample():
                (proc / "stat").write_text("777 (plasma-discover) " + " ".join(fields))
                return probe.snapshot(root)[1]

            key = "package.plasma-discover.777.4321.cpu_ms"
            before = sample()
            fields[12] = str(10 + os.sysconf("SC_CLK_TCK"))
            self.assertEqual(probe.compare(before, sample())[key], 1000)
            (proc / "comm").unlink()
            self.assertNotIn(key, probe.compare(before, sample()))

    def test_screen_off_requires_matching_power_and_all_crtcs_off(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            usb = root / "sys/class/power_supply/qcom-battmgr-usb/online"
            bat = root / "sys/class/power_supply/qcom-battmgr-bat/status"
            drm = root / "sys/kernel/debug/dri/0/state"
            for path in (usb, bat, drm):
                path.parent.mkdir(parents=True)
            usb.write_text("1")
            self.assertFalse(probe.screen_off(True, root))
            drm.write_text(" active=0\n active=1")
            self.assertFalse(probe.screen_off(True, root))
            drm.write_text(" active=0\n active=0")
            self.assertTrue(probe.screen_off(True, root))
            self.assertFalse(probe.screen_off(False, root))
            usb.write_text("0")
            self.assertFalse(probe.screen_off(True, root))
            self.assertFalse(probe.screen_off(False, root))
            bat.write_text("Discharging")
            self.assertTrue(probe.screen_off(False, root))

    def test_wireless_policy_and_wake_counters(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            wlan = root / "sys/bus/pci/devices/0000:01:00.0"
            ibs = root / "sys/kernel/debug/bluetooth/hci0/ibs"
            uart = root / "sys/bus/platform/devices/898000.serial/power"
            for path, value in [
                (wlan / "vendor", "0x17cb"), (wlan / "device", "0x1107"),
                (wlan / "link/l1_2_aspm", "1"), (wlan / "link/l1_2_pcipm", "0"),
                (ibs / "tx_idle_delay", "1000"), (ibs / "ibs_recv_wake_acks", "3"),
                (ibs / "idle_tx_gates", "6"),
                (uart / "wakeup_count", "0"),
            ]:
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(value)
            state, before = probe.snapshot(root)
            self.assertEqual(state["wlan.link.l1_2_aspm"], 1)
            self.assertEqual(state["wlan.link.l1_2_pcipm"], 0)
            self.assertEqual(state["hci0.tx_idle_delay"], 1000)
            self.assertNotIn("wlan.link.clkpm", state)
            (ibs / "idle_tx_gates").write_text("9")
            (wlan / "device").write_text("0x0000")
            (ibs / "ibs_recv_wake_acks").write_text("5")
            (uart / "wakeup_count").write_text("1")
            state, after = probe.snapshot(root)
            self.assertNotIn("wlan.link.l1_2_aspm", state)
            delta = probe.compare(before, after)
            self.assertEqual(delta["hci0.idle_tx_gates"], 3)
            self.assertEqual(delta["hci0.ibs_recv_wake_acks"], 2)
            self.assertEqual(delta["898000.serial.wakeup_count"], 1)

    def test_reset_and_missing(self):
        self.assertEqual(probe.compare({"a": 4, "b": 5, "c": 2}, {"a": 6, "b": 0}),
                         {"a": 2, "b": "reset"})


if __name__ == "__main__":
    unittest.main()
