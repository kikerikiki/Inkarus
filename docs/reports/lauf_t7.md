# Bericht Lauf T7: Geschichte eingesetzt, Feedback aus dem Playtest

Branch `redo/rooms`. Entscheidungen: `docs/DECISIONS.md`, Abschnitt „Lauf T7“. Bilder und GIFs unter
`docs/screenshots/t7/`.

**Kurz:** Alle Teile des Auftrags sind gebaut, elf Räume sind repariert oder neu. **Auf einem echten Handy
ist nichts geprüft.** Es war keines angeschlossen, deshalb fehlt die verlangte Handyprüfung der Videos.

## Was du entscheiden oder wissen solltest

1. **Handyprüfung der Videos fehlt (A1).** Am PC laufen sie flüssig, Zahlen unten. Ob sie auf dem Handy
   ruckeln oder es warm machen, zeigt erst dein Test.
2. **Inkys Tempo (B2)** steht in `game/scripts/puzzle/level_animator.gd`: `INKY_TEMPO = 1.5`. 1,0 ist das alte
   Tempo, größer ist langsamer.
3. **Inkys Füße trippeln.** Damit sie nicht rutschen, hängt die Laufanimation jetzt am Weg. Das
   Laufbild reicht aber nur für 0,83 Zellen je Schrittfolge, deshalb bewegen sich die Beine schnell
   (`b2/fuesse_exakt.gif`). Ruhiger wäre eine längere Schrittfolge, dann rutschen die Füße wieder etwas
   (`b2/fuesse_zwei.gif`). Was gefällt dir besser?
4. **Echos fliegen über Tödliches und überleben.** Das war schon immer so, nur die Landezelle zählt. In den
   gespeicherten Lösungen kommt es in zwei Räumen vor, beide Male über Dornen: w03_09_02 (gewollt, der Wind
   trägt das Echo) und w03_11_01. Daneben zu werfen geht auch im Level Radiergummi, abseits der Lösung.
   Vorschlag: Regel lassen und nur den gezeichneten Bogen ausweichen lassen.
5. **Froschbogen (B1.4)** streift in w03_05_03 (Dornen) und w03_13_03 (Schere) die Ecke einer tödlichen Zelle.
   Vorschlag: Regel lassen, höchstens den Bogen anders zeichnen. Nicht geändert.
6. **Erklärkarte `platte`:** Sie nennt den Brocken nicht, obwohl er in w02_02_02 eine Platte drückt. Soll er
   dazu? Nicht geändert.
7. **Prüfregel G2 gelockert.** Deine Idee für w02_02_02 führt die rissige Wand zusammen mit Platte und Tür ein.
   `check_rooms.py` verbot das und erlaubt es jetzt für diese Mechanik.
8. **Die APK ist fast doppelt so groß:** 130,8 MB statt 68,5 MB. Davon sind 41 MB Videos, rund 20 MB ihre
   Standbilder. Kleinere Standbilder würden helfen, falls dich das stört.
9. **Android-Startfenster.** Bevor das Spiel startet, zeigt Android ein eigenes Fenster. Seine Farbe lässt
   sich nur mit einem anderen Bauweg (Gradle) ändern. Ob dort noch Schwarz zu sehen ist, muss das Handy zeigen.

## Teil 0 und D: Stand von S2

S2 war gelaufen und vollständig da, Teil D ist damit erledigt. Nachgeprüft mit den S2-Tests: Spielstand 143,
Skin-Wechsel 109, Bild und Stern 38, Frosch-Echos 82, Regen-Anzeige 7 Prüfungen, alle ohne Fehler.

## Teil A: Geschichte

**A1, Bildfolgen.** Aufteilung 4/3/3/3/3/4 nach dem Masterplan, alle 20 Bilder laufen als Video.
- Einmal-Videos bleiben auf dem letzten Bild stehen, ein Tipp springt dorthin, der nächste blättert weiter.
  Mindestens 1 s je Bild. Schleifen laufen bis zum Tipp.
