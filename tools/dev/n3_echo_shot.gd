extends SceneTree

## Lauf N3, Strang C (Teil 5): Belegbild der Echos im Stil des Skins. Braucht ein Fenster:
##   export APPDATA="C:\dev\Inkarus\build\n3\c\appdata"
##   godot --path game --script res://../tools/dev/n3_echo_shot.gd -- --out=PFAD [--skin=ID ...] [--welt=1] [--satz=a|b] [--zoom=1.35]
## Je Skin eine Reihe aus der echten Level-Szene: Inky und daneben
##   satz a: Echo im Wachsen (Bild 3), frisch (steht nass), beim Trocknen (Bild 2), eingetrocknet, beim Zerfließen
##   satz b: wie a, aber altes Echo (Welt 5), Regenform (Welt 4) und Zerfließen statt Wachsen
## Ohne --skin alle Skins; die Reihen werden zu einem Bild zusammengesetzt (zwei Spalten).

const ROOM := "# name: N3\n# par: 1\n# ink: 3\n##########\n#........#\n#........#\n#S......E#\n##########\n"
const FOOT := Vector2(45, 700)
var gs: Node
var cls: GDScript
var world := 1
var zoom := 1.35
var satz := "a"
var out_path := ""
var ids: Array = []
var ES: GDScript
var SK: GDScript

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n3-c-progress.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	SK = load("res://scripts/universally/skins.gd")
	SK.set("all_free", true)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	ES = load("res://scripts/puzzle/echo_sprite.gd")
	root.size = Vector2i(720, 1280)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--skin="): ids.append(a.substr(7))
		elif a.begins_with("--welt="): world = int(a.substr(7))
		elif a.begins_with("--zoom="): zoom = float(a.substr(7))
		elif a.begins_with("--satz="): satz = a.substr(7)
		elif a.begins_with("--out="): out_path = a.substr(6)
	if ids.is_empty():
		for s: Dictionary in SK.all():
			ids.append(str(s["id"]))
	var path := ProjectSettings.globalize_path("res://../build/n3-c-room.txt")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(ROOM)
	f.close()
	var tiles: Array[Image] = []
	for id: String in ids:
		gs.settings["skin"] = id
		cls.set("theme_override_world", world)
		cls.set("next_level_path", path)
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await create_timer(1.0).timeout
		tiles.append(await _row(id))
	var cols := 2 if tiles.size() > 1 else 1
	var rows := int(ceil(float(tiles.size()) / cols))
	var tw := tiles[0].get_width()
	var th := tiles[0].get_height()
	var sheet := Image.create(tw * cols, th * rows, false, Image.FORMAT_RGBA8)
	sheet.fill(Color.WHITE)
	for i in tiles.size():
		sheet.blit_rect(tiles[i], Rect2i(0, 0, tw, th), Vector2i((i % cols) * tw, (i / cols) * th))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_path).get_base_dir())
	sheet.save_png(ProjectSettings.globalize_path(out_path))
	quit(0)

func _row(id: String) -> Image:
	var scene: Node = current_scene
	scene.hud.visible = false
	scene.world.scale = Vector2(zoom, zoom)
	var room: Node2D = scene.current_room()
	var spr: AnimatedSprite2D = scene.player_sprite
	scene.world.position += FOOT - spr.to_global(Vector2(0, 46))
	var cells := [Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(6, 3), Vector2i(7, 3)]
	var specs: Array
	if satz == "a":
		specs = [["spawn", 2], ["wet", 0], ["drying", 2], ["dry", 0], ["dissolve", 2]]
	else:
		specs = [["old", 0], ["rainwet", 0], ["dissolve", 0], ["dissolve", 3]]
	for i in specs.size():
		_echo(room, cells[i], specs[i][0], specs[i][1])
	await create_timer(0.4).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var r := Rect2i(0, int(FOOT.y - 150 * zoom), 720, int(190 * zoom))
	var t := img.get_region(r)
	t.convert(Image.FORMAT_RGBA8)
	return t

func _echo(room: Node2D, cell: Vector2i, kind: String, frame: int) -> void:
	var e = ES.make(1)
	e.position = room.grid.cell_center(cell)
	room._objects.add_child(e)
	e.settle(false)
	match kind:
		"wet":
			e.settle(true)
			e.set_drops(2)
		"rainwet":
			e.set_rain(2)
			e.settle(true)
			e.set_drops(1)
		"old":
			e.set_old(true)
		"spawn":
			_freeze(e, ES.A_SPAWN, frame)
		"drying":
			_freeze(e, ES.A_DRYING, frame)
		"dissolve":
			_freeze(e, ES.A_DISSOLVE, frame)

func _freeze(e: Node, anim: StringName, frame: int) -> void:
	e.fig.animation = anim
	e.fig.stop()
	e.fig.frame = frame
	e.fig.speed_scale = 0.0
	e.set_process(false)
	e.drops.visible = false
