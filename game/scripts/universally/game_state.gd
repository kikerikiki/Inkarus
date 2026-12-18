extends Node

## Autoload "GameState": Fortschritt pro Level, Einstellungen, Funde.
## Keine Zeiten, nirgends.
##
## Savefile Version 9 (Lauf S2, B2: das offene Blatt hat keinen Stern „sparsam“).
## Das Bild „Neuer Morgen“ von Welt 5 ergibt sich nur aus geschafften Räumen
## (`pieces`) und den Tränen (`drop` je Level). Ältere Stände werden beim Laden
## umgestellt, einer nach dem anderen:
##   Version 8 (zehn Skins): Ein Level ohne Stern „sparsam“ (LevelCatalog.has_thrifty,
##     das Level mit dem offenen Blatt) verliert ihn ohne Meldung. Skins, die mit der
##     alten Zählung frei waren und es mit der neuen nicht mehr wären, bleiben frei
##     (`skins_kept`, siehe migrate_v8).
##   Version 6 (Bild aus Weg, Echos, Strichen): Jeder geschaffte Raum wird ein
##     Stück (siehe migrate_v6); Weg, Echos und Striche verfallen, alles andere
##     (Sterne, Skins, Einstellungen, Geheimnisse, Szenen, Karte) bleibt.
##   Version 5 (Striche von Welt 5): Die Striche werden bleibende Striche des neuen
##     Bildes, Weg und Echos bleiben leer (siehe migrate_v5).
##   Version 4 (fünf Welten): bekommt ein leeres Bild (`picture`), sonst bleibt
##     alles (siehe migrate_v4).
##   Version 2 (Runde 4 bis 6, drei Welten): Die alte Welt 3 (Schreibtisch)
##     ist geparkt. Ihr Fortschritt, ihre Sterne und Fetzen verfallen, Welt 1
##     und 2 bleiben (siehe _migrate_v2).
##   Version 3 (vier Welten): Das Tuschebild war Welt 4 und ist jetzt Welt 5.
##     Alles, was an Welt 4 hing, wandert nach Welt 5; Welt 4 (Regen) ist neu
##     und leer. Nichts verfällt (siehe migrate_v3).
## Noch ältere oder kaputte Dateien werden still verworfen. Pro Level:
##   done / thrifty / drop  — die drei Sterne, einzeln und unabhängig
##   room                   — höchster erreichter Raum des laufenden Durchgangs
##   run_thrifty / run_drop — Zwischenstand dieses Durchgangs (für Wiedereinstieg)

const SAVE_PATH := "user://progress.save"
## Lauf Playtest: Der Test-Modus (nur Debug-Build, siehe TestMode) hat einen
## eigenen Spielstand. `progress.save` wird in ihm weder gelesen noch geschrieben.
const TEST_SAVE_PATH := "user://progress_test.save"
## Diese Einstellungen nimmt der Testspielstand beim ersten Einschalten mit.
const TEST_SEED_SETTINGS := ["haptics", "volume", "music_volume", "reduce_motion"]
const SAVE_VERSION := 9
## Schwellen, die bis Version 8 anders waren (Lauf S2, B2): Die Erste Skizze verlangte
## die volle Summe, damals 195. Umstellungen fragen mit der alten Schwelle, ob ein
## Skin frei WAR, sonst bekäme sie ein Stand mit 194 alten Sternen geschenkt.
const V8_STARS := {"erste_skizze": 195}
## Version 3 -> 4: Diese Welt (Tuschebild) rückt um eins nach hinten.
const V3_MOVED_WORLD := 4
## Lauf S1 (Version 7 -> 8): Die Skins sind neu. Jeder alte Skin wird zum
## Standard-Inky; die Ids `schwarz` und das alte `bleistift` bleiben gültig,
## bedeuten aber ab Version 8 etwas anderes.
const SKIN_DEFAULT := "schwarz"
const SKINS_FILE := "res://data/skins.json"
## Was aus einem Spielstand der Version 2 verfällt: alles ab dieser Welt ...
const V2_FIRST_LAPSED_WORLD := 3
## ... die Bildfolge, die zur alten Welt 3 gehörte ...
const V2_LAPSED_SEQUENCES := ["finale"]
## ... und die Erklärkarten, die es nur dort gab. Ihre Mechaniken kommen in
## den neuen Welten wieder und werden dann neu erklärt.
const V2_LAPSED_NOTES := ["nass", "lampe", "papier", "presse", "kaffee",
	"zahnluecke", "dauernass", "nassplatte"]
const DEFAULT_SETTINGS := {"haptics": true, "volume": 0.8, "music_volume": 0.6, "skin": "schwarz",
	"reduce_motion": false, "language": ""}   # language: "" = Systemsprache (Lauf N3)

## Ein anderer Pfad ist ein anderer Spielstand (Tests lenken hierher um und
## setzen die Felder von Hand): Was nur zum alten gehörte und kein Test kennt,
## die schon gezeigten und die behaltenen Skin-Freischaltungen, gilt für ihn nicht.
var save_path: String = SAVE_PATH:
	set(value):
		save_path = value
		skins_shown = {}
		skins_kept = {}

signal changed

## Lauf Playtest: Läuft der Test-Modus? (`save_path` ist dann TEST_SAVE_PATH.)
## Wirksam ist er nur im Debug-Build: siehe `test_active`.
var test_mode := false

