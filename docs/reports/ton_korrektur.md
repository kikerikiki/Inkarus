# Bericht Ton-Korrektur

Branch `redo/rooms`, Auftrag `docs/auftraege/ton_korrektur/AUFTRAG_TON_KORREKTUR.md`.
Die 23 Dateien sind getauscht und nicht normalisiert. Regeln und Räume sind unberührt.

## 1. Messwerte nach dem Tausch

Gemessen mit ffmpeg und numpy. Bei den Vorgaben wirken diese Verstärkungen: Effekte
−1,9 dB, Musik −9,9 dB (0,6 und Mischung −5,5 dB).

**Schleifennähte:** In allen vier Welten ist die Naht jetzt sauber.

| Welt | Sprung an der Naht | normale Bewegung daneben (Verhältnis) | letzte → erste 10 ms | letzte → erste 1 s |
|---|---|---|---|---|
| 1 | 0,0033 | 0,0030 (1,1) | −23,0 → −23,4 dB | −20,6 → −21,9 dB |
| 2 | 0,0029 | 0,0137 (0,2) | −21,9 → −22,5 dB | −22,0 → −19,7 dB (2,3 dB) |
| 3 | 0,0030 | 0,0038 (0,8) | −29,1 → −29,0 dB | −21,4 → −20,6 dB |
| 4 | 0,0038 | 0,0043 (0,9) | −24,7 → −23,6 dB | −22,1 → −20,6 dB |

- **Harter Einsatz am Anfang:** Er ist weg. Der größte Sprung in den ersten
  200 Samples beträgt höchstens 0,023, vorher bis 0,385.
- **Lautheit:** Alle vier Schleifen liegen bei −21,6 dB RMS.

**Welt-Klänge:** Je Art sind sie in allen Welten gleich laut. Die Tabelle nennt RMS /
Spitze in dBFS.

| Art | Welt 1 | Welt 2 | Welt 3 | Welt 4 |
|---|---|---|---|---|
| room_clear | −19,3 / −8,0 | −19,4 / −4,8 | −19,4 / −6,9 | −19,4 / −8,8 |
| level_clear | −21,9 / −6,8 | −21,9 / −5,1 | −21,9 / −6,5 | −21,9 / −11,7 |
| star | −19,9 / −8,7 | −19,9 / −4,7 | −19,9 / −5,0 | −19,9 / −12,0 |
| world_done | −23,5 / −7,1 | −23,5 / −4,6 | −23,5 / −4,9 | −23,5 / −11,0 |

**Leise Töne gegen die Musik:** Die Musik liegt im Raum bei −31,5 dB RMS.

| Slot | im Spiel (RMS) | über der Musik |
|---|---|---|
| `dried` | −26,6 dB | +4,9 dB |
| `scissors` (mit −6 dB) | −29,8 dB | +1,6 dB |
| `bamboo` (mit −6 dB) | −27,4 dB | +4,1 dB |
| zum Vergleich `step` / `plate` | | +7,7 / +8,5 dB |

Alle drei sind jetzt hörbar. Am schwächsten ist `scissors`.

## 2. Limiter

`AudioEffectHardLimiter` auf Master, Decke −1 dBFS (`game/default_bus_layout.tres`).

- **Einzelne Töne:** Er greift nicht.
  - Der lauteste Effekt kommt bei den Vorgaben auf −3,9 dBFS, bei vollem
    Effektregler auf −2,0.
  - Die Musik kommt auf höchstens −13,8 dBFS.
- **`level_clear` mit drei Sternen:** Im ungünstigsten Fall, wenn die Spitzen
  zusammenfallen, liegt die Summe in Welt 2 bei bis zu −0,5 dBFS und in Welt 3 bei bis
  zu −0,3 dBFS. Nur dort greift er.
  - Welt 1 kommt auf −2,8, Welt 4 auf −4,7 dBFS.
  - Gerechnet ist mit der gedämpften Musik als obere Grenze.

## 3. Auslösen in echten Räumen

`sound_test` spielt die Lösung aus `solutions.json` nach. Er prüft, dass der Slot in
diesem Zug genau einmal klingt (Zug gezählt ab 0).

| Slot | Raum | Zug | Aktion |
|---|---|---|---|
| `fold` | w03_01_01 | 1 | Schritt rechts |
| `ship` | w03_03_01 | 0 | Schritt rechts |
| `koi` | w04_07_02 | 7 | Schritt rechts (Koi streift die Ladung ab) |
| `brush` | w04_01_03 | 1 | Schritt rechts |
| `paper_rip` | w03_07_01 | 4 | Wurf auf 6,1 |
| `bamboo` | w04_08_01 | 4 | Wurf auf 5,2 |
| `frog` | w03_05_01 | 3 | Schritt rechts |
| `frog_bonk` | w03_06_03 | 2 | Schritt rechts |
| `dissolve` | w01_08_03 | 0 | Schritt rechts |

**Echo auf einer Platte:** `echo_land` klingt sofort, `plate` 90 ms danach. Geprüft
habe ich das im Test (88 bis 91 ms) und mit einem echten Wurf auf eine Platte.
- Tür und Schritt im selben Moment bleiben weiter stumm.
- Stirbt Inky in derselben Aktion, entfällt auch `plate`.

## Tests und Export

- **Alle Tests grün:**
  - `sound_test` (119 Prüfungen)
  - Parität, `verify_all`, `check_rooms`
  - alle Godot-Tests einschließlich `scroll_test`
  - `replay_all`, `parked_replay`, `playthrough_all`
- **APK:** `build/ton2.apk`, 54,3 MB, mit allen 50 Tondateien und dem Limiter.
  Gepusht nach `redo/rooms`.

## Offen

- **Koi beim Wurf:** Landet ein geworfenes Echo auf dem Koi, klingt nur `echo_land`.
  Das ist in den Lösungen der häufigste Fall, etwa in w04_06_03, w04_07_03 und
  w04_12_01. `koi` könnte wie die Platte 90 ms danach folgen, wenn die Regie das
  will.
- **`scissors`:** Die Schere liegt nur 1,6 dB über der Musik im Raum.
- **Nicht geprüft:** Gehört hat niemand, und am Gerät ist nichts getestet.
