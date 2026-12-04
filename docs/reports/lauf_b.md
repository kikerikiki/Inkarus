# Bericht Lauf B: Welt 3 „Origami“ und Welt 4 „Tuschebild“, vollständig

Branch `redo/rooms`, von `fb05977` (Ende Lauf A) bis `HEAD`. Auftrag:
`docs/auftraege/origami_tusche/lauf_b/Inkarus_Welt3_Welt4_Grafik/AUFTRAG_LAUF_B.md` (geht PLAN.md vor).
Alle 82 neuen Räume mit Raster, Irrweg, Gedanke, Strafe, Art, Kennzahlen und Lösung:
`lauf_b_welt3_raeume.md`, `lauf_b_welt4_raeume.md`. Bilder: `docs/screenshots/lauf_b/` (60 PNG).
Auslegungen im Wortlaut: `docs/DECISIONS.md`, „Lauf B, Teil 0“, „Teil 1“, „Teil 3“.

## 1. Was fertig ist

| Teil | Commits | Inhalt |
|---|---|---|
| 0 Regeln | `1315168`, `8ccdd3e` | 0.1 bis 0.12 in `puzzle_rules.gd` und `solver.py`. `test_new_rules.py` 316 Fälle, 13 neue Paritätsräume, `par_brush_inverse` gelöscht. Fallen- und Lösbarkeitsprüfung gecacht (`.challenge_cache.json`, `_alive_map`). **Welt 1 und 2: Lösungen, par, Länge und alle Kennzahlen der 82 Räume identisch** (gegen `solutions_a.json`/`challenge_a.json` aus Lauf A geprüft). Kein Halt nötig. |
| 1 Grafik | `6ab9e56`, `fb05977` | Echte Bilder für alle Mechaniken, Themen `world_3.tres`/`world_4.tres`, Weltkarte mit vier Welten, Karten-Texte. |
| 2 Räume | `001e7ae` (W3), `5abe422`, `e4f2b41`, `7f598da` (W4) | 82 Räume in 26 Leveln, je Level ein verdienter Tropfen, je Welt ein geheimer Ausgang (w03_06_03, w04_07_02). |
| 3 Geschichte | `503374d` | 26 Fetzen wörtlich, Bildfolge `welt3` (Platzhalterbild mit Beschreibung), Finale an Welt 4. |
| 4 Abschluss | `72686a3` und dieser Bericht | Zielwerte Welt 3/4 nach Freigabe, keine Welt mehr „im Bau“, Tests, APK. |

**Tests auf dem Endstand:** siehe Abschnitt 9.
**APK:** `build/lauf_b.apk`, Debug, **52,6 MB** (52 640 034 Byte). Kein Mensch hat es gespielt.

## 2. Was nicht fertig ist oder abweicht

- **Zielwerte je Level (`check_challenge --targets`) werden in 9 von 13 Leveln von Welt 3 und in
  allen 13 von Welt 4 verfehlt.** Die Freigabe nennt nur zwei harte Werte: Untergrenze 40
  Zustände und eine Falle tot/unlösbar in jedem Nicht-Lehrraum. Die Untergrenze halten alle
  82 Räume (kleinster: w03_07_03 mit 42). Was verfehlt wird, sind die übrigen Kennzahlen, die ich
  aus Welt 2 übernommen habe (verlierbare Tinte, route_danger ≥ 3, tödliche Schritte in jedem
  Raum) und der Median als Orientierung (160/300). Ich habe die alten vorläufigen Werte von
  Welt 4 dabei gelockert (rd2 1,0 → 2/3, par ≥ 3 → par ≥ 2, ink = par 1,0 → 2/3), weil sie von
  der alten Welt 3 stammten. **Regie: Diese Nebenwerte für Welt 3/4 bestätigen, ändern oder
  streichen.** Volle Liste: `python tools/solver/check_challenge.py --targets w04`.
- **Vier Nicht-Lehrräume ohne gemessene Falle** (siehe 5.3).
- **Warnungen in `check_rooms` (19, keine Fehler).** Neu aus Lauf B sind drei:
  A2 Finale w04_12 (Gewicht 1840) liegt unter w02_05 (2142); A3 w04_12_05 ist nicht der schwerste
  Raum des Finales (1840 gegen w04_12_04 mit 3984, aufgebläht durch den Tropfen-Raum mit ink 4);
  A5 Bonus w04_13 (838) liegt unter w04_07 (1017) und w04_10 (1597). Die übrigen 16 stammen aus
  Welt 1 und 2 und sind unverändert.
- **Welt 3, Fetzen 6 und 8 getauscht** (Schere erst in Level 8), gegen „Texte 7 bis 13 bleiben“.
  Frage 1 in Abschnitt 8.
- **Die Bildfolge `welt3` hat keine Bilder,** das Spiel zeigt den Platzhalter mit der Beschreibung.
- **Kein `knoten_boss_4` / `knoten_bonus_4`:** Die Knotenkarte von Welt 4 nutzt die von Welt 1.
- Grafik-Schwächen aus Teil 1: Bambus-Halm dünn (13 von 72 px); das Bild der Bambus-Karte zeigt
  Wachsen statt Schlaf; die Tintenanzeige verdeckt Schiff oder Koi, auf dem Inky steht; ein Echo
  auf gefülltem Wasser schwebt eine halbe Zelle; ein Ein-Zellen-Strich hat eine gerade Kante.

## 3. Was Teil 0 an den 18 Pilot-Räumen geändert hat