# "w01_04" -> {"done", "thrifty", "drop", "room", "run_thrifty", "run_drop"}
var progress: Dictionary = {}
# "1" -> true: geheimer Ausgang der Welt gefunden (Bonuslevel sichtbar)
var secrets: Dictionary = {}
var settings: Dictionary = DEFAULT_SETTINGS.duplicate()
# Wo Inky auf der Karte steht: {"world": int, "level": String}
var map_pos: Dictionary = {}
# "pfuetze" -> true: Erklärkarte schon einmal gesehen (Notizen-Bildschirm)
var notes: Dictionary = {}
## Lauf S1: "bleistift" -> true: Die Freischaltung dieses Skins wurde schon
## gezeigt (Siegbildschirm). Beim Umstellen von Version 7 gelten alle Skins, die
## dann schon frei sind, als gezeigt, damit alte Stände keine Reihe von
## Meldungen bekommen. Der Standard-Inky steht nicht darin.
var skins_shown: Dictionary = {}
## Lauf S2, B2: Skins, die ein Stand unter der alten Sternzählung frei hatte und
## mit der neuen nicht mehr frei wäre ("erste_skizze" -> true). `skin_free`
## beachtet sie dauerhaft. Ein Spiel von vorn (`wipe`) leert sie.
var skins_kept: Dictionary = {}
## Lauf R1, Teil C: Die Stücke des Bildes von Welt 5. "w05_03_02" -> bool: Der
## Raum ist (irgendwann) geschafft, sein Stück ist im Bild und bleibt für immer.
## Der Wert sagt, ob das Stück schon eingemalt wurde (die Levelauswahl hat es
## gezeigt): false = noch einzumalen. Wird beim Einmalen auf true gesetzt, bevor
## es läuft, damit ein App-Neustart mittendrin nichts verliert (das Stück ist
## da) und nichts doppelt malt.
var pieces: Dictionary = {}
## Lauf T6, B7: stumme Szenen, die dieser Spielstand schon gesehen hat
## ("w1_anfang" -> true). Neuer Schlüssel ohne Versionssprung: Ein Stand ohne
## ihn hat noch keine gesehen.
var scenes: Dictionary = {}
## Lauf N1, Teil 1D: gefundene Heftseiten von Welt 1, je Level ("w01_04" -> true).
## Neuer Schlüssel ohne Versionssprung: Ein Stand ohne ihn hat noch keine gefunden.
var pages: Dictionary = {}
## Lauf N1, Teil 2A: Welten, deren Freischaltung die Weltkarte schon gezeigt hat
## ("3" -> true). Fehlt der Schlüssel (alter Stand), gelten alle beim Laden schon
## freien Welten als gezeigt, damit ein alter Stand keine Reihe Blenden bekommt.
var unlocks_seen: Dictionary = {}

func _ready() -> void:
	# Der Merker liegt in einer eigenen Datei; in einem Release-Build ist er wirkungslos.
	if TestMode.available() and TestMode.flag_set():
		test_mode = true
		save_path = TEST_SAVE_PATH
	_load()
	Lang.apply()   # Lauf N3: Sprache aus dem Spielstand (sonst Systemsprache)

## Gilt der Test-Modus gerade (an UND Debug-Build)? Die eine Frage, die
## LevelCatalog und die Karte stellen.
func test_active() -> bool:
	return test_mode and TestMode.available()

## Schaltet den Test-Modus um und lädt den anderen Spielstand. Rückgabe: ob er
## danach so steht, wie verlangt (im Release-Build nie an). Der Testspielstand
## übernimmt beim ersten Einschalten nur die Einstellungen (TEST_SEED_SETTINGS),
## nie den Fortschritt. `progress.save` wird dabei nur gelesen, nie geschrieben.
func set_test_mode(on: bool) -> bool:
	if on and not TestMode.available():
		return false
	if on == test_mode:
		return true
	if on:
		if not FileAccess.file_exists(TEST_SAVE_PATH):
			_write_test_seed()
		test_mode = true
		save_path = TEST_SAVE_PATH
	else:
		test_mode = false
		save_path = SAVE_PATH
	TestMode.write_flag(on)
	_load(false)
	changed.emit()
	return true

func _write_test_seed() -> void:
	var seeded := DEFAULT_SETTINGS.duplicate()
	for key: String in TEST_SEED_SETTINGS:
		seeded[key] = settings.get(key, DEFAULT_SETTINGS[key])
	var f := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Testspielstand nicht schreibbar: " + TEST_SAVE_PATH)
		return
	f.store_string(JSON.stringify({
		"version": SAVE_VERSION, "levels": {}, "secrets": {}, "settings": seeded,
		"notes": {}, "map": {}, "skins_shown": {}, "skins_kept": {}, "pieces": {}, "scenes": {},
		"pages": {}, "unlocks_seen": {},
	}))

# ---------------------------------------------------------------- Sterne

func _entry(level_id: String) -> Dictionary:
	var entry: Variant = progress.get(level_id)
	return entry if typeof(entry) == TYPE_DICTIONARY else {}

## [geschafft, sparsam, Tropfen]. Ein Level ohne Stern „sparsam“ (Lauf S2, B2)
## hat an dieser Stelle immer `false`; die Plätze bleiben, damit „Tropfen“ überall
## der dritte ist. Wie viele Sterne ein Level hat, sagt `LevelCatalog.max_stars`.
func star_flags(level_id: String) -> Array[bool]:
	var e := _entry(level_id)
	return [bool(e.get("done", false)),
		bool(e.get("thrifty", false)) and _has_thrifty(level_id),
		bool(e.get("drop", false))]

## Hat das Level einen Stern „sparsam“? Spät gebunden wie `_boss_of` (LevelCatalog
## braucht GameState selbst). Ohne Autoloads (Werkzeug) und für ein unbekanntes
## Level: ja.
static func _has_thrifty(level_id: String) -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or not tree.root.has_node("GameState"):
		return true
	var cat := load("res://scripts/puzzle/level_catalog.gd") as GDScript
	return bool(cat.call("has_thrifty", level_id)) if cat != null else true

