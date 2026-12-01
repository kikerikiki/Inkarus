extends SceneTree

## Standbilder und Messung des animierten Titelscreens. Braucht ein Fenster.
##   godot --path game --script res://../tools/dev/title_shot.gd -- [modus]
## modus:
##   folge   (Standard) 10 Standbilder der laufenden Animation, eines davon 10 s
##           nach Start -> docs/screenshots/titel_animation/NN_tX.Xs.jpg
##   formate Endzustand bei 16:9, 20:9 und 21:9 -> .../endzustand_<format>.jpg
##   vergleich  Endzustand neben docs/auftraege/titel_referenz_endbild_ohne_inky.jpg
##   messen [skin] [breite] [höhe]  Bildzeit über den Ablauf und im Ruhezustand
##           (Ausgabe im Terminal; mit --disable-vsync starten)
## Die Bilder entstehen aus der echten Szene in Echtzeit; nichts wird gestellt.

const OUT := "res://../docs/screenshots/titel_animation/"
const SCENE := "res://scenes/ui/title_screen.tscn"
const TIMES := [0.75, 1.0, 1.2, 1.6, 1.95, 2.55, 3.05, 3.6, 4.6, 10.0]

func _init() -> void:
	_run()

func _title() -> Node:
	return current_scene

func _open(fresh: bool, win: Vector2i) -> void:
	root.size = win
	var cls: GDScript = load("res://scripts/ui/title_screen.gd")
	cls.set("intro_played", not fresh)
	change_scene_to_file(SCENE)
	await process_frame
	await process_frame

func _grab() -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img

func _run() -> void:
	await process_frame
	var gs := root.get_node("GameState")
	gs.save_path = "res://../build/title-shot-progress.save"
	gs.progress = {}
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "folge"
	if args.size() > 1:
		gs.settings["skin"] = args[1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	match mode:
		"folge":
			await _open(true, Vector2i(540, 1200))
			var i := 1
			for at: float in TIMES:
				while _title().t < at:
					await process_frame
				var img := await _grab()
				var name := "%02d_t%.2fs.jpg" % [i, at]
				img.save_jpg(OUT + name, 0.9)
				print(name, " bei t=%.3f" % _title().t)
				i += 1
		"formate":
			for f: Array in [["16zu9", Vector2i(540, 960)], ["20zu9", Vector2i(540, 1200)], ["21zu9", Vector2i(540, 1260)]]:
				await _open(false, f[1])
				await create_timer(0.6).timeout
				(await _grab()).save_jpg(OUT + "endzustand_%s.jpg" % f[0], 0.9)
				print("endzustand_", f[0], " Fenster ", root.size, " sichtbar ", root.get_visible_rect().size)
		"ruhe":
			# Ruhezustand: der fallende Tropfen, die Welle, ein Lichtpunkt, ein Knopfdruck
			await _open(false, Vector2i(540, 1200))
			await create_timer(0.3).timeout
			var title := _title()
			title._next_drip = title.t
			title._next_sparkle = title.t
			var sheet := Image.create(540 * 4, 1200, false, Image.FORMAT_RGB8)
			var col := 0
			for pause: float in [0.62, 0.3, 0.14]:
				await create_timer(pause).timeout
				sheet.blit_rect(await _grab(), Rect2i(0, 0, 540, 1200), Vector2i(540 * col, 0))
				col += 1
			title._squeeze(title.play_btn)
			await create_timer(0.07).timeout
			sheet.blit_rect(await _grab(), Rect2i(0, 0, 540, 1200), Vector2i(540 * col, 0))
			sheet.save_jpg("res://../build/titel_ruhe.jpg", 0.9)
			print("build/titel_ruhe.jpg")
		"vergleich":
			# Endzustand (19,5:9 wie die Vorlage) neben dem Referenzbild
			await _open(false, Vector2i(540, 1170))
			await create_timer(0.6).timeout
			var mine := await _grab()
			var ref := Image.load_from_file(ProjectSettings.globalize_path(
				"res://../docs/auftraege/titel_referenz_endbild_ohne_inky.jpg"))
			ref.convert(Image.FORMAT_RGB8)
			ref.resize(540, 1170, Image.INTERPOLATE_LANCZOS)
			var both := Image.create(1090, 1170, false, Image.FORMAT_RGB8)
			both.fill(Color.WHITE)
			both.blit_rect(mine, Rect2i(0, 0, 540, 1170), Vector2i(0, 0))
			both.blit_rect(ref, Rect2i(0, 0, 540, 1170), Vector2i(550, 0))
			both.save_jpg(OUT + "vergleich_spiel_links_referenz_rechts.jpg", 0.9)
			print("vergleich gespeichert, Fenster ", root.size)
		"messen":
			var win := Vector2i(1080, 2400)
			if args.size() > 3:
				win = Vector2i(int(args[2]), int(args[3]))
			root.borderless = true
			await _open(true, win)
			var vp := root.get_viewport_rid()
			RenderingServer.viewport_set_measure_render_time(vp, true)
			print("Fenster ", root.size, "  Bildschirm ", DisplayServer.screen_get_size(),
				"  Renderer ", RenderingServer.get_video_adapter_name())
			for phase: Array in [["Ablauf 0 bis 4,5 s", 4.5], ["Fließen 4,5 bis 12 s", 12.0], ["Ruhe 12 bis 22 s", 22.0]]:
				var n := 0
				var cpu := 0.0
				var gpu := 0.0
				var worst := 0.0
				var start := Time.get_ticks_usec()
				while _title().t < float(phase[1]):
					await process_frame
					var c := RenderingServer.viewport_get_measured_render_time_cpu(vp) \
						+ RenderingServer.get_frame_setup_time_cpu()
					var g := RenderingServer.viewport_get_measured_render_time_gpu(vp)
					cpu += c
					gpu += g
					worst = maxf(worst, g)
					n += 1
				var wall := float(Time.get_ticks_usec() - start) / 1000.0
				print("%-22s %5d Bilder | ganzes Bild %.3f ms (ohne VSync) | Render-CPU %.3f ms | GPU %.3f ms (max %.3f)" % [
					phase[0], n, wall / n, cpu / n, gpu / n, worst])
			print("Texturspeicher: %.1f MB" % (Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0))
			print("Zeichenaufrufe: ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	quit(0)
