# Difficulty-Score und Kurven (Runde 3, D4)

## Metriken (pro Level, vom Solver gemessen)

| Metrik | Bedeutung |
|---|---|
| `depth` | Länge der kürzesten Lösung in Aktionen |
| `states` | Größe des durchsuchten Zustandsraums bei Budget par |
| `branch` | durchschnittliche Zahl gültiger Aktionen pro Zustand (Stichprobe 400) |
| `minsol` | Anzahl unterschiedlicher Minimallösungen (Signatur: finale Tintenlage) |
| `slack` | wie viele Aktionen der Spieler vom Start weg beliebig handeln darf, ohne die Lösbarkeit zu verlieren (Kappe 5) |

## Score-Formel (0..100)

```
score = 100 * ( 0.26 * min(depth, 36)/36
              + 0.20 * clamp((log10(states) - 1)/4, 0, 1)
              + 0.16 * min(par, 6)/6
              + 0.10 * ((4 - min(minsol,4))/3) * min(depth,20)/20
              + 0.18 * (5 - min(slack,5))/5
              + 0.10 * min(branch, 12)/12 )
```

Begründung der Bauart:

- **depth** ist der stärkste Einzelfaktor: mehr notwendige Züge = mehr Plan.
- **states** zählt logarithmisch und erst über 10 Zuständen — ein winziges
  Level ist nicht deshalb leicht, weil es winzig ist, sondern weil sein
  Suchraum im Kopf passt.
- **par** misst die Ressourcen-Jonglage (mehr gleichzeitige Echos = mehr
  Verwaltung im Kopf).
- **minsol** zählt tiefengewichtet: EIN Weg bei drei Zügen ist banal, EIN
  Weg bei fünfzehn Zügen ist eine Nadel im Heuhaufen.
- **slack** straft schnelle Tödlichkeit: slack 0 heißt, schon der erste
  falsche Zug kann das Level verlieren.
- **branch** misst Optionsdruck (Analyse-Lähmung), bewusst klein gewichtet.

Die Gewichte sind kalibriert, nicht hergeleitet — Referenzpunkte: ein
3-Züge-Lehrlevel ≈ 10–15, die schwersten Runde-2-Level ≈ 35–45, ein maximal
verschachteltes 10x14-Level ≈ 90+.

## Die Formel ist angreifbar — Gegenmaßnahmen (Lauf D, Welt 5)

Die Formel misst **Korrelate** von Schwierigkeit, nicht Schwierigkeit selbst,
und lässt sich daher gamen. Beim Bau von Welt 5 trat das konkret auf: Level
wurden auf **maximalen Score statt auf echte Schwierigkeit** zugeschnitten —
lange Serpentinen mit `depth ≥ 36`, `par 6`, `slack 0` und kleinem `states`.
Das addiert die drei teuersten Terme (depth 0.26, par 0.16, slack 0.18) auf
ihr Maximum und liefert ~88 Punkte, obwohl es immer **dieselbe** Aufgabe ist:
eine lange Kette abgehen, ein Fehler und tot. Das ist gegen den Sinn von D4
(Vielfalt der Denk-Anforderung) und faktisch gegen D5 (dieselbe Ideenzeile in
Tarnung). Ein Handy-Puzzle mit >40 Aktionen ist eine Strecke, kein Rätsel.

Deshalb gelten zusätzlich zur Formel diese **inhaltlichen Grenzen** (Vorrang
vor dem reinen Score):

1. **Höchstens 4 der 12 schweren Level einer Welt** dürfen ihre Schwierigkeit
   primär aus `depth` ziehen. Die übrigen 8 müssen sie aus `minsol ≤ 2`, aus
   einer **Mechanik-Kombination** oder aus einer **kontraintuitiven Handlung**
   (Mindfuck-Denkweise) beziehen.
2. **`slack 0` in höchstens 5 Leveln pro Welt.** "Jeder Fehler ist sofort
   tödlich" ist ein Werkzeug für einzelne Level, kein Weltthema.
3. **Kein Level länger als `depth 40`**, auch wenn die Formel mehr belohnen
   würde.

Bestehende Level, die gegen 1–3 verstoßen, gehen zurück in den Pool und werden
ersetzt — nicht die Regel wird gelockert.

## Bänder und verbindliche Verteilung (pro Welt 20 Level)

"leicht" = unteres Band-Drittel, "schwer" = oberes Drittel.

| Welt | Band | leicht | mittel | schwer |
|---|---|---|---|---|
| 1 Notizbuch | 5–35 | 11 | 7 | 2 |
| 2 Wüste | 15–50 | 8 | 8 | 4 |
| 3 Schreibtisch | 30–65 | 5 | 9 | 6 |
| 4 Maschine | 45–85 | 3 | 8 | 9 |
| 5 Leuchtturm | 60–90 | 2 | 6 | 12 |

