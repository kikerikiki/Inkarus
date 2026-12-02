# Stil-Skins für Inky

Sieben Skins, die Inkys Zeichenstil ändern, nicht nur die Farbe. Jeder Ordner enthält
dieselben sechs Streifen wie `textures/player/anim/` (idle, run, jump, fall, land, death,
96 x 96 px pro Bild, gleiche Bildzahlen, gleiche Fußlinie) plus `meta.json` und ein
`vorschau.png` für die Skin-Auswahl.

| Ordner | Name | Idee |
|---|---|---|
| `bleistift` | Bleistift | Graphitgrau mit Papierkorn, skizzierter doppelter Umriss |
| `kuli` | Kugelschreiber | blau gekritzelt |
| `aquarell` | Aquarell | violett nach türkis verlaufend, weicher Rand |
| `pixel` | Pixel | grobe Pixel, vier Grautöne |
| `tippex` | Tipp-Ex | weiß mit dunklem Umriss |
| `stempel` | Stempel | rot, fleckig wie ein Stempelabdruck |
| `leuchtstift` | Leuchtstift | schwarz mit türkisem Leuchtrand |

## Einbau

- Ordner nach `game/textures/player/skins/<id>/` legen.
- Einträge aus `skins_neu.json` an `data/skins.json` anhängen. Sie nutzen das dort schon
  vorgesehene Feld `anim_dir`. Die Sternzahlen sind Vorschläge.
- Ein Skin mit `anim_dir` wird OHNE Farbmaterial gezeichnet (die Bilder sind schon
  fertig eingefärbt). Die sechs Farb-Skins bleiben wie sie sind.
- `pixel` ohne Filterung zeichnen (nearest), sonst wird er matschig.
- Wurf, Einsaugen, Echo und Effekte bleiben für alle Skins in Tintenschwarz, bis es
  dafür eigene Streifen gibt.
- Skin-Auswahl: erst die Farben, dann die Stile, mit `vorschau.png`.
- Der Stempel ist rot. Rot heißt im Spiel sonst "tödlich": prüfen, ob das in Räumen mit
  Stacheln oder Radiergummi verwirrt, und im Bericht vermerken.

## Abnahme

- Je Skin ein Screenshot in Welt 1, 2 und 3 unter `docs/screenshots/skins/`: Hebt sich
  Inky überall klar vom Hintergrund ab?
- flow_test grün. Dann Halt.
