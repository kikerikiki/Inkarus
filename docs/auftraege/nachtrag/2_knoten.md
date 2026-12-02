# Level-Knoten in Varianten

Ersetzt die fünf Knoten-Dateien und `pfad_punkt.png` aus `2_welt_optik/karte/` des
Grafikpakets. Alle Bilder 200 x 200, Pfadpunkte 48 x 48.

| Zustand | Dateien | Varianten |
|---|---|---|
| gesperrt | `knoten_gesperrt_1..6.png` | 6 |
| offen | `knoten_offen_1..6.png` | 6 |
| geschafft | `knoten_geschafft_1..6.png` | 6 |
| Boss | `knoten_boss_1..3.png` | 3, eine pro Welt |
| Bonus | `knoten_bonus_1..3.png` | 3, eine pro Welt |
| Pfad | `pfad_punkt_1..4.png` | 4 |

## Zuordnung

- **Dieselbe Nummer = dieselbe Klecksform.** `gesperrt_3`, `offen_3` und `geschafft_3`
  sind derselbe Klecks in drei Zuständen. Ein Level behält also seine Form, wenn es
  freigeschaltet oder geschafft wird.
- Variante fest aus dem Level ableiten, nicht zufällig bei jedem Öffnen:
  `variante = (welt * 5 + level * 7) % 6 + 1`. So haben Nachbarn nie dieselbe Form und
  jede Welt sieht anders aus.
- Zusätzlich jeden Knoten leicht drehen (fest aus dem Level abgeleitet, zwischen -12 und
  +12 Grad). Nummer, Schloss und Haken NICHT mitdrehen: bei `offen` kommt die Levelnummer
  als Text in Tintenfarbe ins Papierfeld, bei `geschafft` in Papierfarbe auf den Klecks.
  Schloss und Haken sind im Bild, deshalb `gesperrt` und `geschafft` nur bis 6 Grad
  drehen.
- Boss und Bonus: Variante = Weltnummer.
- Pfadpunkte der Reihe nach durchwechseln und leicht aus der Linie versetzen.
- Der offene Knoten darf leicht pulsieren, die anderen stehen still.
