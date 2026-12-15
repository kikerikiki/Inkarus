# Lauf W1, D: Ruckeln beim Werfen, Messung vorher und nachher

Stand vorher: c938fa1 (eigener Worktree). Stand nachher: dieser Zweig. Messskript `tools/dev/w1_bogen_messung.gd`,
Tabelle mit `tools/dev/w1_bogen_tabelle.py`. Je Raum jeder mögliche Wurf aus dem Anfangszustand, geworfen, sobald
die Pläne bereit sind (vorher: nach 120 Bildern, wie das Vorwärmen es verlangte). Werte: größtes Bild über alle Würfe
des Raums, in Klammern die Läufe einzeln. Die teuersten Würfe aus `docs/screenshots/t8/b2/boegen.md` (Radiergummi-
und Stachelbahnen, schräge Beulen) kommen in diesen Räumen alle vor, besonders w03_12_03 Wurf (5,4).

## 1. Echte CPU-Zeit je Bild (ohne Anzeige, `--headless --fixed-fps 60`, je 2 Läufe)

Hier gibt es kein Warten auf die Anzeige; die Zeit zwischen zwei Bildern ist die Rechenzeit.

| Raum | Würfe | ganzes Bild vorher (ms) | ganzes Bild nachher (ms) | Planung vorher (ms, größter einzelner Plan im Wurf) | Planung nachher (ms, größte Rechenzeit je Bild)|
|---|---|---|---|---|---|
| w01_06_01 | 7 | 6.7 (6.7/6.7) | 7.4 (7.2/7.4) | 0.3 (0.3/0.3) | 1.1 (1.1/0.6) |
| w01_06_02 | 4 | 3.4 (3.4/2.6) | 3.0 (3.0/3.0) | 0.2 (0.2/0.2) | 0.7 (0.7/0.6) |
| w01_06_03 | 10 | 7.5 (6.3/7.5) | 11.0 (11.0/6.8) | 0.4 (0.4/0.3) | 0.7 (0.7/0.6) |
| w02_03_01 | 5 | 13.7 (13.7/13.7) | 16.7 (16.7/14.2) | 2.1 (1.5/2.1) | 1.2 (1.2/1.2) |
| w02_03_02 | 6 | 14.1 (13.7/14.1) | 18.7 (18.7/15.6) | 0.1 (0.1/0.1) | 1.0 (1.0/0.6) |
| w02_03_03 | 2 | 16.7 (16.7/16.7) | 19.4 (19.4/13.9) | 0.2 (0.2/0.1) | 0.5 (0.5/0.5) |
| w03_12_03 | 7 | 22.4 (22.4/19.7) | 10.1 (6.5/10.1) | 19.6 (19.6/18.4) | 2.0 (2.0/2.0) |

Zeit, bis nach dem Betreten alle Pläne bereit sind, und nach einem Zug (Fenster, Mittel der Läufe):

| Raum | nach Betreten (Bilder / ms) | nach einem Zug (Bilder / ms) |
|---|---|---|
| w01_06_01 | 38 / 23 | 14 / 10 |
| w01_06_02 | 27 / 4 | 22 / 3 |
| w01_06_03 | 30 / 7 | 6 / 1 |
| w02_03_01 | 27 / 10 | 25 / 23 |
| w02_03_02 | 26 / 5 | 23 / 2 |
| w02_03_03 | 26 / 11 | 25 / 6 |
| w03_12_03 | 40 / 41 | 23 / 4 |

Wurf im ersten Bild nach dem Betreten (alter Bogen, weil Plan noch nicht fertig):

| Raum | Würfe | davon alter Bogen (offen) | ausgewichen / frei / bleibt |
|---|---|---|---|
| w01_06_01 | 7 | 7 | 0 / 0 / 0 |
| w01_06_02 | 4 | 4 | 0 / 0 / 0 |
| w01_06_03 | 10 | 10 | 0 / 0 / 0 |
| w02_03_01 | 5 | 5 | 0 / 0 / 0 |
| w02_03_02 | 6 | 6 | 0 / 0 / 0 |
| w02_03_03 | 2 | 2 | 0 / 0 / 0 |
| w03_12_03 | 7 | 7 | 0 / 0 / 0 |
| gesamt | 41 | 41 | |

Lesart:
- w03_12_03 ist der Raum mit dem teuren Plan (schlechtester Einzelplan 19,6 ms vorher). Nachher kein Bild über
  etwa 10 ms, die Planung höchstens 2,0 ms je Bild. Dort ist die Besserung gemessen.
- In den übrigen Räumen kostete die Planung schon vorher nur 0,1 bis 2 ms. Das ganze Bild schwankt dort von Lauf zu
  Lauf um 3 bis 5 ms (zum Beispiel w02_03_02 nachher 18,7 und 15,6, w02_03_03 19,4 und 13,9). Aus diesen Zahlen lässt sich
  weder Besserung noch Verschlechterung ablesen; das größte Bild ist dort nicht die Planung. Die ersten zehn Bilder
  eines Wurfs sind in beiden Ständen unter 2 ms (siehe `kopf` in den Messdateien).
- Spalte Planung nachher: größte Zeit, die die Vorplanung in einem Bild brauchte (Auflage: höchstens 2 ms). Sie liegt
  in jedem Lauf bei 0,4 bis 2,0 ms, ein einzelner Schritt kann das Budget um etwa einen Schritt (bis 1,8 ms) überschreiten.

## 2. Im Fenster (Vulkan, mehrere Läufe: vorher 2, nachher 2)

