"""Procedural, tileable, licence-clean textures + bilingual shop signs. usage: build_textures.py <out> <fonts>"""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
OUT, FONTS = sys.argv[1:3]; N = 512; R = np.random.default_rng(7); Y, X = np.mgrid[0:N, 0:N] / N
def fbm(beta=1.8, lo=1, hi=256):
    f = np.fft.fftfreq(N) * N; r = np.hypot(*np.meshgrid(f, f)); a = np.where((r >= lo) & (r <= hi), 1 / np.maximum(r, 1) ** beta, 0)
    n = np.fft.ifft2(np.fft.fft2(R.standard_normal((N, N))) * a).real; return (n - n.min()) / (n.max() - n.min())
def white(): return R.random((N, N))
def blur(a, r): return np.asarray(Image.fromarray((np.tile(a, (3, 3)) * 255).clip(0, 255).astype("u1")).filter(ImageFilter.GaussianBlur(r)))[N:2 * N, N:2 * N] / 255.
def save(n, c, h=None, k=3., gray=False):
    if c.ndim == 2: c = np.repeat(c[..., None], 3, 2)
    Image.fromarray((c.clip(0, 1) * 255).astype("u1")).save(f"{OUT}/{n}.jpg", quality=88)
    if h is not None:
        dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k * 8; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k * 8
        v = np.stack([-dx, dy, np.ones_like(h)], -1); v /= np.linalg.norm(v, axis=-1, keepdims=True); Image.fromarray(((v * .5 + .5) * 255).astype("u1")).save(f"{OUT}/{n}_n.jpg", quality=92)
