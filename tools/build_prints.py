"""Draws the pictures on the shirts of the hero: front in the left half, back in the right half. All designs and words are our own.
usage: python build_prints.py   (needs pillow with raqm; writes game/assets/people/panel_*.png)"""
import math, os, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets"); S = 2; W, H = 384 * S, 576 * S
def font(n, s, w=800):
    f = ImageFont.truetype(f"{R}/fonts/{n}.ttf", int(s * S))
    try:
        ax = f.get_variation_axes(); f.set_variation_by_axes([w if a.get("maximum", 0) >= 700 and a.get("minimum", 999) >= 100 and a["maximum"] > 200 else a["default"] for a in ax])
    except Exception: pass
    return f
def P(x, y): return ((x + .22) / .44 * W, (1.60 - y) / .66 * H)       # metres on the chest to dots
def M(m): return m / .44 * W
def side(): i = Image.new("RGBA", (W, H), (0, 0, 0, 0)); return i, ImageDraw.Draw(i)
def text(d, x, y, t, f, c, stroke=0, sc=None):
    px, py = P(x, y); d.text((px, py), t, font=f, fill=c, anchor="mm", stroke_width=stroke * S, stroke_fill=sc)
def fit(t, n, width, w=800, top=200):
    s = top
    while s > 8 and font(n, s, w).getlength(t) > M(width): s -= 2
    return font(n, s, w)
def bow(img, amount):      # bends the picture like letters on an arch
    o = Image.new("RGBA", img.size); w = img.size[0]
    for x in range(0, w, 2): u = (x / w - .5) * 2; o.paste(img.crop((x, 0, x + 2, img.size[1])), (x, int(amount * S * u * u)))
    return o
OUT = {}
def put(n, f, b=None):
    a = Image.new("RGBA", (W * 2, H), (0, 0, 0, 0)); a.paste(f, (0, 0)); 
    if b: a.paste(b, (W, 0))
    for x in (0, W - 1, W, W * 2 - 1): a.paste((0, 0, 0, 0), (max(0, x - 2), 0, min(W * 2, x + 3), H))
    a.paste((0, 0, 0, 0), (0, 0, W * 2, 4)); a.paste((0, 0, 0, 0), (0, H - 4, W * 2, H))
    r, g, bl, al = a.split(); s = a.filter(ImageFilter.GaussianBlur(6)); s = Image.composite(a, s, al.point(lambda v: 255 if v > 8 else 0)); s.putalpha(al)      # colour runs on under the clear edge
    s.resize((768, 576), Image.LANCZOS).save(f"{R}/people/panel_{n}.png", optimize=True)
L = "Letters"; T = "AnekTamil"
def grad(mask, c0, c1):
    g = Image.new("RGBA", (W, H)); d = ImageDraw.Draw(g); y0, y1 = P(0, 1.46)[1], P(0, 1.22)[1]
    for y in range(H): u = min(1, max(0, (y - y0) / (y1 - y0))); d.line([(0, y), (W, y)], fill=tuple(int(a + (b - a) * u) for a, b in zip(c0, c1)) + (255,))
    o = Image.new("RGBA", (W, H), (0, 0, 0, 0)); o.paste(g, (0, 0), mask.split()[3]); return o
# --- T-shirts
f, d = side(); text(d, 0, 1.40, "வேற", fit("வேற", T, .19, 800), (255, 255, 255, 255)); text(d, 0, 1.30, "லெவல்", fit("லெவல்", T, .23, 800), (255, 255, 255, 255)); f = grad(f, (255, 214, 60), (240, 50, 110)); d = ImageDraw.Draw(f); text(d, 0, 1.235, "VERA LEVEL", font(L, 15, 700), (240, 240, 235, 255)); put("vera", f)
f, d = side()      # filter coffee club
cx = 0
d.polygon([P(-.055, 1.385), P(.055, 1.385), P(.042, 1.285), P(-.042, 1.285)], fill=(205, 170, 90, 255)); d.ellipse([*P(-.055, 1.393), *P(.055, 1.377)], fill=(120, 66, 30, 255), outline=(232, 200, 120, 255), width=3 * S); d.ellipse([*P(-.085, 1.292), *P(.085, 1.262)], fill=(188, 150, 74, 255)); d.polygon([P(-.042, 1.300), P(.042, 1.300), P(.042, 1.282), P(-.042, 1.282)], fill=(205, 170, 90, 255))
for i in (-1, 0, 1):
    pts = [P(i * .028 + .007 * math.sin(t * .8 + i), 1.40 + t * .006) for t in range(9)]; d.line(pts, fill=(250, 246, 235, 230), width=4 * S, joint="curve")
