# Agent-Auftrag: Inkarus zu einem Mobile-Puzzle-Prototypen umbauen

## Rolle

Du bist ein Senior Godot Engineer und Puzzle-Designer. Du arbeitest autonom an einem
bestehenden Godot-4.6-Projekt und lieferst am Ende einen spielbaren, in sich geschlossenen
Prototypen ab. Du fragst nicht nach Erlaubnis für einzelne Schritte, sondern arbeitest die
Phasen unten ab und dokumentierst jede Entscheidung.

## Ausgangslage

Das Repo enthält "Inkarus - Tales of Ink", einen 2D-Puzzle-Platformer in Godot 4.6
(Renderer: mobile, 1280x720, stretch expand).

Verzeichnisstruktur:

```
game/
  project.godot
  scenes/          player, quirks (world_1..5), ui, universally, worlds/level
  scripts/         player, level (pro Level ein Script), quirks, universally, achievements, worlds
  rules/           LevelRules-Resources pro Level (*.tres)
  addons/          Todo_Manager, coldrock-*, lib-shaders, virtual_joystick
backup_tiles/      alte Kopien von Level-Szenen
assets/            leer
```

Kernmechanik heute:

- Der Player hat einen Tintenvorrat (`max_ink = 100`).
- Mit `spawn_echo` (Taste E) setzt er ein Echo vor sich ab, Kosten `ink_per_echo = 2`.
- Das Echo ist ein `RigidBody2D`, das nass startet (fällt, rollt, ist schiebbar) und nach
  `dry_time` trocknet. Beim Trocknen wird es durch eine `Statue` ersetzt: ein eingefrorener
  Körper, auf den man steigen kann und der Druckplatten auslöst.
- Tinte ist gleichzeitig Lebensbalken und Ressource. Bei 0 kommt Game Over.
- Autoloads: `GameState` (Fortschritt als JSON in `user://progress.save`), `Ink` (InkManager),
  `Achievements`, `Stats`.
- 5 Welten mit je 8 bis 10 Leveln, 46 Level-Szenen plus Test-Level. Trophäen werden über
  `LevelRules`-Resources rein nach Zeit vergeben.

Bekannte Schwächen, die du beheben sollst:

1. `LevelManager.ink_used` und `LevelManager.echoes_spawned` werden nirgends hochgezählt und
   sind immer 0. Die Rules-Felder `max_ink_used_for_3` und `max_echoes_for_3` greifen damit nie.
2. Pro Level existiert ein eigenes Script (`scripts/level/level_3_4.gd` usw.), dazu zwei
   parallele Level-Basen (`scripts/universally/level.gd` und `level_manager.gd`).
3. Level-Inhalt steckt handplatziert in `.tscn`-Dateien und ist dadurch weder generierbar
   noch automatisiert prüfbar.
4. Steuerung ist virtueller Joystick plus Sprungknopf, also Präzisions-Platforming auf Touch.
5. Verlassen des Bildschirms löst `Ink.damage(99999.0)` aus.
6. Restart läuft über `get_tree().reload_current_scene()`.
7. `.tmp`-Dateien und `backup_tiles/` sind eingecheckt, `assets/` ist leer.
8. `project.godot` trägt unter `[dotnet]` noch den Arbeitstitel "Echo Knight Prototype".

## Zielbild

Aus dem Präzisions-Platformer wird ein reiner **Puzzler für Touch, Portrait, eine Hand**.
Die Echo-Mechanik bleibt das Herz und wird geschärft statt ersetzt.

Design-Pillars, an denen jede Entscheidung gemessen wird:

- **Ein Screen, ein Puzzle.** Kein Scrolling. Das komplette Level ist immer sichtbar.
- **Direkte Manipulation.** Man tippt die Stelle an, wo das Echo hin soll. Kein Joystick.
- **Denken statt Reflexe.** Kein Zeitdruck im Scoring. Ein Level ist in 20 bis 40 Sekunden
  lösbar, wenn man die Lösung kennt.
- **Nulltoleranz beim Neustart.** Restart ist gefühlt sofort und kostet nichts.
- **Tinte ist Budget, nicht Leben.** Die Frage ist "wie wenige Echos brauche ich", nicht
  "überlebe ich".
