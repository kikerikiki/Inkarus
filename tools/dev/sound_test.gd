extends SceneTree

## Ton-Auftrag (Dez. 2026): Musik und Welt-Klänge.
##   - je Welt die richtige Musikdatei, als Schleife importiert
##   - Weltwechsel blendet 0,8 s über, dieselbe Welt startet nicht neu
##   - Raumwechsel und ein neues Level derselben Welt: kein Neustart
##   - Welt-Ordner vor dem allgemeinen Ordner (SoundBank.stream_for)
##   - Menüs leiser (-6 dB), Bildfolgen leiser, neuer Spielstand: Welt 1
##   - Mischung: Musik bei Vorgabe 8 dB unter den Effekten, Ducken bei
##     level_clear/world_done, Pause im Hintergrund, Regler "Musik"
##   - die 13 neuen Slots haben eine Datei, Vorrang, einmal je Aktion, leiser,
##     Tonhöhe der Schritte; Mechanik-Töne in echten Räumen
##   godot --headless --path game --script res://../tools/dev/sound_test.gd

const NEW_SLOTS := ["plate", "door", "press", "frog", "frog_bonk", "scissors", "fold",
	"ship", "paper_rip", "brush", "koi", "bamboo", "dissolve"]
const WORLD_SLOTS := ["room_clear", "level_clear", "star", "world_done"]
const DIR := "res://../build/sound_rooms/"

var failures := 0
var bank: Node
var music: Node
var gs: Node
var scene: Node

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func frames(n: int) -> void:
	for i in n:
		await process_frame

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.index = 0
	Input.parse_input_event(e)
	await process_frame

func tap(cell: Vector2i) -> void:
	var at: Vector2 = scene.cell_screen(cell)
	await touch(at, true)
	await touch(at, false)

func idle() -> void:
	for i in 600:
		await process_frame
		if not scene._busy:
			await frames(3)
			return
	check(false, "Aktion endet")

func load_room(name: String, text: String, ink: int) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := DIR + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 0\n# ink: %d\n%s\n" % [name, ink, text])
	f.close()
	await load_level(path)

func load_level(path: String) -> void:
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await frames(2)
	scene = current_scene

func slots_played() -> Array:
	var out: Array = []
	for p: Dictionary in bank.played:
		out.append(p["slot"])
	return out

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	bank = root.get_node("SoundBank")
	music = root.get_node("Music")
	gs.save_path = "res://../build/sound-progress.save"
	create_timer(240).timeout.connect(func() -> void: quit(1))
	gs.wipe()
	gs.settings = gs.DEFAULT_SETTINGS.duplicate()
	root.size = Vector2i(360, 800)
	await process_frame

	await _files()
	await _music_world()
	await _menus()
	await _mix()
	await _bank_rules()
	await _rooms()

	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- Dateien

func _files() -> void:
	print("Dateien")
	for w in range(1, 5):
		var path: String = music.stream_path(w)
		check(path == "res://audio/musik/musik_w%d.ogg" % w, "Welt %d: Musik %s" % [w, path])
		var s: AudioStream = load(path) if path != "" else null
		check(s is AudioStreamOggVorbis and (s as AudioStreamOggVorbis).loop,
			"Welt %d: als Schleife importiert (loop = true)" % w)
	for w in range(1, 5):
		for slot: String in WORLD_SLOTS:
			check(bank.path_for(slot, w) == "res://audio/sfx/w%d/%s.ogg" % [w, slot],
				"Welt %d: %s aus dem Welt-Ordner" % [w, slot])
		check(bank.path_for("step", w) == "res://audio/sfx/step.ogg",
			"Welt %d: step aus dem allgemeinen Ordner" % w)
	check(bank.path_for("star", 0) == "", "ohne Welt: kein allgemeiner star, also stumm")
	for slot: String in NEW_SLOTS:
		check(bank.SLOTS.has(slot) and bank.path_for(slot, 1) == "res://audio/sfx/%s.ogg" % slot,
			"neuer Slot %s hat seine Datei" % slot)
		check(bank.tier_of(slot) == 1, "neuer Slot %s: Stufe Mechanik" % slot)
	check(AudioServer.get_bus_index("Musik") >= 0 and AudioServer.get_bus_index("Effekte") >= 0,
		"Busse Musik und Effekte aus default_bus_layout.tres")
	check(String(music.players()[0].bus) == "Musik", "Musikspieler auf Bus Musik")

