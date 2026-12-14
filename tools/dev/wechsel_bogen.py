"""Lauf T7, B5: Kontaktbogen der Blende je Welt aus den Filmen (wechsel_film.sh karte_level_w1..5).
   python tools/dev/wechsel_bogen.py <Filmordner> <aus.png>"""
import sys, glob
from PIL import Image, ImageDraw
root, out = sys.argv[1], sys.argv[2]
BILDER = [0, 3, 6, 9, 12, 16, 22, 28, 34, 40]
TW = 104
rows = []
for w in range(1, 6):
    d = "%s/karte_level_w%d" % (root, w)
    a = int(open(d + "/mark.txt").read().split()[3])
    files = sorted(glob.glob(d + "/f*.png"))
    rows.append([Image.open(files[a + k]).convert("RGB") for k in BILDER])
rows = [[im.resize((TW, int(im.height * TW / im.width))) for im in r] for r in rows]
th = rows[0][0].height
sheet = Image.new("RGB", (len(BILDER) * (TW + 6) + 6 + 50, 5 * (th + 6) + 6 + 18), (235, 232, 224))
dr = ImageDraw.Draw(sheet)
for c, k in enumerate(BILDER):
    dr.text((56 + c * (TW + 6), 3), "%d ms" % round(k * 1000 / 60), fill=(40, 40, 40))
for r, row in enumerate(rows):
    dr.text((6, 24 + r * (th + 6) + th // 2), "Welt %d" % (r + 1), fill=(40, 40, 40))
    for c, im in enumerate(row):
        sheet.paste(im, (50 + 6 + c * (TW + 6), 18 + 6 + r * (th + 6)))
sheet.save(out)
print(sheet.size)
