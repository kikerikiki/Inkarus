"""Lauf N19: wertet die CSV von n19_takt.gd aus.
  python tools/dev/n19_auswertung.py <Ordner> [<Ordner> ...]
Je Film: wie viele Bilder der Anzeige jedes Filmbild steht (30 auf 60 Hz soll 2-2-2 sein, 24 auf 60 Hz 3-2-3-2),
ausgelassene Filmbilder, längster Abstand zwischen zwei Bildern der Anzeige, längster Stillstand des Films am Wechsel."""
import collections
import csv
import json
import sys
from pathlib import Path

FPS = {"abspann": 24.0}


def lese(p):
    with open(p, encoding="utf-8") as f:
        return [{"t": float(r["t_ms"]), "dt": float(r["abstand_ms"]), "cpu": float(r["prozess_ms"]), "film": r["film"],
                 "neu": int(r["neues_bild"]), "pos": float(r["position"]), "e": r["ereignis"]} for r in csv.DictReader(f)]


def auswerten(p, hz=60.0):
    z = lese(p)
    fps = FPS.get(p.stem, 30.0)
    soll = hz / fps
    halte, ms, je_film = collections.Counter(), [], collections.defaultdict(list)
    seit, t0 = 0, None
    for r in z:
        if r["e"]:
            seit, t0 = 0, None
        if r["e"].startswith("film") and r["pos"] <= 0.0:
            r["neu"] = 1   # Bild 0 ist vorbereitet und erscheint mit dem Wechsel
        if r["neu"]:
            if t0 is not None:
                halte[seit] += 1
                ms.append(r["t"] - t0)
                je_film[r["film"]].append(seit)
            seit, t0 = 0, r["t"]
        seit += 1
    n = sum(halte.values()) or 1
    ok = sum(v for k, v in halte.items() if abs(k - soll) < 1.0)
    wechsel = [i for i, r in enumerate(z) if r["e"].startswith("film") or r["e"] == "schleife"][1 if not p.stem == "titel" else 0:]
    still, haenger = [], []
    for i in wechsel:
        nah = [r for r in z if abs(r["t"] - z[i]["t"]) < 900]
        haenger.append(max(r["dt"] for r in nah))
        # laengster Zeitraum ohne neues Filmbild (egal von welchem Film) um den Wechsel
        l, best = None, 0.0
        for r in nah:
            if r["neu"] and r["film"] != "":
                if l is not None:
                    best = max(best, r["t"] - l)
                l = r["t"]
        still.append(best)
    aus = sum(max(0, round((b["pos"] - a["pos"]) * fps) - 1) for a, b in zip([r for r in z if r["neu"]], [r for r in z if r["neu"]][1:])
              if a["film"] == b["film"] and b["pos"] > a["pos"])
    return {"folge": p.stem, "filmbilder": n, "gleichmaessig": 100.0 * ok / n, "halte": dict(sorted(halte.items())), "ausgelassen": aus,
            "laengstes_bild": max(r["dt"] for r in z[5:]), "ueber_25ms": sum(r["dt"] > 25 for r in z[5:]), "wechsel_stillstand": still, "wechsel_haenger": haenger}


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    for o in sys.argv[1:]:
        print("==", o)
        for p in sorted(Path(o).glob("*.csv")):
            a = auswerten(p)
            print(f"{a['folge']:8} gleichmäßig {a['gleichmaessig']:5.1f} %  steht (Bilder: Anzahl) {a['halte']}  ausgelassen {a['ausgelassen']}  "
                  f"längstes Bild {a['laengstes_bild']:.0f} ms  >25 ms: {a['ueber_25ms']}  Stillstand am Wechsel {[round(x) for x in a['wechsel_stillstand']]}  Hänger {[round(x) for x in a['wechsel_haenger']]}")