func get_stars(level_id: String) -> int:
	var n := 0
	for flag in star_flags(level_id):
		if flag:
			n += 1
	return n

func is_solved(level_id: String) -> bool:
	return bool(_entry(level_id).get("done", false))

## Trägt einen abgeschlossenen Durchgang ein. Jeder Stern bleibt, sobald er
## einmal verdient wurde. Rückgabe: die Sterne DIESES Durchgangs.
##
## Lauf N5, Teil 2: `via_secret` = das Level wurde über den geheimen Ausgang verlassen. Dann
## gilt es NICHT als geschafft (`done` bleibt, wie es ist), das nächste Level öffnet nicht:
## Dafür muss das Level noch einmal über den normalen Ausgang gehen. Tropfen und Stern
## „sparsam“ dieses Durchgangs bleiben. War das Level schon geschafft, ändert sich nichts
## (nie wird etwas weggenommen). Rückgabe: wie bisher; `[0]` ist dann `false`, wenn das
## Level durch diesen Durchgang nicht geschafft ist.
func complete_level(level_id: String, thrifty: bool, drop: bool, via_secret: bool = false) -> Array[bool]:
	var e := _entry(level_id)
	var secret_only := via_secret and not bool(e.get("done", false))
	if not secret_only:
		e["done"] = true
	if via_secret:
		e["secret_out"] = true
	# Ohne Stern „sparsam“ (das offene Blatt) bleibt der Eintrag leer; der laufende
	# Durchgang (`run_thrifty`) stört dort nicht.
	var thrifty_star := thrifty and _has_thrifty(level_id)
	e["thrifty"] = (bool(e.get("thrifty", false)) or thrifty) and _has_thrifty(level_id)
	e["drop"] = bool(e.get("drop", false)) or drop
	e["room"] = 0
	e["run_thrifty"] = true
	e["run_drop"] = false
	progress[level_id] = e
	_save()
	changed.emit()
	return [not secret_only, thrifty_star, drop]

## Wurde das Level schon einmal über den geheimen Ausgang verlassen? (Nur zum Merken.)
func left_via_secret(level_id: String) -> bool:
	return bool(_entry(level_id).get("secret_out", false))

func total_stars() -> int:
	var total := 0
	for id: String in progress.keys():
		total += get_stars(id)
	return total

# ---------------------------------------------------------------- Durchgang

## Zwischenstand des laufenden Durchgangs: {"room", "thrifty", "drop"}.
func get_run(level_id: String) -> Dictionary:
	var e := _entry(level_id)
	return {
		"room": maxi(0, int(e.get("room", 0))),
		"thrifty": bool(e.get("run_thrifty", true)),
		"drop": bool(e.get("run_drop", false)),
	}

## Checkpoint: Raum `room` erreicht, mit dem Zwischenstand der Sterne.
func save_run(level_id: String, room: int, thrifty: bool, drop: bool) -> void:
	var e := _entry(level_id)
	e["room"] = room
	e["run_thrifty"] = thrifty
	e["run_drop"] = drop
	progress[level_id] = e
	_save()

func clear_run(level_id: String) -> void:
	if not progress.has(level_id):
		return
	save_run(level_id, 0, true, false)

# ---------------------------------------------------------------- Funde

func mark_secret(world: int) -> void:
	if secrets.has(str(world)):
		return
	secrets[str(world)] = true
	_save()
	changed.emit()

func has_secret(world: int) -> bool:
	return secrets.has(str(world))

# ---------------------------------------------------------------- Bild

## Ein Raum von Welt 5 ist geschafft: sein Stück kommt ins Bild, beim ersten
## Mal (noch nicht eingemalt). Nochmal spielen ändert nichts. Rückgabe: ob es neu ist.
func mark_piece(room_id: String) -> bool:
	if pieces.has(room_id):
		return false
	pieces[room_id] = false
	_save()
	changed.emit()
	return true

func has_piece(room_id: String) -> bool:
	return pieces.has(room_id)

## Alle Stücke im Bild, sortiert.
func piece_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in pieces:
		out.append(k)
	out.sort()
	return out

## Stücke, die noch nicht eingemalt wurden, sortiert.
func unpainted_pieces() -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in pieces:
		if not bool(pieces[k]):
			out.append(k)
	out.sort()
	return out

## Die Stücke gelten als eingemalt (vor dem Einmalen aufgerufen, siehe `pieces`).
func mark_painted(ids: PackedStringArray) -> void:
	var any := false
	for id in ids:
		if pieces.has(id) and not bool(pieces[id]):
			pieces[id] = true
			any = true
	if any:
		_save()

## Zelle aus einem Array [x, y] (für die Umstellung von Version 5), sonst (-1, -1).
static func _cell_of(v: Variant) -> Vector2i:
	if typeof(v) == TYPE_ARRAY and (v as Array).size() >= 2:
		return Vector2i(int(v[0]), int(v[1]))
	return Vector2i(-1, -1)

# ---------------------------------------------------------------- Heftseiten (Lauf N1)

func page_found(level_id: String) -> bool:
	return pages.has(level_id)

## Lauf N3 (B, Teil 4): Beim ersten Betreten des Levels (erster Raum geöffnet), ohne Antippen.
## Rückgabe: ob sie neu ist.
func mark_page(level_id: String) -> bool:
	if pages.has(level_id):
		return false
	pages[level_id] = true
	_save()
	changed.emit()
	return true

