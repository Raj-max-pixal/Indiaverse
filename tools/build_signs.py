"""Shop signs, posters and bus boards in the language of each state. usage: build_signs.py <out dir> <fonts dir>
Fonts (SIL OFL): Anek Tamil, Anek Malayalam, Anek Kannada, Anek Telugu, Baloo Thambi 2. All shop names are invented."""
import sys
from PIL import Image, ImageDraw, ImageFont
OUT, FONTS = sys.argv[1:3]
COL = [("#b3151b", "#ffe14a"), ("#0c5a3a", "#fff3c4"), ("#f0b51c", "#8c1414"), ("#14376e", "#ffffff"), ("#f7f7f2", "#0a7a3c"), ("#e3458a", "#ffffff"), ("#5b0f3a", "#ffd86b"), ("#1547b8", "#ffe600"), ("#e8e4d6", "#b3151b"), ("#f6d33c", "#0c5a3a"), ("#7a3a12", "#ffe9c2"), ("#202a36", "#ffb52e"), ("#0f8a8f", "#ffffff"), ("#d9541e", "#ffffff"), ("#fbf2d8", "#7a1a12"), ("#0b3f66", "#ffd23e")]
L = {
 "ta": ("AnekTamil", ["முருகன் டீ ஸ்டால்|MURUGAN TEA STALL", "அன்னை மெஸ்|ANNAI MESS · VEG MEALS", "ஸ்ரீ லட்சுமி ஸ்டோர்ஸ்|SRI LAKSHMI STORES", "தமிழ் புத்தக நிலையம்|TAMIL BOOK HOUSE", "கண்ணன் மருந்தகம்|KANNAN MEDICALS", "குளிர் ஐஸ்கிரீம்|KULIR ICE CREAM", "காவியா சில்க்ஸ்|KAVIYA SILKS & SAREES", "பாலா மொபைல்ஸ்|BALA MOBILES · RECHARGE", "வெற்றி சைக்கிள் மார்ட்|VETRI CYCLE MART", "அம்மன் பூக்கடை|AMMAN FLOWER SHOP", "நிலா பேக்கரி|NILA BAKERY", "ராஜா டெய்லர்ஸ்|RAJA TAILORS", "செல்வி ஜெராக்ஸ்|SELVI XEROX · PRINT", "சூரியா ஹார்டுவேர்ஸ்|SURIYA HARDWARES", "பொன்னி அரிசி மண்டி|PONNI RICE MANDI", "கடல் மீன் உணவகம்|KADAL FISH KITCHEN"], "வணக்கம்|VANAKKAM", ["தெரு விழா|STREET FEST", "கபடி|KABADDI FINAL", "இசை இரவு|MUSIC NIGHT"], "21 பேருந்து CITY"),
 "ml": ("AnekMalayalam", ["മുരുകൻ ചായക്കട|MURUGAN TEA SHOP", "അന്ന ഹോട്ടൽ|ANNA HOTEL · MEALS", "ലക്ഷ്മി സ്റ്റോഴ്സ്|LAKSHMI STORES", "മലയാളം ബുക്സ്|MALAYALAM BOOKS", "കണ്ണൻ മെഡിക്കൽസ്|KANNAN MEDICALS", "കുളിർ ഐസ്ക്രീം|KULIR ICE CREAM", "കാവ്യ സിൽക്സ്|KAVYA SILKS & SAREES", "ബാല മൊബൈൽസ്|BALA MOBILES · RECHARGE", "വിജയ സൈക്കിൾസ്|VIJAYA CYCLES", "അമ്മ പൂക്കട|AMMA FLOWER SHOP", "നിലാ ബേക്കറി|NILA BAKERY", "രാജാ ടെയ്ലേഴ്സ്|RAJA TAILORS", "ദേവി പ്രിന്റ്സ്|DEVI XEROX · PRINT", "സൂര്യ ഹാർഡ്വെയർ|SURYA HARDWARES", "കുട്ടനാട് അരിക്കട|KUTTANAD RICE SHOP", "കായൽ മീൻകട|KAYAL FISH KITCHEN"], "സ്വാഗതം|WELCOME TO KERALA", ["വള്ളംകളി|BOAT RACE", "കഥകളി|KATHAKALI", "ഓണം|ONAM MELA"], "42 ബോട്ട് ജെട്ടി JETTY"),
 "kn": ("AnekKannada", ["ಮಂಜು ಟೀ ಸ್ಟಾಲ್|MANJU TEA STALL", "ಅನ್ನಪೂರ್ಣ ಭವನ|ANNAPURNA BHAVAN · VEG", "ಲಕ್ಷ್ಮಿ ಸ್ಟೋರ್ಸ್|LAKSHMI STORES", "ಕನ್ನಡ ಪುಸ್ತಕ ಮನೆ|KANNADA BOOK HOUSE", "ಕೃಷ್ಣ ಮೆಡಿಕಲ್ಸ್|KRISHNA MEDICALS", "ತಂಪು ಐಸ್ ಕ್ರೀಮ್|TAMPU ICE CREAM", "ಕಾವ್ಯ ಸಿಲ್ಕ್ಸ್|KAVYA SILKS & SAREES", "ಬಾಲ ಮೊಬೈಲ್ಸ್|BALA MOBILES · RECHARGE", "ವಿಜಯ ಸೈಕಲ್ಸ್|VIJAYA CYCLE MART", "ಮಲ್ಲಿಗೆ ಹೂವಿನ ಅಂಗಡಿ|MALLIGE FLOWER SHOP", "ಸವಿ ಬೇಕರಿ|SAVI BAKERY", "ರಾಜ ಟೈಲರ್ಸ್|RAJA TAILORS", "ದೇವಿ ಜೆರಾಕ್ಸ್|DEVI XEROX · PRINT", "ಸೂರ್ಯ ಹಾರ್ಡ್ವೇರ್|SURYA HARDWARES", "ಕಾವೇರಿ ಅಕ್ಕಿ ಅಂಗಡಿ|KAVERI RICE SHOP", "ಊಟದ ಮನೆ|OOTADA MANE MEALS"], "ಸುಸ್ವಾಗತ|WELCOME TO KARNATAKA", ["ದಸರಾ|DASARA FAIR", "ಕಬಡ್ಡಿ|KABADDI FINAL", "ಸಂಗೀತ ಸಂಜೆ|MUSIC NIGHT"], "14 ಅರಮನೆ PALACE"),
 "te": ("AnekTelugu", ["రాజు టీ స్టాల్|RAJU TEA STALL", "అన్నపూర్ణ మెస్|ANNAPURNA MESS · MEALS", "లక్ష్మి స్టోర్స్|LAKSHMI STORES", "తెలుగు పుస్తకాలు|TELUGU BOOK HOUSE", "కృష్ణ మెడికల్స్|KRISHNA MEDICALS", "చల్లని ఐస్ క్రీమ్|CHALLANI ICE CREAM", "కావ్య సిల్క్స్|KAVYA SILKS & SAREES", "బాల మొబైల్స్|BALA MOBILES · RECHARGE", "విజయ సైకిల్ మార్ట్|VIJAYA CYCLE MART", "మల్లె పూల దుకాణం|MALLE FLOWER SHOP", "వెన్నెల బేకరీ|VENNELA BAKERY", "రాజా టైలర్స్|RAJA TAILORS", "దేవి జిరాక్స్|DEVI XEROX · PRINT", "సూర్య హార్డ్వేర్|SURYA HARDWARES", "గోదావరి బియ్యం|GODAVARI RICE SHOP", "బిర్యానీ హౌస్|BIRYANI HOUSE"], "స్వాగతం|SWAGATHAM", ["బోనాలు|BONALU FEST", "కబడ్డీ|KABADDI FINAL", "పాటల రాత్రి|MUSIC NIGHT"], "8 బస్ స్టాండ్ CITY"),
}
def font(n, size, bold=700):
    f = ImageFont.truetype(f"{FONTS}/{n}.ttf", size, layout_engine=ImageFont.Layout.RAQM); f.set_variation_by_axes([{"Weight": bold, "Width": 100}.get(a["name"].decode() if isinstance(a["name"], bytes) else a["name"], a["default"]) for a in f.get_variation_axes()]); return f
