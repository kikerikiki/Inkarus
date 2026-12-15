#!/usr/bin/env python3
"""Prüft die Übersetzung (Lauf N3, Strang D). Kein Godot nötig.

  python tools/dev/i18n_check.py            # Bericht, Exit 1 bei Fehlern
  python tools/dev/i18n_check.py --list     # zusätzlich: die offenen Texte des zweiten Durchgangs

Geprüft wird:
  1. game/i18n/texte.csv: Kopf `keys,de,en`, jeder Schlüssel einmal, de und en gefüllt,
     gleiche Platzhalter (%d, %s) in beiden Sprachen.
  2. Jeder Schlüssel, den der Code nennt (Lang.t("X"), tr("X"), UiKit.button("X") ...), steht in
     der Tabelle; jeder Schlüssel der Tabelle wird im Code oder in den Daten gebraucht.
  3. Daten: jedes Level (w*.level), jede Erklärkarte (notes.json), jeder Skin (skins.json) hat
     seine Schlüssel; der deutsche Text der Tabelle ist der Text der Datei.
  4. Sichtbare Texte im Code: kein deutsches oder englisches Wort als Literal an einer
     Text-Stelle (`.text =`, `message(` ...), außer in den Entwickler-Dateien (DEV_FILES)
     und den Stellen des zweiten Durchgangs (PASS2, siehe unten).
  5. Die englischen Fetzen sind die der Regie, wörtlich, in gleicher Zahl.
"""
import csv, glob, json, os, re, sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), '..', '..'))
GAME = os.path.join(ROOT, 'game')
TABLE = os.path.join(GAME, 'i18n', 'texte.csv')

# Nur im Debug-Build oder Werkzeug; nie für Spieler sichtbar.
DEV_FILES = {
    'scripts/universally/sound_bank.gd', 'scripts/universally/playtest_notes.gd',
    'scripts/ui/playtest_panel.gd', 'scripts/universally/test_mode.gd',
    'scripts/universally/feedback_menu.gd', 'scenes/ui/feedback_menu.tscn',
    'scripts/puzzle/puzzle_level_data.gd', 'scripts/puzzle/level_manifest.gd',
    'scripts/universally/lang.gd',
}
# Zweiter Durchgang (nach dem Zusammenführen): diese Dateien tragen noch deutsche Literale.
# Jeder Eintrag verschwindet, sobald der Text über `tr()`/`Lang.t()` läuft.
PASS2 = {
    'scripts/ui/title_screen.gd', 'scripts/ui/notes_panel.gd', 'scripts/ui/page_viewer.gd',
    'scripts/puzzle/page_slip.gd', 'scripts/universally/story.gd',
}
# In level_hud.gd: der Abschluss-Bildschirm (EndCard) ist zweiter Durchgang.
# Schlüssel, die erst der zweite Durchgang benutzt.
PASS2_KEYS = {'END_STAR_DONE', 'END_STAR_THRIFTY', 'END_STAR_DROP', 'END_NONE_HERE', 'END_ALREADY',
              'END_FEWER_ECHOES', 'END_SECRET', 'NOTES_TITLE', 'NOTES_COUNT_CARDS', 'NOTES_COUNT_SCRAPS',
              'NOTES_SEQUENCES', 'TAB_CARDS', 'TAB_STORY', 'NOTES_GAP_LEVEL', 'NOTES_GAP_FINALE', 'NOTES_GAP_BONUS', 'TAB_PAGES',
              'TITLE_HINT'}
# Deutsche Rückfalltexte im Code, deren Übersetzung in der Tabelle steht (NOTE_*_TITLE_W*).
FALLBACKS = {('scripts/universally/notes.gd', s) for s in ('Seidenpapier', 'Fächer', 'Frische Tusche',
                                                           'Papierlaterne', 'Siegel')}
