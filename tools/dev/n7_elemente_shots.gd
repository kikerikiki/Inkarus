extends SceneTree

## Lauf N7, Strang E: Bilder aller Elemente OHNE neues Bild (Beleg fuer docs/screenshots/n7/e/elemente_ohne_bild.md).
## Ein Lauf, ein Fenster, alle Bilder:
##   export APPDATA="C:\dev\Inkarus\build\n7\e\appdata" INKARUS_LANG=de
##   godot --path game --script res://../tools/dev/n7_elemente_shots.gd -- [--out=docs/screenshots/n7/e/ohne_bild]
##   danach: git checkout -- game/default_bus_layout.tres
## Je Element ein Ausschnitt (4 x 4 Zellen um die Zelle, 1080 x 1920 Aufloesung) in einem echten Raum, wo es
## einen gibt, sonst in einem kleinen Probe-Raum aus dieser Datei (Welt 1). Dazu Sammelblaetter `blatt_NN.png`.
## Der Boden ist noch der alte (der neue aus Strang R kommt erst nach dem Zusammenfuehren).

## [Datei, Zeichen, Welt (0 = eigene des Raums), Raum oder "probe", Name]
const ITEMS := [
	["x_radiergummi", "x", 0, "w01_06_01", "Radiergummi x"],
	["o_platzierungspunkt", "o", 0, "w01_09_01", "Platzierungspunkt o"],
	["i_tintenfass", "i", 0, "w01_11_01", "Tintenfass i"],
	["r_rift", "R", 0, "w01_10_01", "Rift R"],
	["n_sticky_note", "N", 0, "w01_10_02", "Sticky Note N"],
	["k_tintenfresser", "k", 0, "w01_11_02", "Tintenfresser k"],
	["x_geheimer_ausgang_w1", "X", 0, "w01_07_03", "Geheimer Ausgang X (Welt 1)"],
	["x_geheimer_ausgang_w3", "X", 0, "w03_11_03", "Geheimer Ausgang X (Welt 3)"],
	["tuer_w1", "D", 0, "w01_04_01", "Tuer D (Welt 1)"],
	["tuer2_w1", "F", 0, "w01_13_03", "Tuer F (Welt 1)"],
	["tuer_w2", "D", 0, "w02_02_02", "Tuer D (Welt 2)"],
	["tuer_w4", "D", 0, "w04_03_02", "Tuer D (Welt 4)"],
	["tuer_w5", "D", 0, "w05_01_03", "Tuer D (Welt 5)"],
	["leiter_w1", "H", 0, "w01_07_01", "Leiter H (Welt 1)"],
	["leiter_w2", "H", 0, "w02_01_03", "Leiter H (Welt 2)"],
	["leiter_w4", "H", 0, "w04_10_02", "Leiter H (Welt 4)"],
	["leiter_w5", "H", 0, "w05_10_01", "Leiter H (Welt 5)"],
	["lichtfalle_w1", "L", 1, "probe", "Lichtfalle L ausserhalb Welt 3 (Probe-Raum Welt 1)"],
	["papier_w1", "p", 1, "probe", "duennes Papier p ausserhalb Welt 3 (Probe-Raum Welt 1)"],
	["sand_w2", "a", 0, "w02_01_01", "Sand a"],
	["brocken_w2", "O", 0, "w02_02_01", "Brocken O"],
	["rissige_wand_w2", "%", 0, "w02_02_02", "Rissige Wand %"],
	["glut_w2", "g", 0, "w02_06_01", "Glut g"],
	["frosch_links_w3", "(", 0, "w03_06_02", "Frosch ( (schleudert links)"],
	["frosch_rechts_w3", ")", 0, "w03_05_01", "Frosch ) (schleudert rechts)"],
	["wolke_w4", "K", 0, "w04_09_01", "Wolke K"],
	["stopper_w4", "I", 0, "w04_10_01", "Wolken-Stopper I"],
	["weichpapier_w4", "u", 0, "w04_05_01", "Weichpapier u"],
	["loeschblatt_w4", "v", 0, "w04_08_01", "Loeschblatt v"],
	["lampe_w5", "l", 0, "w05_05_01", "Lampe l (Welt 5: Laterne)"],
	["presse_w5", "z", 0, "w05_09_01", "Presse z"],
	["pinselpunkt_w5", "e", 0, "w05_01_01", "Pinselpunkt e"],
	["pinselpunkt_links_w5", "w", 0, "w05_03_02", "Pinselpunkt w"],
	["pinselpunkt_hoch_w5", "n", 0, "w05_02_01", "Pinselpunkt n"],
	["bambus_w5", "Y", 0, "w05_08_01", "Bambus Y"],
	["altes_echo_w5", "A", 0, "w05_02_02", "Altes Echo A"],
	# ohne echten Raum: Probe-Raeume (Welt 1)
	["tintensauger", "V", 1, "probe", "Tintensauger V"],
	["kaffeefleck", "c", 1, "probe", "Kaffeefleck c"],
	["foerderband", "[", 1, "probe", "Foerderband [ ]"],
	["sperrzone", "f", 1, "probe", "Sperrzone f"],
	["zahnrad", "G", 1, "probe", "Zahnrad G"],
	["zahnluecke", "j", 1, "probe", "Zahnluecke j"],
	["magnet", "m", 1, "probe", "Magnet m"],
	["redacted", "h", 1, "probe", "Redacted h"],
	["klebestreifen", "t", 1, "probe", "Klebestreifen t"],
]

