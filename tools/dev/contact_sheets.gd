extends SceneTree

## Kontaktbögen aller Räume im Startzustand (Runde 5, F4), nur mit Fenster:
##   godot --path game --script res://../tools/dev/contact_sheets.gd -- <marke>
## Pro Welt zwei Bögen (Level 1-7 und 8-13), ein Level pro Zeile, in der Größe
## eines Handys (360x800) aufgenommen und auf das Spielfeld zugeschnitten:
##   build/shots/rooms/<marke>_w<welt>_<a|b>.png
## Dazu jeder Raum einzeln unter build/shots/rooms/<marke>/<raum>.png.

const CROP := Rect2i(0, 150, 360, 520)
const SCALE := 0.6

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var mark := "vorher"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		mark = args[0]
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/sheet-progress.save"
	gs.progress = {}
	root.size = Vector2i(360, 800)
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var manifest_cls: GDScript = load("res://scripts/puzzle/level_manifest.gd")
	var level_script: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/shots/rooms/" + mark))
	var tw := int(CROP.size.x * SCALE)
	var th := int(CROP.size.y * SCALE)
	for w in range(1, catalog.WORLD_COUNT + 1):
		var ids: PackedStringArray = catalog.ids_for_world(w)
		for half in 2:
			var part: Array = []
			for id in ids:
				var n: int = catalog.number_of(id)
				if (half == 0 and n <= 7) or (half == 1 and n > 7):
					part.append(id)
			if part.is_empty():
				continue  # Welt im Bau: diese Hälfte hat noch kein Level
			var sheet := Image.create(tw * 5, th * part.size(), false, Image.FORMAT_RGBA8)
			sheet.fill(Color(0.2, 0.2, 0.2))
			for row in part.size():
				var id: String = part[row]
				var m = manifest_cls.load_from_file(catalog.path_for(id))
				for i in m.room_ids.size():
					# alle Karten gelten als gesehen: der Bogen zeigt den Raum, nicht die Karte
					gs.notes = {}
					for note_id in load("res://scripts/universally/notes.gd").ids():
						gs.notes[note_id] = true
					gs.save_run(id, i, true, false)
					level_script.next_level_path = catalog.path_for(id)
					change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
					await create_timer(0.9).timeout
					await RenderingServer.frame_post_draw
					var img := root.get_texture().get_image()
					img.convert(Image.FORMAT_RGBA8)
					var view := img.get_size()
					var k := float(view.x) / 360.0
					var crop := img.get_region(Rect2i(int(CROP.position.x * k), int(CROP.position.y * k),
						int(CROP.size.x * k), int(CROP.size.y * k)))
					crop.save_png("res://../build/shots/rooms/%s/%s.png" % [mark, m.room_ids[i]])
					crop.resize(tw, th, Image.INTERPOLATE_LANCZOS)
					sheet.blit_rect(crop, Rect2i(0, 0, tw, th), Vector2i(tw * i, th * row))
				gs.clear_run(id)
			var path := "res://../build/shots/rooms/%s_w%d_%s.png" % [mark, w, "a" if half == 0 else "b"]
			sheet.save_png(path)
			print("Bogen: ", path)
	quit(0)
