# Bericht Lauf S1: Neue Skins und der Skin-Wechsel

Branch `redo/rooms`. Entscheidungen: `docs/DECISIONS.md`, alle Abschnitte „Lauf S1“. Keine Räume und
keine Regeln geändert. Bilder unter `docs/screenshots/s1/`.

**Kurz:** Die zehn neuen Skins und der Skin-Wechsel sind im Spiel, die alten zwölf sind weg. Am
weitesten von der Vorschau weg ist das Auge des Bleistifts. Auf einem echten Handy ist noch nichts
geprüft, auch nicht, wie flüssig die Skin-Auswahl mit elf bewegten Figuren dort läuft.

## Was du entscheiden oder wissen solltest

1. **Name des Standard-Inky.** Er hieß „Tusche“. So heißt jetzt ein neuer Skin, darum steht beim
   schwarzen Inky nun „Inky“. Passt das?
2. **Neuer Skin nach einem Sieg.** Der Auftrag sagt, dass der Wechsel läuft, aber nicht, ob Inky den
   neuen Skin danach trägt. Gebaut ist: Der Wechsel wird gezeigt, der alte Skin bleibt, ein Knopf
   „Anziehen“ legt den neuen an.
3. **Echos heller Skins.** Origami, Brief, Morgenlicht und Erste Skizze sind fast so hell wie das
   Papier. Ihre Echos tragen deshalb die dunkle Umrissfarbe des Skins statt der Körperfarbe.
4. **Echos beim Frosch.** Sie sind grün, zeigen aber Inkys Kapuze und keinen Froschkopf. Der Auftrag
   verlangt nur die Farbe. Soll der Kopf auch an die Echos?
5. **Zwei Frösche in den Vorlagen.** `uebersicht.jpg` zeigt einen Frosch mit Kapuze, `frosch.jpg` und
   die Textur `frosch_kopf` den Origami-Kopf. Gebaut ist der Origami-Kopf.

## Teil A: die zehn Skins

Jedes Bild zeigt von links: Vorschau der Regie, Stand, Lauf, Sprung.

| Skin | Frei ab | Bild | Weitere Bilder |
|---|---|---|---|
| Bleistift | 15 Sterne | `skins/bleistift.png` | `strang1/bleistift_*.png` |
| Radiert | 30 | `skins/radiert.png` | `strang1/radiert_*.png` |
| Asche | 50 | `skins/asche.png` | `asche/`, `enger_raum_asche_regen.png` |
| Origami | 70 | `skins/origami.png` | `origami/`, `welten/origami_welten.png` |
| Brief | 90 | `skins/brief.png` | `brief/`, `welten/brief_welten.png` |
| Regen | 110 | `skins/regen.png` | `regen/`, `enger_raum_asche_regen.png` |
| Frosch | Ende von Welt 3 | `skins/frosch.png` | `frosch/` |
| Tusche | 135 | `skins/tusche.png` | `tusche/`, `welten/tusche_welten.png` |
| Morgenlicht | 165 | `skins/morgenlicht.png` | `morgenlicht/`, `welten/morgenlicht_welten.png` |
| Erste Skizze | 195 | `skins/erste_skizze.png` | `strang1/erste_skizze_*.png` |

- **In allen fünf Welten** mit angesengtem Umhang, nassem Umhang und Träne: die Bilder `*_welten.png`.
- **Skin-Auswahl** mit echten Figuren und Effekten: `skin_auswahl_oben.png`, `skin_auswahl_unten.png`.
- **Bewegung reduzieren:** kein Rauch, kein Regen, kein Blinzeln, die Glut steht. Die Wolke bleibt als
  stehendes Bild ohne Regen (`bewegung_reduziert_asche_regen.png`).
- **Über Wand oder Objekt** werden Rauch und Wolke halb durchsichtig (`enger_raum_asche_regen.png`).
  Die Pfütze liegt unter den Füßen und ist im engen Raum kaum zu sehen.

**Frosch, Halslinie und Kopf.** Gemessen für 67 Bilder in acht Animationen, Daten in
`game/data/frosch_hals.json`, Werkzeuge `tools/dev/make_frosch_hals.py` und `frosch_hals_check.py`.
Ein weiteres Bild (Landen, das erste) ist in der Vorlage leer. Wo Inky stark kippt (Sprung, Fall, Tod,
Landung), trug die Messung nicht, diese Bilder sind von Hand gesetzt und nachgerechnet. Das Werkzeug
prüft: kein Rest der Kapuze über der Linie, der Kopf verdeckt die Schnittkante bis auf höchstens 2,5
Pixel, und mindestens ein Viertel der Figur bleibt stehen. Ergebnis: 67 von 67 in Ordnung. Belege je
Animation: `frosch/hals_*.png` (Linie und Anker) und `frosch/ergebnis_*.png` (im Spiel).

### Was vom Rezept abweicht

