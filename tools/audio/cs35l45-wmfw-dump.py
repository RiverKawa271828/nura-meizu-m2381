#!/usr/bin/env python3
# cs35l45-wmfw-dump.py — WMDR .bin / WMFW .wmfw 结构解析器（cs_dsp 视角）
# 用途：注入块落地性定谳（2026-12-06）——镜像 fork drivers/firmware/cirrus/cs_dsp.c
# 的解析规则（wmfw.h v3 格式），离线核对 alg region 类型 / xm_base / item offset 语义。
#
# ★Halo2 packed 线格式（2026-12-06 破解，五锚点定谳：vendor=2 / fw=0x4FA00 /
#   v0.61.0 / xm_base=0x190 / n_algs=5，与设备 debugfs 反推 base 互证）：
#   每 12 字节 = 3 个 BE32 寄存器 R0 R1 R2，装 4 个 24bit 真 word：
#     R0 = w0[23:0] ++ w1[23:16]      （w0 低 24 位 + w1 高 8 位）
#     R1 = w1[15:0] ++ w2[15:0]
#     R2 = w2[23:16] ++ w3[23:0]
#   解码：w0=R0&0xFFFFFF; w1=((R1&0xFFFF)<<8)|(R0>>24&0xFF);
#         w2=((R2&0xFF)<<16)|(R1>>16&0xFFFF); w3=(R2>>8)&0xFFFFFF
#
# 判据锚点（fork 源码，勿凭记忆）：
#   wmfw region 头 = [offset: 3B LE][type: 1B][len: 4B LE]（cs_dsp.c:1606-1607
#     offset=le32&0xffffff / type=be32&0xff 同一 union）；步进 = 8+len 无对齐补齐
#   WMDR item = <le16 offset><le16 type><le32 id><le32 ver><le32 offset32><le32 len>
#     （cs_dsp.c:2285-2296；offset=裸字节尾加 reg=region_to_reg(base)+offset）
#   ctl offset = 词（region_to_reg 内 *stride）；bin item offset = 字节（尾加）——两套单位
#   CS35L45_DSP1_XMEM_UNPACK24_0=0x02800000 / YMEM_UNPACK24_0=0x34000000（cs35l45.h）
#   设备活体：CSPL_ENABLE @XM word0 = reg 0x2800808 ⇒ alg 0xCD xm_base=0x202；
#             CSPL_CONFIG @YM word0x66 = reg 0x3400234 ⇒ ym_base=0x27
#
# 用法: cs35l45-wmfw-dump.py <file.bin|file.wmfw>
import struct, sys

REGION_NAMES = {
    0x02: "PM", 0x03: "DM", 0x04: "ZM", 0x05: "XM(UNPACK24)", 0x06: "YM(UNPACK24)",
    0x10: "PM_PACKED", 0x11: "XM_PACKED", 0x12: "YM_PACKED",
    0xf0: "ABSOLUTE", 0xf2: "ALGORITHM_DATA", 0xfc: "METADATA", 0xfe: "NAME_TEXT", 0xff: "INFO_TEXT",
}

def rname(t):
    return REGION_NAMES.get(t, "?0x%02x" % t)