| Raum | par | Länge | Falle | Zustände | Was passiert ist |
|---|---|---|---|---|---|
| w03_01_02 | 2 → 1 | 9 → 8 | unlösbar → nein | 126 → 131 | Platte über ihrem Faltboden hält jetzt das Echo (0.8); in Teil 2 neu gebaut (jetzt 47, unlösbar). |
| w03_10_02 | – | – | – | 188 → 190 | Schiff-Säule (0.5) |
| w03_10_03 | – | – | – | 1044 → 1128 | Schiff-Säule |
| w04_06_01 | – | – | – | 104 → 108 | Koi fängt großzügig (0.3) |
| w04_06_03 | – | – | route_danger 3 → 2 | 62 → 70 | Koi trägt den Stapel (0.4); in Teil 2 zweimal umgebaut (jetzt 480) |
| w04_10_01 | – | – | – | 1532 → 1576 | Bambus schläft (0.6) |
| w04_10_02 | – | – | umweg → nein | 689 → 719 | Strich hält an der Leiter (0.9); in Teil 2 neu gebaut |
| w04_10_03 | – | 10 → 12 | – | 111 → 117 | Bambus schläft; in Teil 2 neu gebaut |

Die übrigen zehn Piloten: keine Änderung an par, Länge oder Falle. Mehrere Raumtexte waren nach
Teil 0 falsch (Schiff, Koi, Bambus); sie sind in Teil 2 neu geschrieben.
**Abweichung vom Auftrag in 0.1:** Die Schere schnappt am Ende jeder ungeraden Aktion **nach** der
Schwerkraft, nicht an der Stelle der Presse. Begründung in DECISIONS „0.1 Schere“: Sonst stünde
Inky, der in die Schere fällt, am Ende der Aktion unversehrt darin.

## 4. Zahlen je Level und je Raum

Zustände ohne Tropfen, aus `tools/solver/challenge.json`. Mediane der Welten:
**Welt 1 137, Welt 2 332, Welt 3 440, Welt 4 468** (W6 hält). Höchstwerte: Welt 3 1718
(w03_12_05), Welt 4 7317 (w04_10_01, Pilot). „Falle“ = gemessene Art im ersten Zug
(`check_challenge`), in Klammern der Kopf `trap` aus dem Plan (`m` = Schritt, sonst Wurf).
Mechaniknamen wie im Werkzeug; `lichtfalle` ist in Welt 3 die Schere und hier so benannt.

### Welt 3: je Level

| Level | Name | Art | Räume | Zustände (Median) | Länge | par | Fallen tot/unlösbar | Mechaniken neu |
|---|---|---|---|---|---|---|---|---|
| w03_01 | Der erste Knick | normal | 3 | 273 / 47 / 47 (47) | 8 / 8 / 16 | 1 / 1 / 1 | 2/3 | faltboden, pfuetze, platte, spikes |
| w03_02 | Auf und zu | normal | 3 | 172 / 458 / 169 (172) | 9 / 9 / 9 | 2 / 2 / 2 | 3/3 | boulder |
| w03_03 | Schiffchen | normal | 3 | 173 / 210 / 440 (210) | 4 / 8 / 11 | 1 / 2 / 2 | 2/3 | sand, schiff |
| w03_04 | Halbe Fahrt | normal | 3 | 492 / 865 / 476 (492) | 11 / 10 / 9 | 2 / 3 / 3 | 3/3 | leiter |
| w03_05 | Faltfrosch | normal | 3 | 364 / 198 / 564 (364) | 5 / 9 / 9 | 1 / 2 / 2 | 2/3 | frosch |
| w03_06 | Weitwurf | normal | 3 | 158 / 582 / 484 (484) | 6 / 10 / 10 | 2 / 3 / 2 | 3/3 | geheim |
| w03_07 | Seidenpapier | normal | 3 | 79 / 255 / 42 (79) | 8 / 10 / 7 | 1 / 2 / 1 | 3/3 | papier |
| w03_08 | Schnipp | normal | 3 | 54 / 307 / 594 (307) | 10 / 10 / 9 | 1 / 2 / 2 | 2/3 | schere |
| w03_09 | Gegenwind | normal | 3 | 571 / 357 / 405 (405) | 9 / 13 / 9 | 2 / 2 / 2 | 3/3 | wind |
| w03_10 | Fähre | normal | 3 | 261 / 190 / 1128 (261) | 9 / 10 / 9 | 2 / 1 / 2 | 3/3 | – |
| w03_11 | Faltplan | normal | 3 | 359 / 490 / 588 (490) | 13 / 12 / 12 | 2 / 3 / 2 | 3/3 | – |
| w03_12 | Tausend Kraniche | boss | 5 | 1112 / 1339 / 1194 / 498 / 1718 (1194) | 8 / 13 / 15 / 12 / 14 | 2 / 2 / 2 / 3 / 2 | 5/5 | – |
| w03_13 | Verkehrt gefaltet | bonus | 3 | 954 / 1019 / 948 (954) | 13 / 14 / 8 | 2 / 2 / 2 | 3/3 | falt_verkehrt |

### Welt 3: je Raum