text(d, 0, 1.225, "KAAPI CLUB", fit("KAAPI CLUB", L, .20, 800), (250, 246, 235, 255)); text(d, 0, 1.196, "one more tumbler, please", font(L, 9.5, 600), (222, 190, 120, 255)); put("kaapi", f)
f, d = side(); text(d, .0, 1.41, "GULLY XI", fit("GULLY XI", L, .20, 800), (255, 255, 255, 255)); b, e = side(); text(e, 0, 1.45, "BORN IN THE GULLY", font(L, 11, 700), (255, 255, 255, 255)); text(e, 0, 1.30, "11", font(L, 150, 800), (255, 255, 255, 255)); put("gully", f, b)
f, d = side(); text(d, -.075, 1.42, "auto", font("BalooThambi2", 20, 800), (250, 205, 40, 255)); b, e = side()      # an auto from behind, on the back
e.rounded_rectangle([*P(-.12, 1.44), *P(.12, 1.21)], 26 * S, fill=(24, 24, 26, 255)); e.rounded_rectangle([*P(-.12, 1.33), *P(.12, 1.19)], 14 * S, fill=(250, 205, 40, 255)); e.rounded_rectangle([*P(-.085, 1.42), *P(.085, 1.355)], 8 * S, fill=(150, 200, 220, 255))
for s in (-1, 1): e.ellipse([*P(s * .098 - .012, 1.262), *P(s * .098 + .012, 1.238)], fill=(220, 40, 30, 255))
e.rounded_rectangle([*P(-.016, 1.215), *P(.016, 1.155)], 8 * S, fill=(20, 20, 22, 255)); text(e, 0, 1.295, "HORN  OK  AMMA", font(L, 17, 800), (30, 30, 30, 255)); text(e, 0, 1.250, "TN 00 A 0007", font(L, 15, 700), (30, 30, 30, 255)); text(e, 0, 1.125, "METER MELA POTTU KUDUNGA", font(L, 9, 700), (250, 205, 40, 255)); put("auto", f, b)
f, d = side()      # kolam
for i in range(-3, 4):
    for j in range(-3, 4):
        if abs(i) + abs(j) <= 3: x, y = i * .028, 1.325 + j * .028; q = P(x, y); d.ellipse([q[0] - 3.4 * S, q[1] - 3.4 * S, q[0] + 3.4 * S, q[1] + 3.4 * S], fill=(255, 255, 255, 255))
for k in range(2):
    pts = []
    for t in range(721): a = math.radians(t); r = .088 + .022 * math.cos(4 * a * (1 if k == 0 else 3) + (0 if k == 0 else math.pi)); pts.append(P(r * math.cos(a), 1.325 + r * math.sin(a)))
    d.line(pts, fill=(255, 255, 255, 255) if k == 0 else (250, 150, 60, 255), width=3 * S, joint="curve")
put("kolam", f)
f, d = side()      # sun and waves
q0, q1 = P(-.07, 1.45), P(.07, 1.31); d.ellipse([*q0, *q1], fill=(255, 150, 60, 255))
for k in range(5): y = 1.365 - k * .013; d.line([P(-.08, y), P(.08, y)], fill=(0, 0, 0, 0), width=(2 + k) * S)
for k, c in enumerate([(40, 120, 150, 255), (90, 180, 190, 255), (235, 235, 225, 255)]):
    d.line([P(x / 100, 1.303 - k * .017 + .007 * math.sin(x * .9 + k)) for x in range(-11, 12)], fill=c, width=6 * S, joint="curve")
