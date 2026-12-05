# Bericht Lauf E: Grafik aus dem Spieltest

Branch `redo/rooms`, Auftrag `docs/auftraege/origami_tusche/lauf_e/AUFTRAG_LAUF_E.md`.
Geändert wurde nur die Darstellung, Regeln und Räume sind unverändert. Die Entscheidungen
stehen in `docs/DECISIONS.md`, Abschnitt „Lauf E“. Alle Bilder liegen in
`docs/screenshots/lauf_e/`.

## Was umgesetzt ist

1. **Ausgang:** Der Streifen `ausgang` ist in allen vier Welten die Tür, ohne Pfeile.
   - Das Leuchten aus dem Code hinter der Tür ist weg.
   - Der kurze Tintenring beim „Raum geschafft“ bleibt. Er ist eine Rückmeldung, kein
     Leuchtkranz.
   - Der geheime Ausgang ist unverändert.
   - Bilder: `ausgang_w1` bis `ausgang_w4`.
2. **Pinselstriche:**
   - **Strich:** Er wird unbeschnitten gezeichnet. Die Trittkante (Zeile 9) liegt auf der
     Zelloberkante, Inky und Echos stehen bündig darauf. Ein Strich über eine Zelle nimmt
     nur das Endbild, nach links wird gespiegelt.
   - **Ansatz:** Er liegt über dem Echo. Das Aufziehen dauert 0,25 s, erst der Ansatz,
     dann die Zellen der Reihe nach.
   - **Sockel:** Ein Echo im Pinselpunkt steht auf dem Sockelstrich (Zeile 134), auch über
     Luft.
   - **Leiter:** Der Tusche-Bambushalm ersetzt die Tuscheleiter.
   - **Vorschau:** Beim Zielen dieselben Bilder halb durchsichtig, bei nassem Echo
     schwächer.
   - Bilder:
     - `strich_waagerecht`, `strich_links`, `strich_eine_zelle`
     - `strich_hoch`, `strich_hoch_inky`
     - `strich_luft`, `strich_luft_aufziehen` (mitten im Aufziehen)
     - `strich_vorschau`, `strich_hoch_vorschau`
     - `leiter_neben_bambus`: Tuscheleiter neben echtem Bambus, gut zu unterscheiden.
3. **Lichtkegel:** oben, Mitte gekachelt, unten mit Lichtfleck. Bei nur einer
   beleuchteten Zelle nur „unten“.
   - Normal überblendet, hinter Inky, Echos und Objekten.
   - Abweichung: Das obere Stück beginnt direkt unter dem Schirm und ist auf 1,31 gestreckt.
     Sonst bliebe unter der Laterne eine Lücke von einem Drittel Zelle.
   - Bilder: `lichtkegel_w4`, `lichtkegel_w1`, `lichtkegel_eine_zelle`.
4. **Fächer und Wind:**
   - **Fächer:** fächelt mit 6 Bildern, bläst nach links und wird für rechts gespiegelt. Er
     liegt ganz in seiner Zelle.
   - **Windwellen:** Sie ersetzen die Pfeile in allen Welten. Alle 0,4 bis 0,9 s entsteht
     eine Welle, zieht 1,5 Zellen weit, höchstens 6 zugleich. 55 % starten vor dem Fächer.
   - **Wind-Karten:** Statt der Pfeile tragen sie Wellen.
   - **Kopfzeile:** „Wind nach rechts / links“ statt „Wind →“. Das stand nicht im
     Auftrag, folgt aber aus „keine Pfeile mehr“.
   - Bilder:
     - `faecher_rechts`, `faecher_links`
     - `windwellen_w1`, `windwellen_w2_links`
     - `karte_wind_rechts`, `karte_wind_links`
     - die drei Windräume von Welt 3 im ganzen Bild: `windraum_w03_09_01` bis `03`.
       Abgeschnitten wird der Fächer nirgends.
5. **Nass-Anzeige:** Das Schildchen sitzt mittig über dem Kopf, mit schwarzen Tropfen.
   - Bild 1 heißt noch zwei Aktionen, Bild 2 noch eine. Bei mehr Aktionen und „dauernass“
     bleibt es bei zwei Tropfen.
   - Beim Trocknen erscheint 0,3 s lang Bild 3, dann ist es weg.
   - Die Tropfenreihe im Kopf ist unverändert.
   - Bild: `nass_anzeige_folge` (2, 1, Trocknen bei 0,1/0,2/0,3 s, weg, trocken).