| Raum | Größe | par / ink | Länge | Min.-Lös. | Zustände | Sackg. | route_danger | Falle | Art | Mechaniken |
|---|---|---|---|---|---|---|---|---|---|---|
| w03_01_01 | 10x7 | 1 / 2 | 8 | 1 | 273 | 0.00 | 0 | Lehrraum (`-`) | stuetze | faltboden, platte |
| w03_01_02 | 10x9 | 1 / 1 | 8 | 1 | 47 | 0.32 | 1 | unloesbar (`1,3`) | sicherer_weg_falsch | faltboden, platte, spikes |
| w03_01_03 | 9x7 | 1 / 1 | 16 | 1 | 47 | 0.28 | 1 | unloesbar (`2,3`) | knappheit | faltboden, pfuetze, platte |
| w03_02_01 | 10x8 | 2 / 2 | 9 | 1 | 172 | 0.40 | 2 | unloesbar (`1,2`) | reihenfolge | faltboden, pfuetze, platte, spikes |
| w03_02_02 | 10x8 | 2 / 2 | 9 | 1 | 458 | 0.76 | 1 | unloesbar (`4,3`) | stoeren | boulder, faltboden, pfuetze, platte |
| w03_02_03 | 10x9 | 2 / 2 | 9 | 1 | 169 | 0.40 | 3 | unloesbar (`4,1`) | stuetze | faltboden, pfuetze, platte |
| w03_03_01 | 10x6 | 1 / 2 | 4 | 1 | 173 | 0.65 | 2 | Lehrraum (`-`) | sicherer_weg_falsch | pfuetze, schiff |
| w03_03_02 | 10x8 | 2 / 2 | 8 | 1 | 210 | 0.33 | 2 | unloesbar (`5,5`) | richtung | pfuetze, sand, schiff |
| w03_03_03 | 10x9 | 2 / 2 | 11 | 1 | 440 | 0.59 | 2 | unloesbar (`m2,2`) | reihenfolge | pfuetze, platte, schiff |
| w03_04_01 | 10x9 | 2 / 2 | 11 | 1 | 492 | 0.41 | 4 | Lehrraum (`m2,6`) | umdeutung | leiter, pfuetze, schiff |
| w03_04_02 | 10x7 | 3 / 3 | 10 | 1 | 865 | 0.57 | 4 | unloesbar (`3,2`) | opfern | pfuetze, schiff |
| w03_04_03 | 10x8 | 3 / 3 | 9 | 1 | 476 | 0.87 | 2 | unloesbar (`m3,5`) | reihenfolge | pfuetze, platte, schiff |
| w03_05_01 | 10x6 | 1 / 2 | 5 | 1 | 364 | 0.19 | 0 | Lehrraum (`-`) | knappheit | frosch |
| w03_05_02 | 10x10 | 2 / 2 | 9 | 1 | 198 | 0.59 | 2 | unloesbar (`4,2`) | sicherer_weg_falsch | frosch, pfuetze |
| w03_05_03 | 10x7 | 2 / 2 | 9 | 1 | 564 | 0.50 | 2 | unloesbar (`8,2`) | stoeren | faltboden, frosch, pfuetze, platte |
| w03_06_01 | 10x7 | 2 / 2 | 6 | 1 | 158 | 0.44 | 1 | Lehrraum (`m5,2`) | umdeutung | frosch, pfuetze, platte |
| w03_06_02 | 10x9 | 3 / 3 | 10 | 1 | 582 | 0.34 | 1 | unloesbar (`m3,4`) | reihenfolge | frosch, pfuetze |
| w03_06_03 | 10x9 | 2 / 2 | 10 | 1 | 484 | 0.66 | 4 | unloesbar (`m5,3`) | nicht_zurueckholen | faltboden, frosch, geheim, platte, spikes |
| w03_07_01 | 10x8 | 1 / 1 | 8 | 1 | 79 | 0.65 | 0 | Lehrraum (`3,3`) | umdeutung | papier |
| w03_07_02 | 8x9 | 2 / 2 | 10 | 1 | 255 | 0.64 | 4 | unloesbar (`4,3`) | knappheit | papier, spikes |
| w03_07_03 | 10x8 | 1 / 1 | 7 | 1 | 42 | 0.17 | 0 | unloesbar (`m3,2`) | reihenfolge | frosch, papier, pfuetze |
| w03_08_01 | 10x5 | 1 / 1 | 10 | 1 | 54 | 0.13 | 2 | Lehrraum (`-`) | zeit | schere |
| w03_08_02 | 10x7 | 2 / 2 | 10 | 1 | 307 | 0.51 | 4 | unloesbar (`4,4`) | richtung | faltboden, platte, schere, spikes |
| w03_08_03 | 10x8 | 2 / 2 | 9 | 1 | 594 | 0.25 | 3 | unloesbar (`3,4`) | reihenfolge | pfuetze, schere, schiff |
| w03_09_01 | 10x6 | 2 / 2 | 9 | 1 | 571 | 0.79 | 2 | unloesbar (`m3,2`) | stoeren | frosch, spikes, wind |
| w03_09_02 | 8x9 | 2 / 2 | 13 | 1 | 357 | 0.79 | 3 | unloesbar (`3,4`) | gefahr_als_werkzeug | papier, schere, spikes, wind |
| w03_09_03 | 10x7 | 2 / 2 | 9 | 1 | 405 | 0.78 | 1 | unloesbar (`2,3`) | umdeutung | faltboden, platte, spikes, wind |
| w03_10_01 | 10x7 | 2 / 2 | 9 | 1 | 261 | 0.81 | 4 | unloesbar (`2,3`) | stuetze | faltboden, papier, pfuetze, platte, schiff, spikes |
| w03_10_02 | 10x7 | 1 / 1 | 10 | 1 | 190 | 0.36 | 2 | unloesbar (`m5,4`) | umdeutung | faltboden, frosch, leiter, pfuetze, platte, schiff |
| w03_10_03 | 10x9 | 2 / 2 | 9 | 1 | 1128 | 0.76 | 1 | unloesbar (`5,6`) | knappheit | faltboden, leiter, pfuetze, platte, schiff |
| w03_11_01 | 9x10 | 2 / 2 | 13 | 1 | 359 | 0.78 | 3 | unloesbar (`2,1`) | zeit | frosch, papier, schere, spikes |
| w03_11_02 | 10x7 | 3 / 3 | 12 | 1 | 490 | 0.36 | 2 | tot (`m2,2`) | opfern | faltboden, pfuetze, platte, schiff |
| w03_11_03 | 8x7 | 2 / 2 | 12 | 1 | 588 | 0.42 | 2 | unloesbar (`m1,3`) | stoeren | faltboden, frosch, platte, spikes |
| w03_12_01 | 9x10 | 2 / 2 | 8 | 1 | 1112 | 0.87 | 0 | unloesbar (`5,5`) | nicht_zurueckholen | faltboden, platte |
| w03_12_02 | 10x8 | 2 / 2 | 13 | 1 | 1339 | 0.79 | 4 | tot (`m5,3`) | zeit | faltboden, pfuetze, platte, schere, schiff |
| w03_12_03 | 10x11 | 2 / 2 | 15 | 1 | 1194 | 0.75 | 4 | unloesbar (`2,4`) | reihenfolge | frosch, schere |
| w03_12_04 | 9x11 | 3 / 3 | 12 | 1 | 498 | 0.82 | 0 | unloesbar (`m2,1`) | knappheit | papier |
| w03_12_05 | 10x8 | 2 / 2 | 14 | 1 | 1718 | 0.50 | 3 | unloesbar (`5,3`) | richtung | faltboden, frosch, pfuetze, platte, schere, schiff |
| w03_13_01 | 9x10 | 2 / 2 | 13 | 1 | 954 | 0.80 | 0 | unloesbar (`m6,3`) | umdeutung | falt_verkehrt, faltboden, platte |
| w03_13_02 | 10x7 | 2 / 2 | 14 | 1 | 1019 | 0.73 | 6 | unloesbar (`5,1`) | reihenfolge | falt_verkehrt, faltboden, pfuetze, platte, schiff, spikes |
| w03_13_03 | 10x8 | 2 / 2 | 8 | 1 | 948 | 0.97 | 3 | unloesbar (`3,2`) | stuetze | falt_verkehrt, faltboden, frosch, platte, schere, spikes |

