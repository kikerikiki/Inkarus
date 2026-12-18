extends SceneTree
## Lauf T6, Strang Szenen: stumme Szenen (B7), Stille (B8), Geschichte (B6),
## Erklärkarten und Tintenfresser (B9).
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"   (immer davor)
##   godot --headless --path game --script res://../tools/dev/szenen_view_test.gd
## Geprüft:
##   - die 16 Szenendateien: lesbar, eindeutig, je höchstens 3 s (auch mit
##     „Bewegung reduzieren“), Raum gibt es, Auslöser und Schritte bekannt
##   - jede Szene im echten Level: startet beim Auslöser, sperrt die Eingabe,
##     endet von selbst, ändert den Zustand nicht (Schlüssel, Undo-Stapel),
##     kommt je Spielstand nur einmal (Schlüssel `scenes`, ohne Versionssprung)
##   - Tipp überspringt sofort; Ereignis-Szenen nur nach ihrem Ereignis, nicht
##     nach einem Tod
##   - Stille an den fünf Stellen, Musik kommt zurück
##   - Geschichte: 30 Fetzen (Kikis Texte), Bildfolgen als Video mit Bildzahl
##     aus story.json
##   - Erklärkarten: ein Satz, höchstens 12 Wörter; Tintenfresser dunkel
## Exit-Code 0 = alles grün.

const SAVE := "res://../build/t6/szenen_test.save"
const SOLUTIONS := "res://../tools/dev/solutions.json"
const EATER_ROOM := "res://../build/t6/eater_room.txt"
const COUNT := 16

var failures := 0
var scene: Node
var cls: GDScript
var gs: Node
var SS: GDScript
var solutions: Dictionary = {}

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func wait(t: float) -> void:
	await create_timer(t).timeout

func running() -> bool:
	return SS.current != null and is_instance_valid(SS.current) and SS.current.is_running()

## Bis keine Aktion und keine Szene mehr läuft.
func settle(limit := 8.0) -> void:
	var t0 := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - t0) / 1000.0 < limit:
		await process_frame
		if scene == null or not is_instance_valid(scene):
			return
		if not scene._busy and not running() and not scene._transitioning:
			break
	await wait(0.15)

func open_level(level_id: String, room_index: int, reduced := false) -> void:
	gs.settings["reduce_motion"] = reduced
	cls.theme_override_world = 0
	gs.clear_run(level_id)
	if room_index > 0:
		gs.save_run(level_id, room_index, true, false)
	cls.next_level_path = load("res://scripts/puzzle/level_catalog.gd").path_for(level_id)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene

func play_action(a: Array) -> void:
	match str(a[0]):
		"m":
			scene.act_step(int(a[1]))
		"c":
			scene.act_walk([["c", int(a[1])]])
		"t":
			scene.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
		"s":
			scene.act_suck(Vector2i(int(a[1][0]), int(a[1][1])))

func tap_screen() -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = Vector2(root.size) * 0.5
	Input.parse_input_event(e)
	await process_frame
	var u := e.duplicate()
	u.pressed = false
	Input.parse_input_event(u)
	await process_frame

func level_of(room_id: String) -> String:
	return room_id.substr(0, 6)

func index_of(room_id: String) -> int:
	return int(room_id.substr(7, 2)) - 1

func _run() -> void:
	await process_frame
	create_timer(400).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	gs = root.get_node("GameState")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/t6"))
	gs.save_path = SAVE
	gs.wipe()
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	SS = load("res://scripts/puzzle/silent_scene.gd")
	SS.enabled = true
	root.size = Vector2i(540, 960)
	solutions = JSON.parse_string(FileAccess.get_file_as_string(SOLUTIONS))

	await _files()
	await _enter_scenes()
	await _event_scenes()
	await _skip_and_once()
	await _reduced()
	await _silence()
	await _story()
	_cards()
	await _eater()
	print("== %d Fehler ==" % failures)
	SS.enabled = false
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- Dateien

