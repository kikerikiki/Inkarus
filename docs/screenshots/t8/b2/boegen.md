# Bögen: Abtastung der gezeichneten Bahnen (Lauf T8, B2/B3, Runde 2)

Erzeugt von `tools/dev/t8_bogen_scan.gd`: Bahnen und Planung aus dem Spielcode (`ShotArc`), Ereignisse aus `PuzzleRules`. Gemessen wird danach mit `tools/dev/arc_measure.gd`, einer eigenen Rechnung: an 400 Stellen jeder Bahn die Überlappung der **sichtbaren Pixel** (Alpha) der gezeichneten Figur (Inky im jeweiligen Sprungbild, das Geschoss in Flugrichtung gedreht) mit den sichtbaren Pixeln der Gefahr (Schere: die Schere selbst, nicht die rote Schraffur) und die Tiefe in jede Wandzelle. Eine Überlappung unter 1 px gilt als Rasterrauschen der 3-px-Spalten. Räume ohne eine tödliche Zelle (^ x ~ f d k L z) kommen nicht vor.

Korrektur zu Runde 1: Inky wurde dort mit dem Ruhe-Sprite gemessen (23 px zu hoch, weil er auf dem Frosch einsinkt) und der Kasten 54x60 war zu grob. Mit den echten Sprungbildern an der echten Lage gilt: **w03_05_03 und w03_13_03 (Inky) bleiben**, sie waren nie sauber.

Räume mit Gefahr abgetastet: 104. Zustände je Raum höchstens 15000; abgeschnitten: 0 (-).

### Kommt in der Lösung vor (Haupt, Tropfen, geheim)

| Art | Bahnen | vorher Tödliches berührt | davon jetzt sauber (ausgewichen) | nachher noch berührt (bleibt) | Wandverstoß | Falle neu gestreift |
|---|---|---|---|---|---|---|
| Frosch Echo | 10 | 1 | 1 | 0 | 0 | 0 |
| Frosch Inky | 10 | 2 | 0 | 2 | 0 | 0 |
| Rückflug | 96 | 0 | 0 | 0 | 0 | 0 |
| Wurf | 275 | 3 | 3 | 0 | 0 | 0 |
| alle | 391 | 6 | 4 | 2 | 0 | 0 |

### Nur möglich (aus jedem erreichbaren Zustand, nicht in einer Lösung)

| Art | Bahnen | vorher Tödliches berührt | davon jetzt sauber (ausgewichen) | nachher noch berührt (bleibt) | Wandverstoß | Falle neu gestreift |
|---|---|---|---|---|---|---|
| Frosch Echo | 184 | 1 | 1 | 0 | 0 | 0 |
| Frosch Inky | 49 | 3 | 0 | 3 | 0 | 0 |
| Rückflug | 7442 | 32 | 28 | 4 | 0 | 0 |
| Wurf | 22873 | 184 | 147 | 37 | 0 | 0 |
| alle | 30548 | 220 | 176 | 44 | 0 | 0 |

„Fall nach dem Wurf (mit Wind schräg)“: 13301 Bahnen, davon 0 berühren Tödliches (gerade Linie, ein Fall weicht nicht nach oben aus).

## Rechenzeit der Pläne (PC, ein Plan = ein Wurf, Rückflug oder Froschflug)

- 30939 Pläne, Mittel 172 us, schlechtester Plan 23.0 ms, schlechtester Plan mit Ergebnis „bleibt“ 23.0 ms.

| Art und Ergebnis | Pläne | Mittel (us) | schlechtester (us) |
|---|---|---|---|
| Frosch Echo|ausgewichen | 2 | 1314 | 1482 |
| Frosch Echo|frei | 192 | 323 | 1759 |
| Frosch Inky|bleibt | 5 | 1390 | 1584 |
| Frosch Inky|frei | 54 | 375 | 893 |
| Rückflug|ausgewichen | 28 | 1880 | 3038 |
| Rückflug|bleibt | 4 | 7365 | 7933 |
| Rückflug|frei | 7506 | 114 | 1282 |
| Wurf|ausgewichen | 151 | 2535 | 16749 |
| Wurf|bleibt | 37 | 7742 | 22960 |
| Wurf|frei | 22960 | 158 | 2263 |

Die Masken (Pixelspalten der Bilder) werden einmal je Bild gebaut und vorgewärmt (`ShotArc.warm_steps`, ein Schritt je Bild beim Betreten des Raums). Planen geschieht einmal je Wurf (Vorschau und Flug zwischenspeichern), nie je Bild. Teuer ist nur der letzte Versuch (schräge Beulen) bei Bahnen, die senkrecht nicht gehen.

### In der Lösung: Bahnen, die bleiben (nachher noch Tödliches)

- **w03_05_03**: 1 Bahnen ({'Wand/Raumrand/zu eng': 1})
    - Frosch Inky: Frosch (3, 2) Inky von (2, 2) ["m", 1.0] f1 g3fde9fb5 berührt [(5, 2)]
