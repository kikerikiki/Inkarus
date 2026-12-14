# Bericht Lauf S2: Nachzug zu S1 und drei offene Punkte

Branch `redo/rooms`. Entscheidungen: `docs/DECISIONS.md`, Abschnitt „Lauf S2“. Keine Regel und kein Raum
geändert. Bilder unter `docs/screenshots/s2/`.

**Kurz:** Alle Punkte sind gebaut. Bei B2 passte der Auftrag nicht ganz zum Spiel, das musst du dir
ansehen. Auf einem echten Handy ist nichts geprüft.

## Was du entscheiden oder wissen solltest

1. **B2, der Stern „sparsam“.** Der Auftrag nennt den Stern des Raums w05_12_05. Sterne gibt es im Spiel
   aber nur je Level, nicht je Raum. Die verlangten Folgen (Summe sinkt, vorhandener Stern verfällt,
   Schwelle sinkt) treten nur ein, wenn das ganze Level 12 von Welt 5 den Stern verliert. So ist es
   gebaut: 195 wird 194. Damit haben auch die Räume 1 bis 4 dort kein Sparziel mehr. Die Alternative
   wäre: Der Stern bleibt, nur Raum 5 zählt nicht mit, und die Summe bleibt 195. Passt es so?
2. **B1, Tränenlichter.** Einige Lichter liegen im Bild auf dem Stück eines anderen Levels. Sie leuchten
   erst, wenn auch dieses Stück gemalt ist, sonst stünde ein Licht auf der blanken Vorzeichnung. Beim
   Durchspielen in der normalen Reihenfolge heißt das: Das Licht erscheint manchmal ein paar Räume
   später. Am Ende mit allen Pflichträumen leuchten alle eingesammelten Tränen.
3. **B1, die Wolke.** Ohne das Bonuslevel bleiben oben links Regenstriche als Vorzeichnung stehen, aber
   ohne Wolke darüber, weil die Vorzeichnung keinen Umriss der Wolke hat. Das liegt am festen Bild der
   Regie und ist nicht geändert.
4. **A4, Erklärkarten** zeigen weiter ein Echo mit Kapuze. Es sind feste Bilder, sie folgen auch bei
   den anderen Skins nicht.

## Teil A

**A1, A3, A5: Antworten übernommen**, nichts zu bauen. Der Standard-Inky heißt „Inky“, helle Skins
behalten die dunkle Umrissfarbe an den Echos, beim Frosch gilt der Origami-Kopf.

**A2, neuer Skin nach einem Sieg.** Inky wird schon beim Öffnen des Siegbildschirms umgezogen und
gespeichert, die Vorführung beginnt sichtbar beim alten Skin. Deshalb ist es egal, wie man den Bildschirm
verlässt: Tipp, „Weiter“, „Nochmal“, Karte oder App schließen. Der Skin ist angezogen und gilt als gezeigt.
- Zwei neue Skins laufen nacheinander, getragen wird der zweite.
- Inky im Raum hinter der Karte wechselt mit.
- Frosch: genauso auf seiner Karte nach der Bildfolge von Welt 3. Wer die App genau zwischen Bildfolge und
  Karte schließt, bekommt den Frosch beim nächsten Sieg gezeigt.
- Belege: `a2/sieg_1.png`, `a2/sieg_2.png`, `a2/sieg_2.gif` (zwei neue Skins), `a2/frosch_karte_1.png`,
  `a2/frosch_karte_2.png`.

**A4, Echos beim Frosch.** Sie tragen den Origami-Kopf beim Entstehen, nass, beim Trocknen, trocken, im
Regen, beim Verlaufen, beim Zurückholen und als altes Echo. Der Kopf wächst mit und zerläuft mit. Nur
Lache, Tropfen und Flug haben keinen, dort ist keine Figur zu sehen.
- Umsetzung: eigene Bildstreifen, erzeugt mit `python tools/dev/make_frosch_echo.py`. Zweimal laufen
  lassen ergibt dieselben Dateien.
- Halslinie: 25 neue Bilder in `game/data/frosch_hals.json`, die 67 von Inky unverändert.
  `frosch_hals_check.py`: 92 Bilder, 0 außerhalb.
- Der Froschkopf ist niedriger als die Kapuze. Damit Inky auf einem Frosch-Echo nicht schwebt, steht er
  dort 8 Pixel tiefer. Das ist nur Darstellung, die Zelle ist dieselbe.
- Andere Skins: Im Bildvergleich mit „Inky“ und „Regen“ ist an den Echos kein Pixel anders.
- Belege: `a4/welt1.png` bis `welt5.png`, `a4/kontaktbogen.png`, `a4/hals_echo_*.png`, `a4/vergleich/`.
  Es sind gestellte Szenen, alle Zustände stehen in jeder Welt nebeneinander.