- Überblendung 0,5 s: Das neue Bild legt sich über das alte, nie Schwarz (`a1/ueberblendung_welt2.gif`).
- Auf anderen Seitenverhältnissen läuft das Bild weich in sein unscharfes Standbild aus (`a1/kontakt_*.png`,
  je Folge auf 9:16, 9:22 und 3:4).
- Das nächste Video lädt im Hintergrund, während das aktuelle läuft. Der Hauptthread hält dabei 0,2 ms an
  (schlechtester Wert 0,8), vor der Nacharbeit waren es 52 ms.
- Startet ein Video nicht in 3 s oder bleibt es stehen, kommt das Standbild. Das Spiel hängt nie.
- Galerie im Geschichte-Reiter, Antippen spielt das Video (`a1/galerie_*.png`). Die alten Bilder liegen noch
  als Dateien da, gezeigt werden sie nirgends.
- „Bewegung reduzieren“ zeigt nur Standbilder.
- **Für die Regie:** Sieben Einmal-Videos enden auf einem anderen Bild als ihr PNG (intro 1 bis 3, welt1 3,
  welt4 3, finale 3 und 4). Das Spiel bleibt auf dem echten letzten Videobild stehen (`NN_ende.png`).

| Messung am PC (RTX 4060, Ryzen 7) | Wert |
|---|---|
| Rechenzeit je Videosekunde | 0,15 bis 0,26 s, beim Überblenden 0,31 bis 0,38 s |
| Arbeitsspeicher je Video | 13 bis 17 MB, beim Überblenden 30 bis 33 MB |
| Laden bis zum ersten Bild | 9 bis 16 ms |
| Schleifennaht | kein leeres Bild, höchstens 65 ms zwischen zwei Videobildern statt 33 |

Parallax-Ebenen sind nach diesen Zahlen nicht nötig, solange das Handy nicht ruckelt.

**A2, Fetzen.** Alle 30 Texte wörtlich eingesetzt und Zeichen für Zeichen mit `fetzen.json` verglichen. Der
längste hat 73 Zeichen, keiner wird abgeschnitten (geprüft auf fünf Seitenverhältnissen). Beleg mit allen 30:
`a2/fetzen_alle_30_hoch.png`.

## Teil B: Feedback aus dem Playtest

### B1. Stufe durch den Radiergummi

**Regel:** Wer eine Stufe hinaufsteigt, stirbt, wenn die Zelle über ihm tödlich ist: Radiergummi, Dornen,
Wasser, Sperrzone, Fresser, Dunkel. Geht die Stufe gar nicht, ist es kein Zug und kein Tod. Schere und offene
Presse töten dort nicht, sie tun es nach ihrer Regel nur am Ende einer Aktion. Gezeichnet wird genau dieser Weg, erst
hoch, dann seitlich (`b1/stufe.gif`, `b1/stufe_tod.gif`).

**Nachgerechnet** (205 Räume im Spiel, 89 geparkte): 275 gleich, 8 nur mit anderen Zustands- oder Todeszahlen,
11 wirklich anders.

| Raum | Was die Regel änderte | Was jetzt gilt | Länge / Score |
|---|---|---|---|
| w01_06_01 | nichts, gehört aber zum Level Radiergummi | neu gebaut | 11 / 66 |
| w01_06_02 | unlösbar | neu gebaut | 11 / 64 |
| w01_06_03 | Falle endet tödlich statt als Sackgasse | neu gebaut | 14 / 73 |
| w01_13_03 | Tropfen unerreichbar | Tropfen von (3,1) nach (1,2), Hauptlösung gleich | Tropfen 14 |
| w02_02_02 | unlösbar (durch B4) | neu nach deiner Idee, siehe B4 | 8 / 46 |
| w02_03_03 | unlösbar | linker Boden höher, rechte Hälfte eine Spalte verschoben | 11 / 70 |
| w02_04_03 | unlösbar | Dorn (7,1) weg, Lösung gleich | 11 / 66 |
| w02_08_01 | unlösbar | Leiter statt Stufe über dem zweiten Dorn, Tropfen versetzt | 10 / 62 |
| w03_07_02 | unlösbar | Deckendornen weg, Papier statt Wand über der Grube | 10 / 61 |
| w03_08_02 | unlösbar | Dorn (3,3) weg, er war Kulisse, Lösung gleich | 11 / 64 |
| w03_09_02 | unlösbar | drei Zellen geändert | 13 / 70 |
| w04_12_05 | einen Zug kürzer (`L L L` statt `L L R L`) | Raumdatei unverändert | 3 / 11 |