| Skin | Vorlage (Rezept oder Vorschau) | Im Spiel | Warum |
|---|---|---|---|
| Bleistift | leichte Tönung in der Vorschau | nur Striche, dafür dicker | Das Rezept sagt „Körper durchsichtig“. |
| Bleistift | vier lose Augenstriche (Vorschau) | runder Fleck aus etwa fünf Strichen | In Spielgröße ist er als Auge zu erkennen, einzelne Striche waren es nicht. |
| Bleistift | Schraffur immer als Striche | in Spielgröße teils als grauer Ton | Sonst flimmert das Muster beim Laufen. |
| Radiert | Linie `#96949c` | `#74727c`, Deckkraft 0,9 | Auf dem grauen Papier von Welt 4 ging sie unter. |
| Radiert | radierter Teil 0 bis 0,25 | 0,03 bis 0,25, Reste von Auge und Falten bis 0,35 | So zeigt es die Vorschau. |
| Asche | feine Risse | etwas gröber und heller | Feinere flimmern in Spielgröße. |
| Origami, Brief, Morgenlicht | Umriss wird mit Inky blass | Umriss bleibt voll | Origami verschwand bei Blässe 0,4 im Papier. |
| Brief | Stempelwellen ragen in der Vorschau über den Umriss | enden am Umriss | So bleibt der Stempel in jedem Bild am Körper. |
| Regen | ein Tropfen alle 1 bis 2 s | in Welt 4 keiner zusätzlich | Dort tropft Inkys nasser Umhang schon. |
| Frosch | keine Angabe zur Träne | Träne unter dem großen Froschauge | Sie gehört seit dem Ende von Welt 3 zu Inky. |
| Tusche | Strich unter den Füßen (Vorschau) | fehlt | Er steht nicht im Rezept, er gehört zur Bühne der Vorschau. Die Bahnen sind etwas schwächer als dort. |
| Morgenlicht | Auge halb durchsichtig (Vorschau) | Auge `#fffaec` deckend | So steht es im Rezept. |
| Erste Skizze | Mitteltöne 0,35 | zwei Stufen: 0,16 und 0,9 | So zeigt es die Vorschau; das Auge ist `#28283a` wie im Rezept und damit dunkler als dort. |

## Teil B: der Skin-Wechsel

- **Fünf Schritte neben der Vorlage:** `wechsel/vergleich_vorlage.png` (oben Vorlage, unten Spiel).
  Für den Frosch: `wechsel/frosch.png`. Bewegt: `wechsel/wechsel_ablauf.gif` und
  `wechsel/wechsel_frosch.gif`.
- **Dauer:** 0,8 + 0,2 + 0,8 + 0,7 + 0,5 = 3,0 s. Ein Tipp überspringt. Bei „Bewegung reduzieren“
  blendet Inky in 0,3 s über.
- **Umriss:** aus dem Standbild des Skins berechnet, beim Frosch mit Froschkopf. Rauch, Wolke, Pfütze
  und Krümel gehören nicht zum Umriss und kommen erst mit dem letzten Schritt.
- **Skin-Auswahl** (`wechsel/auswahl_wechsel.png`): Der getragene Inky steht groß oben, dort läuft der
  Wechsel. Die Wahl ist sofort gespeichert. Wer schnell mehrere antippt, bekommt den letzten. Dafür
  sind von der Liste weniger Karten auf einmal zu sehen.
- **Siegbildschirm** (`wechsel/sieg_0.png`, `sieg_1.png`, `sieg_2.png`: kein, ein, zwei neue Skins):
  „Weiter“ geht sofort. Wer vor dem Ende des Wechsels weitertippt, sieht den Skin beim nächsten Sieg
  noch einmal.
- **Frosch:** Er wird erst mit der Bildfolge am Ende von Welt 3 frei, und die läuft nach dem
  Siegbildschirm. Er bekommt deshalb direkt nach der Bildfolge eine eigene Karte auf der Weltkarte.
- **Ton:** Die Slots `erase` und `draw` sind angelegt und stumm (`docs/SOUND_SLOTS.md`).
- **Vorbereitung:** Standbild und Umriss brauchen auf dem Entwicklungsrechner 150 bis 250 ms, in
  denen der alte Inky stehen bleibt.

## Spielstand-Umstellung und Test

Version 7 wird Version 8, ebenso jeder ältere Stand ab Version 2.

- Wer einen alten Skin trägt, bekommt den schwarzen Inky. Das gilt auch für den alten „Bleistift“,
  obwohl der neue Skin dieselbe Kennung hat.
- Sterne, Geheimnisse, Geschichte und Einstellungen bleiben. Vor dem Umstellen wird eine Sicherung
  (`.v7.bak`) abgelegt.
- Skins, für die die Sterne schon reichen, sind sofort frei und gelten als gezeigt, damit nach dem
  nächsten Sieg nicht alle nacheinander vorgeführt werden.
