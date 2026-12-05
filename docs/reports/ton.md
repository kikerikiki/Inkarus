# Bericht Ton: Musik und Welt-Klänge

Branch `redo/rooms`, Auftrag `docs/auftraege/ton/AUFTRAG_TON.md`. Entscheidungen:
`docs/DECISIONS.md`, Abschnitt „Ton“. Regeln und Räume sind unberührt (`puzzle_rules.gd`,
`solver.py`, `game/levels/` ohne Änderung). Die Tondateien liegen unverändert in
`game/audio/` und sind nicht normalisiert.

## Was gebaut ist

1. **Musik:** Neuer Autoload `Music` (`scripts/universally/music_player.gd`) mit zwei
   Spielern auf dem eigenen Bus „Musik“ (`game/default_bus_layout.tres`: Master,
   Effekte, Musik). Die Musik ist mit `loop = true` importiert.
   - **Im Spiel:** Musik der Welt im Raum, in der Levelauswahl und auf der Knotenkarte.
     Beim Weltwechsel wird 0,8 s übergeblendet. Beim Raumwechsel in derselben Welt läuft
     sie durch.
   - **Menüs:** Titel, Weltauswahl, Einstellungen und Skins spielen die zuletzt
     gespielte Welt mit −6 dB. Ein neuer Spielstand beginnt mit Welt 1.
   - **Bildfolgen und Abspann:** Musik der Welt mit −6 dB.
   - **Hintergrund:** Ist die App im Hintergrund, pausiert die Musik.
2. **Welt-Klänge:** Zuerst wird `res://audio/sfx/w<Welt>/<slot>.ogg` gesucht, dann
   der allgemeine Ordner.
3. **Einstellungen:**
   - Der Regler „Lautstärke“ heißt jetzt „Effekte“.
   - Neu ist der Regler „Musik“ (0 bis 1, Vorgabe 0,6), gespeichert als
     `settings.music_volume`.
   - Beim Schieben ändert sich die laufende Musik sofort, das ist der Probeton.
4. **Mischung:** Bei den Vorgaben steht die Musik 8 dB unter den Effekten. Bei
   `level_clear` und `world_done` wird sie für die Dauer des Klangs um 6 dB leiser.
5. **Dokumentation und Export:** `docs/SOUND_SLOTS.md` ist nachgezogen. Im APK
   liegen alle 50 Dateien (etwa 3,5 MB).

Die Regeln aus dem Auftrag:
- `step` und `step_up` variieren die Tonhöhe zufällig um ±6 %.
- `scissors` und `bamboo` klingen höchstens einmal je Aktion, 6 dB leiser.
- **Vorrang** `death` > `echo_lost` > `echo_land` > Mechanik > `step`:
  - Fällt mehreres in denselben Moment, klingt nur die höchste Stufe.
  - Nach `death` schweigt alles bis zur nächsten Aktion.
  - Sind alle sechs Stimmen belegt, ersetzt ein neuer Ton nur einen gleichen oder
    niedrigeren.
  - Folge: Landet ein Echo auf einer Platte, klingt nur `echo_land`, nicht `plate`.

Nebenbei korrigiert:
- Ein Block oder Brocken, der verschwindet, spielte `echo_lost`. Im Wasser klingt
  jetzt `dissolve`.
- Ein geworfenes Echo, das verloren geht, war stumm und spielt jetzt `echo_lost`.

## Die 13 neuen Slots

Kein neues Regelereignis war nötig: Die Darstellung erkennt jeden Moment selbst.
Undo, Neustart und Raumaufbau zeichnen ohne Animation und bleiben deshalb stumm.

