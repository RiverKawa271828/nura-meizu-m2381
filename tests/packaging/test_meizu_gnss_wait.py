"""Verify QRTR subscription filtering without a modem."""
import os
import runpy
import struct
import unittest
from pathlib import Path
from unittest.mock import Mock, call, patch

helper = Path(os.environ.get("PIN_PMAPORTS", Path(__file__).resolve().parents[3] / "pmos_linux/pmos/pmaports")) / "device/downstream/device-meizu-meizu20/meizu-gnss-qrtr-wait"
wait_for_loc = runpy.run_path(str(helper))["wait_for_loc"]
control = (1, 0xFFFFFFFE)


class LocationWait(unittest.TestCase):
    def setUp(self):
        self.sock = Mock()
        self.sock.getsockname.return_value = (1, 0)

    def test_late_announcement(self):
        packet = struct.Struct("<5I")
        ready = packet.pack(4, 16, 2, 0, 123)
        self.sock.recvfrom.side_effect = [
            (b"", control), (ready, (1, 123)), (ready + b"x", control),
            (packet.pack(4, 0, 0, 0, 0), control),
            (packet.pack(5, 16, 2, 0, 123), control),
            (packet.pack(4, 16, 2, 0, 0), control),
            (packet.pack(4, 16, 2, 3, 123), control),
            (packet.pack(4, 17, 2, 0, 123), control),
            (ready, control),
        ]
        self.assertTrue(wait_for_loc(self.sock, 10))
        self.assertEqual(self.sock.recvfrom.call_count, 9)
        self.assertEqual(self.sock.sendto.call_args_list, [
            call(packet.pack(10, service, 0, 0, 0), control) for service in (16, 2)
        ])

    def test_loc_after_original_deadline(self):
        dms = (struct.pack("<5I", 4, 2, 1, 0, 81), control)
        loc = (struct.pack("<5I", 4, 16, 2, 0, 124), control)
        self.sock.recvfrom.side_effect = [dms, dms, loc]
        with patch("time.monotonic", side_effect=[0, 0, 4, 4, 36, 37]):
            self.assertTrue(wait_for_loc(self.sock, 35))
        self.assertEqual(self.sock.settimeout.call_args_list, [call(35), call(35), call(3)])

    def test_late_dms_cannot_extend_past_cap(self):
        self.sock.recvfrom.side_effect = [
            (struct.pack("<5I", 4, 2, 1, 0, 81), control), TimeoutError
        ]
        with patch("time.monotonic", side_effect=[0, 0, 30, 30]):
            self.assertFalse(wait_for_loc(self.sock, 35))
        self.sock.settimeout.assert_called_with(15)

    def test_other_node_does_not_extend_deadline(self):
        self.sock.recvfrom.return_value = (struct.pack("<5I", 4, 2, 1, 3, 81), control)
        with patch("time.monotonic", side_effect=[0, 0, 35]):
            self.assertFalse(wait_for_loc(self.sock, 35))
        self.sock.settimeout.assert_called_once_with(35)

    def test_missing_service(self):
        self.sock.recvfrom.side_effect = TimeoutError
        self.assertFalse(wait_for_loc(self.sock, 10))

    def test_unrelated_events_do_not_extend_deadline(self):
        self.sock.recvfrom.return_value = (b"", control)
        with patch("time.monotonic", side_effect=[10, 11, 13]):
            self.assertFalse(wait_for_loc(self.sock, 3))
        self.sock.settimeout.assert_called_once_with(2)


if __name__ == "__main__":
    unittest.main()
