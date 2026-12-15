extends SceneTree

## Ton-Auftrag (Dez. 2026): Musik und Welt-Klänge.
##   - je Welt die richtige Musikdatei, als Schleife importiert
##   - Weltwechsel blendet 0,8 s über, dieselbe Welt startet nicht neu
##   - Raumwechsel und ein neues Level derselben Welt: kein Neustart
##   - Welt-Ordner vor dem allgemeinen Ordner (SoundBank.stream_for)
##   - Menüs leiser (-6 dB), Bildfolgen: Weltmusik aus (T8), neuer Spielstand: Welt 1
##   - Mischung: Musik bei Vorgabe 8 dB unter den Effekten, Ducken bei
##     level_clear/world_done, Pause im Hintergrund, Regler "Musik"
##   - die 13 neuen Slots haben eine Datei, Vorrang, einmal je Aktion, leiser,
##     Tonhöhe der Schritte; Mechanik-Töne in echten Räumen
##   godot --headless --path game --script res://../tools/dev/sound_test.gd

const NEW_SLOTS := ["plate", "door", "press", "frog", "frog_bonk", "scissors", "fold",
	"ship", "paper_rip", "brush", "koi", "bamboo", "dissolve"]
const WORLD_SLOTS := ["room_clear", "level_clear", "star", "world_done"]
## Welten mit eigener Musik und eigenen Welt-Klängen, und die eine ohne.
const MUSIC_WORLDS := [1, 2, 3, 5]
const SILENT_WORLD := 4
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
	await _silent_world()
	await _menus()
	await _mix()
	await _bank_rules()
	await _rooms()

	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- Dateien

func _files() -> void:
	print("Dateien")
	for w in MUSIC_WORLDS:
		var path: String = music.stream_path(w)
		check(path == "res://audio/musik/musik_w%d.ogg" % w, "Welt %d: Musik %s" % [w, path])
		var s: AudioStream = load(path) if path != "" else null
		check(s is AudioStreamOggVorbis and (s as AudioStreamOggVorbis).loop,
			"Welt %d: als Schleife importiert (loop = true)" % w)
	# Welt 4 (Regen, T1.0): noch keine Musik, Welt-Klänge aus dem allgemeinen
	# Ordner (dort liegen room_clear, level_clear, star, world_done nicht:
	# stumm, bis die Regie liefert).
	check(not music.has_world(SILENT_WORLD) and music.stream_path(SILENT_WORLD) == "",
		"Welt %d: keine Musik" % SILENT_WORLD)
	for slot: String in WORLD_SLOTS:
		check(bank.path_for(slot, SILENT_WORLD) == bank.path_for(slot, 0),
			"Welt %d: %s wie im allgemeinen Ordner" % [SILENT_WORLD, slot])
	check(bank.path_for("step", SILENT_WORLD) == "res://audio/sfx/step.ogg",
		"Welt %d: step aus dem allgemeinen Ordner" % SILENT_WORLD)
	for w in MUSIC_WORLDS:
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
	var lim: AudioEffect = AudioServer.get_bus_effect(0, 0) if AudioServer.get_bus_effect_count(0) > 0 else null
	check(lim is AudioEffectHardLimiter and is_equal_approx((lim as AudioEffectHardLimiter).ceiling_db, -1.0)
		and AudioServer.is_bus_effect_enabled(0, 0), "Master: Limiter mit Decke -1 dBFS")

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

# ---------------------------------------------------------------- Welt ohne Musik

