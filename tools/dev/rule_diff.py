"""Vergleicht die Kennzahlen aller Raeume vor und nach einer Regelaenderung
(Runde 6, Phase 1). Listet jeden Raum, bei dem sich par, Laenge, Zahl der
Minimalloesungen, Tropfen oder geheimer Ausgang geaendert haben.

Aufruf: python tools/dev/rule_diff.py <alter_cache.json> [--md]
Der alte Cache ist eine Kopie von tools/solver/.rooms_cache.json vor der
Aenderung; der neue wird aus den aktuellen Raeumen gelesen (check_rooms muss
gelaufen sein)."""
import json, os, sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "solver"))
import levels  # noqa: E402
import rooms_lib  # noqa: E402

FIELDS = [("solvable", "loesbar"), ("par_solver", "par"), ("shortest", "Laenge"),
          ("min_solutions", "Minimalloesungen"), ("drop_reachable", "Tropfen erreichbar"),
          ("drop_extra", "Tropfen verdient"), ("drop_why", "Tropfen-Grund"),
          ("drop_par", "Tropfen-par"), ("drop_len", "Tropfen-Laenge"),
          ("secret_reachable", "Geheim erreichbar"), ("secret_par", "Geheim-par"),
          ("secret_len", "Geheim-Laenge")]
SOFT = [("states", "Zustaende"), ("dead_ends", "Sackgassen"), ("score", "Score")]

old = {r["id"]: r for r in json.load(open(sys.argv[1], encoding="utf-8"))["rooms"].values()}
new = {r["id"]: r for r in json.load(open(rooms_lib.CACHE_PATH, encoding="utf-8"))["rooms"].values()}
ids = sorted(i for i in new if i.startswith("w0"))
changed, soft = [], 0
for i in ids:
    o, n = old.get(i), new[i]
    if o is None:
        changed.append((i, ["neu"]))
        continue
    diffs = [f"{label} {o.get(k)} -> {n.get(k)}" for k, label in FIELDS if o.get(k) != n.get(k)]
    if diffs:
        changed.append((i, diffs))
    elif any(o.get(k) != n.get(k) for k, _ in SOFT):
        soft += 1
print(f"{len(ids)} Raeume verglichen, {len(changed)} mit geaenderter Loesung, "
      f"{soft} weitere nur mit anderen Zustandszahlen")
for i, diffs in changed:
    print(("- `%s`: " if "--md" in sys.argv else "%s: ") % i + "; ".join(diffs))
for k, label in SOFT:
    a = sorted(old[i].get(k) or 0 for i in ids if i in old)
    b = sorted(new[i].get(k) or 0 for i in ids)
    if a and b:
        print(f"Median {label}: {a[len(a)//2]} -> {b[len(b)//2]}")
