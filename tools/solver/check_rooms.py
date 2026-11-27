#!/usr/bin/env python3
"""Qualitaetsregeln fuer Raeume, Level und Welten (Runde 4, F2 bis F5).

Diese Regeln sind Tests, keine Empfehlungen. Gruen heisst nur: kein Raum
verstoesst gegen sie. Ob ein Raum GUT ist, sagt dieser Test nicht.

Pro Raum
  R1  parst, loesbar, par im Header == Solver, ink in {par, par+1}
  R2  Minimalloesung 4 bis 12 Aktionen (Abschlusslevel bis 16)
  R3  hoechstens 3 unterschiedliche Minimalloesungen
  R4  ohne Echos nicht loesbar (ausser Welt 1, Level 1 und 2)
Pro Level
  L1  Raumzahl: normal 3, boss 5, bonus 3; jede Ideenzeile ist gesetzt
  L2  genau ein Tintentropfen, erreichbar (drop_reachable) und nicht auf dem
      Weg (drop_extra)
Pro Welt
  W1  11 normale Level, 1 Abschlusslevel, 1 Bonuslevel = 41 Raeume
  W2  genau ein geheimer Ausgang, in einem normalen Level, erreichbar
  W3  Ideenzeilen eindeutig
  W4  slack 0 in hoechstens 20 % der Raeume
  W5  kein Mechanik-Set oefter als 4-mal (rooms_lib.technique_set)
  W6  Schwierigkeit steigt sanft: Mittel der Level 1-4 <= 5-8 <= 9-12
Ueber alles
  G1  keine Duplikate: zwei Raeume mit weniger als 15 % abweichenden Zellen
      (auch gespiegelt) sind eines zu viel
  G2  jede Mechanik wird isoliert eingefuehrt: der erste Raum, in dem sie
      vorkommt, enthaelt keine andere Mechanik
  G3  Schwierigkeit steigt ueber die Welten deutlich (Weltmittel + 4)
Tutorial und Form (Nachtrag Runde 4)
  T1  Erklaerkarten existieren in game/data/notes.json, hoechstens 10 Woerter
  T2  ein Raum mit Erklaerkarte hat keine Sackgasse (man kann sich nicht
      festspielen; Tod setzt nur zurueck)
  T3  jede Mechanik hat dort, wo sie zuerst vorkommt, ihre Erklaerkarte; der
      erste Tropfen ebenso; die Grundlagen stehen in Welt 1, Level 1 bis 3
  S1  zwei Raeume hintereinander haben nicht dieselbe Silhouette
  S2  keine zwei Raeume einer Welt haben dieselbe Form

Aufruf: python tools/solver/check_rooms.py [--report] [--partial]
  --report   Tabelle aller Raeume
  --partial  Welt-Vollstaendigkeit (W1, W2) und G3 nicht erzwingen — fuer
             die Arbeit an einer unfertigen Welt. Nie fuer die Abnahme.
"""

from __future__ import annotations

import os
import sys
from collections import Counter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import levels  # noqa: E402
import rooms_lib  # noqa: E402

ROOM_COUNT = {"normal": 3, "boss": 5, "bonus": 3}
MAX_SLACK0 = 0.20
MAX_SET_USES = 4
DUP_THRESHOLD = 0.15
WORLD_STEP = 4.0
# Silhouette (Wand gegen Nicht-Wand, ueber jede Lage und gespiegelt): Zwei
# Raeume hintereinander muessen sich klar unterscheiden, zwei beliebige einer
# Welt duerfen nicht dieselbe Form haben.
CONSECUTIVE_SILHOUETTE = 0.40
WORLD_SILHOUETTE = 0.20
BASICS = ["laufen", "fallen", "werfen", "steigen", "saugen", "budget", "undo",
          "tropfen", "sterne"]
NOTE_OF_MECHANIC = {
    "platte": "platte", "pfuetze": "pfuetze", "radierer": "radierer",
    "leiter": "leiter", "block": "block", "punkte": "punkte", "rift": "riss",
    "notiz": "notiz", "fass": "fass", "fresser": "fresser",
    "sand": "sand", "boulder": "boulder", "spikes": "spikes", "wind": "wind",
    "waage": "waage", "nass": "nass", "lampe": "lampe", "papier": "papier",
    "presse": "presse", "kaffee": "kaffee", "zahnrad": "zahnrad",
    "zahnluecke": "zahnluecke", "sperrzone": "sperrzone", "sauger": "sauger",
}
NOTES_JSON = os.path.join(levels.ROOT, "game", "data", "notes.json")
NOTE_IDS = set()
T2_EXEMPT = {"undo", "saugen"}
# Mechaniken, die nur zusammen mit einer anderen etwas tun.
G2_REQUIRES = {"lampe": {"nass"}}


