#!/usr/bin/env python3
"""Package one or both verified Nura desktops without duplicating Mu and ESP."""
import argparse
import gzip
import hashlib
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import zipfile

MU_SHA = '1ad82a74643fb1264f11c3078a4f69f2046eb870821d3134a138c8cdf10fa3fb'


def digest(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def pack(directory, name, source):
    path = directory / (name + '.zip')
    # The pinned Mu from r200-inputs may carry a Unix epoch mtime.
    with zipfile.ZipFile(path, 'x', zipfile.ZIP_STORED, strict_timestamps=False) as archive:
        archive.write(source, name)
    if path.stat().st_size >= 2**31:
        raise ValueError(f'GitHub Release size limit: {name}')
    with zipfile.ZipFile(path) as archive:
        if archive.namelist() != [name] or archive.testzip():
            raise ValueError(f'ZIP verification failed: {name}')


def package(dest, base, mu, esp, roots):
    if not re.fullmatch(r'meizu20-nura-[0-9]{8}-[a-f0-9]{7,40}', base):
        raise ValueError('Invalid Nura image name')
    if not roots or not roots.keys() <= {'phosh', 'plasma-mobile'} or digest(mu) != MU_SHA:
        raise ValueError('Unexpected desktop or Mu')
    if dest.exists():
        raise FileExistsError(dest)
    with tempfile.TemporaryDirectory(dir=dest.parent) as temp:
        work = Path(temp)
        stage = work/'out'
        stage.mkdir()
        raw = work/'esp'
        with gzip.open(esp) as stream, raw.open('xb') as output:
            shutil.copyfileobj(stream, output)
        if raw.stat().st_size != 100*1024**2:
            raise ValueError('Invalid ESP size')
        menu = subprocess.check_output(['mcopy', '-i', raw, '::/nura/boot.conf', '-'])
        if b'nura.boot=1 nura.entry=0 ' not in menu or b'[1]' not in menu:
            raise ValueError('Missing Nura main or rescue entry')
        pack(stage, base+'.mu.img', mu)
        pack(stage, base+'.esp.img', raw)
        for desktop, root in roots.items():
            uuid = subprocess.check_output(['blkid', '-p', '-s', 'UUID', '-o', 'value', root]).strip()
            marker = subprocess.check_output(['debugfs','-R','cat /usr/lib/nura-release',root])
            if (not uuid or b'root=UUID='+uuid+b' ' not in menu or
                    not re.fullmatch(rb'NURA_M2381=[0-9]{8}\nDESKTOP='+desktop.encode()+rb'\n', marker)):
                raise ValueError(f'Unpaired root or incorrect desktop: {desktop}')
            subprocess.run(['e2fsck','-fn',root], check=True)
            zst = work/'root.ext4.zst'
            subprocess.run(['zstd','-q','-T0','-10',root,'-o',zst], check=True)
            subprocess.run(['zstd','-qt',zst], check=True)
            pack(stage, f'{base}.{desktop}.root.ext4.zst', zst)
            zst.unlink()
        sums = ''.join(f'{digest(p)}  {p.name}\n' for p in sorted(stage.glob('*.zip')))
        (stage/'SHA256SUMS').write_text(sums)
        subprocess.run(['sha256sum','-c','SHA256SUMS'], cwd=stage, check=True)
        stage.rename(dest)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('dest', type=Path)
    parser.add_argument('base')
    parser.add_argument('mu', type=Path)
    parser.add_argument('esp', type=Path)
    for ui in ('plasma-mobile','phosh'):
        parser.add_argument('--'+ui, type=Path)
    args = parser.parse_args()
    package(args.dest, args.base, args.mu, args.esp,
            {k:v for k,v in [('plasma-mobile',args.plasma_mobile),('phosh',args.phosh)] if v})
