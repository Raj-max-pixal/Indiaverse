"""BodySync gesture tests. Run: python tests/test_bodysync.py   (needs only numpy)

The recordings hold landmarks only: MediaPipe's output for the game's own characters acting out each
gesture on screen (game/tests/mocap.gd). No real person was filmed, so real webcams still need testing."""
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "vision-ai"))
from gestures.classifier import Classifier  # noqa: E402

FAILED = []


def check(name, ok, info=""):
    print("PASS" if ok else "FAIL", name, info)
    if not ok:
        FAILED.append(name)


def load(name):
    z = dict(np.load(ROOT / "tests/data" / f"{name}.npz"))
    for i in range(len(z["vis"])):
        hands = [h.astype(float) for h, n in zip(z["hands"][i], range(int(z["nh"][i])))]
        yield {"img": z["img"][i].astype(float), "world": z["world"][i].astype(float), "vis": z["vis"][i].astype(float), "hands": hands}


def play(name, step=1, drop=None):
    c, out = Classifier(), []
    for i, tr in enumerate(load(name)):
        if i % step == 0:
            t = i / 30
            out.append((t, c.update({"hands": []} if drop and drop[0] < t < drop[1] else tr, t)))
    return c, out


# when each move is acted, in seconds
SCRIPT = {"interact": [(3, 4.7)], "punch": [(5.5, 6.1), (6.7, 7.3)], "dodge_left": [(8.2, 9)], "dodge_right": [(9.8, 10.6)], "jump": [(13.7, 14.4)]}

for who in ("man", "woman"):
    for step in (1, 2):
        c, out = play(who, step)
        tag = f"{who} {30 // step}fps"
        ev = [(t, e) for t, o in out for e in o["events"]]
        for name, spans in SCRIPT.items():
            at = [t for t, e in ev if e == name]
            check(f"{tag} {name}", len(at) == len(spans) and all(a < t < b for t, (a, b) in zip(at, spans)), str([round(t, 2) for t in at]))
        part = lambda a, b: [o for t, o in out if a < t < b]
        check(f"{tag} squat held", all("crouch" in o["held"] for o in part(11.9, 12.4)))
        check(f"{tag} squat released", not any("crouch" in o["held"] for t, o in out if t < 11.4 or t > 13.0))
        check(f"{tag} left hand toggles auto-walk", c.autowalk and not any(o["walk"] for o in part(1.5, 17.4)))
        w = [o["wheel"] for o in part(23.7, 25.9)]
        check(f"{tag} steering wheel turns both ways", None not in w and max(w) > .25 and min(w) < -.25, f"{min(x or 0 for x in w)}..{max(x or 0 for x in w)}")

c, out = play("woman")
check("fists/guard gives combat stance", any("stance" in o["held"] for t, o in out if 15.2 < t < 16.6))
check("no stance outside the guard", not any("stance" in o["held"] for t, o in out if t < 15.2 or 16.7 < t < 23))
c, out = play("man", drop=(17, 19.5))
check("marching on the spot walks", any(o["walk"] > 0 for t, o in out if 20.5 < t < 22.5) and not any(o["walk"] for t, o in out if t > 24))
c, out = play("man", drop=(11.9, 12.1))
check("losing the body lets go of everything", all(not o["held"] and not o["events"] and o["walk"] == 0 for t, o in out if 11.9 < t < 12.1))


