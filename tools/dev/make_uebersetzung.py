#!/usr/bin/env python3
"""Erzeugt docs/uebersetzung.csv aus game/i18n/texte.csv (Lauf N3, Strang D).

Zum Gegenlesen für Kiki: Schlüssel; Deutsch; Englisch; Wo; Anmerkung. Semikolon-getrennt,
UTF-8 mit BOM (Excel zeigt die Umlaute richtig). Kiki bessert in der Spalte „Englisch“ (und
„Anmerkung“) aus; der nächste Lauf übernimmt es in game/i18n/texte.csv.

  python tools/dev/make_uebersetzung.py            # schreibt docs/uebersetzung.csv
  python tools/dev/make_uebersetzung.py --back     # liest docs/uebersetzung.csv und schreibt
                                                   # die Spalten Deutsch/Englisch in texte.csv zurück
"""
import csv, glob, io, os, re, sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), '..', '..'))
GAME = os.path.join(ROOT, 'game')
TABLE = os.path.join(GAME, 'i18n', 'texte.csv')
OUT = os.path.join(ROOT, 'docs', 'uebersetzung.csv')

WHERE = {
    'scripts/ui/settings_menu.gd': 'Einstellungen',
    'scripts/ui/world_map.gd': 'Weltkarte, Levelkarte, Abspann nach dem Finale',
    'scripts/ui/overview_canvas.gd': 'Weltkarte (Übersicht der Welten)',
    'scripts/ui/skin_select.gd': 'Skins (Auswahl)',
    'scripts/ui/skin_reveal.gd': 'Skin-Freischaltung (Neuer Skin)',
    'scripts/universally/skins.gd': 'Skins (Bedingung zum Freischalten)',
    'scripts/ui/story_sequence.gd': 'Bildfolge (Überspringen)',
    'scripts/ui/ui_kit.gd': 'Knöpfe',
    'scripts/ui/notes_panel.gd': 'Notizen',
    'scripts/ui/title_screen.gd': 'Titelbild',
    'scripts/ui/world_info.gd': 'Namen der Welten (Karte, Notizen)',
    'scripts/ui/note_card.gd': 'Erklärkarte (noch nicht entdeckt)',
    'scripts/puzzle/level_hud.gd': 'Level-Anzeige (Kopfzeile, Pause, Abschluss-Bildschirm)',
    'scripts/puzzle/level_input.gd': 'Hinweis im Raum beim Tippen und Ziehen',
    'scripts/puzzle/puzzle_level.gd': 'Raum (Hinweise, Regelzeile)',
}
# Texte, die noch im zweiten Durchgang umziehen (Datei -> Schlüsselpräfixe)
PASS2 = {
    'END_': 'Abschluss-Bildschirm eines Levels (level_hud.gd, zweiter Durchgang)',
    'NOTES_': 'Notizen (notes_panel.gd)',
    'TAB_': 'Notizen, Reiter (notes_panel.gd)',
    'TITLE_HINT': 'Titelbild, Text unten (title_screen.gd)',
}
NOTES_ANMERKUNG = {
    'MSG_DRAG_AWAY': 'Deutsch sagt „Ritter“ (alter Name der Figur); Englisch sagt „Inky“.',
    'MSG_DRAG_BACK': 'Deutsch sagt „Ritter“ (alter Name der Figur); Englisch sagt „Inky“.',
    'CRED_END': 'Englisch frei: „in his own hand“ für „von ihm selbst“.',
    'LEVEL_W02_12': '„Zorn“ als „Wrath“ übersetzt.',
    'LEVEL_W01_10': '„Fundstücke“ als „Finds“.',
    'LEVEL_W05_04': '„Tusche“ als „Ink“ (Glossar: Tinte = ink).',
    'LEVEL_W05_11': '„Leere“ als „Emptiness“.',
    'NOTE_RISS_TITLE': '„Riss“ als „Tear“ (Riss im Papier).',
    'NOTE_NOTIZ_TITLE': '„Notizzettel“ als „Paper Slip“.',
    'NOTE_SAUGEN_TITLE': '„Zurückholen“ als „Taking Back“.',
    'NOTE_REGEN_TEXT': '„verlaufen“ (Tinte läuft aus) als „bleed“.',
    'END_STAR_DROP': '„Tropfen“ (dritter Stern) als „Drop“.',
}