text(d, 0, 1.235, "MARINA SUNRISE CLUB", fit("MARINA SUNRISE CLUB", L, .22, 800), (250, 240, 220, 255)); put("marina", f)
f, d = side(); text(d, 0, 1.40, "SLEEP", fit("SLEEP", L, .22, 800), (235, 240, 255, 255)); text(d, 0, 1.335, "NOT FOUND", fit("NOT FOUND", L, .22, 800), (120, 230, 200, 255)); text(d, 0, 1.285, "error 404  /  try again after chai", font(L, 9.5, 600), (170, 180, 205, 255)); put("sleep", f)
f, d = side(); rr = random.Random(5)      # graffiti
for c, x, y, s in [((255, 70, 120, 235), -.06, 1.39, .05), ((60, 210, 230, 235), .06, 1.36, .055), ((255, 215, 60, 235), 0, 1.30, .05)]:
    d.ellipse([*P(x - s, y + s), *P(x + s, y - s)], fill=c)
    for k in range(26): a = rr.random() * 6.28; r = s * (1 + rr.random() * .55); q = P(x + r * math.cos(a), y + r * math.sin(a)); z = rr.random() * 4 * S + 1; d.ellipse([q[0] - z, q[1] - z, q[0] + z, q[1] + z], fill=c)
text(d, 0, 1.345, "SEMMA", fit("SEMMA", L, .23, 800), (20, 20, 26, 255), 4, (255, 255, 255, 255)); put("semma", f)
f, d = side()      # peacock feather
for t in range(60): a = t / 60; x = .045 * math.sin(a * 2.2) - .02; y = 1.18 + a * .19; w = .010 + .030 * a; d.line([P(x, y), P(x - w, y + .022)], fill=(60, 150, 90, 255), width=2 * S); d.line([P(x, y), P(x + w, y + .022)], fill=(60, 150, 90, 255), width=2 * S)
for r, c in [(.055, (60, 150, 90, 255)), (.043, (190, 150, 60, 255)), (.032, (40, 160, 180, 255)), (.019, (24, 40, 120, 255))]: d.ellipse([*P(.012 - r * .8, 1.41 + r), *P(.012 + r * .8, 1.41 - r)], fill=c)
put("peacock", f)
f, d = side(); 
for k, c in enumerate([(230, 60, 60, 255), (245, 190, 60, 255), (60, 150, 170, 255)]): d.rectangle([0, P(0, 1.36 - k * .028)[1], W, P(0, 1.338 - k * .028)[1]], fill=c)
b, e = side()
for k, c in enumerate([(230, 60, 60, 255), (245, 190, 60, 255), (60, 150, 170, 255)]): e.rectangle([0, P(0, 1.36 - k * .028)[1], W, P(0, 1.338 - k * .028)[1]], fill=c)
put("retro", f, b)
f, d = side(); d.rectangle([P(-.04, 1.6)[0], 0, P(.04, 1.6)[0], H], fill=(245, 200, 40, 255)); text(d, 0, 1.34, "INDIA", fit("INDIA", L, .20, 800), (255, 255, 255, 255), 3, (20, 40, 110, 255)); b, e = side(); text(e, 0, 1.45, "RASIGAN", fit("RASIGAN", L, .20, 800), (255, 255, 255, 255)); text(e, 0, 1.30, "18", font(L, 150, 800), (245, 200, 40, 255)); put("jersey", f, b)
# --- hoodies: pocket, strings, zip
def pocket(d, dark, light, zip_=False):
    d.polygon([P(-.07, 1.165), P(.07, 1.165), P(.125, 1.08), P(.125, .995), P(-.125, .995), P(-.125, 1.08)], fill=dark, outline=None); d.line([P(-.07, 1.165), P(-.125, 1.08)], fill=light, width=3 * S); d.line([P(.07, 1.165), P(.125, 1.08)], fill=light, width=3 * S); d.line([P(-.07, 1.165), P(.07, 1.165)], fill=light, width=2 * S)
    if zip_: d.rectangle([P(-.006, 1.6)[0], P(0, 1.56)[1], P(.006, 1.6)[0], P(0, .97)[1]], fill=(40, 40, 44, 255)); [d.line([P(-.005, 1.55 - k * .006), P(.005, 1.55 - k * .006)], fill=(190, 190, 195, 255), width=S) for k in range(96)]
    for s in (-1, 1): d.line([P(s * .035, 1.50), P(s * .040, 1.42), P(s * .036, 1.345)], fill=(240, 240, 236, 255), width=5 * S, joint="curve"); d.line([P(s * .036, 1.352), P(s * .036, 1.332)], fill=(190, 190, 190, 255), width=6 * S)