## Lauf N3 (B, Teil 4), alte Spielstände: Der Spielstand hat kein „betreten“ je Level. Ein Eintrag in
## `progress` entsteht erst beim ersten Zwischenstand (Raum geschafft) oder bei `complete_level`
## (beides setzt voraus, dass das Level betreten wurde). Darum gilt: Hat Level N von Welt 1 einen
## Eintrag (Raum geschafft, Level geschafft oder aktuell geöffnet mit Zwischenstand), ist seine
## Heftseite gefunden. Ein Level, in dem nur der erste Raum geöffnet und nichts geschafft wurde,
## bekommt die Seite beim nächsten Betreten (mark_page im Raum). Läuft bei jedem Laden, ändert nur `pages`.
func _pages_from_progress() -> void:
	for key: String in progress.keys():
		if key.length() == 6 and key.begins_with("w01_") and key.substr(4).is_valid_int():
			var n := int(key.substr(4))
			if n >= 1 and n <= 13:
				pages[key] = true

# ---------------------------------------------------------------- Freischaltungen (Lauf N1)

func unlock_seen(world: int) -> bool:
	return unlocks_seen.has(str(world))

func mark_unlock_seen(world: int) -> void:
	if unlocks_seen.has(str(world)):
		return
	unlocks_seen[str(world)] = true
	_save()

# ---------------------------------------------------------------- Stumme Szenen

func scene_seen(id: String) -> bool:
	return scenes.has(id)

func mark_scene(id: String) -> void:
	if scenes.has(id):
		return
	scenes[id] = true
	_save()

## Lauf S1: Ist der Skin frei? Sterne (`stars` in skins.json) oder eine Bildfolge
## (`bildfolge`: gesehen, oder das Abschlusslevel der Welt ist geschafft, wie
## InkyTraits.has_tear). Der Standard-Inky ist immer frei, ein unbekannter nie.
func skin_free(id: String) -> bool:
	var d := skin_def(id)
	if d.is_empty():
		return false
	if d.has("tropfen_welt"):
		# Lauf N6: der erste Tropfen-Stern der Welt (egal in welchem Level). Wird aus dem Fortschritt gelesen:
		# Alte Spielstände mit so einem Stern haben den Skin damit ohne Migration (Karte: SkinReveal).
		# Lauf N12 (A5): Nachglut und die Wolke hingen vorher an Sternen (Welt 2 und 4); wer sie schon gezeigt
		# bekommen oder behalten hat oder die alte Sternschwelle (`stars_alt`) erreicht hat, behält sie.
		if skins_shown.has(id) or skins_kept.has(id) or (d.has("stars_alt") and total_stars() >= int(d["stars_alt"])):
			return true
		return drop_star_in_world(int(d["tropfen_welt"]))
	if d.has("bildfolge"):
		# Lauf N5: Erstes Licht hing vorher an Sternen (`stars_alt`). Wer den Skin damit schon hatte
		# (gezeigt, behalten oder die alte Schwelle erreicht), behält ihn.
		if sequence_done(str(d["bildfolge"])):
			return true
		return d.has("stars_alt") and (skins_shown.has(id) or skins_kept.has(id) or total_stars() >= int(d["stars_alt"]))
	# Lauf S2, B2: Wer den Skin unter der alten Zählung frei hatte, behält ihn.
	return skins_kept.has(id) or total_stars() >= int(d.get("stars", 0))

## Hat irgendein Level der Welt `world` den Tropfen-Stern?
func drop_star_in_world(world: int) -> bool:
	for key: String in progress.keys():
		if _world_of_key(key) == world and bool((progress[key] as Dictionary).get("drop", false)):
			return true
	return false

## Eintrag aus skins.json (leer, wenn es die Id nicht gibt).
static func skin_def(id: String) -> Dictionary:
	if _skin_defs.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SKINS_FILE))
		if typeof(parsed) == TYPE_DICTIONARY:
			for entry: Variant in (parsed as Dictionary).get("skins", []):
				if typeof(entry) == TYPE_DICTIONARY and (entry as Dictionary).has("id"):
					_skin_defs[str((entry as Dictionary)["id"])] = entry
	return _skin_defs.get(id, {})

static var _skin_defs: Dictionary = {}

## Weltnummer einer Bildfolge "welt3" -> 3 (0 sonst).
static func sequence_world(seq: String) -> int:
	return int(seq.substr(4)) if seq.begins_with("welt") else 0

## Bildfolge `seq` ("welt3") gesehen, oder das Abschlusslevel der Welt schon
## geschafft (Stand aus der Zeit vor der Bildfolge).
func sequence_done(seq: String) -> bool:
	if notes.has("seq:" + seq):
		return true
	var boss := _boss_of(sequence_world(seq))
	return boss != "" and is_solved(boss)

## Abschlusslevel einer Welt. Spät gebunden (kein Bezug auf LevelCatalog im Quelltext),
## weil LevelCatalog selbst GameState braucht und Werkzeuge GameState allein laden.
static func _boss_of(world: int) -> String:
	var tree := Engine.get_main_loop() as SceneTree
	if world <= 0 or tree == null or not tree.root.has_node("GameState"):
		return ""    # Werkzeug ohne Autoloads: LevelCatalog ließe sich nicht übersetzen
	var cat := load("res://scripts/puzzle/level_catalog.gd") as GDScript
	return str(cat.call("boss_of", world)) if cat != null else ""

func skin_shown(id: String) -> bool:
	return skins_shown.has(id)

func mark_skin_shown(id: String) -> void:
	if skins_shown.has(id):
		return
	skins_shown[id] = true
	_save()

# ---------------------------------------------------------------- Karte

func set_map_pos(world: int, level_id: String) -> void:
	map_pos = {"world": world, "level": level_id}
	_save()