func _files() -> void:
	print("== Szenendateien ==")
	var defs: Array = SS.defs()
	check(defs.size() == COUNT, "%d Szenen in res://data/szenen (%d)" % [COUNT, defs.size()])
	var ids := {}
	var arts := ["schaut", "bewegt", "objekt", "pause"]
	for d: Dictionary in defs:
		var id := str(d.get("id", ""))
		check(not ids.has(id) and id != "", "Kennung %s eindeutig" % id)
		ids[id] = true
		var dur: float = SS.duration(d)
		var dur_r: float = SS.duration(d, true)
		check(dur > 0.5 and dur <= SS.MAX_SECONDS and dur_r <= dur,
			"%s: %.2f s (reduziert %.2f s), höchstens 3 s" % [id, dur, dur_r])
		var t := str(d.get("ausloeser", ""))
		check(t == "betreten" or t.begins_with("ereignis:"), "%s: Auslöser %s" % [id, t])
		var ok := true
		for st: Dictionary in d.get("schritte", []):
			ok = ok and arts.has(str(st.get("art", ""))) and st.has("dauer")
		check(ok, "%s: nur Schritte schaut/bewegt/objekt/pause, jeder mit Dauer" % id)
		var rid: String = SS.room_of(d)
		if str(d.get("raum", "")).ends_with("*"):
			check(rid == "", "%s: Raum mit `%s` gibt es heute nicht, die Szene wartet" % [id, d.get("zeichen", "")])
		else:
			check(FileAccess.file_exists("res://levels/rooms/%s.txt" % rid), "%s: Raum %s gibt es" % [id, rid])

# ---------------------------------------------------------------- Betreten

func _enter_scenes() -> void:
	print("== Szenen beim Betreten ==")
	for d: Dictionary in SS.defs():
		if str(d["ausloeser"]) != "betreten" or SS.room_of(d) == "":
			continue
		var id := str(d["id"])
		var rid: String = SS.room_of(d)
		gs.scenes = {}
		SS.started.clear()
		await open_level(level_of(rid), index_of(rid))
		var key: String = scene.state.key()
		check(scene.data.id == rid and running() and SS.started.has(id), "%s startet in %s" % [id, rid])
		check(gs.scene_seen(id), "%s ist im Spielstand gemerkt" % id)
		# gesperrt: ein Schritt per Taste überspringt, ein Zug kommt nicht durch
		var t0 := Time.get_ticks_msec()
		await settle(4.0)
		var took := (Time.get_ticks_msec() - t0) / 1000.0
		check(not running() and took <= SS.MAX_SECONDS + 0.6, "%s endet von selbst (%.2f s)" % [id, took])
		check(scene.state.key() == key and scene._undo.is_empty(), "%s ändert den Zustand nicht" % id)
		check(is_zero_approx(scene.player_sprite.rotation) and scene._slip == Vector2.ZERO,
			"%s: Inky steht danach wieder an seinem Platz" % id)

# ---------------------------------------------------------------- Ereignisse