| Raum | Würfe | ganzes Bild vorher (ms) | ganzes Bild nachher (ms) | Planung vorher (ms, größter einzelner Plan im Wurf) | Planung nachher (ms, größte Rechenzeit je Bild)|
|---|---|---|---|---|---|
| w01_06_01 | 7 | 28.9 (23.6/28.9) | 23.2 (22.0/23.2) | 1.0 (1.0/0.4) | 0.8 (0.6/0.8) |
| w01_06_02 | 4 | 25.6 (23.2/25.6) | 23.1 (23.1/23.0) | 0.5 (0.5/0.4) | 0.7 (0.7/0.6) |
| w01_06_03 | 10 | 26.7 (26.7/25.2) | 23.9 (23.9/23.4) | 0.5 (0.5/0.5) | 0.8 (0.8/0.5) |
| w02_03_01 | 5 | 26.4 (26.4/23.2) | 29.4 (29.4/23.5) | 1.8 (1.6/1.8) | 0.7 (0.7/0.6) |
| w02_03_02 | 6 | 26.9 (26.9/23.3) | 26.4 (26.4/24.3) | 0.1 (0.1/0.1) | 0.8 (0.8/0.7) |
| w02_03_03 | 2 | 26.0 (26.0/22.1) | 26.8 (26.1/26.8) | 0.2 (0.2/0.2) | 0.5 (0.4/0.5) |
| w03_12_03 | 7 | 25.1 (22.7/25.1) | 27.5 (23.5/27.5) | 19.2 (19.2/17.8) | 2.0 (1.7/2.0) |

Zeit, bis nach dem Betreten alle Pläne bereit sind, und nach einem Zug (Fenster, Mittel der Läufe):

| Raum | nach Betreten (Bilder / ms) | nach einem Zug (Bilder / ms) |
|---|---|---|
| w01_06_01 | 130 / 2154 | 70 / 1162 |
| w01_06_02 | 66 / 1071 | 96 / 1601 |
| w01_06_03 | 109 / 1790 | 88 / 1464 |
| w02_03_01 | 72 / 1178 | 73 / 1228 |
| w02_03_02 | 62 / 1007 | 64 / 1076 |
| w02_03_03 | 98 / 1616 | 73 / 1222 |
| w03_12_03 | 83 / 1351 | 85 / 1416 |

Wurf im ersten Bild nach dem Betreten (alter Bogen, weil Plan noch nicht fertig):

| Raum | Würfe | davon alter Bogen (offen) | ausgewichen / frei / bleibt |
|---|---|---|---|
| w01_06_01 | 7 | 7 | 0 / 0 / 0 |
| w01_06_02 | 4 | 4 | 0 / 0 / 0 |
| w01_06_03 | 10 | 10 | 0 / 0 / 0 |
| w02_03_01 | 5 | 5 | 0 / 0 / 0 |
| w02_03_02 | 6 | 6 | 0 / 0 / 0 |
| w02_03_03 | 2 | 2 | 0 / 0 / 0 |
| w03_12_03 | 7 | 7 | 0 / 0 / 0 |
| gesamt | 41 | 41 | |

Lesart (ehrlich): Im Fenster läuft jedes Bild auf diesem Rechner mit etwa 20 bis 21 ms Takt (aus den Messdateien: auch
Bilder ohne jede Planung brauchen so lange; vermutlich Bildschirmtakt oder Grafikkarte, nicht geklärt). Eine
Planspitze von 19 ms (vorher w03_12_03) geht darin teilweise unter und taucht als 25 ms statt 40 ms auf. Die Spalte
„ganzes Bild“ im Fenster ist daher nur ein grober Beleg; die CPU-Tabelle oben trennt besser. Ob es sich auf einem
Handy anders anfühlt, ist nicht geprüft.

## 3. Wie oft käme noch der alte Bogen

Die Zahlen „Wurf im ersten Bild nach dem Betreten“ oben (headless und Fenster): 41 von 41 Würfen fliegen den alten
Bogen, wenn man im allerersten Bild wirft (das Spiel wartet nie). Das ist nur dort sichtbar, wo der Plan wirklich
ausweichen würde: bei fertigen Plänen gibt es in diesen 41 Würfen nur 2 mit Beule oder Rest (w02_03_01 und w03_12_03,
je einer); alle anderen sind „frei“ und sehen mit altem und neuem Bogen gleich aus. Bis alle Pläne bereit sind, dauern
es nach dem Betreten 26 bis 40 Bilder (0,4 bis 0,7 s bei 60 Bildern; im Fenster 1,0 bis 2,2 s), nach einem Zug 6 bis 25
Bilder (im Fenster 1,1 bis 1,6 s). Bei einem Zug im Lauf ist es meist schneller, weil die Pläne der letzten drei
Zustände im Speicher bleiben.

## 4. Gleiches Ergebnis wie T8

`tools/dev/t8_bogen_scan.gd` (jetzt mit der Beule je Bahn im Datensatz) lief auf c938fa1 und auf diesem Stand mit
Obergrenze 150 Zuständen je Raum in w03_12_03, w01_06_01, w01_06_03, w02_03_01, w03_09_02, w03_11_01: 876 Bahnen
(625 frei, 197 unverändert, 37 ausgewichen, 17 bleibt). Alle Datensätze sind Zeichen für Zeichen gleich, auch die 37
Beulen mit allen Kommazahlen (nur die Rechenzeit `us` ist ausgenommen). `w1_bogen_vorplan_test.gd` prüft zusätzlich,
dass jeder Plan aus dem Speicher dem am Stück neu gerechneten gleicht und dass Zeitscheiben (100 bis 250 us) dasselbe
ergeben wie `plan` am Stück.

Nicht gleich ist nur der Anfang eines Wurfs: geplant wird von der Hand Inkys in Ruhe (bis etwa 2 px neben der Hand
mitten im Umdrehen). Gegen T8 ist das bewusst anders (siehe decisions.md A2).
