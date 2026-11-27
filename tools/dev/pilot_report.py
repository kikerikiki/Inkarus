"""Schreibt den Anhang zum Pilot-Bericht (Runde 6, Phase 3): pro Raum Raster,
Ideenzeile, Irrweg, Gedanke, Strafe, Kennzahlen und Loesung.
Quelle: tools/solver/challenge.json (vorher check_challenge.py laufen lassen)
und die Manifeste. Aufruf: python tools/dev/pilot_report.py w01_05 w02_06 w03_08"""
import json, os, statistics, sys
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, os.path.join(ROOT, "tools", "solver"))
import levels
rows = {r["id"]: r for r in json.load(open(os.path.join(ROOT, "tools", "solver", "challenge.json"), encoding="utf-8"))["rooms"]}
out = ["# Runde 6, Phase 3: Anhang, die neun Pilot-Räume", "",
       "Zahlen aus `tools/solver/challenge.json`. Lösung: `R`/`L` Schritt, `Tx,y` Wurf auf die Zelle,",
       "`Sx,y` Zurückholen. Zellen zählen ab 0, links oben.", ""]
for lid in sys.argv[1:]:
    m = levels.parse_manifest(os.path.join(ROOT, "game", "levels", lid + ".level"))
    rs = [rows[i] for i in m.room_ids]
    out += [f"## {lid} „{m.name}“", "",
            f"Zustände {' / '.join(str(r['states']) for r in rs)} (Median {statistics.median(r['states'] for r in rs)}), "
            f"Sackgassen-Anteil Median {statistics.median(r['dead_ends'] for r in rs):.2f}.", ""]
    for i, rid in enumerate(m.room_ids):
        r, t = rows[rid], m.thoughts.get(rid, {})
        grid = [l for l in open(os.path.join(ROOT, "game", "levels", "rooms", rid + ".txt"), encoding="utf-8").read().splitlines() if not l.startswith("# ")]
        trap_line = [l[2:] for l in open(os.path.join(ROOT, "game", "levels", "rooms", rid + ".txt"), encoding="utf-8").read().splitlines() if l.startswith("# trap:")][0]
        out += [f"### {rid}", "", "```"] + grid + ["```", "",
                f"- **Idee:** {m.ideas[i]}",
                f"- **Irrweg:** {t.get('irrweg', '-')}",
                f"- **Gedanke:** {t.get('gedanke', '-')}",
                f"- **Strafe:** {t.get('strafe', '-')}",
                f"- **Kennzahlen:** {r['size']}, par {r['par']}, ink {r['ink']}, Länge {r['length']}, "
                f"Minimallösungen {r['min_solutions']}, Zustände {r['states']}, tödliche Schritte {r['deadly_steps']}, "
                f"route_danger {r['route_danger']}, Sackgassen {r['dead_ends']:.2f}, verlorene Tinte {r['lost_ink_actions']}, "
                f"Falle (`{trap_line}`): {r['trap_kind']}, "
                f"Mechaniken: {', '.join(r['mechanics'])}",
                f"- **Lösung:** `{r['solution']}`", ""]
open(os.path.join(ROOT, "docs", "reports", "R6_phase3_raeume.md"), "w", encoding="utf-8", newline="\n").write("\n".join(out))
for lid in sys.argv[1:]:
    rs = [r for r in rows.values() if r["id"].startswith(lid)]
    print(lid, [(r["states"], r["deadly_steps"], r["route_danger"], r["trap_kind"], r["lost_ink_actions"], r["dead_ends"], r["par"], r["length"]) for r in rs])