# ---------------------------------------------------------------- Notizen

func note_seen(id: String) -> bool:
	return notes.has(id)

func mark_note(id: String) -> void:
	if notes.has(id):
		return
	notes[id] = true
	_save()

# ---------------------------------------------------------------- Einstellungen

func setting(key: String) -> Variant:
	return settings.get(key, DEFAULT_SETTINGS.get(key))

func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	_save()
	changed.emit()

# ---------------------------------------------------------------- Datei

## Löscht den Spielfortschritt samt gesehener Erklärkarten. Einstellungen
## bleiben erhalten.
func wipe() -> void:
	progress = {}
	secrets = {}
	notes = {}
	map_pos = {}
	skins_shown = {}
	skins_kept = {}
	pieces = {}
	scenes = {}
	pages = {}
	unlocks_seen = {}
	_save()
	changed.emit()

func _save() -> void:
	if test_mode and save_path == SAVE_PATH:
		push_error("Test-Modus darf progress.save nicht schreiben")
		return
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		# Lauf N12 (A1): Logcat-tauglich (Tag „Spielstand“), mit Fehlercode; ohne Speichern gibt es keinen Fetzen.
		push_warning("Spielstand: Savefile nicht schreibbar: %s (Fehler %d), Fortschritt geht beim Beenden verloren" % [
			save_path, FileAccess.get_open_error()])
		return
	f.store_string(JSON.stringify({
		"version": SAVE_VERSION, "levels": progress, "secrets": secrets,
		"settings": settings, "notes": notes, "map": map_pos,
		"skins_shown": skins_shown, "skins_kept": skins_kept, "pieces": pieces,
		"scenes": scenes, "pages": pages, "unlocks_seen": unlocks_seen,
	}))

## `write_back`: Eine Umstellung alter Stände darf gleich zurückgeschrieben
## werden (beim Start); beim Umschalten des Test-Modus nicht.
func _load(write_back := true) -> void:
	progress = {}
	secrets = {}
	notes = {}
	map_pos = {}
	skins_shown = {}
	skins_kept = {}
	pieces = {}
	scenes = {}
	pages = {}
	unlocks_seen = {}
	settings = DEFAULT_SETTINGS.duplicate()
	if not FileAccess.file_exists(save_path):
		return
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		push_warning("Spielstand: Savefile nicht lesbar: %s (Fehler %d), es startet leer" % [save_path, FileAccess.get_open_error()])
		return
	var json := JSON.new()
	if json.parse(f.get_as_text()) != OK:
		push_warning("Spielstand: Savefile kaputt (JSON, Zeile %d): %s, es startet leer" % [json.get_error_line(), save_path])
		return
	var parsed: Variant = json.data
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Spielstand: Savefile ohne Wörterbuch: " + save_path)
		return  # kaputtes Savefile: leer starten statt crashen
	var root: Dictionary = parsed
	var version := int(root.get("version", 0))
	if version < 2 or version > SAVE_VERSION:
		push_warning("Spielstand: Version %d unbekannt (erwartet 2 bis %d), der Stand wird verworfen" % [version, SAVE_VERSION])
		return  # noch älterer (oder unbekannter) Spielstand: verwerfen
	if version == 3:
		root = migrate_v3(root)
	if version == 3 or version == 4:
		root = migrate_v4(root)
	if version >= 3 and version <= 5:
		root = migrate_v5(root)
	if version >= 3 and version <= 6:
		root = migrate_v6(root)
	if version <= 7:
		root = migrate_v7(root)
	if version <= 8:
		root = migrate_v8(root, version)
	var levels: Variant = root.get("levels")
	if typeof(levels) == TYPE_DICTIONARY:
		for key: Variant in (levels as Dictionary).keys():
			var value: Variant = (levels as Dictionary)[key]
			if typeof(key) == TYPE_STRING and typeof(value) == TYPE_DICTIONARY:
				progress[key] = value
	var found: Variant = root.get("secrets")
	if typeof(found) == TYPE_DICTIONARY:
		for key: Variant in (found as Dictionary).keys():
			secrets[str(key)] = true
	var pos: Variant = root.get("map")
	if typeof(pos) == TYPE_DICTIONARY and (pos as Dictionary).has("level"):
		map_pos = {"world": int((pos as Dictionary).get("world", 1)),
			"level": str((pos as Dictionary)["level"])}
	var seen: Variant = root.get("notes")
	if typeof(seen) == TYPE_DICTIONARY:
		for key: Variant in (seen as Dictionary).keys():
			notes[str(key)] = true
	var stored: Variant = root.get("settings")
	if typeof(stored) == TYPE_DICTIONARY:
		for key: String in DEFAULT_SETTINGS:
			if (stored as Dictionary).has(key) \
					and typeof((stored as Dictionary)[key]) == typeof(DEFAULT_SETTINGS[key]):
				settings[key] = (stored as Dictionary)[key]
	var pcs: Variant = root.get("pieces")
	if typeof(pcs) == TYPE_DICTIONARY:
		for key: Variant in (pcs as Dictionary).keys():
			pieces[str(key)] = bool((pcs as Dictionary)[key])
	var seen_scenes: Variant = root.get("scenes")
	if typeof(seen_scenes) == TYPE_DICTIONARY:
		for key: Variant in (seen_scenes as Dictionary).keys():
			scenes[str(key)] = true
	var found_pages: Variant = root.get("pages")
	if typeof(found_pages) == TYPE_DICTIONARY:
		for key: Variant in (found_pages as Dictionary).keys():
			pages[str(key)] = true
	_pages_from_progress()
	var seen_unlocks: Variant = root.get("unlocks_seen")
	var seed_unlocks := typeof(seen_unlocks) != TYPE_DICTIONARY
	if not seed_unlocks:
		for key: Variant in (seen_unlocks as Dictionary).keys():
			unlocks_seen[str(key)] = true
	var shown: Variant = root.get("skins_shown")
	if typeof(shown) == TYPE_DICTIONARY:
		for key: Variant in (shown as Dictionary).keys():
			skins_shown[str(key)] = true
	var kept: Variant = root.get("skins_kept")
	if typeof(kept) == TYPE_DICTIONARY:
		for key: Variant in (kept as Dictionary).keys():
			skins_kept[str(key)] = true
	if version == 2:
		_migrate_v2()
	if seed_unlocks:
		for w in range(1, LevelCatalog.WORLD_COUNT + 1):
			if LevelCatalog.world_unlocked(w):
				unlocks_seen[str(w)] = true
	var skin_before := str(settings.get("skin", ""))
	_check_skin()
	if write_back and (version != SAVE_VERSION or skin_before != str(settings["skin"])):
		# Lauf R1: Die Datei wird erst überschrieben, wenn sie sicher gelesen ist,
		# und die alte Fassung bleibt einmal als Sicherung liegen.
		if version != SAVE_VERSION:
			var bak := "%s.v%d.bak" % [save_path, version]
			if not FileAccess.file_exists(bak):
				DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(bak))
		_save()

