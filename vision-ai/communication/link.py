"""Loopback-only UDP link to the game. Nothing here can reach another machine."""
import json
import socket
import uuid

HOST = "127.0.0.1"
TO_GAME, FROM_GAME = 47800, 47801


class Link:
    def __init__(self, to_port=TO_GAME, from_port=FROM_GAME):
        self.session = uuid.uuid4().hex[:8]
        self.seq = 0
        self.dest = (HOST, to_port)
        self.tx = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.rx = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.rx.bind((HOST, from_port))  # fails if another tracker already runs: that is intended
        self.rx.setblocking(False)

    def _send(self, data):
        try:
            self.tx.sendto(data, self.dest)
        except OSError:
            pass  # the game is not listening yet

    def status(self, text):
        self._send(json.dumps({"v": 1, "t": "status", "session": self.session, "status": text}).encode())

    def state(self, d):
        self.seq += 1
        self._send(json.dumps({"v": 1, "t": "state", "session": self.session, "seq": self.seq, **d}).encode())

    def preview(self, jpeg):
        if len(jpeg) < 60000:
            self._send(b"IVJ1" + jpeg)

    def commands(self):
        out = []
        while True:
            try:
                data, addr = self.rx.recvfrom(4096)
            except (BlockingIOError, ConnectionResetError):  # Windows reports a closed peer as a reset
                return out
            if addr[0] != HOST:
                continue
            try:
                d = json.loads(data)
            except ValueError:
                continue
            if isinstance(d, dict):
                out.append(d)
