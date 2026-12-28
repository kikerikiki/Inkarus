# Bericht Lauf N18b: Wurf- und Saug-Animation für die Skins

Aufgesetzt auf N18 (`e06b7640`). Commit dieses Laufs: `fba65285`.

## Kurz

- **Zwei Skins waren betroffen: Neun Leben (`katze`) und Gefaltete Hoffnung (`origami`).** Beide standen beim Werfen und beim
  Einsaugen starr in der Ruhepose. Alle anderen zehn Skins haben echte Animationen.
- **Beide haben jetzt eigene Blätter für `throw` und `suck`**, mit der Bewegung von Standard-Inky, gleicher Bildzahl, gleicher
  Bildrate, gleicher Feldgröße und gleichem Fußpunkt.
- **Dazu neu: das Geschoss von Origami im Flug.** Es war schwarze Standardtinte und ist jetzt gefaltetes Papier. Sonst wäre aus
  dem Papiertropfen beim Loslassen ein schwarzer Tropfen geworden.
- Im Spiel mit allen zwölf Skins aufgenommen: Geschoss, Echo und Ruhepose kommen überall im selben Bild wie bei Standard-Inky.
- Spielskripte, Räume, Solver, Lösungen und Zeiten sind unverändert. Auf einem echten Handy ist nichts geprüft.

## Ursache

Für beide Skins gab es die Blätter nie, bei der Katze seit N6, bei Origami seit N14. `game/scripts/ui/inky_sprite.gd` setzt in
diesem Fall das erste Bild von `idle` ein, in Länge und Tempo des Originals. Deshalb stimmte der Ablauf, aber die Figur stand
still. Sobald die Blätter in der `meta.json` des Skins stehen, lädt das Spiel sie von selbst, eine Skriptänderung war nicht nötig.

**Alte Blätter:** Es gab keine, also ist auch nichts nach `game/_unbenutzt/skins_alt/` verschoben.

## Bestandsaufnahme

Mittlere Änderung je Pixel der Figur von Bild zu Bild (0 bis 255), gemessen an den Bildern, wie das Spiel sie zeichnet, mit den
Effekten der Skins. **0,0 heißt starr.** Fett: vorher → nachher.

| Skin | idle | run | jump | fall | land | death | throw | suck | echo_spawn | echo_drying | echo_dissolve | ink_shot |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `asche` | 30.1 | 43.5 | 33.9 | 6.9 | 70.3 | 79.6 | 49.4 | 46.9 | 79.8 | 10.0 | 73.2 | 8.1 |
| `bleistift` | 29.7 | 38.9 | 26.7 | 7.5 | 47.7 | 51.1 | 39.2 | 34.7 | 47.2 | 8.4 | 44.8 | 9.4 |
| `brief` | 25.6 | 31.5 | 21.7 | 6.8 | 37.2 | 40.8 | 33.7 | 31.6 | 45.8 | 10.3 | 44.8 | 10.8 |
| `erste_skizze` | 28.4 | 36.2 | 25.0 | 8.3 | 42.9 | 48.0 | 37.1 | 35.6 | 49.8 | 10.8 | 48.6 | 12.3 |
| `frosch` | 22.3 | 54.3 | 58.0 | 17.6 | 54.1 | 66.3 | 24.2 | 25.0 | 63.4 | 9.0 | 64.5 | 5.5 |
| `katze` | 36.7 | 44.3 | 35.2 | 9.4 | 70.1 | 90.3 | **0.0 → 55.9** | **0.0 → 54.3** | 61.9 | 27.0 | 85.0 | 5.4 |
| `morgenlicht` | 22.6 | 35.5 | 24.6 | 6.4 | 43.7 | 55.1 | 34.0 | 32.2 | 54.8 | 7.3 | 58.9 | 7.6 |
| `origami` | 21.4 | 27.8 | 22.2 | 8.9 | 35.2 | 42.0 | **0.0 → 32.9** | **0.0 → 30.2** | 47.9 | 1.2 | 64.9 | **5.9 → 12.4** |
| `radiert` | 22.8 | 32.4 | 25.5 | 6.4 | 45.9 | 53.8 | 34.8 | 33.3 | 63.1 | 7.7 | 60.4 | 10.2 |
| `regen` | 25.5 | 35.8 | 26.0 | 5.0 | 54.4 | 62.0 | 39.2 | 38.1 | 49.6 | 5.1 | 47.6 | 4.9 |
| `schwarz` | 29.3 | 43.5 | 33.9 | 6.6 | 70.1 | 80.8 | 49.7 | 48.1 | 81.2 | 19.5 | 75.6 | 5.4 |
| `tusche` | 21.4 | 28.0 | 24.2 | 4.1 | 51.6 | 54.7 | 37.9 | 36.5 | 61.5 | 6.3 | 52.2 | 5.2 |

