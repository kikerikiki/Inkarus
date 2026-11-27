# Elemente (Runde 5, Teil F1)

Zwei Testräume (`game/levels/test_elements.level`, kein Teil des Spiels)
zeigen jedes Element im Stil jeder der drei Welten. Erzeugt mit
`tools/dev/element_sheet.gd`.

**Abweichung vom Auftrag:** Verlangt war ein Screenshot pro Element. Es sind
zwei Bilder pro Welt, auf denen alle Elemente stehen; die Tabellen unten
sagen, wo.

| Welt | Raum 1 (Läufe) | Raum 2 (Einzelstücke und Zustände) |
|---|---|---|
| 1 Notizbuch | ![](screenshots/elements/welt1_1.jpg) | ![](screenshots/elements/welt1_2.jpg) |
| 2 Wüste | ![](screenshots/elements/welt2_1.jpg) | ![](screenshots/elements/welt2_2.jpg) |
| 3 Schreibtisch | ![](screenshots/elements/welt3_1.jpg) | ![](screenshots/elements/welt3_2.jpg) |

## Raum 1: einzeln, als Lauf von drei Zellen, neben einer Wand

Von oben nach unten, je Band links einzeln, Mitte als Lauf, rechts an der
Wand:

| Band | Element | Wie gezeichnet |
|---|---|---|
| 1 | Leiter | Ein Objekt pro senkrechtem Lauf: zwei durchgehende Holme, Sprossen in gleichem Abstand über die ganze Länge, runde Enden. |
| 2 | Sand | Eine körnige Fläche pro Lauf, oben gepunktete Kante; gefüllte Zellen sind ein dunkler Block. |
| 3 | Dornen | Eine durchgehende Zahnreihe auf einer Grundlinie. |
| 4 | Papier | Ein Blatt pro Lauf mit Dicke und Schatten; gerissene Zellen sind eine Lücke mit Fetzen. |
| 5 | Pfütze | Pro Zelle gezeichnet (Wellen, gefüllt dunkel); die Wellenlinie schließt an die Nachbarzelle an. |

## Raum 2: Einzelstücke

| Zeile | Elemente von links nach rechts |
|---|---|
| 1 | Lampe mit Lichtkegel, Kaffeefleck, Ausgang |
| 2 | Presse (offen: gestrichelt, zeigt den nächsten Schritt), Zahnlücke |
| 3 | Druckplatte, Tür, Waage (zwei Schalen an Ketten) |
| 4 | Zettel, Tintenfass, Platzierungspunkt, Riss-Paar |
| 5 | Radiergummi, Schiebeblock (Kiste), Brocken (Stein), Radiergummi als Lauf |

## Gemeinsame Handschrift

- Strichstärke: die Wandlinie der Welt (`wall_line_width`), Läufe einen
  halben Pixel dünner.
- Wackeln: jede lange Linie ist ein Polygonzug mit Versatz aus dem
  Zell-Hash (`WallPainter._hs`). Nichts ist zufällig, nichts flackert.
- Farben: Tinte der Welt für Linien; Rot nur für Gefahr (Dornen, Presse,
  Abgrund); Gold nur für Licht und Sterne; Braun nur für Kaffee und Sand.

## Nicht als Lauf gezeichnet

- **Türen und Falltüren** bleiben pro Zelle (`door_cell.gd`); nebeneinander
  liegende Falltüren haben eine Naht.
- **Förderband, Sperrzone, Klebestreifen** kommen in keinem der 123 Räume
  vor und sind unverändert.
- **Radiergummi, Druckplatte, Riss, Zettel, Tintenfass, Ausgang** sind
  weiter Sprites aus früheren Runden.
