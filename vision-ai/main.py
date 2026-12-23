"""BodySync: webcam -> gestures -> game. Runs beside INDIAVERSE and talks to it on 127.0.0.1 only."""
import argparse
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from camera.source import Camera  # noqa: E402
from communication.link import Link  # noqa: E402
from gestures.classifier import Classifier  # noqa: E402


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--camera", type=int, default=0)
    ap.add_argument("--video", help="use a video file instead of the webcam (testing)")
    ap.add_argument("--supervised", action="store_true", help="exit when the game stops pinging")
    ap.add_argument("--log", action="store_true", help="print recognised gestures")
    a = ap.parse_args()
    try:
        link = Link()
    except OSError:
        sys.exit("BodySync is already running.")
    link.status("Loading body tracking…")
    from tracking.tracker import Tracker, draw
    cls = Classifier()
    cfg = {"hands": True, "face": False, "preview": True}
    cam, trk = Camera(a.camera, a.video), Tracker(True, False)
    index, seen, t0 = a.camera, time.monotonic(), time.monotonic()
    fps, last, beat, shown, label, label_t = 0., None, 0., 0., "", 0.
    try:
        while True:
            now = time.monotonic()
            for c in link.commands():
                seen, cmd = now, c.get("cmd")
                if cmd == "quit":
                    return
                if cmd == "calibrate":
                    cls.cal.restart()
                if "driver" in c:             # in a vehicle, on foot, or null in the menus
                    cls.driver = c["driver"] if isinstance(c["driver"], bool) else None
                if cmd == "config":
                    cls.sens = min(max(float(c.get("sensitivity", 1)), .4), 2.)
                    cls.min_conf = min(max(float(c.get("confidence", .6)), .2), .95)
                    cls.stealth = bool(c.get("stealth"))
                    cfg["preview"] = bool(c.get("preview", True))
                    want = {"hands": bool(c.get("hands", True)), "face": bool(c.get("face"))}
                    if any(cfg[k] != want[k] for k in want):
                        cfg.update(want)
                        trk.close()
                        trk = Tracker(cfg["hands"], cfg["face"])
                    if int(c.get("camera", index)) != index and not a.video:
                        index = int(c["camera"])
                        cam.close()
                        cam = Camera(index)
                        cls.cal.restart()
            if a.supervised and now - seen > 20:
                return
            frame = cam.read()
            if frame is None:
                if cam.finished:
                    return
                if now - beat > 1:
                    beat = now
                    link.status(cam.status)
                time.sleep(.004)
                continue
            track = trk.process(frame, (now - t0) * 1000)
            out = cls.update(track, now - t0)
            if last:
                fps += (1 / max(now - last, 1e-3) - fps) * .1
            last = now
            st = cam.status if "img" in track else "Step into view of the camera."
            if "img" in track and out["conf"] < cls.min_conf:
                st = "Can't see your shoulders clearly. Add light or move back."
            elif "img" in track and not out["cal"]:
                st = "Calibrating: stand straight, arms down, hold still."
            link.state({**out, "fps": round(fps, 1), "status": st})
            act = out["events"] + list(out["held"])
            if act:
                label, label_t = " ".join(act).replace("_", " "), now
                if a.log and out["events"]:
                    print(f"{now - t0:.2f}", *out["events"], flush=True)
            if cfg["preview"] and now - shown > .1:
                shown = now
                link.preview(draw(frame, track, label if now - label_t < .8 else ""))
    finally:
        cam.close()
        trk.close()


if __name__ == "__main__":
    main()
