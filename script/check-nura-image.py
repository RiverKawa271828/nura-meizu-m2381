#!/usr/bin/env python3
"""Verify update prerequisites inside a newly built ext4, without mounting it."""
import argparse
import io
from pathlib import Path
import subprocess
import zipfile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('rootfs',type=Path)
parser.add_argument('aport',type=Path)
parser.add_argument('desktop',choices=('plasma-mobile','phosh'))
parser.add_argument('revision',type=int)
args = parser.parse_args()


def read(path):
    data = subprocess.check_output(['debugfs','-R','cat /'+path,args.rootfs],stderr=subprocess.PIPE)
    if not data:
        raise SystemExit('Missing update input: '+path)
    return data


marker = f'NURA_M2381={args.revision:08d}\nDESKTOP={args.desktop}\n'.encode()
if read('usr/lib/nura-release') != marker:
    raise SystemExit('Nura desktop or release mismatch')
for path in ('usr/lib/apk/db/installed','usr/lib/apk/db/scripts.tar.gz','usr/lib/apk/db/triggers',
             'var/lib/systemd-apk/installed.units','etc/apk/world','usr/libexec/meizu20-update',
             'usr/share/ringlight/UpdatePage.qml','usr/share/polkit-1/actions/org.meizu20.tools.update.policy'):
    read(path)
with zipfile.ZipFile(io.BytesIO(read('usr/libexec/meizu20-update.pyz'))) as app:
    expected = {'distribution':b'nura','resume-protocol':b'1'}
    for name in ('bootmenu.py','boottrial.py','planner.py','toolbox.py','__main__.py'):
        expected[name] = (args.aport/name).read_bytes()
    if sorted(app.namelist())!=sorted(expected) or any(app.read(k)!=v for k,v in expected.items()):
        raise SystemExit('Updater does not match the pinned Nura backend')
print('Nura release, APK metadata, UI and updater verified:', args.desktop)