def where_of(key, files):
    if key.startswith('LEVEL_'):
        return 'Levelname (game/levels/%s.level, Zeile „# name:“): Levelkarte, Kopfzeile im Raum, Abschluss' % key[6:].lower()
    if key.startswith('NOTE_') and key.endswith('_TITLE'):
        return 'Erklärkarte, Titel (game/data/notes.json): Karte im Raum, Notizen'
    if re.match(r'NOTE_.*_TITLE_W\d$', key):
        return 'Erklärkarte, anderer Titel in Welt %s (notes.gd, WORLD_TITLES)' % key[-1]
    if key.startswith('NOTE_') and key.endswith('_TEXT'):
        return 'Erklärkarte, Text (game/data/notes.json): Karte im Raum, Notizen'
    if key.startswith('NOTE_') and key.endswith('_TIP'):
        return 'Tipp oben in der Mitte beim ersten Betreten (game/data/notes.json)'
    if key.startswith('SKIN_') and not key.startswith(('SKIN_TITLE', 'SKIN_YOU', 'SKIN_MORE', 'SKIN_AT', 'SKIN_LOCKED',
                                                        'SKIN_CHOSEN', 'SKIN_NEW')):
        return 'Name des Skins (game/data/skins.json): Skin-Auswahl, Freischaltung'
    for pre, text in PASS2.items():
        if key.startswith(pre):
            return text
    if key.endswith('_1'):
        return 'Einzahl von %s' % key[:-2]
    names = [WHERE.get(f, f) for f in files]
    return '; '.join(dict.fromkeys(names)) if names else ''


def usage():
    use = {}
    for f in sorted(glob.glob(GAME + '/**/*.gd', recursive=True)):
        rel = os.path.relpath(f, GAME).replace('\\', '/')
        if rel.startswith('addons/') or rel == 'scripts/ui/ui_kit.gd':     # ui_kit nennt die Schlüssel nur für die Knopfform
            continue
        text = open(f, encoding='utf8').read()
        for k in set(re.findall(r'"([A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+)"', text)):
            use.setdefault(k, []).append(rel)
    return use


def write_doc():
    rows = list(csv.reader(open(TABLE, encoding='utf8', newline='')))[1:]
    use = usage()
    buf = io.StringIO()
    w = csv.writer(buf, delimiter=';', lineterminator='\r\n')
    w.writerow(['Schlüssel', 'Deutsch', 'Englisch', 'Wo', 'Anmerkung'])
    for k, de, en in rows:
        w.writerow([k, de.replace('\n', '\\n'), en.replace('\n', '\\n'), where_of(k, use.get(k, [])), NOTES_ANMERKUNG.get(k, '')])
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, 'w', encoding='utf-8-sig', newline='') as f:
        f.write(buf.getvalue())
    print(f'{len(rows)} Schlüssel -> {os.path.relpath(OUT, ROOT)}')


def read_back():
    src = list(csv.reader(open(OUT, encoding='utf-8-sig', newline=''), delimiter=';'))[1:]
    buf = io.StringIO()
    w = csv.writer(buf, lineterminator='\n')
    w.writerow(['keys', 'de', 'en'])
    for r in src:
        w.writerow([r[0], r[1].replace('\\n', '\n'), r[2].replace('\\n', '\n')])
    open(TABLE, 'w', encoding='utf8', newline='').write(buf.getvalue())
    print(f'{len(src)} Schlüssel -> game/i18n/texte.csv (danach Godot --import und i18n_check.py)')


if __name__ == '__main__':
    read_back() if '--back' in sys.argv else write_doc()
