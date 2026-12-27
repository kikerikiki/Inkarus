extends SceneTree

## Lauf N15, Strang G (Teil D): die 19 neuen Story-Bilder und die Musik von Welt 4.
## Läuft mit Fenster, auf dem Export-Paket:
##   export APPDATA="C:\dev\Inkarus\build\n15\g\appdata"; export INKARUS_LANG=de
##   godot --resolution 1080x1920 --main-pack <pck> --script <ABS>/tools/dev/n15_g_view_test.gd -- \
##     [--out=<Ordner für Belegbilder>] [--auftrag=<Ordner auftrag/>]
## Mit --auftrag werden Videos (im Paket roh) byte-weise gegen die Lieferung geprüft. Ohne Fenster (--headless)
## entfallen Belegbilder und Pegel. Exit 0 = alles grün.

const FOLGEN := {"intro": 3, "welt1": 3, "welt2": 3, "welt3": 3, "welt4": 3, "finale": 3}  # Zahl der neuen Bilder
const EXTRA := {"intro": 4}   # intro hat 4 neue (finale/04 bleibt alt)
## Je Folge das Bild für den Beleg.
const BELEG := {"intro": 1, "welt1": 3, "welt2": 1, "welt3": 2, "welt4": 3, "finale": 2}
const BLUR_W := 54

var failures := 0
var checks := 0
var out := ""
var auftrag := ""
var headless := DisplayServer.get_name() == "headless"
var gs: Node
var music: Node
var SEQ: GDScript
var LC: GDScript
var cls: GDScript
var STORY: GDScript

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--auftrag="):
			auftrag = a.substr(10)
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func wait(t: float) -> void:
	await create_timer(t).timeout

func shot(name: String) -> void:
	if headless or out == "":
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_jpg("%s/%s.jpg" % [out, name], 0.88)
	print("Bild ", name, " ", img.get_size())

func count_of(seq: String) -> int:
	return int(EXTRA.get(seq, FOLGEN[seq]))

func _run() -> void:
	await process_frame
	create_timer(400).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	root.size = Vector2i(1080, 1920)
	gs = root.get_node("GameState")
	music = root.get_node("Music")
	gs.save_path = "user://n15-g-test.save"
	gs.wipe()
	gs.settings["reduce_motion"] = false
	gs.settings["music_volume"] = 0.6
	SEQ = load("res://scripts/ui/story_sequence.gd")
	LC = load("res://scripts/puzzle/level_catalog.gd")
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	STORY = load("res://scripts/universally/story.gd")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)

	_dateien()
	await _abspielen()
	await _galerie()
	await _musik()
	gs.wipe()
	print("Ergebnis: ", "OK" if failures == 0 else "%d FAIL" % failures, " (", checks, " Prüfungen)")
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- Dateien

func _img(path: String) -> Image:
	var t := load(path) as Texture2D
	if t == null:
		return null
	var i := t.get_image()
	if i.is_compressed():
		i.decompress()
	i.convert(Image.FORMAT_RGB8)
	return i

## Mittlerer Unterschied zweier gleich großer Bilder (0..255), auf 45x78 verkleinert.
func _diff(a: Image, b: Image) -> float:
	var x := a.duplicate() as Image
	var y := b.duplicate() as Image
	x.resize(45, 78, Image.INTERPOLATE_BILINEAR)
	y.resize(45, 78, Image.INTERPOLATE_BILINEAR)
	var s := 0.0
	for py in 78:
		for px in 45:
			var c := x.get_pixel(px, py)
			var d := y.get_pixel(px, py)
			s += (absf(c.r - d.r) + absf(c.g - d.g) + absf(c.b - d.b)) / 3.0
	return s / (45.0 * 78.0) * 255.0