## Welt eines Level-Schlüssels ("w03_04" -> 3), 0 wenn er keiner ist.
static func _world_of_key(key: String) -> int:
	var cut := key.find("_")
	if not key.begins_with("w") or cut < 2:
		return 0
	return int(key.substr(1, cut - 1))

## Level-Schlüssel der Welt `from` auf Welt `to` umgeschrieben ("w04_07" ->
## "w05_07"); jeder andere Text bleibt, wie er ist.
static func _moved_key(key: String, from: int, to: int) -> String:
	if _world_of_key(key) != from:
		return key
	return "w%02d%s" % [to, key.substr(key.find("_"))]

## Version 3 -> 4 (T1.0): Das Tuschebild rückt von Welt 4 auf Welt 5. Nimmt
## den rohen Inhalt der Datei und gibt ihn umgestellt zurück; das Original
## bleibt unberührt. Wandert mit: Fortschritt je Level (Sterne, Fetzen über
## den Tropfen-Stern, laufender Durchgang), der geheime Ausgang, die
## Kartenposition. Notizen (Erklärkarten, gesehene Bildfolgen wie
## `seq:finale`) und Einstellungen hängen an keiner Weltnummer und bleiben.
## Skins, die mit den alten Schwellen schon frei waren, bleiben es
## (`owned_skins`). Ein Stand, der schon Version 4 (oder neuer) ist, kommt
## unverändert zurück: Zweimal umstellen schadet nicht.
static func migrate_v3(root: Dictionary) -> Dictionary:
	if int(root.get("version", 0)) != 3:
		return root
	var out := root.duplicate(true)
	out["version"] = 4
	var to := V3_MOVED_WORLD + 1
	var levels: Variant = out.get("levels")
	if typeof(levels) == TYPE_DICTIONARY:
		var moved := {}
		for key: Variant in (levels as Dictionary).keys():
			moved[_moved_key(str(key), V3_MOVED_WORLD, to)] = (levels as Dictionary)[key]
		out["levels"] = moved
	var found: Variant = out.get("secrets")
	if typeof(found) == TYPE_DICTIONARY:
		var moved := {}
		for key: Variant in (found as Dictionary).keys():
			var w := str(key)
			moved[str(to) if w == str(V3_MOVED_WORLD) else w] = (found as Dictionary)[key]
		out["secrets"] = moved
	var pos: Variant = out.get("map")
	if typeof(pos) == TYPE_DICTIONARY:
		var at := (pos as Dictionary).duplicate()
		if at.has("level"):
			at["level"] = _moved_key(str(at["level"]), V3_MOVED_WORLD, to)
		if at.has("world") and int(at["world"]) == V3_MOVED_WORLD:
			at["world"] = to
		out["map"] = at
	return out

## Version 4 -> 5 (T5): Das Bild aus den Strichen ist neu. Ein älterer Stand
## bekommt ein leeres Bild (kein Raum hat gespeicherte Striche, auch nicht die
## schon geschafften); alles andere bleibt. Nimmt den rohen Inhalt und gibt ihn
## umgestellt zurück; das Original bleibt unberührt. Ein Stand, der schon
## Version 5 ist, kommt unverändert zurück.
static func migrate_v4(root: Dictionary) -> Dictionary:
	var v := int(root.get("version", 0))
	if v != 4:
		return root
	var out := root.duplicate(true)
	out["version"] = 5
	out["picture"] = {}
	return out

