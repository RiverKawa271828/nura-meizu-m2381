#!/usr/bin/env python3
"""Import the unmodified Marathon backend, or verify the pinned offline snapshot."""
from pathlib import Path
import argparse
import hashlib
import re
import subprocess

files = ('__main__.py','build.py','planner.py','boottrial.py','bootmenu.py','toolbox.py')
src = 'packaging/packages/meizu20-tools/'
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('marathon',type=Path)
parser.add_argument('aport',type=Path)
parser.add_argument('--import-commit',help='Explicit commit to import after upstream review')
args = parser.parse_args()
recipe = args.aport/'APKBUILD'
original = recipe.read_text()
pin = re.search(r'^_updater_commit=([0-9a-f]{40})$', original, re.M)[1]
rev = args.import_commit or pin
if not re.fullmatch('[0-9a-f]{40}',rev):
    raise SystemExit('Use a full commit ID')
blobs = {name:subprocess.check_output(['git','-C',args.marathon,'show',rev+':'+src+name]) for name in files}
new = original.replace('_updater_commit='+pin, '_updater_commit='+rev)
for name,data in blobs.items():
    new, count = re.subn(r'(?m)^[0-9a-f]{128}(?=  '+re.escape(name)+r'$)',hashlib.sha512(data).hexdigest(),new)
    if count != 1:
        raise SystemExit('Checksum entry missing or duplicated: '+name)
if args.import_commit:
    for name,data in blobs.items():
        (args.aport/name).write_bytes(data)
    recipe.write_text(new)
if recipe.read_text()!=new or any((args.aport/f).read_bytes()!=data for f,data in blobs.items()):
    raise SystemExit('Backend differs from the upstream pin')
print('Shared updater matches Marathon',rev)
