"""Lauf T7, B5: Tabelle vorher/nachher aus den .jsonl der Messung.
   python tools/dev/wechsel_tabelle.py <vorher.jsonl> <nachher.jsonl> > wechsel.md"""
import json, sys, statistics as st

def lade(p):
    out = {}
    for l in open(p, encoding="utf-8"):
        l = l.strip()
        if not l:
            continue
        d = json.loads(l)
        out.setdefault(d["name"], {"kalt": [], "warm": []})["kalt" if d["kalt"] else "warm"].append(d)
    return out

def agg(rows, key):
    v = [r[key] for r in rows]
    if not v:
        return None
    return st.median(v), max(v)

def zelle(rows, key, fmt="%d"):
    a = agg(rows, key)
    return "-" if a is None else (fmt % a[0]) + " / " + (fmt % a[1])

NAMEN = {
    "start": "App-Start (leerer Baum bis Titel)",
    "titel_intro": "Titel zur Bildfolge (Intro, Anfang)",
    "titel_karte": "Titel zur Karte",
    "bildfolge_ende": "Bildfolge zu Ende zur Karte",
    "welt_wechsel": "Karte: Welt wechseln",
    "skin_hin": "Karte zur Skin-Auswahl",
    "skin_zurueck": "Skin-Auswahl zur Karte",
    "einst_hin": "Titel zu Einstellungen",
    "einst_zurueck": "Einstellungen zum Titel",
    "levelende": "Level-Ende (Siegesschirm, Fetzen)",
    "finale_start": "Finale (Bildfolge über dem Level)",
    "abspann_start": "Abspann beginnt",
    "abspann_karte": "Abspann zur Karte",
    "hintergrund": "Rückkehr aus dem Hintergrund (nur simuliert)",
}
for w in range(1, 6):
    NAMEN["karte_level_w%d" % w] = "Karte zum Level, Welt %d" % w
    NAMEN["raum_w%d" % w] = "Raumwechsel, Welt %d" % w
    NAMEN["neustart_w%d" % w] = "Level-Neustart, Welt %d" % w
for w in (1, 3, 5):
    NAMEN["level_karte_w%d" % w] = "Level zur Karte, Welt %d" % w

v = lade(sys.argv[1])
n = lade(sys.argv[2]) if len(sys.argv) > 2 else {}
print("| Wechsel | Stand | Läufe kalt/warm | Dauer ms kalt (Median / schlechtester) | Dauer ms warm | schwarze Bilder kalt | schwarze Bilder warm | längste Folge schwarz (warm, schlechtester) | längstes Bild ms (warm, schlechtester) |")
print("|---|---|---|---|---|---|---|---|---|")
reihenfolge = [k for k in NAMEN if k in v or k in n]
for k in reihenfolge:
    for stand, d in (("vorher", v), ("nachher", n)):
        if k not in d:
            continue
        r = d[k]
        ok_k = [x for x in r["kalt"]]
        ok_w = [x for x in r["warm"]]
        bad = sum(1 for x in ok_k + ok_w if not x["ok"])
        print("| %s | %s | %d/%d%s | %s | %s | %s | %s | %s | %s |" % (
            NAMEN[k], stand, len(ok_k), len(ok_w), (" (%d ohne Ende)" % bad) if bad else "",
            zelle(ok_k, "dauer_ms"), zelle(ok_w, "dauer_ms"),
            zelle(ok_k, "schwarz"), zelle(ok_w, "schwarz"),
            zelle(ok_w, "schwarz_folge"), zelle(ok_w, "max_dt_ms", "%.0f")))
