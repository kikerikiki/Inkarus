"""Findet sichtbare Texte (String-Literale) in game/**/*.gd und *.tscn.
Aufruf: python tools/dev/scan_strings.py [--all]  -> Liste file:line: literal"""
import re, sys, glob, os
ROOT = os.path.join(os.path.dirname(__file__), '..', '..', 'game')
LIT = re.compile(r'"((?:[^"\\\n]|\\.)*)"')
def code_part(line):
    # Kommentar abschneiden (# ausserhalb von Strings)
    out = []; q = False; i = 0
    while i < len(line):
        c = line[i]
        if c == '\\' and q: out.append(line[i:i+2]); i += 2; continue
        if c == '"': q = not q
        if c == '#' and not q: break
        out.append(c); i += 1
    return ''.join(out)
def texty(s):
    if s.startswith(('res://', 'user://')): return False
    if not re.search(r'[A-Za-zÄÖÜäöüß]{2}', s): return False
    # Bezeichner/Schluessel: kleinbuchstaben, zahlen, _ , : / . - |
    if re.fullmatch(r'[a-z0-9_:/.\-|%$@#,+*\[\]()]+', s): return False
    if re.fullmatch(r'[A-Za-z0-9_]+', s) and ' ' not in s and not re.search(r'[äöüß]', s) and s[:1].islower(): return False
    return True
def scan(files=None):
    res = []
    for f in sorted(glob.glob(os.path.join(ROOT, '**', '*.gd'), recursive=True) + glob.glob(os.path.join(ROOT, '**', '*.tscn'), recursive=True)):
        rel = os.path.relpath(f, ROOT).replace('\\', '/')
        if rel.startswith('addons/'): continue
        tq = False
        for n, line in enumerate(open(f, encoding='utf8'), 1):
            if line.count('"""') % 2: tq = not tq; continue
            if tq: continue
            for m in LIT.finditer(code_part(line)):
                if texty(m.group(1)): res.append((rel, n, m.group(1), line.strip()))
    return res
if __name__ == '__main__':
    for rel, n, s, line in scan():
        print(f'{rel}:{n}: {s!r}')
