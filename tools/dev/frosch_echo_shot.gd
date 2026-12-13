extends SceneTree

## Lauf S2, A4: Bilder der Echos (Frosch-Inky und seine Echos in jedem Zustand) aus der echten Level-Szene.
## Braucht ein Fenster:
##   export APPDATA="C:\dev\Inkarus\build\s2\appdata_b"
##   godot --path game --script res://../tools/dev/frosch_echo_shot.gd -- --skin=frosch --welt=1 --satz=a --out=PFAD
## --satz=a: Lache, Wachsen, steht nass, nass (Welt 4: Regenform), Trocknen, trocken
## --satz=b: Zerfließen (3 Bilder), altes Echo (Welt 5), Verlaufen (Regen, 3 Bilder)
## --skin=ID  Skin fuer Inky und die Echos; --zoom=N (Standard 1.5); --spiegeln (Echos schauen nach links).

const ROOM := "# name: S2\n# par: 1\n# ink: 3\n##########\n#........#\n#........#\n#S......E#\n##########\n"
const FOOT := Vector2(45, 700)
var gs: Node
var cls: GDScript
var skin := "frosch"
var world := 1
var zoom := 1.35
var satz := "a"
var out_path := ""
var mirror := false
var ES: GDScript
var FE: GDScript
var SS: GDScript
var RA: GDScript

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/s2-b-progress.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	load("res://scripts/universally/skins.gd").set("all_free", true)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	ES = load("res://scripts/puzzle/echo_sprite.gd")
	if ResourceLoader.exists("res://scripts/puzzle/frosch_echo.gd"):
		FE = load("res://scripts/puzzle/frosch_echo.gd")   # fehlt im Stand vor S2 (Vorher-Bilder)
	SS = load("res://scripts/puzzle/strip_sprite.gd")
	RA = load("res://scripts/puzzle/rain_art.gd")
	root.size = Vector2i(720, 1280)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--skin="): skin = a.substr(7)
		elif a.begins_with("--welt="): world = int(a.substr(7))
		elif a.begins_with("--zoom="): zoom = float(a.substr(7))
		elif a.begins_with("--satz="): satz = a.substr(7)
		elif a.begins_with("--out="): out_path = a.substr(6)
		elif a == "--spiegeln": mirror = true
	gs.settings["skin"] = skin
	var path := ProjectSettings.globalize_path("res://../build/s2-b-room.txt")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(ROOM)
	f.close()
	cls.set("theme_override_world", world)
	cls.set("next_level_path", path)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(1.2).timeout
	var scene: Node = current_scene
	scene.hud.visible = false
	scene.world.scale = Vector2(zoom, zoom)
	var room: Node2D = scene.current_room()
	var spr: AnimatedSprite2D = scene.player_sprite
	scene.world.position += FOOT - spr.to_global(Vector2(0, 46))
	var facing := -1 if mirror else 1
	var cells := [Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(6, 3), Vector2i(7, 3)]
	var made: Array = []
	if satz == "a":
		var specs := [["spawn", 1], ["spawn", 2], ["spawn", 3], ["wet", 0], ["drying", 2], ["dry", 0]]
		for i in 6:
			made.append(_echo(room, cells[i], facing, specs[i][0], specs[i][1]))
	else:
		var specs2 := [["dissolve", 0], ["dissolve", 2], ["dissolve", 3], ["old", 0], ["rainwet", 0], ["wash", 1]]
		for i in 6:
			made.append(_echo(room, cells[i], facing, specs2[i][0], specs2[i][1]))
	await create_timer(0.5).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var r := Rect2i(0, int(FOOT.y - 150 * zoom), 720, int(190 * zoom))
	var tile := img.get_region(r)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_path).get_base_dir())
	tile.save_png(ProjectSettings.globalize_path(out_path))
	quit(0)

func _echo(room: Node2D, cell: Vector2i, facing: int, kind: String, frame: int) -> Node:
	if kind == "wash":
		var fx = SS.make(FE.strip("echo_verlaeuft") if FE != null else "echo_verlaeuft", room.grid.cell_center(cell))
		fx.scale.x = float(facing)
		fx.modulate = RA.wash_tone()
		fx.still(frame)
		room._objects.add_child(fx)
		return fx
	var e = ES.make(facing)
	e.position = room.grid.cell_center(cell)
	room._objects.add_child(e)
	e.settle(false)
	match kind:
		"dry":
			pass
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
	return e

func _freeze(e: Node, anim: StringName, frame: int) -> void:
	e.fig.animation = anim
	e.fig.stop()
	e.fig.frame = frame
	e.fig.speed_scale = 0.0
	e.set_process(false)
	e.drops.visible = false
