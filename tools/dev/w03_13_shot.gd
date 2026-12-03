extends SceneTree
## w03_13_01 (geparkte Welt „Schreibtisch“) im laufenden Spiel (Runde 6, Phase 5a, Punkt 5): Inky steht auf
## der Platte unter dem Schacht und holt das Echo zurück, auf dem der Block
## liegt. Bildfolgen (Ausschnitt Schacht, Frame für Frame nebeneinander):
##   build/shots/5a/w03_13_01_saugen.png   das Zurückholen
##   build/shots/5a/w03_13_01_weggehen.png der Schritt von der Platte
## Braucht ein Fenster.
##   godot --path game --script res://../tools/dev/w03_13_shot.gd

const OUT := "res://../build/shots/5a/"
var scene: Node

func _init() -> void:
	_run()

func _idle() -> void:
	for i in 600:
		await process_frame
		if not scene._busy:
			return

func _frame() -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var k := float(img.get_width()) / root.get_visible_rect().size.x
	var a: Vector2 = scene.cell_screen(Vector2i(3, 3)) * k
	var b: Vector2 = scene.cell_screen(Vector2i(6, 8)) * k
	var h: float = 36.0 * float(scene.zoom) * k
	return img.get_region(Rect2i(int(a.x - h), int(a.y - h), int(b.x - a.x + 2.0 * h), int(b.y - a.y + 2.0 * h)))

func _strip(name: String, count: int, every: int) -> void:
	var frames: Array = []
	for i in count:
		frames.append(await _frame())
		for j in every - 1:
			await process_frame
	var w: int = frames[0].get_width()
	var h: int = frames[0].get_height()
	var sheet := Image.create((w + 4) * count, h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.2, 0.2, 0.2))
	for i in count:
		sheet.blit_rect(frames[i], Rect2i(0, 0, w, h), Vector2i((w + 4) * i, 0))
	sheet.save_png(OUT + name + ".png")

func _say(what: String) -> void:
	print(what, ": player ", scene.state.player, " blocks ", scene.state.blocks.keys(),
		" statues ", scene.state.statues.keys(), " dead ", scene.state.dead)

func _run() -> void:
	await process_frame
	root.get_node("GameState").save_path = "res://../build/shot5a-progress.save"
	root.size = Vector2i(540, 960)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.next_level_path = "res://levels/_parked/schreibtisch/rooms/w03_13_01.txt"
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	await create_timer(0.5).timeout
	scene = current_scene
	scene.hud.hide_notes()
	var pre := [["t", Vector2i(4, 1)], ["m", 1], ["m", -1], ["m", -1], ["t", Vector2i(2, 7)], ["m", 1],
		["t", Vector2i(3, 7)], ["m", 1], ["m", 1]]
	for a: Array in pre:
		if a[0] == "t":
			scene.act_throw(a[1])
		else:
			scene.act_step(a[1])
		await _idle()
		_say(str(a))
	await create_timer(0.4).timeout
	# Inky steht auf der Platte (4,7); das Echo (4,5) trägt den Block (4,4).
	scene.act_suck(Vector2i(4, 5))
	await _strip("w03_13_01_saugen", 10, 3)
	await _idle()
	_say("nach dem Zurückholen")
	await create_timer(0.5).timeout
	(await _frame()).save_png(OUT + "w03_13_01_ruhe.png")
	scene.act_step(1)
	await _strip("w03_13_01_weggehen", 10, 2)
	await _idle()
	_say("nach dem Schritt")
	await create_timer(0.5).timeout
	(await _frame()).save_png(OUT + "w03_13_01_ende.png")
	quit(0)
