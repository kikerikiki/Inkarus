# Ton-Slots

Es gibt noch **keine Audio-Assets**. Das Spiel ist vollständig verdrahtet:
`SoundBank` (Autoload, `game/scripts/universally/sound_bank.gd`) kennt die
Slots unten und spielt eine Datei, sobald sie existiert. Leere Slots bleiben
stumm.

## So liefert Kiki einen Ton

1. Datei als `game/audio/sfx/<slot>.ogg` ablegen (oder `.wav`). Der Dateiname
   ist exakt der Slot-Name aus der Tabelle.
2. Godot einmal öffnen (Import). Fertig, kein Code nötig.
3. `game/export_presets.cfg`: `audio/sfx/*` ist durch `all_resources`
   bereits im Export.

Lautstärke kommt aus Einstellungen → Lautstärke (`GameState.settings.volume`,
0 bis 1). Bis zu 6 Töne gleichzeitig.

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

Musik und Ambiente sind nicht vorgesehen und haben keinen Slot.
