import os
import runpy
import subprocess
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import Mock, patch

PKG = Path(os.environ.get("PIN_PMAPORTS", Path(__file__).resolve().parents[3] / "pmos_linux/pmos/pmaports")) / "device/downstream/device-meizu-meizu20"


class MobilePolicy(unittest.TestCase):
    def test_missing_sessions(self):
        shell = """
timeout() { shift; "$@"; }
sleep() { :; }
qmicli() {
    case "$3" in
        --uim-get-card-status) printf '%s\\n' "$STATUS" ;;
        *) echo "$3" >>actions ;;
    esac
}
"""
        both = ("present", "present")
        slot1 = ("present", "absent")
        slot2 = ("absent", "present")
        no_atr = ("present", "error: no-atr-received (3)")
        for primary, secondary, states, target in [
                (1, 2, both, None), (2, 1, both, None),
                (1, 0, slot1, None), (2, 0, slot2, None),
                (1, 0, no_atr, None), (0, 0, no_atr, 1),
                (0, 0, slot1, 1), (0, 0, slot2, 2),
                (0, 0, ("absent", "absent"), None),
                (0, 0, both, 1), (1, 0, both, 2), (2, 0, both, 1)]:
            def gw(slot):
                return f"slot '{slot}', application '1'" if slot else "session doesn't exist"
            status = f"Primary GW:   {gw(primary)}\nSecondary GW: {gw(secondary)}\n"
            for n, state in enumerate(states, start=1):
                status += f"Slot [{n}]:\n Card state: '{state}'\n"
                if state == "present":
                    status += f" Application type: 'usim (2)'\n Application ID:\n  A0:00:00:00:0{n}\n"
            for args in ((), ("hotplug",)):
                with self.subTest(primary=primary, states=states, args=args), TemporaryDirectory() as root:
                    subprocess.run(["sh", "-c", shell + (PKG/"cell-keeper.sh").read_text(),
                                    "cell-keeper.sh", *args],
                                   env={"STATUS": status}, cwd=root, check=True, timeout=3)
                    actions = Path(root)/"actions"
                    if target:
                        role = "secondary" if primary else "primary"
                        self.assertEqual(actions.read_text().strip(),
                                         f"--uim-change-provisioning-session=session-type={role}-gw-provisioning,"
                                         f"activate=yes,slot={target},aid=A00000000{target}")
                    else:
                        self.assertFalse(actions.exists())

    def test_boot_leaves_late_native_primary_alone(self):
        # A card can appear before the firmware publishes its primary session.
        shell = """
timeout() { shift; "$@"; }
sleep() { :; }
qmicli() {
    case "$3" in
        --uim-get-card-status)
            echo query >>queries
            if [ "$(wc -l <queries)" -lt 6 ]; then
                echo "Primary GW: session doesn't exist"
            else
                echo "Primary GW: slot '1', application '1'"
            fi
            echo "Secondary GW: session doesn't exist"
            echo "Slot [1]:"
            echo " Card state: 'present'"
            echo " Application type: 'usim (2)'"
            echo " Application ID:"
            echo "  A0:00:00:00:01" ;;
        *) echo "$3" >>actions ;;
    esac
}
"""
        with TemporaryDirectory() as root:
            subprocess.run(["sh", "-c", shell + (PKG / "cell-keeper.sh").read_text()],
                           cwd=root, check=True, timeout=3)
            self.assertEqual((Path(root) / "queries").read_text().splitlines(), ["query"] * 6)
            self.assertFalse((Path(root) / "actions").exists())

    def test_hotplug_only_rescues_stale_missing_sim(self):
        ns = runpy.run_path(str(PKG/"meizu-sim-watch"))["recover"].__globals__
        ready = ("Primary GW:   slot '1', application '1'\nSlot [1]:\n"
                 " Card state: 'present'\n Application [1]:\n Application state: 'ready'")
        missing = "modem.generic.state-failed-reason   : sim-missing"
        for card, state, expected in [
                (ready, missing, True), (ready, "registered", False),
                (ready.replace("ready", "pin1-required"), missing, False),
                (ready.replace("slot '1'", "slot '2'"), missing, False),
                ("Card state: 'absent'", missing, False), ("", missing, False)]:
            def read(*args):
                return {"qmicli": card, "mmcli": state, "systemctl": "inactive"}[args[0]]
            runner = Mock()
            with patch.dict(ns, read=read, enabled=lambda: True, subprocess=runner, time=Mock()):
                ns["recover"]()
            restarts = [c.args[0] for c in runner.run.call_args_list if "try-restart" in c.args[0]]
            self.assertEqual(restarts, [["systemctl", "--no-block", "try-restart",
                                         "ModemManager.service", "81voltd.service"]] if expected else [])

    def test_hotplug_when_boot_keeper_is_skipped(self):
        recover = runpy.run_path(str(PKG / "meizu-sim-watch"))["recover"]
        card = "Card state: 'present'"
        for radio, status, expected in [
                (True, card, True), (False, card, False),
                (True, "Card state: 'absent'", False), (True, "", False)]:
            with self.subTest(radio=radio, status=status):
                def read(*args):
                    return {"systemctl": "inactive", "qmicli": status,
                            "mmcli": "registered"}[args[0]]

                runner = Mock()
                with patch.dict(recover.__globals__, read=read, enabled=lambda: radio,
                                subprocess=runner, time=Mock()):
                    recover()
                if expected:
                    runner.run.assert_called_once_with(
                        ["/bin/sh", "/usr/lib/meizu20/cell-keeper.sh", "hotplug"],
                        check=False, timeout=105)
                else:
                    runner.run.assert_not_called()

    def test_resume_rescan_still_works_with_rescue_unit_removed(self):
        scan = runpy.run_path(str(PKG / "meizu-cell-health"))["safe_to_scan"]
        before = {"sim": True, "calls": False, "registration": 1}
        uim_query = ("qmicli", "-d", "qrtr://0", "--uim-get-card-status")
        voice_query = ("/usr/libexec/meizu20/meizu-call-idle",)

        for card, idle, modem, expected in (
                ("Card state: 'present'", "", "missing", True),
                ("Card state: 'absent'", "", "missing", False),
                ("Card state: 'present'", None, "missing", False),
                ("Card state: 'present'", "", "present", False)):
            with self.subTest(card=card, idle=idle, modem=modem):
                replies = {uim_query: card, voice_query: idle}
                run = Mock(side_effect=lambda *args, **kwargs: replies[args])
                with patch.dict(scan.__globals__, run=run, radio_enabled=lambda: True,
                                snapshot=lambda: {"modem": modem}):
                    self.assertEqual(scan(before), expected)
                    self.assertFalse(scan(dict(before, calls=True)))
                if card.endswith("'present'"):
                    run.assert_any_call(*voice_query, timeout=8)
                else:
                    run.assert_called_once_with(*uim_query)

    def test_wifi_and_bearer(self):
        ns = runpy.run_path(str(PKG/"meizu-net-standby"))["update"].__globals__
        with TemporaryDirectory() as root, patch.dict(ns, CONFIG=Path(root)/"conf",
                OWNER=Path(root)/"dns", bus=Mock(), set_dns=Mock(), socket=Mock(),
                link=Mock()):
            ns["socket"].if_nametoindex.return_value = 19
            ns["socket"].if_nameindex.return_value = [(19, "qmapmux0.1")]
            ns["bus"].side_effect = [["802-11-wireless", True, "/active"], [["/wifi"]],
                                     ["wlan0", 100, 4], [True, ["dns"]],
                                     [[["/dev"]]], ["qrtr0", 100, 8, "qmapmux0.1"], [], [True]]
            ns["update"]()
            self.assertIn("qmapmux0.1", ns["CONFIG"].read_text())
            ns["set_dns"].assert_called_once_with(19, False)
            ns["bus"].side_effect = [["802-11-wireless", True, "/active"], [["/wifi"]],
                                     ["wlp1s0", 100, 2], []]
            ns["update"]()
            ns["set_dns"].assert_called_with(19, True)
            self.assertFalse(ns["CONFIG"].exists())
            ns["OWNER"].write_text("19 qmapmux0.0")
            ns["set_dns"].reset_mock()
            ns["restore"]()
            ns["set_dns"].assert_not_called()


if __name__ == "__main__":
    unittest.main()