def main() -> int:
    report = "--report" in sys.argv
    partial = "--partial" in sys.argv
    problems: list[str] = []

    def fail(msg: str) -> None:
        problems.append(msg)

    import json
    for note in json.load(open(NOTES_JSON, encoding="utf-8"))["notes"]:
        NOTE_IDS.add(note["id"])
        if len(note["text"].split()) > 10:
            fail(f"T1 Erklaerkarte '{note['id']}' hat mehr als 10 Woerter")
    manifests = levels.all_manifests()
    if not manifests:
        print("keine Level gefunden")
        return 1
    rooms = []  # (manifest, index, id, text, metrics)
    for m in manifests:
        if m.error:
            fail(f"{m.id}: Manifest: {m.error}")
            continue
        if len(m.room_ids) != ROOM_COUNT[m.type]:
            fail(f"{m.id}: L1 {len(m.room_ids)} Raeume, Typ {m.type} braucht {ROOM_COUNT[m.type]}")
        drops = []
        for i, path in enumerate(m.room_paths()):
            rid = m.room_ids[i]
            if not m.ideas[i]:
                fail(f"{rid}: L1 Ideenzeile fehlt")
            if not os.path.exists(path):
                fail(f"{rid}: Raumdatei fehlt")
                continue
            text = open(path, encoding="utf-8").read()
            r = rooms_lib.room_metrics(path)
            rooms.append((m, i, rid, text, r))
            if r["error"]:
                fail(f"{rid}: R1 Parse: {r['error']}")
                continue
            if not r["solvable"]:
                fail(f"{rid}: R1 unloesbar mit ink={r['ink']}")
                continue
            if r["par_solver"] != r["par_header"]:
                fail(f"{rid}: R1 par Header {r['par_header']} != Solver {r['par_solver']}")
            if r["ink_max"] not in (r["par_solver"], r["par_solver"] + 1):
                fail(f"{rid}: R1 ink {r['ink_max']} (mit Faessern) nicht in {{par, par+1}}")
            head = rooms_lib.header_of(text)
            note_ids = [n.strip() for n in head.get("note", "").split(",") if n.strip()]
            for n in note_ids:
                if n not in NOTE_IDS:
                    fail(f"{rid}: T1 unbekannte Erklaerkarte '{n}'")
            # Ausnahmen (DECISIONS.md): Der Undo-Raum MUSS eine Sackgasse
            # haben. Der Raum, der Zurueckholen lehrt, braucht dieselbe Tinte
            # zweimal — wer sie beim zweiten Mal falsch ablegt und umkehrt,
            # steht fest; das laesst sich nicht wegbauen.
            if note_ids and not (set(note_ids) & T2_EXEMPT) and r["dead_ends"] != 0:
                fail(f"{rid}: T2 Einfuehrungsraum hat {r['dead_ends']} Sackgassen-Zustaende "
                     f"(man kann sich festspielen)")
            longest = 16 if m.type == "boss" else 12
            if not 4 <= r["shortest"] <= longest:
                fail(f"{rid}: R2 Minimalloesung {r['shortest']} Aktionen (erlaubt 4 bis {longest})")
            if r["min_solutions"] > 3:
                fail(f"{rid}: R3 {r['min_solutions']}+ Minimalloesungen")
            tutorial = m.world == 1 and m.number <= 2
            if r["no_echo_solvable"] and not tutorial:
                fail(f"{rid}: R4 ohne Echos loesbar")
            if r["has_drop"]:
                drops.append(rid)
                if not r["drop_reachable"]:
                    fail(f"{rid}: L2 Tropfen nicht erreichbar")
                elif not r["drop_extra"]:
                    fail(f"{rid}: L2 Tropfen liegt auf dem Weg (Laenge {r['drop_len']} "
                         f"bei {r['shortest']}, par {r['drop_par']} bei {r['par_solver']})")
            if r["has_secret"] and not r["secret_reachable"]:
                fail(f"{rid}: W2 geheimer Ausgang nicht erreichbar")
        if len(drops) != 1:
            fail(f"{m.id}: L2 {len(drops)} Tintentropfen (genau einer verlangt): {drops}")
    rooms_lib.save_cache()

    solved = [x for x in rooms if not x[4]["error"] and x[4]["solvable"]]
    worlds = sorted({m.world for m in manifests if not m.error})
    world_means = {}
    for w in worlds:
        wm = [m for m in manifests if not m.error and m.world == w]
        wr = [x for x in solved if x[0].world == w]
        kinds = Counter(m.type for m in wm)
        if not partial:
            if (kinds["normal"], kinds["boss"], kinds["bonus"]) != (11, 1, 1):
                fail(f"Welt {w}: W1 {kinds['normal']} normale, {kinds['boss']} Abschluss-, "
                     f"{kinds['bonus']} Bonuslevel (verlangt 11, 1, 1)")
            if len([x for x in rooms if x[0].world == w]) != 41:
                fail(f"Welt {w}: W1 {len([x for x in rooms if x[0].world == w])} Raeume (verlangt 41)")
        secrets = [x for x in wr if x[4]["has_secret"]]
        if len(secrets) > 1 or (len(secrets) != 1 and not partial):
            fail(f"Welt {w}: W2 {len(secrets)} geheime Ausgaenge (genau einer verlangt)")
        for x in secrets:
            if x[0].type != "normal":
                fail(f"{x[2]}: W2 geheimer Ausgang liegt in einem {x[0].type}-Level")
        ideas = Counter(" ".join(m.ideas[i].lower().split())
                        for m in wm for i in range(len(m.ideas)) if m.ideas[i])
        for idea, n in ideas.items():
            if n > 1:
                fail(f"Welt {w}: W3 Ideenzeile {n}-mal: {idea}")
        slack0 = [x[2] for x in wr if x[4]["slack"] == 0]
        if wr and len(slack0) > MAX_SLACK0 * len(wr):
            fail(f"Welt {w}: W4 slack 0 in {len(slack0)} von {len(wr)} Raeumen "
                 f"(erlaubt {int(MAX_SLACK0 * len(wr))}): {slack0}")
        sets = Counter(rooms_lib.technique_set(x[3], x[4]) for x in wr)
        for s, n in sets.items():
            if n > MAX_SET_USES:
                users = [x[2] for x in wr if rooms_lib.technique_set(x[3], x[4]) == s]
                fail(f"Welt {w}: W5 Mechanik-Set {sorted(s) or ['kern']} {n}-mal: {users}")
        # W6: Kurve ueber die Level 1..12 (Bonus zaehlt nicht mit)
        level_score = {}
        for m in wm:
            if m.type == "bonus":
                continue
            sc = [x[4]["score"] for x in wr if x[0].id == m.id]
            if sc:
                level_score[m.number] = sum(sc) / len(sc)
        if level_score:
            world_means[w] = sum(level_score.values()) / len(level_score)
        thirds = []
        for lo, hi in ((1, 4), (5, 8), (9, 12)):
            vals = [v for n, v in level_score.items() if lo <= n <= hi]
            thirds.append(sum(vals) / len(vals) if vals else None)
        have = [t for t in thirds if t is not None]
        if any(b < a for a, b in zip(have, have[1:])):
            fail(f"Welt {w}: W6 Schwierigkeit faellt: Drittel-Mittel "
                 + ", ".join(f"{t:.1f}" for t in have))

    # G1: Duplikate ueber alle Raeume
    grids = [(x[2], rooms_lib.grid_of(x[3])) for x in rooms]
    for i, (ida, ga) in enumerate(grids):
        for idb, gb in grids[:i]:
            diff = rooms_lib.difference(ga, gb)
            if diff < DUP_THRESHOLD:
                fail(f"G1 Duplikat: {ida} und {idb} unterscheiden sich in {diff:.0%} der Zellen")
    # S1/S2: Silhouetten
    masks = [(x[2], x[0].world, rooms_lib.grid_of(x[3])) for x in rooms]
    for i, (ida, wa, ga) in enumerate(masks):
        for j in range(i):
            idb, wb, gb = masks[j]
            if wa != wb:
                continue
            dist = rooms_lib.silhouette_distance(ga, gb)
            if j == i - 1 and dist < CONSECUTIVE_SILHOUETTE:
                fail(f"S1 {idb} und {ida} folgen aufeinander und haben fast dieselbe "
                     f"Silhouette ({dist:.0%}, verlangt {CONSECUTIVE_SILHOUETTE:.0%})")
            elif dist < WORLD_SILHOUETTE:
                fail(f"S2 {idb} und {ida} haben dieselbe Form ({dist:.0%}, "
                     f"verlangt {WORLD_SILHOUETTE:.0%})")
    # T3: Grundlagen und Mechaniken haben eine Erklaerkarte, wo sie zuerst vorkommen
    noted: set[str] = set()
    for (m, i, rid, text, r) in rooms:
        head = rooms_lib.header_of(text)
        here = {n.strip() for n in head.get("note", "").split(",") if n.strip()}
        for mech in sorted(set(rooms_lib.mechanics_of(text)) - {"geheim"}):
            card = NOTE_OF_MECHANIC.get(mech)
            if card and card not in noted and card not in here:
                fail(f"{rid}: T3 fuehrt '{mech}' ein, hat aber keine Erklaerkarte '{card}'")
        if r.get("has_drop") and "tropfen" not in noted and "tropfen" not in here:
            fail(f"{rid}: T3 erster Tropfen des Spiels ohne Erklaerkarte 'tropfen'")
        noted |= here
        for mech in rooms_lib.mechanics_of(text):
            if NOTE_OF_MECHANIC.get(mech):
                noted.add(NOTE_OF_MECHANIC[mech])
    if not partial or 1 in worlds:
        early = set()
        for (m, i, rid, text, r) in rooms:
            if m.world == 1 and m.number <= 3:
                early |= {n.strip() for n in rooms_lib.header_of(text).get("note", "").split(",")}
        for basic in BASICS:
            if basic not in early:
                fail(f"T3 Grundlage '{basic}' hat in Welt 1, Level 1 bis 3 keinen Raum")
    # G2: isolierte Einfuehrung
    seen: set[str] = set()
    for (m, i, rid, text, r) in rooms:
        mechs = set(rooms_lib.mechanics_of(text)) - {"geheim"}
        new = mechs - seen
        # Eine Mechanik, die ohne eine andere nichts tut, darf mit ihr
        # zusammen eingefuehrt werden, wenn die andere schon bekannt ist
        # (die Lampe trocknet nur nasse Tinte). Siehe DECISIONS.md.
        allowed = set()
        for n in new:
            allowed |= G2_REQUIRES.get(n, set()) & seen
        rest = mechs - new - allowed
        if len(new) > 1:
            fail(f"{rid}: G2 fuehrt mehrere Mechaniken zugleich ein: {sorted(new)}")
        elif new and rest:
            fail(f"{rid}: G2 fuehrt {sorted(new)} ein, enthaelt aber auch {sorted(rest)}")
        seen |= mechs
    # G3: Welten
    if not partial:
        ws = sorted(world_means)
        for a, b in zip(ws, ws[1:]):
            if world_means[b] < world_means[a] + WORLD_STEP:
                fail(f"G3 Welt {b} (Mittel {world_means[b]:.1f}) liegt nicht deutlich ueber "
                     f"Welt {a} ({world_means[a]:.1f})")

    if report:
        print(f"{'Raum':<12} {'par':>3} {'ink':>3} {'Lae':>3} {'min':>3} {'sl':>2} {'sc':>3} "
              f"{'Tropfen':<10} Mechanik-Set | Idee")
        for (m, i, rid, text, r) in rooms:
            if r["error"] or not r["solvable"]:
                print(f"{rid:<12} -- nicht loesbar --")
                continue
            drop = ""
            if r["has_drop"]:
                drop = f"*p{r['drop_par']}/L{r['drop_len']}"
            if r["has_secret"]:
                drop += f" Xp{r['secret_par']}"
            tset = ",".join(sorted(rooms_lib.technique_set(text, r))) or "kern"
            print(f"{rid:<12} {r['par_solver']:>3} {r['ink']:>3} {r['shortest']:>3} "
                  f"{r['min_solutions']:>3} {r['slack']:>2} {r['score']:>3} {drop:<10} "
                  f"{tset} | {m.ideas[i]}")
        for w in sorted(world_means):
            print(f"Welt {w}: Mittel {world_means[w]:.1f}")

    for p in problems:
        print("FAIL", p)
    print(f"{len(manifests)} Level, {len(rooms)} Raeume, {len(problems)} Fehler"
          + (" (PARTIAL: Vollstaendigkeit nicht geprueft)" if partial else ""))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
