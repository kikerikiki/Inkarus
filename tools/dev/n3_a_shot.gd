extends SceneTree

## Lauf N3, Strang A: Belege für den Titel (nur mit Fenster):
##   export APPDATA="C:\dev\Inkarus\build\n3\a\appdata"
##   godot --path game --script res://../tools/dev/n3_a_shot.gd -- [Ausgabeordner] [Skala]
## Je Format Intro bei 6 s und Schleife (nach dem Intro-Ende, 3,5 s in der Schleife).
## Skala 1 = volle Größe (1080x1920 usw.), sonst verkleinertes Fenster mit gleichem Seitenverhältnis.
const FORMATS := [["9x16", Vector2i(1080, 1920)], ["9x19_5", Vector2i(1179, 2556)],
	["9x22", Vector2i(1080, 2640)], ["3x4", Vector2i(1536, 2048)]]
const TITLE := "res://scenes/ui/title_screen.tscn"

var out := ""

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(out + name + ".png")
	print("Bild ", name, " ", img.get_size())

func open_title(fresh: bool) -> Node:
	(load("res://scripts/ui/title_screen.gd") as GDScript).set("intro_played", not fresh)
	change_scene_to_file(TITLE)
	await process_frame
	await process_frame
	return current_scene

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	out = ProjectSettings.globalize_path(args[0] if args.size() > 0 else "res://../docs/screenshots/n3/a/")
	if not out.ends_with("/"):
		out += "/"
	DirAccess.make_dir_recursive_absolute(out)
	var scale := float(args[1]) if args.size() > 1 else 1.0
	var gs := root.get_node("GameState")
	gs.save_path = "res://../build/n3-a-shot.save"
	gs.progress = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	for f: Array in FORMATS:
		root.size = Vector2i(Vector2(f[1]) * scale)
		var title := await open_title(true)
		var t0 := Time.get_ticks_msec()
		while title.video_time() < 6.0 and Time.get_ticks_msec() - t0 < 12000:
			await process_frame
		await snap("titel_%s_intro_6s" % f[0])
		print("  ", f[0], " Video-Zeit ", title.video_time(), " sicher ", title.safe_rect(Vector2(root.size)), " Video ", title.video_rect(Vector2(root.size)),
			" Text ", title.label.get_global_rect(), " Zahnrad ", title.gear.get_global_rect())
		title = await open_title(false)
		await wait(3.5)
		await snap("titel_%s_schleife" % f[0])
		print("  ", f[0], " Text alpha ", title.label.modulate.a, " Schrift ", title.label.get_theme_font_size("font_size"))
	quit()
