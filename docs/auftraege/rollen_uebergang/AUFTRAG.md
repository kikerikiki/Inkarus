# Auftrag: Raumwechsel in Welt 2 als Schriftrolle

In Welt 1 wechselt der Raum mit dem Tintenwisch. Welt 2 bekommt einen eigenen Übergang:
Die Schriftrolle rollt sich zur Mitte zu und wieder auf, darunter liegt der neue Raum.
`Vorlage_Rollen_Uebergang.gif` zeigt Ablauf und Tempo. Die Räume im GIF sind nur
Beispiele.

Nur Darstellung. `puzzle_rules.gd`, Solver und Raumdateien bleiben unberührt.

## Ablauf

1. **Zurollen (0,30 s, erst langsam, dann schneller).** Die obere Rolle fährt nach
   unten, die untere nach oben, beide bis zur Bildmitte. Alles zwischen Bildrand und
   Rolle ist weg: dort sieht man den dunklen Untergrund (Farbe 40, 26, 14), nicht mehr
   das Pergament. Zwischen den Rollen bleibt der alte Raum unverändert stehen, er wird
   nicht gestaucht, sondern von oben und unten zugedeckt.
2. **Die Rollen werden dabei dicker,** weil immer mehr Pergament aufgewickelt ist: von
   der normalen Dicke (so dick wie die Rollen im Hintergrund von Welt 2) auf etwa das
   2,3-Fache, wenn sie sich treffen.
3. **Treffen (0,10 s).** Die Rollen stoßen in der Mitte aneinander und federn einmal
   wenige Pixel zurück. Genau in diesem Moment wird der Raum getauscht, man sieht ihn
   nicht. Ein kurzer dumpfer Ton als Einhängepunkt.
4. **Aufrollen (0,30 s, erst schnell, dann auslaufend).** Die Rollen fahren zurück an
   den oberen und unteren Rand und werden wieder dünn. Darunter erscheint der neue Raum.
5. Am Ende sitzen die Rollen genau dort, wo die Rollen der vorderen Hintergrund-Ebene
   von Welt 2 (`w2_3_vorne.png`) sitzen. Während des Übergangs die Rollen dieser Ebene
   ausblenden, damit sie nicht doppelt zu sehen sind, danach wieder einblenden. Es
   wirkt so, als wären es dieselben Rollen, die sich bewegen.

## Grafik

- `rolle_koerper.png` (1290 x 256): der Rollenkörper. Auf Bildschirmbreite legen und in
  der Höhe auf die jeweilige Dicke strecken, die Schattierung macht das mit.
- `rolle_knauf.png` (64 x 96): Holzknauf für beide Enden. Als NinePatch mit 20 px Rand
  in der Höhe mitstrecken, er steht oben und unten je etwa 5 % über den Körper hinaus.
- Unter jeder Rolle ein weicher dunkler Schatten auf dem Pergament (etwa 16 px, 60 %).
- Die untere Rolle ist die obere, senkrecht gespiegelt.

## Regeln

- **Nur Welt 2** (alle Level, auch Boss und Bonus). Welt 1 behält den Tintenwisch,
  Welt 3 bleibt vorerst beim bisherigen Übergang.
- **Nicht langsamer als der Tintenwisch.** Die erste Eingabe im neuen Raum wird so früh
  angenommen wie bisher (rund 400 ms), auch wenn die Rollen noch auslaufen. Eingaben
  während des Übergangs puffern.
- HUD bleibt über den Rollen und während des ganzen Übergangs lesbar und antippbar.
  Sicheren Bereich beachten.
- Gilt für Raumwechsel innerhalb eines Levels. Für Levelstart, Neustart nach einem Tod
  und Rückkehr zur Karte bleibt, was jetzt dort ist. Wenn das unpassend wirkt, im
  Bericht vorschlagen, nicht eigenmächtig ändern.
- Mit „Bewegung reduzieren“: kein Rollen, kurzes Überblenden.
- Die Rollen liegen als eigene Ebene über Raum und Hintergrund. Kein Vollbild-Shader
  nötig, das spart Leistung.

## Abschluss

- `flow_test`, `room_flow` und Parity-Check grün.
- Bildfolge unter `docs/screenshots/rollen_uebergang/`: sechs Bilder im Abstand von etwa
  100 ms, dazu eines mit „Bewegung reduzieren“.
- Kurzer Bericht: Dauer in ms (ganzer Übergang, erste Eingabe), vorher und nachher. Dann
  Halt.
