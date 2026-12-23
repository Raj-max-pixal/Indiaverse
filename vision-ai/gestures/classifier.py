"""Turns body landmarks into game actions. Pure maths: no camera, no MediaPipe, easy to test."""
import math

import numpy as np

from calibration.calibration import Calibration

NOSE, L_EAR, R_EAR, L_SH, R_SH, L_EL, R_EL, L_WR, R_WR, L_HIP, R_HIP, L_KN, R_KN = 0, 7, 8, 11, 12, 13, 14, 15, 16, 23, 24, 25, 26


class Smooth:
    """One-Euro filter: steady when still, quick when moving."""

    def __init__(self, cut=1.7, beta=.9):
        self.cut, self.beta, self.x, self.dx = cut, beta, None, None

    def __call__(self, x, dt):
        if self.x is None or dt > .5:
            self.x, self.dx = x, np.zeros_like(x)
            return x
        k = lambda c: 1 / (1 + 1 / (2 * math.pi * c * dt))
        self.dx = self.dx + (((x - self.x) / dt) - self.dx) * k(1.)
        self.x = self.x + (x - self.x) * k(self.cut + self.beta * np.abs(self.dx) * 4)
        return self.x


def unit(v):
    return v / max(np.linalg.norm(v), 1e-6)


def is_fist(h):
    """At least three fingertips closer to the wrist than their middle joints."""
    d = np.linalg.norm(h - h[0], axis=1)
    return sum(d[t] < d[p] * 1.05 for t, p in ((8, 6), (12, 10), (16, 14), (20, 18))) >= 3


