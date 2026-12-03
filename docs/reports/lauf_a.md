# Bericht Lauf A: Welt 3 „Origami“ und Welt 4 „Tuschebild“

Branch `redo/rooms`, nach `bd16e10`. Plan: `docs/auftraege/origami_tusche/PLAN.md`.
Alle 18 Pilot-Räume mit Raster, Irrweg, Gedanke, Strafe, Kennzahlen und Lösung:
`lauf_a_welt3_raeume.md`, `lauf_a_welt4_raeume.md`. Bilder: `docs/screenshots/lauf_a/`.
Auslegungen im Wortlaut: `docs/DECISIONS.md`, Abschnitte „Lauf A, A2“ und „A3“.

## 1. Was fertig ist

| Schritt | Commit | Inhalt |
|---|---|---|
| A0 | `7460af8` | Alte Welt 3 liegt unter `game/levels/_parked/schreibtisch/`, aus dem Export ausgeschlossen. `parked_replay`: 41 Räume, 0 Fehler. Spielstand wird umgestellt, Welt 1 und 2 bleiben. |
| A1 | `7589a95` | Vier Welten in Karten, Zählern, Geschichte-Reiter, Abspann. Skin-Schwellen wie im Plan. |
| A2 | `9655a18` | Alle Regeln aus Teil 2 in `puzzle_rules.gd` und `solver.py`. 221 Regelfälle, 23 neue Paritätsräume. |
| A3 | `df5f166` | Platzhalter für alle Mechaniken, Vorschau, Todes-Animation der Schere. |
| A4 | `64a1b5a` | Je neun Pilot-Räume, Level 1, 5, 10 und 1, 6, 10. |

**Auf dem Endstand grün:** Parität (252 Spuren), `flow_test`, `smoke`, `room_flow`, `story`,
`death`, `new_rules_test`, `new_view_test`, `worlds_test`, `safe_area_test`, `replay_all`
(100 Räume), `playthrough_all` (32 Level), `verify_all`, `test_new_rules.py` (221 Fälle).
**Welt 1 und 2:** Lösungen, par, Länge und Zustände aller 82 Räume sind unverändert.

## 2. Was nicht fertig ist

- **`check_rooms` meldet 2 Fehler**, beide vom Pilot verursacht: w04_10_01 führt Bambus
  zusammen mit Leiter und Pinsel ein, w04_10_03 den Strich nach oben zusammen mit Bambus.
  Im vollen Plan lehren Level 2 und 8 das vorher. Welt 3 und Welt 1/2: 0 Fehler.
- **Die vorläufigen Zielwerte werden in allen sechs Leveln verfehlt,** vor allem die
  Zustände. Räume mit einem Echo liegen bei 43 bis 190 Zuständen. Mehr gab es nur über leere
  Fläche; die ist nicht gebaut.
- **Zwei Räume ohne Falle tot/unlösbar:** w04_10_02 (nur Umweg), w04_10_03 (keine; der
  Irrweg liegt mitten im Raum). w04_10_03 ist der schwächste der 18.
- **w03_10_01 ist nicht der Raum aus dem Plan,** sondern ein reiner Schiff-Lehrraum: Das
  Schiff wird im Pilot erst dort eingeführt. Der Plan-Raum liegt gemessen im Entwurf.
- **Kein Mensch hat etwas davon gespielt.** Kein APK, kein iOS-Export in diesem Lauf.
- `story.json`: keine Texte geändert (Lauf B). Die Fetzen der alten Welt 3 liegen wörtlich
  unter dem Schlüssel `geparkt_schreibtisch`.

## 3. Unklare Regeln und wie sie ausgelegt sind (Auswahl; alle 30 in DECISIONS.md)

1. **Platte direkt über ihrem Faltboden:** Ein fallendes Echo geht hindurch, Inky bleibt
   stehen. w03_01_02 baut darauf.
2. **Schiff:** Etwas vom Schiff herunterschieben zählt als Aufsteigen. „Betreten“ bei der
   Fahrt umfasst auch Riss, Tintenfass, Sauger. Schiff und Koi sind feste Zellen, man wirft
   auf die Zelle darüber.
3. **Frosch:** „Landet“ heißt ankommen. Wer schon draufsteht, wird nicht geschleudert, wenn
   der Bogen später frei wird. Bogenzellen und Ziel gelten als durchflogen (Tod, Tropfen).
   Festgeklebte Tinte fliegt nicht.
