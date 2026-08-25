# Level-Dateiformat

Eine `.txt` pro Level unter `game/levels/`. Header-Zeilen beginnen mit `#` und
sind `key: value`. Danach kommt das Grid, ein Zeichen pro Zelle, maximal
10 breit und 14 hoch (Portrait). Alle Grid-Zeilen müssen gleich lang sein.

## Header-Keys

| Key | Pflicht | Bedeutung |
|---|---|---|
| `name` | ja | Anzeigename des Levels |
| `par` | ja | Minimale Echo-Anzahl laut Solver (Peak gleichzeitig verbraucht) |
| `ink` | ja | Budget: maximale gleichzeitig verbrauchte Echos. par oder par+1 |
| `radius` | nein | Wurf-/Saugreichweite in Manhattan-Zellen (Default 3) |
| `mechanics` | nein | Komma-Liste, rein dokumentarisch (z. B. `gap, plate`) |

## Zellzeichen

| Zeichen | Bedeutung |
|---|---|
| `.` | leer |
| `#` | Wand / Papierkante (fest) |
| `S` | Spawnpunkt Player (genau einer) |
| `E` | Ausgang (genau einer; gewonnen, wenn der Player dort zur Ruhe kommt) |
| `o` | Platzierungspunkt. Sobald mindestens ein `o` im Level ist, sind nur noch `o`-Zellen (und Pfützen) gültige Wurfziele |
| `x` | tödliche Zelle (Radiergummi/Loch). Nicht begehbar, hineinfallen tötet, blockt Echos |
| `P` | Druckplatte Gruppe 1 (`Q` = Gruppe 2). Gedrückt, solange Player oder Statue auf der Zelle steht. Kein direktes Wurfziel — Echos landen dort durch Fallen |
| `D` | Tür Gruppe 1 (`F` = Gruppe 2). Fest, solange keine Platte der Gruppe gedrückt ist. Über einer Tür gehört ein `#` (Türrahmen), sonst kann man über sie drübersteigen |
| `~` | Pfütze/Wasser. Für den Player tödlich (hineinfallen). Ein hineingeworfenes oder hineinfallendes Echo füllt sie dauerhaft: die Zelle wird fester Boden, das Budget bleibt verbraucht (Opfer) |

## Regeln in Kurzform

- Bewegung zellweise links/rechts, Stufen von genau 1 Zelle, Fallen beliebig
  tief ohne Schaden. Kein Sprung über Lücken — dafür gibt es Echos.
- Wurfziel: leere Zelle, Manhattan-Distanz ≤ radius, Sichtlinie frei; das Echo
  fällt vom Ziel senkrecht und wird sofort tragfähig.
- Zurücksaugen: Statue in Reichweite + Sichtlinie antippen, Budget kommt zurück.
- Verbindlich implementiert in `game/scripts/puzzle/puzzle_rules.gd`, gespiegelt
  in `tools/solver/solver.py`. Bei Regeländerungen beide anpassen.
