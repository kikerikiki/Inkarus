extends SceneTree

## Lauf N7, Strang E: Belegbilder der Elemente (braucht ein Fenster):
##   export APPDATA="C:\dev\Inkarus\build\n7\e\appdata" INKARUS_LANG=de
##   godot --path game --script res://../tools/dev/n7_e_shot.gd -- [--out=docs/screenshots/n7/e] [--raum=w03_11_01,...]
## Ohne --raum: die Räume der Referenz (w03_11_01, w03_12_05, w03_09_02, w03_04_02) und je Welt ein Raum
## mit vielen Elementen. Bilder 1080 x 1920, Startzustand des Raums.

const DEFAULT_ROOMS := ["w03_11_01", "w03_12_05", "w03_09_02", "w03_04_02",
	"w01_08_02", "w02_10_03", "w03_11_02", "w04_06_03", "w05_07_02", "w04_10_02", "w05_06_01"]

var scene: Node
var out := "res://../docs/screenshots/n7/e"
var rooms: Array = DEFAULT_ROOMS.duplicate()
var size := Vector2i(1080, 1920)

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func settle() -> void:
	for i in 600:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			break
	await wait(0.6)

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("%s/%s.png" % [out, name])
	print("Bild ", name, " ", img.get_size())

func _run() -> void:
	await process_frame
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--raum="):
			rooms = Array(a.substr(7).split(","))
		elif a.begins_with("--size="):
			var p := a.substr(7).split("x")
			size = Vector2i(int(p[0]), int(p[1]))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/n7/e/shot.save"
	gs.progress = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	root.size = size
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	for rid: String in rooms:
		gs.notes = {}
		cls.set("theme_override_world", int(rid.substr(1, 2)))
		cls.set("next_level_path", "res://levels/rooms/%s.txt" % rid)
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await wait(1.0)
		scene = current_scene
		scene.hud.hide_notes()
		await settle()
		await shot(rid)
	quit()