| Slot | Ereignis |
|---|---|
| `plate` | Platte wird gedrückt oder frei; Waage bewegt sich (ein Ton für beide Schalen) |
| `door` | Tür oder Falltür geht auf oder zu |
| `press` | Presse oder Siegel schlägt zu |
| `frog` | Frosch schleudert Inky, ein Echo oder ein Objekt |
| `frog_bonk` | Flug endet am Hindernis (Aufprall) |
| `scissors` | Schere schnappt, einmal je Aktion, auch bei mehreren Scheren |
| `fold` | Faltboden faltet auf oder zu |
| `ship` | erster Schritt einer Schifffahrt |
| `paper_rip` | Seidenpapier reißt, beim Aufschlag des Wurfs |
| `brush` | ein neuer Strich beginnt (waagerecht und Leiter) |
| `koi` | etwas landet auf dem Koi oder wird abgestreift, nicht bei jedem Koi-Schritt |
| `bamboo` | Bambus wächst um eine Zelle (Regelereignis `bamboo_grow`) |
| `dissolve` | Block oder Brocken löst sich im Wasser auf |

## Was hörbar nicht passen dürfte

Gehört hat niemand: Ich kann nicht hören. Gemessen wurde mit ffmpeg und numpy, die
Dateien blieben unverändert.

- **Schleifennähte:**
  - **Welt 4:** Am wahrscheinlichsten knackt es. In einer ruhigen Flöten- und
    Bordunstelle springt die Naht etwa sechsmal so weit wie die Bewegung ringsum, alle
    53 s.
  - **Welt 3:** Ein sehr harter Einsatz 2 ms nach Beginn klingt bei jedem Durchlauf
    vielleicht wie ein Knacks.
  - **Welt 1:** Leichter Sprung, den ein Toneinsatz wohl verdeckt.
  - **Welt 2:** Kein Knacks, aber die letzte Sekunde ist etwa 9,5 dB leiser als die
    erste: Man hört den Neuanfang.
- **Musik untereinander:** Alle vier Schleifen liegen bei etwa −21,5 dB RMS, also
  gleich laut.
- **Zu leise gegen die Musik:**
  - `dried` (−34 dB RMS) und `scissors` (−25 dB, im Spiel noch −6 dB) liegen auf oder
    unter der Musik, wahrscheinlich unhörbar.
  - `bamboo` ist knapp.
  - Schritte und Menütöne liegen 7 bis 8 dB über der Musik und passen.
- **Welt-Klänge ungleich:** Welt 4 ist 6 bis 8 dB lauter als Welt 2 (zum Beispiel
  `star` −10 gegen −18 dB RMS). In Welt 4 stechen sie heraus, in Welt 2 sind sie leise.
- **Übersteuern:** Die Welt-Klänge haben Spitzen bei etwa −2,5 dBFS. `level_clear`,
  `star` und Musik zusammen kommen nahe an 0 dBFS, auf Master liegt kein Limiter.

Vorschlag: Die Tondateien selbst angleichen (Naht in Welt 4 und 3, `dried`, `scissors`,
Welt-Klänge von Welt 2 und 4). Im Code wollte ich nichts ausgleichen, weil der Auftrag
„fertig ausgesteuert, nicht normalisieren“ sagt.

## Tests und Export

- **Neu:** `tools/dev/sound_test.gd` mit 105 Prüfungen, 0 Fehler. Er prüft:
  - Musik je Welt, Überblenden beim Weltwechsel
  - kein Neustart beim Raum- oder Levelwechsel in derselben Welt
  - Welt-Ordner vor dem allgemeinen Ordner
  - Menüs, Bildfolgen und Abspann mit −6 dB, Regler, Mischung, Ducking, Pause
  - Vorrang, einmal je Aktion
  - Platte, Tür, Presse und Scheren in echten Räumen
- **Alle übrigen Tests grün:** Parität, `verify_all`, `check_rooms`, alle Godot-Tests
  einschließlich `scroll_test`, `replay_all`, `parked_replay`, `playthrough_all`.
- **APK:** `build/ton.apk`, 54,3 MB (56.918.070 Byte), unter dem Ziel von 60 MB.
  - Die Musikdateien sind 612 bis 928 KB groß.
  - Gepusht nach `redo/rooms`.
- **Nicht geprüft:**
  - Hören, am Gerät, Haptik, echtes Pausieren im Hintergrund.
  - Ob `fold`, `ship`, `koi`, `brush`, `paper_rip`, `bamboo`, `frog`, `frog_bonk` und
    `dissolve` wirklich auslösen: Sie sind eingehängt und laufen fehlerfrei durch alle
    Nachspiel-Tests, aber kein Test prüft das Auslösen.