## Version 5 -> 6 (Lauf T6, C1): Das Bild von Welt 5 besteht jetzt aus Weg, Echos
## und Strichen. Die gespeicherten Striche der Version 5 (start, dir, len) werden
## bleibende Striche (Pinselpunkt = Zelle vor dem Start, dazu alle Zellen), der
## eingesammelte Tropfen wird die Zelle des Tropfens im Raum; Weg und Echos
## bleiben leer. Das Original bleibt unberührt, Version 6 kommt unverändert zurück.
static func migrate_v5(root: Dictionary) -> Dictionary:
	var v := int(root.get("version", 0))
	if v != 5:
		return root
	var out := root.duplicate(true)
	out["version"] = 6
	var pic: Dictionary = {}
	var old: Variant = root.get("picture")
	if typeof(old) == TYPE_DICTIONARY:
		for key: Variant in (old as Dictionary).keys():
			var e: Variant = (old as Dictionary)[key]
			if typeof(e) != TYPE_DICTIONARY:
				continue
			var striche: Array = []
			for sd: Variant in (e as Dictionary).get("strokes", []):
				if typeof(sd) != TYPE_DICTIONARY:
					continue
				var st := _cell_of((sd as Dictionary).get("start"))
				var dr := _cell_of((sd as Dictionary).get("dir"))
				var n := int((sd as Dictionary).get("len", 0))
				if n <= 0 or st.x < 0:
					continue
				var cells: Array = []
				for i in n:
					var c := st + dr * i
					cells.append([c.x, c.y])
				var owner := st - dr
				striche.append({"punkt": [owner.x, owner.y], "zellen": cells, "bleibt": true})
			var tear: Variant = null
			if bool((e as Dictionary).get("drop", false)):
				var dc := PuzzleLevelData.load_from_file("res://levels/rooms/%s.txt" % str(key)).drop_cell
				if dc.x >= 0:
					tear = [dc.x, dc.y]
			pic[str(key)] = {"weg": [], "echos": [], "striche": striche, "tropfen": tear}
	out["picture"] = pic
	return out

## Version 6 -> 7 (Lauf R1, Teil C): Das Bild von Welt 5 ist jetzt ein festes Bild
## aus Stücken, je Raum eines. Geschaffte Räume werden Stücke, und zwar alle, die
## der Stand von Version 6 kennt:
##   - Räume mit einem Eintrag im alten Bild (`picture`),
##   - alle Räume eines Levels von Welt 5 mit `done`,
##   - die Räume vor dem Checkpoint eines angefangenen Levels (`room` = k heißt:
##     Raum 0 bis k-1 sind geschafft; ein verlassenes Level behält sie).
## Alle diese Stücke gelten als schon eingemalt (kein Einmalen beim ersten Start).
## Weg, Echos und Striche verfallen. Alles andere bleibt. Das Original bleibt
## unberührt, Version 7 kommt unverändert zurück.
static func migrate_v6(root: Dictionary) -> Dictionary:
	if int(root.get("version", 0)) != 6:
		return root
	var out := root.duplicate(true)
	out["version"] = 7
	var pcs := {}
	var old: Variant = root.get("picture")
	if typeof(old) == TYPE_DICTIONARY:
		for key: Variant in (old as Dictionary).keys():
			if str(key).begins_with("w05_") and typeof((old as Dictionary)[key]) == TYPE_DICTIONARY:
				pcs[str(key)] = true
	var levels: Variant = root.get("levels")
	if typeof(levels) == TYPE_DICTIONARY:
		for key: Variant in (levels as Dictionary).keys():
			var lv := str(key)
			var e: Variant = (levels as Dictionary)[key]
			if _world_of_key(lv) != 5 or typeof(e) != TYPE_DICTIONARY:
				continue
			var m := LevelManifest.load_from_file("res://levels/%s.level" % lv)
			var upto := m.room_ids.size() if bool((e as Dictionary).get("done", false)) \
				else clampi(int((e as Dictionary).get("room", 0)), 0, m.room_ids.size())
			for i in upto:
				pcs[m.room_ids[i]] = true
	out["pieces"] = pcs
	out.erase("picture")
	return out