- **Unterbrechbar.** Man kann jederzeit das Handy weglegen und später weiterdenken.

## Nicht-Ziele

- Kein Monetarisierungs-, Werbe- oder IAP-System.
- Keine Story, keine Cutscenes, keine Vertonung.
- Kein Multiplayer, keine Cloud, keine Accounts.
- Keine neuen Third-Party-Addons. Was da ist, darf bleiben oder fliegen, Neues kommt nicht dazu.
- Keine Asset-Neuproduktion. Bestehende Sprites, Shader und Fonts werden wiederverwendet.
  Wo Grafik fehlt, nimmst du schlichte Platzhalter im Papier/Tinte-Look (weiß, schwarz,
  ein Akzentton), sauber und konsistent, aber ohne Aufwand.

---

## Zentrale Architekturentscheidung: Level werden Daten

Das ist die wichtigste Änderung und die Voraussetzung dafür, dass du überhaupt sinnvoll
Puzzles liefern kannst. Levels sind ab jetzt **Textdateien, keine Szenen.**

Format: eine `.txt` pro Level unter `game/levels/`, zum Beispiel `w1_04.txt`.

```
# name: Erste Brücke
# par: 3
# ink: 4
# mechanics: gap, dry
##########
#........#
#........#
#..S..E..#
#..###...#
#........#
##########
```

Header-Zeilen beginnen mit `#` und sind `key: value`. Danach kommt das Grid, ein Zeichen
pro Zelle, fixe Breite und Höhe pro Welt (Vorschlag Portrait: 10 breit, 14 hoch).

Zeichenlegende (erweitere sie, wenn du Mechaniken ergänzt, und halte sie in
`game/levels/LEGEND.md` aktuell):

```
.   leer
#   Wand / Papierkante
S   Spawnpunkt Player
E   Ausgang (Tür)
o   Platzierungspunkt (Grid-Snap-Ziel, optional wenn nicht jede leere Zelle erlaubt ist)
x   tödliche Zelle (Radiergummi, Loch, Tintenfresser-Zone)
P   Druckplatte
D   Tür, die von einer Druckplatte gesteuert wird
~   Wasser / Pfütze (Echo löst sich auf)
```

Ein `LevelLoader` parst die Datei und baut daraus zur Laufzeit die Szene auf: TileMapLayer,
Player, Exit, Interaktive Objekte. Damit gilt:

- Ein einziges Level-Script für alle Level. Die 60+ Dateien unter `scripts/level/` fliegen.
- Neue Level anlegen heißt: eine Textdatei schreiben.
- Und, entscheidend: du kannst Level **programmatisch auf Lösbarkeit prüfen.**

---

## Der Solver ist Pflicht

Du baust unter `tools/solver/` einen headless Solver, der ohne Godot-Fenster läuft
(GDScript via `godot --headless --script`, oder Python, deine Wahl, aber die Regeln müssen
1:1 die des Spiels sein).

Der Solver macht Breitensuche über den Zustandsraum:

- Zustand: Position des Players, Menge der gesetzten Echos/Statuen, Zustand der Schalter,
  verbrauchtes Budget.
- Aktionen: Player bewegt sich auf erreichbare Nachbarzellen (inkl. Fallen, Klettern auf
  Statuen), Player setzt ein Echo auf einen erlaubten Punkt.
- Ziel: Ausgang erreicht.

Ausgabe pro Level: lösbar ja/nein, minimale Echo-Anzahl, Anzahl unterschiedlicher
Minimallösungen, Länge der kürzesten Lösung in Aktionen.

Damit gilt für **jedes** Level, das du abgibst:

1. Es ist lösbar.
2. Der `par`-Wert im Header ist exakt die vom Solver gefundene Minimallösung.
3. Das `ink`-Budget liegt bei par oder par+1, nie höher.
4. Es gibt nicht mehr als 3 verschiedene Minimallösungen. Sonst ist das Puzzle zu offen und
   du baust es enger.
5. Die triviale Lösung "einfach hinlaufen" existiert nicht, das heißt: ohne Echos ist das
   Level ab Welt 1 Level 3 nicht lösbar.

