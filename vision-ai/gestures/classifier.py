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
        self.driver = None        # told by the game: True in a vehicle, False on foot, None when it did not say
        self.cal = Calibration()
        self.reset()

    def reset(self):
        self.f_img, self.f_world = Smooth(), Smooth(2.5, 1.2)
        self.t = None
        self.last, self.since = {}, {}
        self.crouch = self.autowalk = False
        self.prev_sy, self.vy, self.pull = None, 0., {"l": 0., "r": 0.}
        self.armed = {"l": True, "r": True, "lean": True, "ri": True, "la": True}
        self.gait = {}
        self.level, self.driving, self.pace = None, False, 0.
        self.run_t = -9.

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

    def _steps(self, key, sig, amp, t, per=1., least=4):
        """Steps per second in a signal that swings up and down. Counts its turning points, so slow drift
        (leaning, sitting back) does not matter. per = turning points that make one step."""
        g = self.gait.setdefault(key, {"hi": sig, "lo": sig, "dir": 0, "turns": []})
        g["hi"], g["lo"] = max(g["hi"], sig), min(g["lo"], sig)
        if g["turns"] and t - g["turns"][-1] > .9:       # a pause: what comes next is a new run
            g["turns"] = []
        if g["dir"] >= 0 and g["hi"] - sig > amp:
            g.update(dir=-1, lo=sig, turns=g["turns"] + [t])
        elif g["dir"] <= 0 and sig - g["lo"] > amp:
            g.update(dir=1, hi=sig, turns=g["turns"] + [t])
        g["turns"] = q = [x for x in g["turns"] if t - x < 2.1]
        if len(q) < least or t - q[-1] > .75:
            return 0.
        gap = np.diff(q)
        return float(1 / np.mean(gap) / per) if gap.max() < min(5 * gap.min() + .2, .9) else 0.

    def update(self, track, t):
        out = {"conf": 0., "cal": self.cal.ready, "held": {}, "walk": 0., "wheel": None, "drive": 0, "head": [0, 0], "arms": {}, "fists": [False, False], "events": []}
        if "img" not in track:
            self.f_img.x = self.f_world.x = None
            self.crouch, self.level, self.driving, self.pace = False, None, False, 0.
            self.gait = {}
            return out
        dt = min(max(t - self.t, 1e-3), 1.) if self.t is not None else 1 / 30
        self.t, vis = t, track["vis"]
        out["conf"] = conf = round(float(vis[[NOSE, L_SH, R_SH]].mean()), 3)
        p, w = self.f_img(track["img"], dt), self.f_world(track["world"], dt)
        if conf < min(self.min_conf, .6):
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
            self.cal.feed(m, dt)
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

        # marching and running on the spot. Any one of these is enough, so it also works sitting close, with no legs in view:
        # knees going up in turn, the bob of the shoulders, or arms pumping. Unfiltered points: smoothing would flatten quick steps.
        r = track["img"]
        hands = vis[L_WR] > .4 and vis[R_WR] > .4
        pace = 0.
        if self.driver is not True and t - self.last.get("punch", -9) > .8:
            if vis[L_KN] > .5 and vis[R_KN] > .5:
                pace = self._steps("knees", (r[L_KN][1] - r[R_KN][1]) / sw, .2 / s, t, least=3)
            pace = max(pace, self._steps("bob", (r[L_SH][1] + r[R_SH][1]) / 2 / sw, .055 / s, t, 2.))
            if hands:
                arms = self._steps("arms", (r[L_WR][1] - r[R_WR][1]) / sw, .3 / s, t)
                pace = max(pace, arms if arms > 1.5 or self.driver is False else 0.)      # slower than that may be steering
        else:
            self.gait = {}

        # squat (hold) and jump (edge)
        self.crouch = dy > (.32 if self.crouch else .50) / s + (.3 if pace else 0.)
        low = self._for("low", self.crouch, t) > .10
        if low:
            held["crouch"] = True
        if dy < -(.26 if not pace else .42) / s and self.vy < -.8 and not low:
            self._fire("jump", ev, t)

        # lean: the shoulders must both shift and tilt
        side = "dodge_left" if dx > 0 else "dodge_right"
        if abs(dx) > .42 / s and tilt * dx > 0 and abs(tilt) > .10 and abs(dy) < .5 and not pace:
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
                    and abs(climb) < 5 and t - self.pull[k] < .4 and not both and not pace and self.driver is not True):
                self.armed[k] = False
                self._fire("punch", ev, t)
        self.level = level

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

        # invisible steering wheel: both hands forward at chest height; the line between them is the wheel.
        # Both hands up beside the face (never one alone): brake, then reverse. It still steers.
        a, c = w[L_WR] - w[L_SH], w[R_WR] - w[R_SH]
        span = float(np.linalg.norm((w[L_WR] - w[R_WR])[:2])) / ws
        high = (hands and max(p[L_WR][1], p[R_WR][1]) < sc[1] - .10 * sw and min(p[L_WR][1], p[R_WR][1]) > p[NOSE][1] - 1.7 * sw
                and abs(p[L_WR][0] - p[R_WR][0]) > (.5 if self.driver else 1.3) * sw)
        grip = (min(fwd["l"], fwd["r"]) > (.28 if self.driving or self.driver else .45) and .4 < span < 2.4
                and -1.5 * ws < min(a[1], c[1]) and max(a[1], c[1]) < .8 * ws)
        if self.driver is False or pace:      # on foot, or running: swinging hands are not a steering wheel
            grip = high = False
        back = self._for("back", high, t) > .12
        self.driving = bool(grip or high)
        if grip or back:
            ang = math.atan2(w[L_WR][1] - w[R_WR][1], max(w[L_WR][0] - w[R_WR][0], .05))
            ang = math.copysign(max(abs(ang) - .08, 0), ang)
            out["wheel"] = round(float(np.clip(ang / .62, -1, 1)), 3)
            out["drive"] = -1 if back else 1

        if self.driving or low:
            pace = 0.
        self.pace += (min(pace, 5.) - self.pace) * min(dt * (7 if pace > self.pace else 5), 1)
        going = self.pace if pace else 0.
        out["walk"] = round(max(min(.35 + going / 3.2, 1.) if going > .5 else 0., 1. if self.autowalk else 0.), 2)
        # quick to start, slow to let go: at a few pictures per second some steps are missed
        if self._for("run", going > 2.35, t) > .25:
            self.run_t = t
        if going and t - self.run_t < .7:
            held["sprint"] = True

        # combat stance: both fists up in front of the chest (guard pose when finger tracking is off)
        up = {k: p[wr][1] < p[sh][1] + .35 * sw and p[wr][1] > p[NOSE][1] - .5 * sw and p[el][1] > p[wr][1] and vis[wr] > .5
              for k, sh, el, wr in (("l", L_SH, L_EL, L_WR), ("r", R_SH, R_EL, R_WR))}
        closed = track.get("hands") is None or (fists["l"] is not False and fists["r"] is not False)
        near = abs(p[L_WR][0] - p[R_WR][0]) < 1.3 * sw
        if pace == 0 and self._for("guard", up["l"] and up["r"] and closed and near, t) > .2:
            held["stance"] = True

        # optional stealth: head turned well away while the shoulders stay in view (never "no face" alone)
        away = abs(yaw) > .85 and vis[[L_SH, R_SH]].min() > .6 and abs(dx) < .6 and track.get("face") is not True
        if self.stealth and self._for("away", away, t) > .4:
            held["crouch"] = True

        calm = abs(dx) < .2 and abs(dy) < .12 and abs(tilt) < .08 and not held and pace == 0
        if self._for("calm", calm, t) > 1.:
            self.cal.drift(m, min(dt * .15, .05))
        return out