Jeden geänderten Raum hat ein raum-pruefer freigegeben, der ihn nicht gebaut hatte. Zu wissen:
- **Level Radiergummi:** In keiner kürzesten Lösung berührt Inky oder ein Wurf den Radiergummi, auch nicht im
  Bild. In allen drei Räumen kann man an ihm sterben. Raum 3 ist jetzt der längste Raum von Welt 1 (14, Tropfen
  20), der Prüfer sieht ihn an der Obergrenze. `check_rooms` meldet dazu eine neue Warnung (W6d Welt 1).
- **w02_03_03:** Es gibt einen Nebenweg mit nur einem Zug mehr, er ähnelt w02_10_03.
- **w01_13_03:** Der Trick für den Tropfen kommt in Welt 1 damit zum dritten Mal vor.
- **w03_07_02:** Mehr geändert als nötig, weil das Papier vorher ohne Aufgabe war.
- **w02_08_01:** Der obere Dorn trägt nur noch die Falle.

**B1.4, andere Wege durch Tödliches:** Geprüft sind alle Züge aus 201 180 Zuständen. Fall, Riss, Schiff, Koi,
Waage und Leiter: nichts. Offen sind nur die zwei Froschbögen und die Würfe (oben, Punkt 4 und 5).

### B2. Inkys Tempo

Alle Bewegungen Inkys dauern eineinhalbmal so lang, er ist also ein Drittel langsamer. Würfe, Wind und Regeln
sind unverändert.

| Bewegung | vorher | jetzt |
|---|---|---|
| eine Zelle gehen | 0,100 s | 0,150 s |
| sechs Zellen gehen | 0,483 s | 0,717 s |
| Stufe hinauf | 0,233 s | 0,350 s |
| Leiter, eine Sprosse | 0,117 s | 0,167 s |
| Fall 1 / 3 / 5 Zellen | 0,067 / 0,167 / 0,283 s | 0,083 / 0,250 / 0,417 s |
| Schiff, vier Zellen | 0,417 s | 0,617 s |
| Koi | 0,267 s | 0,400 s |
| Froschsprung | 0,333 s | 0,483 s |
| Rutschen | 0,350 s | 0,517 s |

Weil Inky langsamer ist, flackerte das Schildchen über nassen Echos (aus S2). Es wartet jetzt etwas länger, bevor
es an seinen alten Platz zurückkehrt. Der Test dazu ist unverändert streng und grün.

### B3. Reihenfolge nach der Landung

Echo landet, Platte geht hinunter, Tür oder Faltboden bewegt sich, erst dann fällt etwas. Das gilt für jede
Kette dieser Art, auch für die Waage. Die Rechnung bleibt eine Aktion. Ein neuer Test spielt 205 Räume mit 2788
Aktionen durch und prüft die Reihenfolge. Belege, jeweils mit dem alten Ablauf als `_alt`: `b3/tuer.gif` (Inky auf
einer Tür), `b3/falt.gif`, `b3/block.gif`, `b3/waage.gif`.

### B4. Der Brocken schwebt nicht mehr

**Regel:** Ein fallender Brocken zerschlägt die rissige Wand und fällt weiter, bis er landet. Je Aktion höchstens
eine Wand. Weil er nicht mehr „steckt“, wiegt er jetzt überall auf der Waage, und der Koi trägt ihn. `LEGEND.md` und
die Karte `risswand` sind angepasst.