4. **Strich:** Hindernisse sind zusätzlich vorhandene Striche, Schiff, Koi, gefülltes Wasser.
   Platte, Leiter, Riss, offene Tür werden übermalt. Ein nasses Pinsel-Echo ist vom Punkt
   schiebbar, ein trockenes nicht.
5. **`stroke: inverse`:** Der Strich liegt auf der Gegenseite. Waagerecht ist das dasselbe wie
   `e` und `w` zu tauschen; neu ist nur die Leiter nach unten.
6. **Koi:** Trägt nur, was direkt auf ihm steht. Ein feststeckender Koi wechselt jede Aktion
   die Richtung.
7. **Bambus:** „Ganz leer“ wörtlich: Er wächst in jede nicht feste Zelle außer `E`, `X`, `*`,
   also auch in Platte, offene Tür, Stacheln. Das ist anders als die Hindernisliste des Strichs.
8. **Karten:** Zwölf Wörter erlaubt (Plan), die Prüfung stand auf zehn. Kartentitel sind von mir.

## 4. Regeln, die sich als schlecht erwiesen haben (nichts davon geändert)

| Nr | Befund | Beleg | Vorschlag |
|---|---|---|---|
| 1 | **Schere ist zu Fuß nie passierbar.** Gerader Takt: der Schritt hinein tötet. Ungerader: fest. Widerspricht W3 L8 R1 und der Karte „Offen ist sie harmlos“. | `#S.L.E#` unlösbar (Regelfall „BEFUND“) | `L` nie fest; schnappt am Ende jeder Aktion mit ungeradem Takt. |
| 2 | **Auf die geschlossene Schere kann man steigen,** fällt beim Öffnen hinein und stirbt einen Zug später. | A3-Bildfolge | mit Nr. 1 gelöst |
| 3 | **Echo als Fracht geht nicht** (W3 L4 R3): Steht ein Echo auf dem Schiff, steigt Inky auf das Echo, nichts fährt. Umgekehrt ist ein Echo auf dem Schiff ein Anker für alles. | w03_10_02 mit ink 2 trivial | Stufe auf ein Echo auf dem Schiff startet die Fahrt mit beiden. |
| 4 | **Frosch: Die Seite ist egal.** „Von der anderen Seite kommen“ (W3 L5 R2) gibt es nicht; ohne Echo im Bogen ist ein Frosch unpassierbar. | Entwurf D, `build/a4w3/rules.txt` | Raumidee ändern (gebaut: Überflug, dann zurück). |
| 5 | **Echo-Schleudern lässt sich nicht aus Level 5 heraushalten.** Der Solver löste Entwürfe per Wurf auf den Frosch. | Entwurf E | Level 5 und 6 nicht nach „Inky / Echo“ trennen, sondern nach Reichweite. |
| 6 | **Faltboden allein ist eine umgekehrte Falltür.** Trägt erst in Kombination. | w03_01_01 | Level 2 auf die Kombinationen stützen. |
| 7 | **Kein Warten.** Koi, Bambus, Schere sind Uhren; warten kostet immer zwei Aktionen. Derselbe Koi-Raum ist lösbar, mit dem Start eine Zelle weiter unlösbar. | E1/E2, `build/a4w4/evidence.txt` | Warte-Aktion (Tipp auf Inky). |
| 8 | **Sprung auf einen Koi direkt darunter tötet,** ein Schritt auf gleicher Höhe wird getragen (Koi zieht vor der Schwerkraft). | w04_06_03 `R` | Fall vor dem Koi-Schritt auflösen. |
| 9 | **Koi trägt keinen Stapel:** Inky auf einem Echo auf dem Koi fällt ins Wasser. | w04_06_03 | ganze Säule tragen. |
| 10 | **Bambus:** Freie Sprossen sind ein Wettlauf im ersten Zug (ausgewachsen nach 5 Aktionen). Unter Inky oder einem Block schläft er. Und er ist ein Aufzug: ab- und aufsteigen hebt Zelle um Zelle. | w04_10_01, w04_10_03, E4 | Bambus schlafend starten lassen; Aufzug als gewollte Idee festlegen oder sperren. |
| 11 | **Strich schlägt Koi:** Auf Wasserhöhe trägt der Strich immer besser. Pinselwürfe sind immer zurückholbar, eine Falle im ersten Zug braucht ein zweites Element. | w04_10_02 | Koi für Höhe und als Hindernis des Strichs einsetzen; Falle mitten im Raum zulassen. |
| 12 | **Strich übermalt eine Leiter** und macht sie fest. | E3 | in der Vorschau zeigen oder Leiter zum Hindernis machen. |

## 5. Zustandsgröße und Rechenzeit je Pilot-Raum

