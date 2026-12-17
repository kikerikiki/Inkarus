extends SceneTree

## Lauf N1, Strang T, Teil 4: Titelbildschirm "Die Skizze".
##   godot --headless --path game --script res://../tools/dev/titel_view_test.gd
## Geprüft: Ablauf (Intro, Sprung in die Schleife, zweiter Besuch), Antippen (Zahnrad
## ausgenommen), Text (Schrift, Farbe, Lage, Einblenden, Atmen), Zahnrad (Größe, sicherer
## Bereich), Bildformat (ganzes Video, Maßstab min(B/540, H/960), mittig), "Bewegung reduzieren", Musik (Schleife ab 34,2 s,
## gleiche Lautstärke wie die Bildfolgen), Bild und Ton im Takt (kurze Messung; die lange
## Messung ist n1_t_shot.gd -- sync), die alten Knöpfe fehlen.

var failures := 0
var gs: Node
var music: Node
var fade: Node
var cls: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func is_scene(script_file: String) -> bool:
	if current_scene == null:
		return false
	var s: Script = current_scene.get_script()
	return s != null and s.resource_path.ends_with(script_file)

func wait(t: float) -> void:
	await create_timer(t).timeout

func open_title(fresh: bool) -> Node:
	cls.set("intro_played", not fresh)
	change_scene_to_file("res://scenes/ui/title_screen.tscn")
	await process_frame
	await process_frame
	return current_scene

func settle() -> void:
	for i in 900:
		await process_frame
		if not fade.is_busy():
			break
	for i in 3:
		await process_frame

