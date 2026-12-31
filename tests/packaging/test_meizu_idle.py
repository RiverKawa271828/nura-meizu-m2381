"""Lightweight checks for the Meizu 20 unplugged Doze sampler."""
import importlib.util
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

SCRIPT = Path(__file__).resolve().parents[2] / "tools/power/meizu20-idle.py"
spec = importlib.util.spec_from_file_location("meizu_idle", SCRIPT)
idle = importlib.util.module_from_spec(spec)
spec.loader.exec_module(idle)


class IdleTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.base = Path(tmp.name)
        for field, name in (("BAT", "qcom-battmgr-bat"), ("DEBUG", "debug"), ("PLATFORM", "devices")):
            change = patch.object(idle, field, self.base / name)
            change.start()
            self.addCleanup(change.stop)

    def put(self, name, value):
        path = self.base / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(value + "\n")

    def test_only_unplugged_screen_off(self):
        self.put("qcom-battmgr-bat/status", "Discharging")
        self.put("qcom-battmgr-bat/current_now", "-112000")
        self.put("qcom-battmgr-bat/voltage_now", "3950000")
        with self.assertRaises(SystemExit):
            idle.sample()
        self.put("debug/dri/0/state", " active=0\n self_refresh_active=1")
        with self.assertRaises(SystemExit):
            idle.sample()
        self.put("qcom-battmgr-usb/online", "1")
        with self.assertRaises(SystemExit):
            idle.sample()
        self.put("qcom-battmgr-usb/online", "0")
        self.assertEqual(idle.sample(), (112, 3.95))
        self.put("debug/dri/1/state", " active=1")
        with self.assertRaises(SystemExit):
            idle.sample()

    def test_wait_restarts_on_screen_wake(self):
        with patch.object(idle, "time") as clock, patch.object(idle, "unplugged", return_value=True), \
                patch.object(idle, "screen_off", side_effect=[True, False] + [True] * 9):
            clock.monotonic.return_value = 0
            clock.sleep.side_effect = lambda n: setattr(clock.monotonic, "return_value", clock.monotonic() + n)
            idle.wait_for_idle(30)
            self.assertEqual(clock.monotonic(), 20)

    def test_wait_expires(self):
        with patch.object(idle, "time") as clock, patch.object(idle, "unplugged", return_value=False):
            clock.monotonic.side_effect = [0, 0, 18]
            with self.assertRaisesRegex(SystemExit, "Timed out"):
                idle.wait_for_idle(18)

    def test_ipa_and_cellular_counters(self):
        self.put("devices/3f40000.ipa/power/runtime_status", "suspended")
        self.put("devices/3f40000.ipa/power/runtime_suspended_time", "7654")
        self.put("sys/class/net/qmapmux0.0/statistics/rx_packets", "7")
        self.put("sys/class/net/qmapmux0.1/statistics/tx_packets", "2")
        with patch.object(idle, "Path", side_effect=lambda path: self.base / path.lstrip("/")):
            counters = idle.snapshot()
        self.assertEqual(counters["3f40000.ipa.suspended_ms"], 7654)
        self.assertEqual(counters["qmapmux0.0.rx_packets"], 7)
        self.assertEqual(counters["qmapmux0.1.tx_packets"], 2)

    def test_domain_and_cluster_counters(self):
        self.put("debug/pm_genpd/mmcx/total_idle_time", "11 ms")
        self.put("debug/pm_genpd/power-domain-cluster/idle_states",
                 "State  Time(ms) Usage Rejected Above Below S2idle\n"
                 "S0     450      103   21       2     3     0\n"
                 "S1     300      25    0        0     0     0")
        self.put("debug/pm_genpd/cx/total_idle_time", "unavailable")
        with patch.object(idle, "Path", side_effect=lambda path: self.base / path.lstrip("/")):
            counters = idle.snapshot()
        self.assertEqual(counters["genpd.mmcx.idle_ms"], 11)
        self.assertNotIn("genpd.cx.idle_ms", counters)
        self.assertEqual(counters["cluster.S0.entries"], 103)
        self.assertEqual(counters["cluster.S0.rejected"], 21)
        self.assertEqual(counters["cluster.S1.entries"], 25)


if __name__ == "__main__":
    unittest.main()
