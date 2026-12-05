# Auftrag Ton: Musik und Welt-Klänge einbauen

Das Spiel hat bisher keine Audio-Dateien und keinen Slot für Musik (`docs/SOUND_SLOTS.md`).
Dieses Paket bringt je Welt eine Musikschleife und vier Welt-Klänge, dazu 17 allgemeine
Effekte und 13 Effekte für Mechaniken. Regeln und Räume
bleiben unberührt. Branch `redo/rooms`, kein Halt dazwischen.

## Was im Paket liegt

| Datei | Inhalt |
|---|---|
| `audio/musik/musik_w1.ogg` | Welt 1 Notizbuch: Kalimba, warmes Pad, leises Bleistiftkratzen. 43,6 s |
| `audio/musik/musik_w2.ogg` | Welt 2 Wüste: Oud, Rahmentrommel, Wind. 50,5 s |
| `audio/musik/musik_w3.ogg` | Welt 3 Origami: Koto im Dreiertakt, Glöckchen, Papierknicke. 40,0 s |
| `audio/musik/musik_w4.ogg` | Welt 4 Tusche: Bambusflöte, tiefer Bordun, Wassertropfen. 53,3 s |
| `audio/sfx/w1` bis `w4` | je `room_clear`, `level_clear`, `star`, `world_done` im Instrument der Welt |

Alle Musikdateien sind nahtlose Schleifen (Anfang und Ende gehen ineinander über) und
gleich laut gemischt. Dateien nach `game/audio/` übernehmen.

## Effekte (allgemein, für alle Welten)

In `audio/sfx/` liegen jetzt alle 17 bisher stummen Slots aus `docs/SOUND_SLOTS.md`:
`step`, `step_up`, `land`, `throw`, `echo_land`, `fill`, `suck`, `push`, `echo_lost`,
`dried`, `reject`, `undo`, `restart`, `death`, `drop`, `secret`, `ui_tap`. Längen wie in
der Slot-Tabelle verlangt (`step` 70 ms, `death` 0,29 s, `suck` 0,18 s). Die Dateien sind
auf ihre Rolle ausgesteuert: Schritte leise, Tod und Presse laut. Nicht normalisieren.

## Effekte für Mechaniken (neue Slots)

Diese 13 Slots gibt es noch nicht. Bitte in `SoundBank` anlegen und an das passende
Regelereignis hängen (`EVENT_SLOTS`). Gibt es das Ereignis nicht, eines ergänzen, ohne
die Regeln zu ändern.

| Slot | Wann |
|---|---|
| `plate` | Eine Platte wird gedrückt oder frei (auch Waage) |
| `door` | Tür oder Falltür geht auf oder zu |
| `press` | Presse oder Siegel schlägt zu |
| `frog` | Frosch schleudert etwas |
| `frog_bonk` | Flug endet am Hindernis |
| `scissors` | Schere schnappt (jede ungerade Aktion). Leise: bei mehreren Scheren nur einmal je Aktion |
| `fold` | Faltboden faltet auf oder zu |
| `ship` | Schiff fährt los |
| `paper_rip` | Seidenpapier reißt |
| `brush` | Ein Strich wird gezogen (waagerecht und Leiter) |
| `koi` | Etwas landet auf dem Koi oder wird abgestreift. Nicht bei jedem Koi-Schritt |
| `bamboo` | Bambus wächst um eine Zelle |
| `dissolve` | Block oder Brocken löst sich im Wasser auf |

Regeln dazu:

- `step` wird bei Laufwegen dicht hintereinander gespielt. Tonhöhe je Schritt zufällig um
  plus/minus 6 Prozent, damit es nicht maschinell klingt. Dasselbe für `step_up`.
- Töne, die jede Aktion kommen können (`scissors`, `bamboo`), höchstens einmal je Aktion
  und 6 dB leiser als die Datei.
- Fällt mehreres in eine Aktion, hat der wichtigste Ton Vorrang: `death` vor allem, dann
  `echo_lost`, `echo_land`, Mechanik, `step`.

## Was zu bauen ist

1. **Musik-Spieler** (Autoload oder in `SoundBank`): eine Schleife je Welt, eigener
   Audio-Bus „Musik“. Import mit `loop = true`.
   - Läuft im Raum, in der Levelauswahl und auf der Knotenkarte der jeweiligen Welt.
   - Weltwechsel: 0,8 s überblenden. Raumwechsel in derselben Welt: Musik läuft durch.
   - Titelbild, Weltauswahl, Einstellungen: Musik der zuletzt gespielten Welt, leiser
     (minus 6 dB). Ganz neuer Spielstand: Welt 1.
   - Bildfolgen und Abspann: Musik der Welt, minus 6 dB.
   - App im Hintergrund: Musik pausiert.
2. **Welt-Klänge:** `SoundBank` sucht einen Slot zuerst unter
   `res://audio/sfx/w<Welt>/<slot>.ogg`, dann wie bisher unter `res://audio/sfx/`. So
   bekommen `room_clear`, `level_clear`, `star` und `world_done` je Welt ihren Klang. Alle anderen Slots kommen aus dem allgemeinen Ordner.
3. **Einstellungen:** Der Lautstärkeregler bleibt für Effekte. Dazu ein zweiter Regler
   „Musik“ (0 bis 1, Vorgabe 0,6) und im Spielstand `settings.music_volume`. Der Probeton
   des Musikreglers ist die laufende Musik.
4. **Mischung:** Musik steht bei Vorgabe rund 8 dB unter den Effekten. Bei `level_clear`
   und `world_done` duckt die Musik für die Dauer des Klangs um 6 dB.
5. `docs/SOUND_SLOTS.md` nachziehen (Musik, Welt-Ordner). Export prüfen: Die Dateien sind
   im APK, Größe nennen.

## Prüfen und Bericht

Ein Test, der prüft: je Welt die richtige Musikdatei, Überblenden beim Weltwechsel, kein
Neustart der Musik beim Raumwechsel, Welt-Ordner vor allgemeinem Ordner. Alle übrigen
Tests grün. APK bauen, nach `redo/rooms` pushen (freigegeben).

Im Bericht eine Tabelle Slot → Ereignis für alle 13 neuen Slots.

Bericht kurz: was gebaut ist, was hörbar nicht passt (Knackser an der Schleifennaht,
zu laut, zu leise gegen Effekte), APK-Größe. Dann Halt.