6. **Klebestreifen:** Jede Hinweiskarte im Raum bekommt einen zufälligen Streifen, mittig
   an der Oberkante. Die Karte fällt in 0,12 s von 1,06 auf 1 ein, der Streifen kommt in
   den letzten 0,05 s dazu.
   - Bilder: `karte_mit_klebestreifen`, `karte_klebt_folge`.
7. **Block und Brocken:** `schiebeblock` und `brocken` gelten in allen Welten. Welt 1 und 2
   zeichneten schon aus denselben Streifen.
   - Fällt einer ins Wasser, verschwindet sein Bild sofort, und `aufloesen` läuft an der
     Wasserzelle ab. Die Übergangslösung aus Lauf D ist weg.
   - Die Erklärkarten `block.png` und `boulder.png` sind aus den neuen Streifen
     zusammengesetzt (`tools/dev/compose_note_cards.py`). Das Titelbild zeigt keine Kiste.
   - Bilder: `block_brocken_w1`, `block_brocken_w4`, `block_aufloesen_folge`,
     `brocken_aufloesen_folge`.
8. **Bambus-Hintergrund:** Die mittlere Ebene von Welt 4 ist getauscht, mit gleicher Größe
   und Parallaxe, ohne Codeänderung.
   - Bilder: `w4_raum_bambus`, `levelauswahl_w4`.
9. **Frosch-Karte:** `frosch_aufprall` zeigt jetzt das gelieferte Bild statt des
   Platzhalters.
   - Bild: `karte_frosch_aufprall`.

## Was nicht passt oder im Raum schlecht aussieht

- **Lichtkegel blass:** Auf hellem Papier sieht man schwerer als beim alten Goldrechteck,
  wie weit das Licht reicht. Das liegt am Bild, ein Leuchten aus dem Code habe ich nicht
  dazugegeben.
- **Wind wirkt spärlich:** Bei einer Welle alle 0,4 bis 0,9 s, die 0,67 s lebt, ist meist
  nur eine zu sehen. Die Grenze von sechs wird nie erreicht. Wind der Stärke 2 sieht aus
  wie Stärke 1, der Auftrag nennt dafür kein Tempo.
  Vorschlag: kürzerer Abstand, oder die Stärke bestimmt die Zahl der Wellen.
- **Ansatz beim Strich nach oben:** Er liest sich wie eine gebogene Klinge rechts über dem
  Echo (`strich_hoch`). Damit er überhaupt zum Halm zeigt, ist er gedreht und um 17/144
  Zelle verschoben.
  Vorschlag: ein eigenes Ansatzbild für „hoch“.
- **Klebestreifen und Kopfzeile:** Der Streifen ragt 18 px über die Karte und berührt den
  unteren Rand der Kopfzeile. Die Karte sieht dann aus, als klebe sie an der Kopfzeile.
  Die Tropfen verdeckt er nicht. Auf cremefarbenem Papier ist er dezent.
- **Fächer am Rand:** In den Räumen mit 10 Spalten sitzt der Fächer bündig am
  Bildschirmrand, in der Randspalte über der Wand, ist aber nicht abgeschnitten
  (`windraum_w03_09_01`).
- **Auflösen:** Das erste Bild des Streifens liegt größtenteils über der Wasserlinie, die
  Pfütze am Ende liegt richtig auf dem Wasser.
- **Inky in Welt 4:** In den Bildern wirkt er gräulich, fast wie ein Echo. Das kommt nicht
  aus Lauf E, ist aber in den Strichbildern sichtbar.

## Tests und Export

- Grün:
  - Parität, `verify_all`, `check_rooms` (0 Fehler, 16 Warnungen wie in Lauf D).
  - Godot-Tests: `smoke_test`, `flow_test`, `room_flow_test`, `gesture_test`,
    `tap_path_test`, `story_test`, `death_test`, `safe_area_test` (2992 Prüfungen),
    `worlds_test`, `new_rules_test`, `new_view_test`, `facing_test`, `boulder_test`,
    `echo_anim_test`.
  - Nachspielen: `replay_all` (164 Räume), `parked_replay` (41), `playthrough_all`
    (52 Level, 3625 Aktionen über Eingabe-Ereignisse).
- `scroll_test`: nur die 2 alten Fehler aus Lauf C.
- Keine Prüfung musste geändert werden.
- APK `build/lauf_e.apk` (53,6 MB). Der Stand ist nach `redo/rooms` gepusht, für
  Codemagic (iOS).
- Nicht geprüft:
  - am Gerät,
  - „Bewegung reduzieren“ (Wellen und Einmal-Streifen laufen weiter),
  - andere Skins mit der neuen Nass-Anzeige,
  - der Lichtkegel in echten Lampenräumen (nur Testräume).
