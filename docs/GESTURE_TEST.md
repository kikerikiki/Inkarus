# Steuerungs-Teststand — 5. September 2026

## Entscheidung

Tippen läuft; Ziehen vom Ritter wirft; Ziehen vom Echo zum Ritter saugt.
Diese Variante trennt Absichten schon am Beginn der Geste und bewahrt das
Bild, dass die Tinte aus dem eigenen Körper kommt. Es gibt keinen Umschalter.

- Ein Tap wirft oder saugt niemals, auch nicht innerhalb der Wurfreichweite.
- 24 logische Pixel Bewegung unterscheiden Ziehen von kleinem Fingerzittern.
- Eine Wurfgeste beginnt in der Ritterzelle. Während des Ziehens erscheinen
  Wurfziele, Verbindung, Zielmarkierung und Landeposition; ungültige Ziele
  haben eine rote Markierung und einen konkreten Grund.
- Eine Saugbewegung beginnt auf einem nassen oder trockenen Echo und endet
  beim Ritter. Ein Tap auf eine trockene Statue bedeutet darauf laufen.
- Loslassen außerhalb des Feldes, OS-Abbruch, Fokusverlust oder Neustart
  verwerfen die Geste. Weitere Finger übernehmen keine begonnene Geste.
- Reichweite, Sichtlinie, Tintenbudget, blockierte Ziele und Klebestreifen
  erhalten unterscheidbare Rückmeldungen. Keine Regeländerung am Puzzle-Kern.
- Nass: blau, Tropfen und flüssiger Rand. Trocken: feste Figur mit geradem
  Sockel. Der Unterschied wird durch Form und Farbe getragen.

## Layout

Spielfeld und Hintergrund verwenden die tatsächliche Viewporthöhe. Das
Hintergrundloch unterhalb von 16:9 entfällt. Die äußeren 48 logischen Pixel
oben/unten bleiben bei den geprüften Buttons frei; Navigation und Neustart
wurden entsprechend eingerückt. Bei 1440 Pixel Breite entspricht das
96 Gerätepixeln. Eine Prüfung weiterer Kameraaussparungen bleibt gerätespezifisch.

## Nachweise

- `tools/dev/gesture_test.gd`: erste zehn Level jeweils in 360×640,
  360×800 und 360×840 durch tatsächliche ScreenTouch-/ScreenDrag-Ereignisse
  gelöst. Nach jeder Aktion Vergleich mit dem beabsichtigten Regelzustand,
  nicht nur Prüfung des Endsieges. 0 Fehler.
- Zusätzliche Fälle: Fingerzittern, Loslassen außerhalb, OS-Abbruch,
  Reset bei gedrücktem Finger, Tap auf Statue ohne Saugen, gezieltes Saugen,
  nasses Echo und dessen Rückholung, Budget/Reichweite/Sichtlinie. 0 Fehler.
- `tools/dev/touch_aspect_test.gd`: sichtbare Buttonpositionen einschließlich
  Welt 5 nach Scrollen, Levelkachel, Spielziel, Nochmal, Neustart, Menü,
  Einstellungen und Zurück. Alle drei Formate, Randabstände, genau eine
  ausgelöste Aktion pro Button-Tap: 0 Fehler.
- `tools/dev/flow_test.gd`: Neustart während Bewegung und während neuer
  Wurfgeste, UI-Flow und Speicherisolation: 0 Fehler.
- Eigener Desktop-Durchgang durch Level 1–10 mit Maus-Touch-Emulation und
  tatsächlichen Klicks/Ziehbewegungen: alle gelöst, keine unbeabsichtigte
  Tintenaktion. Das ist kein Nachweis für einen menschlichen Daumen.
- Samsung ist zum Abschluss nicht mehr per ADB verbunden. Der neue Build
  muss vor der Content-Runde auf dem Gerät gespielt werden.

## Gerätebuild und nächster Prüfpunkt

`build/inkarus-gesture-test.apk`, Android arm64, Debug-Signatur,
Paket `dev.kiki.inkarus`. Eine vorhandene `com.kiki.inkarus` ist eine andere
Installation; sie wird nicht ersetzt.

Jetzt zehn Level am Handy spielen, insbesondere direkt neben den Ritter
tippen, vom Ritter werfen, ein Echo zurückziehen und einen Wurf durch
Loslassen außerhalb abbrechen. Erst nach diesem Prüfpunkt folgt Content.

## Für die spätere Content-Runde vorgemerkt

Beim eigenen Durchgang wirken w1_03, w1_04, w1_05 und w1_08 stark wiederholt:
derselbe Wurf links und dann auf die mittlere Plattform; die zusätzlichen
Mechaniken sind für diese Lösung nicht nötig. Damit betrifft der Befund
nicht nur die bereits dokumentierten Duplikate in Welt 4.
Noch keine Level geändert und keine Entwürfe gelöscht.