f, d = side(); pocket(d, (0, 0, 0, 46), (0, 0, 0, 120)); text(d, 0, 1.285, "namma area", fit("namma area", "BalooThambi2", .17, 800), (255, 255, 255, 255)); b, e = side(); text(e, 0, 1.40, "நம்ம ஏரியா", fit("நம்ம ஏரியா", T, .25, 800), (255, 255, 255, 255)); e.line([P(-.12, 1.345), P(.12, 1.345)], fill=(255, 200, 60, 255), width=4 * S); text(e, 0, 1.318, "EVERY STREET IS OURS", font(L, 11, 700), (255, 200, 60, 255)); put("hood_area", f, b)
f, d = side(); pocket(d, (0, 0, 0, 46), (0, 0, 0, 120), True); b, e = side()
e.polygon([P(-.02, 1.47), P(.055, 1.47), P(.012, 1.375), P(.062, 1.375), P(-.045, 1.215), P(-.008, 1.332), P(-.058, 1.332)], fill=(255, 205, 40, 255)); put("hood_zip", f, b)
f, d = side(); pocket(d, (0, 0, 0, 40), (0, 0, 0, 110)); text(d, 0, 1.31, "OG", font(L, 58, 800), (20, 20, 24, 255), 3, (255, 255, 255, 255)); put("hood_og", f)
# --- jackets and traditional wear
f, d = side()
for s in (-1, 1): d.line([P(s * .03, 1.56), P(s * .012, 1.48), P(s * .006, .96)], fill=(245, 240, 225, 255), width=5 * S)
for k in range(7): q = P(0, 1.46 - k * .073); d.ellipse([q[0] - 5 * S, q[1] - 5 * S, q[0] + 5 * S, q[1] + 5 * S], fill=(230, 226, 214, 255), outline=(120, 110, 90, 255), width=S)
text(d, .085, 1.40, "K", font(L, 52, 800), (245, 200, 60, 255), 2, (250, 246, 235, 255)); b, e = side(); im, z = side(); text(z, 0, 1.40, "KURAL COLLEGE", fit("KURAL COLLEGE", L, .25, 800), (245, 240, 225, 255)); e.im.paste(bow(im, 26).im, (0, 0, W, H)); text(e, 0, 1.31, "26", font(L, 70, 800), (245, 200, 60, 255)); put("varsity", f, b)
def coat(c, edge, btn, open_=False, low=.98):      # a sleeveless coat over the shirt
    f, d = side(); d.rectangle([P(-.19, 0)[0], P(0, 1.585)[1], P(.19, 0)[0], P(0, low)[1]], fill=c)
    d.line([P(.0, 1.53), P(0, low)], fill=edge, width=3 * S)
    for k in range(5): q = P(.012, 1.46 - k * .085); d.ellipse([q[0] - 5 * S, q[1] - 5 * S, q[0] + 5 * S, q[1] + 5 * S], fill=btn)
    d.rectangle([*P(-.115, 1.40), *P(-.055, 1.392)], fill=edge); d.polygon([P(-.108, 1.40), P(-.085, 1.428), P(-.064, 1.40)], fill=btn)
    for s in (-1, 1): d.rectangle([*P(s * .10 - .035, 1.115), *P(s * .10 + .035, 1.107)], fill=edge)
    b, e = side(); e.rectangle([P(-.19, 0)[0], P(0, 1.585)[1], P(.19, 0)[0], P(0, low)[1]], fill=c); e.line([P(0, 1.5), P(0, low)], fill=edge, width=2 * S); return f, b
