extends SceneTree

## Bilder zur Geschichte (Lauf B, Teil 3): Reiter „Geschichte“ mit den Fetzen
## von Welt 3 und 4 (unten die Knöpfe der gesehenen Bildfolgen), die Bildfolge `welt3` (drei Platzhalter) und das neue
## dritte Bild von `welt2`. Nur mit Fenster:
##   godot --path game --script res://../tools/dev/story_shot.gd
## Ergebnis: build/story/<name>.png (danach verkleinert nach
## docs/screenshots/lauf_b/).

const OUT := "res://../build/story/"

func _init() -> void:
	_run()

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")

func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.size = Vector2i(540, 1200)
	var gs := root.get_node("GameState")
	gs.save_path = "res://../build/story-shot.save"
	gs.progress = {}
	gs.notes = {}
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	for w in range(1, catalog.WORLD_COUNT + 1):
		for id: String in catalog.ids_for_world(w):
			gs.complete_level(id, false, true)
	for seq: String in ["intro", "welt1", "welt2", "welt3"]:
		gs.mark_note("seq:" + seq)
	(load("res://scripts/ui/title_screen.gd") as GDScript).set("intro_played", true)
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(0.6).timeout
	var panel_cls: GDScript = load("res://scripts/ui/notes_panel.gd")
	var p: Control = panel_cls.new()
	p.tab = "geschichte"
	p.z_index = 20
	current_scene.add_child(p)
	await create_timer(0.4).timeout
	for w in [3, 4]:
		var page: Control = p.find_child("Page%d" % w, true, false)
		var scroll: ScrollContainer = null
		var n: Node = page.get_parent() if page != null else null
		while n != null and scroll == null:
			if n is ScrollContainer:
				scroll = n
			n = n.get_parent()
		if scroll != null:
			scroll.ensure_control_visible(page)
			scroll.scroll_vertical = int(page.position.y) - 10
		await create_timer(0.3).timeout
		await snap("geschichte_welt%d" % w)
	p.queue_free()
	await process_frame
	for spec: Array in [["welt3", 3], ["welt2", 3]]:
		var seq: Control = (load("res://scripts/ui/story_sequence.gd") as GDScript).new()
		seq.sequence = spec[0]
		seq.z_index = 50
		current_scene.add_child(seq)
		await create_timer(0.8).timeout
		for i in range(1, int(spec[1]) + 1):
			if spec[0] == "welt2" and i < 3:
				seq.advance()
				await create_timer(0.8).timeout
				continue
			await snap("%s_%02d" % [spec[0], i])
			seq.advance()
			await create_timer(0.8).timeout
		if is_instance_valid(seq):
			seq.queue_free()
		await process_frame
	quit(0)
