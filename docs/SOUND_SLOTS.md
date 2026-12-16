# Ton-Slots

Seit dem Ton-Auftrag (Dez. 2026, `docs/auftraege/ton/AUFTRAG_TON.md`) liegen
Dateien für alle Slots außer `title_*` und `scroll_meet` vor, dazu eine
Musikschleife je Welt. `SoundBank` (Autoload,
`game/scripts/universally/sound_bank.gd`) kennt die Slots unten und spielt
eine Datei, sobald sie existiert. Leere Slots bleiben stumm. Die Musik spielt
der Autoload `Music` (`game/scripts/universally/music_player.gd`).

## So liefert Kiki einen Ton

1. Datei als `game/audio/sfx/<slot>.ogg` ablegen (oder `.wav`). Der Dateiname
   ist exakt der Slot-Name aus der Tabelle. Soll eine Welt einen eigenen Klang
   haben: `game/audio/sfx/w<Welt>/<slot>.ogg`. SoundBank sucht zuerst im
   Welt-Ordner der laufenden Welt, dann im allgemeinen Ordner. Heute haben
   `room_clear`, `level_clear`, `star` und `world_done` in Welt 1, 2, 3 und 5
   einen eigenen Klang (`w1`, `w2`, `w3`, `w5`) und keinen allgemeinen; alle
   anderen Slots kommen aus dem allgemeinen Ordner. Welt 4 (Regen) hat noch
   keinen Ordner `w4`: Dort kommen alle Slots aus dem allgemeinen Ordner, die
   vier genannten sind in Welt 4 also stumm, bis es `sfx/w4/` gibt (oder
   allgemeine Dateien dieser Slots).
2. Godot einmal öffnen (Import). Fertig, kein Code nötig.
3. `game/export_presets.cfg`: `audio/*` ist durch `all_resources`
   bereits im Export (geprüft: alle Dateien liegen im APK).

Lautstärke kommt aus Einstellungen → Effekte (`GameState.settings.volume`,
0 bis 1, Vorgabe 0,8), Bus `Effekte`. Bis zu 6 Töne gleichzeitig. Die Dateien
sind gemastert: nicht normalisieren.

Welche Welt gilt: Der Level setzt sie beim Laden (`SoundBank.set_world`, aus
der Level-Kennung `wNN_…` oder `theme_override_world`), die Levelkarte beim
Zeigen einer Welt. Testräume ohne Welt nehmen nur den allgemeinen Ordner.

## Slots

| Slot | Wann | Hinweis für die Vertonung | Haptik |
|---|---|---|---|
| `step` | Ein Schritt, auch Leiter | Sehr kurz (unter 80 ms), wird bei Laufwegen dicht hintereinander gespielt | – |
| `step_up` | Stufe hinauf | Etwas höher als `step` | – |
| `land` | Inky landet nach einem Fall | Weich, kein Schmerzlaut | – |
| `throw` | Tinte löst sich von Inky | Kurzes Schnalzen, der Bogen dauert 0,2 s | – |
| `echo_land` | Ein Echo setzt auf und wird fest | Der befriedigendste Ton des Spiels: nass, dann fest | 12 ms |
| `fill` | Tinte füllt Pfütze oder Sand | Gluckern, 0,25 s | 12 ms |
| `suck` | Ein Echo fließt zurück | Umgekehrter Wurf, 0,18 s | 10 ms |
| `push` | Block, Boulder, nasses Echo geschoben | Schaben | – |
| `echo_lost` | Echo zerstört (Presse, Magnet, Spikes, Fresser) | Reißen, deutlich als Verlust lesbar | – |
| `dried` | Nasses Echo trocknet | Leises Knistern | – |
| `reject` | Abgelehnte Eingabe | Dumpf, nicht strafend | – |
| `undo` | Aktion zurückgenommen | Kurzes Zurückspulen | – |
| `restart` | Raum neu gestartet | Papierwischen | – |
| `death` | Inky stirbt | Unter 0,3 s, danach sofort Reset | 45 ms |
| `drop` | Tintentropfen eingesammelt | Heller Einzelton | 22 ms |
| `room_clear` | Raum geschafft | Unter 0,5 s, läuft in die Kamerafahrt | 16 ms |
| `level_clear` | Level geschafft | Kleine Fanfare, unter 1,5 s | – |
| `star` | Ein Stern erscheint im Level-Ende | Wird bis zu dreimal im Abstand von 0,16 s gespielt | 18 ms |
| `secret` | Geheimer Ausgang gefunden | Darf geheimnisvoll sein | – |
| `ui_tap` | Button in Menüs | Auch Probeton des Lautstärkereglers | – |
| `world_done` | Abschlusslevel einer Welt zum ersten Mal geschafft | Größer als `level_clear`; einmal pro Welt | 40 ms |
| `title_drop` | Titel: der Tintentropfen fällt von oben herein | Beginnt 0,4 s nach Start, der Einschlag folgt 0,5 s später; ein kurzes fallendes Pfeifen oder Stille mit Anlauf | – |
| `title_burst` | Titel: der Tropfen schlägt ein, der Klecks platzt auf | Der lauteste Moment des Titels: nasses Platschen, 0,45 s Ausbreitung | – |
| `title_land` | Titel: Inky landet aus dem Klecks in der Lache | Weiches Platschen, 2,9 s nach Start | – |
| `scroll_meet` | Welt 2, Raumwechsel: die Schriftrollen stoßen aneinander | Kurz, dumpf, Holz auf Pergament | – |
| `title_drip` | Titel: ein Tropfen fällt im Ruhezustand in die Lache | Leises einzelnes "Plip", alle 4 bis 7 s, nie zwei zugleich | – |

