"""Run with python3 tests/packaging/test_meizu_call_audio.py. No phone required."""
import os
import runpy
import struct
import subprocess
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import MagicMock, patch, call

SERVICE = (Path(os.environ.get("PIN_PMAPORTS", Path(__file__).resolve().parents[3] / "pmos_linux/pmos/pmaports")) / "device/downstream"
           / "device-meizu-meizu20/meizu-call-audio")
audio = runpy.run_path(str(SERVICE))["main"].__globals__
ACCOUNT = SimpleNamespace(pw_uid=1000, pw_gid=1000)


class CallAudio(unittest.TestCase):
    def test_both_media_mics_follow_call_lifecycle(self):
        with patch.object(subprocess, "run") as run:
            for mic in ("Mic1", "Mic2"):
                node = f"alsa_input.platform-sound.HiFi__{mic}__source"
                run.return_value.stdout = f"79\t{node}\tPipeWire\n80\tusb_mic\tPipeWire"
                for suspend in (True, False):
                    audio["suspend_media"](ACCOUNT, suspend)
                    sources = [entry.args[0][2:] for entry in run.call_args_list
                               if entry.args[0][1] == "suspend-source"]
                    self.assertEqual(sources, [[node, str(int(suspend))]])
                    run.reset_mock()

    def test_firmware_matches_rx_endpoints(self):
        # The kernel programs mono for the receiver and stereo for the speaker.
        for route, channels in (("earpiece", (3,)), ("speaker", (1, 2))):
            data = SERVICE.with_name(f"voice-{route}.mzv").read_bytes()
            magic, count, graph_size, config_size = struct.unpack_from("<4sIII", data)
            self.assertEqual(magic, b"MZV1")
            offset = 16 + count * 4 + graph_size
            self.assertEqual(offset + config_size, len(data))
            formats = []
            while offset < len(data):
                _, param, size, error = struct.unpack_from("<IIII", data, offset)
                self.assertEqual(error, 0)
                offset += 16
                if param == 0x08001024:
                    formats.append(data[offset:offset + size])
                offset += (size + 7) & ~7
            self.assertEqual(offset, len(data))
            expected = struct.pack("<IHH" + "H" * len(channels), 48000, 24, len(channels), *channels)
            self.assertEqual(formats, [expected, expected])

    def test_mic_order_and_media_restore(self):
        saved = {}
        mixer = MagicMock(return_value="  : values=original")
        with patch.dict(audio, mixer=mixer):
            for mode in ("earpiece", "speaker"):
                controls = audio["mic_controls"](mode)
                self.assertEqual(controls["VA_DEC0 Volume"], "90")
                self.assertEqual(controls["VA_DEC1 Volume"], "90")
            audio["prepare_mic"](saved, "earpiece")
            mixer.assert_any_call("cset", "VA DMIC MUX0", "1")
            mixer.assert_any_call("cset", "VA DMIC MUX1", "2")
            mixer.reset_mock()
            audio["switch_mic"]("speaker")
            self.assertEqual(mixer.call_args_list, [call("cset", "VA DMIC MUX0", "2"),
                                                    call("cset", "VA DMIC MUX1", "1")])
            audio["switch_mic"]("earpiece")
            mixer.reset_mock()
            audio["restore_mic"](saved)
            self.assertEqual(mixer.call_args_list, [
                call("cset", name, "original") for name in reversed(audio["MIC_CONTROLS"])])
            self.assertFalse(saved)

    def test_call_states(self):
        for state, expected in [(1, True), (2, True), (3, False), (4, True),
                                (5, False), (7, False), (None, None)]:
            with self.subTest(state=state):
                objects = {"/modem": {audio["VOICE"]: {"Calls": {"data": ["/old", "/new"]}}}}
                responses = [objects, {"data": 7}, {"data": state}]
                with patch.dict(audio, bus_call=MagicMock(side_effect=responses)):
                    self.assertIs(audio["call_active"](), expected)

    def test_missing_call_does_not_hide_another_active_call(self):
        responses = [{"/modem": {audio["VOICE"]: {}}}, ["/lost", "/active"], None, {"data": 4}]
        with patch.dict(audio, bus_call=MagicMock(side_effect=responses)):
            self.assertTrue(audio["call_active"]())

    def test_timeout_and_invalid_reply_are_unknown(self):
        with patch.object(subprocess, "run", side_effect=[
                subprocess.TimeoutExpired("busctl", 3), SimpleNamespace(stdout="invalid")]):
            self.assertIsNone(audio["call_active"]())
            self.assertIsNone(audio["audio_settings"](ACCOUNT))

    def test_callaudiod_requires_call_mode_and_explicit_unmute(self):
        for mode, speaker, mic, expected in [
            (0, 1, 1, None), (1, True, 1, None), (1, 1, 1, ("speaker", False)),
            (1, 0, 0, ("earpiece", True)), (1, 0, None, ("earpiece", True)),
        ]:
            props = {"AudioMode": {"data": mode}, "SpeakerState": {"data": speaker},
                     "MicState": {"data": mic}}
            with patch.dict(audio, bus_call=MagicMock(return_value=props)):
                self.assertEqual(audio["audio_settings"](ACCOUNT), expected)

    def test_reject_failed_calibration_or_either_direct_mux(self):
        for failed, rcv, spk in [(True, 3, 3), (False, 1, 3), (False, 3, 1)]:
            paths = MagicMock()
            paths.return_value.exists.return_value = failed
            mixer = MagicMock(side_effect=[f": values={rcv}", f": values={spk}"])
            with patch.dict(audio, Path=paths, mixer=mixer), self.assertRaises(OSError):
                audio["check_protection"]()

    def run_service(self, states, settings, times=(), watch=True, fail_setup=False):
        io = MagicMock()
        route = io.route
        route.with_name.return_value = io.mute
        paths = MagicMock()
        paths.return_value.exists.return_value = False
        paths.return_value.glob.return_value = iter([route])
        events = MagicMock()
        # Stop on the first idle wait, just as SIGTERM would.
        def wait(timeout):
            if timeout is None:
                raise KeyboardInterrupt
            return []
        events.select.side_effect = wait
        selector = MagicMock()
        selector.DefaultSelector.return_value.__enter__.return_value = events
        def prepare(saved, mode):
            if fail_setup and io.prepare.call_count == 1:
                raise OSError("busy")
            saved["VA DMIC MUX0"] = "1"

        io.prepare.side_effect = prepare
        io.restore.side_effect = lambda saved: saved.clear()
        with patch.dict(audio, Path=paths, mixer=MagicMock(return_value=": values=3"), selectors=selector, pwd=MagicMock(),
                        subprocess=SimpleNamespace(Popen=MagicMock(), PIPE=-1,
                                                   SubprocessError=subprocess.SubprocessError),
                        call_active=MagicMock(side_effect=states),
                        audio_settings=MagicMock(side_effect=settings),
                        watch_audio=MagicMock(return_value=MagicMock() if watch else None),
                        close_watch=MagicMock(), prepare_mic=io.prepare,
                        restore_mic=io.restore, switch_mic=io.switch, suspend_media=io.media,
                        time=SimpleNamespace(monotonic=MagicMock(side_effect=times))):
            with self.assertRaises(KeyboardInterrupt):
                audio["main"]()
        self.assertEqual([c.args[1] for c in io.media.call_args_list], [True, False])
        self.assertTrue(io.restore.called)
        self.assertEqual(route.write_text.call_args, call("off\n"))
        return io, events

    def test_switch_mute_and_session_outage(self):
        ear, speaker = ("earpiece", False), ("speaker", False)
        io, events = self.run_service([True]*7 + [False],
                                      [ear, ear, speaker, speaker, None, speaker, ("speaker", True)])
        io.switch.assert_called_once_with("speaker")
        self.assertEqual(io.route.write_text.call_args_list,
                         [call("earpiece\n"), call("speaker\n"), call("off\n")])
        self.assertEqual(io.mute.write_text.call_args_list,
                         [call("0\n"), call("0\n"), call("1\n"), call("0\n"), call("1\n")])
        self.assertIn(call(0.25), events.select.call_args_list)

    def test_fast_speaker_reversal_keeps_new_graph_muted(self):
        ear, speaker = ("earpiece", False), ("speaker", False)
        io, _ = self.run_service([True]*4 + [False], [speaker, ear, ear, ear])
        self.assertEqual(io.mute.write_text.call_args_list, [call("1\n"), call("0\n")])

    def test_mute_during_graph_setup(self):
        io, _ = self.run_service([True, True, False], [("earpiece", False), ("earpiece", True)])
        io.mute.write_text.assert_called_once_with("1\n")

    def test_hangup_during_graph_setup(self):
        io, _ = self.run_service([True, False, False], [("earpiece", False)])
        io.mute.write_text.assert_called_once_with("1\n")

    def test_modem_loss_mutes_then_releases(self):
        ear = ("earpiece", False)
        io, events = self.run_service([True, True, None, None, False], [ear, ear], [0, 0, 3])
        self.assertEqual(io.mute.write_text.call_args_list, [call("0\n"), call("1\n")])
        self.assertIn(call(1), events.select.call_args_list)

    def test_retry_partial_setup_without_session_monitor(self):
        io, events = self.run_service([True, True, False], [("speaker", True)]*2,
                                      watch=False, fail_setup=True)
        self.assertEqual(io.prepare.call_count, 2)
        self.assertIn(call(0.5), events.select.call_args_list)


if __name__ == "__main__":
    unittest.main()