### Welt 4: je Level

| Level | Name | Art | Räume | Zustände (Median) | Länge | par | Fallen tot/unlösbar | Mechaniken neu |
|---|---|---|---|---|---|---|---|---|
| w04_01 | Ein Strich | normal | 3 | 43 / 140 / 156 (140) | 7 / 14 / 7 | 1 / 1 / 1 | 2/3 | block, pfuetze, pinsel, platte |
| w04_02 | Nach oben | normal | 3 | 50 / 137 / 142 (137) | 10 / 11 / 9 | 1 / 1 / 1 | 2/3 | pinsel_hoch |
| w04_03 | Wegwischen | normal | 3 | 367 / 504 / 370 (370) | 9 / 13 / 14 | 2 / 2 / 2 | 3/3 | – |
| w04_04 | Frische Tusche | normal | 3 | 83 / 434 / 426 (426) | 13 / 8 / 12 | 1 / 2 / 2 | 2/3 | nass |
| w04_05 | Papierlaterne | normal | 3 | 282 / 468 / 58 (282) | 6 / 11 / 10 | 1 / 3 / 1 | 2/3 | lampe |
| w04_06 | Koi | normal | 3 | 178 / 80 / 480 (178) | 7 / 10 / 10 | 1 / 1 / 2 | 2/3 | koi |
| w04_07 | Gezeiten | normal | 3 | 223 / 2385 / 1017 (1017) | 11 / 11 / 14 | 1 / 2 / 2 | 3/3 | geheim |
| w04_08 | Bambus | normal | 3 | 147 / 531 / 871 (531) | 10 / 14 / 12 | 1 / 2 / 2 | 1/3 | bambus |
| w04_09 | Das Siegel | normal | 3 | 47 / 94 / 475 (94) | 8 / 9 / 13 | 1 / 1 / 2 | 2/3 | presse |
| w04_10 | Bildaufbau | normal | 3 | 7317 / 1597 / 914 (1597) | 16 / 13 / 14 | 2 / 2 / 2 | 3/3 | leiter |
| w04_11 | Leere | normal | 3 | 529 / 564 / 733 (564) | 7 / 12 / 9 | 2 / 3 / 2 | 3/3 | – |
| w04_12 | Unter der Lampe | boss | 5 | 979 / 2065 / 962 / 3984 / 1840 (1840) | 11 / 16 / 11 / 11 / 15 | 2 / 2 / 3 / 3 / 2 | 2/5 | faltboden, spikes |
| w04_13 | Die leere Seite | bonus | 3 | 82 / 838 / 899 (838) | 4 / 12 / 15 | 1 / 2 / 2 | 3/3 | falt_verkehrt |

### Welt 4: je Raum

