# Bericht Lauf F: Nacharbeit zu Lauf D und E

Branch `redo/rooms`, Auftrag `docs/auftraege/origami_tusche/lauf_f/AUFTRAG_LAUF_F.md`.
Entscheidungen: `docs/DECISIONS.md`, Abschnitt „Lauf F“. Bilder: `docs/screenshots/lauf_f/`.

## Was 1.2 an den Räumen geändert hat

- **Lösungen, par, Länge, Falle:** nichts.
- **Zustände:** w03_06_01 262 → 254, w03_06_02 148 → 149, w03_13_03 932 → 924.
- **Wo die Regel steckt:** Die Ecken prüft `frog_path` in beiden Regeldateien.
  - Erster Schritt: Ecken `(P.x+fd, P.y)` und `(P.x, P.y-1)`.
  - Letzter Schritt: Ecken `(P.x+3fd, P.y-1)` und `(P.x+2fd, P.y)`.
  - Sind beide fest, endet der Flug vor dem Schritt.
  - „Fest“ heißt hier dasselbe wie bei der Sichtlinie, Echo und Block zählen mit.
- **Prüfungen:** 7 Regelfälle, Paritätsraum `par_frog_corner`, Parität grün.

Weiter in Teil 1:

- **1.3:** F1 prüft nur Flüge bis mindestens zur zweiten Bahnzelle.
  - Der Frosch kommt nicht zurück nach w03_12_03.
  - Der alte Raum hätte 19 Züge (R2).
  - Im jetzigen Raum bliebe mit Frosch die Lösung gleich, nur die Zustände stiegen
    (384 → 825).
- **1.4:** W6 ist eine Warnung. Sie schlägt derzeit nicht an.
- **1.6:** Nichts geändert, wie entschieden.

## Welche Füllungen aus 3.4 zurückgenommen sind (1.5)

- **Umfang:** Lauf D 3.4 hat 31 Zellen in 20 Räumen gefüllt, nicht 31 Räume.
- **Regel:** Eine Füllung bleibt nur, wenn sie höchstens eine offene Seite hat. Das
  heißt geschlossene Tasche oder Nische am Rand.
- **Zurückgenommen:** 22 Zellen in 12 Räumen:
  - w01_03_02, w01_09_02 (beide Kerben in der Decke)
  - w02_05_01, w02_09_01, w02_09_02, w02_12_05
  - w03_06_02, w03_11_01, w03_12_05
  - w04_04_01, w04_11_01, w04_12_02
- **Behalten:**
  - w01_06_02, w01_13_01
  - w03_06_01, w03_08_03, w03_09_02, w03_12_03, w03_13_02
  - w04_09_03
- **Zahlen danach:** Lösung, par, Falle und Zustände sind in allen 12 Räumen wie
  vorher.
- **Bilder:** Alle 20 Räume habe ich am Bild angesehen, Übersicht in
  `raeume/fuellungen_1.jpg` und `fuellungen_2.jpg`. Einzeln: `raeume/w01_09_02.png`,
  Decke wieder glatt.

## Ursache von 2.6 (Inky grau)

- **Ursache:** Nicht Welt 4, sondern Inkys Tintenblässe (`_ink_alpha_base`).
  - Die Strichbilder aus Lauf E zeigten Welt 4 mit Tinte 3 und zwei geworfenen
    Echos.
  - Dabei stand Inky auf Alpha 0,6. Halb durchsichtiges Schwarz auf hellem Papier
    ist so grau wie das trockene Echo.
  - Bei gleicher Tinte ist Inky in Welt 1 und Welt 4 gleich dunkel.
- **Änderung:** Solange Tinte übrig ist, blasst Inky nur noch bis 0,7 ab, vorher bis
  0,4.
  - Ohne Tinte bleibt es bei 0,26 (R2).
  - Das ist eine Änderung an der Tintenanzeige, bitte so abnehmen.
- **Messung:** Grauwert von Inky 70, trockenes Echo 116 (Welt 4) und 129 (Welt 1).
- **Bilder:** `inky_neben_echo.png` (Welt 1 und Welt 4, volle und knappe Tinte),
  `strich_inky_w1_w4.png`.

## Übriges aus Teil 2 und 3

- **2.1 Lichtkegel:** Das Bild ist getauscht, kein Code geändert.
  - Geprüft in den Lampenräumen w04_05_01, w04_05_02 und w04_12_03.
  - Bilder: `licht_*`, am deutlichsten `licht_w04_12_03_nah`.
- **2.2 Ansatz nach oben:** Es gibt ein eigenes Bild. Der Strich zieht aus dem Kopf
  des Echos in den Halm, nach unten gespiegelt.
  - Bilder: `hoch_echo_nah`, `hoch_aufziehen`, `hoch_raum`, `hoch_inky`,
    `ansatz_runter`.