def unpack_halo_packed(data):
    """Halo2 packed 解码（见文件头注）：12B 组 3×BE32 寄存器 → 4×24bit 真 word。"""
    words = []
    for g in range(len(data) // 12):
        r0, r1, r2 = struct.unpack(">III", data[g*12:g*12+12])
        words += [r0 & 0xFFFFFF,
                  ((r1 & 0xFFFF) << 8) | ((r0 >> 24) & 0xFF),
                  ((r2 & 0xFF) << 16) | ((r1 >> 16) & 0xFFFF),
                  (r2 >> 8) & 0xFFFFFF]
    return words

def be_words(data):
    """裸字节数据按大端 32bit 切词（type 5/6 unpacked region 的内存映像）。"""
    return [struct.unpack(">I", data[i:i+4])[0] for i in range(0, len(data) - 3, 4)]

def parse_halo_alg_table(words, src, win_base):
    """wmfw_halo_id_hdr @ XM 数据块头（全 BE，wmfw.h:99-106）。"""
    if len(words) < 10:
        print(f"    ({src}: 太短，非 alg 表)")
        return
    core_id, block_rev, vendor_id, fw_id, fw_ver, xm_base, xm_size, ym_base, ym_size, n_algs = words[:10]
    print(f"    halo_id[{src}]: core=0x{core_id:X} blkrev=0x{block_rev:X} vendor=0x{vendor_id:X} "
          f"fw=0x{fw_id:X} v{(fw_ver>>16)&0xff}.{(fw_ver>>8)&0xff}.{fw_ver&0xff} "
          f"xm_base=0x{xm_base:X} xm_size=0x{xm_size:X} ym_base=0x{ym_base:X} ym_size=0x{ym_size:X} n_algs={n_algs}")
    off = 10
    for i in range(min(n_algs, 16)):
        if off + 6 > len(words):
            print(f"    alg 表在 {i}/{n_algs} 处截断（词不足）")
            break
        aid, aver, axb, axs, ayb, ays = words[off:off+6]
        mark = "  <== CSPL/prot" if aid == 0xCD else ""
        print(f"    alg[{i}] id=0x{aid:<6X} ver=v{(aver>>16)&0xff}.{(aver>>8)&0xff}.{aver&0xff} "
              f"xm_base=0x{axb:X} xm_size=0x{axs:X} ym_base=0x{ayb:X} ym_size=0x{ays:X}{mark}")
        if aid == 0xCD:
            reg_cal_r = win_base + axb * 4 + 28
            print(f"      -> 注入块写址(type5,off=28B) = 0x{reg_cal_r:X}"
                  f"（活体 CAL_R reg=0x2800824 ⇒ {'命中' if reg_cal_r == 0x02800824 else '未命中'}）")
        off += 6

def dump_wmdr(data, path):
    assert data[:4] == b"WMDR", "not a WMDR bin"
    hdr_len = struct.unpack("<I", data[4:8])[0]
    rev = struct.unpack(">I", data[8:12])[0] & 0xFF
    ver = struct.unpack("<I", data[12:16])[0]
    print(f"== WMDR bin: {path}")
    print(f"  hdr_len={hdr_len} rev={rev} fw_ver=v{(ver>>16)&0xff}.{(ver>>8)&0xff}.{ver&0xff} total={len(data)}")
    pos = hdr_len
    idx = 0
    while pos < len(data):
        if len(data) - pos < 20:
            print(f"  [trailer {len(data)-pos}B @ {pos}] {data[pos:].hex()}")
            break
        off, typ = struct.unpack("<HH", data[pos:pos+4])
        wid, wver, off32, ln = struct.unpack("<IIII", data[pos+4:pos+20])
        d = data[pos+20:pos+20+ln]
        note = ""
        if typ & 0xff00:  # 特殊块 type 在高字节（0xFE00/0xFF00/0xFC00/0xF000）
            note = "SPECIAL %r" % d[:min(ln, 48)]
        elif ln == 16:
            note = "d_be=%s" % (struct.unpack(">4i", d),)
        print(f"  item[{idx:2d}] @byte{pos:6d} type={rname(typ & 0xff):<18} id=0x{wid:X} "
              f"off=0x{off:X}({off}B=word{off//4}) off32=0x{off32:X} len={ln:6d} "
              f"ver=v{(wver>>16)&0xff}.{(wver>>8)&0xff}.{wver&0xff} {note}")
        pos += (ln + 20 + 3) & ~3  # 内核对齐步进（cs_dsp.c:2412 (len+hdr+3)&~3）
        idx += 1

def dump_wmfw(data, path):
    assert data[:4] == b"WMFW", "not a WMFW firmware"
    hdr_len = struct.unpack("<I", data[4:8])[0]
    rev = struct.unpack("<H", data[8:10])[0]
    core, ver = data[10], data[11]
    print(f"== WMFW firmware: {path}")
    print(f"  hdr_len={hdr_len} rev={rev} core=0x{core:X} fw_ver={ver} total={len(data)}")
    pos = hdr_len
    seen_id_hdr = False
    while pos + 8 <= len(data) - 12:
        off3 = data[pos] | (data[pos+1] << 8) | (data[pos+2] << 16)
        typ = data[pos+3]
        ln = struct.unpack("<I", data[pos+4:pos+8])[0]
        body = data[pos+8:pos+8+ln]
        print(f"  region @byte{pos:7d} off=0x{off3:<6X} type={rname(typ):<18} len={ln:7d}")
        if typ in (0x11, 0x12, 0x10):
            words = unpack_halo_packed(body)
        elif typ in (0x05, 0x06):
            words = be_words(body)
        else:
            words = None
        if words is not None and len(words) >= 10:
            if not seen_id_hdr:
                parse_halo_alg_table(words, f"{rname(typ)}@0x{off3:X}", 0x02800000)
                seen_id_hdr = True
            else:
                print(f"    first6={[hex(w) for w in words[:6]]}")
        elif typ in (0xfe, 0xff):
            print(f"    text: {body[:80]!r}")
        elif typ == 0xfc:
            p = 0
            while p + 4 <= len(body):
                t, l2 = struct.unpack("<HH", body[p:p+4])
                print(f"    meta t=0x{t:X} len={l2}: {body[p+4:p+4+min(l2,48)]!r}")
                p += 4 + l2
        pos += 8 + ln
    ts, crc = struct.unpack("<QI", data[-12:])
    print(f"  footer: ts={ts} crc=0x{crc:X}")

if __name__ == "__main__":
    path = sys.argv[1]
    data = open(path, "rb").read()
    if data[:4] == b"WMDR":
        dump_wmdr(data, path)
    elif data[:4] == b"WMFW":
        dump_wmfw(data, path)
    else:
        sys.exit("unknown magic %r" % data[:4])
