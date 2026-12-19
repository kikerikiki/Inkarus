extends SceneTree

## Lauf N13, Strang B: Bilder des Abspanns (kein *_view_test, läuft nicht in run_all_tests). Echtzeit, auf dem Export-Paket:
##   export APPDATA="C:\dev\Inkarus\build\n13\b\appdata" INKARUS_LANG=de|en
##   godot --resolution 1080x1920 --main-pack <pck> --script <ABS>/n13_b_shot.gd -- --out=<Ordner> --times=8,17,24 [--box=1080x2520 --name=abspann_schmal_9x21]
## Ohne --box: der Schirm selbst (9:16). Mit --box: ein SubViewport dieser Größe (anderes Seitenverhältnis, gleiche
## Darstellung). Es wird zu `zeit - 0,7 s` gesprungen (Film und Musik zusammen) und bei Filmzeit = `zeit` aufgenommen.
var out := "C:/dev/Inkarus/build/n13/b/shots"
var times: PackedFloat64Array = PackedFloat64Array([52.0])
var box := Vector2i.ZERO
var base := "abspann"

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--times="):
			times = PackedFloat64Array()
			for s in a.substr(8).split(","): times.append(float(s))
		elif a.begins_with("--box="):
			var p := a.substr(6).split("x"); box = Vector2i(int(p[0]), int(p[1]))
		elif a.begins_with("--name="): base = a.substr(7)
	_run()

func _run() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	var music: Node = root.get_node("Music")
	gs.save_path = "user://n13-b-shot.save"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.save_path))
	gs._load(false)
	gs.wipe()
	var AF: GDScript = load("res://scripts/ui/abspann_film.gd")
	var lang: String = load("res://scripts/universally/lang.gd").call("current")
	DirAccess.make_dir_recursive_absolute(out)
	var holder: Node = root
	var sub: SubViewport = null
	var size: Vector2 = root.get_visible_rect().size
	if box != Vector2i.ZERO:
		sub = SubViewport.new()
		sub.size = box
		sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(sub)
		holder = sub
		size = Vector2(box)
	var film = AF.play(holder, size)
	while not film.music_started:
		await process_frame
	await create_timer(1.0).timeout
	for t in times:
		film.jump_to(maxf(t - 0.7, 0.0))
		var guard := 0
		while film.film_time() < t and guard < 600:
			await process_frame
			guard += 1
		await process_frame
		await process_frame
		for b: Dictionary in film.blocks:
			var nd: Control = b["node"]
			if nd.visible:
				var bx: Control = b["text_box"]
				var lb := bx.get_child(0) as Label
				print("   sichtbar: %s alpha %.2f Box %s Größe %s Label %s Zeilen %d Schrift %d" % [nd.name, nd.modulate.a, str(bx.position), str(bx.size), str(lb.size), lb.get_line_count(), lb.get_theme_font_size("font_size")])
		var img: Image = (sub.get_texture() if sub != null else root.get_texture()).get_image()
		var tt := ("%d" % int(t)) if is_equal_approx(t, round(t)) else str(t).replace(".", "_")
		var tag := "%02d" % int(t) if is_equal_approx(t, round(t)) else tt
		var name := "%s_%s.jpg" % [base, tag] if base != "abspann" else "abspann_%s_%s.jpg" % [lang, tag]
		img.save_jpg("%s/%s" % [out, name], 0.88)
		print("Bild %s: %dx%d, Filmzeit %.2f, Videozeit %.2f" % [name, img.get_width(), img.get_height(), film.film_time(), film.video_time()])
	film.done = true
	music.story_end(film, 0.05)
	quit(0)