def put(d, t, cx, cy, w, h, col, n):
    s = h
    while s > 8:
        f = font(n, s); b = d.textbbox((0, 0), t, font=f)
        if b[2] - b[0] <= w and b[3] - b[1] <= h: break
        s -= 2
    d.text((cx - (b[0] + b[2]) / 2, cy - (b[1] + b[3]) / 2), t, font=f, fill=col)
for k, (fn, shops, hi, posters, bus) in L.items():
    A = Image.new("RGB", (2048, 2048), "#777"); d = ImageDraw.Draw(A)
    for i, q in enumerate(shops):
        a, en = q.split("|"); bg, fg = COL[i]; x, y = (i % 2) * 1024, (i // 2) * 192; d.rectangle([x, y, x + 1023, y + 191], fill=bg); d.rectangle([x + 7, y + 7, x + 1016, y + 184], outline=fg, width=4); put(d, a, x + 512, y + 72, 900, 92, fg, fn); put(d, en, x + 512, y + 155, 860, 34, fg, "AnekTamil")
    a, en = hi.split("|"); d.rectangle([0, 1792, 1023, 2047], fill="#f3a712"); d.chord([720, 1796, 1016, 2180], 180, 360, fill="#e4572e"); d.rectangle([0, 1990, 1023, 2047], fill="#17616b"); put(d, a, 380, 1870, 620, 100, "#4a1024", fn); put(d, en, 380, 1955, 620, 40, "#4a1024", "AnekTamil")
    for i, (bg, fg) in enumerate([("#c9252d", "#ffe14a"), ("#0f7173", "#ffffff"), ("#fff1cf", "#6a1b4d")]):
        a, en = posters[i].split("|"); x = 1024 + i * 176; d.rectangle([x, 1792, x + 171, 2047], fill=bg); d.ellipse([x + 36, 1808, x + 136, 1908], fill=fg); put(d, a, x + 86, 1945, 150, 38, fg, fn); put(d, en, x + 86, 2010, 150, 22, fg, "AnekTamil")
    d.rectangle([1552, 1792, 2047, 1919], fill="#111418"); put(d, bus, 1800, 1856, 470, 62, "#ffb020", fn); d.rectangle([1552, 1920, 2047, 2047], fill="#ffffff"); put(d, {"ta": "TN 01 IV 2026", "ml": "KL 04 IV 2026", "kn": "KA 09 IV 2026", "te": "TG 09 IV 2026"}[k], 1800, 1984, 460, 66, "#111", "AnekTamil")
    A.save(f"{OUT}/signs_{k}.jpg", quality=92, subsampling=0)