- **w03_13_03**: 1 Bahnen ({'Wand/Raumrand/zu eng': 1})
    - Frosch Inky: Frosch (1, 2) Inky von (2, 3) ["m", -1.0] f-1 gd6e9ab8a berührt [(3, 2)]

### Nur möglich: Bahnen, die bleiben

- **w01_06_01**: 7 Bahnen ({'Höhe': 5, 'Wand/Raumrand/zu eng': 2})
    - Wurf: (6, 1) von (6, 4) Wurf (6, 1) f1 g21a40a80 berührt [(6, 3)]
    - Wurf: (6, 1) von (6, 4) Wurf (6, 1) f-1 g21a40a80 berührt [(6, 3)]
    - Wurf: (6, 2) von (6, 4) Wurf (6, 2) f1 g21a40a80 berührt [(6, 3)]
    - Wurf: (6, 2) von (6, 4) Wurf (6, 2) f-1 g21a40a80 berührt [(6, 3)]
    - Wurf: (5, 4) von (7, 3) Wurf (5, 4) f-1 g21a40a80 berührt [(6, 3)]
    - Wurf: (6, 4) von (7, 3) Wurf (6, 4) f-1 g21a40a80 berührt [(6, 3)]
    - … 1 weitere
- **w01_06_02**: 11 Bahnen ({'Wand/Raumrand/zu eng': 11})
    - Wurf: (5, 2) von (2, 2) Wurf (5, 2) f1 gf360d6e4 berührt [(4, 2)]
    - Wurf: (5, 2) von (3, 2) Wurf (5, 2) f1 gf360d6e4 berührt [(4, 2)]
    - Wurf: (6, 2) von (3, 2) Wurf (6, 2) f1 gf360d6e4 berührt [(4, 2)]
    - Wurf: (4, 3) von (3, 2) Wurf (4, 3) f1 gf360d6e4 berührt [(4, 2)]
    - Wurf: (5, 3) von (3, 2) Wurf (5, 3) f1 gf360d6e4 berührt [(4, 2)]
    - Rückflug: (5, 2) von (2, 2) Holen (5, 2) f1 gf360d6e4 berührt [(4, 2)]
    - … 5 weitere
- **w01_06_03**: 10 Bahnen ({'Höhe': 5, 'Wand/Raumrand/zu eng': 5})
    - Wurf: (4, 1) von (4, 4) Wurf (4, 1) f1 g369de43b berührt [(4, 3)]
    - Wurf: (4, 1) von (4, 4) Wurf (4, 1) f-1 g369de43b berührt [(4, 3)]
    - Wurf: (4, 2) von (4, 4) Wurf (4, 2) f1 g369de43b berührt [(4, 3)]
    - Wurf: (4, 2) von (4, 4) Wurf (4, 2) f-1 g369de43b berührt [(4, 3)]
    - Wurf: (5, 3) von (3, 3) Wurf (5, 3) f1 g369de43b berührt [(4, 3)]
    - Wurf: (4, 4) von (3, 3) Wurf (4, 4) f1 g369de43b berührt [(4, 3)]
    - … 4 weitere
- **w02_10_03**: 1 Bahnen ({'Wand/Raumrand/zu eng': 1})
    - Wurf: (6, 1) von (4, 1) Wurf (6, 1) f1 g24782c44 berührt [(5, 1)]
- **w02_12_01**: 3 Bahnen ({'Wand/Raumrand/zu eng': 3})
    - Wurf: (6, 6) von (8, 7) Wurf (6, 6) f-1 g1086db38 berührt [(7, 6)]
    - Wurf: (5, 6) von (8, 6) Wurf (5, 6) f-1 g1086db38 berührt [(6, 6), (7, 6)]
    - Wurf: (6, 6) von (8, 6) Wurf (6, 6) f-1 g1086db38 berührt [(7, 6)]
- **w02_12_03**: 5 Bahnen ({'Wand/Raumrand/zu eng': 5})
    - Wurf: (2, 6) von (1, 7) Wurf (3, 6) f1 gca0c9418 berührt [(2, 6)]
    - Wurf: (3, 6) von (1, 7) Wurf (4, 6) f1 gca0c9418 berührt [(2, 6), (3, 6)]
    - Wurf: (4, 6) von (3, 8) Wurf (5, 6) f1 gca0c9418 berührt [(4, 6)]
    - Wurf: (4, 6) von (3, 7) Wurf (5, 6) f1 gca0c9418 berührt [(4, 6)]
    - Wurf: (5, 6) von (3, 7) Wurf (6, 6) f1 gca0c9418 berührt [(4, 6), (5, 6)]