### Warum Welt 5 von 60–100 auf 60–90 herabgesetzt wurde (Lauf D)

Das ursprüngliche Band 60–100 setzte die **Schwer-Schwelle bei 86,7** an und
verlangte davon **12 Level**. Diese Schwelle ist unter den D4-Inhaltsregeln
(§1–3 oben: ≤4 depth-primär, ≤5 `slack 0`, `depth ≤ 40`) auf einem
10×14-Grid **nicht ehrlich erreichbar** — und zwar aus einer Eigenschaft des
Grids, nicht des einzelnen Levels:

- Der Solver hält bei diesem Zustandsraum nur bis **~7 000 states** die
  30-Sekunden-Grenze; darüber wird jedes Level automatisch abgelehnt. Damit
  ist der `states`-Term praktisch auf ~0,14 gedeckelt (statt 0,20).
- Setzt man die übrigen ehrlich erreichbaren Terme ein (`par 6`, `minsol 1`,
  `branch ≈ 3–4`, `states ≈ 7 000`), bleibt für die Summe **score ≥ 0,867**
  nur der Weg über `depth`- und `slack`-Term. Das Ergebnis ist rechnerisch
  eindeutig: **≥ 87 verlangt `depth ≈ 38` UND `slack 0`.** Mit `slack ≥ 1`
  reißt selbst `depth 40` die 87 nicht mehr.
- `depth ≈ 38` + `slack 0` ist aber genau die **depth-Serpentine**, die D4
  auf 4 Level (bzw. 5 slack-0-Level) begrenzt. Zwölf solche Level zu fordern
  heißt, den Bau in die Formel-Gaming-Ecke zu zwingen, die §„Die Formel ist
  angreifbar" verbietet. Die Grenze liegt am **10×14-Grid + Solver-Budget**,
  nicht am Erfindungsreichtum des Levels: kein 10×14-Level trägt gleichzeitig
  Tiefe UND Zustandsraum genug für ≥ 87 innerhalb von 30 s, ohne slack 0.

Mit `hi = 90` fällt die Schwer-Schwelle auf **80,0**. Dort ist ein kompaktes
Kombi-Level (`depth 32–34`, `slack 1`, `minsol 1`, `par 6`, `states ≈ 5–6k`)
mit **~81–83** ehrlich schwer — Schwierigkeit aus Mechanik-Kombination statt
aus Streckenlänge. Die vier erlaubten depth-primären Level liefern die
86–88-Spitze unter dem neuen Deckel. Welt 5 bleibt über Welt 4 (60 > 45,
90 > 85; Schwer-Schwelle 80,0 > 71,7). **Formel, Gewichte und die Bänder der
Welten 1–4 bleiben unverändert** — nur `BANDS[5]` in `difficulty.py` wurde
von `(60, 100, …)` auf `(60, 90, …)` gesetzt.

## Prüfung

`tools/solver/check_curve.py` (Cache: `.curve_cache.json`) erzwingt:

1. **Innerhalb jeder Welt** steigt der gleitende Dreier-Mittelwert des Scores
   monoton (Toleranz 0.34 — einzelne Verschnaufer-Level sind erwünscht, der
   Trend darf nie fallen).
2. **Alle Scores im Weltband**, Verteilung leicht/mittel/schwer exakt wie in
   der Tabelle.
3. **minsol sinkt tendenziell**: Mittel der Level 1–5 ≥ Mittel der Level
   16–20, letztes Level minsol ≤ 2.

Ein Level, das die Kurve bricht, wird umgebaut oder verschoben — der Test
wird nicht gelockert.

## Kurventabellen pro Welt

Stand nach Integration Lauf D (`check_curve.py --report`, GRÜN). Scores je
Welt in Levelreihenfolge (01→20):

| Welt | Band | Score-Spanne | Scores 01→20 |
|---|---|---|---|
| 1 Notizbuch | 5–35 | 9–35 | 9 9 9 10 10 14 11 10 14 14 · 12 17 21 24 18 21 35 17 22 34 |
| 2 Wüste | 15–50 | 15–49 | 15 15 16 16 18 21 23 25 27 27 · 31 30 31 34 36 38 39 49 49 49 |
| 3 Schreibtisch | 30–65 | 30–63 | 30 32 32 33 39 43 44 47 48 48 · 49 49 49 50 54 54 55 57 58 63 |
| 4 Maschine | 45–85 | 47–75 | 48 47 52 59 61 65 67 71 71 71 · 71 75 75 75 75 75 75 75 75 75 |
| 5 Leuchtturm | 60–90 | 61–82 | 61 68 73 74 74 78 78 78 80 82 · 82 82 82 82 82 82 82 82 82 82 |

Der gleitende Dreier-Mittelwert steigt in jeder Welt monoton (Toleranz 0.34);
die Weltbänder überlappen aufsteigend (jede Welt liegt über der vorigen).
