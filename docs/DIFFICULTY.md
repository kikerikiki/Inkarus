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
| 5 Leuchtturm | 60–100 | 2 | 6 | 12 |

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

Werden nach dem Levelbau von `python tools/solver/check_curve.py --report`
erzeugt und hier eingefügt.
