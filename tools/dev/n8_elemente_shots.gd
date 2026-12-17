extends SceneTree

## Lauf N8, Strang E: Sammelblatt der neuen Elementbilder, jedes Element in seinem Raum (Ausschnitt 4 x 4 Zellen).
## Ein Lauf, ein Fenster, alle Bilder:
##   export APPDATA="C:\dev\Inkarus\build\n8\e\appdata" INKARUS_LANG=de
##   godot --path game --script res://../tools/dev/n8_elemente_shots.gd -- [--out=docs/screenshots/n8/e/sammelblatt]
##   danach: git checkout -- game/default_bus_layout.tres
## Je Element ein Ausschnitt (4 x 4 Zellen um die Zelle, 1080 x 1920 Aufloesung) in einem echten Raum, wo es
## einen gibt, sonst in einem kleinen Probe-Raum aus dieser Datei (Welt 1). Dazu Sammelblaetter `blatt_NN.png`.
## Aufruf: godot --path game --script res://../tools/dev/n8_elemente_shots.gd -- --out=<ABSOLUTER Pfad>
## Der Raumrand ist der aus N7 (Strang R baut ihn gleichzeitig um).

## [Datei, Zeichen, Welt (0 = eigene des Raums), Raum oder "probe", Name]
const ITEMS := [
	["w1_x_radiergummi", "x", 0, "w01_13_03", "Radiergummi x"],
	["w1_o_platzierungspunkt", "o", 0, "w01_09_02", "Platzierungspunkt o"],
	["w1_i_tintenfass", "i", 0, "w01_11_01", "Tintenfass i"],
	["w1_r_rift", "R", 0, "w01_12_01", "Rift R"],
	["w1_n_sticky_note", "N", 0, "w01_10_02", "Sticky Note N"],
	["w1_k_tintenfresser", "k", 0, "w01_11_02", "Tintenfresser k"],
	["w1_d_tuer", "D", 0, "w01_13_03", "Tuer D (Raute)"],
	["w1_f_tuer2", "F", 0, "w01_13_03", "Tuer F (Ring)"],
	["w1_h_leiter", "H", 0, "w01_07_02", "Leiter H"],
	["w2_a_sand", "a", 0, "w02_11_03", "Sand a"],
	["w2_o_brocken", "O", 0, "w02_02_02", "Brocken O"],
	["w2_p_rissige_wand", "%", 0, "w02_02_02", "Rissige Wand %"],
	["w2_g_glut", "g", 0, "w02_12_01", "Glut g"],
	["w2_d_tuer", "D", 0, "w02_02_02", "Tuer D (Raute)"],
	["w2_f_tuer2", "F", 0, "w02_11_02", "Tuer F (Ring)"],
	["w2_h_leiter", "H", 0, "w02_01_03", "Leiter H"],
	["w3_p_seidenpapier", "p", 0, "w03_09_02", "Seidenpapier p"],
	["w3_l_schere", "L", 0, "w03_09_02", "Schere L"],
	["w4_k_wolke", "K", 0, "w04_10_03", "Wolke K"],
	["w4_i_stopper", "I", 0, "w04_10_01", "Stopper I"],
	["w4_u_weichpapier", "u", 0, "w04_10_03", "Weichpapier u"],
	["w4_v_loeschblatt", "v", 0, "w04_08_03", "Loeschblatt v"],
	["w4_d_tuer", "D", 0, "w04_10_03", "Tuer D (Raute)"],
	["w4_f_tuer2", "F", 0, "w04_03_03", "Tuer F (Ring)"],
	["w4_h_leiter", "H", 0, "w04_10_02", "Leiter H"],
	["w5_l_lampe", "l", 0, "w05_12_02", "Lampe l"],
	["w5_z_presse", "z", 0, "w05_09_02", "Presse z"],
	["w5_e_pinselpunkt", "e", 0, "w05_10_01", "Pinselpunkt e"],
	["w5_w_pinselpunkt_links", "w", 0, "w05_12_05", "Pinselpunkt w (gespiegelt)"],
	["w5_n_pinselpunkt_hoch", "n", 0, "w05_12_02", "Pinselpunkt n (-90 Grad)"],
	["w5_y_bambus", "Y", 0, "w05_10_01", "Bambus Y"],
	["w5_d_tuer", "D", 0, "w05_12_02", "Tuer D (Raute)"],
	["w5_f_tuer2", "F", 5, "probe", "Tuer F (Ring, Probe-Raum, in Welt 5 liegt kein echter Raum mit F)"],
	["w5_h_leiter", "H", 0, "w05_12_02", "Leiter H"],
	# Kontur (Lauf N8): Probe-Raeume in Welt 1
	["w1_f_sperrzone", "f", 1, "probe", "Sperrzone f (Kontur)"],
	["w1_t_klebestreifen", "t", 1, "probe", "Klebestreifen t (Kontur)"],
]

const CS := 72.0
const CROP := 4.0            # Zellen je Seite des Ausschnitts
const SHEET_COLS := 5
const SHEET_ROWS := 4

var scene: Node
var out := "res://../docs/screenshots/n8/e/sammelblatt"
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
	gs.save_path = "res://../build/n8/e/shot.save"
	gs.progress = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	root.size = size
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var k := float(size.x) / 720.0
	var probe_dir := "res://../build/n8/e/raeume/"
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
		sheet.convert(Image.FORMAT_RGB8)
		sheet.save_jpg("%s/blatt_%02d.jpg" % [out, sheet_no], 0.88)
		var names := []
		for j in range(i, mini(i + per, crops.size())):
			names.append(crops[j][0])
		print("Blatt ", sheet_no, ": ", ", ".join(names))
		i += per
	quit()