# Umgebungsvariable, Spielstandfeld: keine Texte.
NOT_TEXT = {'INKARUS_LANG'}
PASS2_LITERALS = {
    'scripts/puzzle/level_hud.gd': {'Geschafft', 'Sparsam', 'Tropfen', 'hier keiner', 'schon geschafft',
                                    'nie mehr Echos\\nals das Ziel', 'Geheimen Weg entdeckt!', 'Weiter',
                                    'Feedback geben', 'Continue'},
}
TEXT_SINK = re.compile(r'\.text\s*=|\btext\s*=|\.text\s*\+=|message\(|tooltip_text|placeholder_text|set_text\(|title\s*=|draw_string')
SAFE_CALL = re.compile(r'(Lang\.(?:t|n|has|t_or)|\btr|UiKit\.button|_slider_label|push_error|push_warning|print|printerr|assert)\(\s*$')
LIT = re.compile(r'"((?:[^"\\\n]|\\.)*)"')
KEY = re.compile(r'^[A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+$')


def code_part(line):
    out, q, i = [], False, 0
    while i < len(line):
        c = line[i]
        if c == '\\' and q:
            out.append(line[i:i + 2]); i += 2; continue
        if c == '"':
            q = not q
        if c == '#' and not q:
            break
        out.append(c); i += 1
    return ''.join(out)


def read_table():
    rows = list(csv.reader(open(TABLE, encoding='utf8', newline='')))
    return rows


def placeholders(s):
    return sorted(re.findall(r'%[-0-9.]*[sd]', s))


