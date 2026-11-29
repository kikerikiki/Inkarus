# Spieltest: Checkliste für Kiki (Runde 6, Phase 4)

Build: `build/inkarus-r6-komplett.apk` (arm64, Debug). Installieren:
`adb install -r build/inkarus-r6-komplett.apk`. Alle drei Welten, 39 Level,
123 Räume.

Jeder Raum ist am Solver und über Touch-Ereignisse geprüft. **Kein Mensch hat
einen der neuen Räume gespielt.** Ob der Irrweg wirklich das Erste ist, was
man versucht, ist überall nur Augenmaß. Unten stehen pro Welt die fünf
Stellen, an denen ich mir dabei am wenigsten sicher bin. Bitte dort notieren:
Was hast du als Erstes versucht? Hat es dich bestraft, und war die Strafe fair?

## Welt 1

1. **Tür als Stufe: Level 4 Raum 3, Level 12 Raum 5, Level 13 Raum 2.** Alle
   drei setzen voraus, dass man eine geschlossene Tür ohne Rahmen als Stufe
   erkennt. Kommt man darauf, oder wirkt die Lösung wie ein Trick?
2. **Radiergummi als Türrahmen und Decke: Level 6 Raum 3, Level 8 Raum 2.**
   Wer in die geschlossene Tür läuft, klettert in den Radiergummi. Nach den
   Regeln ehrlich; fühlt es sich wie eine Gemeinheit an?
3. **Level 8 Raum 3.** Wer achtlos nach rechts läuft, schiebt den Block in die
   Pfütze und löst den Raum aus Versehen. Der Irrweg trifft nur, wer Raum 2
   gelernt hat.
4. **Level 7 Raum 2 (Schacht).** Der Irrweg endet nur in einer Sackgasse.
   Merkt man, dass man festsitzt, oder tippt man ratlos herum?
5. **Level 11 Raum 3 und Level 13 Raum 3.** Beide lassen zwei Reihenfolgen
   zu; im Manifest steht nur die schönere. Welche findest du?

## Welt 2

1. **Level 5 Raum 2.** Der Irrweg ist, den Köder-Brocken nach links zu
   stoßen. Tut man das wirklich?
2. **Platte unter Sand und im Tunnel: Level 7 Raum 1, Level 11 Raum 2.** Die
   Platte ist der Schlüssel des Raums und im Bild kaum zu erkennen.
3. **Umkehrbarer Irrweg: Level 6 Raum 1, Level 7 Raum 2, Level 8 Raum 3,
   Level 10 Raum 3, Level 12 Raum 3.** Der erste falsche Zug kostet nichts.
   Spürt man trotzdem, dass man falsch liegt?
4. **Level 9 Raum 3.** Der naheliegende Stoß ist der richtige: Gibt es hier
   überhaupt einen Irrweg?
5. **Ausgang am linken Rand: Level 5 Raum 3, Level 7 Raum 2, Level 8 Raum 2,
   Level 9 Raum 2.** Neu im Bild. Findet man ihn, läuft die Kamera richtig?

## Welt 3

1. **Level 11 Raum 2.** Der Raum hat keinen echten Irrweg; er ist der
   schwächste der Welt.
2. **Level 9 Raum 1.** Der Sprung links hinunter lockt nur, wer Level 3
   Raum 2 noch im Kopf hat. Wer zuerst in den Schacht wirft, stolpert in die
   Lösung.
3. **Finale, Raum 4 (Presse an der Decke).** Der Irrweg ist ein einzelner
   Wurf im falschen Takt. Liest man die blinkende Presse als Lampenschirm?
4. **Finale, Raum 5.** Der Irrweg (die Lücke gleich vom Start aus stopfen)
   setzt voraus, dass man „Schirm öffnen“ aus den Räumen davor mitgenommen hat.
5. **Tiefe Schächte: Level 10 Raum 2, Level 11 Raum 3.** Als Irrweg steht dort
   „wirft ein Echo in den Schacht, um ihn zu füllen“. Versucht das jemand?

## Für alle Welten

- **Platten sind klein.** In den Kontaktbögen ist keine Platte gut zu
  erkennen, unter einem Dach gar nicht (Welt 3: Level 1 Raum 2, Level 4
  Raum 2, Level 5 Raum 3, Level 7 Raum 2).
- **Das nasse Echo zeigt seine Restzeit als Tropfen**, der letzte ist rot.
  Liest man das im Spiel?
- **Echo unter den eigenen Füßen zurückholen** (Welt 3, Level 9 Raum 3):
  Kommt man auf die Geste?
- **Welt 3, Level 13 Raum 1:** Der Block kann kurz über Inkys Kopf liegen,
  wenn er das Netz von der Platte aus wegzieht. Laut Solver harmlos, im Spiel
  nicht angesehen.
- **Bekannte Auffälligkeit:** Ein nasses Echo in einer offenen Türzelle lässt
  sich durch die geschlossene Tür schieben. Die neuen Räume sind darum herum
  gebaut; ob ältere nasse Räume so zu umgehen sind, ist nicht geprüft.
