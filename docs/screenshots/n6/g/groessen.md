# Größentabelle Strang G (Release arm64, Standard-Template, nach jedem Punkt gebaut)

| Punkt | MB vorher | MB nachher | Änderung |
|---|---:|---:|---:|
| Start (N5-Stand) | | 105,35 | |
| 1 Story-Videos (20 Stück, 8,0 statt 20,1 MB) | 105,35 | 93,2 (1) | -12,1 |
| 2 Titel (Intro, Schleife, Standbild) | 93,2 | 90,64 | -2,6 |
| 3 Musik (7 Stücke geliefert, 4 Welt-Schleifen Vorbis q2) | 90,64 | 86,90 | -3,7 |
| 4 Inky-Blätter | | | Strang K, nach dem Zusammenführen |
| 5 Welt-Icons halbe Auflösung | 86,90 | 78,03 | -8,9 |
| 6 vorzeichnung.png (7,59 -> 0,33 MB in der APK) | 78,03 | 70,77 | -7,3 |
| 7 Texturen über 300 KB (Lossy-WebP, ohne Mipmaps) | 70,77 | 67,98 | -2,8 |
| 4.5 tusche_bahnen/borsten ausgeschlossen | 67,98 | 67,97 | -0,005 |

(1) Punkte 1 und 2 wurden in einem Bau gemessen (90,64); die Aufteilung folgt aus den gepackten Größen
(Videos 20,08 -> 7,98 MB, Titel inkl. Standbild-Import 4,57 -> 1,97 MB).
Ohne Punkt 4 (Strang K) und 8 (Engine-Template) endet Strang G bei 67,97 MB.
