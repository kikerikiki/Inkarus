extends SceneTree

## Schlussbilder des Grafikpakets (nur mit Fenster):
##   godot --path game --script res://../tools/dev/grafik_shot.gd
## Ergebnis: build/grafik/<name>.png. Menüs macht menu_shot.gd.

const OUT := "res://../build/grafik/"
const DANGER := "##########\n#........#\n#........#\n#S......E#\n##.###.###\n##^#~#x###\n##########"
const PRESS := "##########\n#........#\n#S..z...E#\n##########"

var gs: Node
var cls: GDScript

func _init() -> void:
	_run()

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")

func level(path: String, index := 0, world := 0, note := false) -> void:
	gs.notes = {}
	cls.theme_override_world = world
	if path.ends_with(".level"):
		var id := path.get_file().get_basename()
		if index > 0:
			gs.save_run(id, index, true, false)
		else:
			gs.clear_run(id)
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(1.1).timeout
	if not note:
		current_scene.hud.hide_notes()
		await create_timer(0.4).timeout

func file(name: String, text: String) -> String:
	var p := OUT + name + ".txt"
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 1\n# ink: 2\n%s\n" % [name, text])
	f.close()
	return p

## Pfad eines Levels; was es im Spiel nicht mehr gibt, liegt in der
## geparkten Welt.
func level_path(id: String) -> String:
	var path := "res://levels/%s.level" % id
	if FileAccess.file_exists(path):
		return path
	return "res://levels/_parked/schreibtisch/%s.level" % id

func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/grafik-shot.save"
	gs.progress = {}
	gs.settings["skin"] = "schwarz"
	root.size = Vector2i(540, 1200)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	# Die w03-Level sind die der geparkten Welt „Schreibtisch“.
	for r in [["w01_12", 0], ["w02_12", 0], ["w03_12", 4], ["w01_13", 2], ["w01_08", 1], ["w02_10", 2], ["w03_10", 2], ["w02_08", 2], ["w03_11", 2], ["w03_05", 1]]:
		await level(level_path(r[0]), r[1])
		await snap("raum_%s_%d" % [r[0], r[1] + 1])
	for w in range(1, load("res://scripts/puzzle/level_catalog.gd").WORLD_COUNT + 1):
		if not ResourceLoader.exists("res://themes/world_%d.tres" % w):
			continue
		for i in 2:
			await level("res://levels/test_elements.level", i, w)
			await snap("objekte_w%d_%d" % [w, i + 1])
		await level(file("gefahren", DANGER), 0, w)
		await snap("gefahren_w%d" % w)
	await level(file("presse", PRESS), 0, 1)
	await snap("presse")
	for n in ["w01_05", "w02_04", "w03_05"]:
		await level(level_path(n), 0, 0, true)
		await snap("karte_%s" % n)
	var skins: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/skins.json"))["skins"]
	# Nur fürs Bild: alle Skins frei (die letzten Stile brauchen 130 und 150 Sterne).
	var skins_cls: GDScript = load("res://scripts/universally/skins.gd")
	for s: Dictionary in skins_cls.all():
		s["stars"] = 0
	for s in skins:
		gs.settings["skin"] = s["id"]
		await level("res://levels/w01_08.level", 1)
		await snap("skin_%s" % s["id"])
	gs.settings["skin"] = "schwarz"
	await level("res://levels/w01_08.level", 1)
	current_scene.wipe.cover(create_tween())
	await create_timer(0.2).timeout
	await snap("wisch")
	cls.theme_override_world = 0
	quit(0)