| Raum | Größe | par / ink | Länge | Min.-Lös. | Zustände | Sackg. | route_danger | Falle | Art | Mechaniken |
|---|---|---|---|---|---|---|---|---|---|---|
| w04_01_01 | 9x6 | 1 / 1 | 7 | 1 | 43 | 0.00 | 0 | Lehrraum (`-`) | umdeutung | pinsel |
| w04_01_02 | 10x9 | 1 / 1 | 14 | 1 | 140 | 0.54 | 1 | unloesbar (`m4,1`) | richtung | block, pfuetze, pinsel |
| w04_01_03 | 10x6 | 1 / 1 | 7 | 1 | 156 | 0.70 | 1 | unloesbar (`m3,2`) | reihenfolge | block, pfuetze, pinsel, platte |
| w04_02_01 | 8x8 | 1 / 1 | 10 | 1 | 50 | 0.00 | 0 | Lehrraum (`-`) | umdeutung | pinsel_hoch |
| w04_02_02 | 9x8 | 1 / 1 | 11 | 1 | 137 | 0.56 | 2 | unloesbar (`m3,1`) | knappheit | pfuetze, pinsel, pinsel_hoch |
| w04_02_03 | 8x8 | 1 / 1 | 9 | 1 | 142 | 0.32 | 0 | unloesbar (`m3,2`) | reihenfolge | block, pinsel_hoch, platte |
| w04_03_01 | 9x10 | 2 / 2 | 9 | 1 | 367 | 0.80 | 0 | Lehrraum (`m2,2`) | stuetze | pfuetze, pinsel |
| w04_03_02 | 9x9 | 2 / 2 | 13 | 1 | 504 | 0.48 | 3 | unloesbar (`m6,5`) | stoeren | pfuetze, pinsel, pinsel_hoch |
| w04_03_03 | 10x7 | 2 / 2 | 14 | 1 | 370 | 0.21 | 4 | unloesbar (`7,1`) | umdeutung | pfuetze, pinsel |
| w04_04_01 | 10x8 | 1 / 1 | 13 | 1 | 83 | 0.13 | 0 | Lehrraum (`-`) | stuetze | nass |
| w04_04_02 | 10x6 | 2 / 2 | 8 | 1 | 434 | 0.23 | 1 | unloesbar (`1,3`) | opfern | nass, pfuetze |
| w04_04_03 | 9x7 | 2 / 2 | 12 | 1 | 426 | 0.31 | 2 | Lehrraum (`4,2`) | zeit | nass, pfuetze, pinsel |
| w04_05_01 | 7x8 | 1 / 2 | 6 | 1 | 282 | 0.47 | 0 | Lehrraum (`-`) | umdeutung | lampe, nass |
| w04_05_02 | 9x8 | 3 / 3 | 11 | 1 | 468 | 0.59 | 0 | unloesbar (`m2,3`) | knappheit | lampe, nass |
| w04_05_03 | 10x6 | 1 / 1 | 10 | 1 | 58 | 0.52 | 2 | unloesbar (`6,2`) | sicherer_weg_falsch | lampe, nass, pfuetze, pinsel |
| w04_06_01 | 10x8 | 1 / 1 | 7 | 1 | 178 | 0.38 | 2 | Lehrraum (`-`) | zeit | koi, pfuetze |
| w04_06_02 | 10x7 | 1 / 1 | 10 | 1 | 80 | 0.34 | 5 | tot (`m3,4`) | stuetze | koi, pfuetze, platte |
| w04_06_03 | 9x8 | 2 / 2 | 10 | 1 | 480 | 0.62 | 0 | unloesbar (`m2,3`) | sicherer_weg_falsch | koi, pfuetze |
| w04_07_01 | 10x7 | 1 / 1 | 11 | 1 | 223 | 0.53 | 5 | unloesbar (`4,4`) | sicherer_weg_falsch | koi, pfuetze, pinsel_hoch |
| w04_07_02 | 10x10 | 2 / 3 | 11 | 1 | 2385 | 0.67 | 3 | tot (`m3,1`) | opfern | geheim, koi, pfuetze, pinsel |
| w04_07_03 | 10x8 | 2 / 2 | 14 | 1 | 1017 | 0.53 | 4 | unloesbar (`m7,1`) | reihenfolge | koi, pfuetze, pinsel |
| w04_08_01 | 10x6 | 1 / 1 | 10 | 1 | 147 | 0.51 | 0 | Lehrraum (`-`) | zeit | bambus |
| w04_08_02 | 8x7 | 2 / 2 | 14 | 1 | 531 | 0.65 | 0 | None (`-`) | umdeutung | bambus |
| w04_08_03 | 9x8 | 2 / 2 | 12 | 1 | 871 | 0.47 | 0 | unloesbar (`m5,3`) | richtung | bambus |
| w04_09_01 | 10x5 | 1 / 1 | 8 | 1 | 47 | 0.13 | 1 | Lehrraum (`-`) | zeit | presse |
| w04_09_02 | 10x5 | 1 / 1 | 9 | 1 | 94 | 0.24 | 1 | unloesbar (`4,2`) | umdeutung | nass, platte, presse |
| w04_09_03 | 9x7 | 2 / 2 | 13 | 1 | 475 | 0.77 | 2 | tot (`m3,5`) | reihenfolge | bambus, presse |
| w04_10_01 | 9x8 | 2 / 3 | 16 | 1 | 7317 | 0.50 | 0 | unloesbar (`m4,3`) | stuetze | bambus, leiter, pinsel |
| w04_10_02 | 10x7 | 2 / 2 | 13 | 1 | 1597 | 0.46 | 4 | unloesbar (`m2,1`) | zeit | koi, nass, pfuetze, pinsel |
| w04_10_03 | 9x11 | 2 / 2 | 14 | 1 | 914 | 0.60 | 0 | unloesbar (`1,6`) | reihenfolge | bambus, pinsel_hoch |
| w04_11_01 | 10x11 | 2 / 2 | 7 | 1 | 529 | 0.10 | 0 | unloesbar (`m3,5`) | richtung | pinsel_hoch |
| w04_11_02 | 10x8 | 3 / 3 | 12 | 1 | 564 | 0.58 | 0 | unloesbar (`m7,2`) | knappheit | lampe, nass, pfuetze, pinsel |
| w04_11_03 | 9x9 | 2 / 2 | 9 | 1 | 733 | 0.69 | 0 | unloesbar (`5,1`) | stuetze | bambus, pinsel |
| w04_12_01 | 9x10 | 2 / 2 | 11 | 1 | 979 | 0.60 | 3 | umweg (`m2,2`) | sicherer_weg_falsch | koi, pfuetze, pinsel_hoch |
| w04_12_02 | 10x8 | 2 / 2 | 16 | 1 | 2065 | 0.62 | 0 | unloesbar (`3,4`) | stuetze | bambus, block, nass, presse |
| w04_12_03 | 9x8 | 3 / 3 | 11 | 1 | 962 | 0.91 | 0 | nein (`m4,3`) | knappheit | block, nass |
| w04_12_04 | 9x7 | 3 / 4 | 11 | 1 | 3984 | 0.31 | 2 | nein (`m6,3`) | gefahr_als_werkzeug | koi, lampe, nass, pfuetze, pinsel |
| w04_12_05 | 10x8 | 2 / 2 | 15 | 2 | 1840 | 0.19 | 0 | unloesbar (`m3,4`) | reihenfolge | faltboden, lampe, leiter, nass, pinsel_hoch, platte, spikes |
| w04_13_01 | 10x6 | 1 / 1 | 4 | 1 | 82 | 0.11 | 0 | unloesbar (`4,1`) | sicherer_weg_falsch | falt_verkehrt, faltboden, platte |
| w04_13_02 | 10x7 | 2 / 2 | 12 | 1 | 838 | 0.78 | 0 | unloesbar (`m7,2`) | stuetze | bambus, falt_verkehrt, faltboden, platte |
| w04_13_03 | 10x7 | 2 / 2 | 15 | 1 | 899 | 0.79 | 0 | unloesbar (`m7,2`) | knappheit | falt_verkehrt, faltboden, nass, platte |