# ---------------------------------------------------------------- Musik je Welt

func _music_world() -> void:
	print("Musik je Welt")
	music.play_world(1)
	await wait(1.0)
	var p1: AudioStreamPlayer = music.active_player()
	check(p1 != null and p1.playing and p1.stream.resource_path == music.stream_path(1),
		"Welt 1 läuft")
	var starts: int = music.starts
	music.play_world(1)
	await wait(0.2)
	check(music.starts == starts and music.active_player() == p1 and p1.playing,
		"dieselbe Welt noch einmal: kein Neustart")
	# Weltwechsel
	music.play_world(2)
	check(music.CROSSFADE == 0.8, "Überblendzeit 0,8 s")
	await wait(0.4)
	var p2: AudioStreamPlayer = music.active_player()
	check(p2 != p1 and p2.playing and p1.playing, "mitten im Überblenden klingen beide")
	check(p1.volume_db < -1.0 and p1.volume_db > -40.0 and p2.volume_db < -1.0 and p2.volume_db > -40.0,
		"mitten im Überblenden: beide zwischen leise und laut (%.1f / %.1f dB)" % [p1.volume_db, p2.volume_db])
	await wait(0.6)
	check(not p1.playing and p2.playing and absf(p2.volume_db) < 0.2,
		"nach 0,8 s: Welt 1 aus, Welt 2 voll (%.1f dB)" % p2.volume_db)
	check(p2.stream.resource_path == music.stream_path(2) and music.starts == starts + 1,
		"Welt 2 ist die Datei von Welt 2, ein Start")

	# Echtes Level: Musik der Welt, Raumwechsel ohne Neustart
	var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var man: GDScript = load("res://scripts/puzzle/level_manifest.gd")
	var ids: PackedStringArray = cat.ids_for_world(1)
	var multi := ""
	for id in ids:
		var m: Object = man.load_from_file(cat.path_for(id))
		if m.room_paths.size() >= 2:
			multi = id
			break
	await load_level(cat.path_for(multi))
	await wait(0.9)
	check(music.world == 1 and bank.world == 1, "Level %s: Musik und Welt-Klänge von Welt 1" % multi)
	var player: AudioStreamPlayer = music.active_player()
	starts = music.starts
	var pos_before := player.get_playback_position()
	scene.apply_camera(1)
	scene._enter_room(1)
	scene._place_player()
	await wait(0.3)
	check(music.starts == starts and music.active_player() == player and player.playing,
		"Raumwechsel: kein Neustart der Musik")
	var pos_after := player.get_playback_position()
	check(pos_after >= pos_before, "Raumwechsel: Wiedergabe läuft weiter (%.2f -> %.2f s)" % [pos_before, pos_after])
	await load_level(cat.path_for(ids[0]))
	await frames(5)
	check(music.starts == starts and music.active_player() == player,
		"anderes Level derselben Welt: kein Neustart")
	var w3: PackedStringArray = cat.ids_for_world(3)
	if not w3.is_empty():
		await load_level(cat.path_for(w3[0]))
		await frames(3)
		check(music.world == 3 and music.starts == starts + 1 and bank.world == 3,
			"Level aus Welt 3: Welt 3 startet, Welt-Klänge aus w3")
		await wait(0.9)

# ---------------------------------------------------------------- Menüs