func _event_scenes() -> void:
	print("== Szenen nach einem Ereignis ==")
	for d: Dictionary in SS.defs():
		if not str(d["ausloeser"]).begins_with("ereignis:"):
			continue
		var id := str(d["id"])
		var rid: String = SS.room_of(d)
		gs.scenes = {}
		SS.started.clear()
		await open_level(level_of(rid), index_of(rid))
		await settle()
		check(not SS.started.has(id), "%s kommt nicht beim Betreten" % id)
		var actions: Array = (solutions.get(rid, {}) as Dictionary).get("actions", [])
		var keys_ok := true
		var seen_at := -1
		var face_ok := false
		for i in actions.size():
			var before: String = scene.state.key()
			play_action(actions[i])
			# Der Zustand der Aktion steht sofort fest; die Szene darf ihn nicht ändern.
			var after_rules: String = scene.state.key()
			await settle(14.0 if id == "w4_dunkel" else 6.0)   # N12 C7: davor läuft die lange Szene mit der goldenen Träne
			if SS.started.has(id) and seen_at < 0:
				seen_at = i
				face_ok = scene.facing() == signi(scene.data.exit_cell.x - scene.state.player.x)
				keys_ok = scene.state.key() == after_rules or scene.level_done
			if before == after_rules:
				break
			if scene.level_done:
				break
		check(seen_at >= 0, "%s startet nach `%s` (Aktion %d)" % [id, str(d["ausloeser"]).trim_prefix("ereignis:"), seen_at + 1])
		check(keys_ok, "%s ändert den Zustand nicht" % id)
		if id == "w4_dunkel":
			check(scene.level_done, "w4_dunkel: danach geht es mit dem Level-Ende weiter")
		if id == "w2_risswand" and seen_at >= 0:
			var crack: Vector2i = Vector2i(4, 3)
			check(scene.facing() == signi(crack.x - scene.state.player.x) or crack.x == scene.state.player.x,
				"w2_risswand: Inky schaut zu den Trümmern")
		if id == "w2_brand" and seen_at >= 0:
			check(face_ok, "w2_brand: Inky dreht sich zum Ausgang")

# ---------------------------------------------------------------- Überspringen, nur einmal

func _skip_and_once() -> void:
	print("== Überspringen, einmal je Spielstand ==")
	gs.scenes = {}
	SS.started.clear()
	SS.skipped.clear()
	await open_level("w01_01", 0)
	await wait(0.3)
	var key: String = scene.state.key()
	check(running(), "w1_anfang läuft")
	await tap_screen()
	await process_frame
	check(not running() and SS.skipped.has("w1_anfang"), "Ein Tipp überspringt sofort")
	check(scene.state.key() == key and scene.state.player == scene.data.spawn, "Der Tipp ist kein Zug")
	check(is_zero_approx(scene.player_sprite.rotation), "Inky steht wieder gerade")
	# danach steuerbar
	scene.act_step(1)
	await settle()
	check(scene.state.player != scene.data.spawn, "Danach ist Inky steuerbar")
	SS.started.clear()
	await open_level("w01_01", 0)
	await wait(0.3)
	check(not running() and SS.started.is_empty(), "Beim zweiten Mal kommt die Szene nicht")
	# Spielstand: neuer Schlüssel, Version bleibt
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	check(int(raw.get("version", 0)) == gs.SAVE_VERSION and (raw.get("scenes", {}) as Dictionary).has("w1_anfang"),
		"Gespeichert unter `scenes`, Version bleibt %d" % gs.SAVE_VERSION)
	gs._load()
	check(gs.scene_seen("w1_anfang"), "Nach dem Laden bekannt")
	# ein Stand ohne den Schlüssel: keine gesehen
	var old := raw.duplicate(true)
	old.erase("scenes")
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	gs._load()
	check(gs.scenes.is_empty(), "Ein Stand ohne `scenes` hat noch keine gesehen")
	# Tod in der Aktion: keine Ereignis-Szene
	gs.scenes = {}
	SS.started.clear()
	await open_level("w03_12", 3)
	await settle()
	scene.state.dead = true
	SS.note_events(scene, [{"t": "frog_dive", "at": Vector2i(3, 6)}, {"t": "death"}])
	check(not SS.has_pending(scene), "Stirbt Inky in der Aktion, kommt keine Szene")
	scene.state.dead = false

# ---------------------------------------------------------------- Bewegung reduzieren

func _reduced() -> void:
	print("== Bewegung reduzieren ==")
	gs.scenes = {}
	SS.started.clear()
	await open_level("w03_05", 0, true)
	await wait(0.2)
	check(running(), "w3_frosch_auftauchen läuft auch reduziert")
	var biggest := 0.0
	for i in 60:
		await process_frame
		biggest = maxf(biggest, scene._slip.length())
	check(biggest < 3.0, "Reduziert: Inky hüpft nicht (größter Versatz %.1f px)" % biggest)
	await settle()
	gs.settings["reduce_motion"] = false

