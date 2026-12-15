# Wo die alten Kritzel-Bilder noch vorkommen (Lauf W1, nur gemeldet, nichts geändert)

Altes Bild = Karopapier mit blauem Gekritzel und Kleckse (`textures/worlds/w1_1_hinten.jpg`) oder das
Notizbuch mit blauem Stern (`textures/map/welt_1.png`).

| Wo | Bild | Datei / Code |
|---|---|---|
| Weltkarte (Übersicht der Welten), ganzer Hintergrund | altes Karopapier mit Kritzeln | `world_map.gd` `_set_background(1)` nimmt `theme.background` von Welt 1 (`w1_1_hinten.jpg`); deshalb steht `background` in `themes/world_1.tres` noch |
| Weltkarte, Bild von Welt 1 | Notizbuch mit blauem Stern, blauen Zacken und Spirale | `textures/map/welt_1.png` |
| Weltenwahl: Bild und Name der Welt 1 | wie oben | `OverviewCanvas._picture` lädt `welt_1.png` |
| `parked_replay.gd` (nur Prüfung) | liest `theme.background` | kein Bild sichtbar |

Kein blaues Gekritzel, aber Heftpapier mit schwarzen Klecksen in den Ecken (nicht Teil dieses Auftrags, nur zur Kenntnis):

| Wo | Datei |
|---|---|
| Menü-Hintergrund: Einstellungen, Skin-Auswahl, Notizen, Bildfolgen-Unterlage | `textures/menu/hintergrund_menue.jpg` über `UiKit.menu_background()` |
| Weltkarte: Abdunklung beim Start-Wechsel | `world_map.gd` Zeile um 639, `UiKit.menu_background()` |
| Titelbild | `textures/title/01_papier.png`, `titel_*.png` (nicht geprüft, ob blaues Gekritzel darauf ist) |

Erklärkarten (`textures/notes/*.png`, `note_card.gd`): nicht einzeln geöffnet; sie haben ihr eigenes Papier,
das Karo-Kritzel-Bild kommt in ihrem Code nicht vor. Nicht geprüft, ob einzelne Kartenbilder blaues Gekritzel
als Zeichnung enthalten.

Ebenfalls noch da, aber bewusst: `HalfDrawing` (halbe Zeichnungen, Bleistiftskizzen von Berg, Geist, Linien) liegt weiter
über dem Raumhintergrund von Welt 1 (Lauf T6, A1); sie haben noch ihre leichte Parallaxe (`HalfDrawing.FACTOR`).

Nachgeprüft (Haupt-Agent): Titelbilder (`textures/title/*`, 9 Bilder) und alle Erklärkarten (`textures/notes/*.png`,
65 Bilder) einzeln angesehen. Keines zeigt das blaue Gekritzel oder das Karopapier von Welt 1. Die Karten haben
cremefarbenes Papier mit rosa schraffiertem Boden, das Titelbild Linienpapier, Logo und Kleckse.