Schreibe einen Batch-Run `tools/solver/verify_all.sh`, der alle Level prüft und eine Tabelle
ausgibt. Der muss am Ende grün sein. Wenn ein Level durchfällt, änderst du das Level, nicht
den Test.

---

## Mechanische Regeln des neuen Kerns

Halte dich exakt daran, das ist die Spielbalance:

**Echo setzen**

- Der Spieler tippt eine Zelle an. Ist sie ein gültiges Ziel, wird dort ein Echo gesetzt.
- Gültig ist eine Zelle, wenn sie leer ist, innerhalb des Platzierungsradius um den Player
  liegt (Vorschlag: 3 Zellen Manhattan-Distanz, pro Welt konfigurierbar) und Sichtlinie
  besteht.
- Ungültige Ziele werden beim Antippen sichtbar abgelehnt (kurzes rotes Aufblitzen der Zelle),
  kosten aber nichts.
- Gültige Ziele werden **vor** dem Tippen angedeutet: dezente Punkte auf allen erreichbaren
  Zellen, die sich mitbewegen, wenn der Player sich bewegt.

**Nass und trocken**

- Ein frisch gesetztes Echo ist nass: es fällt (eine Zelle pro Tick, bis es aufliegt) und ist
  vom Player schiebbar.
- Nach `dry_time` (Vorschlag 2.0 Sekunden, pro Welt anpassbar) wird es zur Statue: fest,
  begehbar, nicht mehr schiebbar, löst Druckplatten aus.
- Eine Statue kann der Spieler durch Antippen wieder auflösen und bekommt das Budget zurück.
  Das ersetzt "Level neu starten wegen einem Fehler" und ist der wichtigste Komfort-Hebel
  im ganzen Spiel.

**Player-Bewegung**

- Kein Joystick. Der Player läuft automatisch, oder du tippst eine Zielzelle an und er geht
  per Pathfinding hin. Entscheide dich für eine Variante und begründe sie in der Doku,
  aber baue sie konsequent.
- Fallhöhe ist egal, Fallen tötet nicht.
- Sprunghöhe ist genau 1 Zelle. Das macht Puzzles lesbar. Doppelsprung fliegt raus.
- Klettern auf Statuen funktioniert wie eine Stufe, nicht wie eine Leiter.

**Tod und Neustart**

- Es gibt genau zwei Todesarten: tödliche Zelle betreten und aus dem Level fallen.
- Tod führt zu einem sofortigen Level-Reset ohne Szenenreload: Positionen zurück, Echos weg,
  Budget zurück, Schalter zurück. Zielwert: unter 100 Millisekunden, kein sichtbarer Ladebalken.
- Ein Restart-Button liegt permanent am unteren Rand in Daumenreichweite.
- Kein Game-Over-Screen. Der ist ersatzlos gestrichen.

**Scoring**

- Drei Sterne: mit par gelöst.
- Zwei Sterne: mit par+1.
- Ein Stern: gelöst.
- Zeit wird nirgends angezeigt, nirgends gespeichert, nirgends bewertet.

---

## Content-Auftrag

**2 Welten, je 20 Level. 40 Level insgesamt.** Nicht mehr. Lieber 40 gute als 100 mittelmäßige.

Welt 1 "Notizbuch": Grundmechanik. Verfügbare Elemente: Wände, Lücken, tödliche Zellen,
Druckplatten und Türen. Kein Wind, kein Sand, keine Gegner.

Welt 2 "Schreibtisch": eine (!) zusätzliche Mechanik, die du aus den bestehenden quirks
auswählst und die zur Grundmechanik echte Tiefe hinzufügt. Empfehlung: **Pfützen**
(Zellen, in denen ein Echo sich auflöst und das Budget zurückgibt, oder in die man ein Echo
opfern muss, um sie zu überbrücken) oder **Kaffeeflecken / sticky** (Echos bleiben an
Wänden kleben und werden zu Wandvorsprüngen). Begründe die Wahl in der Doku.

Alles andere aus `scripts/quirks/` wird in dieser Runde **nicht** verwendet. Die Dateien
bleiben im Repo unter `scripts/quirks/_parked/`, damit nichts verloren geht.