**A6, Skin-Auswahl.** Eine Karte blendet als Ganzes aus, bevor Figur oder Name den Rand erreichen. Nach
dem Scrollen rastet die Liste auf ganze Reihen ein. Sie ist etwas höher als vorher, dadurch passen zwei
volle Reihen. Ausgeblendete Figuren rechnen nicht mit. Belege: `a6/skin_auswahl_oben.png`,
`a6/skin_auswahl_unten.png`, dazu zwei Zwischenstellungen.

## Teil B

**B1, das Ende.** Das Bild zeigt nur noch Stücke geschaffter Räume, alles andere bleibt Vorzeichnung.
Levelauswahl und Ende nutzen jetzt dieselbe Regel. Geschaffte Räume eines angefangenen Levels zählen mit.

| Spielstand | Stücke | Bild |
|---|---|---|
| alle Räume | 41 von 41 | `b1/ende_alle.png`, `b1/ende_alle_abspann.png` |
| etwa die Hälfte | 20 von 41, gestellter Stand, so im Spiel nicht erreichbar | `b1/ende_haelfte.png`, `b1/ende_haelfte_abspann.png` |
| nur Pflichträume, ohne Tränen | 38 von 41, es fehlt das Bonuslevel | `b1/ende_pflicht.png`, `b1/ende_pflicht_abspann.png` |

Pflicht sind in jeder Welt die Level 1 bis 12. Die Bildfolge `finale` ist noch ein Platzhalter ohne Bild;
sie braucht später dieselbe Regel.

**B2, kein Stern „sparsam“ im Level mit dem offenen Blatt.** Alte Summe **195**, neue Summe **194**.
Welt 5: 39 wird 38, die anderen Welten bleiben bei 39.

| Stelle | Vorher | Jetzt |
|---|---|---|
| `level_catalog.gd` | keine Höchstzahl, überall „mal 3“ | `has_thrifty`, `max_stars`, `max_stars_world`, `max_stars_total`: die eine Quelle |
| `skins.json`, Erste Skizze | ab 195 | ab 194 |
| `world_info.gd`, Zähler der Welt | Level mal 3 | Höchstzahl aus dem Katalog |
| `world_map.gd`, Abspann-Summe und „noch offen“ | Level mal 3 | Höchstzahl aus dem Katalog |
| `world_map.gd`, Sterne unter w05_12 | drei | zwei, mittig |
| `level_hud.gd`, Anzeige oben in w05_12 | „Ziel: 2“ | ohne „Ziel“, der Titel rückt nach |
| `level_hud.gd`, Siegbildschirm für w05_12 | drei Plätze | zwei |
| `puzzle_level.gd` | zeigt das Ziel immer | nur, wenn das Level den Stern hat |
| `game_state.gd`, Zählung und Abschluss eines Levels | drei Sterne | „sparsam“ zählt dort nicht |
| `game_state.gd`, Spielstand | Version 8 | Version 9 |
| `notes.json`, Karte „Sterne“ | „drei Sterne pro Level“ | „bis zu drei Sterne pro Level“ |

Geprüft und unverändert: Einstellungen (nur die Summe), Geschichte-Reiter (hängt an den Tropfen), Fetzen,
Testmodus. Alle anderen Skin-Schwellen bleiben, keine entsprach der vollen Summe.
- **Die Sterndaten von w05_12_05:** Die erlaubte Ausnahme war nicht nötig. Das Spiel erkennt das Level an
  der vorhandenen Kopfzeile `free: true`. Die Zeile `par` bleibt, weil Solver und Prüfungen sie brauchen.
- **Spielstand-Umstellung:** Wer den Stern hat, verliert ihn ohne Meldung. Fällt jemand dadurch unter
  eine Schwelle, bleibt der Skin trotzdem frei und angezogen. Die alte Datei bleibt als `.v8.bak` liegen.
- **Dabei gefunden und behoben:** Ein Stand mit genau 194 alten Sternen hätte die Erste Skizze geschenkt
  bekommen, obwohl sie damals 195 verlangte. Die Umstellung fragt jetzt mit der alten Schwelle.
- Belege: `b2/`, jeweils mit `vorher_`-Bild.