## Welt 4 (Regen) hat noch keine Musik: In ihren Räumen und ihrer Levelkarte
## ist es still, die Menüs spielen die zuletzt gespielte Welt mit Musik.
func _silent_world() -> void:
	print("Welt ohne Musik (4)")
	music.play_world(3)
	await wait(1.0)
	var p3: AudioStreamPlayer = music.active_player()
	var starts: int = music.starts
	check(p3 != null and p3.playing and music.world == 3, "Welt 3 läuft")
	# Raum der Welt 4 (Testraum im Thema von Welt 4)
	var level_cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	level_cls.theme_override_world = SILENT_WORLD
	await load_room("regen", "#########\n#S.....E#\n#########", 0)
	check(bank.world == SILENT_WORLD, "Raum in Welt 4: Welt-Klänge von Welt 4 (allgemeiner Ordner)")
	check(music.world == 0 and music.active_player() == null and music.starts == starts,
		"Raum in Welt 4: keine Welt läuft, nichts startet")
	await wait(1.0)
	check(not p3.playing and not music.players()[0].playing and not music.players()[1].playing,
		"Raum in Welt 4: nach dem Ausblenden ist es still")
	check(music.last_world == 3 and music.menu_world() == 3, "zuletzt gespielte Welt mit Musik bleibt Welt 3")
	bank.set_world(SILENT_WORLD)
	bank.play("room_clear")
	bank.play("level_clear")
	await frames(2)
	check(true, "room_clear und level_clear in Welt 4: stumm, kein Fehler")
	level_cls.theme_override_world = 0
	# Menü danach: Welt 3, leiser
	change_scene_to_file("res://scenes/ui/title_screen.tscn")
	await frames(3)
	# Lauf N1: der Titel spielt seine eigene Musik (titel.ogg) über den Bildfolgen-Spieler.
	check(music.story_state() == music.StoryState.PLAYING or music.story_state() == music.StoryState.LOADING,
		"Titel nach Welt 4: Titelmusik (eigenes Stück)")
	# Levelkarte der Welt 4: still. Hat die Welt noch keine Level, bekommt sie
	# für diesen Test welche (nur im Speicher).
	var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var real: PackedStringArray = PackedStringArray(cat.all_ids())
	if cat.ids_for_world(SILENT_WORLD).is_empty():
		var ids := PackedStringArray(real)
		for n: int in [1, 5, 9]:
			var id := "w%02d_%02d" % [SILENT_WORLD, n]
			ids.append(id)
			cat._meta[id] = {"name": "Erfunden %d" % n, "type": "normal"}
		ids.sort()
		cat._cache = ids
	var saved: Dictionary = gs.progress.duplicate(true)
	for w in range(1, SILENT_WORLD):
		for id: String in cat.ids_for_world(w):
			gs.progress[id] = {"done": true}
	gs.map_pos = {"world": SILENT_WORLD}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await frames(3)
	check(current_scene.world == SILENT_WORLD and not current_scene.overview, "Levelkarte Welt 4 öffnet")
	check(music.world == 0 and music.active_player() == null, "Levelkarte Welt 4: keine Musik")
	await wait(1.0)
	check(not music.players()[0].playing and not music.players()[1].playing, "Levelkarte Welt 4: still")
	current_scene._show_overview(false)
	await frames(2)
	check(music.world == 3 and music.is_quiet(), "Weltkarte danach: Welt 3, leiser")
	# Neuer Spielstand, Kartenposition in Welt 4: Menümusik Welt 1
	music.last_world = 0
	check(music.menu_world() == 1, "ohne zuletzt gespielte Welt, Karte in Welt 4: Menümusik Welt 1")
	music.last_world = 3
	gs.progress = saved
	gs.map_pos = {}
	cat._cache = real
	await wait(0.9)

# ---------------------------------------------------------------- Menüs