## 5. Ehrliche Liste

### 5.1 Die zehn schwächsten Räume

1. **w04_05_02** „Papierlaterne 2“: in Teil 4 nur durch eine tiefere Grube auf par 3 gebracht,
   um die Welt-Kurve (W6) zu halten. Die Tiefe sehen ist nahe am Zellenzählen. Dicht am Auffüllen.
2. **w04_11_02** „Leere 2“: in Teil 4 neu, weil der alte Raum fast eine Kopie von w04_05_02 war.
   Kammform aus dünnen Säulen, 58 % der Zustände Sackgassen, das Auffüllen des Schlitzes ist
   Routine. Die Falle im ersten Zug lockt kaum, die echte liegt mitten im Raum.
3. **w04_13_01** (Bonus 1): 4 Züge, 82 Zustände, die harte Untergrenze der Länge.
4. **w04_12_01** (Finale 1): nur Umweg, keine Falle. Im Finale.
5. **w04_08_02**: keine Falle im ersten Zug (nach `L L R` ist `R` unlösbar); Echo-Turm neben dem
   Bambus kommt in drei Räumen vor.
6. **w04_12_04** (Finale 4): 3984 Zustände nur durch den Tropfen-Raum mit ink 4; Falle mitten im Raum.
7. **w03_07_03**: 42 Zustände, Länge 7, knapp über der Untergrenze.
8. **w03_01_02 / w03_01_03**: je 47 Zustände; nach Teil 0 neu gebaut, kurz und eng.
9. **w04_09_02**: 94 Zustände, eine Idee in einem Gang.
10. **w04_07_01**: verlangt Hin- und Hergehen am Ufer zum Warten (es gibt keine Warte-Aktion).

Dazu: w04_06_03 hat 0 tödliche Schritte (der Koi fängt jeden Fall); w04_11_01 hat Länge 7.
Mehrere Räume in W3 L12/L13 und W4 L10 bis L13 sind mit Suchskripten gefunden und danach von
Hand beschnitten; sie lesen sich schlechter als die von Hand gebauten (W4: 07_02, 10_02, 11_03,
12_01, 12_03, Bonus).

### 5.2 Wiederholte Ideen

- „Flieg zuerst selbst“ als Reflex dreimal in W3 L6.
- Echo-Treppe neben wachsendem Bambus: w04_08_02, w04_10_03, w04_11_03.
- Strich verkürzt die Bahn des Koi: w04_07_03, w04_10_02.
- Strich zurückholen, damit man (oder das Echo) auf den Koi fällt: w04_07_02, w04_07_03.
- Irrweg „in den Schacht springen und selbst auf dem Pinselpunkt landen“: w04_07_03, w04_11_01.
- „Kein Platz zum Warten“: w04_05 (Laterne) und w04_11_02; Stufen-Echo für später zurückholen:
  w04_10_03 und w04_11_02.
- Zweimal benutzte Mechanik-Sätze in Welt 4: {pfuetze, pinsel}, {lampe, nass}, {koi, pfuetze},
  {pfuetze, pinsel, pinsel_hoch}. {bambus} allein dreimal (Level 8), erlaubt sind 4 je Welt.