- **Echt:** alles mit einem Wert über 0. Kleine Werte bei `fall`, `echo_drying` und `ink_shot` sind so gewollt, dort bewegt sich
  auch Standard-Inky kaum.
- **Starr, Rückfall auf `idle` Bild 1:** nur `throw` und `suck` von `katze` und `origami`.
- **Woher die Bilder kommen:** `katze` und `origami` haben eigene Blätter. Die übrigen Skins benutzen die Blätter von
  Standard-Inky und färben sie beim Zeichnen um, der Frosch hat dazu eigene Echos.
- **Geschoss `ink_shot`:** Origami zeigte das schwarze Standardbild. Die Katze zeigt es weiterhin, sie besteht aus derselben Tinte.
- `echo_dry` ist ein Einzelbild und steht deshalb nicht in der Tabelle.

## Was neu gezeichnet ist

| Datei in `game/textures/player/skins/` | Bilder | Bildrate | Feld |
|---|---|---|---|
| `katze/throw.png` | 10 | 20 | 120 x 120 |
| `katze/suck.png` | 8 | 18 | 120 x 120 |
| `origami/throw.png` | 10 | 20 | 96 x 96 |
| `origami/suck.png` | 8 | 18 | 96 x 96 |
| `origami/ink_shot.png` | 6 | 14 | 96 x 96 |

**Wie:** Ich habe die Bewegung von Standard-Inky Bild für Bild ausgemessen (Neigung, Stauchung, Streckung) und auf die große
Vorlage der Ruhepose jedes Skins übertragen, mit feststehenden Füßen. Verkleinert wird erst ganz am Ende, deshalb sind die Bilder
so scharf wie die Ruhepose. Es ist also eine Verformung der gelieferten Figur, keine neue Figur.

- **Wurf:** ausholen nach hinten und stauchen, der Tropfen wächst, nach vorn strecken, der Tropfen löst sich, zurückfedern.
- **Einsaugen:** nach vorn beugen, der Tropfen verschwindet in der Brust, stauchen und breiter werden, kurz strecken, Ruhe.
- **Katze:** Der Schwanz schwingt als eigene Ebene nach. Der Tropfen ist schwarze Tinte mit Lichtpunkt.
- **Origami:** Die Kanten bleiben gerade. Der Tropfen ist gefaltetes Papier in den Farben des Skins.
- **Erstes und letztes Bild** sind Pixel für Pixel das erste Bild von `idle`.

Das Geschoss von Origami hat genau dieselbe Form wie das Standardgeschoss, weil das Spiel danach die Flugbögen plant.
Werkzeug: `tools/dev/n18b_wurf_anim.py`.

## Prüfung im Spiel

Movie Maker, 1080 x 1920, 60 Bilder je Sekunde, Welt 1, Raum `w01_02_02`, alle zwölf Skins, aus dem iOS-Paket. Für Katze, Origami
und Standard-Inky zusätzlich aus dem Paket vor diesem Lauf. Gezählt ab dem Befehl, in Filmbildern:

| | Standard-Inky | alle elf anderen Skins |
|---|---|---|
| Wurf: Geschoss fliegt | 20 bis 33 | gleich |
| Wurf: Echo erscheint | 34 | gleich |
| Wurf: wieder Ruhepose | 29 | gleich |
| Einsaugen: Echo weg, Rückflug | 18 bis 29 | gleich |
| Einsaugen: Animation beginnt | 30 | gleich |
| Einsaugen: wieder Ruhepose | 54 | gleich |

- Bei Katze und Origami sind die Zeiten auch gleich wie vor dem Lauf.
- **Übergang in die Ruhe:** Bei beiden ändert sich das Bild dort praktisch nicht (höchstens 0,02 von 255). Standard-Inky hat an
  der Stelle selbst einen kleinen Ruck (5 bis 8), den habe ich nicht angefasst.

## Tests

Teststufe 1, 22 Testläufe (mit dem Start-Rauchtest) in 321 s, vier zugleich: 20 grün, 2 rot, beide mit alten Fehlern.

<details><summary>Alle Tests</summary>

