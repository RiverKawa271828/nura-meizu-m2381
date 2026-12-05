#!/usr/bin/env python3
# cs35l45-cali-inject.py — append CSPL calibration XM words to a WMDR .bin
# (12-01 proven recipe, card §0: one coeff item, type=WMFW_ADSP2_XM(5),
#  alg id 0xCD, ver 0x814E0000, data = words 7..10 at item offset 28:
#  CAL_R, CAL_AMBIENT, CAL_STATUS, CAL_CHECKSUM)
# 用法: cs35l45-cali-inject.py <in.bin> <out.bin> <CAL_R> <AMBIENT> <STATUS> <CHECKSUM>
import struct, sys

src, dst, cal_r, amb, status, csum = sys.argv[1:7]
cal_r, amb, status, csum = int(cal_r), int(amb), int(status), int(csum)

data = open(src, "rb").read()

hdr_len = struct.unpack("<I", data[4:8])[0]
base = hdr_len + 16  # wmfw_coeff_hdr: magic4+len4+rev4+core4
assert data[:4] == b"WMDR", "not a WMDR .bin"
# 尾部 4 字节对齐（防原文件尾不对齐）
pad = (-len(data[base:])) % 4

item = struct.pack("<HHIIII", 28, 5, 0xCD, 0x814E0000, 0, 16)
item += struct.pack(">iiii", cal_r, amb, status, csum)

open(dst, "wb").write(data + b"\x00" * pad + item)
print("injected %s -> %s: CAL_R=%d AMB=%d STATUS=%d CKSUM=%d (+%d bytes, pad %d)"
      % (src, dst, cal_r, amb, status, csum, len(item), pad))