class Classifier:
    COOLDOWN = {"jump": .7, "punch": .35, "dodge_left": .8, "dodge_right": .8, "interact": 1., "autowalk": 1.}

    def __init__(self):
        self.sens, self.min_conf, self.stealth = 1., .6, False
        self.cal = Calibration()
        self.reset()

    def reset(self):
        self.f_img, self.f_world = Smooth(), Smooth(2.5, 1.2)
        self.t = None
        self.last, self.since = {}, {}
        self.crouch = self.autowalk = False
        self.prev_sy, self.vy, self.pull = None, 0., {"l": 0., "r": 0.}
        self.armed = {"l": True, "r": True, "lean": True, "ri": True, "la": True}
        self.steps, self.hp, self.slow, self.level = [], 0., None, None
        self.neutral_t = 0.

    def _fire(self, name, ev, t):
        if t - self.last.get(name, -9) >= self.COOLDOWN[name]:
            self.last[name] = t
            ev.append(name)
            return True
        return False

    def _for(self, key, cond, t):
        """Seconds a condition has been continuously true."""
        if not cond:
            self.since.pop(key, None)
            return 0.
        return t - self.since.setdefault(key, t)

    def update(self, track, t):
        out = {"conf": 0., "cal": self.cal.ready, "held": {}, "walk": 0., "wheel": None, "head": [0, 0], "arms": {}, "fists": [False, False], "events": []}
        if "img" not in track:
            self.f_img.x = self.f_world.x = None
            self.crouch, self.steps, self.level = False, [], None
            return out
        dt = min(max(t - self.t, 1e-3), 1.) if self.t is not None else 1 / 30
        self.t, vis = t, track["vis"]
        out["conf"] = conf = round(float(vis[[NOSE, L_SH, R_SH]].mean()), 3)
        p, w = self.f_img(track["img"], dt), self.f_world(track["world"], dt)
        if conf < self.min_conf:
            self.crouch = False
            return out
        for k, s, e, h in (("l", L_SH, L_EL, L_WR), ("r", R_SH, R_EL, R_WR)):
            seen = vis[e] > .45
            out["arms"][k + "u"] = [round(float(x), 3) for x in unit(w[e] - w[s])] if seen else [0, -1, .1]
            out["arms"][k + "f"] = [round(float(x), 3) for x in unit(w[h] - w[e])] if seen and vis[h] > .4 else [0, -1, .2]
        sc = (p[L_SH] + p[R_SH]) / 2
        m = {"sx": sc[0], "sy": sc[1], "sw": float(np.linalg.norm(p[L_SH] - p[R_SH])), "ew": float(abs(p[L_EAR][0] - p[R_EAR][0])),
             "ny": float(p[NOSE][1] - (p[L_EAR][1] + p[R_EAR][1]) / 2), "nx": float(p[NOSE][0] - (p[L_EAR][0] + p[R_EAR][0]) / 2)}
        if not self.cal.ready:
            self.cal.feed(m)
            return out
        b, sw = self.cal.base, self.cal.base["sw"]
        ev, held, s = out["events"], out["held"], self.sens
        dx, dy = (m["sx"] - b["sx"]) / sw, (m["sy"] - b["sy"]) / sw          # in shoulder widths; dy > 0 is lower
        raw_v = 0. if self.prev_sy is None else (dy - self.prev_sy) / dt
        self.prev_sy, self.vy = dy, self.vy * .5 + raw_v * .5
        tilt = math.atan2(p[L_SH][1] - p[R_SH][1], abs(p[L_SH][0] - p[R_SH][0]))   # > 0: leaning to the player's left

        # fists: match detected hands to wrists
        fists = {"l": None, "r": None}
        for h in track.get("hands") or []:
            d = {k: np.linalg.norm(h[0] - p[i]) for k, i in (("l", L_WR), ("r", R_WR))}
            k = min(d, key=d.get)
            if d[k] < .6 * sw:
                fists[k] = bool(is_fist(h))
        out["fists"] = [bool(fists["l"]), bool(fists["r"])]

        # head direction from nose and ears
        hw = max(b["ew"], .2 * sw)
        yaw = math.asin(np.clip((m["nx"] - b["nx"]) / (.75 * hw), -1, 1))
        pitch = float(np.clip((m["ny"] - b["ny"]) / (.9 * hw), -.7, .7))
        out["head"] = [round(yaw, 3), round(pitch, 3)]

        # squat (hold) and jump (edge)
        self.crouch = dy > (.32 if self.crouch else .50) / s
        low = self._for("low", self.crouch, t) > .10
        if low:
            held["crouch"] = True
        if dy < -.26 / s and self.vy < -.8 and not low:
            self._fire("jump", ev, t)

        # lean: the shoulders must both shift and tilt
        side = "dodge_left" if dx > 0 else "dodge_right"
        if abs(dx) > .42 / s and tilt * dx > 0 and abs(tilt) > .10 and abs(dy) < .5:
            if self.armed["lean"] and self._for("lean", True, t) >= .04:
                self._fire(side, ev, t)
                self.armed["lean"] = False
        else:
            self._for("lean", False, t)
            if abs(dx) < .25:
                self.armed["lean"] = True

        # punch: an arm that was bent or hanging a moment ago is now straight and pointing at the camera.
        # One camera judges depth poorly, so this leans on height and straightness more than on distance.
        ws = max(float(np.linalg.norm(w[L_SH] - w[R_SH])), .2)
        fwd, level, straight = {}, {}, {}
        for k, sh, el, wr in (("l", L_SH, L_EL, L_WR), ("r", R_SH, R_EL, R_WR)):
            d = w[wr] - w[sh]
            fwd[k], level[k] = float(d[2] / ws), float(d[1] / ws)
            straight[k] = float(unit(w[el] - w[sh]) @ unit(w[wr] - w[el]))
        for k, wr, o in (("l", L_WR, "r"), ("r", R_WR, "l")):
            climb = 0. if self.level is None else (level[k] - self.level[k]) / dt
            if straight[k] < .35 or level[k] < -1.15:
                self.pull[k], self.armed[k] = t, True
            both = level[o] > -.8 and fwd[o] > .5 and straight[o] > .6     # both arms out is a wheel or a stretch
            if (self.armed[k] and vis[wr] > .4 and fwd[k] > .45 / s and straight[k] > .62 and abs(level[k]) < .8
                    and abs(climb) < 5 and t - self.pull[k] < .4 and not both):
                self.armed[k] = False
                self._fire("punch", ev, t)
        self.level = level

        # combat stance: both fists up in front of the chest (guard pose when finger tracking is off)
        up = {k: p[wr][1] < p[sh][1] + .35 * sw and p[wr][1] > p[NOSE][1] - .5 * sw and p[el][1] > p[wr][1] and vis[wr] > .5
              for k, sh, el, wr in (("l", L_SH, L_EL, L_WR), ("r", R_SH, R_EL, R_WR))}
        closed = track.get("hands") is None or (fists["l"] is not False and fists["r"] is not False)
        near = abs(p[L_WR][0] - p[R_WR][0]) < 1.3 * sw
        if self._for("guard", up["l"] and up["r"] and closed and near, t) > .2:
            held["stance"] = True

        # hand held above the head: right = interact, left = auto-walk
        for k, wr, arm, name in (("r", R_WR, "ri", "interact"), ("l", L_WR, "la", "autowalk")):
            above = p[wr][1] < p[NOSE][1] - .55 * sw and vis[wr] > .5
            other = p[L_WR if k == "r" else R_WR][1] > sc[1]
            if self._for(arm, above and other, t) > .5 and self.armed[arm]:
                self.armed[arm] = False
                if name == "interact":
                    self._fire(name, ev, t)
                else:
                    self.autowalk = not self.autowalk
            if not above:
                self.armed[arm] = True

        # invisible steering wheel: both hands forward at chest height; the line between them is the wheel
        a, c = w[L_WR] - w[L_SH], w[R_WR] - w[R_SH]
        span = float(np.linalg.norm((w[L_WR] - w[R_WR])[:2])) / ws
        if min(fwd["l"], fwd["r"]) > .45 and .4 < span < 2.4 and -1.5 * ws < min(a[1], c[1]) and max(a[1], c[1]) < .8 * ws:
            ang = math.atan2(w[L_WR][1] - w[R_WR][1], max(w[L_WR][0] - w[R_WR][0], .05))
            ang = math.copysign(max(abs(ang) - .08, 0), ang)
            out["wheel"] = round(float(np.clip(ang / .62, -1, 1)), 3)

        # marching: knees when visible, otherwise the bob of the shoulders
        if vis[L_KN] > .6 and vis[R_KN] > .6:
            sig, amp = (p[L_KN][1] - p[R_KN][1]) / sw, .16
        else:
            self.slow = dy if self.slow is None else self.slow + (dy - self.slow) * min(dt * 2.5, 1)
            sig, amp = dy - self.slow, .045
        sgn = 1 if sig > amp / s else (-1 if sig < -amp / s else 0)
        if sgn and sgn != self.hp:
            self.hp = sgn
            self.steps.append(t)
        self.steps = [q for q in self.steps if t - q < 1.4]
        pace = len(self.steps) / 1.4 if len(self.steps) >= 3 and t - self.steps[-1] < .75 else 0.
        out["walk"] = round(max(min(pace / 2.6, 1.), 1. if self.autowalk else 0.), 2)

        # optional stealth: head turned well away while the shoulders stay in view (never "no face" alone)
        away = abs(yaw) > .85 and vis[[L_SH, R_SH]].min() > .6 and abs(dx) < .6 and track.get("face") is not True
        if self.stealth and self._for("away", away, t) > .4:
            held["crouch"] = True

        calm = abs(dx) < .2 and abs(dy) < .12 and abs(tilt) < .08 and not held and pace == 0
        if self._for("calm", calm, t) > 1.:
            self.cal.drift(m, min(dt * .15, .05))
        return out
