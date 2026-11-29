"""Anhang zu Runde 6, Phase 4: alle Raeume einer Welt im Format des Pilot-
Anhangs. Quelle: tools/solver/challenge.json und die Manifeste.
Aufruf: python tools/dev/phase4_annex.py   (schreibt eine Datei pro Welt)"""
import json, os, statistics, sys
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, os.path.join(ROOT, "tools", "solver"))
import levels
rows = {r["id"]: r for r in json.load(open(os.path.join(ROOT, "tools", "solver", "challenge.json"), encoding="utf-8"))["rooms"]}
for w in (1, 2, 3):
    out = [f"# Runde 6, Phase 4: Anhang, alle Räume von Welt {w}", "",
           "Zahlen aus `tools/solver/challenge.json` (Zustände ohne Tropfen). Lösung: `R`/`L` Schritt,",
           "`Tx,y` Wurf auf die Zelle, `Sx,y` Zurückholen. Zellen zählen ab 0, links oben.", ""]
    for m in levels.all_manifests():
        if m.world != w:
            continue
        rs = [rows[i] for i in m.room_ids]
        out += [f"## {m.id} „{m.name}“ ({m.type})", "",
                f"Zustände {' / '.join(str(r['states']) for r in rs)} (Median {statistics.median(r['states'] for r in rs)}), "
                f"Sackgassen-Anteil Median {statistics.median(r['dead_ends'] for r in rs):.2f}.", ""]
        for i, rid in enumerate(m.room_ids):
            r, t = rows[rid], m.thoughts.get(rid, {})
            lines = open(os.path.join(ROOT, "game", "levels", "rooms", rid + ".txt"), encoding="utf-8").read().splitlines()
            grid = [l for l in lines if not l.startswith("# ")]
            trap = ([l[2:] for l in lines if l.startswith("# trap:")] or ["kein trap"])[0]
            out += [f"### {rid}" + (" (Lehrraum)" if r.get("teaching") else ""), "", "```"] + grid + ["```", "",
                    f"- **Idee:** {m.ideas[i]}",
                    f"- **Irrweg:** {t.get('irrweg', '-')}",
                    f"- **Gedanke:** {t.get('gedanke', '-')}",
                    f"- **Strafe:** {t.get('strafe', '-')}",
                    f"- **Art:** {t.get('art', '-')}",
                    f"- **Kennzahlen:** {r['size']}, par {r['par']}, ink {r['ink']}, Länge {r['length']}, "
                    f"Minimallösungen {r['min_solutions']}, Zustände {r['states']}, tödliche Schritte {r['deadly_steps']}, "
                    f"route_danger {r['route_danger']}, Sackgassen {r['dead_ends']:.2f}, verlorene Tinte {r['lost_ink_actions']}, "
                    f"Falle (`{trap}`): {r['trap_kind']}, Mechaniken: {', '.join(r['mechanics'])}",
                    f"- **Lösung:** `{r['solution']}`", ""]
    p = os.path.join(ROOT, "docs", "reports", f"R6_phase4_welt{w}_raeume.md")
    open(p, "w", encoding="utf-8", newline="\n").write("\n".join(out))
    print(p, len(out), "Zeilen")