# ---------------------------------------------------------------- Stille

func _silence() -> void:
	print("== Stille ==")
	var music: Node = root.get_node("Music")
	gs.scenes = {"w1_leere_seite": true, "w2_brand": true, "w3_frosch_taucht_ab": true,
		"w3_leere_stelle": true, "w4_dunkel": true, "w5_leeres_blatt": true}
	await open_level("w01_12", 3)
	await settle()
	check(not music.is_silenced(), "Welt 1, Raum 4 des Abschlusses: Musik")
	await open_level("w01_12", 4)
	await settle()
	check(music.is_silenced(), "Welt 1, letzter Raum (leere Seite): still")
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(0.4)
	check(not music.is_silenced(), "Nach dem Verlassen kommt die Musik zurück")
	# Welt 2: erst nach dem Brand
	await open_level("w02_12", 4)
	await settle()
	check(not music.is_silenced(), "Welt 2, letzter Raum: vor dem Brand Musik")
	var acts: Array = solutions["w02_12_05"]["actions"]
	var burnt_at := -1
	for i in acts.size():
		play_action(acts[i])
		await settle()
		if music.is_silenced() and burnt_at < 0:
			burnt_at = i
		if scene.level_done:
			break
	check(burnt_at >= 0, "Welt 2: nach dem Brand still (Aktion %d)" % (burnt_at + 1))
	check(scene.level_done and not music.is_silenced(), "Welt 2: am Ausgang kommt die Musik zurück")
	# Welt 3: sobald der Frosch weg ist, bis zum Ende der Welt
	await open_level("w03_12", 3)
	await settle()
	check(not music.is_silenced(), "Welt 3, Raum 4: Musik, solange der Frosch da ist")
	acts = solutions["w03_12_04"]["actions"]
	var dive_at := -1
	for i in acts.size():
		play_action(acts[i])
		await settle()
		if music.is_silenced() and dive_at < 0:
			dive_at = i
		if scene.room_index > 3:
			break
	check(dive_at >= 0, "Welt 3: still, sobald der Frosch abgetaucht ist (Aktion %d)" % (dive_at + 1))
	await open_level("w03_12", 4)
	await settle()
	check(music.is_silenced(), "Welt 3, letzter Raum: still bis zum Ende der Welt")
	# Welt 4 und 5
	await open_level("w04_12", 4)
	await settle()
	check(music.is_silenced(), "Welt 4, letzter Raum (Dunkel): still")
	await open_level("w05_12", 4)
	await settle()
	check(music.is_silenced(), "Welt 5, letzter Raum: still vor dem ersten Strich")
	acts = solutions["w05_12_05"]["actions"]
	var back_at := -1
	for i in acts.size():
		play_action(acts[i])
		await settle()
		if not music.is_silenced() and back_at < 0:
			back_at = i
			check(not scene.state.strokes.is_empty(), "Welt 5: Die Musik kommt mit dem ersten Strich")
		if scene.level_done:
			break
	check(back_at >= 0, "Welt 5: nach dem ersten Strich Musik (Aktion %d)" % (back_at + 1))
	# Eine Funktion: 0,5 s aus
	check(is_equal_approx(music.SILENCE_FADE, 0.5), "Stille blendet in 0,5 s")
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(0.4)
	check(not music.is_silenced(), "Auf der Karte keine Stille")

# ---------------------------------------------------------------- Geschichte