func _dateien() -> void:
	var n := 0
	for seq: String in FOLGEN:
		for i in range(1, count_of(seq) + 1):
			if seq == "welt4" and i == 2:
				continue  # seit N16 umgemalt (acryl_umfaerben.py): 640×1110, nicht aus der N15-Lieferung
			n += 1
			var base := "res://textures/geschichte/%s/%02d" % [seq, i]
			var id := "%s/%02d" % [seq, i]
			var stand := _img(base + ".png")
			var klein := _img(base + "_klein.png")
			var rand := _img(base + "_rand.png")
			if stand == null or klein == null or rand == null:
				check(false, id + ": Standbild, klein und Rand vorhanden")
				continue
			var good := stand.get_size() == Vector2i(900, 1560) and klein.get_size() == Vector2i(180, 312) \
				and rand.get_size() == Vector2i(54, 94)
			var verkleinert := stand.duplicate() as Image
			verkleinert.resize(180, 312, Image.INTERPOLATE_LANCZOS)
			var dk := _diff(verkleinert, klein)
			var soll: Image = (SEQ.Slot.blurred(load(base + ".png")) as Texture2D).get_image()
			var dr := _diff(soll, rand)
			good = good and dk < 3.0 and dr < 3.0
			check(good, "%s: 900×1560, klein und Rand gehören zum neuen Standbild (klein %.2f, Rand %.2f)" % [id, dk, dr])
			var frames: Array = STORY.frames(seq)
			if str(frames[i - 1]["art"]) == "einmal":
				var ende := _img(base + ("_ende.png" if ResourceLoader.exists(base + "_ende.png") else ".png"))
				check(ende != null and ende.get_size() == stand.get_size() and _diff(ende, stand) < 1.0,
					id + ": _ende ist das neue Endbild")
			var v := load(base + ".ogv")
			check(v is VideoStreamTheora, id + ": Video lädt")
			if auftrag != "":
				var a := FileAccess.get_md5(auftrag + "/geschichte/%s/%02d.ogv" % [seq, i])
				check(a != "" and a == FileAccess.get_md5(base + ".ogv"), id + ": Video byte-gleich mit der Lieferung")
	check(n == 18, "18 neue Bilder geprüft (%d)" % n)

# ---------------------------------------------------------------- Abspielen

func _bereit(seq_node: Node) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 6000:
		var s = seq_node.current_slot()
		if s != null and s.picture_ready and s.modulate.a > 0.99:
			return true
		await process_frame
	return false

func _abspielen() -> void:
	for seq: String in FOLGEN:
		var nr := int(BELEG[seq])
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await wait(0.4)
		var node: Node = SEQ.play(current_scene, seq)
		var ok := await _bereit(node)
		# Bis zum Belegbild weiterblättern.
		while ok and node.index < nr - 1:
			await wait(1.1)
			node.advance()
			await wait(0.2)
			ok = await _bereit(node)
		await wait(float({"intro": 6.0, "welt4": 4.0}.get(seq, 2.5)))
		var s = node.current_slot() if ok else null
		var tex: Texture2D = s._player.get_video_texture() if s != null and s.has_video() else null
		check(tex != null and tex.get_width() == 900 and tex.get_height() == 1560,
			"%s/%02d: Video läuft mit 900×1560" % [seq, nr])
		check(music.story_state() == music.StoryState.PLAYING, "%s: Musik der Folge läuft" % seq)
		await shot("folge_%s_%02d" % [seq, nr])
		node._finish()
		await wait(0.8)

func _galerie() -> void:
	for seq: String in FOLGEN:
		STORY.mark_seen(seq)
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(0.5)
	current_scene._open_notes()
	await wait(0.3)
	var panel: Control = current_scene.get_child(current_scene.get_child_count() - 1)
	panel.show_tab("geschichte")
	await wait(0.6)
	var good := 0
	for seq: String in FOLGEN:
		for i in range(1, count_of(seq) + 1):
			var b := panel.find_child("Frame_%s_%d" % [seq, i], true, false) as TextureButton
			if b != null and b.texture_normal != null \
					and b.texture_normal.resource_path.ends_with("%s/%02d_klein.png" % [seq, i]):
				good += 1
	check(good == 19, "Reiter „Geschichte“: die 19 Vorschaubilder sind die kleinen Fassungen (%d)" % good)
	var sc: Node = panel.find_child("Scroll", true, false)
	var last := panel.find_child("Seq_finale", true, false) as Control
	if sc is ScrollContainer and last != null:
		(sc as ScrollContainer).ensure_control_visible(last)
	await wait(0.4)
	await shot("galerie_geschichte")
	panel.queue_free()

# ---------------------------------------------------------------- Musik

var pegel: Array[String] = []

