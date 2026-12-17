# Elemente ohne neues Bild (Lauf N7, Strang E)

Alles, was im Spiel noch im alten Stil gezeichnet wird (Lauf N7, Teil 2 und 4b ersetzen nur Block, Ausgang, Tropfen,
Stacheln, Platte, Haken, Waagschale, Faltboden, Dunkel, Wasser, Koi und in Welt 3 zusätzlich Tür, Seidenpapier,
Leiter, Schere, Schiffchen, leere Stelle, Fächer). Jede Zeile hat einen Ausschnitt (4 x 4 Zellen) in
`ohne_bild/<Datei>.png` und einen Satz zur Lesbarkeit. Die Sammelblätter `ohne_bild/blatt_01..04.png` zeigen
alle Ausschnitte nebeneinander (Reihenfolge wie unten). Die Bilder stehen auf dem neuen Boden (nach dem Zusammenführen neu erzeugt,
mit `APPDATA` unter `build/n7/haupt`).

Erzeugen (ein Lauf, ein Fenster, alle Bilder):

```
export APPDATA="C:\dev\Inkarus\build\n7\e\appdata" INKARUS_LANG=de
"C:/Users/07080/Godot/current/Godot_v4.6.1-stable_win64.exe" --path game --script res://../tools/dev/n7_elemente_shots.gd -- --out=docs/screenshots/n7/e/ohne_bild
git checkout -- game/default_bus_layout.tres
```

Wo es einen echten Raum gibt, steht er in der Spalte „Raum“. Wo nicht, ist es ein kleiner Probe-Raum aus
`tools/dev/n7_elemente_shots.gd` (Welt 1); das ist keine echte Aufgabe, nur das Zeichen auf einem Boden.

## Welt 1 (Heft)

| Element | Zeichen | Raum | Datei | Lesbarkeit |
|---|---|---|---|---|
| Radiergummi | x | w01_06_01 | x_radiergummi | Rot-weißer Block mit roter Strichellinie, klar als Gefahr lesbar; passt als Zeichnung gut zum Heft. |
| Platzierungspunkt | o | w01_09_01 | o_platzierungspunkt | Dünner blauer Strichkreis, gut zu sehen, aber deutlich leiser als die gemalten Elemente. |
| Tintenfass | i | w01_11_01 | i_tintenfass | Dunkle Flasche mit Korken, auf den ersten Blick lesbar, sitzt mit seinem Strich-Stil noch fremd neben den gemalten Bildern. |
| Rift | R | w01_10_01 | r_rift | Graublauer Wirbel, gut lesbar als Durchgang, das Paar erkennt man an den zwei gleichen Wirbeln. |
| Sticky Note | N | w01_10_02 | n_sticky_note | Hellgelber Zettel auf dem Rand, zart und flach; liest sich als Notizzettel, aber blass (und es ist ein Gelb im Stil des Hefts, kein Signalgelb). |
| Tintenfresser | k | w01_11_02 | k_tintenfresser | Schwarzer Fellklumpen mit Augen, hebt sich gut vom Heft ab. |
| Geheimer Ausgang | X | w01_07_03 | x_geheimer_ausgang_w1 | Nur ein feiner blauer Riss; absichtlich fast unsichtbar, auf diesem Ausschnitt gerade noch zu finden. |
| Tür D | D | w01_04_01 | tuer_w1 | Blaue Kiste mit Schloss-Raute, klar als Tür der Gruppe lesbar. |
| Tür F | F | w01_13_03 | tuer2_w1 | Zeigt hier ebenfalls das Blau mit Raute; Gruppe 2 ist nur an der Marke zu unterscheiden. |
| Leiter H | H | w01_07_01 | leiter_w1 | Braune Leiter, sehr gut lesbar. |
| Lichtfalle L (außerhalb Welt 3) | L | Probe | lichtfalle_w1 | Hängende graue Lampe mit rotem Glas; liest sich eher als Lampe, die Falle erkennt man nur, wenn man die Karte kennt. |
| Dünnes Papier p (außerhalb Welt 3) | p | Probe | papier_w1 | Dünner heller Streifen mit gestricheltem Rand, lesbar als Brücke, aber sehr leise. |
| Tintensauger | V | Probe | tintensauger | Grauer Trichter, einfach und eindeutig. |
| Kaffeefleck | c | Probe | kaffeefleck | Brauner Fleck mit Spritzern, eindeutig. |
| Förderband | [ ] | Probe | foerderband | Zwei schwarze Balken mit Pfeilen, Richtung gut zu lesen. |
| Sperrzone | f | Probe | sperrzone | Rosa Schraffur, deutlich als Sperrfläche, aber blass; das Rot ist hier zu schwach für „tödlich“. |
| Zahnrad | G | Probe | zahnrad | Graues Zahnrad, eindeutig, aber blass und ohne Hinweis, ob es gerade zu oder offen ist. |
| Zahnlücke | j | Probe | zahnluecke | Dunkler Kasten mit Zähnen und kleinem Tropfen, gut lesbar als Falle für Tinte. |
| Magnet | m | Probe | magnet | Rot-blauer Hufeisenmagnet, sofort verständlich; das Rot gehört sonst nur zu Tödlichem (offener Punkt). |
| Redacted | h | Probe | redacted | Auf dem Bild leer: Das Element ist erst sichtbar, wenn Inky angrenzt; das ist Absicht (reine Darstellung der Regel). |
| Klebestreifen | t | Probe | klebestreifen | Flacher blaugrauer Streifen auf dem Boden, lesbar, aber schmal. |