### Mechaniken (Ton-Auftrag)

Diese Momente sind keine eigenen Regelereignisse; die Darstellung erkennt
sie (die Regeln bleiben unberührt) und ruft `SoundBank.cue(<slot>)`, nur im
Raum, in dem gespielt wird (`RoomView.cue`). Undo, Neustart und Raumaufbau
zeichnen ohne Animation und bleiben stumm.

| Slot | Wann | Wo erkannt |
|---|---|---|
| `plate` | Eine Platte wird gedrückt oder frei; die Waage senkt sich | `RoomView.refresh_elements` (Platte wechselt), `MechCell.refresh` (Waagschale bewegt sich, ein Ton für beide) |
| `door` | Tür oder Falltür geht auf oder zu | `RoomView.refresh_elements` (gezeichneter Stand wechselt) |
| `press` | Presse oder Siegel schlägt zu (ungerader Takt) | `MechCell._refresh_press`, `PaperArt.SealCell.refresh` |
| `frog` | Ein Frosch schleudert Inky, ein Echo, einen Block | `RoomView.frog_spring` (Inky, Geschoss, Objekt) |
| `frog_bonk` | Ein Froschflug endet am Hindernis (Ereignis `frog` mit `hit`) | Aufprall in `LevelAnimator._fling_player`, `ShotFx._next`, `RoomView._fling_path` |
| `frog_quak` | Levelkarte Welt 5: Antippen des glücklichen Frosches auf dem Seerosenblatt, leises Quaken (Lauf N5, M). **Noch ohne eigene Datei:** klingt vorerst wie `frog`, 9 dB leiser (`SoundBank.ALIASES`, `SLOT_DB`); eine Datei `frog_quak.ogg` in `audio/sfx` ersetzt das | `MapFrog.hop` |
| `scissors` | Die Schere schnappt (Ende jeder ungeraden Aktion) | `PaperArt.ScissorCell.action_end`; höchstens einmal je Aktion, 6 dB leiser |
| `fold` | Faltboden faltet auf oder zu | `PaperArt.FoldCell.set_solid` |
| `ship` | Ein Schiff fährt los (erstes `ship_step` einer Fahrt) | `LevelAnimator.play` |
| `paper_rip` | Seidenpapier (dünnes Papier) reißt | `ElementRun.refresh` (mit dem Aufschlag des Wurfs) |
| `brush` | Ein Pinselstrich wird gezogen (waagerecht und Leiter) | `PaperArt.StrokeLayer.sync` (neuer Strich beginnt) |
| `koi` | Etwas landet auf einem Koi (Sturz, Fall eines Objekts, Schritt auf ihn) oder wird abgestreift (`koi_move` mit `shed`). Nicht bei jedem Koi-Schritt | `LevelAnimator._sound_plan` |
| `bamboo` | Bambus wächst um eine Zelle (Ereignis `bamboo_grow`) | `EVENT_SLOTS`; höchstens einmal je Aktion, 6 dB leiser |
| `dissolve` | Block oder Brocken löst sich im Wasser auf | `RoomView._dissolve_in_water`; sein `obj_gone` spielt nicht `echo_lost` |
| `wash_out` | Welt 4: Ein Echo verläuft im Regen (Zähler abgelaufen). **Noch ohne Datei, stumm** | Regelereignis `washed` |
| `soft_tear` | Welt 4: Weichpapier reißt. **Noch ohne Datei, stumm** | Regelereignis `soft_tear` |
| `blot` | Welt 4: Das Löschblatt saugt ein Echo fest. **Noch ohne Datei, stumm** | `RainArt.BlotCell.refresh` (das Blatt wird voll) |
| `dark_step` | Welt 4: Die Dunkelheit nimmt Zellen (ihr Schritt). **Noch ohne Datei, stumm** | Regelereignis `dark` |
| `ember` | Welt 2: Die Glut frisst sich weiter (alle zwei Aktionen). **Noch ohne Datei, stumm** | Regelereignis `ember` |
| `crack` | Welt 2: Eine rissige Wand bricht unter einem Brocken. **Noch ohne Datei, stumm** | Regelereignis `crack` |
| `frog_dive` | Welt 3: Der Frosch taucht nach seinem letzten Wurf ab (`frog_uses`). **Noch ohne Datei, stumm** | Regelereignis `frog_dive` |
| `crumple` | Welt 3: Eine Knitterebene legt sich über den Hintergrund; das Blatt klappt beim Raumwechsel auf. **Noch ohne Datei, stumm** | Neuer Versuch, Entfalten |
| `reject` (schon vorhanden) | Auch: Tipp oder Sauggeste auf ein **altes Echo** (Welt 5): Inky schüttelt den Kopf, kein Zug. Die Datei `reject.ogg` gilt dafür mit | `PuzzleLevelScene.old_echo_no` |
| `brush_end` | Ende des Spiels: Der erste Strich auf dem leeren Blatt ist fertig gezogen (letztes Bild von `erster_strich`). **Noch ohne Datei, stumm** | `EndScroll.FirstStroke` |
| `credits` | Ende des Spiels: Der Abspann beginnt, das fertige Bild fährt von unten nach oben. Die Musik läuft weiter, kein Bruch. **Noch ohne Datei, stumm** | `EndScroll.start` |
| `kick` | Stumme Szene Welt 2, Level 1, Raum 1: Inky tritt einen Kiesel weg (Lauf T6, B7). **Noch ohne Datei, stumm** | `SilentScene._pebble` |
| `erase` | Skin-Wechsel: Der Radiergummi radiert den alten Inky weg (0,8 s, beim Start des Wechsels). **Noch ohne Datei, stumm** | `SkinChange` (Skin-Auswahl, Siegbildschirm) |
| `draw` | Skin-Wechsel: Der Bleistift zieht den Umriss (0,8 s) und schraffiert danach die Figur (0,7 s); der Slot spielt zweimal, beim Start jedes Schritts. **Noch ohne Datei, stumm** | `SkinChange` |
| `page` | Heftseite (Welt 1): der Zettel gleitet groß in die Mitte, blättert (Notizen) oder gleitet zurück; leises Papierrascheln. **Datei `page.ogg` (0,75 s, Lauf N2), Pegel −6 dB** (`SoundBank.SLOT_DB`): Spitze 6,3 dB, Effektivpegel 10,7 dB unter `throw` | `PageViewer` (Zettel im Raum, Notizen) |