### 5.3 Räume ohne echte Falle

Gemessen (Falle nicht tot/unlösbar, kein Lehrraum): **w04_08_02** (keine im ersten Zug; mitten
im Raum nach `L L R` ist `R` unlösbar), **w04_12_01** (nur Umweg), **w04_12_03** und
**w04_12_04** (Falle mitten im Raum, in den Raumtexten belegt; beides Pinsel-Räume, für die der
Auftrag das erlaubt). Welt 3: keine. Lehrräume (ausgenommen): 7 in Welt 3, 9 in Welt 4.
Tödliche Fallen im ersten Zug: Welt 3 2 (w03_11_02, w03_12_02), Welt 4 3.

## 6. Räume, in denen der Takt das Rätsel ist

Aktion, mit der der Spieler den Takt dreht oder setzt (`T` Wurf, `S` Zurückholen, Zelle x,y ab 0).

| Raum | Mechanik | Stelle | Lösung |
|---|---|---|---|
| w03_08_01 | Schere (Lehrraum) | `T2,3`: zu Fuß kommt man im falschen Takt an, der Wurf dreht ihn | `R R T2,3 R R S2,3 R T7,1 R R` |
| w03_08_02 | Schere | `T2,2` | `T2,2 L T5,3 L R R R R R R` |
| w03_08_03 | Schere | `T4,5` | `T4,5 L T2,3 R R R R R R` |
| w03_09_02 | Schere | `T4,3` | `T4,3 R R R S5,3 R T5,1 R T4,3 L L L L` |
| w03_11_01 | Schere | `S2,4` | `R T1,1 L S1,2 T3,3 T2,1 S2,4 R R L T6,3 R R` |
| w03_12_02 | Schere | `T8,3` (Aktion 3) und `S8,5` (Aktion 7) | `L R T8,3 R R T5,2 S8,5 L L L T2,1 R R` |
| w03_12_03 | Schere | `S6,3`, dazu der Zeitpunkt des Falls in Aktion 10 | `T3,3 R R S6,3 T5,2 L R L S5,3 L R T6,5 T6,5 R R` |
| w03_12_05 | Schere | `T6,4` (Aktion 1) | `T6,4 L R R T5,2 L S6,5 L L T1,3 L R R R` |
| w03_13_03 | Schere | `S4,4` | `T1,2 T1,2 L R S4,4 R R R` |
| w04_06_01 | Koi (Lehrraum) | Takt steht nie gegen den Spieler | `R R R R T7,4 R R` |
| w04_06_02 | Koi | Eröffnung `L R` setzt die Phase | `L R T1,3 R R S1,4 R T7,2 R R` |
| w04_06_03 | Koi | nicht einzeln isoliert; das Echo muss auf dem Koi stehen (`T5,2`) | `T3,3 R R T5,2 S3,5 R T4,1 L L L` |
| w04_07_01 | Koi | Warten durch `R L` am Ufer, dann auf den Koi | `R L R R R R R T8,3 R U R` |
| w04_07_02 | Koi | `S2,6`: Strich zurück, das Echo fällt auf den Koi | `L T2,3 R T3,1 R S2,6 R T6,5 R R R` |
| w04_07_03 | Koi | `S7,6`: Strich zurück, während der Koi unter dir ist | `T7,1 L L L T2,4 R S7,6 L L L T2,3 L L L` |
| w04_10_02 | Koi | der Strich verkürzt die Bahn, der Koi kommt im Takt unter die Lücke; Aktion nicht einzeln belegt | `T2,1 R R R T7,3 L S2,5 R R R T7,2 R R` |
| w04_12_01, w04_12_04 | Koi | nicht einzeln belegt | siehe Anhang |
| w04_08_01 | Bambus (Lehrraum) | Absteigen weckt ihn | `L L L R T5,2 L L L L L` |
| w04_08_03 | Bambus | `S5,5`: Zurückholen weckt ihn | `T5,1 L L T2,2 S5,5 L L T3,1 R R R R` |
| w04_09_01 | Presse (Lehrraum) | `T6,3`: der Wurf dreht den Takt | `R R T6,3 R R R R R` |
| w04_09_02 | Presse | `T5,2`: Wurf über die offene Presse | `R R T5,2 R R R R R R` |
| w04_09_03 | Presse, Bambus | `T5,5`: dreht den Takt an der Presse, dann Stufe am Bambus | `T5,5 R R S5,5 R R T5,2 L L T5,2 R R R` |
| w04_12_02 | Presse, Bambus | die Presse ist die Decke des Bambus; Stelle laut Raumtext, nicht einzeln belegt | `T2,3 R L R R T4,4 S2,5 S4,5 R T3,2 T3,2 S3,3 L R R R` |

Bambus-Räume ohne Taktrolle (Wecken ist dort nur Reihenfolge): w04_08_02, w04_10_01, w04_10_03,
w04_11_03, w04_13_02. **Kein Schiff-Raum hat einen Takt.**

## 7. Regeln, die sich als schlecht erwiesen haben (nichts davon geändert)