| Raum | par / ink | Länge | Zustände | Suche bis par | Zeit | route_danger | Falle | Mechaniken |
|---|---|---|---|---|---|---|---|---|
| w03_01_01 | 1 / 2 | 8 | 273 | 47 | 2,17 s | 0 | None | faltboden, platte |
| w03_01_02 | 2 / 2 | 9 | 126 | 92 | 0,11 s | 3 | unloesbar | faltboden, pfuetze, platte, spikes |
| w03_01_03 | 1 / 1 | 16 | 47 | 47 | 0,02 s | 1 | unloesbar | faltboden, pfuetze, platte |
| w03_05_01 | 1 / 2 | 5 | 364 | 10 | 0,18 s | 0 | None | frosch |
| w03_05_02 | 2 / 2 | 9 | 198 | 189 | 0,69 s | 2 | unloesbar | frosch, pfuetze |
| w03_05_03 | 1 / 1 | 7 | 46 | 36 | 0,04 s | 1 | tot | frosch, spikes |
| w03_10_01 | 1 / 2 | 4 | 173 | 26 | 0,01 s | 2 | None | pfuetze, schiff |
| w03_10_02 | 1 / 1 | 10 | 188 | 333 | 2,26 s | 2 | unloesbar | faltboden, frosch, leiter, pfuetze, platte, schiff |
| w03_10_03 | 2 / 2 | 9 | 1044 | 737 | 0,85 s | 1 | unloesbar | faltboden, leiter, pfuetze, platte, schiff |
| w04_01_01 | 1 / 1 | 7 | 43 | 43 | 1,81 s | 0 | None | pinsel |
| w04_01_02 | 1 / 1 | 14 | 140 | 140 | 0,10 s | 1 | unloesbar | block, pfuetze, pinsel |
| w04_01_03 | 1 / 1 | 7 | 156 | 125 | 0,45 s | 1 | unloesbar | block, pfuetze, pinsel, platte |
| w04_06_01 | 1 / 1 | 7 | 104 | 70 | 0,09 s | 2 | None | koi, pfuetze |
| w04_06_02 | 1 / 1 | 10 | 80 | 77 | 0,23 s | 5 | tot | koi, pfuetze, platte |
| w04_06_03 | 1 / 1 | 7 | 62 | 62 | 0,04 s | 3 | unloesbar | koi, pfuetze |
| w04_10_01 | 2 / 2 | 16 | 1532 | 663 | 24,98 s | 0 | unloesbar | bambus, leiter, pinsel |
| w04_10_02 | 2 / 2 | 10 | 689 | 367 | 1,18 s | 0 | umweg | koi, pfuetze, pinsel |
| w04_10_03 | 1 / 1 | 10 | 111 | 83 | 2,06 s | 0 | None | bambus, pinsel_hoch |

„Zustände“ = alle erreichbaren Zustände beim Budget, ohne Tropfen (`check_challenge`). „Suche bis par“ = besuchte
Zustände der Breitensuche. Zeit = `solver.solve` mit Kennzahlen; die 25 s in w04_10_01
kommen aus der Fallen- und Lösbarkeitsprüfung, nicht aus der Suche. Koi vervielfacht die Zustände höchstens um seine Periode,
Bambus höchstens um sechs. Größter Proberaum aus A2 (Koi, Pinsel, Bambus, ink 3): 9.315
Zustände, 5 s. Die alten Räume rechnen durch den größeren Zustand rund 10 % langsamer.

## 6. Fragen an die Regie

1. **Schere** nach Vorschlag 1 ändern? *Vorschlag:* ja, sonst gibt es Level 8 von Welt 3 nicht.
2. **Warte-Aktion** einführen? *Vorschlag:* ja; sie betrifft auch Welt 1 und 2 (Presse) und
   müsste dort gegen alle 82 Räume geprüft werden.
3. **Koi:** Fall vor dem Koi-Schritt und Stapel tragen? *Vorschlag:* beides ja.
4. **Schiff mit Fracht?** *Vorschlag:* ja, sonst ist das Echo auf dem Schiff nur ein Anker.
5. **Bambus:** schlafend starten und Aufzug erlauben? *Vorschlag:* ja zu beidem.
6. **Zielwerte** für Räume mit einem Echo: Untergrenze der Zustände senken? Die Fallen-Regel
   für Pinsel-Räume lockern (Falle mitten im Raum)?
7. **`stroke: inverse`** und `fold: inverse` als Bonus-Idee behalten, obwohl die erste
   waagerecht nichts Neues bringt?
