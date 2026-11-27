#!/usr/bin/env python3
"""Qualitaetsregeln fuer Raeume, Level und Welten (Runde 4, F2 bis F5).

Diese Regeln sind Tests, keine Empfehlungen. Gruen heisst nur: kein Raum
verstoesst gegen sie. Ob ein Raum GUT ist, sagt dieser Test nicht.

Pro Raum
  R1  parst, loesbar, par im Header == Solver, ink in {par, par+1}
  R2  Minimalloesung 4 bis 16 Aktionen (seit Runde 6, Phase 3)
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
  W4  slack 0 in hoechstens 20 % der Raeume (seit Runde 6, Phase 3 nur
      WARNUNG: Die Zielwerte der Regie verlangen ink == par)
  W5  kein Mechanik-Set oefter als 4-mal (rooms_lib.technique_set)
  W6  Schwierigkeit steigt sanft: Mittel der Level 1-4 <= 5-8 <= 9-12
      (wie A1, A2, A5 und die Score-Vergleiche in A3 bis Ende Runde 6,
      Phase 4 nur WARNUNG)
Ueber alles
  G1  keine Duplikate: zwei Raeume mit weniger als 15 % abweichenden Zellen
      (auch gespiegelt) sind eines zu viel
  G2  jede Mechanik wird isoliert eingefuehrt: der erste Raum, in dem sie
      vorkommt, enthaelt keine andere Mechanik
  G3  (entfallen mit Runde 5)
Tutorial und Form (Nachtrag Runde 4)
  T1  Erklaerkarten existieren in game/data/notes.json, hoechstens 10 Woerter
  T2  (Runde 6) Im Einfuehrungsraum einer Gefahr ist der Tod angesagt und
      echt: Der Raum traegt die Karte der Gefahr, und man KANN dort an ihr
      sterben (danach kommt die Karte wieder). Die alte Regel "keine
      Sackgasse im Einfuehrungsraum" ist entfallen.
  I1  (Runde 6, Phase 4) Ein vom Irrweg her gebautes Level nennt fuer JEDEN
      Raum im Manifest irrweg, gedanke, strafe und art; art ist eine aus ARTEN
  I2  innerhalb eines Levels kommt keine Irrweg-Art zweimal vor (nie derselbe
      Reflex zweimal)
  I3  keine Irrweg-Art oefter als 8-mal pro Welt
  I4  jedes Level ausser Welt 1, Level 1 bis 3 ist vom Irrweg her gebaut
      (bis zum Ende von Phase 4 nur WARNUNG)
  D1  jede toedliche Mechanik in einem Raum hat eine eigene Todes-Animation
      (level_animator.gd, DEATH_OWN); Sperrzone, Tintenfresser und
      Lichtfalle haben keine und duerfen deshalb in keinem Raum stehen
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
# Karten, die eine Gefahr einfuehren: In ihrem Raum muss man sterben koennen.
HAZARD_NOTES = {"pfuetze", "radierer", "spikes", "presse", "fresser",
                "sperrzone", "letztes"}
# Todesart je Zellzeichen (puzzle_rules.gd, cause_at). Fuer D1.
CAUSE_OF_CHAR = {"~": "puddle", "x": "eraser", "^": "spikes", "z": "press",
                 "f": "zone", "k": "eater", "L": "light", "V": "dissolve"}


def death_own() -> set:
    """Todesarten mit eigener Animation, direkt aus dem Animator gelesen."""
    import re
    src = open(os.path.join(levels.ROOT, "game", "scripts", "puzzle",
                            "level_animator.gd"), encoding="utf-8").read()
    m = re.search(r"const DEATH_OWN := \[([^\]]*)\]", src)
    return set(re.findall(r'"(\w+)"', m.group(1))) if m else set()


def can_die(text: str, rid: str) -> bool:
    """Gibt es im Raum einen erreichbaren toedlichen Zug? (alle Aktionen,
    auch Wuerfe ueber das Budget)"""
    import solver
    d = solver.parse(text, rid)
    start = solver.start_state(d)
    seen = {solver.key_of(start)}
    todo = [start]
    while todo and len(seen) < 20000:
        state = todo.pop()
        for _a, nxt in solver.all_actions(d, state):
            if nxt[10]:
                return True
            k = solver.key_of(nxt)
            if k not in seen:
                seen.add(k)
                todo.append(nxt)
    return False
# Mechaniken, die nur zusammen mit einer anderen etwas tun.
G2_REQUIRES = {"lampe": {"nass"}}
# Irrweg-Arten (Runde 6, Phase 4, Regel A). Neue Arten hier eintragen.
ARTEN = {
    "reihenfolge": "Zwei Dinge sind zu tun, und nur eine Reihenfolge geht",
    "nicht_zurueckholen": "Etwas nicht zurueckholen duerfen, obwohl man es gewohnt ist",
    "opfern": "Etwas absichtlich opfern",
    "gefahr_als_werkzeug": "Die Gefahr ist das Werkzeug",
    "knappheit": "Die Tinte reicht genau, wenn man sie richtig einteilt",
    "stoeren": "Zwei Mechaniken stoeren sich",
    "umdeutung": "Eine Mechanik gegen ihren gelernten Zweck",
    "sicherer_weg_falsch": "Der sichere Weg ist der falsche",
    "zeit": "Zu frueh oder zu spaet: ein Zeitzuender",
    "richtung": "Die falsche Seite oder Richtung",
    "stuetze": "Die eigene Stuetze wegnehmen oder behalten",
}
MAX_ART_PER_WORLD = 8
OWN = death_own()


def main() -> int:
    report = "--report" in sys.argv
    partial = "--partial" in sys.argv
    problems: list[str] = []

    def fail(msg: str) -> None:
        problems.append(msg)

    # Kurvenregeln (W6, A1, A2, A5 und die Score-Vergleiche in A3) sind bis
    # zum Ende von Runde 6, Phase 4 nur Warnungen: Sie werden dort mit den
    # neuen Zielwerten neu gefasst (Regie zu Phase 1).
    warnings: list[str] = []

    def warn(msg: str) -> None:
        warnings.append(msg)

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
            # T2 (Runde 6): Wo eine Gefahr eingefuehrt wird, ist der Tod
            # echt. Die Karte sagt ihn an; nach dem ersten Tod kommt sie
            # wieder (puzzle_level.gd, on_death).
            hazard = sorted(set(note_ids) & HAZARD_NOTES)
            if hazard and not can_die(text, rid):
                fail(f"{rid}: T2 fuehrt {hazard} ein, aber man kann hier nicht sterben")
            # D1: keine toedliche Mechanik ohne eigene Todes-Animation
            grid = "".join(ln for ln in text.splitlines() if not ln.startswith("#"))
            for ch, cause in CAUSE_OF_CHAR.items():
                if ch in grid and cause not in OWN:
                    fail(f"{rid}: D1 '{ch}' toetet mit '{cause}', dafuer gibt es keine eigene Todes-Animation")
            longest = 16  # Runde 6: Zielwerte bis 16 Aktionen (vorher 12, Abschluss 16)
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
            warn(f"Welt {w}: W4 slack 0 in {len(slack0)} von {len(wr)} Raeumen "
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
            warn(f"Welt {w}: W6 Schwierigkeit faellt: Drittel-Mittel "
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
    # G3 (Weltmittel + 4) ist mit Runde 5 entfallen: Qualitaet schlaegt Kurve.
    # An seiner Stelle (Runde 5, Teil C und D):
    #   A1  jedes Abschlusslevel ist das schwerste Level seiner Welt
    #   A2  das Abschlusslevel von Welt 3 ist das schwerste Level des Spiels
    #   A3  Finale: kein Raum leichter als der mittlere Raum von Welt 3, Raum 5
    #       der schwerste, hoechstens 2 Raeume mit slack 0, Tropfen in Raum 4,
    #       jede Mechanik der Welt kommt vor
    #   A4  Finale Raum 5: ohne ein im Lampenlicht getrocknetes, zurueck-
    #       gelassenes Echo gibt es keine Loesung
    #   A5  jedes Bonuslevel ist schwerer als jedes normale Level seiner Welt
    #       und leichter als das Abschlusslevel
    if not partial:
        import statistics
        means = {}      # level id -> Mittel
        kind = {}
        by_level = {}
        for (m, i, rid, text, r) in rooms:
            if r["error"] or not r["solvable"]:
                continue
            by_level.setdefault(m.id, []).append((i, rid, text, r))
            kind[m.id] = (m.world, m.type)
        for lid, rs in by_level.items():
            means[lid] = sum(x[3]["score"] for x in rs) / len(rs)
        for w in sorted({k[0] for k in kind.values()}):
            ids = [lid for lid in means if kind[lid][0] == w]
            boss = [lid for lid in ids if kind[lid][1] == "boss"]
            bonus = [lid for lid in ids if kind[lid][1] == "bonus"]
            normal = [lid for lid in ids if kind[lid][1] == "normal"]
            if boss:
                b = boss[0]
                for lid in ids:
                    if lid != b and means[lid] >= means[b]:
                        warn(f"A1 {b} (Mittel {means[b]:.1f}) ist nicht das schwerste Level "
                             f"von Welt {w}: {lid} hat {means[lid]:.1f}")
            if bonus and boss:
                bo = bonus[0]
                for lid in normal:
                    if means[lid] >= means[bo]:
                        warn(f"A5 Bonuslevel {bo} (Mittel {means[bo]:.1f}) liegt nicht ueber "
                             f"{lid} ({means[lid]:.1f})")
        last = max({k[0] for k in kind.values()})
        finale = [lid for lid in means if kind[lid] == (last, "boss")]
        if finale:
            f = finale[0]
            for lid in means:
                if lid != f and means[lid] >= means[f]:
                    warn(f"A2 Finale {f} (Mittel {means[f]:.1f}) ist nicht das schwerste Level "
                         f"des Spiels: {lid} hat {means[lid]:.1f}")
            world_scores = [x[4]["score"] for x in rooms
                            if x[0].world == last and not x[4]["error"] and x[4]["solvable"]]
            median = statistics.median(world_scores)
            frs = sorted(by_level[f])
            for (i, rid, text, r) in frs:
                if r["score"] < median:
                    warn(f"A3 {rid} (Score {r['score']}) ist leichter als der mittlere Raum "
                         f"von Welt {last} ({median:.0f})")
            top = max(x[3]["score"] for x in frs)
            if frs[-1][3]["score"] < top:
                warn(f"A3 {frs[-1][1]} ist nicht der schwerste Raum des Finales "
                     f"({frs[-1][3]['score']} gegen {top})")
            if sum(1 for x in frs if x[3]["slack"] == 0) > 2:
                fail(f"A3 {f}: mehr als 2 Raeume mit slack 0")
            if len(frs) >= 4 and not frs[3][3]["has_drop"]:
                fail(f"A3 {f}: der Tropfen liegt nicht in Raum 4")
            seen_mechs = set()
            for (i, rid, text, r) in frs:
                seen_mechs |= set(rooms_lib.mechanics_of(text))
            world_mechs = set()
            for x in rooms:
                if x[0].world == last and x[0].type == "normal" and x[0].number <= 6 and x[1] == 0:
                    world_mechs |= set(rooms_lib.mechanics_of(x[3]))
            missing = sorted(world_mechs - seen_mechs - {"geheim"})
            if missing:
                fail(f"A3 {f}: Mechaniken der Welt fehlen im Finale: {missing}")
            import solver
            path5 = os.path.join(levels.ROOT, "game", "levels", "rooms", frs[-1][1] + ".txt")
            d5 = solver.parse(open(path5, encoding="utf-8").read(), frs[-1][1])

            def lit_cells(state):
                w5 = solver.W(state)
                out = set()
                for lamp in d5.lamps:
                    cur = (lamp[0], lamp[1] + 1)
                    while d5.in_bounds(cur):
                        out.add(cur)
                        if cur in w5.statues or cur in w5.wet or solver.is_solid(d5, w5, cur):
                            break
                        cur = (cur[0], cur[1] + 1)
                return out

            def goal_without(dd, state):
                return solver.goal_main(dd, state) and not (set(state[1]) & lit_cells(state))

            for budget in range(0, frs[-1][3]["ink_max"] + 1):
                length, _d, _n = solver.bfs(d5, budget, collect=False, goal=goal_without)
                if length is not None:
                    fail(f"A4 {frs[-1][1]}: loesbar, ohne dass ein Echo im Licht trocknet und bleibt "
                         f"(Budget {budget}, Laenge {length})")
                    break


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

    # I1 bis I4: Irrweg-Angaben im Manifest
    art_count: dict = {}
    for m in manifests:
        if not m.id.startswith("w0"):
            continue
        if not m.thoughts:
            if not (m.world == 1 and m.number <= 3):
                warn(f"{m.id}: I4 noch nicht vom Irrweg her gebaut (keine Irrweg-Zeilen im Manifest)")
            continue
        seen_art = {}
        for rid in m.room_ids:
            t = m.thoughts.get(rid, {})
            for key in ("irrweg", "gedanke", "strafe", "art"):
                if not t.get(key):
                    fail(f"{rid}: I1 '{key}' fehlt im Manifest")
            art = t.get("art", "")
            if art and art not in ARTEN:
                fail(f"{rid}: I1 unbekannte Irrweg-Art '{art}'")
            if art in seen_art:
                fail(f"{rid}: I2 Irrweg-Art '{art}' kommt im Level schon in {seen_art[art]} vor")
            seen_art[art] = rid
            if art:
                art_count.setdefault((m.world, art), []).append(rid)
    for (w, art), rids in sorted(art_count.items()):
        if len(rids) > MAX_ART_PER_WORLD:
            fail(f"Welt {w}: I3 Irrweg-Art '{art}' {len(rids)}-mal (hoechstens {MAX_ART_PER_WORLD})")

    for p in warnings:
        print("WARN", p)
    for p in problems:
        print("FAIL", p)
    print(f"{len(manifests)} Level, {len(rooms)} Raeume, {len(problems)} Fehler, "
          f"{len(warnings)} Warnungen"
          + (" (PARTIAL: Vollstaendigkeit nicht geprueft)" if partial else ""))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
