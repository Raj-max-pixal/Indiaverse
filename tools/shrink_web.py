"""Halves the big pictures of a COPY of the game for the browser version. Usage: shrink_web.py copy/dir"""
import sys, pathlib
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
root = pathlib.Path(sys.argv[1]); assert (root / "WEBCOPY").exists(), "refusing: not the web copy"
keep = ("signs", "font", "icon")
for p in sorted([*root.glob("assets/**/*.jpg"), *root.glob("assets/**/*.png"), *root.glob("places/india/*.jpg")]):
    if p.name.startswith(keep): continue
    im = Image.open(p); w, h = im.size
    if max(w, h) < 2048 or w % 2 or h % 2: continue
    im.resize((w // 2, h // 2), Image.LANCZOS).save(p, quality=90); print(p.relative_to(root), w, h, "->", w // 2, h // 2)
