"""Validate paths inside Meizu MZV1 files, including unshipped test pairs."""
import os
from pathlib import Path
import struct
import unittest

PACKAGE = Path(os.environ.get("PIN_PMAPORTS", Path(__file__).resolve().parents[3] / "pmos_linux/pmos/pmaports")) / "device/downstream/device-meizu-meizu20"
FIRMWARE = Path(os.environ.get("MEIZU_VOICE_DIR", PACKAGE))


def records(data):
    offset = 0
    while offset < len(data):
        iid, param, size, error = struct.unpack_from("<4I", data, offset)
        offset += 16
        end = offset + size
        offset += (size + 7) & ~7
        if error or offset > len(data):
            raise ValueError(f"bad APM record {iid:#x}/{param:#x}")
        yield iid, param, data[end-size:end]


def graph(data):
    magic, count, size, cfg = struct.unpack_from("<4sIII", data)
    first = 16 + 4 * count
    if (magic != b"MZV1" or not 0 < count <= 16 or not 0 < size <= 16384
            or not 0 < cfg <= 16384 or first + size + cfg != len(data)):
        raise ValueError("invalid MZV1 header")
    ids = struct.unpack_from(f"<{count}I", data, 16)
    declared, modules, links = [], {}, set()
    for iid, param, payload in records(data[first:first+size]):
        if param == 0x08001001:
            declared.append(struct.unpack_from("<I", payload, 4)[0])
        elif param == 0x08001002:
            lists, = struct.unpack_from("<I", payload)
            offset = 4
            for _ in range(lists):
                sg, _, total = struct.unpack_from("<3I", payload, offset)
                offset += 12
                if sg not in ids:
                    raise ValueError("unknown subgraph")
                for _ in range(total):
                    kind, instance = struct.unpack_from("<2I", payload, offset)
                    offset += 8
                    if instance in modules:
                        raise ValueError(f"duplicate module {instance:#x}")
                    modules[instance] = kind
            if offset != len(payload):
                raise ValueError("bad module list")
        elif param == 0x08001004:
            total, = struct.unpack_from("<I", payload)
            if len(payload) != 4 + 16 * total:
                raise ValueError("bad connection count")
            links.update(struct.iter_unpack("<4I", payload[4:]))
    if tuple(declared) != ids or len(set(ids)) != count:
        raise ValueError("subgraph header disagrees with OPEN")
    return modules, links, list(records(data[-cfg:]))


def reaches(modules, links, start, end):
    # ACDB also lists ports for optional devices outside this graph.
    seen = set()
    pending = [start]
    while pending:
        node = pending.pop()
        if node in seen or node not in modules:
            continue
        if node == end:
            return True
        seen.add(node)
        pending.extend(dst for src, _, dst, _ in links if src == node)
    return False


class VoiceGraph(unittest.TestCase):
    def test_signal_paths(self):
        for mode, rx, channels in (("earpiece", 0x4615, 1), ("speaker", 0x43b1, 2)):
            with self.subTest(mode=mode):
                modules, links, config = graph((FIRMWARE / f"voice-{mode}.mzv").read_bytes())
                self.assertEqual(modules[rx], 0x0700100a)
                self.assertEqual(modules[0x43af], 0x07001024)
                self.assertTrue(reaches(modules, links, 0x41b1, rx), "broken modem-to-I2S path")
                self.assertTrue(reaches(modules, links, 0x43af, 0x41b0), "broken mic-to-modem path")
                for iid, param, payload in config:
                    self.assertIn(iid, modules)
                formats = {iid: struct.unpack("<IHHI", b) for iid, p, b in config if p == 0x08001017}
                self.assertEqual(formats[rx], (48000, 24, channels, 1))
                # Match voice_set_endpoints from the very first SET_CFG.
                tx = [struct.unpack("<IHHI", b) for iid, p, b in config
                      if iid == 0x43af and p == 0x08001017]
                self.assertEqual(tx, [(48000, 16, 2, 1)])
                if mode == "speaker":
                    self.assertNotIn(0x4044, modules)
                    bypass = (0x4023, 1, 0x418e, 2)
                    self.assertIn(bypass, links)
                    # Reproduce the silent 9440-byte graph without storing a second blob.
                    self.assertFalse(reaches(modules, links - {bypass}, 0x41b1, rx))


if __name__ == "__main__":
    unittest.main()