Dazu: `step` und `step_up` mit zufälliger Tonhöhe ±6 % je Schritt.

### Vorrang

Fällt mehreres in eine Aktion, gilt `death` > `echo_lost` > `echo_land` >
Mechanik (die 13 oben, dazu `push`, `fill`, `dried`) > Schritt (`step`,
`step_up`, `land`). Umsetzung in `SoundBank`:

1. Was im selben Bild angefordert wird, spielt am Bildende nur in der
   höchsten Stufe; gleiche Slots einmal.
2. Nach `death` schweigt jeder Ton mit Stufe bis zur nächsten Aktion.
3. Sind alle 6 Stimmen belegt, verdrängt ein Ton die Stimme mit der
   niedrigsten Stufe (die älteste bei Gleichstand), nie eine höhere.

Ausnahme: Landet ein Echo auf einer Platte (echo_land und plate im selben
Bild), klingt die Platte 90 ms nach echo_land; sie ist die Nachricht für den
Spieler.

Töne ohne Stufe (Wurf, Einsaugen, Tropfen, Menü, Raum/Level geschafft,
Stern, Titel) spielen sofort.

## Musik

| Datei | Welt |
|---|---|
| `game/audio/musik/musik_w1.ogg` | Welt 1 Notizbuch, 43,6 s |
| `game/audio/musik/musik_w2.ogg` | Welt 2 Wüste, 50,5 s |
| `game/audio/musik/musik_w3.ogg` | Welt 3 Origami, 40,0 s |
| (fehlt) `game/audio/musik/musik_w4.ogg` | Welt 4 Regen: noch keine Musik, Stille |
| `game/audio/musik/musik_w5.ogg` | Welt 5 Tusche (bis T1.0 `musik_w4.ogg`), 53,3 s |

