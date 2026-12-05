# Auftrag Ton-Korrektur

Dein Bericht zum Ton war richtig: Die Schwächen lagen in den Dateien, nicht im Einbau.
Dieses Paket ersetzt 23 Dateien. Regeln und Räume bleiben unberührt. Branch `redo/rooms`,
kein Halt dazwischen.

## 1. Dateien tauschen

Alles aus `audio/` nach `game/audio/`, gleiche Namen, gleiche Ordner. Wieder gilt: nicht
normalisieren.

| Dateien | Was geändert ist |
|---|---|
| `musik/musik_w1.ogg` bis `musik_w4.ogg` | Schleifennaht: Das Echo wurde nicht im Kreis gefiltert, daher der Sprung. Jetzt liegt der Sprung an der Naht in allen vier Welten im Bereich der normalen Bewegung daneben. Die Naht sitzt 60 ms vor der Eins, nicht mehr auf einem Einsatz. Welt 2 hat am Ende einen Auftakt zurück in den Anfang (letzte gegen erste Sekunde: 2,3 dB statt 9,5 dB). Längen und Lautheit (−21,6 dB RMS) wie vorher. |
| `sfx/w1` bis `w4`, je 4 Dateien | Die Welt-Klänge sind je Art über alle vier Welten auf gleiche Lautheit gebracht, Spitzen höchstens −4,4 dBFS statt −2,5. |
| `sfx/dried.ogg` | dichter und lauter (−24,7 dB RMS statt −34) |
| `sfx/scissors.ogg` | lauter (Spitze −2,1 dBFS). Die −6 dB im Spiel bleiben. |
| `sfx/bamboo.ogg` | lauter (−19,5 dB RMS). Die −6 dB im Spiel bleiben. |

Nach dem Tausch die Messungen aus deinem Bericht wiederholen (Naht je Welt, Welt-Klänge
gegeneinander, `dried`, `scissors`, `bamboo` gegen die Musik) und die Zahlen nennen.

## 2. Limiter

Auf den Master-Bus einen Limiter (Decke −1 dBFS), damit `level_clear`, `star` und Musik
zusammen nicht übersteuern. Er soll im Normalfall nicht arbeiten: Wenn er bei einzelnen
Tönen schon greift, im Bericht nennen.

## 3. Auslösen prüfen

Dein Bericht sagt: Ob `fold`, `ship`, `koi`, `brush`, `paper_rip`, `bamboo`, `frog`,
`frog_bonk` und `dissolve` wirklich auslösen, prüft kein Test. Bitte `sound_test` um je
einen Fall in einem echten Raum ergänzen: die Lösung nachspielen und prüfen, dass der Slot
im richtigen Zug genau einmal gespielt wird. Dazu:

- Landet ein Echo auf einer Platte, klingt jetzt nur `echo_land`. Die Platte ist aber die
  Nachricht für den Spieler. Für diesen einen Fall beide spielen: `echo_land` sofort,
  `plate` 90 ms danach.

## 4. Prüfen und Bericht

Alle Tests grün, APK bauen, nach `redo/rooms` pushen (freigegeben). Bericht kurz: die
Messwerte aus Punkt 1, ob der Limiter greift, die neun Auslöse-Fälle mit Raum und Zug.
Dann Halt.
