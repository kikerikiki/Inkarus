extends SceneTree

## Lauf Playtest: Test-Modus (eigener Spielstand, alles frei, Release ohne
## Schalter) und Notiz-Knopf (Zug-Stand, Datei, Notizfeld, Tastatur).
##   godot --headless --path game --script res://../tools/dev/playtest_view_test.gd
## Läuft nur mit umgeleitetem APPDATA (build/t1/appdata): Der Test schreibt und
## löscht `progress.save`, `progress_test.save`, `test_mode.flag` und
## `playtest_notizen.txt` im Benutzerordner.

const DIR := "res://../build/playtest_rooms/"
const GS := "res://scripts/universally/game_state.gd"
const SAVE := "user://progress.save"
const TEST_SAVE := "user://progress_test.save"

var failures := 0
var checks := 0
var gs: Node
var scene: Node
# Klassen erst nach dem Start laden: Sie hängen an den Autoloads.
var TM: GDScript
var PN: GDScript
var LC: GDScript
var WM: GDScript
var PP: GDScript
var SA: GDScript
var PLD: GDScript
var LM: GDScript

## Schaltet über den Spielstand um und räumt die Karte auf, wie der Schalter.
func switch(on: bool) -> bool:
	var ok: bool = gs.set_test_mode(on)
	WM.reset_after_switch()
	return ok

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func idle() -> void:
	for i in 900:
		await process_frame
		if not scene.is_busy():
			return
	check(false, "Aktion endet")

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.index = 0
	Input.parse_input_event(e)
	await process_frame

func md5(path: String) -> String:
	return FileAccess.get_md5(path) if FileAccess.file_exists(path) else "-"