def main():
    errors, notes = [], []
    rows = read_table()
    if rows[0] != ['keys', 'de', 'en']:
        errors.append('texte.csv: Kopfzeile muss keys,de,en heißen')
    table = {}
    for n, r in enumerate(rows[1:], 2):
        if len(r) != 3:
            errors.append(f'texte.csv Zeile {n}: {len(r)} Spalten statt 3 ({r[:1]})')
            continue
        k, de, en = r
        if k in table:
            errors.append(f'texte.csv: Schlüssel doppelt: {k}')
        table[k] = (de, en)
        if not de.strip():
            errors.append(f'texte.csv: {k} ohne Deutsch')
        if not en.strip():
            errors.append(f'texte.csv: {k} ohne Englisch')
        if placeholders(de) != placeholders(en):
            errors.append(f'texte.csv: {k} Platzhalter verschieden: {placeholders(de)} / {placeholders(en)}')

    # ---- Code: Schlüssel und sichtbare Literale
    code_keys, literals = set(), []
    for f in sorted(glob.glob(GAME + '/**/*.gd', recursive=True) + glob.glob(GAME + '/**/*.tscn', recursive=True)):
        rel = os.path.relpath(f, GAME).replace('\\', '/')
        if rel.startswith('addons/'):
            continue
        tq = False
        for n, line in enumerate(open(f, encoding='utf8'), 1):
            if line.count('"""') % 2:
                tq = not tq
                continue
            if tq:
                continue
            code = code_part(line)
            for m in LIT.finditer(code):
                s = m.group(1)
                if s in NOT_TEXT or (rel, s) in FALLBACKS or re.match(r'^\s*"[^"]+"\s*:\s*\d', line):
                    continue
                if KEY.match(s):
                    if not s.startswith('PILL_'):
                        code_keys.add(s)
                    continue
                if re.fullmatch(r'[a-z][a-z0-9_]*', s):      # Kennung (Einstellung, Schlüssel), kein Text
                    continue
                # Schlüsselanfänge für zusammengesetzte Schlüssel (LEVEL_, NOTE_%s_TITLE ...)
                if re.match(r'^[A-Z]+(?:_[A-Z%sd]+)*_?$', s) and ('_' in s) and (s.endswith('_') or '%' in s):
                    continue
                before = code[:m.start()]
                if SAFE_CALL.search(before):
                    continue
                if rel in DEV_FILES:
                    continue
                if re.search(r'push_error|push_warning|\bprint\(|printerr|assert\(|\.name\s*=|get_node|has_node', code):
                    continue
                if not re.search(r'[A-Za-zÄÖÜäöüß]{2}', s):
                    continue
                sink = bool(TEXT_SINK.search(code))
                words = bool(re.search(r'[A-Za-zÄÖÜäöüß]+[ ]+[A-Za-zÄÖÜäöüß]+', s)) or bool(re.search(r'[äöüßÄÖÜ]', s))
                if sink and re.search(r'[A-Za-zÄÖÜäöüß]{3}', s) or (words and not re.fullmatch(r'[#~x^()Yg%A-Za-z]{6,}', s)):
                    literals.append((rel, n, s))
    # Schlüssel in Code: Muster mit Platzhaltern werden über die Daten abgedeckt
    open_pass2 = []
    for rel, n, s in literals:
        if rel in PASS2 or s in PASS2_LITERALS.get(rel, set()):
            open_pass2.append((rel, n, s))
            continue
        if re.fullmatch(r'[A-Za-z0-9_]+', s) and s[:1].isupper() and ' ' not in s and rel not in ('scripts/ui/ui_kit.gd',):
            # Knotenname (CamelCase) ohne Leerzeichen: kein sichtbarer Text, außer an einer Text-Stelle
            if not any(rel == r and True for r in ()):
                pass
        errors.append(f'{rel}:{n}: Text im Code, nicht übersetzt: {s!r}')
    for k in sorted(code_keys):
        if k not in table:
            errors.append(f'Code nennt Schlüssel, der nicht in texte.csv steht: {k}')

    # ---- Daten
    used = set(code_keys)
    for f in sorted(glob.glob(GAME + '/levels/w0*.level')):
        lid = os.path.basename(f)[:-6]
        name = open(f, encoding='utf8').readline().replace('# name:', '').strip()
        k = 'LEVEL_' + lid.upper()
        used.add(k)
        if k not in table:
            errors.append(f'Level {lid} ohne Schlüssel {k}')
        elif table[k][0] != name:
            errors.append(f'{k}: Deutsch in der Tabelle ({table[k][0]!r}) ist nicht der Name in der Datei ({name!r})')
    notes_json = json.load(open(GAME + '/data/notes.json', encoding='utf8'))['notes']
    for n in notes_json:
        for field, suffix in (('title', 'TITLE'), ('text', 'TEXT'), ('tip', 'TIP')):
            if field == 'tip' and not n.get('tip'):
                continue
            k = 'NOTE_%s_%s' % (n['id'].upper(), suffix)
            used.add(k)
            if k not in table:
                errors.append(f'Karte {n["id"]}: Schlüssel {k} fehlt')
            elif table[k][0] != n[field]:
                errors.append(f'{k}: Deutsch weicht von notes.json ab')
    for k in table:
        if re.match(r'NOTE_[A-Z_]+_TITLE_W\d$', k):
            used.add(k)
    for s in json.load(open(GAME + '/data/skins.json', encoding='utf8'))['skins']:
        k = 'SKIN_' + s['id'].upper()
        used.add(k)
        if k not in table:
            errors.append(f'Skin {s["id"]}: Schlüssel {k} fehlt')
        elif table[k][0] != s['name']:
            errors.append(f'{k}: Deutsch weicht von skins.json ab')
    for k in table:
        if k.endswith('_1') and k[:-2] in table:
            used.add(k)
    for k in sorted(table):
        if k not in used and k not in PASS2_KEYS:
            errors.append(f'Schlüssel ohne Verwendung: {k}')

    # ---- Fetzen
    try:
        de = json.load(open(GAME + '/data/story.json', encoding='utf8'))['fetzen']
        en = json.load(open(GAME + '/data/fetzen_en.json', encoding='utf8'))
        for w in '12345':
            if len(de[w]) != len(en[w]):
                errors.append(f'Fetzen Welt {w}: {len(de[w])} deutsch, {len(en[w])} englisch')
        reg = os.path.join(ROOT, 'build', 'n3', 'auftrag', 'sprache', 'fetzen_en.json')
        if os.path.exists(reg) and open(reg, 'rb').read() != open(GAME + '/data/fetzen_en.json', 'rb').read():
            errors.append('fetzen_en.json weicht von der Datei der Regie ab (wörtlich übernehmen!)')
    except Exception as e:  # noqa: BLE001
        errors.append(f'Fetzen nicht prüfbar: {e}')

    print(f'{len(table)} Schlüssel, {len(code_keys)} im Code genannt, '
          f'{len(open_pass2)} Texte im zweiten Durchgang offen')
    if '--list' in sys.argv:
        for rel, n, s in open_pass2:
            print(f'  Durchgang 2: {rel}:{n}: {s!r}')
    for e in errors:
        print('FEHLER', e)
    print('Übersetzungsprüfung:', 'ROT, %d Fehler' % len(errors) if errors else 'grün')
    return 1 if errors else 0


if __name__ == '__main__':
    sys.exit(main())
