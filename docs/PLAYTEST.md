# Spieltest — Checkliste für Kiki

Build: `build/inkarus-3-welten.apk` (arm64, Debug, Paket `dev.kiki.inkarus`).
Installieren: `adb install -r build/inkarus-3-welten.apk`. Enthält alle drei
Welten (39 Level, 123 Räume).

Alles im Build ist maschinell über Touch-Ereignisse geprüft. **Kein Mensch
hat es am Handy gespielt.** Die Stellen unten sind die, bei denen ich mir beim
Spielgefühl am wenigsten sicher bin, in dieser Reihenfolge.

## Welt 1: die zehn unsichersten Stellen

1. **Die Wurf-Geste in Level 2, Raum 1.** Karte „Zieh von Inky weg und lass
   los“ plus wandernder Fingerring. Frage: Kommt jemand, der das Spiel nicht
   kennt, in unter 20 Sekunden auf die Geste? Wenn nein, ist alles Weitere
   egal.
2. **Zurückholen in Level 2, Raum 3.** Die Geste beginnt auf dem Echo in der
   Grube, zwei Zellen unter Inky. Der Ring erscheint erst, wenn die Tinte
   aufgebraucht ist. Trifft der Daumen das Echo, obwohl es klein und tief
   liegt?
3. **Die Erklärkarte liegt oben am Rand.** Sie verschwindet mit der ersten
   Aktion. Frage: Wird sie überhaupt gelesen, oder ist sie weg, bevor man
   hinschaut? Verdeckt sie bei hohen Räumen etwas (Level 7, Raum 2)?
4. **Der Undo-Raum (Level 3, Raum 2).** Er soll einen in die Sackgasse
   laufen lassen und dann Undo zeigen. Frage: Merkt man, DASS man festsitzt,
   oder tippt man ratlos herum? Es gibt keine Meldung „Sackgasse“.
5. **Undo neben Restart.** Beide unten, 24 px Abstand. Ein Fehlgriff ist
   rücknehmbar, aber stört er?
6. **Tempo.** Schritt 0,09 s (schneller bei langen Wegen), Kamerafahrt
   0,35 s. Eine vorgemerkte Eingabe beschleunigt die laufende Animation auf
   das 1,7-Fache. Fühlt sich das flüssig an oder hektisch?
7. **Die Karte.** Inky läuft höchstens 1,2 s; ein Tap auf den Knoten, auf dem
   er steht, startet das Level. Frage: Ist klar, dass der erste Tap nur
   hinläuft und erst der zweite (oder „Start“) startet? Stört das Scrollen
   den Tap?
8. **Sterne fliegen an den Knoten.** Dauert mit Pfad-Nachzeichnen und Inkys
   Schritt rund 2 Sekunden, in denen die Karte keine Eingabe annimmt. Zu
   lang?
9. **Die Farben.** Blass (Tinte verbraucht) gegen nass (helleres Echo mit
   blauem Rand) gegen trocken (volle Farbe, gerader Sockel). Am Desktop
   unterscheidbar; ob auf einem kleinen, hellen Display im Freien, weiß ich
   nicht. Altgold hat den geringsten Kontrast (3,6 zu 1 gegen das Papier).
10. **Der geheime Ausgang (Level 7, Raum 2).** Er liegt in der Grube, in die
    man sonst nicht fallen will, und hat nur einen kaum sichtbaren
    Tintenspritzer. Findet ihn jemand ohne Hinweis? Wirkt es wie ein Fund
    oder wie ein Fehler?

## Außerdem ansehen

- **Vibration.** Dauern (10 bis 45 ms) sind geschätzt. Zu viel, zu wenig?
- **Der Vorführ-Klecks** in den Einführungsräumen für Pfütze (Level 5) und
  Radiergummi (Level 6): Ein blauer Klecks fällt hinein. Liest man das als
  „so etwas passiert mit Tinte“ oder als Störung?
- **Abschlusslevel** (Level 12): Die Reichweite ist dort 2 statt 3. Das steht
  nirgends im Spiel außer in der Ideenzeile. Fällt es auf, oder fühlt es
  sich an wie ein Fehler?
- **Leise Stellen.** Es gibt keinen Ton. Alle 21 Slots sind leer
  (`SOUND_SLOTS.md`).

## Welt 2 (Wüste): fünf Stellen

1. **Wind (Level 4).** Die Richtung zeigt nur die Wurfvorschau. Merkt man
   ohne Probieren, wohin es weht? In Level 4, Raum 2 muss man sich selbst in
   den Wind stellen: Kommt man darauf?
2. **Waage (Level 5).** Stehst du auf einer GEHOBENEN Schale, zählst du nicht
   als Gewicht. Das ist eine Eigenheit der Regel. Fühlt es sich falsch an?
3. **Sandwand (Level 11, Raum 2).** Sand steht zum ersten Mal senkrecht.
   Erkennt man, dass man hindurchgehen kann?
4. **Treppe gegen den Wind (Level 12, Raum 3).** Drei Echos, das erste
   fliegt absichtlich davon. Zu schwer für die Mitte des Abschlusslevels?
5. **Abschlussmoment.** Nach Level 12 fliegen Sterne an, dann kommt ein
   Blatt „Welt geschafft!“. Ist das ein Moment oder eine Unterbrechung?

## Welt 3 (Schreibtisch): acht Stellen

1. **Nass gegen trocken (Level 1).** Frische Tinte trägt erst nach zwei
   Schritten. Sieht man den Unterschied sofort?
2. **Offener Boden (Level 3, Raum 1 und Level 5, Raum 1).** Unten fehlt der
   Rand, man fällt aus dem Raum. Liest man das als Abgrund?
3. **Kaffeefleck (Level 3).** Der Fleck ist klein. Findet man ihn?
4. **Lampe (Level 4).** Der Lichtkegel ist blass. In Raum 2 steht das Licht
   im Weg: Versteht man, warum sich das Echo dort nicht schieben lässt?
5. **Presse (Level 5).** Schritte zählen. Macht das Spaß oder ärgert es nur?
   Das ist die Mechanik, bei der ich am unsichersten bin.
6. **Zeitzünder (Level 9, Raum 2 und 3).** Nasse Tinte drückt die Platte
   erst, wenn sie trocken ist; das steht auf keiner Karte. Kommt man darauf?
7. **Abschlusslevel (Level 12).** Tinte bleibt nass, bis eine Lampe sie
   trocknet; der erste Raum zeigt die Karte „Dauernass“. Reicht das?
8. **Länge.** Viele Räume von Welt 3 brauchen dasselbe Echo zweimal. Fühlt
   sich das wie ein zweiter Gedanke an oder wie Arbeit?

## Was ich wissen möchte

Nach Welt 1, Level 3: Hat jemand eine Erklärkarte über das Fragezeichen
zurückgeholt? Nach jeder Welt: Welche drei Räume waren langweilig, welche
drei zu schwer? Ist Welt 3 schwerer als Welt 2, oder nur länger?