| Test | OK | rot | Dauer |
|---|---|---|---|
| `t8_bogen_view_test` | 39 | 0 | 6 s |
| `katze_view_test` | 65 | 0 | 4 s |
| `bilder_view_test` | 108 | 0 | 11 s |
| `origami_view_test` | 67 | 0 | 5 s |
| `w1_bogen_vorplan_test` | 27 | 0 | 5 s |
| `effekt_skins_view_test` | 39 | 0 | 9 s |
| `strich_skins_view_test` | 50 | 0 | 7 s |
| `papier_skins_view_test` | 37 | 0 | 3 s |
| `frosch_echo_view_test` | 82 | 0 | 5 s |
| `n14_b_view_test` | 93 | 0 | 47 s |
| `skin_change_view_test` | 124 | 0 | 19 s |
| `s1_view_test` | 82 | 0 | 10 s |
| `n3_echo_stil_view_test` | 310 | 22 | 10 s |
| `echo_anim_test` | 397 | 0 | 79 s |
| `t7_ablauf_view_test` | 103 | 0 | 90 s |
| `n17_t_view_test` | 1 | 0 | 14 s |
| `n12_s_view_test` | 86 | 0 | 29 s |
| `sound_test` | 138 | 0 | 43 s |
| `start_rauchtest` | 11 | 0 | 9 s |
| `t7_geschichte_view_test` | 83 | 1 | 58 s |
| `flow_test` | 329 | 0 | 176 s |
| `n15_a_view_test` | 12 | 0 | 253 s |

</details>

`n3_echo_stil_view_test` hat 22 rote Zeilen. Ich habe ihn gegen das Paket vor und nach diesem Lauf gestartet: Es sind genau
dieselben. Er stammt aus N3, kennt nur elf Skins und erwartet auch für Katze und Origami
umgefärbte Echos. Die haben aber seit N6 und N14 ihre eigenen Bilder.

`t7_geschichte_view_test` hat eine rote Zeile und einen Skriptfehler (Skin-Namen, kennt die Katze nicht), wortgleich wie in N18.

`katze_view_test` und `n14_b_view_test` haben bisher die starre Pose verlangt. Sie verlangen jetzt eigene Blätter, ein erstes und
letztes Bild gleich der Ruhepose und Bewegung dazwischen.

**Diff-Wächter** `git diff --stat e72115af -- game/levels/rooms tools/solver tools/dev/solutions.json`: leer.

**Größe:** Das iOS-Paket wächst um 0,19 MB, von 59,77 auf 59,96 MB. Eine APK habe ich nicht gebaut, der Auftrag verlangt keine.

## Bitte entscheiden

1. **Papierdreieck beim Origami-Wurf:** Seit N14 klappt beim Werfen neben der Figur ein Papierdreieck zusammen. Jetzt wächst gleichzeitig darunter der Papiertropfen, in den ersten 0,2 s ist also beides zu sehen.
   Ich habe es stehen gelassen, weil es im Skript steckt und nicht im Blatt. Es ließe sich mit einer kleinen Änderung entfernen.
2. **Farbspritzer beim Origami-Wurf** sind wie bisher dunkles Petrol und kein Papier.

## Geänderte Dateien

- Neu: die fünf Blätter oben mit ihren `.import`-Dateien
- Geändert: `game/textures/player/skins/katze/meta.json`, `game/textures/player/skins/origami/meta.json`
- Werkzeuge neu: `tools/dev/n18b_wurf_anim.py`, `n18b_shot.gd`, `n18b_bestand.gd`, `n18b_bogen.py`
- Werkzeuge geändert: `make_katze_anim.py`, `n14_b_origami_anim.py` (nur ein Hinweis im Kopf)
- Tests geändert: `katze_view_test.gd`, `n14_b_view_test.gd`
- Dokumente: dieser Bericht, `docs/SPIELTEST.md`, `docs/screenshots/n18b/`

## Spieltest-Liste

1. Skin Neun Leben, Echo werfen: Holt die Katze aus, und schwingt der Schwanz mit?
2. Neun Leben, Echo einsaugen: Verschwindet die Tinte in der Brust, ohne Zucken am Ende?
3. Skin Gefaltete Hoffnung, werfen: Bleibt die Figur scharf, und fliegt ein Papiertropfen?
4. Gefaltete Hoffnung, werfen: Stören sich Papierdreieck und Tropfen?
5. Gefaltete Hoffnung, einsaugen: Fliegt Papier zurück und nicht schwarze Tinte?
6. Beide Skins nach links werfen: Sieht es gespiegelt genauso aus?
7. Beide Skins in einer dunklen Welt (Welt 4): Ist der Tropfen gut zu sehen?
8. Zweimal schnell hintereinander werfen und einsaugen: Bleibt die Figur ruhig stehen?