**B3, Regen-Anzeige.** Steht Inky im Weg, rückt das Schildchen neben das Echo, die Tropfen bleiben
aufrecht und die Spitze zeigt auf das Echo. Geht das nicht, weicht es schräg nach oben oder nach unten aus.
Steht niemand im Weg, bleibt es an der alten Stelle. Es gleitet ruhig, bei „Bewegung reduzieren“ springt es.
Dieselbe Lösung gilt für die Nass-Anzeige in Welt 5.
- Gemessen wird Inkys sichtbare Figur je Bild, mit Wolke und Froschkopf.
- Neuer Test über alle Räume mit nassen Echos (38 in Welt 4, 12 in Welt 5), gespielt und gestellt: In 5532
  geprüften Lagen lag die alte Stelle 1490-mal über Inky, die neue nie.
- Nicht erfasst: Fallen Tropfen von Inkys Umhang, dürfen sie das Schildchen berühren. Der Zähler in der
  Wurfvorschau und Inkys eigener Zähler sind unverändert.
- Belege: `b3/vorher_nachher_1.png` (die drei Räume, Inky auf dem nassen Echo), `b3/vorher_nachher_2.png`,
  `b3/weitere_lagen.png`, dazu jedes Bild einzeln und im Ausschnitt (`_nah`).

## Tests

Volle Reihe vom test-laeufer auf `fd4ca9c`, alles grün. Danach kamen nur noch dieser Bericht und das Zip.

| Prüfung | Ergebnis |
|---|---|
| Godot-Tests | 38 Tests, alle Exit 0, 0 Fehler, 0 Skriptfehler |
| replay_all / parked_replay | 205 / 89 Räume, 0 Fehler |
| playthrough_all | 65 Level, 205 Räume, 4306 Eingaben, 0 Fehler |
| migrate_test | 143 OK, 0 Fehler |
| safe_area_test | 3382 Prüfungen, 0 Fehler |
| Neu: regen_anzeige / frosch_echo / s2_bild_stern | 7 / 82 / 38 OK, 0 Fehler |
| Parität Solver und Spiel | grün |
| Regelfälle | 745, 0 Fehler |
| verify_all / `--parked` | 205 Räume, 3 Testräume, 29 Negativfälle / 89 Räume, 0 Fehler |
| check_rooms | 0 Fehler, dieselben 7 bekannten Warnungen |
| frosch_hals_check | 92 Bilder, 0 außerhalb |
| skin_check (im Fenster) | 55 von 55 gut, der Frosch in allen fünf Welten |

- **Vergleich mit S1 (`37cc95c`):** leer für `game/levels` (samt `rooms`), `tools/solver/`,
  `puzzle_rules.gd` und `solutions.json`. Auch `story.json` und alle Tondateien sind unverändert.
- **Kikis Spielstand:** unangetastet, 2479 Byte, 08.12.2026 13:25:14, SHA-256 `839d00f0…`, wie bei S1.
- **APK:** `build/s2.apk` (Debug, 68,5 MB), gebaut aus `fd4ca9c`, nicht installiert. Inhalt geprüft: 65 Level,
  205 Räume, neue Skripte, Echo-Bilder des Froschs und Daten sind drin, keine geparkten Räume, kein
  Spielstand, keine Schlüsseldatei. Die Version steht weiter auf 0.1.0 (Code 1).
- **Angepasste Tests:** Mehrere alte Tests erwarteten das Verhalten von S1 (Knopf „Anziehen“, drei Sterne
  überall, Summe 195, Spielstand-Version 8). Sie prüfen jetzt das neue Verhalten.
- **Grenze des Tests zu B3:** Er misst Inky mit demselben Maß wie die Anzeige. Dass das Maß stimmt, belegen
  nur die Bilder.

## Wer was gemacht hat

| Teil | Subagent |
|---|---|
| A2, A6 | darstellung, Strang A |
| A4 | darstellung, Strang B |
| B1, B2 | darstellung, Strang C |
| B3 | darstellung, Strang D |
| Volle Testreihe | test-laeufer |

Der Haupt-Agent hat die Bilder angesehen, zusammengeführt und zwei Fehler selbst behoben: die geschenkte
Erste Skizze (B2) und einen schwarzen Strich unter dem seitlichen Schildchen (B3).

## Nicht geprüft

- Ein echtes Handy: Scrollen und Einrasten der Skin-Auswahl, Zurück-Taste, Schließen der App mitten im
  Wechsel (nur über den gespeicherten Stand nachgestellt), Bildrate.
- Ein Durchspielen von Hand mit Frosch-Echos. Angesehen sind gestellte Bilder.
- Die Regen-Anzeige mit allen elf Skins. Gemessen sind Inky, Regen, Frosch und Tusche.

Die offenen Fragen zum Spielen stehen in `docs/SPIELTEST.md`, neu sind „Skins“ und „Anzeige und
Schlussbild“.