## Spitzenpegel des Busses „Musik“ über `secs` Sekunden (dB).
func _peak(secs: float) -> float:
	var bus := AudioServer.get_bus_index("Musik")
	var worst := -200.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		await process_frame
		worst = maxf(worst, maxf(AudioServer.get_bus_peak_volume_left_db(bus, 0),
			AudioServer.get_bus_peak_volume_right_db(bus, 0)))
	return worst

func _laeuft(w: int, where: String) -> void:
	await wait(1.4)
	var p: AudioStreamPlayer = music.active_player()
	var ok: bool = music.world == w and p != null and p.playing and p.stream.resource_path == music.stream_path(w)
	var line := "%s: Welt %d, Datei %s, Spieler %.1f dB, Stelle %.2f s, still=%s" % [where, music.world,
		p.stream.resource_path.get_file() if p != null else "-", p.volume_db if p != null else -99.0,
		p.get_playback_position() if p != null else -1.0, str(music.is_silenced())]
	if not headless:
		var db := await _peak(1.5)
		line += ", Bus „Musik“ Spitze %.1f dB" % db
		ok = ok and db > -50.0
	print("     ", line)
	check(ok, "%s: Musik von Welt %d läuft" % [where, w])

func _level(lid: String, idx: int = 0) -> Node:
	gs.notes = {}
	cls.set("theme_override_world", 0)
	cls.set("next_level_path", LC.path_for(lid))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	var scene := current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	if idx > 0:
		scene._enter_room(idx)
		scene.apply_camera(idx)
		scene.backdrop.jump()
		scene._place_player()
		scene.sync_board()
	await wait(0.5)
	scene.hud.hide_notes()
	return scene

func _musik() -> void:
	var path: String = music.stream_path(4)
	var st := load(path) as AudioStreamOggVorbis if path != "" else null
	check(st != null and st.loop and st.loop_offset == 0.0 and absf(st.get_length() - 49.66) < 0.1,
		"Welt 4: musik_w4.ogg, ganze Schleife, 49,66 s")
	for lid: String in ["w04_01", "w04_06", "w04_12"]:
		await _level(lid)
		await _laeuft(4, lid)
		if lid == "w04_01":
			await shot("welt4_raum_mit_musik")
	var n := 0
	for lid: String in LC.ids_for_world(4):
		n += 1
		await _level(lid)
		if music.world != 4 or music.active_player() == null:
			check(false, "%s: Musik von Welt 4" % lid)
	check(n >= 12, "alle %d Level von Welt 4 geöffnet, jedes mit Musik von Welt 4" % n)
	# Levelauswahl Welt 4
	for w in range(1, 4):
		for id: String in LC.ids_for_world(w):
			gs.progress[id] = {"done": true}
	gs.map_pos = {"world": 4}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(0.5)
	check(current_scene.world == 4 and not current_scene.overview, "Levelauswahl Welt 4 offen")
	await _laeuft(4, "Levelauswahl Welt 4")
	await shot("welt4_levelauswahl_mit_musik")
	# Raum mit Welt-4-Optik im Bonuslevel von Welt 5
	await _level("w05_13", 0)
	check(music.world != 4, "w05_13 Raum 1 (andere Optik): nicht die Musik von Welt 4")
	var sc := await _level("w05_13", 3)
	check(sc.data.skin == 4, "w05_13_04 hat die Optik von Welt 4")
	await _laeuft(4, "w05_13_04")
	# Gewollte Stille: letzter Raum von w04_12
	var last: int = (await _level("w04_12")).rooms.size() - 1
	var s := await _level("w04_12", last)
	await wait(1.0)
	var p: AudioStreamPlayer = music.active_player()
	check(s.data.end_dark and music.is_silenced() and (p == null or p.volume_db < -55.0),
		"w04_12 letzter Raum (end: dark): bleibt still")
	if not headless:
		var db := await _peak(1.0)
		check(db < -55.0, "w04_12 letzter Raum: Bus „Musik“ still (Spitze %.1f dB)" % db)
	# Regler
	await _level("w04_01")
	await wait(1.0)
	gs.set_setting("music_volume", 0.0)
	await wait(0.2)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Musik")), "Musikregler auf 0: stumm")
	gs.set_setting("music_volume", 0.6)
	await wait(0.2)
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Musik"))
		and music.active_player().bus == &"Musik", "Welt 4 hängt am Musikregler")
