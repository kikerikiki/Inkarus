# Effekte und Menüs

Reine Darstellung, keine Regeländerung. Kein Effekt darf einen Spielzug verzögern:
alles läuft parallel, Eingaben puffern. Mit "Bewegung reduzieren" entfallen Spritzer,
Staub, Tropfspur und der Wisch (dann harter Schnitt mit kurzem Überblenden).

## effekte/

Streifen, Maße und fps stehen in `effekte/meta.json`. Alles Tintenschwarz, wird über das
Skin-Material in Inkys Farbe gezeichnet.

| Datei | Wann |
|---|---|
| `spritzer_landung.png` (8 Bilder, 192) | Inky landet nach einem Fall von 2 Zellen oder mehr. Unterkante = Boden. |
| `spritzer_wurf.png` (6, 192) | Beim Loslassen des Wurfs am Startpunkt der Kugel, zeigt nach rechts, in Wurfrichtung drehen. |
| `spritzer_tod.png` (10, 288) | Beim Tod, mittig auf Inky. Zusammen mit der Todes-Animation. |
| `staub.png` (6, 192 x 96) | Bei jeder Landung, auch kleinen. Auch wenn ein Block oder Brocken aufsetzt. |
| `funkeln.png` (8, 192) | Beim Einsammeln von Fetzen und Tintenfass. |
| `tropfspur.png` (5 Bilder zu 64) | Bild 1 bis 3 Kleckse, 4 und 5 Fußabdrücke. Alle zwei Zellen einen Klecks hinter Inky auf den Boden setzen, über 3 Sekunden ausblenden, höchstens 12 gleichzeitig. |
| `stern_leer.png`, `stern_voll.png`, `stern_voll_blau.png` (200) | Sterne. Der blaue ist der Tropfen-Stern. |
| `stern_plopp.png`, `stern_plopp_blau.png` (8, 240) | Am Levelende ploppen die verdienten Sterne einzeln rein, 0,25 s Abstand, je mit Ton-Einhängepunkt. Danach steht `stern_voll`. |
| `wisch_karte.png` (645 x 1398, Graustufen) | Raumwechsel als Tintenwisch: Vollbild-Shader zeichnet Tintenschwarz, wo der Kartenwert unter einem Schwellwert liegt. Schwellwert 0 bis 1 in 0,3 s (Tinte zieht von oben über das Bild), Raum tauschen, dann dieselbe Karte gespiegelt 0,3 s wieder auf. Weiche Kante von etwa 0,03. |

## menue/

- **Knöpfe:** `knopf_gross`, `knopf_mittel`, `knopf_klein`, je normal, `_gedrueckt` und
  `_umriss` (für Nebenaktionen). `knopf_rund` für Icons. Schrift in Papierfarbe, auf
  `_umriss` in Tintenfarbe, mittig auf der Pille (die Tropfen unten zählen nicht mit).
  Nicht in die Breite ziehen, die drei Größen verwenden. Beim Antippen `_gedrueckt` plus
  kurzes Stauchen. Dieser Stil gilt überall: Titel, Pause, Einstellungen, Levelende,
  Karte, Skins.
- **Icons** (`icons/`, 128 px): pause, neustart, zurueck, ton_an, ton_aus, einstellungen,
  schloss, haken, weiter, karte, schliessen. `_hell` auf Tintenknöpfen, `_dunkel` auf
  Papier. Ersetzen die bisher im Code gezeichneten HUD-Symbole.
- **Levelende:** `karte_levelende.png` als Hintergrund, darauf Titel, drei Sterne mit
  Beschriftung (Geschafft, Sparsam, Tropfen), `knopf_mittel` "Weiter", links und rechts
  `knopf_rund` mit neustart und karte. `karte_dialog.png` für Pause und Abfragen.
- **Tintenanzeige:** eine Reihe Tropfen, `tinte_voll.png` und `tinte_leer.png`, so viele
  wie das Budget des Raums. Beim Wurf springt der letzte volle Tropfen auf leer
  (`tinte_verbraucht_klecks.png` kurz einblenden), beim Zurückholen füllt er sich wieder.
  Der letzte volle Tropfen pulsiert, weil der Wurf damit tödlich ist. Ersetzt die alte
  Tintenleiste.
- **Skins** (`skins/`): `skin_<id>.png` als Vorschau je Farbe, bei gesperrten
  `skin_gesperrt_auflage.png` darüber und die nötige Sternzahl darunter. Die Bilder sind
  nur Vorschau, im Spiel färbt weiter das Skin-Material.

## erklaerkarten/

Eine Zeichnung (480 x 300) je Eintrag in `notes.json`, Dateiname = `id`. Auf der
Erklärkarte über dem Text zeigen, im Notizen-Bildschirm als kleines Bild neben dem Titel.
Rot = so nicht, Blau = so geht es. Drei Karten enthalten Schrift im Bild (`presse`,
`dauernass`, `fass`), das beim Übersetzen beachten.

## Abnahme

- Screenshots unter `docs/screenshots/effekte_menue/`: Titel, Pause, Einstellungen,
  Levelende mit 1, 2 und 3 Sternen, Skin-Auswahl, HUD mit Tintenanzeige, drei
  Erklärkarten, der Wisch in der Mitte.
- Kein Bildschirm verwendet noch den alten Knopf-Stil.
- Bildrate am Handy bei Tod und Raumwechsel messen. flow_test und Parity-Check grün.
  Dann Halt.
