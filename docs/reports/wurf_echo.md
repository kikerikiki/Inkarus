# Bericht: Wurf, Einsaugen, Echo (Paket v3)

Branch `redo/rooms`, 02.12.2026. Vorgaben: `docs/auftraege/wurf_echo_LIESMICH.md`.
Bildfolgen: `docs/screenshots/wurf_echo/`.

## 1. Was ersetzt wurde

- **Streifen** aus `96/` liegen in `game/textures/player/anim/`, ihre Einträge in `meta.json`.
  Die 512er-Fassung liegt in `game/textures/_archive/wurf_echo_512/` (wird nicht exportiert).
- **Wurf:** `throw`, dann `ink_shot` ab dem Punkt (86, 36), gespiegelt bei Blick nach links. Die
  Kugel fliegt einen weichen Bogen, jede Position wird pro Bild berechnet, sie dreht sich in
  Flugrichtung. Bei Ankunft `echo_spawn`, danach steht `echo_dry`. Ersetzt: der alte Tintenklecks
  mit Partikelspur.
- **Einsaugen:** `echo_dissolve`, `ink_shot` zurück zu Inky, bei Ankunft `suck`. Ersetzt: der
  halbtransparente Klecks mit Spur.
- **Verlorenes Echo:** die Kugel fliegt, am Ziel `echo_dissolve` unter dem roten Kreuz, kein
  Rückflug. Ersetzt: der Tropfenregen.
- **Stehendes Echo:** nur noch `echo_dry`, ohne Material, ohne Färbung, ohne Tween. Entfernt:
  die alten Bilder `inky_dry.png` und `HalfEcho.png` (nicht mehr benutzt, nicht gelöscht), der
  Sockel, der blaue Bogen und das Glanzlicht, das Stauchen beim Aufsetzen, das Ein- und Ausblenden,
  die Aufhellung für nasse Echos im Shader.
- **Skins:** Kugel, Wachsen, nasses Echo und Zerfließen in Skin-Farbe über Inkys eigenes Material;
  die Trocken-Bilder blenden in vier Stufen aus, `echo_dry` bleibt grau.

## 2. Dauer in ms (ab Loslassen der Geste, Median aus 2 × 5 Läufen, ohne Fenster am PC)

| | vorher | nachher |
|---|---|---|
| Wurf: nächste Eingabe wird angenommen, 1 / 3 Zellen | 267 / 271 | 262 / 257 |
| Wurf: vorgemerkter Schritt wird ausgeführt, 1 / 3 Zellen | 169 / 170 | 162 / 159 |
| Wurf: ganzes Bild läuft, 1 / 3 Zellen | 619 / 619 | 1161 / 1226 |
| Einsaugen: nächste Eingabe wird angenommen, 1 / 3 Zellen | 190 / 195 | 192 / 193 |
| Einsaugen: vorgemerkter Schritt wird ausgeführt, 1 / 3 Zellen | 153 / 158 | 146 / 147 |
| Einsaugen: ganzes Bild läuft, 1 / 3 Zellen | 593 / 599 | 884 / 943 |

Kein Zug beginnt später als vorher. Das Bild selbst dauert beim Wurf rund doppelt so lang, läuft
aber nebenher und sperrt nichts. Mit vorgemerkter Eingabe läuft es 1,7-mal so schnell; sobald der
nächste Zug begonnen hat, fliegt die Kugel 3-mal so schnell und das Echo wächst 3-mal so schnell.

## 3. Abweichungen und Auslegungen

1. **Die Kugel löst sich mit Bild 8 (350 ms), nicht Bild 7 (300 ms).** Bild 7 von `throw.png`
   zeigt die abgelöste Kugel noch; dort wären zwei Kugeln zu sehen.
2. **Nasse Echos (Welt 3)** sind ein Zustand der Spielregeln und bleiben erkennbar: starr auf dem
   letzten nassen Bild von `echo_spawn` (Bild 8, Skin-Farbe). Trocknen sie (Zähler oder Lampe),
   laufen Bild 9 bis 12 bis `echo_dry`. Die Tropfen mit der Restzeit bleiben (Regelanzeige), jetzt
   mit Rand in Papierfarbe.
3. **Ein verlorenes Echo beginnt `echo_dissolve` bei Bild 3.** Die zwei grauen Bilder davor
   zeigten ein trockenes Echo, das es nie gab.
4. **Türen und Platten warten auf das Echo:** Solange die Kugel fliegt, zeigen sie den Stand ohne
   dieses Echo, sonst ginge die Tür 0,3 s vor der Landung auf. Die Töne kommen bei der Ankunft.
5. **Größe der Kugel:** 0,47 von Inkys Maßstab (die LIESMICH nennt keine); so dick wie die Kugel
   im `throw`-Streifen.

## 4. Was dir auffallen wird

- **Inky schwebt über einem Echo, auf dem er steht.** Echo und Inky haben dieselbe Größe und
  Fußlinie; ohne den alten Sockel bleibt eine Lücke von etwa einem Fünftel Zelle
  (`echo_steht.jpg`, drittes Bild). Die Tintenanzeige sitzt in dieser Lücke.
- **Der blasse Inky und das graue Echo sehen sich ähnlich.** Inky wird mit verbrauchter Tinte
  heller (bestehende Budget-Anzeige) und ist bei halbem Budget fast so grau wie ein Echo.
- **Die Kugel vor Inky ist blass, im Flug kräftig,** weil sie Teil seines verblassten Bildes ist.

## 5. Tests und Bilder

- **Grün auf dem Endstand, von mir nachgefahren:** `flow_test`, Parität, `echo_anim_test` (neu),
  `facing_test`, `gesture_test`, `death_test`. **Grün laut Einbau-Durchgang:** `smoke_test`,
  `room_flow_test`, `story_test`, `replay_all` (123 Räume), `playthrough_all` (39 Level).
- `puzzle_rules.gd` und `tools/solver/` sind unverändert.
- **Bildfolgen** mit Zeitstempel: `wurf_rechts`, `wurf_links`, `echo_steht`, `saugen`,
  `saugen_links`, `echo_verloren`, dazu `wurf_fall`, `wurf_eilig`, `nass_welt3`, `nass_lampe`,
  `skin_rot`, `skin_nachtblau`, `skin_nachtblau_nass`.
- **Nicht geprüft:** die Bewegung selbst (nur Standbilder im Abstand von etwa 50 ms), das Gefühl
  am Handy, der Shader auf einem Gerät, der Raumwechsel mit stehenden Echos im Bild. Kein APK
  gebaut (nicht verlangt).