**w02_02_02 nach deiner Idee:** Der Brocken fällt durch die Wand und bleibt auf der Tür darunter liegen. Inky
springt ihm nach, steigt links hinunter und stößt ihn auf die Platte. Die Tür geht auf, Inky fällt zum Ausgang.
Irrweg: gleich ins Loch springen, von dort führt kein Weg zurück. Beleg: `b4/risswand.gif`.

### B5. Keine schwarzen Bildschirme

- **Blende:** ein Tintenfleck in der Farbe der Welt, 0,5 s (`b5/blende_je_welt.png`). Szenenwechsel dauern damit
  rund 0,3 s länger als vorher.
- **Ladebildschirm:** Papier in der Weltfarbe, Inky läuft, Tropfen füllen sich
  (`b5/ladebildschirm_karte_zu_level_w3.gif`). Am PC kam er nie von selbst, das Laden ist zu kurz. Geprüft ist
  er mit künstlich verlängertem Laden.
- **App-Start:** Papier statt Grau, kein Godot-Logo.

| Schwarze Bilder | vorher | jetzt |
|---|---|---|
| je Szenenwechsel | 1 bis 3 | 0 |
| Raumwechsel in Welt 1 und 5 | 10 bis 12 hintereinander (0,2 s) | 0 |

Alle 33 gemessenen Wechsel mit Dauer vorher und nachher: `b5/wechsel.md`. Die kürzeren Ruckler dort sind
geschönt, weil der Rechner bei der zweiten Messung weniger zu tun hatte. Die Rückkehr aus dem Hintergrund ist
nur nachgestellt.

**Gewolltes Schwarz, bleibt:** der Abschlussraum von Welt 4, der Tod durch das Dunkel und den Dunkelfresser, der
dunkle Rand in Welt 4, die dunklen Ecken der Karte von Welt 2 und die Tintenfiguren selbst.

GIFs: `b5/app_start.gif`, `b5/levelwechsel_karte_zu_level_w2.gif`, `b5/bildfolge_anfang.gif`,
`b5/bildfolge_ende.gif`, `b5/raumwechsel_w1.gif`, `b5/raumwechsel_w5.gif`. Das Start-GIF zeigt nur den Anfang des
Titels.

## Teil C: nicht in diesem Lauf

Musik und Ton der Bildfolgen und von Welt 4 sowie die Abspanntexte, wie im Auftrag.

## Teil E: Skinnamen

Alle zehn neuen Namen stehen überall, wo ein Skin genannt wird. Kennungen, Schwellen und Spielstand sind gleich.
Auf den Karten passt jeder Name in eine Zeile, beim Freischalten bricht „Neuer Skin: Gefaltete Hoffnung“ auf zwei
um. Belege: `e/skins_*` (drei Seitenverhältnisse, durchgescrollt), `e/wechsel_*`.

## Spieltest-Liste

Die zehn wichtigsten Fragen. Alle weiteren stehen in `docs/SPIELTEST.md`, dort mit **neu in T7** markiert.

1. Laufen die Videos auf deinem Handy flüssig, auch beim Überblenden?
2. Siehst du noch irgendwo Schwarz, vor allem beim Start der App und nach einer Pause?
3. Ist Inkys Tempo jetzt richtig, oder in langen Räumen zu träge?
4. w01_06_01: Kommst du darauf, unter dem Radiergummi hindurchzugehen und von drüben zu bauen?
5. w01_06_02: Verstehst du den Tod beim Steigen auf die Tür sofort, und ist er fair?
6. w01_06_03: Merkst du, welches Echo du zurückholen musst? Ist der Raum zu lang?
7. w02_02_02: Siehst du, wie der Brocken durchbricht und auf der Tür liegen bleibt, oder geht es zu schnell?
8. w02_04_03: Wirkt es willkürlich, dass du vor dem Brocken stehen bleibst?
9. w03_07_02: Traust du dich auf das Papier mit dem freien Ende über den Dornen?
10. w03_09_02: Ist klar, dass der erste Wurf nur für den Takt ist?