C = lambda *c: np.array(c)[None, None, :]
g = blur(white(), 1.2); g = (g - g.min()) / (g.max() - g.min()); big = fbm(1.6, 1, 12); mid = fbm(1.4, 3, 60)
crack = np.exp(-(np.abs(fbm(1.5, 2, 40) - .5) / .006) ** 2) * (fbm(1.6, 1, 6) > .55)
save("asphalt", (.30 + .16 * (g - .5) + .13 * (big - .5) - .14 * crack)[..., None] * C(1, .985, .95), g * .5 - crack * .6, 1.6)
t = 4; u, v = (X * t) % 1, (Y * t) % 1; e = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)); gr = np.clip(e / .03, 0, 1); cell = R.random((t, t))[(Y * t).astype(int), (X * t).astype(int)]
chk = ((np.floor(u * 4) + np.floor(v * 4)) % 2)
save("paving", ((.58 + .10 * (cell - .5) + .22 * (mid - .5) + .05 * chk) * (.55 + .45 * gr))[..., None] * C(1, .95, .88), gr * .5 + .12 * chk + .1 * mid, 1.5)
drip = blur(np.repeat(R.random((1, N)), N, 0), 2); drip = (drip - drip.min()) / (drip.max() - drip.min())
save("plaster", .86 + .13 * (big - .5) + .10 * (mid - .5) - .10 * (drip > .72) * fbm(1.6, 1, 10), .3 * mid + .05 * g, 1.2)
save("concrete", (.62 + .24 * (big - .5) + .14 * (mid - .5) + .05 * (g - .5))[..., None] * C(1, .98, .94), .3 * mid + .1 * g, 1.)
rows = 8; v = (Y * rows) % 1; off = (np.floor(Y * rows) % 2) * .5; u = (X * rows + off) % 1; cid = R.random((rows, rows))[(Y * rows).astype(int), ((X * rows + off) % rows).astype(int)]
h = np.sqrt(np.clip(1 - (2 * u - 1) ** 2, 0, 1)) * .6 + v * .5
save("rooftile", ((.62 + .35 * (cid - .5) + .25 * (mid - .5)) * (.45 + .55 * np.clip(h, 0, 1)))[..., None] * C(1.15, .56, .40), h, 2.)
save("sand", (.80 + .14 * (big - .5) + .10 * (g - .5))[..., None] * C(1, .87, .66), .5 * fbm(1.2, 6, 40) + .1 * g, 1.6)
dirt = blur((fbm(1.3, 2, 30) > .52).astype(float), 3)[..., None]
save("ground", (.50 + .25 * (mid - .5) + .18 * (g - .5))[..., None] * (C(.74, 1.0, .42) * (1 - dirt) + C(1.25, .95, .66) * dirt), g * .5 + .4 * mid, 1.5)
bk = blur(np.abs(np.sin(X * np.pi * 14 + 5 * fbm(1.6, 1, 8) * 2)), 1); save("bark", (.40 + .35 * (bk - .4) + .2 * (mid - .5))[..., None] * C(1, .86, .70), bk, 1.5)
st = blur(np.repeat(R.random((N, 1)), N, 1) * .0 + np.repeat(R.random((1, N)), N, 0), .8); st = (st - st.min()) / (st.max() - st.min()); save("hair", .30 + .55 * st * (.7 + .6 * mid), st, 1.2)
s = (Y * 16) % 1; save("shutter", .70 + .18 * np.sin(s * 2 * np.pi) + .15 * (big - .5), .5 + .5 * np.sin(s * 2 * np.pi), 1.5)
b = (Y * 16); row = np.floor(b).astype(int); bu = (X * 8 + (row % 2) * .5); bv = b % 1; e = np.minimum(np.minimum(bu % 1, 1 - bu % 1) * 2, np.minimum(bv, 1 - bv)); m = np.clip(e / .08, 0, 1); bid = R.random((16, 8))[row, (bu % 8).astype(int)]
save("brick", (.62 + .3 * (bid - .5) + .2 * (mid - .5))[..., None] * (C(1.05, .56, .42) * m[..., None] + C(.85, .82, .76) * (1 - m[..., None])), m * .5 + .2 * mid, 1.6)
# carved temple stone relief: pilasters and niches, tileable
u = (X * 4) % 1; v = (Y * 4) % 1; n = np.clip(1 - np.hypot((u - .5) / .28, (v - .55) / .38), 0, 1) ** .5; fig = np.exp(-((u - .5) / .09) ** 2) * (v > .3) * (v < .85) + np.exp(-(np.hypot(u - .5, v - .27) / .07) ** 2)
p = (np.minimum(u, 1 - u) < .08) * .9; band = (v < .08) * 1. + (v > .93) * .7; h = np.clip(.35 - .3 * (n > .05) + .6 * fig * (n > .05) + p + band, 0, 1.2)
h = blur(h / 1.2, 1.5); save("carving", .45 + .55 * h + .12 * (mid - .5), h, 2.5)
# leaves (alpha cards)
def leaves(name, n, size, base, w=1.9, seed=1, shape="round"):
    r = np.random.default_rng(seed); im = Image.new("RGBA", (1024, 1024), (*[int(x * 200) for x in base], 0)); d = ImageDraw.Draw(im)
    if shape == "palm":
        d.line([(512, 1020), (512, 10)], fill=(150, 150, 80, 255), width=12)
        for i in range(74):
            y = 1000 - i * 13; L = 470 * np.sin(np.clip(i / 74 * 2.6 + .45, 0, np.pi)) ** .6 + 30
            for s in (-1, 1):
                c = tuple(int(x * r.uniform(150, 235)) for x in base) + (255,); x2 = 512 + s * L; y2 = y - L * .38 + r.uniform(-12, 12) + 30; q = 9
                d.polygon([(512, y - q), (512 + s * L * .5, (y + y2) / 2 - q - 8), (x2, y2), (512 + s * L * .5, (y + y2) / 2 + q - 8), (512, y + q)], fill=c)
    else:
        for i in range(n):
            a = r.uniform(0, 2 * np.pi); q = r.random() ** .55 * 440; x, y = 512 + np.cos(a) * q, 512 + np.sin(a) * q; t = r.uniform(0, 2 * np.pi); L = size * r.uniform(.7, 1.3); k = r.uniform(110, 245) * (.55 + .45 * i / n)
            dx, dy = np.cos(t), np.sin(t); W = L / w / 2; pts = [(x + dx * L * s - dy * W * np.sin(np.pi * s) * o, y + dy * L * s + dx * W * np.sin(np.pi * s) * o) for o, ss in ((1, np.linspace(0, 1, 7)), (-1, np.linspace(1, 0, 7))) for s in ss]
            d.polygon(pts, fill=tuple(int(np.clip(b * k * r.uniform(.9, 1.1), 0, 255)) for b in base) + (255,))
    im.resize((512, 512), Image.LANCZOS).save(f"{OUT}/{name}.png")
leaves("leaf_neem", 900, 95, (.62, .95, .36), 3.0, 1); leaves("leaf_rain", 1100, 62, (.50, .84, .34), 1.7, 2); leaves("leaf_palm", 0, 0, (.62, .92, .40), shape="palm")
def flowers():
    r = np.random.default_rng(5); im = Image.open(f"{OUT}/leaf_rain.png").resize((512, 512)); d = ImageDraw.Draw(im)
    for _ in range(260):
        a = r.uniform(0, 6.28); q = r.random() ** .5 * 225; x, y = 256 + np.cos(a) * q, 256 + np.sin(a) * q; s = r.uniform(7, 13); d.ellipse([x - s, y - s, x + s, y + s], fill=(int(r.uniform(205, 245)), int(r.uniform(30, 75)), int(r.uniform(90, 140)), 255))
    im.save(f"{OUT}/leaf_bougain.png")