Import mit `loop = true` (`.import`-Dateien). Eine neue Welt: Datei
`musik_w<N>.ogg` ablegen, Loop im Import einschalten, fertig.

- Bus `Musik` (Layout `game/default_bus_layout.tres`: Master mit Limiter, Decke -1 dBFS; Effekte; Musik).
- Raum, Levelkarte (Levelauswahl) einer Welt: ihre Musik, volle Lautstärke.
- Weltwechsel: 0,8 s überblenden. Raumwechsel und ein anderes Level derselben
  Welt: Die Musik läuft durch.
- Titel, Weltkarte, Einstellungen, Skins: Musik der zuletzt gespielten Welt,
  6 dB leiser. Ganz neuer Spielstand: Welt 1.
- Eine Welt ohne Musikdatei (Welt 4, bis die Regie liefert): In ihren Räumen
  und ihrer Levelkarte blendet die laufende Musik in 0,8 s aus, es bleibt
  still. Die Menüs spielen danach wieder die zuletzt gespielte Welt MIT Musik
  (`Music.play_world`, `_silence`). Sobald `musik_w4.ogg` da ist, spielt sie
  von selbst.
- Bildfolgen und Abspann: Musik der Welt, 6 dB leiser (`Music.hold_quiet`).
- `level_clear` und `world_done`: Die Musik duckt für die Länge des Klangs
  um 6 dB.
- App im Hintergrund: pausiert (`NOTIFICATION_APPLICATION_PAUSED`, auf
  Mobilgeräten auch Fokusverlust), läuft danach an derselben Stelle weiter.
- Lautstärke: Einstellungen → Musik (`GameState.settings.music_volume`,
  0 bis 1, Vorgabe 0,6). Der Probeton des Reglers ist die laufende Musik.
  Bus = `linear_to_db(music_volume) - 5,5 dB`: Bei den Vorgaben steht die
  Musik 8 dB unter den Effekten.

Test: `tools/dev/sound_test.gd`.

Die Haptik (Spalte rechts) hängt am selben Slot und ist in den Einstellungen
abschaltbar. Im Auftrag verlangt waren Wurf-Landung, Einsaugen, Tod und
Stern; Tropfen und Raum geschafft sind dazugekommen (siehe `DECISIONS.md`).

## Einhängepunkt

Die Regeln liefern pro Aktion eine Ereignisliste. `LevelAnimator.play` ruft
für jedes Ereignis `SoundBank.event(<typ>)` auf; die Zuordnung Ereignis →
Slot steht in `SoundBank.EVENT_SLOTS`. Alles, was kein Regelereignis ist
(Undo, Reset, Raum und Level geschafft, Ablehnung, Stern), ruft
`SoundBank.play(<slot>)` direkt.

Die vier `title_*`-Slots ruft der Titelscreen (`game/scripts/ui/title_screen.gd`)
an seinen Zeitmarken. Wird die Animation per Tap übersprungen oder der Titel
ein zweites Mal geöffnet, bleiben Tropfen, Aufplatzen und Landung stumm; nur
`title_drip` läuft im Ruhezustand weiter. Die Knöpfe des Titels spielen `ui_tap`.

## Stille im Abschlussraum der Trauer (Lauf T2)

In einem Raum mit der Kopfzeile `end: dark` (der letzte Raum von Welt 4) klingt
nichts: `SoundBank.hush` ist dort gesetzt, `play` spielt keinen Slot (auch
keinen Schritt, keinen Knopf, kein `level_clear`). Die Level-Szene setzt es beim
Betreten des Raums und löscht es beim Verlassen der Szene. Haptik bleibt.
