"""Learns the player's neutral stance (numbers only, never pictures)."""
import numpy as np

NEED, STILL = 12, .12


class Calibration:
    def __init__(self):
        self.base, self._buf, self._waited = None, [], 0.

    def restart(self):
        self.base, self._buf, self._waited = None, [], 0.

    @property
    def ready(self):
        return self.base is not None

    def feed(self, m, dt=0.):
        """m: dict of raw measurements. Accepts them once the player has held still.
        Asks for less stillness the longer it takes, so a restless player still gets to play."""
        self._waited += dt
        still = STILL * (1 + max(self._waited - 2., 0.))
        self._buf = (self._buf + [m])[-NEED:]
        if len(self._buf) < NEED:
            return
        a = {k: np.array([q[k] for q in self._buf]) for k in m}
        sw = float(np.median(a["sw"]))
        if sw > .05 and np.ptp(a["sx"]) < still * sw and np.ptp(a["sy"]) < still * sw:
            self.base = {k: float(np.median(v)) for k, v in a.items()}

    def drift(self, m, rate):
        """Follow slow posture changes while the player is neutral."""
        for k in ("sx", "sy", "sw"):
            self.base[k] += (m[k] - self.base[k]) * rate