| Nr | Befund | Beleg | Vorschlag |
|---|---|---|---|
| 1 | **Die Lampe ist nur dort nötig, wo kein Platz zum Warten ist.** Sonst trocknet man im Schatten durch Hin- und Hergehen. | W4 L5, w04_11_02 | Lampe mit Takt-Mechaniken (Koi, Presse) paaren, oder Warte-Aktion gar nicht einführen und Lampenräume eng halten. |
| 2 | **Bodengleicher Spross wird nur durch Verlassen geweckt** (neben ihm ist Wand). | 0.7, w04_08_01 | Einführen immer mit stehendem Spross (so gebaut). |
| 3 | **Koi fängt großzügig** (vor oder nach dem Schwimmen): Der Sprung auf den Koi ist nie die Falle. | w04_06_03 hat 0 tödliche Schritte | Fallen über Tinte, Abstreifen oder Takt bauen (so gebaut). |
| 4 | **Ein Echo auf dem Schiff ist kein einfacher Schritt mehr:** Jeder Seitschritt darauf startet eine Fahrt. | 0.5 | belassen, im Lehrraum zeigen (w03_03_01). |
| 5 | **Schere im geraden Gang ist reine Parität:** Zu Fuß legt die Spalte den Takt fest. | 0.1, W3 L8 | Nur mit Dreher (Wurf, Zurückholen, Fahrt) bauen (so gebaut). |
| 6 | **Das Gewicht des Finales hängt am Tropfen-Raum.** w04_12_04 hat 3984 Zustände nur durch ink 4; A3 warnt deshalb. | `check_rooms` A3 | A2/A3 auf Zustände bei par-ink messen, nicht beim Tropfen-ink. |
| 7 | **G2 und die Umkehrung:** Der Raum, der `fold: inverse` einführt, enthält zwangsläufig Platte und Faltboden. | w03_13_01, w04_13_01 | Eingetragen: `G2_REQUIRES["falt_verkehrt"] = {"faltboden", "platte"}`. |
| 8 | **`check_challenge` zählt die Tür nicht als Mechanik** (w03_12_01). | `challenge.json` | Tür in `mechanics` aufnehmen. |
| 9 | **`tools/dev/set_drop.py` zählt Zeilen falsch,** die mit `E` oder `X` beginnen. | W3 Hälfte A | Werkzeug reparieren (Spielregeln nicht betroffen). |

## 8. Fragen an die Regie

1. **Welt 3, Fetzen 6 ↔ 8:** Tausch behalten (Mechanik-Regel) oder zurück (Texte 7 bis 13 bleiben)?
   Rücktausch ist eine Zeile `order` in `story.json`.
2. **Nebenzielwerte für Welt 3/4** (Abschnitt 2): bestätigen, ändern oder streichen?
3. **Finale-Gewicht (A2/A3/A5):** Finale schwerer bauen, oder die Messung ohne Tropfen-ink (Regel 6)?
4. **w04_12_01 im Finale ohne Falle:** neu bauen lassen?
5. **Geheimer Ausgang Welt 4 (w04_07_02):** Er liegt hinter dem Strich, ist aber auch ganz ohne
   Tinte über den Koi erreichbar (secret_par 0). Strenger bauen?

## 9. Tests

Alle auf dem Endstand (`72686a3` plus Bericht), Protokolle in `build/lb/t4/`:

| Test | Ergebnis |
|---|---|
| Parität (`parity_dump.gd` + `parity_check.py`) | GRÜN: 355 Spuren; 35 Räume ganzer Zustandsraum (30 880 Zustände); 208 Testräume der neuen Regeln, 69 343 Zustände identisch, 0 Divergenzen |
| `test_new_rules.py` | 316 Fälle, 0 Fehler |
| `check_rooms.py` | 52 Level, 164 Räume, **0 Fehler**, 19 Warnungen (Abschnitt 2) |
| `replay_all` | 164 Räume, 0 Fehler |
| `playthrough_all` | 52 Level: je Welt 13 Level, 41 Räume, 0 Fehler (782 / 930 / 891 / 999 Aktionen über Eingabe-Ereignisse) |
| `story_test` | 0 Fehler; 52 Level, 52 Fetzen, alle im Reiter an der richtigen Stelle |
| geheimer Ausgang erreichbar (W2 in `check_rooms`) | vier Welten, je genau einer, erreichbar (Welt 3: w03_06_03, Welt 4: w04_07_02) |
| `flow_test`, `smoke_test`, `room_flow_test`, `worlds_test`, `death_test`, `gesture_test`, `boulder_test`, `new_rules_test`, `new_view_test` | je 0 Fehler |
| `safe_area_test` | 2922 Prüfungen, 0 Fehler |
| `parked_replay` | 41 Räume, 0 Fehler |

Godot meldet beim Beenden von `playthrough_all` „1 resources still in use at exit“; das stand
schon in Lauf A so im Protokoll und betrifft keinen Test.

## 10. Kleinigkeiten

- `w03_11` heißt „Faltplan“ (vorher „Lampion“, doppelt mit einer Karte). In w03_13_01 ist ein
  Stachel entfernt (`#####U.^#` → `#####U.##`, Falle bleibt unlösbar, 1103 → 954 Zustände).
- Die Level-Blöcke in `plans/w03.txt` stehen nicht in Nummernfolge (`w03_10` nach `w03_06`).
- In Teil 4 umgebaut, um W6 und G1 zu halten: w04_11_02 (neu), w04_05_02 (par 2 → 3), w04_06_03
  (Falle besser, Teich entfernt). Commit `7f598da`.
- Bilder neu in Teil 4: `boss_w1` bis `boss_w4` (erster Raum des Abschlusslevels jeder Welt),
  `raum_w03_08_01`, `raum_w04_07_01`, `raum_w04_09_01` (ganze Räume mit echter Grafik).
  Weltkarte: `weltkarte.png`, `weltkarte_gesperrt.png`. Je Mechanik: Dateinamen nach Mechanik.
