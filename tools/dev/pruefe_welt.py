"""Pruefung in einem Durchgang (Skill /pruefe-welt).

  python tools/dev/pruefe_welt.py alle|w01..w05 [--basis REF] [--geaendert w02,w03]

Schritte, Abbruch beim ersten roten:
  1. Paritaet Solver <-> Spiel        (tools/dev/hooks/paritaet.py)
  2. Regelfaelle                      (tools/solver/test_new_rules.py)
  3. verify_all, dazu --parked
  4. solutions.json / challenge.json neu erzeugen
  5. check_rooms                      (Fehler = rot, Warnungen werden gezaehlt)
  6. replay_all und parked_replay in Godot
Danach: Welten, die nicht unter --geaendert stehen, mit dem Stand REF vergleichen
(Loesungen in solutions.json, par/Laenge/Zustaende/Loesung/min/Falle in challenge.json).
Abweichung = rot. Ohne --geaendert werden alle Welten verglichen.

Godot laeuft immer mit eigenem APPDATA (build/t1/appdata), nie mit Kikis Spielstand.
Exit 0 nur bei gruen.
"""
import argparse
import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GODOT = os.environ.get("GODOT", "C:/Users/07080/Godot/current/Godot_v4.6.1-stable_win64.exe")
ENV = dict(os.environ, APPDATA=os.path.join(ROOT, "build", "t1", "appdata"), PYTHONIOENCODING="utf-8")
SOL = "tools/dev/solutions.json"
CHA = "tools/solver/challenge.json"
FIELDS = ("par", "length", "states", "solution", "min_solutions", "trap", "ink")


def run(cmd):
    r = subprocess.run(cmd, cwd=ROOT, env=ENV, capture_output=True, text=True, encoding="utf-8", errors="replace")
    return r.returncode, (r.stdout + r.stderr)


def godot(script, extra=()):
    code, out = run([GODOT, "--headless", *extra, "--path", "game", "--script", f"res://../tools/dev/{script}.gd"])
    subprocess.run(["git", "checkout", "--", "game/default_bus_layout.tres"], cwd=ROOT, capture_output=True)
    return code, out


def last(out, pat=None):
    lines = [l for l in out.strip().splitlines() if l.strip()]
    if pat:
        lines = [l for l in lines if re.search(pat, l)] or lines
    return lines[-1] if lines else "(keine Ausgabe)"


def at(ref, path):
    r = subprocess.run(["git", "show", f"{ref}:{path}"], cwd=ROOT, capture_output=True, text=True, encoding="utf-8")
    return json.loads(r.stdout) if r.returncode == 0 else None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("welt")
    ap.add_argument("--basis", default="HEAD")
    ap.add_argument("--geaendert", default="")
    a = ap.parse_args()
    changed = {w.strip() for w in a.geaendert.split(",") if w.strip()}
    rows, red = [], None

    def step(name, code, out, pat=None, ok=None):
        nonlocal red
        good = (code == 0) if ok is None else ok
        rows.append((name, "gruen" if good else "ROT", last(out, pat)))
        if not good and red is None:
            red = (name, "\n".join(out.strip().splitlines()[-20:]))
        return good

    ok = step("Paritaet", *run([sys.executable, "tools/dev/hooks/paritaet.py"]))
    if ok:
        ok = step("Regelfaelle", *run([sys.executable, "tools/solver/test_new_rules.py"]), pat="Faelle")
    if ok:
        ok = step("verify_all", *run([sys.executable, "tools/solver/verify_all.py"]))
    if ok:
        ok = step("verify_all --parked", *run([sys.executable, "tools/solver/verify_all.py", "--parked"]))
    if ok:
        code, out = run([sys.executable, "tools/solver/export_solutions.py"])
        ok = step("export_solutions", code, out)
    if ok:
        code, out = run([sys.executable, "tools/solver/check_challenge.py", "--summary"])
        ok = step("check_challenge", code, out)
    if ok:
        code, out = run([sys.executable, "tools/solver/check_rooms.py"])
        ok = step("check_rooms", code, out)
    if ok:
        code, out = godot("replay_all")
        ok = step("replay_all", code, out, pat="R.ume gespielt", ok=code == 0 and "SCRIPT ERROR" not in out)
    if ok:
        code, out = godot("parked_replay")
        ok = step("parked_replay", code, out, pat="gespielt|Fehler", ok=code == 0 and "SCRIPT ERROR" not in out)
    if ok:
        sol_old, cha_old = at(a.basis, SOL), at(a.basis, CHA)
        sol_new = json.load(open(os.path.join(ROOT, SOL), encoding="utf-8"))
        cha_new = {r["id"]: r for r in json.load(open(os.path.join(ROOT, CHA), encoding="utf-8"))["rooms"]}
        cha_old = {r["id"]: r for r in (cha_old or {}).get("rooms", [])}
        diffs, counts = [], {}
        for w in ("w01", "w02", "w03", "w04", "w05"):
            if w in changed:
                continue
            ids = sorted({k for k in list(sol_old or {}) + list(sol_new) if k.startswith(w + "_")})
            counts[w] = len(ids)
            for rid in ids:
                if (sol_old or {}).get(rid) != sol_new.get(rid):
                    diffs.append(f"{rid}: Loesung anders")
                o, n = cha_old.get(rid, {}), cha_new.get(rid, {})
                for f in FIELDS:
                    if o.get(f) != n.get(f):
                        diffs.append(f"{rid}: {f} {o.get(f)} -> {n.get(f)}")
        msg = ", ".join(f"{w} {c} Raeume" for w, c in counts.items())
        step(f"unveraendert gegen {a.basis}", 0 if not diffs else 1,
             "\n".join(diffs) + "\n" + (f"gleich: {msg}" if not diffs else f"{len(diffs)} Abweichungen"))
    print("| Schritt | Ergebnis | Zahlen |")
    print("|---|---|---|")
    for n, s, z in rows:
        print(f"| {n} | {s} | {z} |")
    if red:
        print(f"\nROT bei {red[0]}:\n{red[1]}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