func rm(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func clean_user() -> void:
	for f in [SAVE, TEST_SAVE, TM.FLAG_PATH, PN.path]:
		rm(f)

func music_db() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musik"))

# ---------------------------------------------------------------- Räume

func load_room(name: String, text: String, ink: int) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := DIR + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 0\n# ink: %d\n%s\n" % [name, ink, text])
	f.close()
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene

## Die Mitschrift führt, vom Raumanfang nachgespielt, zum selben Zustand.
func replays(label: String) -> void:
	var snap: Dictionary = PN.snapshot(scene)
	var s: Variant = PN.replay(scene.data, str(snap["moves"]))
	check(s != null and s.key() == scene.state.key(),
		"%s: Zugfolge '%s' führt zum selben Zustand" % [label, snap["moves"]])
	check(int(snap["count"]) == scene.move_log().size(), "%s: Zahl der Züge stimmt" % label)

# ---------------------------------------------------------------- Lauf

func _run() -> void:
	await process_frame
	var dir := ProjectSettings.globalize_path("user://")
	if not (dir.replace("\\", "/").contains("/build/") and dir.replace("\\", "/").contains("/appdata/")):
		print("FAIL Benutzerordner ist nicht der umgeleitete: ", dir)
		quit(1)
		return
	create_timer(300).timeout.connect(func() -> void: quit(1))
	gs = root.get_node("GameState")
	TM = load("res://scripts/universally/test_mode.gd")
	PN = load("res://scripts/universally/playtest_notes.gd")
	LC = load("res://scripts/puzzle/level_catalog.gd")
	WM = load("res://scripts/ui/world_map.gd")
	PP = load("res://scripts/ui/playtest_panel.gd")
	SA = load("res://scripts/ui/safe_area.gd")
	PLD = load("res://scripts/puzzle/puzzle_level_data.gd")
	LM = load("res://scripts/puzzle/level_manifest.gd")
	root.size = Vector2i(360, 800)
	clean_user()
	TM.build_override = -1

	await _test_mode()
	await _release()
	await _moves()
	await _notes_file()
	await _panel()

	clean_user()
	TM.build_override = -1
	TM.write_flag(false)
	print("== %d Prüfungen, %d Fehler ==" % [checks, failures])
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- 1. Test-Modus

func _test_mode() -> void:
	print("-- Test-Modus")
	check(OS.is_debug_build() and TM.available(), "Debug-Build: Test-Modus vorhanden")
	# Echter Spielstand mit Fortschritt
	gs.save_path = SAVE
	gs.test_mode = false
	gs._load()
	gs.complete_level("w01_01", true, false)
	gs.complete_level("w01_02", true, true)
	gs.mark_note("pfuetze")
	gs.set_map_pos(1, "w01_02")
	gs.set_setting("volume", 0.3)
	gs.set_setting("music_volume", 0.2)
	gs.set_setting("reduce_motion", true)
	gs.set_setting("haptics", false)
	var before := md5(SAVE)
	var bytes_before := FileAccess.get_file_as_bytes(SAVE)
	check(before != "-", "progress.save liegt da")
	check(not LC.is_unlocked("w03_01") and not LC.world_unlocked(3),
		"ohne Test-Modus ist Welt 3 zu")
	var all = LC.all_ids()
	check(all.size() == 65, "65 Level im Katalog (%d)" % all.size())

	WM.pending_result = {"id": "w01_02", "before": [false, false, false], "secret_new": false}
	check(switch(true) and gs.test_active() and gs.save_path == GS_TEST(), "Einschalten klappt")
	check(WM.pending_result.is_empty(), "Rest der Karte (pending_result) ist weg")
	check(FileAccess.file_exists(TEST_SAVE) and TM.flag_set(), "Testspielstand und Merker liegen da")
	check(gs.progress.is_empty() and gs.notes.is_empty() and gs.map_pos.is_empty(),
		"Testspielstand übernimmt keinen Fortschritt")
	check(is_equal_approx(float(gs.setting("volume")), 0.3)
		and is_equal_approx(float(gs.setting("music_volume")), 0.2)
		and bool(gs.setting("reduce_motion")) and not bool(gs.setting("haptics")),
		"Testspielstand übernimmt die Einstellungen (Lautstärke, Bewegung, Vibration)")
	var unlocked := 0
	for id in all:
		if LC.is_unlocked(id):
			unlocked += 1
	check(unlocked == 65, "alle 65 Level frei (%d)" % unlocked)
	var worlds_ok := true
	var bonus_ok := true
	for w in range(1, 6):
		worlds_ok = worlds_ok and LC.world_unlocked(w)
		bonus_ok = bonus_ok and LC.bonus_shown(w) and not gs.has_secret(w)
	check(worlds_ok, "alle fünf Welten frei")
	check(bonus_ok, "Bonusknoten sichtbar, has_secret bleibt falsch")
	check(not gs.is_solved("w01_01") and gs.total_stars() == 0, "Sterne des Testspielstands: leer")

	# Spielen im Test-Modus: schreibt nur den Testspielstand
	gs.complete_level("w02_03", true, true)
	gs.mark_secret(2)
	check(gs.has_secret(2) and not LC.is_unlocked("w02_99"), "Fund des geheimen Ausgangs läuft normal")
	gs.save_run("w03_02", 1, true, false)
	gs.set_setting("volume", 0.9)
	gs.set_setting("music_volume", 0.7)
	gs.set_setting("skin", "schwarz")
	gs.mark_note("x")
	gs.mark_scene("w1_anfang")
	gs.set_map_pos(2, "w02_03")
	gs.save_picture("w05_01_01", {"weg": [[1, 1]], "echos": [], "striche": [], "tropfen": null})
	check(md5(SAVE) == before, "progress.save nach Spielen und Einstellungen unverändert")
	gs.wipe()
	check(md5(SAVE) == before, "progress.save nach Fortschritt löschen unverändert")
	check(gs.progress.is_empty() and not gs.has_secret(2), "Löschen leert den Testspielstand")
	gs.complete_level("w04_01", true, false)
	gs.set_setting("music_volume", 0.7)
	var test_db := music_db()
	var hold := md5(TEST_SAVE)

	check(switch(false) and not gs.test_active() and gs.save_path == SAVE, "Ausschalten klappt")
	check(not TM.flag_set(), "Merker ist weg")
	check(md5(SAVE) == before and FileAccess.get_file_as_bytes(SAVE) == bytes_before,
		"progress.save nach dem Ausschalten Byte für Byte gleich")
	check(gs.is_solved("w01_02") and gs.get_stars("w01_02") == 3 and gs.note_seen("pfuetze")
		and gs.map_pos.get("level") == "w01_02", "alter Fortschritt ist wieder da")
	check(is_equal_approx(float(gs.setting("volume")), 0.3), "alte Lautstärke ist wieder da")
	check(not is_equal_approx(music_db(), test_db), "Musikbus folgt dem geladenen Stand (%.1f -> %.1f dB)" % [test_db, music_db()])
	check(not LC.is_unlocked("w03_01"), "ohne Test-Modus ist Welt 3 wieder zu")
	check(md5(TEST_SAVE) == hold, "Testspielstand beim Ausschalten unverändert")

	# Wieder an: der Testspielstand ist, wie er war (kein neues Seed)
	switch(true)
	check(gs.is_solved("w04_01") and not gs.is_solved("w01_02")
		and is_equal_approx(float(gs.setting("music_volume")), 0.7), "Wieder an: Testspielstand wie zuletzt")
	check(is_equal_approx(music_db(), test_db), "Musikbus passt wieder zum Testspielstand")
	check(md5(SAVE) == before, "progress.save nach dem zweiten Einschalten unverändert")

	# Neustart der App: Merker liest ein frischer GameState
	var fresh: Node = load(GS).new()
	fresh.name = "FreshGameState"
	root.add_child(fresh)
	check(fresh.test_mode and fresh.save_path == fresh.TEST_SAVE_PATH and fresh.is_solved("w04_01"),
		"App-Neustart: Test-Modus bleibt an, Testspielstand geladen")
	check(md5(SAVE) == before, "progress.save nach dem Neustart unverändert")
	fresh.queue_free()

	# Einstellungsseite: Knopf, Regler und Anzeige passen zum Stand
	gs.set_setting("volume", 0.4)
	change_scene_to_file("res://scenes/ui/settings_menu.tscn")
	await wait(0.4)
	scene = current_scene
	var btn: Button = scene.test_btn
	check(btn != null and btn.text == "Testmodus: an", "Einstellungen: Schalter zeigt 'an'")
	check(is_equal_approx(scene.volume_slider.value, 0.4), "Einstellungen: Regler zeigt den Testspielstand")
	btn.pressed.emit()
	await process_frame
	check(not gs.test_active() and btn.text == "Testmodus: aus", "Schalter schaltet aus und zeigt 'aus'")
	check(is_equal_approx(scene.volume_slider.value, 0.3) and is_equal_approx(scene.music_slider.value, 0.2),
		"Regler zeigen den geladenen Stand (%.2f / %.2f)" % [scene.volume_slider.value, scene.music_slider.value])
	check(scene.motion_btn.text.ends_with("an") and scene.haptics_btn.text == "Vibration: aus",
		"Knöpfe zeigen den geladenen Stand")
	check(scene.stars_label.text.contains("%d" % gs.total_stars()) and gs.total_stars() == 5,
		"Sternzahl zeigt den geladenen Stand (%s)" % scene.stars_label.text)
	# „Fortschritt löschen“ im Test-Modus trifft nur den Testspielstand
	btn.pressed.emit()
	await process_frame
	scene.wipe_btn.pressed.emit()
	scene.wipe_btn.pressed.emit()
	await process_frame
	check(gs.progress.is_empty() and md5(SAVE) == before, "Löschen in den Einstellungen: nur Testspielstand")
	btn.pressed.emit()
	await process_frame
	check(scene.wipe_btn.text == "Fortschritt löschen" and not scene.wipe_btn.disabled,
		"Löschen-Knopf ist nach dem Umschalten wieder frisch")
	check(gs.is_solved("w01_02") and md5(SAVE) == before, "nach allem: alter Fortschritt da, Datei gleich")

# Kleiner Helfer, damit der Vergleich oben lesbar bleibt.
func GS_TEST() -> String:
	return "user://progress_test.save"

# ---------------------------------------------------------------- 2. Release

func _release() -> void:
	print("-- Release (build_override = 0)")
	TM.build_override = 0
	TM.write_flag(true)    # ein liegengebliebener Merker
	var fresh: Node = load(GS).new()
	fresh.name = "ReleaseGameState"
	root.add_child(fresh)
	check(not fresh.test_mode and fresh.save_path == fresh.SAVE_PATH and not fresh.test_active(),
		"Release: liegengebliebener Merker bleibt wirkungslos")
	check(not fresh.set_test_mode(true) and not fresh.test_active(), "Release: Einschalten wird abgelehnt")
	fresh.queue_free()
	# Test-Modus war an, der Build ist nun Release: nichts bleibt frei
	gs.test_mode = true
	check(not gs.test_active() and not LC.is_unlocked("w03_01") and not LC.world_unlocked(3)
		and not LC.bonus_shown(3), "Release: nichts ist freigeschaltet")
	gs.test_mode = false
	TM.write_flag(false)
	change_scene_to_file("res://scenes/ui/settings_menu.tscn")
	await wait(0.4)
	check(current_scene.test_btn == null and current_scene.find_child("TestMode", true, false) == null,
		"Release: kein Schalter in den Einstellungen")
	await load_room("rel", "######\n#S..E#\n######", 1)
	scene.hud.open_pause()
	await process_frame
	check(scene.hud.pause_overlay.find_child("NoteButton", true, false) == null, "Release: kein Notiz-Knopf im Pausenmenü")
	scene.hud.note_pressed.emit()
	await process_frame
	check(not scene.hud.note_open(), "Release: Notizfeld öffnet nicht")
	TM.build_override = -1
	check(TM.available(), "Override zurückgesetzt")

# ---------------------------------------------------------------- 3. Zugfolge

func _moves() -> void:
	print("-- Zugfolge")
	# Notation wie solution in challenge.json
	var acts: Array = [["m", 1], ["m", -1], ["c", -1], ["c", 1], ["t", Vector2i(3, 4)], ["s", Vector2i(3, 4)]]
	check(PN.moves_text(acts) == "R L U D T3,4 S3,4", "Schreibweise des Solvers: R L U D T3,4 S3,4")
	check(PN.parse("R L U D T3,4 S3,4") == acts and PN.parse("X") == null, "Text -> Aktionen")
	# gegen echte Lösungen des Solvers
	var sol: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://../tools/dev/solutions.json"))
	var ids: Array = sol.keys()
	ids.sort()
	var ok := 0
	var shown := 0
	for id: String in ids:
		var entry: Dictionary = sol[id]
		var text := ""
		var list: Array = []
		for a: Array in entry["actions"]:
			var b: Array = a.duplicate()
			if a[0] == "t" or a[0] == "s":
				b[1] = Vector2i(int(a[1][0]), int(a[1][1]))
			list.append(b)
		text = PN.moves_text(list)
		var d = PLD.load_from_file("res://levels/rooms/%s.txt" % id)
		var s: Variant = PN.replay(d, text)
		if s != null and s.won:
			ok += 1
		elif shown < 3:
			shown += 1
			print("    Raum ", id, ": ", text)
	check(ok == ids.size(), "Nachspielen der Solver-Lösungen über die Notiz-Schreibweise: %d von %d" % [ok, ids.size()])

	# Raum mit Leiter, Wurf und Saugen
	await load_room("leiter", "#######\n#H....#\n#H.#.E#\n#S.#..#\n#######", 3)
	var initial: String = scene.state.key()
	check(scene.move_log().is_empty(), "Raumanfang: keine Züge")
	scene.act_walk([["c", -1], ["c", -1]])
	await idle()
	await replays("Klettern")
	scene.act_walk([["m", 1], ["m", 1]])
	await idle()
	await replays("Laufen")
	var n: int = scene.move_log().size()
	check(n >= 3, "Mitschrift hat Einträge (%d)" % n)
	# Aktion, die abgelehnt wird (Wand): keine Eintrag
	scene.act_walk([["m", 1]])
	await idle()
	check(scene.move_log().size() >= n, "abgelehnter Zug zählt nicht doppelt")
	# Undo bis zum Anfang, Schritt für Schritt
	var steps := 0
	while not scene._undo.is_empty() and steps < 20:
		scene.undo()
		await process_frame
		steps += 1
		await replays("Undo %d" % steps)
	check(scene.state.key() == initial and scene.move_log().is_empty(), "Undo bis zum Raumanfang: Folge leer")

	# Wurf und Saugen
	await load_room("wurf", "########\n#......#\n#S....E#\n########", 3)
	initial = scene.state.key()
	scene.act_throw(Vector2i(3, 2))
	await idle()
	await replays("Wurf")
	scene.act_walk([["m", 1]])
	await idle()
	scene.act_suck(Vector2i(3, 2))
	await idle()
	await replays("Saugen")
	check(PN.snapshot(scene)["moves"].contains("T3,2") and PN.snapshot(scene)["moves"].contains("S3,2"),
		"Folge enthält T3,2 und S3,2: " + str(PN.snapshot(scene)["moves"]))

	# Neustart: Folge leer, Undo bringt sie zurück
	var before_restart: String = scene.state.key()
	var log_before: Array = scene.move_log()
	scene.restart_level()
	await process_frame
	check(scene.move_log().is_empty() and scene.state.key() == initial, "Neustart leert die Folge")
	await replays("nach Neustart")
	scene.undo()
	await process_frame
	check(scene.state.key() == before_restart and scene.move_log() == log_before, "Undo nach Neustart bringt die Folge zurück")
	await replays("Undo nach Neustart")

	# mitten in der Animation
	scene.restart_level()
	await process_frame
	scene.act_walk([["m", 1], ["m", 1], ["m", 1]])
	var mid_ok := true
	for i in 6:
		await process_frame
		var s: Variant = PN.replay(scene.data, str(PN.snapshot(scene)["moves"]))
		mid_ok = mid_ok and s != null and s.key() == scene.state.key()
	check(mid_ok, "mitten im Weg stimmt die Folge Bild für Bild")
	check(scene.is_busy(), "(der Weg lief noch)")
	await replays("mitten im Weg (nach 6 Bildern)")
	# Undo mitten im Weg: der ganze Tipp ist weg
	scene.undo()
	await process_frame
	check(scene.state.key() == initial and scene.move_log().is_empty(), "Undo mitten im Weg: Raumanfang, Folge leer")
	# Abgebrochener Weg: Neustart mitten im Weg
	scene.act_walk([["m", 1], ["m", 1], ["m", 1]])
	await process_frame
	await process_frame
	scene.restart_level()
	await process_frame
	check(scene.move_log().is_empty() and scene.state.key() == initial, "Neustart mitten im Weg: Folge leer")
	# Weg, der an einer Wand endet: nur, was ging
	scene.act_walk([["m", -1]])
	await idle()
	check(scene.move_log().is_empty(), "Zug gegen die Wand zählt nicht")
	scene.act_walk([["m", 1], ["m", 1], ["m", 1], ["m", 1], ["m", 1], ["m", 1], ["m", 1], ["m", 1]])
	await idle()
	await replays("Weg bis zur Wand/zum Ausgang")

	# Tod: Folge leer, Undo stellt die Folge vor dem Tod her
	await load_room("dornen", "#######\n#S.^.E#\n#######", 1)
	initial = scene.state.key()
	scene.act_walk([["m", 1]])
	await idle()
	var pre_death: String = scene.state.key()
	var pre_log: Array = scene.move_log()
	scene.act_walk([["m", 1]])
	for i in 4:
		await process_frame
	var died_mid: bool = scene.state.dead
	if died_mid:
		await replays("Tod mitten in der Animation")
	await idle()
	for i in 90:
		await process_frame
	check(scene.state.key() == initial and scene.move_log().is_empty() and not scene.state.dead,
		"Tod: Raum neu, Folge leer (tot mitten drin: %s)" % died_mid)
	scene.undo()
	await process_frame
	check(scene.state.key() == pre_death and scene.move_log() == pre_log, "Undo nach dem Tod: Zustand und Folge vor dem Zug")
	await replays("Undo nach Tod")

# ---------------------------------------------------------------- 4. Datei

func _notes_file() -> void:
	print("-- Notizdatei")
	rm(PN.path)
	await load_room("note", "######\n#S..E#\n######", 2)
	scene.act_walk([["m", 1]])
	await idle()
	var snap: Dictionary = PN.snapshot(scene)
	var e1 = PN.format_entry(snap, "Pfütze unklar", true)
	print(e1)
	check(e1.contains("=== ") and e1.contains("Raum:       note") and e1.contains("1 Zug seit Raumbeginn")
		and e1.contains("Zugfolge:   R") and e1.contains("Tinte:      0 von 2 benutzt")
		and e1.contains("Zelle 2,1, lebend") and e1.contains("Test-Modus: ja")
		and e1.contains("Build:      0.1.0 (debug)") and e1.contains("Text:       Pfütze unklar"),
		"Eintrag enthält Raum, Zeit, Zug-Stand, Tinte, Zelle, Test-Modus, Build, Text")
	var e2 = PN.format_entry(snap, "", false)
	check(e2.contains("Test-Modus: nein") and e2.contains("(ohne Text)"), "leerer Text und Test-Modus nein")
	check(PN.append_entry(e1) == "", "Eintrag 1 geschrieben")
	check(PN.append_entry(e2) == "", "Eintrag 2 angehängt")
	var all = PN.read_all()
	check(all.begins_with("=== ") and all.contains("Pfütze unklar") and PN.entry_count() == 2,
		"Datei hängt an, überschreibt nie (2 Einträge)")
	var raw = FileAccess.get_file_as_bytes(PN.path)
	check(raw.get_string_from_utf8() == all and all.contains("ü"), "UTF-8, lesbar")
	# anderer Pfad (nicht schreibbar)
	var keep: String = PN.path
	PN.path = "user://gibt_es_nicht/x.txt"
	check(PN.append_entry(e1) != "", "Schreibfehler wird gemeldet")
	PN.path = keep
	# Tote und geschaffte Räume
	var dead := snap.duplicate()
	dead["dead"] = true
	check(PN.format_entry(dead, "x", false).contains("tot"), "tot im Eintrag")
	# Zu langer Text und Zeilenumbruch
	var long = PN.format_entry(snap, "a\nb".repeat(400), false)
	check(long.split("\n").size() == PN.format_entry(snap, "", false).split("\n").size(), "Text bleibt eine Zeile")
	# Teilen auf dem PC: ohne Fenster kein Dateimanager -> Zwischenablage oder Ordner, nie ein Absturz
	var r = PN.share()
	check(bool(r["ok"]) and ["folder", "clipboard"].has(str(r["how"])), "Teilen am PC: %s" % r["how"])

# ---------------------------------------------------------------- 5. Notizfeld

func _panel() -> void:
	print("-- Notizfeld")
	rm(PN.path)
	await load_room("feld", "######\n#S..E#\n######", 2)
	scene.act_walk([["m", 1]])
	await idle()
	scene.hud.open_pause()
	await process_frame
	var nb: Button = scene.hud.pause_overlay.find_child("NoteButton", true, false)
	check(nb != null and nb.text == "Notiz", "Debug: Notiz-Knopf im Pausenmenü")
	nb.pressed.emit()
	await process_frame
	await process_frame
	check(scene.hud.note_open(), "Notizfeld öffnet")
	var panel: Node = scene.hud.note_panel
	var key_before: String = scene.state.key()

	# nimmt Eingaben an: Tipp auf das Spielfeld geht nicht ans Spiel
	var cell: Vector2i = scene.state.player + Vector2i(1, 0)
	var at: Vector2 = scene.cell_screen(cell)
	await touch(at, true)
	await touch(at, false)
	await idle()
	for k in [KEY_LEFT, KEY_R, KEY_Z]:
		var e := InputEventKey.new()
		e.keycode = k
		e.pressed = true
		Input.parse_input_event(e)
		await process_frame
	check(scene.state.key() == key_before and scene.move_log().size() == 1 and scene.input.gesture.finger == -1,
		"offenes Notizfeld lässt keine Eingabe ans Spiel")

	# Layout ohne und mit Tastatur, mit und ohne Rand
	for sim: Array in [[0.0, 0.0, 360.0], [59.0, 34.0, 393.0]]:
		SA.simulate(sim[0], sim[1], sim[2])
		for kb: float in [0.0, 520.0, 700.0]:
			PP.keyboard_sim = kb
			await process_frame
			await process_frame
			var view := Vector2(root.get_visible_rect().size)
			var usable = panel.usable_area()
			var r = panel.card_rect()
			var safe: Rect2 = SA.rect(view)
			check(safe.grow(0.6).encloses(r), "Karte im sicheren Bereich (Rand %s, Tastatur %.0f): %s in %s" % [sim[0], kb, r, safe])
			check(r.end.y <= view.y - kb + 0.6, "Karte nicht unter der Tastatur (Ende %.0f, Tastatur ab %.0f)" % [r.end.y, view.y - kb])
			check(usable.encloses(r), "Karte im nutzbaren Bereich")
			for b: Button in [panel.save_btn, panel.share_btn, panel.cancel_btn]:
				var br: Rect2 = b.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, b.size)
				check(r.grow(0.6).encloses(br) and br.end.y <= view.y - kb + 0.6, "Knopf %s sichtbar" % b.text)
			var fr: Rect2 = panel.edit.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, panel.edit.size)
			check(r.grow(0.6).encloses(fr) and fr.end.y <= view.y - kb + 0.6 and fr.size.x > 300, "Textfeld sichtbar (%s)" % fr)
	SA.stop_simulation()
	PP.keyboard_sim = -1.0
	await process_frame

	# Speichern mit Text
	panel.edit.text = "Echo klebt am Rand"
	panel.edit.text_changed.emit(panel.edit.text)
	check(panel.save(), "Speichern klappt")
	check(PN.entry_count() == 1 and PN.read_all().contains("Echo klebt am Rand")
		and PN.read_all().contains("w01_01") == false, "Eintrag steht in der Datei")
	check(panel.edit.text == "" and panel.status.visible and panel.status.text.begins_with("Gespeichert"), "Meldung und leeres Feld")
	# ohne Text
	check(panel.save() and PN.entry_count() == 2 and PN.read_all().contains("(ohne Text)"), "leerer Text ist erlaubt")
	# Teilen speichert nur nicht Gespeichertes
	panel.edit.text = "noch offen"
	panel.edit.text_changed.emit(panel.edit.text)
	panel.share()
	check(PN.entry_count() == 3 and panel.status.text.length() > 0, "Teilen speichert den offenen Text, Meldung: " + panel.status.text)
	panel.share()
	check(PN.entry_count() == 3, "Teilen allein schreibt nichts doppelt")
	# Schreibfehler: sichtbare Meldung, Text bleibt
	var keep: String = PN.path
	PN.path = "user://gibt_es_nicht/x.txt"
	panel.edit.text = "geht nicht verloren"
	panel.edit.text_changed.emit(panel.edit.text)
	check(not panel.save() and panel.edit.text == "geht nicht verloren" and panel.status.visible
		and panel.status.text.begins_with("Nicht gespeichert"), "Schreibfehler: Meldung sichtbar, Text bleibt: " + panel.status.text)
	PN.path = keep
	# Abbrechen schließt, das Spiel steht wie vorher
	panel.cancel_btn.pressed.emit()
	await process_frame
	check(not scene.hud.note_open() and scene.hud.pause_open(), "Schließen: Notizfeld weg, Pausenmenü bleibt")
	check(scene.state.key() == key_before, "Zustand unverändert")
	var entry_text = PN.read_all()
	check(entry_text.contains("Zugfolge:   R\n"), "Zugfolge im Eintrag: R")