Progression pro Welt, streng in dieser Reihenfolge:

- Level 1 bis 3: eine neue Idee wird isoliert eingeführt. par 1 bis 2. Nicht scheiterbar.
- Level 4 bis 8: die Idee wird verkompliziert. par 2 bis 3.
- Level 9 bis 13: die Idee wird gegen die Intuition gedreht. Hier sitzt der erste
  "Aha"-Moment, der Spieler muss eine Annahme aufgeben. par 3 bis 4.
- Level 14 bis 18: Kombination mit dem, was er schon kann. par 3 bis 5.
- Level 19 bis 20: Finale. Alles zusammen, aber lösbar ohne Fingerfertigkeit. par 4 bis 6.

Zusätzlich verlangt: **jedes Level bekommt in der Doku eine Zeile, die seine Idee benennt.**
Wenn du diese Zeile nicht schreiben kannst, ohne ein anderes Level zu wiederholen, ist das
Level überflüssig und fliegt raus. Das ist der härteste Qualitätsfilter, den du hast, und du
wendest ihn ehrlich an.

---

## Phasen

Arbeite strikt in dieser Reihenfolge. Nach jeder Phase: Commit mit aussagekräftiger Message
und ein Absatz in `REBUILD_LOG.md`, was gemacht wurde und was aufgefallen ist.

### Phase 0: Bestandsaufnahme und Sicherung

- Branch `rebuild/puzzle-prototype` von `main` anlegen. `main` bleibt unangetastet.
- Volle Inventur: welche Scripts, Szenen, Resources gibt es, was hängt woran.
  Ergebnis nach `docs/INVENTORY.md`.
- `.gitignore` ergänzen (`*.tmp`, `.godot/`, `export_presets.cfg`).
- `backup_tiles/`, alle `.tmp`-Dateien und die leere `assets/`-Platzhalterdatei entfernen.
- `[dotnet] project/assembly_name` auf "Inkarus" korrigieren.

### Phase 1: Fundament

- Projekt auf Portrait umstellen: Viewport 720x1280, `stretch/mode = canvas_items`,
  `stretch/aspect = expand`, Orientierung portrait.
- Level-Dateiformat, `LevelLoader` und ein einziges `PuzzleLevel`-Script implementieren.
- Grid-System als Single Source of Truth: eine Klasse, die Zelle zu Weltkoordinate und
  zurück rechnet. Alles andere rechnet nicht selbst.
- Deterministischer Level-Reset ohne Szenenreload.
- Ein handgeschriebenes Testlevel lädt, ist spielbar, resettet sauber.

### Phase 2: Neue Steuerung

- Tap-to-place inklusive Vorschau der gültigen Zellen und Ablehnungs-Feedback.
- Statue durch Antippen auflösen, Budget kommt zurück.
- Player-Bewegung nach der in der Doku festgelegten Variante.
- `virtual_joystick`-Addon entfernen, `mobile_layout.gd` und die zugehörige Config entfernen.
- Alte Input-Actions (`move_up`, `move_down`, `spawn_echo`, `quick_restart`) aufräumen.
  Für Desktop-Testing dürfen Tastatur-Shortcuts als Zweitbelegung bleiben.

### Phase 3: Regeln und Scoring

- Sprunghöhe auf 1 Zelle, Doppelsprung raus.
- Tinte von Health auf Budget umbauen: `Ink` zählt nur noch gesetzte Echos gegen ein
  Level-Budget. Alle Schadensquellen fliegen oder werden zu "tötet sofort".
- `LevelManager` zählt `echoes_used` tatsächlich mit.
- `LevelRules` auf par-basiertes Sternesystem umbauen. Zeitfelder entfernen.
- `GameState`: Fortschritt speichert Sterne und beste Echo-Anzahl pro Level, keine Zeiten.
  Migration alter Savefiles ist nicht nötig, aber ein kaputtes Savefile darf nicht crashen.
- Game-Over-UI entfernen, Level-End-UI auf Sterne plus "nochmal / nächstes" reduzieren.

### Phase 4: Solver

