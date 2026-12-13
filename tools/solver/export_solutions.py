#!/usr/bin/env python3
"""Exportiert fuer jeden Raum des Spiels (und die Testraeume) die
Solver-Loesungen nach tools/dev/solutions.json — Futter fuer
tools/dev/replay_all.gd und tools/dev/playthrough_all.gd, die sie durch die
ECHTEN Spielregeln bzw. ueber echte Touch-Ereignisse nachspielen.

Pro Raum: {"par", "actions"} — kuerzeste Loesung bei Budget par.
Mit Tropfen zusaetzlich {"drop_par", "drop_actions"}, mit geheimem Ausgang
{"secret_par", "secret_actions"}.

Aufruf: python tools/solver/export_solutions.py
Schreibt beide Dateien: solutions.json (das Spiel) und solutions_parked.json
(die geparkten Welten unter game/levels/_parked, fuer tools/dev/parked_replay.gd).
"""

from __future__ import annotations

import glob
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import levels  # noqa: E402
import rooms_lib  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "tools", "dev", "solutions.json")


OUT_PARKED = os.path.join(ROOT, "tools", "dev", "solutions_parked.json")


def export(manifests: list, extra_paths: list, out_path: str, by_folder: bool = False) -> int:
    paths = []
    for m in manifests:
        if m.error:
            print(f"{m.id}: Manifest-Fehler {m.error}")
            return 1
        paths += m.room_paths()
    paths += extra_paths
    out = {}
    bad = 0
    for path in paths:
        r = rooms_lib.room_metrics(path)
        if r["error"] or not r["solvable"]:
            # Der Raum fehlt im Export (replay_all meldet ihn), der Rest steht.
            # In einer Welt im Bau ist das ein Hinweis, sonst ein Fehler.
            building = r["id"][:1] == "w" and r["id"][1:3].isdigit() \
                and int(r["id"][1:3]) in levels.WORLDS_IN_PROGRESS
            print(f"{'HINWEIS' if building else 'FEHLER'} {r['id']}: nicht loesbar, nicht exportiert "
                  f"({r['error'] or 'unloesbar'})")
            bad += 0 if building else 1
            continue
        entry = {"par": r["par_solver"], "actions": r["actions"]}
        if r["drop_actions"] is not None:
            entry["drop_par"] = r["drop_par"]
            entry["drop_actions"] = r["drop_actions"]
        if r["secret_actions"] is not None:
            entry["secret_par"] = r["secret_par"]
            entry["secret_actions"] = r["secret_actions"]
        # Lauf T4: Geparkte Welten koennen dieselbe Raum-ID tragen (origami_t3 und
        # schreibtisch, beide Welt 3). Dort gilt der Schluessel "<Parkordner>/<id>".
        key = r["id"]
        if by_folder:
            key = os.path.basename(os.path.dirname(os.path.dirname(os.path.abspath(path)))) + "/" + key
        out[key] = entry
    rooms_lib.save_cache()
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(out, f)
    print(f"{len(out)} Raeume -> {out_path}")
    return 1 if bad else 0


def main() -> int:
    tests = sorted(glob.glob(os.path.join(levels.ROOMS, "test_rooms_*.txt")))
    # Lauf R1: beide immer schreiben, auch wenn ein aktiver Raum unloesbar ist.
    codes = [export(levels.all_manifests(), tests, OUT),
             export(levels.parked_manifests(), [], OUT_PARKED, by_folder=True)]
    return max(codes)


if __name__ == "__main__":
    sys.exit(main())