func _story() -> void:
	print("== Geschichte ==")
	var story: GDScript = load("res://scripts/universally/story.gd")
	check(story.total_count() == 30, "30 Fetzen (%d)" % story.total_count())
	var ok := true
	for w in range(1, 6):
		for k in range(1, 7):
			var lvl: int = [1, 3, 5, 7, 9, 12][k - 1]
			var t: String = story.scrap_text("w%02d_%02d" % [w, lvl])
			ok = ok and t != "" and not t.begins_with("[Fetzen")
	check(ok, "Jeder Fetzen ist Kikis echter Text (kein Platzhalter mehr)")
	check(story.scrap_text("w01_02") == "" and story.scrap_text("w03_13") == "", "Level ohne Fetzen: keiner")
	var seq_cls: GDScript = load("res://scripts/ui/story_sequence.gd")
	var total := 0
	for name: String in story.SEQUENCES:
		total += story.frame_count(name)
	check(total == 20, "Sechs Bildfolgen, zusammen 20 Bilder (%d)" % total)
	var seq: Node = seq_cls.play(root, "finale")
	await wait(0.8)
	check(seq._frames.size() == 4 and not seq.is_placeholder(),
		"finale: 4 Bilder, Video/Standbild statt Platzhalter")
	var sl: Control = seq.current_slot()
	var r: Rect2 = sl.image_rect()
	check(absf(r.size.x / r.size.y - 900.0 / 1560.0) < 0.01, "Bild im Seitenverhältnis 900×1560")
	seq.queue_free()
	await wait(0.2)

# ---------------------------------------------------------------- Karten

func _cards() -> void:
	print("== Erklärkarten ==")
	var notes: GDScript = load("res://scripts/universally/notes.gd")
	var bad := PackedStringArray()
	var feel := ["traurig", "wut", "angst", "freude", "trauer", "leugnen", "verhandeln",
		"depression", "akzeptanz", "weh", "glücklich", "allein"]
	for id: String in notes.ids():
		var t: String = notes.text(id)
		var words := t.split(" ", false).size()
		var sentences := 0
		for part in t.replace("!", ".").replace("?", ".").split(".", false):
			if part.strip_edges() != "":
				sentences += 1
		var low := t.to_lower()
		var named := false
		for f: String in feel:
			named = named or (" " + low.replace(",", " ").replace(":", " ") + " ").contains(" " + f + " ")
		if words > 12 or sentences != 1 or named:
			bad.append(id)
	check(bad.is_empty(), "Jede Karte: ein Satz, höchstens 12 Wörter, kein Gefühl (%s)" % ", ".join(bad))

# ---------------------------------------------------------------- Tintenfresser

func _eater() -> void:
	print("== Tintenfresser ==")
	var f := FileAccess.open(EATER_ROOM, FileAccess.WRITE)
	f.store_string("# name: Fresser\n# par: 0\n# ink: 1\n#########\n#.......#\n#S..k..E#\n#########\n")
	f.close()
	gs.settings["reduce_motion"] = false
	cls.theme_override_world = 1
	cls.next_level_path = EATER_ROOM
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	await wait(0.3)
	var room: Node = scene.current_room()
	var node: Node2D = room._eater_nodes[0] if not room._eater_nodes.is_empty() else null
	var spr: Node = node.get_child(0) if node != null else null
	var mat: ShaderMaterial = spr.material if spr != null else null
	check(mat != null and mat.shader.resource_path.ends_with("eater_dark.gdshader"),
		"Der Tintenfresser trägt Farbe und Rand der Dunkelheit")
	check(mat != null and (mat.get_shader_parameter("dark") as Color).to_html(false) == "100e18",
		"Farbe #100e18")
	# Die Szene „frisst ein Echo“ läuft auf jedem Raum mit Fresser
	var key: String = scene.state.key()
	var at: Vector2 = node.position
	SS.start(scene, SS.by_id("w1_fresser"), [])
	await wait(0.8)
	var moved: bool = node.position.distance_to(at) > 4.0
	await settle()
	check(moved and node.position.distance_to(at) < 0.5, "w1_fresser: Der Fresser schnappt und steht danach wieder an seinem Platz")
	check(scene.state.key() == key, "w1_fresser ändert den Zustand nicht")
	cls.theme_override_world = 0