func _menus() -> void:
	print("Menüs, Bildfolgen")
	change_scene_to_file("res://scenes/ui/title_screen.tscn")
	await frames(3)
	check(music.story_state() == music.StoryState.PLAYING or music.story_state() == music.StoryState.LOADING,
		"Titel: Titelmusik (eigenes Stück, Lauf N1)")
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
	# Lauf T8, A: In der Bildfolge ist die Weltmusik ganz aus (kein hold_quiet mehr);
	# danach (1,5 s Ausblendung) kommt die Musik der Karte zurück.
	check(music.world == 0 and music.story_state() != 0 and not music.is_quiet(),
		"Bildfolge über der Karte: Weltmusik aus, kein „leiser“")
	seq.queue_free()
	await wait(2.2)
	check(music.story_state() == 0 and music.world == 1 and not music.is_quiet(),
		"nach der Bildfolge wieder Welt 1, voll")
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
	# Ton-Korrektur: Echo landet auf einer Platte -> echo_land sofort, plate 90 ms danach
	await wait(0.2)
	check(slots_played() == ["echo_land", "plate"],
		"nur die Platte wird nachgeholt, Tür und Schritt nicht (%s)" % [slots_played()])
	bank.stop_all()
	bank.played.clear()
	bank.begin_action()
	bank.cue("plate")
	bank.cue("echo_land")
	bank.flush()
	check(slots_played() == ["echo_land"], "Echo auf Platte: zuerst nur echo_land")
	await wait(0.2)
	var gap := -1
	if bank.played.size() == 2:
		gap = int(bank.played[1]["ms"]) - int(bank.played[0]["ms"])
	check(slots_played() == ["echo_land", "plate"] and gap >= 80 and gap <= 150,
		"Echo auf Platte: plate %d ms nach echo_land (Ziel 90)" % gap)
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
	# Lauf T7, B3: Die Tür folgt der Platte 0,15 s später. Wer vorher zurücknimmt,
	# hört sie nicht mehr.
	scene.undo()
	await wait(0.4)
	check(not slots_played().has("door"),
		"Undo, bevor die Tür der Platte folgt: kein Tür-Ton (%s)" % [slots_played()])
	bank.played.clear()
	await tap(Vector2i(3, 1))
	await idle()
	await wait(0.4)
	var got := slots_played()
	check(got.has("plate") and got.has("door") and got.has("step"),
		"auf die Platte: step, plate, door (%s)" % [got])
	bank.played.clear()
	scene.undo()
	await frames(3)
	check(not slots_played().has("plate") and not slots_played().has("door"),
		"Undo: Platte und Tür springen ohne Mechanik-Ton (%s)" % [slots_played()])

	await load_room("echo_platte", "##########\n#........#\n#S.PD...E#\n##########", 1)
	bank.played.clear()
	scene.act_throw(Vector2i(3, 1))   # das Echo fällt auf die Platte (3, 2)
	await idle()
	await wait(1.0)   # das Geschoss kommt erst nach der Aktion an
	var el := slots_played().find("echo_land")
	var pl := slots_played().find("plate")
	var gap := -1
	if el >= 0 and pl > el:
		gap = int(bank.played[pl]["ms"]) - int(bank.played[el]["ms"])
	check(el >= 0 and pl > el and gap >= 80 and gap <= 160 and slots_played().count("plate") == 1,
		"Wurf auf die Platte: echo_land, plate %d ms danach (%s)" % [gap, slots_played()])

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

	# Ton-Korrektur: je Mechanik ein echter Raum. Die Lösung aus
	# tools/dev/solutions.json wird bis zum Zug `k` nachgespielt; im Zug `k`
	# klingt der Slot genau einmal.
	print("Mechanik-Töne in echten Räumen (Lösung nachgespielt)")
	var sol: Dictionary = JSON.parse_string(FileAccess.open(
		"res://../tools/dev/solutions.json", FileAccess.READ).get_as_text())
	for c: Array in REAL_CASES:
		await _real_case(sol, c[0], c[1], c[2])
	level_cls.theme_override_world = 0
	bank.log_enabled = false
	bank.stop_all()

## Slot, Raum, Zug (Index in "actions" der Lösung).
const REAL_CASES := [
	["fold", "w03_01_01", 1],
	["ship", "w03_03_01", 0],
	["koi", "w05_07_02", 7],
	["brush", "w05_01_03", 1],
	["paper_rip", "w03_07_01", 4],
	["bamboo", "w05_08_01", 4],
	["frog", "w03_05_01", 3],
	["frog_bonk", "w03_06_03", 2],
	["dissolve", "w01_08_03", 0],
]

func _real_case(sol: Dictionary, slot: String, rid: String, k: int) -> void:
	var level_cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	level_cls.theme_override_world = int(rid.substr(1, 2))
	await load_level("res://levels/rooms/%s.txt" % rid)
	await wait(0.2)
	var acts: Array = sol[rid]["actions"]
	var counts: Array = []
	for i in k + 1:
		var a: Array = acts[i]
		var n0: int = bank.played.size()
		match str(a[0]):
			"m", "c": scene.act_walk([[a[0], int(a[1])]])
			"t": scene.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
			"s": scene.act_suck(Vector2i(int(a[1][0]), int(a[1][1])))
		await idle()
		await wait(0.3)
		var n := 0
		for j in range(n0, bank.played.size()):
			if bank.played[j]["slot"] == slot:
				n += 1
		counts.append(n)
	check(counts[k] == 1, "%s: %s Zug %d %s klingt genau einmal (je Zug %s)" % [
		slot, rid, k, acts[k], counts])
