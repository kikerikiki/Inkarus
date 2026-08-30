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