put("nehru", *coat((52, 62, 50, 255), (30, 36, 28, 255), (208, 170, 90, 255))); put("nehru_blue", *coat((34, 44, 84, 255), (20, 26, 52, 255), (222, 184, 96, 255)))
TALL = [("zari", 1.22, .022, False, (214, 172, 80, 255), (140, 30, 40, 255)), ("sherwani", .52, .017, True, (222, 180, 86, 255), (120, 20, 34, 255)), ("mirror", 1.18, .03, True, (250, 246, 230, 255), (220, 60, 90, 255))]      # long shirts: the picture reaches to the knee
def zari(c, c2, down, w=.022, buti=False):
    f, d = side(); d.rectangle([P(-w, 0)[0], P(0, 1.56)[1], P(w, 0)[0], P(0, down)[1]], fill=c)
    y = 1.55
    while y > down + .006: q = P(0, y); s = 6 * S; d.polygon([(q[0], q[1] - s), (q[0] + s, q[1]), (q[0], q[1] + s), (q[0] - s, q[1])], fill=c2); y -= .021
    d.line([P(-w - .004, 1.56), P(-w - .004, down), P(w + .004, down), P(w + .004, 1.56)], fill=c, width=2 * S); b, e = side()
    if buti:
        for g in (d, e):
            for i in range(-4, 5):
                for j in range(26):
                    x, y = i * .043 + (.021 if j % 2 else 0), 1.53 - j * .042
                    if g is d and abs(x) < w + .012: continue
                    q = P(x, y); s = 4 * S; [g.ellipse([q[0] + dx * s - 2.4 * S, q[1] + dy * s - 2.4 * S, q[0] + dx * s + 2.4 * S, q[1] + dy * s + 2.4 * S], fill=c) for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0))]
    return f, b
H0 = H; H = int(W * 1.10 / .44); P0 = P
def P(x, y): return ((x + .22) / .44 * W, (1.60 - y) / 1.10 * H)
for n, down, w, bu, c, c2 in TALL:
    f, b = zari(c, c2, down, w, bu); f, b = [q.resize((W, H0), Image.LANCZOS) for q in (f, b)]; H1 = H; H = H0; put(n, f, b); H = H1
H = H0; P = P0
f, d = side(); d.rectangle([P(-.014, 0)[0], P(0, 1.56)[1], P(.014, 0)[0], P(0, .96)[1]], fill=(0, 0, 0, 36))
for k in range(7): q = P(0, 1.50 - k * .078); d.ellipse([q[0] - 4 * S, q[1] - 4 * S, q[0] + 4 * S, q[1] + 4 * S], fill=(236, 230, 214, 255), outline=(90, 80, 70, 255), width=S)
d.rectangle([*P(.055, 1.40), *P(.120, 1.322)], outline=(0, 0, 0, 80), width=2 * S); put("buttons", f)
rr = random.Random(9); im = [side(), side()]      # big leaves for a holiday shirt
for q, d in im:
    for k in range(46):
        x, y, a, c = rr.uniform(-.2, .2), rr.uniform(.96, 1.58), rr.random() * 6.28, rr.choice([(250, 246, 235, 255), (245, 180, 70, 255), (30, 110, 90, 255)])
        for m in range(-3, 4): b_ = a + m * .32; l = .034 * (1 - abs(m) * .12); p0 = P(x, y); d.line([p0, P(x + l * math.cos(b_), y + l * math.sin(b_))], fill=c, width=6 * S)
    if d is im[0][1]:
        for k in range(7): z = P(0, 1.50 - k * .078); d.ellipse([z[0] - 4 * S, z[1] - 4 * S, z[0] + 4 * S, z[1] + 4 * S], fill=(236, 230, 214, 255), outline=(90, 80, 70, 255), width=S)
put("holiday", im[0][0], im[1][0])
print(len(os.listdir(f"{R}/people")))
