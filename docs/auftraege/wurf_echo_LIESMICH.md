# Inky: Wurf, Einsaugen, Echo (Fassung 3)

Erzeugt aus den vorhandenen IDLE-Bildern. Format wie `textures/player/anim/`:
Streifen mit 96 x 96 px pro Bild, Inky gleich groß und auf derselben Fußlinie wie in
`idle.png`. Inky schaut nach rechts, für links spiegeln. `512/` enthält dieselben
Streifen in voller Auflösung. Einträge für `meta.json` stehen in `96/meta_neu.json`.

| Datei | Bilder | fps | Schleife | Wofür |
|---|---|---|---|---|
| `throw.png` | 10 | 20 | nein | Inky lehnt sich zurück, **vor ihm** wächst eine runde Tintenkugel, dann schnellt er vor und die Kugel löst sich in Bild 7. Danach schwingt Inky ohne Tinte aus. |
| `ink_shot.png` | 6 | 14 | ja | Die Kugel im Flug, zeigt nach rechts, in Flugrichtung drehen. Rückweg beim Einsaugen: dieselbe Grafik, Richtung Inky. |
| `echo_spawn.png` | 12 | 20 | nein | Bild 1 bis 4: Echo wächst aus der Lache. 5 bis 8: wackelt kurz aus. 9 bis 12: trocknet von Schwarz zu Grau. |
| `echo_dry.png` | 1 | - | - | Das stehende Echo: grau, matt, eingetrocknet. **Völlig starr, keine Bewegung.** |
| `echo_dissolve.png` | 8 | 16 | nein | Echo wird wieder nass und zerfließt zur Lache. Für Einsaugen und für verlorene Echos. |
| `suck.png` | 8 | 18 | nein | Inky fängt die zurückkommende Kugel auf, bläht sich kurz, federt zurück. |

## Ablauf

Wurf: `throw` Bild 1 bis 7. Mit Bild 7 erscheint `ink_shot` genau dort, wo die Kugel im
Streifen zuletzt war: Punkt (86, 36) im 96er-Bild, gespiegelt bei Blick nach links.
Ab da zeigt `throw` keine Tinte mehr, es gibt also nie zwei Kugeln. Das Geschoss fliegt
in einem flachen Bogen zum Ziel, **Position jedes Bild weich berechnen**, nicht in
Zellschritten springen. Dann `echo_spawn`, danach bleibt `echo_dry` stehen.

Einsaugen: `echo_dissolve`, dann `ink_shot` zurück zu Inky, bei Ankunft `suck`.

## Regeln

- Das Echo bewegt sich nach dem Auswackeln nicht mehr. Kein Wabern, kein Tropfen, kein
  Atmen. Es ist getrocknete Tinte.
- Skins: Das trockene Echo ist bewusst grau und wird **nicht** in der Skin-Farbe
  eingefärbt, höchstens ein Hauch davon. Die nassen Bilder (Kugel, Wachsen, Zerfließen)
  bekommen die Skin-Farbe wie Inky.
- Reine Darstellung, keine Regeländerung. Eingaben während der Animation puffern, die
  Spielzüge dürfen sich nicht träger anfühlen.
