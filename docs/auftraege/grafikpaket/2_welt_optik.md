# Welt-Optik: Hintergründe, Wände, Weltkarte, Boss (Fassung 2)

Alles reine Darstellung. Zellgröße, Kollision, Regeln und Solver bleiben unberührt.

## hintergrund/ (1290 x 2796)

| Welt | Dateien | Idee |
|---|---|---|
| 1 Notizbuch | `w1_1_hinten.jpg`, `w1_2_mitte.png`, `w1_3_vorne.png` | Karopapier voller Kugelschreiber-Gekritzel, in der Mitte nur ganz zart. Vorne Spiralbindung und Kleckse. |
| 2 Wüste | `w2_1_hinten.jpg`, `w2_2_mitte.png`, `w2_3_vorne.png` | Eine Schriftrolle: Pergament mit ausgefransten Rändern, Hieroglyphen-Spalten an den Seiten, oben und unten die Rollen. |
| 3 Schreibtisch | `w3_1_hinten.jpg`, `w3_3_vorne_schatten.png` | Nur Holz. Die zweite Datei ist ein weicher dunkler Rand, sonst nichts. Keine Mittelebene. |

- Auf Bildschirmbreite skalieren (cover), mittig. Ebenen 2 und 3 um 8 % größer anlegen.
- Parallaxe: Ebene 1 Faktor 0,03, Ebene 2 Faktor 0,08, Ebene 3 Faktor 0,16, bezogen auf
  Inkys Abstand zur Raummitte. In Welt 2 stehen die Rollen (Ebene 3) still, sie sind der
  Rahmen. Mit "Bewegung reduzieren" steht alles.
- Die Bildmitte ist bewusst ruhig, dort liegt das Spielfeld. Ebene 3 darf das Spielfeld
  nie überdecken.
- In `world_N.tres` ersetzt Ebene 1 das bisherige `background`. Für die Ebenen 2 und 3
  zwei neue optionale Felder im `WorldTheme` anlegen.
- Welt 1 hat kein Extrablatt unter dem Spielfeld: prüfen, dass Wände, Inky und Fallen auf
  dem Gekritzel klar lesbar bleiben. Wenn nicht, Ebene 2 im Bereich des Spielfelds
  ausblenden.

## wand/ (256 x 256, nahtlos kachelbar)

Die Wände zeichnet weiterhin `WallPainter`. Neu ist eine Textur als Füllung:

- `*_voll.png`: deckend mit Grundfarbe. `*_linien.png`: nur Linien, durchsichtig.
- Neues optionales Feld `wall_fill_texture` im `WorldTheme`. Füllung an Weltkoordinaten
  ausrichten, damit nichts an Zellgrenzen springt. Die Tuschekante bleibt.
- Welt 1 `w1_schraffur`, Welt 2 `w2_sandstein`, Welt 3 `w3_holz`.

## karte/

- `welt_1.png` bis `welt_3.png` (900 x 900): Spiralblock, Schriftrolle, Schreibtisch,
  jeweils auf einem Tintenklecks. Gesperrte Welt: entsättigt und abgedunkelt.
- Level-Knoten (200 x 200): `knoten_gesperrt`, `knoten_offen` (Papierfeld für die
  Levelnummer in Tintenfarbe), `knoten_geschafft` (Nummer in Papierfarbe, Haken im Bild),
  `knoten_boss` (Level 12), `knoten_bonus` (Level 13, blau).
- `pfad_punkt.png`: Punkt für die Wegstrecke zwischen den Knoten.

## boss/ (1290 x 2796, durchsichtig)

Zusatzebene nur in Level 12, zwischen Ebene 2 und Spielfeld:
`boss_w1_tintenfresser.png` (Tinte kriecht von den Rändern herein),
`boss_w2_auge.png` (Auge des Ra über dem Spielfeld, Risse),
`boss_w3_lampe.png` (alles dunkel, nur der Lichtkegel der Lampe, darf langsam atmen).
HUD und Spielfeld müssen voll lesbar bleiben.

## Abnahme

- Je Welt ein Screenshot eines normalen Raums und des Boss-Levels, dazu die Weltkarte
  mit allen fünf Knoten-Zuständen, unter `docs/screenshots/welt_optik/`.
- Bildrate am Handy messen. flow_test und Parity-Check grün. Dann Halt.
