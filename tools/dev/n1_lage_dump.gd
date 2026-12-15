extends SceneTree

## Lauf N1, Strang H: schreibt für die Lage-Rechnung (tools/dev/n1_heftseiten_lage.py) die Mitten der
## Kleckse und die Eckpunkte alles Sichtbaren je Level von Welt 1 (vier Punkte je Rechteck) für die
## Breiten 720 (9:16 und 9:22) und 960 (3:4).
##   export APPDATA="C:\dev\Inkarus\build\n1\h\appdata"
##   godot --headless --path game --script res://../tools/dev/n1_lage_dump.gd -- <Ausgabedatei.json>

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "res://../build/n1/h/lage_dump.json"
	var WM: GDScript = load("res://scripts/ui/world_map.gd")
	var LC: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/n1-h-lage.save"
	gs.progress = {}
	var result := {"path": Array(LC.path_ids(1)), "bonus": LC.bonus_of(1), "views": {}}
	for w: float in [720.0, 960.0]:
		var canvas = WM.MapCanvas.new()
		root.add_child(canvas)
		canvas.setup(1, Vector2(w, 1280.0), Vector4(52, 54, 14, 14))
		var ids: Array = Array(canvas.ids)
		if canvas.bonus_id != "":
			ids.append(canvas.bonus_id)
		var entry := {}
		for id: String in ids:
			var pts: Array = []
			for v: Vector2 in canvas.content_points(id):
				pts.append([v.x, v.y])
			var p: Vector2 = canvas.points[id]
			entry[id] = {"center": [p.x, p.y], "content": pts}
		result["views"][str(int(w))] = entry
		canvas.queue_free()
		await process_frame
	var abs_path := ProjectSettings.globalize_path(out_path)
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	var f := FileAccess.open(abs_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(result))
	f.close()
	print("geschrieben: ", abs_path)
	quit(0)
