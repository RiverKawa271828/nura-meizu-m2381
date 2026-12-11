#!/usr/bin/env python3
"""dev-ssh-proxy.py — 早启动期的 ssh 通道（devshell :23 未起时用）。

背景：devshell.service 要等 multi-user 才监听；刷机后头 1-2 分钟只有 sshd :22 活。
宿主 TUN 代理会劫持 172.16.42.1，普通 ssh 打不到设备 → 本转发器绑 USB 网卡，
把 127.0.0.1:2222 转到设备 :22。

用法（后台跑）：
  python3 tools/dev-ssh-proxy.py            # 默认接口 = 带 172.16.42.x 的那张
  DEVSHELL_IF=enp… python3 tools/dev-ssh-proxy.py
  另开一窗：sshpass -p 1234 ssh -p 2222 -o StrictHostKeyChecking=no \
      -o UserKnownHostsFile=/dev/null user@127.0.0.1 '<cmd>'
  root 命令 = 机上 `echo 1234 | sudo -S …`（本机无 doas）。
"""
import os
import re
import socket
import subprocess
import sys
import threading

DST = ("172.16.42.1", 22)
LISTEN = ("127.0.0.1", 2222)


def pick_iface() -> str:
    env = os.environ.get("DEVSHELL_IF")
    if env:
        return env
    out = subprocess.run(["ip", "-o", "-4", "addr", "show"], capture_output=True, text=True).stdout
    for line in out.splitlines():
        m = re.match(r"\d+:\s+(\S+)\s+.*\b172\.16\.42\.\d+/", line)
        if m:
            return m.group(1)
    sys.exit("!! 找不到 172.16.42.x 接口（USB 网络没起来？）")


def pipe(a: socket.socket, b: socket.socket) -> None:
    try:
        while True:
            d = a.recv(65536)
            if not d:
                break
            b.sendall(d)
    except OSError:
        pass
    finally:
        for x in (a, b):
            try:
                x.shutdown(socket.SHUT_RDWR)
            except OSError:
                pass


def handle(c: socket.socket, iface: str) -> None:
    s = socket.socket()
    s.setsockopt(socket.SOL_SOCKET, socket.SO_BINDTODEVICE, iface.encode() + b"\0")
    try:
        s.connect(DST)
    except OSError:
        c.close()
        return
    threading.Thread(target=pipe, args=(c, s), daemon=True).start()
    pipe(s, c)


def main() -> int:
    iface = pick_iface()
    srv = socket.socket()
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind(LISTEN)
    srv.listen(8)
    print(f"[dev-ssh-proxy] {LISTEN[0]}:{LISTEN[1]} -> {DST[0]}:{DST[1]} via {iface}", flush=True)
    while True:
        c, _ = srv.accept()
        threading.Thread(target=handle, args=(c, iface), daemon=True).start()


if __name__ == "__main__":
    sys.exit(main())