const CS := 72.0
const CROP := 4.0            # Zellen je Seite des Ausschnitts
const SHEET_COLS := 4
const SHEET_ROWS := 3

var scene: Node
var out := "res://../docs/screenshots/n7/e/ohne_bild"
var size := Vector2i(1080, 1920)
var crops: Array = []

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func settle() -> void:
	for i in 600:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			break
	await wait(0.5)

func probe_text(ch: String) -> String:
	# Zeile 4 immer 9 Zeichen breit; das Foerderband braucht das Paar `[]`
	var mid := "[]" if ch == "[" else ch + "."
	return "#########\n#.......#\n#.......#\n#S.%s..E#\n#########\n" % mid

func room_text(path: String) -> String:
	return FileAccess.get_file_as_string(path)

func find_cell(text: String, ch: String) -> Vector2i:
	var y := 0
	for line in text.split("\n"):
		if line == "" or line.begins_with("# "):
			continue
		var x := line.find(ch)
		if x >= 0:
			return Vector2i(x, y)
		y += 1
	return Vector2i(-1, -1)

func _run() -> void:
	await process_frame
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/n7/e/shot.save"
	gs.progress = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	root.size = size
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var k := float(size.x) / 720.0
	var probe_dir := "res://../build/n7/e/raeume/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(probe_dir))
	for it: Array in ITEMS:
		var name: String = it[0]
		var ch: String = it[1]
		var world: int = it[2]
		var src: String = it[3]
		var path: String
		var text: String
		if src == "probe":
			path = probe_dir + "probe_" + name + ".txt"
			var body := probe_text(ch)
			var f := FileAccess.open(path, FileAccess.WRITE)
			f.store_string("# name: Probe\n# par: 0\n# ink: 2\n" + body)
			f.close()
			text = body
		else:
			path = "res://levels/rooms/%s.txt" % src
			text = room_text(path)
		var cell := find_cell(text, ch)
		if cell.x < 0:
			printerr("Zeichen ", ch, " fehlt in ", src)
			continue
		if world == 0:
			world = int(src.substr(1, 2))
		gs.notes = {}
		cls.set("theme_override_world", world)
		cls.set("next_level_path", path)
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await wait(1.0)
		scene = current_scene
		scene.hud.hide_notes()
		await settle()
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var rm: Node2D = scene.current_room()
		var c: Vector2 = rm.get_global_transform() * rm.grid.cell_center(cell) * k
		var half := CROP * 0.5 * CS * k
		var r := Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0)
		r.position.x = clampf(r.position.x, 0.0, float(size.x) - r.size.x)
		r.position.y = clampf(r.position.y, 0.0, float(size.y) - r.size.y)
		var crop := img.get_region(Rect2i(r))
		crop.save_png("%s/%s.png" % [out, name])
		crops.append([name, crop])
		print("Bild ", name, " ", cell, " ", crop.get_size())
	# Sammelblaetter: je 4 x 3 Ausschnitte
	var per := SHEET_COLS * SHEET_ROWS
	var tile := int(CROP * CS * k)
	var sheet_no := 0
	var i := 0
	while i < crops.size():
		var sheet := Image.create(tile * SHEET_COLS, tile * SHEET_ROWS, false, Image.FORMAT_RGBA8)
		sheet.fill(Color.WHITE)
		for j in range(i, mini(i + per, crops.size())):
			var cc: Image = crops[j][1]
			cc.convert(Image.FORMAT_RGBA8)
			var n := j - i
			sheet.blit_rect(cc, Rect2i(Vector2i.ZERO, cc.get_size()), Vector2i((n % SHEET_COLS) * tile, (n / SHEET_COLS) * tile))
		sheet_no += 1
		sheet.save_png("%s/blatt_%02d.png" % [out, sheet_no])
		var names := []
		for j in range(i, mini(i + per, crops.size())):
			names.append(crops[j][0])
		print("Blatt ", sheet_no, ": ", ", ".join(names))
		i += per
	quit()
