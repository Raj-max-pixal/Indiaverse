"""Surfaces of rooms from Poly Haven photographs (CC0): brightened to a neutral grey so that one picture serves every colour.
usage: build_room_textures.py <folder with <name>_d.jpg and _n.jpg> <out>    names: american_walnut_veneer rough_linen fabric_leather_01 painted_plaster_wall"""
import sys, numpy as np
from PIL import Image
D, OUT = sys.argv[1:3]
def neutral(n, box=None, gain=1.0, keep=.35, mean=.80):
    a = Image.open(f"{D}/{n}_d.jpg").convert("RGB"); a = a.crop(box) if box else a; x = np.asarray(a.resize((512, 512), Image.LANCZOS), np.float32) / 255; x /= x.mean((0, 1)); l = x.mean(2, keepdims=True); x = l + (x - l) * keep; return np.clip((1 + (x - 1) * gain) * mean, 0, 1)
def save(x, n): Image.fromarray((x * 255).astype(np.uint8)).save(f"{OUT}/{n}.jpg", quality=88)
save(neutral("american_walnut_veneer", gain=2.6, keep=1.5), "veneer"); save(neutral("rough_linen", gain=1.8, mean=.86), "linen"); Image.open(f"{D}/rough_linen_n.jpg").resize((512, 512), Image.LANCZOS).save(f"{OUT}/linen_n.jpg", quality=88)
l = neutral("fabric_leather_01", (420, 40, 1000, 620), 1.5); w = np.minimum(1, np.minimum(np.arange(512), np.arange(512)[::-1]) / 60)[:, None] * np.minimum(1, np.minimum(np.arange(512), np.arange(512)[::-1]) / 60)[None]; l = l * w[..., None] + l.mean((0, 1)) * (1 - w[..., None]); save(l, "hide")
m = neutral("painted_plaster_wall", gain=.75, mean=.88)      # polished floor: four slabs, each cut from another place, thin joints
f = np.zeros_like(m)
for i in range(4): q = np.rot90(np.roll(m, (i * 131, i * 77), (0, 1)), i)[:256, :256]; f[i // 2 * 256:i // 2 * 256 + 256, i % 2 * 256:i % 2 * 256 + 256] = q * (1 + .02 * (i - 1.5))
for k in (0, 256): f[k:k + 2] *= .62; f[:, k:k + 2] *= .62
save(np.clip(f, 0, 1), "slab")
save(neutral("painted_plaster_wall", gain=.28, mean=.90), "wallpaint")
