# Offen

Stand: Runde 4, Lauf E abgenommen, **Lauf F begonnen und nicht fertig**
(27.11.2026), Branch `redo/rooms`. Hier steht nur, was wirklich offen ist.
Erledigtes steht in `REBUILD_LOG.md`, Begründungen in `DECISIONS.md`.

## Lauf F: 90 von 123 Räumen fehlen

Gebaut und über Touch-Ereignisse durchgespielt sind Welt 1, Level 1 bis 11
(33 Räume). Es fehlen:

1. **Welt 1 fertig machen (8 Räume).** Abschlusslevel `w01_12` (5 Räume, alle
   Mechaniken der Welt, vorgemerkte Besonderheit: Reichweite 2), Bonuslevel
   `w01_13` (3 Räume), der geheime Ausgang `X` in einem normalen Level.
2. **Selbstkritik Welt 1 (F6).** `docs/ROOM_REVIEW_W1.md`: die 6 schwächsten
   Räume benennen und ersetzen. Kandidaten stehen im `REBUILD_LOG.md`.
3. **Welt 2 Wüste (41 Räume)** und **Welt 3 Schreibtisch (41 Räume)**, jeweils
   mit Selbstkritik. Ideen aus dem Bestand: `ROOM_POOL.md`, Abschnitt „Was
   daraus folgt“.
4. **Abnahme:** `check_rooms.py` ohne `--partial` grün, `LEVELS.md` neu
   erzeugen.

Im Spiel gibt es deshalb im Moment nur eine Welt mit 11 Leveln. Die
Weltauswahl zeigt eine einzige Karte.

**Bekannte Schwäche der fertigen Räume:** Viele sind „Kasten mit einem
Element“ und sehen sich ähnlich, auch wenn die Aufgabe verschieden ist
(`room_lab.py` zeigt den ähnlichsten Raum an). Die Duplikatregel ist erfüllt;
ob Welt 1 beim Spielen abwechslungsreich WIRKT, ist nicht belegt.

## Lauf G: nicht begonnen

Weltkarte als Pfad, Abschlussmoment, Skins, Feinschliff der Texte, APK. Bis
dahin führt „Weiter“ im Level-Ende in die alte Level-Auswahl, und ein
gefundener geheimer Ausgang wird gespeichert, aber nirgends angezeigt.

## Nicht am Gerät geprüft

Alles ist über echte Touch-Ereignisse maschinell geprüft, aber kein Mensch
hat es am Handy gespielt. Seit Lauf E gibt es **kein neues APK**. Unsicher
bin ich bei:

- **Tempo.** Schritt 0,09 s mit Beschleunigung auf 0,058 s, Kamerafahrt
  0,35 s, 1,7-fach bei vorgemerkter Eingabe.
- **Gesten-Hinweise.** Ob der wandernde Ring als „zieh hier“ gelesen wird,
  weiß ich nicht. Davon hängt ab, ob Level 2 ohne Text funktioniert.
- **Undo neben Restart.** Beide unten, 24 px Abstand.
- **Haptik.** Dauern (10 bis 45 ms) sind geschätzt. Die lokale
  `export_presets.cfg` ist nicht versioniert und braucht
  `permissions/vibrate=true` wie die Vorlage.
- **Raum-Punkte oben.** Klein und nahe an der Statusleiste.
- **Tintenspritzer am geheimen Ausgang.** Noch in keinem echten Raum zu sehen.

## Kiki muss liefern

- **Ton.** 20 Slots, alle leer: `SOUND_SLOTS.md`.
- **Grafik.** Unverändert `ART_INVENTORY.md`. Die Weltkarten-Bilder entfallen
  mit Lauf G.

## Bekannte Schwächen im Code

- `touch_aspect_test.gd` läuft nur mit Fenster, nicht headless.
- Es gibt kein Redo.
- Wird ein Level mitten im Durchgang über das Menü verlassen, bleibt der
  Checkpoint bestehen. Von Raum 1 beginnt es erst wieder nach dem Abschluss
  und „Nochmal“. Die Karte in Lauf G braucht dafür eine Entscheidung.
- Die Level-Auswahl stammt aus Runde 3 (Raster aus Kacheln) und zeigt die
  drei Sterne nur als Anzahl.
- `FINISHING.md`, `GESTURE_TEST.md`, `TOUCH_TEST.md`, `QUIRK_MAPPING.md` und
  `INVENTORY.md` sind Protokolle früherer Runden und beschreiben nicht den
  heutigen Stand.
