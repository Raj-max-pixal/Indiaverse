"""Rewrites the start point in finished place files from "stand": [lat, lon, compass] in places.json, without baking them again.
python stand.py ../../game/places"""
import json, math, struct, sys
from pathlib import Path

def stand(head, st):
    """The start point beside a monument: exactly where places.json puts it, not on the nearest street."""
    la, lo = head["lat"], head["lon"]; head["spawn"] = [(st[1] - lo) * 111320 * math.cos(math.radians(la)), 0, (la - st[0]) * 110574]; head["look"] = st[2]

if __name__ == "__main__":
    D = Path(sys.argv[1]); C = json.loads((Path(__file__).parent / "places.json").read_text())
    for k, c in C.items():
        if "stand" not in c: continue
        f = D / (k + ".place"); b = f.read_bytes(); n = struct.unpack("<I", b[4:8])[0]; h = json.loads(b[8:8 + n]); stand(h, c["stand"])
        for l in h["landmarks"]:
            if l["type"] == "gateway": l["p"][0], l["p"][2], l["yaw"], l["clear"] = (72.83456 - h["lon"]) * 111320 * math.cos(math.radians(h["lat"])), (h["lat"] - 18.92196) * 110574, .66, 22
            if l["type"] == "taj": l["p"][0] = (78.04209 - h["lon"]) * 111320 * math.cos(math.radians(h["lat"])); l["axis"] = [24, 300]
        q = json.dumps(h, ensure_ascii=False, separators=(",", ":")).encode(); f.write_bytes(b[:4] + struct.pack("<I", len(q)) + q + b[8 + n:]); print(k, h["spawn"], h["look"])