## Version 7 -> 8 (Lauf S1): Die zehn Skins sind neu, die alten (Nachtblau bis
## Leuchtstift) fallen weg. Wer irgendeinen Skin trägt, bekommt den Standard-Inky
## (`schwarz`); das gilt auch für ein altes `bleistift`, denn die Id gehört jetzt
## dem neuen Skin. `owned_skins` verfällt. Neu ist `skins_shown`: Alle Skins, die
## in diesem Stand schon frei sind (Sterne aus `levels`, Bildfolge `welt3` aus
## `notes` oder Abschlusslevel von Welt 3 geschafft), gelten als schon gezeigt,
## damit der Siegbildschirm keine Reihe von Meldungen bringt. Gilt für jede
## ältere Version (auch 2, das die Kette sonst nicht durchläuft). Das Original
## bleibt unberührt, Version 8 kommt unverändert zurück.
static func migrate_v7(root: Dictionary) -> Dictionary:
	var v := int(root.get("version", 0))
	if v >= 8 or v < 2:
		return root
	var out := root.duplicate(true)
	out["version"] = 8
	out.erase("owned_skins")
	var settings_in: Variant = out.get("settings")
	var st: Dictionary = (settings_in as Dictionary) if typeof(settings_in) == TYPE_DICTIONARY else {}
	st["skin"] = SKIN_DEFAULT
	out["settings"] = st
	var stars := 0
	var levels: Variant = root.get("levels")
	var lv: Dictionary = (levels as Dictionary) if typeof(levels) == TYPE_DICTIONARY else {}
	for key: Variant in lv.keys():
		var value: Variant = lv[key]
		if v == 2 and _world_of_key(str(key)) >= V2_FIRST_LAPSED_WORLD:
			continue    # verfällt gleich (_migrate_v2)
		if typeof(value) == TYPE_DICTIONARY:
			for flag: String in ["done", "thrifty", "drop"]:
				if bool((value as Dictionary).get(flag, false)):
					stars += 1
	var notes_in: Variant = root.get("notes")
	var nt: Dictionary = (notes_in as Dictionary) if typeof(notes_in) == TYPE_DICTIONARY else {}
	var shown := {}
	var f := FileAccess.open(SKINS_FILE, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
	if typeof(parsed) == TYPE_DICTIONARY:
		for entry: Variant in (parsed as Dictionary).get("skins", []):
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var e: Dictionary = entry
			var id := str(e.get("id", ""))
			if id == "" or id == SKIN_DEFAULT:
				continue
			if e.has("tropfen_welt") and not e.has("stars_alt"):   # N12: Nachglut und Wolke haben die alte Sternschwelle weiter
				continue    # Lauf N6: Neun Leben ist neu: Seine Karte soll einmal kommen (kein „schon gezeigt“)
			var free := false
			if e.has("bildfolge"):
				var seq := str(e["bildfolge"])
				var boss := _boss_of(sequence_world(seq))
				var gone := v == 2 and sequence_world(seq) >= V2_FIRST_LAPSED_WORLD
				free = not gone and (bool(nt.get("seq:" + seq, false))
					or (boss != "" and typeof(lv.get(boss)) == TYPE_DICTIONARY
						and bool((lv[boss] as Dictionary).get("done", false))))
				if e.has("stars_alt") and stars >= int(e["stars_alt"]):
					free = true    # Lauf N5: Erstes Licht hing vorher an Sternen
			else:
				free = stars >= int(V8_STARS.get(id, e.get("stars", e.get("stars_alt", 0))))
			if free:
				shown[id] = true
	out["skins_shown"] = shown
	return out

## Version 8 -> 9 (Lauf S2, B2): Das Level mit dem offenen Blatt hat keinen Stern
## „sparsam“ mehr (LevelCatalog.has_thrifty). Wer ihn schon hat, verliert ihn ohne
## Meldung (`thrifty` wird false). Damit sinkt die Gesamtzahl, und ein Skin, dessen
## Schwelle der Stand unter der alten Zählung erreicht hatte, würde wieder
## verschwinden: Jeder Skin, der mit der alten Zählung frei war und mit der neuen
## nicht ist, kommt in `skins_kept` und bleibt dauerhaft frei (auch wenn er gerade
## getragen wird). Gilt für jede ältere Version (die Kette führt über migrate_v7),
## zweimal umstellen schadet nicht. `origin`: die Version der Datei vor der Kette
## (0 = die Version des Standes selbst); bei 2 zählen die Level der alten Welt 3
## und 4 nicht, sie verfallen gleich (`_migrate_v2`). Das Original bleibt unberührt.
static func migrate_v8(root: Dictionary, origin := 0) -> Dictionary:
	var v := int(root.get("version", 0))
	if v >= 9 or v < 2:
		return root
	var out := root.duplicate(true)
	out["version"] = 9
	var lapsed := (origin if origin > 0 else v) == 2
	var old_total := 0
	var new_total := 0
	var levels: Variant = out.get("levels")
	if typeof(levels) == TYPE_DICTIONARY:
		for key: Variant in (levels as Dictionary).keys():
			var value: Variant = (levels as Dictionary)[key]
			if typeof(value) != TYPE_DICTIONARY:
				continue
			var e: Dictionary = value
			var counts := not (lapsed and _world_of_key(str(key)) >= V2_FIRST_LAPSED_WORLD)
			var gone := bool(e.get("thrifty", false)) and not _has_thrifty(str(key))
			if gone:
				e["thrifty"] = false
			if not counts:
				continue
			for flag: String in ["done", "thrifty", "drop"]:
				if bool(e.get(flag, false)):
					new_total += 1
			old_total += 1 if gone else 0
		old_total += new_total
	var kept: Dictionary = {}
	var had: Variant = out.get("skins_kept")
	if typeof(had) == TYPE_DICTIONARY:
		for key: Variant in (had as Dictionary).keys():
			kept[str(key)] = true
	if old_total != new_total:
		var f := FileAccess.open(SKINS_FILE, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
		if typeof(parsed) == TYPE_DICTIONARY:
			for entry: Variant in (parsed as Dictionary).get("skins", []):
				# Lauf N5: Ein Skin mit Bildfolge zählt nur, wenn er vorher an Sternen hing (`stars_alt`).
				if typeof(entry) != TYPE_DICTIONARY or ((entry as Dictionary).has("bildfolge") and not (entry as Dictionary).has("stars_alt")):
					continue
				var need := int((entry as Dictionary).get("stars", (entry as Dictionary).get("stars_alt", 0)))
				var id := str((entry as Dictionary).get("id", ""))
				if id != "" and id != SKIN_DEFAULT and old_total >= int(V8_STARS.get(id, need)) and new_total < need:
					kept[id] = true
	out["skins_kept"] = kept
	return out

## Version 2 -> 3: Die alte Welt 3 verfällt mit allem, was an ihr hing.
func _migrate_v2() -> void:
	for key: String in progress.keys():
		if _world_of_key(key) >= V2_FIRST_LAPSED_WORLD:
			progress.erase(key)     # Sterne, Fetzen und laufender Durchgang
	for key: String in secrets.keys():
		if int(key) >= V2_FIRST_LAPSED_WORLD:
			secrets.erase(key)
	for seq: String in V2_LAPSED_SEQUENCES:
		notes.erase("seq:" + seq)
	for id: String in V2_LAPSED_NOTES:
		notes.erase(id)
	var at_world := int(map_pos.get("world", 1))
	var at_level := _world_of_key(str(map_pos.get("level", "")))
	if at_world >= V2_FIRST_LAPSED_WORLD or at_level >= V2_FIRST_LAPSED_WORLD:
		map_pos = {}

## Der gewählte Skin bleibt, wenn er (noch) frei ist; sonst zurück auf den
## Standard-Inky.
func _check_skin() -> void:
	var id := str(settings.get("skin", DEFAULT_SETTINGS["skin"]))
	if id != SKIN_DEFAULT and not skin_free(id):
		settings["skin"] = SKIN_DEFAULT
