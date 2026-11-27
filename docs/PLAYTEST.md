# Spieltest Welt 1 — Checkliste für Kiki

Build: `build/inkarus-w1-komplett.apk` (arm64, Debug, Paket `dev.kiki.inkarus`).
Installieren: `adb install -r build/inkarus-w1-komplett.apk`.

Alles im Build ist maschinell über Touch-Ereignisse geprüft. **Kein Mensch
hat es am Handy gespielt.** Die Stellen unten sind die, bei denen ich mir beim
Spielgefühl am wenigsten sicher bin, in dieser Reihenfolge.

## Die zehn unsichersten Stellen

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
- **Leise Stellen.** Es gibt keinen Ton. Alle 20 Slots sind leer
  (`SOUND_SLOTS.md`).

## Was ich wissen möchte

Nach Level 3: Hat jemand eine Erklärkarte über das Fragezeichen zurückgeholt?
Nach Level 12: Welche drei Räume waren langweilig, welche drei zu schwer?
Und die Frage aus dem Auftrag: Will man danach Welt 2 sehen?