flowers()
# ---- signs
def font(n, size, *ax):
    f = ImageFont.truetype(f"{FONTS}/{n}.ttf", size, layout_engine=ImageFont.Layout.RAQM); f.set_variation_by_axes(list(ax)); return f
def fit(d, txt, n, ax, w, h):
    s = h
    while s > 8:
        f = font(n, s, *ax); b = d.textbbox((0, 0), txt, font=f, language="ta")
        if b[2] - b[0] <= w and b[3] - b[1] <= h: return f, b
        s -= 2
def put(d, txt, cx, cy, w, h, col, n="BalooThambi2", ax=(800,), shadow=None):
    f, b = fit(d, txt, n, ax, w, h); x, y = cx - (b[0] + b[2]) / 2, cy - (b[1] + b[3]) / 2
    if shadow: d.text((x + 3, y + 3), txt, font=f, fill=shadow, language="ta")
    d.text((x, y), txt, font=f, fill=col, language="ta")
SH = [("முருகன் டீ ஸ்டால்", "MURUGAN TEA STALL", "#b3151b", "#ffe14a"), ("அன்னை மெஸ்", "ANNAI MESS · VEG MEALS", "#0c5a3a", "#fff3c4"), ("ஸ்ரீ லட்சுமி ஸ்டோர்ஸ்", "SRI LAKSHMI STORES", "#f0b51c", "#8c1414"), ("தமிழ் புத்தக நிலையம்", "TAMIL BOOK HOUSE", "#14376e", "#ffffff"),
      ("கண்ணன் மருந்தகம்", "KANNAN MEDICALS", "#f7f7f2", "#0a7a3c"), ("கடற்கரை ஐஸ்கிரீம்", "BEACH ICE CREAM", "#e3458a", "#ffffff"), ("காவியா சில்க்ஸ்", "KAVIYA SILKS & SAREES", "#5b0f3a", "#ffd86b"), ("பாலா மொபைல்ஸ்", "BALA MOBILES · RECHARGE", "#1547b8", "#ffe600"),
      ("வெற்றி சைக்கிள் மார்ட்", "VETRI CYCLE MART", "#e8e4d6", "#b3151b"), ("அம்மன் பூக்கடை", "AMMAN FLOWER SHOP", "#f6d33c", "#0c5a3a"), ("நிலா பேக்கரி", "NILA BAKERY", "#7a3a12", "#ffe9c2"), ("ராஜா டெய்லர்ஸ்", "RAJA TAILORS", "#202a36", "#ffb52e"),
      ("செல்வி ஜெராக்ஸ்", "SELVI XEROX · PRINT", "#0f8a8f", "#ffffff"), ("சூரியா ஹார்டுவேர்ஸ்", "SURIYA HARDWARES", "#d9541e", "#ffffff"), ("பொன்னி அரிசி மண்டி", "PONNI RICE MANDI", "#fbf2d8", "#7a1a12"), ("கடல் மீன் உணவகம்", "KADAL FISH KITCHEN", "#0b3f66", "#ffd23e")]