## Tests

Der test-laeufer hat die volle Reihe auf dem zusammengeführten Stand (`2f94b0e`) laufen lassen. Dabei waren vier
Tests rot und einer meldete Skriptfehler. Nach den Korrekturen lief die Godot-Reihe auf dem Endstand
`0484a0d` noch einmal ganz durch, jetzt alles grün.

| Prüfung | Ergebnis |
|---|---|
| Godot-Tests, Endstand | 42 Tests, alle Exit 0, 0 Fehler, 0 Skriptfehler |
| replay_all / parked_replay | 205 / 89 Räume, 0 Fehler |
| playthrough_all | 65 Level, 205 Räume, 4316 Eingaben, 0 Fehler |
| migrate_test | 143 OK, 0 Fehler |
| safe_area_test, auch im Fenster | 3382 Prüfungen, 0 Fehler |
| Parität Solver und Spiel | grün |
| Regelfälle | 822 (vorher 745), 0 Fehler |
| verify_all / `--parked` | 205 Räume, 3 Testräume, 29 Negativfälle / 89 Räume, 0 Fehler |
| check_rooms | 0 Fehler, 8 Warnungen, davon eine neu (Welt 1, siehe B1) |
| skin_check (im Fenster) | 55 von 55 gut |

**Was rot war:**
- `sound_test`: ein echter Fehler. Wer einen Zug sofort zurücknahm, hörte danach noch die Tür. Behoben.
- `safe_area_test` im Fenster: Ein Standbild wurde noch gerendert, obwohl sein Bildschirm schon zu war. Behoben.
- `rain_view_test`: erwartete noch die Fetzen-Platzhalter und vier Bilder nach Welt 4. Test angepasst.
- `bilder_view_test`: stellte das Laufbild von Hand ein, das setzt jetzt Inkys Weg. Test angepasst.
- `t7_tempo_view_test`: braucht ohne Fenster eine feste Bildrate, sonst misst er falsch. Im Fenster war er grün.

- **Vergleich mit S2 (`f32d5a5`):** In `game/levels/rooms` sind genau die elf genannten Räume anders. Die
  Solver-Lösung von w04_12_05 ist kürzer, die Datei gleich. Tondateien unverändert. In `story.json` sind nur
  `fetzen` und `bildfolgen` geändert. `solutions.json` ist neu.
- **Spielstand:** Die neuen Räume behalten ihre Kennungen, Geschafftes bleibt geschafft. Keine Umstellung.
- **Kikis Spielstand:** unangetastet, 2567 Byte, 14.12.2026 14:03:06, SHA-256 `4210dabd…`.
- **APK:** `build/t7.apk` (Debug, 130,8 MB), gebaut aus `0484a0d`, nicht installiert. Inhalt geprüft: 65 Level,
  205 Räume, 20 Videos mit Standbildern, neue Texte. Keine geparkten Räume, kein Spielstand, keine
  Schlüsseldatei. Version weiter 0.1.0 (Code 1).
- **Haupt-Ordner:** Vor dem Lauf war dort `default_bus_layout.tres` verändert, vermutlich durch den offenen
  Godot-Editor. Ich habe die Datei zurückgesetzt.

## Wer was gemacht hat

| Teil | Subagent |
|---|---|
| Regeln B1.1, B1.2, B1.4, B4.1, B4.2 | regel-agent |
| elf Räume in neun Leveln | je ein raum-bauer und ein eigener raum-pruefer |
| A1, A2, E | darstellung, Strang G |
| B2, B3, Darstellung zu B1 und B4 | darstellung, Strang T |
| B5 | darstellung, Strang U |
| Volle Testreihe | test-laeufer |
