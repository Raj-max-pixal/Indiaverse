"""Draws assets/signs.png: one picture for every kind of place, from the free Noto Color Emoji font (OFL). Run: python tools/make_signs.py"""
import os, re
from PIL import Image, ImageDraw, ImageFont
KINDS = dict(dealer="🕶️", hide="💀", gang="😈", hospital="🏥", school="🏫", college="🎓", bank="🏦", atm="🏧", police="👮", fire="🚒", govt="🏛️", fuel="⛽", food="🍛", cinema="🎬", mall="🛍️", clothes="👕",
    grocery="🛒", hotel="🏨", pharmacy="💊", office="💼", library="📚", gym="🏋️", radio="📻", club="💃", games="🎮", workshop="🔧", arms="🔫", motors="🚗", coffee="☕", pizza="🍕", burger="🍔", cakes="🎂",
    laptops="💻", vegetables="🥕", fishshop="🐟", meat="🍗", tea="🍵", momo="🥟", tailor="🧵", shoes="👟", jewel="💍", mobile="📱", electric="🔌", flower="🌸", gift="🎁", access="👜", books="📖", bakery="🥐",
    sports="⚽", salon="💇", market="🧺", farm="🌾", stable="🐴", camp="⛺", yard="♻️", fishmarket="🎣", cricket="🏏", zoo="🦁", stage="🎤", wedding="💒", home="🏠", rail="🚆", metro="🚇", bus="🚌",
    airport="✈️", ferry="⛴️", park="🌳", beach="🏖️", temple="🛕", church="⛪", mosque="🕌", sight="📸", stop="🚏", custom="🎪", pet="🐾", exercise="🏃", love="❤️", court="🏀", cart="🍢", shed="🏍️")
CELL, COLS = 64, 10
here = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/game/"
f = ImageFont.truetype("/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf", 109)
im = Image.new("RGBA", (CELL * COLS, CELL * ((len(KINDS) + COLS - 1) // COLS)))
for i, (k, t) in enumerate(KINDS.items()):
    a = Image.new("RGBA", (180, 180)); ImageDraw.Draw(a).text((20, 20), t, font=f, embedded_color=True); b = a.getbbox(); assert b, k
    a = a.crop(b); s = 58 / max(a.size); a = a.resize((round(a.width * s), round(a.height * s)), Image.LANCZOS)
    im.paste(a, (i % COLS * CELL + (CELL - a.width) // 2, i // COLS * CELL + (CELL - a.height) // 2))
im.save(here + "assets/signs.png", optimize=True)
# the round boards for the street, drawn four times as large and made small again for smooth edges
rows = (len(KINDS) + COLS - 1) // COLS; st = Image.new("RGBA", (96 * COLS, 116 * rows)); BAD = ("hide", "gang", "dealer")
for i, k in enumerate(KINDS):
    b = Image.new("RGBA", (384, 464)); d = ImageDraw.Draw(b); ring = (150, 24, 24, 255) if k in BAD else (24, 92, 200, 255)
    d.polygon([(142, 350), (242, 350), (192, 456)], fill=ring); d.ellipse((8, 8, 376, 376), fill=ring); d.ellipse((34, 34, 350, 350), fill=(255, 255, 255, 255)); b = b.resize((96, 116), Image.LANCZOS)
    e = im.crop((i % COLS * CELL, i // COLS * CELL, i % COLS * CELL + CELL, i // COLS * CELL + CELL)).resize((62, 62), Image.LANCZOS); b.alpha_composite(e, (17, 17)); st.paste(b, (i % COLS * 96, i // COLS * 116))
st.save(here + "assets/signs_street.png", optimize=True)
p = here + "ui/signs.gd"; t = open(p).read()
open(p, "w").write(re.sub(r"const KINDS := \[.*?\]", "const KINDS := [" + ", ".join('"%s"' % k for k in KINDS) + "]", t))
