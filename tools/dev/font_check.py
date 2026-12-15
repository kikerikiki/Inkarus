#!/usr/bin/env python3
"""Prüft, ob die Schriften des Spiels alle Zeichen der Texte haben (Lauf N3).
  python tools/dev/font_check.py
Zeichen: alle Zeichen aus game/i18n/texte.csv, den Fetzen (de/en), den Karten, dazu ä ö ü ß Ä Ö Ü ’ ' „ “ ” — – · …
Schriften: Reenie Beanie (Titel), clean-bold (Knöpfe), die Schrift des Standard-Themes (Labels)."""
import csv, json, os, sys
from fontTools.ttLib import TTFont
ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), '..', '..'))
G = os.path.join(ROOT, 'game')
FONTS = {
    'Titel (Reenie Beanie)': 'fonts/ReenieBeanie-Regular.ttf',
    'Knöpfe (clean-bold)': 'addons/coldrock-theme/assets/fonts/clean-bold.ttf',
    'Labels (clean, Standard-Theme)': 'addons/coldrock-theme/assets/fonts/clean.ttf',
    'Titel-Ersatz (playful)': 'addons/coldrock-theme/assets/fonts/playful.ttf',
}
extra = sys.argv[1:]
for f in extra:
    FONTS[f] = f
chars = set('äöüßÄÖÜ’\'„“”—–·…%?!:;,.()/+-0123456789')
for r in list(csv.reader(open(G + '/i18n/texte.csv', encoding='utf8', newline='')))[1:]:
    chars |= set(r[1]) | set(r[2])
for f in ('story.json', 'fetzen_en.json'):
    d = json.load(open(G + '/data/' + f, encoding='utf8'))
    d = d.get('fetzen', d)
    for w in '12345':
        for t in d[w]:
            chars |= set(t)
chars -= set('\n\r\t')
bad = 0
for name, path in FONTS.items():
    p = path if os.path.isabs(path) else os.path.join(G, path)
    cmap = TTFont(p).getBestCmap()
    missing = sorted(c for c in chars if ord(c) not in cmap)
    print(f'{name}: {len(chars)} Zeichen geprüft, fehlen: {"".join(missing) if missing else "keins"}')
    bad += len(missing)
sys.exit(1 if bad else 0)
