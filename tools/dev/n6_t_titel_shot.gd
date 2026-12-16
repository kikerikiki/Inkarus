extends SceneTree
## Lauf N6, Strang T: Belege des Titels. Braucht ein Fenster.
##   godot --path game --script res://../tools/dev/n6_t_titel_shot.gd -- <Ausgabeordner> [formate|intro]
## formate: Titel (Schleife) auf vier Formaten, der sichere Bereich (540x960 des Videos) rot umrandet.
## intro:   Intro in Echtzeit, Bilder bei Musikzeit 25,8 / 26,0 / 26,15 / 26,3 / 26,6 / 27,5 s.

const SCENE := "res://scenes/ui/title_screen.tscn"
var out := ""

func _init() -> void:
	_run()

func open_title(fresh: bool, win: Vector2i) -> Node:
	root.size = win
	var cls: GDScript = load("res://scripts/ui/title_screen.gd")
	cls.set("intro_played", not fresh)
	change_scene_to_file(SCENE)
	await process_frame
	await process_frame
	return current_scene

func grab() -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img

func _run() -> void:
	await process_frame
	var gs := root.get_node("GameState")
	gs.save_path = "res://../build/n6-t-shot.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	var args := OS.get_cmdline_user_args()
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var mode: String = args[1] if args.size() > 1 else "formate"
	if mode == "formate":
		for f: Array in [["9zu16", Vector2i(540, 960)], ["9zu19,5", Vector2i(480, 1040)], ["9zu22", Vector2i(440, 1076)], ["3zu4", Vector2i(750, 1000)]]:
			var title := await open_title(false, f[1])
			await create_timer(2.5).timeout
			var view: Vector2 = title.size
			var sr: Rect2 = title.safe_rect(view)
			var box := Panel.new()
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0, 0, 0, 0)
			sb.border_color = Color(0.9, 0.1, 0.1)
			sb.set_border_width_all(2)
			box.add_theme_stylebox_override("panel", sb)
			box.position = sr.position
			box.size = sr.size
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			title.add_child(box)
			var img := await grab()
			img.save_png(out + "/titel_%s.png" % f[0])
			print(f[0], " Fenster ", root.size, " Zeichenfläche ", view, " sicher ", sr, " Bild ", img.get_size())
	else:
		var title := await open_title(true, Vector2i(450, 1000))
		var times := [25.8, 26.0, 26.15, 26.3, 26.6, 27.5]
		var i := 0
		var music := root.get_node("Music")
		var t0 := Time.get_ticks_msec()
		var sheet: Image = null
		while i < times.size() and Time.get_ticks_msec() - t0 < 45000:
			await process_frame
			var mt: float = music.story_time()
			if mt >= times[i]:
				var img := await grab()
				if sheet == null:
					sheet = Image.create(img.get_width() * times.size(), img.get_height(), false, Image.FORMAT_RGB8)
				sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(img.get_width() * i, 0))
				print("Bild %d bei Musikzeit %.3f, Zustand %d, Video %.3f" % [i, mt, title.state, title.video_time()])
				i += 1
		if sheet != null:
			sheet.save_png(out + "/intro_ende_bilder.png")
	quit(0)
