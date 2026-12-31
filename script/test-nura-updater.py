#!/usr/bin/env python3
"""Exercise the packaged Nura backend using ordinary files only.

Pass the installed .pyz and a decompressed Nura ESP copy. Never pass a device.
"""
import argparse
from pathlib import Path
import re
import subprocess
import sys
import tempfile
from unittest.mock import patch
import zipfile


def reject(fn, *args):
    try:
        fn(*args)
    except ValueError:
        return
    raise AssertionError(f'Expected rejection by {fn.__name__}')


def put(root, name, data):
    dest = root/name
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_bytes(data)


def test(app, esp):
    assert app.is_file() and esp.is_file()
    sys.path.insert(0, str(app.resolve()))
    import planner as p
    import bootmenu
    import boottrial
    assert p.PROFILE == 'nura' and p.NURA and p.DEVICE_PACKAGE == 'device-meizu-meizu20'
    with zipfile.ZipFile(app) as archive:
        p.verify_updater(archive)
    data = esp.read_bytes()
    volume = bootmenu.Volume(data)
    _, main, _ = bootmenu.parse(volume)
    uuid = re.search(r'root=UUID=(\S+)',main)[1]
    paths = ('EFI/BOOT/BOOTAA64.EFI','nura/sm8550-meizu-20.dtb','nura/initramfs.img')
    boot = [subprocess.check_output(['mcopy','-i',esp,'::/'+f,'-']) for f in paths]
    bootmenu.check_payloads(volume, uuid, boot)
    reject(bootmenu.check_payloads,volume,uuid,[boot[0],b'bad',boot[2]])
    reject(bootmenu.arguments,main.replace('nura.boot=', 'marathon.boot='),uuid,False)
    with tempfile.TemporaryDirectory() as td:
        work = Path(td)
        current, target, image = work/'current', work/'target', work/'next.ext4'
        for name, payload in zip(p.BOOT, boot, strict=True):
            put(target, name, payload)
        put(target,'usr/libexec/meizu20-update.pyz',app.read_bytes())
        put(target,'etc/fstab',f'UUID={uuid} / ext4 defaults 0 0\n'.encode())
        put(current,'etc/systemd/system/devshell.service',b'old service')
        reject(boottrial.check_shared,current)
        (current/'etc/systemd/system/devshell.service').unlink()
        record = work/'record'
        record.mkdir()
        put(record,'shared',boottrial.shared_digest(current).encode())
        boottrial.check_shared(current,record)
        put(current,'etc/modprobe.d/changed.conf',b'changed')
        reject(boottrial.check_shared,current,record)
        for ui,other in [('phosh','plasma-mobile'),('plasma-mobile','phosh')]:
            db = '\n\n'.join('P:'+pkg+'\nV:1-r0' for pkg in (
                ui,'postmarketos-ui-'+ui,p.TOOL,p.DEVICE_PACKAGE,'linux-meizu-meizu20')).encode()
            for root, rev in [(current,207),(target,208)]:
                put(root,p.DB,db)
                put(root,p.RELEASE,f'NURA_M2381={rev:08d}\nDESKTOP={ui}\n'.encode())
            subprocess.run(['mkfs.ext4','-F','-q','-U',uuid,'-d',target,image,'128M'],check=True)
            with patch.object(p,'desktop',return_value=ui):
                p.inspect_pair(current,image,data)
                reject(p.version,f'NURA_M2381=00000208\nDESKTOP={other}\n')
                reject(p.inventory,db+b'\n\nP:device-meizu-meizu20-marathon\nV:1-r0')
                reject(p.inventory,db.replace(ui.encode(),other.encode()))
                name = 'meizu20-nura-20270101-abcdef012345'
                folder = work/ui
                folder.mkdir()
                for ext in ['mu.img','esp.img',ui+'.root.ext4.zst']:
                    (folder/(name+'.'+ext+'.zip')).touch()
                assert p.archive_members(folder)[2].endswith('.'+ui+'.root.ext4.zst')
                (folder/(name+'.'+ui+'.root.ext4.zst.zip')).rename(folder/'meizu20-duranium-20270101-abcdef0.root.ext4.zst.zip')
                reject(p.archive_members,folder)
            image.unlink()
            print('PASS',ui,'Nura backend, paired boot files and rejection checks')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('app',type=Path)
    parser.add_argument('esp',type=Path)
    args = parser.parse_args()
    test(args.app,args.esp)