def body(track, bob=0., arms=0., knees=0., hz=0., hands=None, legs=False):
    """A still frame of the recording, moved by hand: what a player sitting or standing close to the camera would give."""
    base = next(load("man"))
    noise = np.random.default_rng(3)
    c, out = Classifier(), []
    L, R = base["img"][11], base["img"][12]
    sw = np.linalg.norm(L - R)
    for i in range(int(track * 30)):
        t = i / 30
        f = {k: (v.copy() if hasattr(v, "copy") else v) for k, v in base.items()}
        f["vis"][[25, 26, 27, 28]] = .95 if legs else .1
        on = t > 3
        if on:
            f["img"][:, 1] += bob * sw * np.sin(2 * np.pi * hz * t)
            for k, sg in ((15, 1), (16, -1)):
                if arms:
                    f["img"][k] = [f["img"][k - 4][0], L[1] + sw * (.75 + sg * arms * np.sin(np.pi * hz * t))]
            f["img"][25, 1] += knees * sw * np.sin(np.pi * hz * t)
            f["img"][26, 1] -= knees * sw * np.sin(np.pi * hz * t)
            if hands is not None:
                for k, sg in ((15, 1), (16, -1)):
                    f["img"][k] = [f["img"][k - 4][0] + sg * .35 * sw, L[1] - (.55 + sg * hands) * sw]
                    f["world"][k] = f["world"][k - 4] + np.array([sg * .12, .2 + sg * hands * .36, .12])
                f["vis"][[15, 16]] = .9
        f["img"] += noise.normal(0, .006 * sw, f["img"].shape)
        out.append((t, c.update(f, t)))
    return [o for t, o in out if t > 4.5]


share = lambda o, f: sum(map(bool, map(f, o))) / len(o)
o = body(9, bob=.07, hz=1.8)
check("slow marching, only shoulders in view: walks", share(o, lambda q: q["walk"] > .3) > .9 and share(o, lambda q: "sprint" in q["held"]) < .1, f"{share(o, lambda q: q['walk'] > .3):.2f} of the time")
o = body(9, bob=.08, hz=3.1)
check("fast running, only shoulders in view: sprints", share(o, lambda q: "sprint" in q["held"]) > .85 and share(o, lambda q: q["events"]) < .02, f"{share(o, lambda q: 'sprint' in q['held']):.2f} of the time")
o = body(9, arms=.3, hz=2.9)
check("pumping arms: sprints, no stance, no punches", share(o, lambda q: "sprint" in q["held"]) > .8 and not any("stance" in q["held"] or q["events"] for q in o), f"{share(o, lambda q: 'sprint' in q['held']):.2f} of the time")
o = body(9, knees=.25, hz=1.7, legs=True)
check("knees up: walks", share(o, lambda q: q["walk"] > .3) > .9)
o = body(9)
check("standing still does nothing", not any(q["walk"] or q["held"] or q["drive"] or q["events"] for q in o))
o = body(9, hands=0.)
check("both hands up: brake and reverse, straight", share(o, lambda q: q["drive"] == -1) > .95 and max(abs(q["wheel"] or 0) for q in o) < .3 and not any(q["walk"] or q["events"] for q in o))
o = body(9, hands=.2)
check("both hands up and tilted: steers in reverse", share(o, lambda q: q["drive"] == -1 and q["wheel"] > .25) > .9)
c, out = play("man")
check("hands on the wheel: goes", all(o["drive"] == 1 for t, o in out if 23.9 < t < 25.7))

# Sitting or standing right in front of a laptop: head to waist in view, no legs (game/tests/mocap_close.gd)
for who in ("close_man", "close_woman"):
    for step in (1, 2, 3):
        for told in (False, True):               # does the game say whether the player drives?
            c, q = Classifier(), []
            for i, tr in enumerate(load(who)):
                if i % step == 0:
                    t = i / 30
                    c.driver = t > 12.5 if told else None
                    q.append((t, c.update(tr, t)))
            part = lambda a, b: [o for t, o in q if a < t < b]
            tag = f"{who} {30 // step}fps{' told' if told else ''}"
            check(f"{tag} marching walks", share(part(5.2, 7), lambda o: o["walk"] > 0) > .95)
            check(f"{tag} running sprints, never a wheel", share(part(9.2, 11), lambda o: "sprint" in o["held"] and not o["drive"]) > .8)
            check(f"{tag} stands still when still", not any(o["walk"] or o["drive"] or o["events"] for o in part(3, 4) + part(12, 13)))
            check(f"{tag} hands forward goes, hands up reverses", all(o["drive"] == 1 for o in part(13.7, 15.7)) and all(o["drive"] == -1 for o in part(18.3, 20.6)))
print(f"\n{len(FAILED)} failed")
sys.exit(bool(FAILED))