- Wer früher einen Skin über das Vorrecht alter Stände behalten hatte, verliert es: Die Skins gibt es
  nicht mehr.
- Test: `migrate_test` (Umstellung aus jeder Version, alter Bleistift, schon umgestellter Stand bleibt
  unberührt) und `s1_view_test`.

## Tests

Volle Reihe auf dem zusammengeführten Stand (`e631bf5`), vom Test-Läufer. Danach änderten sich nur
drei Testdateien, die Spieltest-Liste und Bilder, kein Spielcode.

| Prüfung | Ergebnis |
|---|---|
| Godot-Tests, 33 Stück | beim Test-Läufer 30 grün, 3 rot; die drei hat der Haupt-Agent nach der Korrektur einzeln wiederholt, jetzt grün |
| replay_all, parked_replay | 205 Räume und 89 geparkte Räume, 0 Fehler |
| playthrough_all | 65 Level, 205 Räume, 0 Fehler |
| migrate_test | 117 OK |
| safe_area_test | 3382 Prüfungen, 0 Fehler |
| Parität Solver ↔ Spiel | grün |
| Regelfälle | 745, 0 Fehler |
| verify_all, auch `--parked` | 205 und 89 Räume, 0 Fehler |
| check_rooms | 0 Fehler, 7 Warnungen (bekannt aus R1) |
| skin_check (Farben der Echos) | 55 Kombinationen aus Skin und Welt, keine geht unter |

**Die drei roten Tests** erwarteten jeweils das alte Verhalten. Im Spiel war nichts zu ändern:

- `flow_test`: verglich das Material des Skins. Der Bleistift hat jetzt je Figur ein eigenes, weil die
  Lage des Auges darin steht. Der Test vergleicht nun den Shader.
- `story_test`: erwartete nach der Bildfolge von Welt 3 sofort die Weltkarte. Dort steht jetzt erst die
  Karte mit dem Frosch. Der Test prüft die Karte mit.
- `skin_change_view_test`: verlangte, dass der große Inky beschnitten wird. Genau das hatte ich
  absichtlich geändert.

**Räume unverändert:** Der Vergleich mit dem Stand von R1 (`e46b0ce`) ist leer für `game/levels/`,
`tools/solver/`, `puzzle_rules.gd`, `solutions.json` und `story.json`.
**Kikis Spielstand unverändert:** gleiche Größe (2479 Byte), gleiche Änderungszeit (08.12.2026) und
gleiche Prüfsumme wie bei R1.

**APK:** `build/s1.apk`, Debug-Build aus Commit `19d9b7d`. Inhalt geprüft: alle 65 Level, die neuen
Shader, Texturen und Daten sind drin, die Bildsätze der alten Skins sind weg. Sie ist dadurch 3,5 MB
kleiner als bei R1. Nicht installiert.

## Wer was gemacht hat

| Teil | Subagent | Rückläufe nach Bildvergleich |
|---|---|---|
| Gerüst: Skin-Liste, Shader-Basis, Effekte, Auswahl, Spielstand | darstellung, allein zuerst | 0 |
| Bleistift, Radiert, Erste Skizze | darstellung, Strang 1 | 2 (Auge, Braue, Radierkante) |
| Asche, Regen, Frosch | darstellung, Strang 2 | 1 (Schnittkante im Sprung, Reststriche) |
| Origami, Brief, Tusche, Morgenlicht | darstellung, Strang 3 | 2 (Lage der Marke, Schrift, Tuschebahnen) |
| Skin-Wechsel | darstellung, Strang 4 | 0 |
| Volle Testreihe | test-laeufer | – |

Der Haupt-Agent hat die Bilder mit den Vorschauen verglichen, zusammengeführt und zwei Dinge selbst
behoben: Beim Tod des Froschs fehlte in einem Bild der Körper, und in der Skin-Auswahl waren Wolke und
Rauch hart abgeschnitten.

## Nicht geprüft

- Ein echtes Handy: Aussehen, Bildrate (vor allem die Auswahl mit elf Figuren und der Schein des
  Morgenlichts) und die kurze Vorbereitung vor dem Wechsel.
- Ob die Muster in Bewegung wirklich ruhig sind. Angesehen sind Einzelbilder, kein laufendes Spiel.
- Der große Inky auf dem Titelbild in den neuen Skins ist nicht als Bild belegt. Er trägt den Skin,
  aber keine Effekte.

## Spieltest-Fragen

1. Erkennst du jeden Skin in Spielgröße wieder, auch Bleistift und Radiert in Welt 4?
2. Stören Rauch oder Wolke beim Rätseln, etwa in engen Räumen?
3. Weißt du beim Morgenlicht und beim Brief sofort, welches Echo zu dir gehört?
4. Ist der Wechsel mit 3 Sekunden zu lang, wenn du mehrere Skins ausprobierst?
5. Siehst du nach einem Sieg, dass du den neuen Skin noch anziehen musst?
6. Passt der Froschkopf beim Springen und Fallen?