func touch(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = root.get_final_transform() * at
		e.pressed = down
		Input.parse_input_event(e)
		await process_frame

func find_buttons(n: Node, text: String, out: Array) -> void:
	if n is Button and (n as Button).text == text:
		out.append(n)
	for c in n.get_children():
		find_buttons(c, text, out)

func _run() -> void:
	await process_frame
	create_timer(240).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	gs = root.get_node("GameState")
	music = root.get_node("Music")
	fade = root.get_node("SceneFade")
	gs.save_path = "res://../build/n1-t-titel.save"
	gs.progress = {}
	gs.notes = {}
	gs.map_pos = {}
	gs.settings["reduce_motion"] = false
	(load("res://scripts/universally/story.gd") as GDScript).call("mark_seen", "intro")
	cls = load("res://scripts/ui/title_screen.gd")

	await _assets()
	await _layout()
	await _first_start()
	await _intro_end()
	await _second_visit()
	await _text()
	await _reduced()
	await _gear()
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

func _assets() -> void:
	print("== Dateien und Musik ==")
	for f in ["titel_intro.ogv", "titel_schleife.ogv"]:
		check(ResourceLoader.exists("res://textures/titel/" + f) and load("res://textures/titel/" + f) is VideoStream, f + " ist ein Video")
	check(load("res://textures/titel/titel_standbild.webp") is Texture2D, "Standbild (WebP) lädt")
	var ogg := load("res://audio/geschichte/titel.ogg") as AudioStreamOggVorbis
	check(ogg != null and absf(ogg.get_length() - 42.2) < 0.05, "titel.ogg: 42,2 s (%.2f)" % (ogg.get_length() if ogg else -1.0))
	check(ogg != null and ogg.loop and absf(ogg.loop_offset - 34.2) < 0.001, "Schleife ab 34,2 s")
	var story := load("res://audio/geschichte/intro.ogg") as AudioStreamOggVorbis
	check(story != null and story.loop, "Vergleich: Bildfolgen-Musik läuft als Schleife")
	check(FileAccess.file_exists("res://textures/_archive/backgroundInky.png"), "backgroundInky.png bleibt (nicht gelöscht)")

func _layout() -> void:
	print("== Bildformat, Text, Zahnrad ==")
	for a: Array in [["9:16", Vector2i(1080, 1920)], ["9:19,5", Vector2i(1179, 2556)], ["9:22", Vector2i(1080, 2640)], ["3:4", Vector2i(1536, 2048)]]:
		root.size = a[1]
		var title := await open_title(false)
		await wait(0.3)
		var view: Vector2 = title.size   # Zeichenfläche (Stretch canvas_items/expand: 720 breit oder 1280 hoch)
		check(absf(view.x / view.y - float(a[1].x) / a[1].y) < 0.002, "%s: Zeichenfläche hat das Seitenverhältnis des Fensters (%s)" % [a[0], view])
		var r: Rect2 = title.video_rect(view)
		var sr: Rect2 = title.safe_rect(view)
		# Lauf N3: ganzes 720x1320-Video, Maßstab min(B/540, H/960), mittig; der sichere Bereich liegt ganz im Bild
		var k := minf(view.x / 540.0, view.y / 960.0)
		check(absf(r.size.x - 720.0 * k) < 0.01 and absf(r.size.y - 1320.0 * k) < 0.01, "%s: Maßstab %.4f = min(B/540, H/960)" % [a[0], k])
		check(r.position.x <= 0.01 and r.position.y <= 0.01 and r.end.x >= view.x - 0.01 and r.end.y >= view.y - 0.01,
			"%s: kein leerer Streifen, das Video füllt den Schirm (%s)" % [a[0], r])
		check(Rect2(Vector2.ZERO, view).grow(0.01).encloses(sr), "%s: der sichere Bereich liegt ganz im Bild (%s von %s)" % [a[0], sr, view])
		check(absf(sr.size.x / sr.size.y - 540.0 / 960.0) < 0.001 and (absf(sr.size.x - view.x) < 0.5 or absf(sr.size.y - view.y) < 0.5),
			"%s: sicherer Bereich 9:16 und an einer Seite bündig (%s)" % [a[0], sr])
		check(absf((r.position.x + r.end.x) * 0.5 - view.x * 0.5) < 0.01 and absf((r.position.y + r.end.y) * 0.5 - view.y * 0.5) < 0.01,
			"%s: mittig" % a[0])
		check(absf(sr.get_center().x - view.x * 0.5) < 0.01 and absf(sr.get_center().y - view.y * 0.5) < 0.01, "%s: sicherer Bereich in der Bildmitte" % a[0])
		var lr: Rect2 = title.label.get_global_rect()
		check(Rect2(Vector2.ZERO, view).encloses(lr), "%s: Text liegt im Bild (%s)" % [a[0], lr])
		check(absf((lr.position.y + lr.size.y * 0.5 - sr.position.y) / sr.size.y - 0.935) < 0.01, "%s: Text bei 93,5 %% der Höhe des sicheren Bereichs (%.3f)" % [a[0], (lr.position.y + lr.size.y * 0.5 - sr.position.y) / sr.size.y])
		check(sr.grow(0.5).encloses(lr) and absf(lr.get_center().x - view.x * 0.5) < 1.0, "%s: Text mittig und im sicheren Bereich" % a[0])
		var fs: int = title.label.get_theme_font_size("font_size")
		check(float(fs) / sr.size.x >= 0.05 and float(fs) / sr.size.x <= 0.0705, "%s: Schrift %.1f %% der Breite des sicheren Bereichs" % [a[0], 100.0 * fs / sr.size.x])
		check(title.label.get_theme_color("font_color").is_equal_approx(Color("ececf0")), "%s: Textfarbe #ececf0" % a[0])
		# Lauf N2: die Schrift Reenie Beanie, 7 % der Breite, "ü" ist ein echtes Zeichen der Schrift
		var tf: Font = title.label.get_theme_font("font")
		check(tf.resource_path.ends_with("fonts/ReenieBeanie-Regular.ttf"), "%s: Schrift ist Reenie Beanie (%s)" % [a[0], tf.resource_path.get_file()])
		check(tf.has_char(0xFC) and tf.get_char_size(0xFC, fs).x > 1.0, "%s: das \"ü\" hat ein Zeichen in der Schrift (Breite %.1f px)" % [a[0], tf.get_char_size(0xFC, fs).x])
		check(absf(float(fs) / sr.size.x - 0.07) < 0.002, "%s: Schrift 7 %% der Breite des sicheren Bereichs (%d px)" % [a[0], fs])
		check(FileAccess.file_exists("res://fonts/OFL_ReenieBeanie.txt"), "Lizenztext liegt neben der Schrift")
		var gr: Rect2 = title.gear.get_global_rect()
		check(gr.size.x >= 44.0 and gr.size.y >= 44.0, "%s: Zahnrad Tippfläche %.0f x %.0f px (mind. 44)" % [a[0], gr.size.x, gr.size.y])
		check(gr.end.x <= view.x - 16.0 and gr.position.y >= 16.0 and gr.position.x > view.x * 0.7 and gr.position.y < view.y * 0.2, "%s: Zahnrad oben rechts im Bild (%s)" % [a[0], gr])
		var btns := []
		find_buttons(title, "Spielen", btns)
		find_buttons(title, "Einstellungen", btns)
		check(btns.is_empty(), "%s: keine Knöpfe Spielen/Einstellungen" % a[0])
	# sicherer Bereich: Aussparung oben und Home-Balken unten
	root.size = Vector2i(720, 1560)
	var safe: GDScript = load("res://scripts/ui/safe_area.gd")
	safe.call("simulate", 59.0, 34.0, 393.0, 0.0, 0.0)
	var title2 := await open_title(false)
	await wait(0.5)
	var insets: Vector4 = safe.call("insets", Vector2(720, 1560))
	var gr2: Rect2 = title2.gear.get_global_rect()
	check(gr2.position.y >= insets.x, "Mit Aussparung: Zahnrad unter der Kamera (%.0f >= %.0f)" % [gr2.position.y, insets.x])
	check(title2.label.get_global_rect().end.y <= 1560.0 - insets.y + 0.5, "Mit Home-Balken: Text darüber")
	safe.call("stop_simulation")
	root.size = Vector2i(720, 1280)

func _first_start() -> void:
	print("== Erster Titel der Sitzung ==")
	var title := await open_title(true)
	check(title.state == 0 and title.intro_player != null, "Das Intro läuft")
	check(title.label.modulate.a == 0.0, "Im Intro kein Text")
	check(title.gear.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Im Intro nimmt das Zahnrad keine Taps an")
	var ok: bool = false
	for i in 400:
		await process_frame
		if title.music_started:
			ok = true
			break
	check(ok, "Musik startet mit dem ersten Videobild")
	var story_pl: AudioStreamPlayer = music.story_player()
	check(story_pl != null and story_pl.playing and story_pl.volume_db == 0.0, "Titelmusik auf dem Bildfolgen-Spieler, volle Stufe (0 dB, wie die Bildfolgen)")
	check(story_pl != null and story_pl.stream.resource_path.ends_with("titel.ogg"), "Es ist titel.ogg")
	check(story_pl.bus == &"Musik" or story_pl.bus == &"Master", "Bus: Musik")
	# Bild und Ton im Takt (kurz)
	var worst := 0.0
	var n := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 3500:
		await process_frame
		var mt: float = music.story_time()
		var vt: float = title.video_time()
		if mt > 1.5 and vt > 0.0:
			worst = maxf(worst, absf(vt - mt))
			n += 1
	# Ohne Fenster rechnet der Ton mit einem Dummy-Treiber (grober Takt): dort 0,15 s Grenze.
	var limit := 0.15 if DisplayServer.get_name() == "headless" else 0.1
	check(n > 100 and worst < limit, "Intro: Abstand Musik/Bild höchstens %.3f s, Grenze %.2f (%d Werte)" % [worst, limit, n])
	check(title.state == 0, "Nach wenigen Sekunden läuft noch das Intro")
	# Antippen im Intro: Sprung in die Schleife mit 0,4 s Blende
	var shown: Control = title.intro_player
	await touch(Vector2(360, 640))
	check(title.state == 1 and title.loop_player != null, "Antippen im Intro: Schleife")
	check(is_scene("title_screen.gd") and not title.leaving, "Das Antippen startet das Spiel noch nicht")
	await wait(0.2)
	check(is_instance_valid(shown) and shown.modulate.a > 0.05 and shown.modulate.a < 0.95, "Blende läuft (Intro-Alpha %.2f nach 0,2 s)" % (shown.modulate.a if is_instance_valid(shown) else -1.0))
	await wait(0.5)
	check(not is_instance_valid(shown) or shown.is_queued_for_deletion(), "Nach 0,4 s ist das Intro weg")
	var mt2: float = music.story_time()
	check(mt2 >= 34.2 and mt2 < 36.0, "Musik springt auf den Schleifenbeginn (%.2f s)" % mt2)
	check(title.intro_player == null, "Intro-Spieler freigegeben")
	# zweites Antippen: Spiel (Bildfolge gesehen -> Weltkarte)
	await touch(Vector2(360, 640))
	check(title.leaving, "Das nächste Antippen startet das Spiel")
	await settle()
	check(is_scene("world_map.gd"), "... und führt zur Weltkarte")
	await wait(1.0)
	check(music.story_state() == 0, "Titelmusik ist nach der Ausblendung weg (Zustand IDLE)")

## Lauf N2: Das Intro (26,2 s) läuft bis zum Schleifenbeginn durch. Zwischen dem Ende des Videos und der
## Übernahme durch die Schleife (Musikzeit 26,2 s) liegt höchstens ein Bild (0,05 s; vorher 0,17 s Standbild).
func _intro_end() -> void:
	print("== Intro bis zum Ende (Lauf N2) ==")
	var title := await open_title(true)
	var ended := -1.0
	var switched := -1.0
	var last_vt := 0.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 40000 and switched < 0.0:
		await process_frame
		var mt: float = music.story_time()
		if mt < 0.0:
			continue
		if title.state == 0 and title.intro_player != null:
			if title.intro_player.is_playing():
				last_vt = title.intro_player.stream_position
			elif ended < 0.0:
				ended = mt
		elif title.state == 1:
			switched = mt
	check(switched >= 26.15 and switched < 26.6, "Die Schleife übernimmt bei Musikzeit %.3f s (Sollwert 26,2)" % switched)
	# Lauf N6: das Video hat echte Bilder bis 27,4 s (Reserve nach 26,2 s); nach oben offen
	check(last_vt >= 26.15, "Das Intro-Video liefert Bilder bis mindestens %.3f s (Sollwert >= 26,2)" % last_vt)
	check(ended < 0.0, "Das Intro-Video endet nicht vor der Schleife (kein Standbild; Ende bei %.3f)" % ended)
	var gap := (switched - ended) if ended >= 0.0 else 0.0
	var gap_limit := 0.1 if DisplayServer.get_name() != "headless" else 0.2
	check(gap <= gap_limit, "Standbild am Ende des Intros höchstens %.3f s (Grenze %.2f s, vorher 0,17 s)" % [gap, gap_limit])
	await settle()
	await _intro_alone()

## Lauf N6: Das Intro allein (ohne Musik, ohne Schleife) bis zum Ende abspielen und messen, bis wann es Bilder liefert
## (N4: die alte Datei endete bei 25,77 s trotz 26,1 s im Container).
func _intro_alone() -> void:
	var p := VideoStreamPlayer.new()
	p.stream = load("res://textures/titel/titel_intro.ogv") as VideoStream
	p.size = Vector2(72, 132)
	root.add_child(p)
	p.play()
	var last_pos := 0.0
	var size_ok := false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 40000:
		await process_frame
		if not p.is_playing():
			break
		last_pos = p.stream_position
		var tex := p.get_video_texture()
		if tex != null and tex.get_width() == 720 and tex.get_height() == 1320:
			size_ok = true
	print("  MESS Intro allein: letzte Bildzeit %.3f s, nach %.2f s Wanduhr" % [last_pos, (Time.get_ticks_msec() - t0) / 1000.0])
	check(size_ok, "Intro-Bildgröße 720x1320")
	check(last_pos >= 26.2, "Das Intro liefert Bilder bis %.3f s (Datei 27,4 s; mindestens 26,2 nötig)" % last_pos)
	p.queue_free()

func _second_visit() -> void:
	print("== Zweiter Besuch ==")
	var title := await open_title(false)
	check(title.state == 1 and title.intro_player == null and title.loop_player != null, "Sofort die Schleife, kein Intro")
	var ok: bool = false
	for i in 400:
		await process_frame
		if title.music_started:
			ok = true
			break
	check(ok, "Musik startet")
	var mt: float = music.story_time()
	check(mt >= 34.15 and mt < 35.5, "Musik ab 34,2 s (%.2f)" % mt)
	await wait(2.5)
	var worst := 0.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 3000:
		await process_frame
		var m: float = music.story_time()
		var v: float = title.video_time()
		if m > 0.0 and v >= 0.0:
			var d := fposmod(v - fposmod(m - 26.2, 8.0) + 4.0, 8.0) - 4.0
			worst = maxf(worst, absf(d))
	check(worst < 0.1, "Schleife: Abstand Musik/Bild höchstens %.3f s" % worst)
	# Antippen beginnt das Spiel (nach der Schonzeit)
	await touch(Vector2(360, 640))
	check(title.leaving, "Antippen in der Schleife startet das Spiel")
	await settle()
	check(is_scene("world_map.gd"), "-> Weltkarte")

func _text() -> void:
	print("== Text ==")
	var title := await open_title(false)
	var start_t: float = title.clock
	var seen_lo := 1.0
	var seen_hi := 0.0
	var at_08 := -1.0
	var wait_ok := false
	for i in 400:
		await process_frame
		if title.label.modulate.a > 0.0:
			wait_ok = true
			break
	check(wait_ok, "Text erscheint, sobald die Schleife läuft")
	var t_begin: float = title.clock
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 9000:
		await process_frame
		var since: float = title.clock - title.loop_started_at
		var a: float = title.label.modulate.a
		if since > 0.8:
			seen_lo = minf(seen_lo, a)
			seen_hi = maxf(seen_hi, a)
		if at_08 < 0.0 and since >= 0.4:
			at_08 = a
	check(at_08 >= 0.0 and at_08 < 0.5, "Einblenden: bei 0,4 s erst %.2f" % at_08)
	check(seen_lo >= 0.49 and seen_hi <= 0.751, "Atmen zwischen %.2f und %.2f (0,5 bis 0,75)" % [seen_lo, seen_hi])
	check(seen_hi - seen_lo > 0.2, "Atmet tatsächlich (Spanne %.2f)" % (seen_hi - seen_lo))
	await touch(Vector2(360, 640))
	await settle()

func _reduced() -> void:
	print("== Bewegung reduzieren ==")
	gs.settings["reduce_motion"] = true
	var title := await open_title(true)
	check(title.intro_player == null and title.loop_player == null, "Keine Videos")
	check(title.still.visible, "Standbild")
	await wait(0.3)
	check(title.label.modulate.a >= 0.5 and title.label.modulate.a <= 0.75, "Text sofort sichtbar, ohne Atmen (%.2f)" % title.label.modulate.a)
	var a1: float = title.label.modulate.a
	await wait(1.0)
	check(is_equal_approx(title.label.modulate.a, a1), "Text atmet nicht")
	check(title.music_started, "Musik läuft trotzdem")
	var mt: float = music.story_time()
	check(mt >= 34.15, "Musik ab 34,2 s (%.2f)" % mt)
	await touch(Vector2(360, 640))
	check(title.leaving, "Antippen startet das Spiel")
	await settle()
	check(is_scene("world_map.gd"), "-> Weltkarte")
	gs.settings["reduce_motion"] = false

func _gear() -> void:
	print("== Zahnrad ==")
	var title := await open_title(false)
	for i in 400:
		await process_frame
		if title.gear.mouse_filter == Control.MOUSE_FILTER_STOP:
			break
	check(title.gear.mouse_filter == Control.MOUSE_FILTER_STOP, "Zahnrad nimmt in der Schleife Taps an")
	await wait(0.3)
	var c: Vector2 = title.gear.get_global_rect().get_center()
	await touch(c)
	check(title.leaving, "Zahnrad: Einstellungen werden geöffnet (nicht das Spiel)")
	await settle()
	check(is_scene("settings_menu.gd"), "-> Einstellungen")
	var back := []
	find_buttons(current_scene, "Zurück", back)
	check(not back.is_empty(), "Einstellungen haben Zurück")
	if not back.is_empty():
		(back[0] as Button).pressed.emit()
		await settle()
		await wait(0.3)
		check(is_scene("title_screen.gd") and current_scene.state == 1, "Zurück: Titel in der Schleife (kein Intro mehr)")