- **2.3 Auflösen:** Das Bild ist getauscht, das erste Bild liegt im Wasser.
  - Bilder: `block_aufloesen_folge_w1`, `brocken_aufloesen_folge_w1`.
- **2.4 Wind:** Takt, Weg und Obergrenzen wie bestellt, nie in Kopfzeile oder Karte.
  - **Abweichung:** Eine Welle lebt 1,1 s statt 0,67 s, sonst griffen die
    Obergrenzen nie, und Stärke 2 sah aus wie Stärke 1.
  - Im Mittel sind jetzt bei Stärke 1 etwa 4 Wellen zu sehen, bei Stärke 2
    etwa 8.
  - Kein echter Raum hat Stärke 2. Die Bilder dafür kommen aus Kopien mit
    `wind: 2`.
  - Bilder: `wind1_*`, `wind2_*`, `wind_karte_w02_04_01`.
- **2.5 Klebestreifen:** Die Karte rückt 26 px tiefer, 12,8 px bleiben frei, in
  allen Safe-Area-Fällen.
  - `safe_area_test` prüft das jetzt.
  - Bilder: `karte_unter_kopfzeile_w1`, `_w4`, `_notch`.
- **2.7 Bewegung reduzieren:** Keine Wellen, Fächer und Wirbel stehen still, auch
  beim Umschalten im Raum. Einmal-Streifen laufen weiter.
  - Prüfung in `new_view_test`.
  - Bild: `ruhig_w03_09_01`.
- **3.1 `scroll_test`:** Der Test war falsch, nicht das Spiel.
  - Er zählte Bilder ohne feste Bildrate, jetzt misst er Spielzeit.
  - Die Übergänge sind absichtlich gleich lang (0,7 s).
- **3.2 w03_13_03 neu:**
  - Die Platte liegt unter der Landung. Das untere der zwei geworfenen Echos hält
    sie, und der Boden vor dem Ausgang öffnet sich.
  - Unter dem Ausgang ist jetzt Wand.
  - Lösung `T1,2 T1,2 L R S4,4 R R R`, par 2, Länge 8, Falle „unlösbar“, alles wie
    vorher.
  - Zustände 924 → 1068.
  - Neue Prüfung F2 in `check_rooms` (Fehler): betrifft nur Räume mit
    `fold: inverse`, sonst keinen.
  - Bild: `raeume/w03_13_03.png`.
- **3.3 Texte:** Die zehn Räume, die Lauf D neu gebaut oder umgebaut hat, habe ich
  Zug für Zug nachgespielt. Die Texte stimmen, die Karten haben höchstens 12 Wörter
  (T1).

## Tests und Abgabe

- Alles grün:
  - Parität, `test_new_rules` (344), `verify_all`, `check_rooms` (0 Fehler,
    16 Warnungen)
  - alle 15 Godot-Tests, auch `scroll_test` (wiederholt grün, auch mit fester
    Bildrate)
  - `replay_all` (164), `parked_replay` (41), `playthrough_all` (52 Level)
- `tap_path_test`: Der Fall „rechts neben der Platte“ prüft jetzt im neuen
  w03_13_03 den Tipp über den offenen Faltboden.
- APK `build/lauf_f.apk` (53,6 MB). Gepusht nach `redo/rooms`.
- Abgabe-Zip `handoff/lauf_f.zip`:
  - Bericht und Bilder
  - `tools/solver/solver.py`, `tools/dev/solutions.json`
  - alle 164 Raumdateien

## Was offen bleibt

- **Lichtkegel:** Die helle Kante liest sich schwächer, wo der Kegel am Raumboden
  oder hinter einem Echo endet.
- **Ansatz nach oben:** In hohen Räumen ist er auf dem Bildschirm klein. Beim Zielen
  verdecken ihn Zielring und Pinselmarke.
- **Inky:** Bei 0,7 liest er sich nach dem ersten Wurf dunkelgrau, nicht tiefschwarz.
  - Ganz schwarz geht nur, wenn die Tinte nicht mehr über Inkys Alpha angezeigt
    wird.
  - Das wäre eine Entscheidung der Regie.
- **Auflösen:** Der Fleck liegt vor dem Wasser, nicht dahinter wie der Koi.
- **Karte bei Kerbe:** Mit Kerbe (Notch) hängt die Karte über den oberen
  Raumrahmen, wie vorher.
- **Fächer in w03_09_01:** Er sitzt in der rechten Außenwand (Platzierung aus
  Lauf E).
- **Nicht geprüft:**
  - am Gerät
  - Wind der Stärke 2 in einem echten Raum (es gibt keinen)
  - die neue Tintenblässe mit anderen Skins
