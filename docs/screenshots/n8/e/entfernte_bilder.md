# Aus dem Export genommen (Lauf N8, Strang E)

Nicht gelöscht, nur in `exclude_filter` beider Android-Presets von `game/export_presets.example.cfg`:

| Datei | Quelldatei | importiert (.ctex) | Warum nichts mehr lädt |
|---|---:|---:|---|
| `textures/objects/leiter.png` | 2 661 B | 4 042 B | Streifen `leiter` nur noch Rückfall; seit N8 hat jede der fünf Welten ein gemaltes `leiter.png` |
| `textures/objects/tuer_auf.png` | 18 460 B | 24 098 B | Streifen `tuer_auf` nur noch Rückfall; jede Welt hat `tuer` (Welt 3: Ziehharmonika, sonst Tür und Tür2) |

Summe entfernt (importiert): 28 140 B.
Neu importiert (34 neue Elementbilder unter `textures/n7/elemente/welt1..5/`, verlustbehaftet): 220 818 B,
dazu die beiden überschriebenen Bilder `welt3/schere.png` (7 428 B) und `welt3/seidenpapier.png` (3 244 B).
Unterschied also rund +0,19 MB (erlaubt: 1,5 MB). Größte neue Posten: `welt4/wolke.png` 14,7 KB,
`welt3/schere_warnung.png` 12,1 KB, `welt2/glut.png` 9,8 KB.

Bewusst NICHT entfernt, obwohl es ein neues Bild gibt: alle anderen alten Elementstreifen
(radiergummi, wurfpunkt, tintenfass, sticky_note, rift, sand, sand_fest, brocken, risswand, glut_*, weichpapier,
loeschblatt, wolken_stopper, wolke, lampe, laterne, siegel_*, presse_*, bambus*, pinselpunkt_*, seidenpapier, schere).
Gründe: Sie sind der Rückfall, wenn ein Raum per `look`/`skin` die Optik einer Welt ohne dieses Bild zeigt;
Sand fest, Glut frisst/gelöscht, Weichpapier gerissen, Seidenpapier-Reißen (Rückfall), Schere (Treffer-Masken der
Flugbögen) und Tintenfass leer werden weiter mit dem alten Streifen gezeichnet.
`Sperrzone`, `Klebestreifen` u. a. ohne neues Bild: unverändert.