## Welt 2 (Wüste)

| Element | Zeichen | Raum | Datei | Lesbarkeit |
|---|---|---|---|---|
| Tür D | D | w02_02_02 | tuer_w2 | Wie in Welt 1: blaue Kiste mit Raute, auf braunem Grund gut lesbar. |
| Leiter H | H | w02_01_03 | leiter_w2 | Braune Leiter auf braunem Grund, etwas kontrastarm, aber die Sprossen tragen. |
| Sand | a | w02_01_01 | sand_w2 | Körniger Sandblock, lesbar als Sand; zeigt nicht, dass er nichts trägt. |
| Brocken | O | w02_02_01 | brocken_w2 | Dunkle Kugel mit hellen Kerben, hebt sich gut ab. |
| Rissige Wand | % | w02_02_02 | rissige_wand_w2 | Wand mit Rissen, deutlich anders als die ganze Wand daneben. |
| Glut | g | w02_06_01 | glut_w2 | Dunkle Zelle mit orange Funken; klar als Hitze lesbar (Orange, kein Rot, kein Gelb). |

## Welt 3 (Origami)

| Element | Zeichen | Raum | Datei | Lesbarkeit |
|---|---|---|---|---|
| Frosch links | ( | w03_06_02 | frosch_links_w3 | Grüner Faltfrosch, sehr gut lesbar, hebt sich vom Boden ab. |
| Frosch rechts | ) | w03_05_01 | frosch_rechts_w3 | Wie links, spiegelverkehrt; die Schleuderrichtung ist nur an der Blickrichtung zu erkennen. |
| Geheimer Ausgang | X | w03_11_03 | x_geheimer_ausgang_w3 | Feiner Riss mit Papierecke, sehr zurückhaltend; auf dem Origami-Boden etwas besser zu sehen als im Heft. |

## Welt 4 (Regen)

| Element | Zeichen | Raum | Datei | Lesbarkeit |
|---|---|---|---|---|
| Tür D | D | w04_03_02 | tuer_w4 | Blaue Kiste auf grauem Regenboden, kontrastreich. |
| Leiter H | H | w04_10_02 | leiter_w4 | Braune Leiter auf grauem Grund, gut lesbar. |
| Wolke | K | w04_09_01 | wolke_w4 | Graue Regenwolke, gut lesbar; ihre Breite von drei Zellen sieht man im Ausschnitt. |
| Wolken-Stopper | I | w04_10_01 | stopper_w4 | Kleiner blauer Pin an einem Stiel, nicht auf den ersten Blick als Stopper zu verstehen. |
| Weichpapier | u | w04_05_01 | weichpapier_w4 | Heller Streifen mit Haltepunkten, gut als Steg lesbar. |
| Löschblatt | v | w04_08_01 | loeschblatt_w4 | Sehr blasser lila Streifen am Boden; schwach, auf dem Regenboden kaum zu sehen. |

## Welt 5 (Tuschebild)

| Element | Zeichen | Raum | Datei | Lesbarkeit |
|---|---|---|---|---|
| Tür D | D | w05_01_03 | tuer_w5 | Goldene Tür im Rahmen, gut lesbar. |
| Leiter H | H | w05_10_01 | leiter_w5 | Braune Leiter auf Tuschegrund, gut lesbar. |
| Papierlaterne | l | w05_05_01 | lampe_w5 | Laterne mit goldenem Lichtkegel, sehr gut lesbar (Gold = Licht). |
| Siegel (Presse) | z | w05_09_01 | presse_w5 | Rot-weißes Siegel mit Pfeilen nach unten, gut lesbar als Stampfer; Rot für Tödliches passt. |
| Pinselpunkt rechts | e | w05_01_01 | pinselpunkt_w5 | Blauer Kreis mit Pfeil nach rechts auf Tuschestrich, gut lesbar. |
| Pinselpunkt links | w | w05_03_02 | pinselpunkt_links_w5 | Wie rechts, Pfeil nach links. |
| Pinselpunkt hoch | n | w05_02_01 | pinselpunkt_hoch_w5 | Wie rechts, Pfeil nach oben. |
| Bambus | Y | w05_08_01 | bambus_w5 | Grüner Spross, gut lesbar; ob er schläft oder wächst, zeigt nur seine Neigung. |
| Altes Echo | A | w05_02_02 | altes_echo_w5 | Graue Gestalt über grünem Pfeilblock, lesbar, aber blass gegen den Hintergrund. |

## Nicht im Ausschnittssatz

- Inky, Echos (trocken, nass, Statue), Skins, Frosch-Echo, Tintenfleck-Tode und Effekte: laut Auftrag unverändert, brauchen Handlung im Raum.
- Kranich und Origami-Hintergrund (Strang R), Pinsel-Figur: gehören nicht zu den Elementen.
- Platten/Türen-Gruppenmarken (Raute, Ring) und die Wolken-Regenlinien: nur Beiwerk der neuen Bilder.

## Zum Kontur-Schalter

`N7Stil.KONTUR` (in `game/scripts/puzzle/n7_stil.gd`) ist leer. Eintrag eines Streifennamens (zum Beispiel
`"tintenfass"`) legt eine 2-px-Kontur in der Dunkelfarbe der Welt um dieses Element. Für keines eingeschaltet.
Am ehesten würde er dem Platzierungspunkt, dem Löschblatt, der Sperrzone und dem Klebestreifen helfen, die im
Vergleich zu den gemalten Elementen blass sind.