- **w03_05_03**: 2 Bahnen ({'Wand/Raumrand/zu eng': 2})
    - Frosch Inky: Frosch (3, 2) Inky von (2, 2) ["m", 1] f1 g3fde9fb5 berührt [(5, 2)]
    - Frosch Inky: Frosch (3, 2) Inky von (2, 1) ["m", 1] f1 g3fde9fb5 berührt [(5, 2)]
- **w03_11_01**: 2 Bahnen ({'Wand/Raumrand/zu eng': 2})
    - Wurf: (4, 1) von (2, 1) Wurf (4, 1) f1 gad6dd731 berührt [(3, 1)]
    - Wurf: (5, 1) von (2, 1) Wurf (5, 1) f1 gad6dd731 berührt [(3, 1)]
- **w03_12_03**: 2 Bahnen ({'Höhe': 1, 'Wand/Raumrand/zu eng': 1})
    - Wurf: (5, 4) von (6, 2) Wurf (5, 4) f-1 g0d0db301 berührt [(5, 3)]
    - Rückflug: (5, 4) von (6, 2) Holen (5, 4) f-1 g0d0db301 berührt [(5, 3)]
- **w03_13_03**: 1 Bahnen ({'Wand/Raumrand/zu eng': 1})
    - Frosch Inky: Frosch (1, 2) Inky von (2, 3) ["m", -1] f-1 gd6e9ab8a berührt [(3, 2)]

## Genau gemessen: die vier genannten Bahnen

Zahlen aus `tools/dev/t8_bogen_diag.gd`. Überlappung = Pixel der Figur, die auf sichtbaren Pixeln der Gefahr liegen; Tiefe = größte senkrechte Überlappung einer 3-px-Spalte. Gesucht wurde über 13 Formen senkrecht nach oben und unten (Höhe 4 bis 200 px) und über 7 Formen, 15, 30 und 45 Grad nach links und rechts geneigt (Höhe 6 bis 200 px).

### w03_05_03_inky
- Planer sagt: bleibt
- alte Bahn: 7 von 41 Stellen berühren; tiefste 23.2 px bei u=0.9 (Bild 6), Fläche dort 36.4 px², größte Fläche 109.2 px²; Zellen [(5, 2)]
- alte Bahn berührt Wände bis 19.8000030517578 px tief (geerbt, bleibt erlaubt)
- kleinste erreichbare Überlappung ohne mehr als 6 px zusätzlich in der Wand: Tiefe 17.2 px (senkrecht oben h=12 Form 4 (p 2.0 q 1.0)), Wand +5.3 px
- Gefahr ganz vermieden nur mit +15.2 px zusätzlich in der Wand (senkrecht unten h=200 Form 4 (p 2.0 q 1.0))

### w03_13_03_inky
- Planer sagt: bleibt
- alte Bahn: 16 von 41 Stellen berühren; tiefste 26.5 px bei u=0.8 (Bild 5), Fläche dort 78.9 px², größte Fläche 190.1 px²; Zellen [(3, 2)]
- alte Bahn berührt Wände bis 19.8000030517578 px tief (geerbt, bleibt erlaubt)
- kleinste erreichbare Überlappung ohne mehr als 6 px zusätzlich in der Wand: Tiefe 20.6 px (schräg -30° h=30 Form 6), Wand +4.9 px
- Gefahr ganz vermieden nur mit +20.6 px zusätzlich in der Wand (senkrecht oben h=40 Form 6 (p 3.3 q 1.8))

### w03_13_03_echo
- Planer sagt: ausgewichen
- alte Bahn: 7 von 41 Stellen berühren; tiefste 11.8 px bei u=0.775 (Bild -1), Fläche dort 12.5 px², größte Fläche 18.8 px²; Zellen [(3, 2)]
- alte Bahn berührt Wände bis 0.0 px tief (geerbt, bleibt erlaubt)
- kleinste erreichbare Überlappung ohne mehr als 6 px zusätzlich in der Wand: Tiefe 0.0 px (senkrecht oben h=24 Form 0 (p 1.0 q 1.0)), Wand +0.0 px
- Gefahr ganz vermieden nur mit +0.0 px zusätzlich in der Wand (senkrecht oben h=24 Form 0 (p 1.0 q 1.0))

### w03_11_01_wurf
- Planer sagt: -
- alte Bahn: 6 von 41 Stellen berühren; tiefste 6.2 px bei u=0.2 (Bild -1), Fläche dort 0.0 px², größte Fläche 0.0 px²; Zellen [(3, 1)]
- alte Bahn berührt Wände bis 0.0 px tief (geerbt, bleibt erlaubt)
- kleinste erreichbare Überlappung ohne mehr als 6 px zusätzlich in der Wand: Tiefe 0.0 px (senkrecht unten h=8 Form 0 (p 1.0 q 1.0)), Wand +0.0 px
- Gefahr ganz vermieden nur mit +0.0 px zusätzlich in der Wand (senkrecht unten h=8 Form 0 (p 1.0 q 1.0))
