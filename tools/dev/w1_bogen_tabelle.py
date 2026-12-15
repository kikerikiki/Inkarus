"""Lauf W1, D: macht aus den Messdateien von w1_bogen_messung.gd die Tabelle (Markdown auf stdout).
   python tools/dev/w1_bogen_tabelle.py <alt1.json,alt2.json> <neu1.json,neu2.json> [sofort.json]"""
import json, sys

def load(fs):
    return [json.load(open(f, encoding="utf-8")) for f in fs.split(",") if f]

def agg(runs, room, key):
    vals = []
    for r in runs:
        w = r.get(room, {}).get("wuerfe", [])
        if w:
            vals.append(max(x.get(key, 0) for x in w))
    return vals

def ms(v):
    return "%.1f" % (v / 1000.0)

def cell(vals):
    return "%s (%s)" % (ms(max(vals)), "/".join(ms(v) for v in vals)) if vals else "-"

alt, neu = load(sys.argv[1]), load(sys.argv[2])
sof = load(sys.argv[3]) if len(sys.argv) > 3 else []
rooms = list(neu[0].keys())
print("| Raum | Würfe | ganzes Bild vorher (ms) | ganzes Bild nachher (ms) | Planung vorher (ms, größter einzelner Plan im Wurf) | Planung nachher (ms, größte Rechenzeit je Bild)|")
print("|---|---|---|---|---|---|")
for r in rooms:
    n = len(neu[0][r]["wuerfe"])
    print("| %s | %d | %s | %s | %s | %s |" % (r, n, cell(agg(alt, r, "wall_us")), cell(agg(neu, r, "wall_us")),
        cell(agg(alt, r, "plan_us")), cell(agg(neu, r, "tick_us"))))
print()
print("Zeit, bis nach dem Betreten alle Pläne bereit sind, und nach einem Zug (Fenster, Mittel der Läufe):")
print()
print("| Raum | nach Betreten (Bilder / ms) | nach einem Zug (Bilder / ms) |")
print("|---|---|---|")
for r in rooms:
    b = [x[r]["bereit"] for x in neu]
    z = [x[r].get("nach_zug") for x in neu if x[r].get("nach_zug")]
    f = lambda L: "%d / %d" % (sum(i["frames"] for i in L) / len(L), sum(i["ms"] for i in L) / len(L)) if L else "-"
    print("| %s | %s | %s |" % (r, f(b), f(z)))
if sof:
    print()
    print("Wurf im ersten Bild nach dem Betreten (alter Bogen, weil Plan noch nicht fertig):")
    print()
    print("| Raum | Würfe | davon alter Bogen (offen) | ausgewichen / frei / bleibt |")
    print("|---|---|---|---|")
    to = tt = 0
    for r in rooms:
        w = sof[0][r]["wuerfe"]
        st = [x["status"] for x in w]
        o = st.count("offen")
        to += o
        tt += len(w)
        print("| %s | %d | %d | %d / %d / %d |" % (r, len(w), o, st.count("ausgewichen"), st.count("frei"), st.count("bleibt")))
    print("| gesamt | %d | %d | |" % (tt, to))
