#!/usr/bin/env python3
"""Check the FdtBlob in a Mu-Silicium m2381 Android boot image."""

import hashlib
import gzip
import lzma
import struct
import sys
import uuid
from pathlib import Path


LZMA_SECTION = uuid.UUID("ee4e5898-3914-4259-9d6e-dc7bd79403cf").bytes_le
FDT_BLOB = uuid.UUID("25462cda-221f-47df-ac1d-259cfaa4e326").bytes_le


def firmware_volumes(payload):
    yield payload
    offset = payload.find(LZMA_SECTION, 4)
    while 0 <= offset <= len(payload) - 20:
        start = offset - 4
        size = int.from_bytes(payload[start:start + 3], "little")
        data_offset = struct.unpack_from("<H", payload, offset + 16)[0]
        if payload[start + 3] == 2 and 24 <= data_offset < size <= len(payload) - start:
            yield lzma.decompress(payload[start + data_offset:start + size], format=lzma.FORMAT_ALONE)
        offset = payload.find(LZMA_SECTION, offset + 16)


def fdt_blobs(volume):
    start = volume.find(FDT_BLOB)
    while 0 <= start <= len(volume) - 28:
        # A normal FFS header is 24 bytes. FdtBlob's first section is RAW.
        section = start + 24
        size = int.from_bytes(volume[section:section + 3], "little")
        if volume[section + 3] == 0x19 and 4 <= size <= len(volume) - section:
            yield volume[section + 4:section + size]
        start = volume.find(FDT_BLOB, start + 16)


def main():
    image = Path(sys.argv[1]).read_bytes()
    pin = Path(sys.argv[2]).read_text().splitlines()
    expected, name = next(line.split() for line in pin if line.strip() and not line.startswith("#"))
    if name != "sm8550-meizu-20.dtb" or len(expected) != 64:
        sys.exit("Invalid rescue DTB pin")
    if len(image) < 4096 or image[:8] != b"ANDROID!" or struct.unpack_from("<I", image, 40)[0] != 4:
        sys.exit("error: expected a version 4 Android boot image for Meizu 20 Mu")
    kernel_size = struct.unpack_from("<I", image, 8)[0]
    try:
        payload = gzip.decompress(image[4096:4096 + kernel_size])
        if any(hashlib.sha256(blob).hexdigest() == expected for volume in firmware_volumes(payload) for blob in fdt_blobs(volume)):
            print("Mu FdtBlob matches the pinned rescue DTB")
            return
    except (OSError, EOFError, lzma.LZMAError):
        sys.exit("error: could not decompress the Meizu 20 Mu firmware")
    sys.exit("error: Meizu 20 Mu FdtBlob differs from the pinned rescue DTB")


if __name__ == "__main__":
    main()