func _menus() -> void:
	print("Menüs, Bildfolgen")
	change_scene_to_file("res://scenes/ui/title_screen.tscn")
	await frames(3)
	check(music.world == 3 and music.target_db(music._active) == -6.0,
		"Titel: zuletzt gespielte Welt (3), -6 dB")
	change_scene_to_file("res://scenes/ui/settings_menu.tscn")
	await frames(3)
	check(music.world == 3 and music.is_quiet(), "Einstellungen: Welt 3, leiser")
	var slider: HSlider = current_scene.find_child("Music", true, false)
	check(slider != null and is_equal_approx(slider.value, 0.6), "Regler Musik da, Vorgabe 0,6")
	if slider != null:
		var bus := AudioServer.get_bus_index("Musik")
		slider.value = 0.3
		check(is_equal_approx(AudioServer.get_bus_volume_db(bus), linear_to_db(0.3) + music.MIX_DB),
			"Regler Musik zieht live am Bus (Probeton = laufende Musik)")
		slider.drag_ended.emit(true)
		check(is_equal_approx(float(gs.setting("music_volume")), 0.3), "gespeichert als settings.music_volume")
		gs.set_setting("music_volume", 0.6)
	check(current_scene.find_child("Volume", true, false) != null, "Regler Effekte bleibt")
	# Weltkarte: Levelkarte voll, Weltübersicht leiser
	gs.set_map_pos(1, "w01_01")
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await frames(3)
	check(music.world == 1 and not music.is_quiet(), "Levelkarte Welt 1: Welt 1, volle Lautstärke")
	current_scene._show_overview(false)
	await frames(2)
	check(music.world == 1 and music.is_quiet(), "Weltkarte: Welt 1, leiser")
	current_scene._show_world(1)
	await frames(2)
	var seq: Node = load("res://scripts/ui/story_sequence.gd").play(current_scene, "intro")
	await frames(2)
	check(music.world == 1 and music.is_quiet(), "Bildfolge über der Karte: Welt 1, leiser")
	seq.queue_free()
	await frames(2)
	check(not music.is_quiet(), "nach der Bildfolge wieder voll")
	current_scene._show_credits()
	await frames(2)
	check(music.is_quiet(), "Abspann: leiser")
	# Neuer Spielstand
	music.last_world = 0
	gs.wipe()
	check(music.menu_world() == 1, "neuer Spielstand: Menümusik Welt 1")
	await wait(1.0)

# ---------------------------------------------------------------- Mischung

func _mix() -> void:
	print("Mischung")
	gs.settings = gs.DEFAULT_SETTINGS.duplicate()
	music.apply_volume()
	var bus := AudioServer.get_bus_index("Musik")
	var music_db := AudioServer.get_bus_volume_db(bus)
	var fx_db := linear_to_db(float(gs.setting("volume")))
	check(absf((fx_db - music_db) - 8.0) < 0.15,
		"Vorgabe: Musik %.2f dB unter den Effekten (Ziel 8)" % (fx_db - music_db))
	bank.set_world(1)
	bank.play("level_clear")
	await wait(0.15)
	check(music.duck_db() <= -5.9, "level_clear: Musik duckt um 6 dB (%.1f)" % music.duck_db())
	var len: float = bank.stream_for("level_clear").get_length()
	await wait(len)
	check(music.duck_db() < -0.5, "duckt für die Länge des Klangs (%.2f s)" % len)
	await wait(0.5)
	check(absf(music.duck_db()) < 0.01, "danach wieder 0 dB")
	music.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(music.is_paused() and music.active_player().stream_paused, "App im Hintergrund: Musik pausiert")
	music.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(not music.is_paused() and not music.active_player().stream_paused, "zurück: läuft weiter")
	gs.set_setting("music_volume", 0.0)
	check(AudioServer.is_bus_mute(bus), "Musik 0: Bus stumm")
	gs.set_setting("music_volume", 0.6)
	check(not AudioServer.is_bus_mute(bus), "Musik 0,6: Bus klingt")

# ---------------------------------------------------------------- Regeln der Bank

