# Schwierigkeit (Runde 4: Räume)

Die Formel ist **Kontrolle, nie Ziel**. Kein Raum wird auf einen Score hin
gebaut. Grüne Metriken sind kein Qualitätsnachweis; sie fangen nur ab, was
sich messen lässt.

## Kennzahlen pro Raum (vom Solver)

| Kennzahl | Bedeutung |
|---|---|
| `par` | kleinster Peak gleichzeitig verbrauchter Echos, mit dem der Raum über `E` lösbar ist |
| `Länge` | Aktionen der kürzesten Lösung bei Budget par |
| `states` | Größe des durchsuchten Zustandsraums bei Budget par |
| `branch` | durchschnittliche Zahl gültiger Aktionen pro Zustand (Stichprobe 400) |
| `minsol` | Zahl unterschiedlicher Minimallösungen (Signatur: Tintenlage am Ende), gedeckelt bei 4 |
| `slack` | wie viele Aktionen der Spieler vom Start weg beliebig handeln darf, ohne den Raum mit seinem `ink` zu verlieren (Kappe 5) |

## Score (0 bis 100)

```
score = 100 * ( 0.30 * min(Länge, 14)/14
              + 0.20 * clamp((log10(states) - 1)/3, 0, 1)
              + 0.20 * min(par, 4)/4
              + 0.10 * ((4 - min(minsol,4))/3) * min(Länge,12)/12
              + 0.10 * (5 - min(slack,5))/5
              + 0.10 * min(branch, 12)/12 )
```

Gegenüber Runde 3 sind die Kappen an kurze Räume angepasst (Länge 14 statt
36, Zustandsraum 10⁴ statt 10⁵, par 4 statt 6) und slack wiegt weniger: Mit
Undo ist ein verlorener Raum einen Tipp entfernt. Implementiert in
`tools/solver/rooms_lib.py::room_score`.

Der Score eines Levels ist das Mittel seiner Räume.

## Regeln (erzwungen von `tools/solver/check_rooms.py`)

Pro Raum: Länge 4 bis 12 (Abschlusslevel bis 16), höchstens 3
Minimallösungen, ohne Echos nicht lösbar (außer Welt 1, Level 1 und 2),
`ink` ist par oder par+1.

Pro Welt:

- **slack 0 in höchstens 20 % der Räume.**
- **Kein Mechanik-Set öfter als 4-mal** (Zellzeichen plus `saugen` und
  `mehrfach`, siehe `DECISIONS.md`).
- **Sanfter Anstieg:** Das Mittel der Level 1 bis 4 liegt nicht über dem der
  Level 5 bis 8, dieses nicht über dem der Level 9 bis 12. Das Bonuslevel
  zählt nicht mit.

Über die Welten gibt es seit Runde 5 keine Regel mehr (Qualität schlägt
Kurve). Stattdessen: Jedes Abschlusslevel ist das schwerste Level seiner Welt,
das von Welt 3 das schwerste des Spiels; Bonuslevel liegen über jedem
normalen Level ihrer Welt und unter dem Abschlusslevel (Regeln A1 bis A5).

Tutorial und Form (Nachtrag):

- **T2:** Ein Raum mit Erklärkarte hat keinen erreichbaren Zustand, aus dem
  der Ausgang nicht mehr erreichbar ist (Ausnahmen `undo`, `saugen`).
- **S1/S2:** Zwei Räume hintereinander unterscheiden sich in mindestens 40 %
  ihrer Silhouette, zwei beliebige einer Welt in mindestens 20 %.

Es gibt keine Bänder und keine Sollverteilung mehr. Sie haben in Runde 3
dazu geführt, dass Level auf Zahlen hin gebaut wurden (Welt 5: zwölfmal
dieselbe Serpentine).

## Stand

`python tools/solver/check_rooms.py --report` druckt die aktuelle Tabelle.
Welt 1 (41 Räume): Scores 13 bis 62, Mittel 35. Drittel-Mittel der Level
1 bis 4, 5 bis 8 und 9 bis 12 steigen. slack 0 haben zwei Räume (w01_03_03 und
w01_10_03), erlaubt wären acht.

Welt 2 (41 Räume): Mittel 41,9. Welt 3 (41 Räume): Mittel 46,2. Der
Abstand von Welt zu Welt ist 6,5 und 4,3 Punkte (verlangt sind 4). Welt 3
lag im ersten Entwurf bei 40,0; was daran geändert wurde und warum das ein
Risiko ist, steht in `DECISIONS.md` unter Schritt 6.
