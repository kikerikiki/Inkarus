extends SceneTree

## Lauf N3, Strang C (Teil 6): Belegbild "Verblassen bei wenig Tinte" je Skin. Braucht ein Fenster:
##   export APPDATA="C:\dev\Inkarus\build\n3\c\appdata"
##   godot --path game --script res://../tools/dev/n3_blasse_shot.gd -- --out=PFAD [--skin=ID ...] [--welt=1] [--zoom=2.2] [--mit-echo]
## Je Skin eine Reihe aus der echten Level-Szene: Inky bei voller, halber und fast leerer Tinte
## (Budget 4, ausgegeben 0, 2, 4; die Blässe setzt der Raum selbst über Ink). Ein Echo steht jeweils daneben
## (--mit-echo), damit man den Unterschied sieht. Ohne --skin alle Skins (zwei Spalten).
## Zusätzlich schreibt das Skript die gemessene Deckkraft (Summe des Alphas, gegen volle Tinte) je Skin
## nach stdout, wenn --messen gesetzt ist (siehe n3_blasse_mess.gd).

const ROOM := "# name: N3\n# par: 1\n# ink: 4\n##########\n#........#\n#........#\n#S......E#\n##########\n"
const SPENT := [0, 2, 4]
var gs: Node
var cls: GDScript
var world := 1
var zoom := 2.2
var out_path := ""
var ids: Array = []
var with_echo := false
var SK: GDScript
var ES: GDScript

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
	ES = load("res://scripts/puzzle/echo_sprite.gd")
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(720, 1280)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--skin="): ids.append(a.substr(7))
		elif a.begins_with("--welt="): world = int(a.substr(7))
		elif a.begins_with("--zoom="): zoom = float(a.substr(7))
		elif a.begins_with("--out="): out_path = a.substr(6)
		elif a == "--mit-echo": with_echo = true
	if ids.is_empty():
		for s: Dictionary in SK.all():
			ids.append(str(s["id"]))
	var path := ProjectSettings.globalize_path("res://../build/n3-c-room-blasse.txt")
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

func _row(_id: String) -> Image:
	var scene: Node = current_scene
	scene.hud.visible = false
	scene.world.scale = Vector2(zoom, zoom)
	var spr: AnimatedSprite2D = scene.player_sprite
	var foot := Vector2(110, 560)
	scene.world.position += foot - spr.to_global(Vector2(0, 46))
	var tw := 190
	var th := 250
	var strip := Image.create(tw * SPENT.size(), th, false, Image.FORMAT_RGBA8)
	for i in SPENT.size():
		root.get_node("Ink").report(SPENT[i])
		await create_timer(0.45).timeout
		scene.play_anim("idle")
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var t := img.get_region(Rect2i(int(foot.x) - tw / 2, int(foot.y) - th + 70, tw, th))
		t.convert(Image.FORMAT_RGBA8)
		strip.blit_rect(t, Rect2i(0, 0, tw, th), Vector2i(i * tw, 0))
	return strip
