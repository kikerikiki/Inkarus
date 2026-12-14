extends SceneTree

## Lauf T8, B4: Bilder der Erklärkarte "Platte" (nur mit Fenster):
##   godot --path game --script res://../tools/dev/t8_card_shot.gd
## Ausgabe: docs/screenshots/t8/b4/platte_<breite>x<hoehe>.png (Karte im Raum) und platte_liste.png (breite Form).

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/t8/w/card-progress.save"
	gs.progress = {}
	gs.notes = {}
	var out := ProjectSettings.globalize_path("res://../docs/screenshots/t8/b4/")
	DirAccess.make_dir_recursive_absolute(out)
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	for sz: Vector2i in [Vector2i(360, 800), Vector2i(360, 640), Vector2i(540, 960), Vector2i(768, 1024)]:
		root.size = sz
		gs.notes = {}
		gs.progress = {}
		cls.next_level_path = "res://levels/rooms/w01_04_01.txt"
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		for i in 90:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png("%splatte_%dx%d.png" % [out, sz.x, sz.y])
		print("Bild ", sz)
	# breite Form (Notizen-Bildschirm)
	root.size = Vector2i(720, 400)
	var holder := ColorRect.new()
	holder.color = Color(0.97, 0.95, 0.9)
	holder.size = Vector2(720, 400)
	root.add_child(holder)
	var card: Control = (load("res://scripts/ui/note_card.gd") as GDScript).new("platte")
	card.position = Vector2(60, 30)
	holder.add_child(card)
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "platte_liste.png")
	print("Karte: ", (load("res://scripts/universally/notes.gd") as GDScript).text("platte"), " Höhe ", card.custom_minimum_size)
	quit(0)
