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
    z = np.load(ROOT / "tests/data" / f"{name}.npz")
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
print(f"\n{len(FAILED)} failed")
sys.exit(bool(FAILED))