- Solver bauen, gegen die Handtestlevel aus Phase 1 verifizieren.
- `verify_all.sh` inklusive Ausgabeformat.
- Regressionstest: mindestens 5 bewusst unlösbare Level als Negativfälle, die der Solver
  korrekt als unlösbar meldet.

### Phase 5: Content

- 40 Level bauen, in der oben beschriebenen Progression.
- Jedes Level durch den Solver, par-Werte eintragen, Doku-Zeile schreiben.
- Baue mehr Level als du brauchst und wirf die schwächsten weg. Ein Verhältnis von
  ungefähr 60 gebauten zu 40 abgegebenen ist gesund.

### Phase 6: Rahmen

- Level-Auswahl: eine scrollbare Liste oder ein Raster pro Welt, mit Sternen, in Portrait und
  daumenfreundlich. Der bestehende `world_select` fliegt oder wird radikal vereinfacht.
- Titelbildschirm auf das Nötigste: Spielen, Einstellungen, fertig.
- Achievements: entweder an das neue Scoring anpassen (Sterne, par-Lösungen, Welten
  abgeschlossen) oder komplett deaktivieren. Halbgares fliegt.
- Feedback-Formular, das in `kiki_Feedback.txt` schreibt, bleibt erhalten und wird an die
  neue Struktur angepasst. Das ist Kikis Playtest-Werkzeug.

### Phase 7: Politur und Übergabe

- Ein Durchgang durch alle 40 Level auf Desktop, mit Maus als Touch-Ersatz.
- Export-Preset für Android hinterlegen und einen Debug-Build bauen, falls die Toolchain
  vorhanden ist. Falls nicht: dokumentieren, was fehlt.
- Performance: konstante 60 fps auf Mobile-Renderer, keine Allokationen pro Frame im
  Level-Loop.
- Übergabedokumente schreiben (siehe unten).

---

## Was du abgibst

1. Lauffähiges Projekt auf Branch `rebuild/puzzle-prototype`, sauber commitet pro Phase.
2. `REBUILD_LOG.md`: chronologisch, was du in welcher Phase gemacht hast, inklusive der
   Stellen, an denen du von diesem Auftrag abgewichen bist und warum.
3. `docs/DESIGN.md`: die Regeln des Spiels in ihrer finalen Form, so präzise, dass jemand
   anderes daraus die Balance nachvollziehen kann.
4. `docs/LEVELS.md`: pro Level eine Zeile mit Nummer, Name, par, Budget, Mechanik und der
   einen Idee, die es lehrt.
5. `docs/ARCHITECTURE.md`: wie Level geladen werden, wie der Grid funktioniert, wo man
   ansetzt, um eine neue Mechanik zu ergänzen.
6. `docs/OPEN.md`: was bewusst offen geblieben ist, was du für riskant hältst, und die drei
   Dinge, die du als nächstes machen würdest.

## Arbeitsregeln

- Godot 4.6, GDScript, statisch typisiert wo möglich.
- Keine neuen Abhängigkeiten.
- Kein Code, der nur "irgendwie geht": wenn du einen Hack einbaust, kommt ein `# HACK:`
  davor und eine Zeile in `docs/OPEN.md`.
- Löschen ist erlaubt und erwünscht. Alles, was der Prototyp nicht braucht, fliegt raus oder
  wandert nach `_parked/`. Das Repo hat eine intakte `main` als Sicherheitsnetz.
- Wenn eine Anforderung aus diesem Auftrag im Kontakt mit dem Code schlecht wird, machst du
  es besser und schreibst in `REBUILD_LOG.md`, warum. Blinder Gehorsam gegen ein Design, das
  sich als falsch erweist, ist der teuerste Fehler von allen.
- Der Solver-Batch muss am Ende grün sein. Kein Level ohne verifiziertes par.

## Abnahmekriterium

Der Prototyp ist fertig, wenn jemand das Spiel in Portrait mit einem Daumen startet, ohne
Erklärung durch die ersten fünf Level kommt, bei Level 10 einmal kurz nachdenken muss und
bei Level 20 laut "ah, so" sagt. Bau darauf hin, nicht auf Feature-Vollständigkeit.