func _bank_rules() -> void:
	print("Vorrang, einmal je Aktion, Tonhöhe")
	bank.log_enabled = true
	bank.set_world(3)
	bank.stop_all()
	bank.played.clear()
	bank.begin_action()
	for s in ["step", "plate", "echo_land", "door"]:
		bank.cue(s)
	bank.flush()
	check(slots_played() == ["echo_land"], "selbes Bild: echo_land vor Mechanik und Schritt (%s)" % [slots_played()])
	bank.played.clear()
	bank.cue("plate")
	bank.cue("door")
	bank.cue("plate")
	bank.flush()
	check(slots_played() == ["plate", "door"], "Mechaniken im selben Bild klingen zusammen, gleiche einmal")
	bank.played.clear()
	bank.cue("echo_lost")
	bank.cue("death")
	bank.cue("step")
	bank.flush()
	bank.cue("plate")
	bank.cue("echo_land")
	bank.flush()
	check(slots_played() == ["death"], "death vor allem, danach schweigt die Aktion (%s)" % [slots_played()])
	bank.played.clear()
	bank.cue("throw")
	check(slots_played() == ["throw"], "Ton ohne Stufe spielt sofort")
	bank.played.clear()
	bank.begin_action()
	bank.cue("echo_lost")
	bank.cue("echo_land")
	bank.flush()
	check(slots_played() == ["echo_lost"], "echo_lost vor echo_land")
	bank.played.clear()
	bank.begin_action()
	for i in 3:
		bank.cue("scissors")
		bank.cue("bamboo")
		bank.flush()
	var fx_db := linear_to_db(float(gs.setting("volume")))
	check(slots_played() == ["scissors", "bamboo"], "Schere und Bambus höchstens einmal je Aktion")
	var quiet_ok := true
	for p: Dictionary in bank.played:
		quiet_ok = quiet_ok and absf(float(p["db"]) - (fx_db - 6.0)) < 0.01
	check(quiet_ok, "Schere und Bambus 6 dB leiser als die Datei")
	bank.played.clear()
	bank.begin_action()
	bank.cue("scissors")
	bank.flush()
	check(slots_played() == ["scissors"], "nächste Aktion: die Schere klingt wieder")
	bank.played.clear()
	var pitches: Array = []
	for i in 30:
		bank.stop_all()
		bank.begin_action()
		bank.cue("step" if i % 2 == 0 else "step_up")
		bank.flush()
	for p: Dictionary in bank.played:
		pitches.append(float(p["pitch"]))
	var lo: float = pitches.min()
	var hi: float = pitches.max()
	check(lo >= 0.94 and hi <= 1.06 and hi - lo > 0.02,
		"Schritte: Tonhöhe zufällig in ±6 %% (%.3f bis %.3f)" % [lo, hi])
	# Stimmen: 6, eine höhere wird nie von einer niedrigeren verdrängt
	bank.stop_all()
	bank.played.clear()
	bank.begin_action()
	for i in 6:
		bank.play("echo_lost")
	bank.play("step")
	check(bank.played.size() == 6, "alle Stimmen mit echo_lost belegt: ein Schritt verdrängt keine")
	bank.play("death")
	check(bank.played.size() == 7, "death verdrängt die älteste niedrigere Stimme")
	bank.stop_all()
	bank.played.clear()

# ---------------------------------------------------------------- Räume

func _rooms() -> void:
	print("Mechanik-Töne in Räumen")
	var level_cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	await load_room("platte_tuer", "########\n#S.PD.E#\n########", 0)
	bank.played.clear()
	await tap(Vector2i(3, 1))
	await idle()
	var got := slots_played()
	check(got.has("plate") and got.has("door") and got.has("step"),
		"auf die Platte: step, plate, door (%s)" % [got])
	bank.played.clear()
	scene.undo()
	await frames(3)
	check(not slots_played().has("plate") and not slots_played().has("door"),
		"Undo: Platte und Tür springen ohne Mechanik-Ton (%s)" % [slots_played()])

	await load_room("presse", "#########\n####z####\n#S.....E#\n#########", 0)
	bank.played.clear()
	await tap(Vector2i(2, 2))
	await idle()
	check(slots_played().has("press"), "Presse schlägt bei ungeradem Takt: press (%s)" % [slots_played()])

	level_cls.theme_override_world = 3
	await load_room("scheren", "#########\n###L#L###\n#S.....E#\n#########", 0)
	check(bank.world == 3, "Testraum in Welt 3: Welt-Klänge aus w3")
	bank.played.clear()
	await tap(Vector2i(2, 2))
	await idle()
	await frames(5)
	var n := 0
	for s in slots_played():
		if s == "scissors":
			n += 1
	check(n == 1, "zwei Scheren schnappen: ein Ton (%d)" % n)
	level_cls.theme_override_world = 0
	bank.log_enabled = false
	bank.stop_all()
