extends SceneTree

## Lauf S2, B3: Bilder der Anzeige über nassem Echo (nur mit Fenster).
##   godot --path game --script res://../tools/dev/regen_anzeige_shot.gd -- <ordner> [<raum> ...]
## Ordner: docs/screenshots/s2/b3/<ordner>-Dateisuffix; je Raum entstehen die Lagen aus POSES
## als <raum>_<suffix>.png (Suffix = erstes Argument nach `--`: vorher oder nachher).
## Inky steht auf, neben oder unter dem nassen Echo (künstlich gestellt, nur Darstellung).

const OUT := "res://../docs/screenshots/s2/b3/"
const ROOMS := "res://levels/rooms/"
## Raum -> [[Name, Echo-Zelle, Inky-Zelle, Restzähler], ...]
const POSES := {
	"w04_08_02": [["", Vector2i(4, 4), Vector2i(4, 3), 3], ["neben", Vector2i(4, 4), Vector2i(3, 4), 2]],
	"w04_12_01": [["", Vector2i(3, 3), Vector2i(3, 2), 3], ["neben", Vector2i(3, 3), Vector2i(2, 3), 2],
		["zwei", Vector2i(3, 3), Vector2i(3, 2), 3, Vector2i(4, 3)]],
	"w04_12_02": [["", Vector2i(4, 3), Vector2i(4, 2), 3], ["unten", Vector2i(4, 2), Vector2i(4, 1), 1]],
}

var gs: Node
var cls: GDScript
var suffix := "vorher"

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/s2-shot-progress.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	(load("res://scripts/universally/skins.gd") as GDScript).set("all_free", true)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(720, 1280)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		suffix = args[0]
	var rest: Array = []
	for a: String in args.slice(1):
		if a.begins_with("skin="):
			gs.settings["skin"] = a.substr(5)
			suffix += "_" + a.substr(5)
		else:
			rest.append(a)
	var ids: Array = rest if not rest.is_empty() else POSES.keys()
	for id: String in ids:
		for p: Array in POSES[id]:
			await shoot(id, p)
	quit(0)

func shoot(id: String, p: Array) -> void:
	cls.set("theme_override_world", 4)
	cls.set("next_level_path", ROOMS + id + ".txt")
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(0.8).timeout
	var s: Node = current_scene
	s.hud.hide_notes()
	s.state.wet[p[1]] = p[3]
	if p.size() > 4:
		s.state.wet[p[4]] = 2
	s.state.player = p[2]
	s._place_player()
	s.sync_board()
	s.current_room().sync_objects(s.state, false)
	await create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var name: String = id + ("_" + p[0] if p[0] != "" else "") + "_" + suffix
	img.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	# Ausschnitt um das Echo
	var c: Vector2 = s.cell_screen(p[1])
	var half: float = 150.0 * s.zoom
	var crop := Rect2i(Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	img.get_region(crop).save_png(ProjectSettings.globalize_path(OUT + name + "_nah.png"))
	print("Bild: ", name)
