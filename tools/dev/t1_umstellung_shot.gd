extends SceneTree

## Bilder zu T1.0 „Umstellung auf fünf Welten“ (nur mit Fenster):
##   godot --path game --script res://../tools/dev/t1_umstellung_shot.gd
## Weltkarte mit fünf Welten (Welt 4 ohne Level und mit den drei Pilot-Leveln,
## 20:9 und 16:9), Levelauswahl von Welt 4 und Welt 5, ein Testraum im Thema
## von Welt 4. Hat Welt 4 keine eigenen Level, stellt das Werkzeug ihr die
## Pilot-Level in den Katalog (nur im Speicher), wie worlds_test.
## Ergebnis: docs/screenshots/t1/umstellung_<name>.png, halbe Größe.

const DOC := "res://../docs/screenshots/t1/"
const PILOT := [1, 5, 9]

var gs: Node
var catalog: GDScript
var real_ids := PackedStringArray()

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_LANCZOS)
	img.save_png(DOC + "umstellung_" + name + ".png")
	print("Bild: ", name)

func set_pilot(on: bool) -> void:
	var ids := PackedStringArray(real_ids)
	if on and catalog.ids_for_world(4).is_empty():
		for n: int in PILOT:
			var id := "w04_%02d" % n
			ids.append(id)
			catalog._meta[id] = {"name": "Pilot %d" % n, "type": "normal"}
		ids.sort()
	catalog._cache = ids

func solve_world(w: int) -> void:
	for id: String in catalog.ids_for_world(w):
		gs.progress[id] = {"done": true, "thrifty": true, "drop": true}

func open_map(overview: bool) -> Node:
	load("res://scripts/ui/world_map.gd").set("open_overview", overview)
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(1.6)
	return current_scene

func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/t1-umstellung-shot.save"
	gs.progress = {}
	gs.secrets = {}
	gs.notes = {}
	gs.map_pos = {}
	catalog = load("res://scripts/puzzle/level_catalog.gd")
	real_ids = PackedStringArray(catalog.all_ids())
	root.size = Vector2i(540, 1200)
	await wait(0.3)

	# Weltkarte, Welt 4 so, wie sie ist (ohne Level: „noch nicht gebaut“)
	set_pilot(false)
	solve_world(1)
	solve_world(2)
	solve_world(3)
	var map: Node = await open_map(true)
	await snap("weltkarte_welt4_ohne_level")
	map._on_world_tapped(4)
	await wait(0.3)
	await snap("weltkarte_welt4_ohne_level_tipp")
	# Am Anfang des Spiels: nur Welt 1 offen
	gs.progress = {}
	await open_map(true)
	await snap("weltkarte_anfang")

	# Mit den drei Pilot-Leveln
	set_pilot(true)
	solve_world(1)
	solve_world(2)
	solve_world(3)
	gs.progress["w04_01"] = {"done": true, "thrifty": true, "drop": false}
	await open_map(true)
	await snap("weltkarte_welt4_pilot")
	root.size = Vector2i(540, 960)
	await wait(0.3)
	await open_map(true)
	await snap("weltkarte_welt4_pilot_16zu9")
	root.size = Vector2i(540, 1200)
	await wait(0.3)
	gs.map_pos = {"world": 4}
	map = await open_map(false)
	await snap("levelauswahl_welt4_pilot")
	gs.map_pos = {"world": 5, "level": "w05_01"}
	map = await open_map(false)
	await snap("levelauswahl_welt5")
	if map.get("scroll") is ScrollContainer:
		map.scroll.scroll_vertical = 0
		await wait(0.4)
		await snap("levelauswahl_welt5_oben")

	# Ein Testraum im Thema von Welt 4 und von Welt 5
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	for w in [4, 5]:
		gs.notes = {}
		cls.theme_override_world = w
		cls.next_level_path = "res://levels/test_elements.level"
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await wait(1.0)
		current_scene.hud.hide_notes()
		await wait(0.4)
		await snap("raum_thema_welt%d" % w)
	cls.theme_override_world = 0
	catalog._cache = real_ids
	quit(0)