A = Image.new("RGB", (2048, 2048), "#777"); d = ImageDraw.Draw(A); r = np.random.default_rng(3)
for i, (ta, en, bg, fg) in enumerate(SH):
    x, y = (i % 2) * 1024, (i // 2) * 192; d.rectangle([x, y, x + 1023, y + 191], fill=bg); d.rectangle([x + 7, y + 7, x + 1016, y + 184], outline=fg, width=4)
    put(d, ta, x + 512, y + 72, 900, 96, fg, shadow="#00000055" if i % 3 else None); put(d, en, x + 512, y + 154, 860, 34, fg, "AnekTamil", (700, 110))
def panel(x, y, w, h, bg): d.rectangle([x, y, x + w - 1, y + h - 1], fill=bg)
# street name boards (1024x128)
for i, (ta, en) in enumerate([("கதிர் தெரு", "KATHIR STREET"), ("கடற்கரை சாலை", "BEACH ROAD"), ("கோயில் தெரு", "KOIL STREET"), ("சந்தை சாலை", "MARKET ROAD")]):
    x, y = (i % 2) * 1024, 1536 + (i // 2) * 128; panel(x, y, 1024, 128, "#0d3f8f"); d.rectangle([x + 6, y + 6, x + 1017, y + 121], outline="white", width=4); put(d, ta, x + 290, y + 62, 480, 74, "white"); put(d, en, x + 760, y + 64, 460, 48, "white", "AnekTamil", (800, 100))
# hoarding (1024x256) and wall posters / bus board
panel(0, 1792, 1024, 256, "#f3a712"); d.chord([720, 1796, 1016, 2180], 180, 360, fill="#e4572e"); d.rectangle([0, 1990, 1024, 2048], fill="#17616b"); put(d, "வணக்கம் சென்னை", 390, 1872, 640, 96, "#4a1024"); put(d, "VANAKKAM CHENNAI", 390, 1955, 640, 40, "#4a1024", "AnekTamil", (800, 110))
for i, (bg, t1, t2, fg) in enumerate([("#c9252d", "தெரு விழா", "STREET FEST", "#ffe14a"), ("#0f7173", "கபடி", "KABADDI FINAL", "#ffffff"), ("#fff1cf", "இசை இரவு", "MUSIC NIGHT", "#6a1b4d")]):
    x = 1024 + i * 176; panel(x, 1792, 172, 256, bg); d.ellipse([x + 36, 1808, x + 136, 1908], fill=fg); put(d, t1, x + 86, 1945, 150, 40, fg); put(d, t2, x + 86, 2010, 150, 22, fg, "AnekTamil", (800, 100))
panel(1552, 1792, 496, 128, "#111418"); put(d, "21 கடற்கரை BEACH", 1800, 1856, 470, 64, "#ffb020"); panel(1552, 1920, 496, 128, "#ffffff"); put(d, "தமிழ்நாடு 01 IV 2026", 1800, 1984, 460, 60, "#111", "AnekTamil", (700, 100))
A.save(f"{OUT}/signs.png", optimize=True)
# kolam
K = Image.new("L", (512, 512), 0); q = ImageDraw.Draw(K)
for k in range(8):
    a = k * np.pi / 4
    for rr, s in ((95, 66), (170, 58)): cx, cy = 256 + np.cos(a + (rr > 100) * np.pi / 8) * rr, 256 + np.sin(a + (rr > 100) * np.pi / 8) * rr; q.ellipse([cx - s, cy - s, cx + s, cy + s], outline=255, width=6)
    q.ellipse([256 + np.cos(a) * 135 - 7, 256 + np.sin(a) * 135 - 7, 256 + np.cos(a) * 135 + 7, 256 + np.sin(a) * 135 + 7], fill=255)
q.ellipse([216, 216, 296, 296], outline=255, width=6); K = np.asarray(K.filter(ImageFilter.GaussianBlur(1)))
Image.fromarray(np.dstack([np.full((512, 512, 3), 245, "u1"), K])).save(f"{OUT}/kolam.png")
# cloud cover: a flat cloud layer seen in perspective, stored as an equirectangular sky texture
H2, W2 = 512, 1024; f = np.fft.fftfreq(1024) * 1024; rr = np.hypot(*np.meshgrid(f, f)); n = np.fft.ifft2(np.fft.fft2(R.standard_normal((1024, 1024))) * np.where(rr >= 3, 1 / np.maximum(rr, 1) ** 1.9, 0)).real; n = (n - n.mean()) / n.std()
lat = (0.5 - (np.arange(H2) + .5) / H2) * np.pi; lon = (np.arange(W2) + .5) / W2 * 2 * np.pi; la, lo = np.meshgrid(lat, lon, indexing="ij"); el = np.sin(la); d = np.cos(la) / np.maximum(el, .001) ; d = 1 / (1 / np.maximum(d, 1e-3) + .12)
px, py = np.cos(lo) * d * 120, np.sin(lo) * d * 120; xi, yi = np.floor(px).astype(int), np.floor(py).astype(int); fx, fy = px - xi, py - yi; g = lambda a, b: n[b % 1024, a % 1024]
q = (g(xi, yi) * (1 - fx) + g(xi + 1, yi) * fx) * (1 - fy) + (g(xi, yi + 1) * (1 - fx) + g(xi + 1, yi + 1) * fx) * fy
c = np.clip((q - .25) / 1.5, 0, 1) ** .8 * np.clip(el / .10, 0, 1); Image.fromarray((np.repeat((c * 215)[..., None], 3, 2) * C(1, .99, .97)).clip(0, 255).astype("u1")).save(f"{OUT}/clouds.jpg", quality=90)
