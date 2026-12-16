extends SceneTree

## Lauf N3, Strang B: Belegbilder und Messung der Heftseiten-Zeichnung im Raum (nur mit Fenster).
##   export APPDATA="C:\dev\Inkarus\build\n3\b\appdata"
##   godot --path game --script res://../tools/dev/n3_b_shot.gd -- <belege|messung|karte|notizen> [Ausgabeordner]
## belege:  Räume von Level 1, 4, 8, 12, 13 auf 9:16 (1080 x 1920) und 9:19,5 (1179 x 2556).
## messung: ALLE Räume von Welt 1 auf beiden Formaten, je mit und ohne Zeichnung gerendert
##          (Ordner out/messung/*.png + messung.json); ausgewertet von tools/dev/n3_b_messung.py.
## Gerendert wird in einem SubViewport in voller Größe (das Fenster ist kleiner als der Bildschirm),
## mit demselben Stretch wie das Spiel (Breite 720, Höhe nach Seitenverhältnis).
const ASPECTS := [["9x16", Vector2i(1080, 1920)], ["9x195", Vector2i(1179, 2556)]]
const BELEGE := [["w01_01", 0], ["w01_04", 0], ["w01_08", 0], ["w01_12", 0], ["w01_12", 4], ["w01_13", 0], ["w01_13", 2]]

var gs: Node
var out := ""

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func progress() -> void:
	gs.progress = {}
	gs.notes = {}
	gs.pages = {}
	gs.map_pos = {}
	for i in range(1, 13):
		gs.complete_level("w01_%02d" % i, i % 3 != 0, i % 2 == 1)
	gs.secrets = {}
	gs.mark_secret(1)
	gs.settings["reduce_motion"] = true
	var notes: GDScript = load("res://scripts/universally/notes.gd")
	for id in notes.ids():
		gs.notes[id] = true

## Rendert Raum `room` von `id` in einem SubViewport. Gibt {image, node, view} zurück.
func open_room(id: String, room: int, px: Vector2i) -> Dictionary:
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	gs.save_run(id, room, true, false)
	cls.next_level_path = cat.path_for(id)
	var sv := SubViewport.new()
	sv.size = px
	var base_h := int(round(720.0 * px.y / px.x))
	sv.size_2d_override = Vector2i(720, base_h)
	sv.size_2d_override_stretch = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var scene: Node = load("res://scenes/puzzle/puzzle_level.tscn").instantiate()
	sv.add_child(scene)
	await wait(1.6)
	scene.hud.set_tip("")
	scene.hud.card_box.visible = false      # Erklärkarte des Raums deckt sonst Teile der Zeichnung zu
	await wait(0.4)
	return {"sv": sv, "scene": scene, "view": Vector2(720, base_h)}

func grab(sv: SubViewport) -> Image:
	await RenderingServer.frame_post_draw
	return sv.get_texture().get_image()

func close_room(d: Dictionary) -> void:
	(d["sv"] as SubViewport).queue_free()
	await process_frame
	await process_frame

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0]
	out = ProjectSettings.globalize_path(args[1] if args.size() > 1 else "res://../docs/screenshots/n3/b/")
	if not out.ends_with("/"):
		out += "/"
	DirAccess.make_dir_recursive_absolute(out)
	gs = root.get_node("GameState")
	gs.save_path = "user://n3-b-shot.save"
	match mode:
		"belege":
			for a: Array in ASPECTS:
				for b: Array in BELEGE:
					progress()
					var d := await open_room(b[0], int(b[1]), a[1])
					var img := await grab(d["sv"])
					img.save_png(out + "raum_%s_%02d_%s.png" % [b[0], int(b[1]) + 1, a[0]])
					print("Bild: ", b[0], " ", b[1], " ", a[0])
					await close_room(d)
		"messung":
			DirAccess.make_dir_recursive_absolute(out + "messung")
			var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")
			var rooms: Array = []
			for n in range(1, 14):
				var id := "w01_%02d" % n
				var count := 0
				while FileAccess.file_exists("res://levels/rooms/%s_%02d.txt" % [id, count + 1]):
					count += 1
				for r in count:
					rooms.append([id, r])
			var info: Array = []
			for a: Array in ASPECTS:
				for rr: Array in rooms:
					progress()
					var d := await open_room(rr[0], int(rr[1]), a[1])
					var scene: Node = d["scene"]
					var bd: Node = scene.backdrop
					var tag := "%s_%02d_%s" % [rr[0], int(rr[1]) + 1, a[0]]
					var has: bool = bd.drawing != null
					var inl: Node = scene.rooms[scene.room_index].get_node_or_null("SheetDrawing")
					var img_a := await grab(d["sv"])
					img_a.save_png(out + "messung/%s_mit.png" % tag)
					if bd.drawing != null:
						bd.drawing.visible = false
					if inl != null:
						inl.visible = false
					await process_frame
					var img_b := await grab(d["sv"])
					img_b.save_png(out + "messung/%s_ohne.png" % tag)
					var view: Vector2 = d["view"]
					var fit := "cover_top" if rr[0] == "w01_12" else "cover"
					var sr: Rect2 = (load("res://scripts/puzzle/sheet_drawing.gd") as GDScript).call("screen_rect", view, fit)
					var room: Node = scene.rooms[scene.room_index]
					var fr := Rect2(scene.to_screen(room.grid.cell_top_left(Vector2i.ZERO)),
						Vector2(room.data.cols, room.data.rows) * 72.0 * room.zoom)
					info.append({"tag": tag, "id": rr[0], "room": int(rr[1]) + 1, "aspect": a[0], "view": [view.x, view.y],
						"px": [a[1].x, a[1].y], "drawing_rect": [sr.position.x, sr.position.y, sr.size.x, sr.size.y],
						"field": [fr.position.x, fr.position.y, fr.size.x, fr.size.y], "has_layer": has, "inline": inl != null,
						"page": int(rr[0].substr(4)), "cols": room.data.cols, "rows": room.data.rows})
					print("gemessen: ", tag)
					await close_room(d)
			var f := FileAccess.open(out + "messung/messung.json", FileAccess.WRITE)
			f.store_string(JSON.stringify(info, "\t"))
			f.close()
	quit(0)
