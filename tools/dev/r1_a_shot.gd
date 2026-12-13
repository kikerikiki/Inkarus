extends SceneTree

## Bilder zu Lauf R1, Strang A (Darstellung). Nur mit Fenster:
##   export APPDATA="<Worktree>\build\a1\appdata"   (immer davor, eigener Spielstand)
##   godot --path game --script res://../tools/dev/r1_a_shot.gd [-- doc] [hud|blaesse|traene|karten|auswahl|hinweis]
## Ohne Auswahl alle Abschnitte. Ergebnis: build/a1/shots/<ordner>/<name>.png; mit `doc` auch nach
## docs/screenshots/r1/<ordner>/ (hud, blaesse, traene, karten, auswahl, hinweis).

const OUT := "res://../build/a1/shots/"
const DOC := "res://../docs/screenshots/r1/"
const DIR := "res://../build/a1/rooms/"
const LIGHT_SKINS := ["schwarz", "bleistift", "bleistift", "origami", "brief", "morgenlicht"]

var gs: Node
var ink: Node
var cls: GDScript
var s: Node
var doc_too := false
var SK: GDScript

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func grab(crop := Rect2i()) -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if crop.size != Vector2i.ZERO:
		img = img.get_region(crop.intersection(Rect2i(Vector2i.ZERO, img.get_size())))
	return img

func save(img: Image, folder: String, name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + folder))
	img.save_png(OUT + folder + "/" + name + ".png")
	if doc_too:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC + folder))
		img.save_png(DOC + folder + "/" + name + ".png")
	print("Bild: ", folder, "/", name, " ", img.get_size())

func snap(folder: String, name: String, crop := Rect2i()) -> void:
	save(await grab(crop), folder, name)

func open_level(id: String, room := 0, world := 0) -> void:
	gs.notes = {}
	cls.theme_override_world = world
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	gs.save_run(id, room, true, false)
	cls.next_level_path = catalog.path_for(id)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	s = current_scene
	s.hud.hide_notes()
	s.hud.set_tip("")
	await wait(0.4)

## Eigener Raum aus Text (Welt `world` für die Optik).
func open_room(name: String, text: String, ink_n: int, world := 0) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := DIR + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 0\n# ink: %d\n%s\n" % [name, ink_n, text])
	f.close()
	gs.notes = {}
	cls.theme_override_world = world
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	s = current_scene
	s.hud.hide_notes()
	s.hud.set_tip("")
	await wait(0.3)

func settle() -> void:
	for i in 600:
		await process_frame
		if not s._busy and not s.anim.visuals_busy():
			break
	await wait(0.3)

## Rechteck in Bildschirmpixeln um die Zellen von `a` bis `b` (Zellmitten), `pad` Zellen Rand.
func cells_rect(a: Vector2i, b: Vector2i, pad: Vector2) -> Rect2i:
	var tf := root.get_final_transform()
	var px: float = 72.0 * s.zoom * tf.get_scale().x
	var p0: Vector2 = tf * s.cell_screen(a)
	var p1: Vector2 = tf * s.cell_screen(b)
	var lo := Vector2(minf(p0.x, p1.x), minf(p0.y, p1.y)) - pad * px
	var hi := Vector2(maxf(p0.x, p1.x), maxf(p0.y, p1.y)) + pad * px
	return Rect2i(Rect2(lo, hi - lo))

## Bilder in ein Raster mit `cols` Spalten, jedes Bild auf die Größe des größten.
func grid(tiles: Array, cols: int) -> Image:
	var w := 0
	var h := 0
	for t: Image in tiles:
		w = maxi(w, t.get_width())
		h = maxi(h, t.get_height())
	var rows := int(ceil(float(tiles.size()) / float(cols)))
	var out := Image.create(cols * w + (cols + 1) * 6, rows * h + (rows + 1) * 6, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.8, 0.78, 0.74, 1.0))
	for i in tiles.size():
		var t: Image = tiles[i]
		t.convert(Image.FORMAT_RGBA8)
		out.blit_rect(t, Rect2i(Vector2i.ZERO, t.get_size()), Vector2i(6 + (i % cols) * (w + 6), 6 + (i / cols) * (h + 6)))
	return out

func zoomed(img: Image, factor: int) -> Image:
	img.convert(Image.FORMAT_RGBA8)
	img.resize(img.get_width() * factor, img.get_height() * factor, Image.INTERPOLATE_NEAREST)
	return img

func tap_cell(cell: Vector2i) -> void:
	var at: Vector2 = root.get_final_transform() * s.cell_screen(cell)
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = at
		e.pressed = down
		e.index = 0
		Input.parse_input_event(e)
		await process_frame

func _run() -> void:
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	doc_too = args.has("doc")
	var all := true
	for a in args:
		if a != "doc":
			all = false
	gs = root.get_node("GameState")
	ink = root.get_node("Ink")
	gs.save_path = "res://../build/a1/shot-progress.save"
	gs.wipe()
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(720, 1280)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	SK = load("res://scripts/universally/skins.gd")

	# ---- A4: Tinte oben
	if all or args.has("hud"):
		await open_level("w01_03", 0)
		var rows: Array = []
		# [Budget, verbraucht, gebunden, nass, auf dem Löschblatt]: voll, ein Echo steht, Echo nass,
		# Löschblatt, verloren, alles weg
		for st: Array in [[4, 0, 0, 0, 0], [4, 1, 1, 0, 0], [4, 2, 2, 1, 0], [4, 3, 1, 0, 1], [4, 3, 0, 0, 0], [5, 5, 2, 0, 1]]:
			s.hud.set_ink(st[1], st[0], st[2], st[3], st[4])
			await wait(0.1)
			var r: Control = s.hud.ink_row
			var tf := root.get_final_transform()
			rows.append(await grab(Rect2i(Rect2(tf * r.global_position, r.size * tf.get_scale()))))
		save(grid(rows, 1), "hud", "tinte_zustaende_voll_echo_nass_loeschblatt_verloren_alles")
		await open_level("w01_03", 0)
		await snap("hud", "kopfzeile_im_raum", Rect2i(0, 0, 720, 520))
		# Löschblatt in Welt 4, mit Raum
		await open_level("w04_09", 0)
		await snap("hud", "kopfzeile_welt4", Rect2i(0, 0, 720, 520))
		# Das letzte Stück: nichts pulsiert, kein Hinweis beim Ziehen
		await open_room("letztes", "########\n#......#\n#S....E#\n########", 1, 1)
		var from: Vector2 = root.get_final_transform() * s.cell_screen(Vector2i(1, 2))
		s.act_throw(Vector2i(3, 2))
		await settle()
		var t := InputEventScreenTouch.new()
		t.position = from
		t.pressed = true
		Input.parse_input_event(t)
		await process_frame
		var d := InputEventScreenDrag.new()
		d.position = root.get_final_transform() * s.cell_screen(Vector2i(2, 2))
		Input.parse_input_event(d)
		await wait(0.5)
		await snap("hud", "letzter_wurf_ohne_anzeige_ziehen")
		t = InputEventScreenTouch.new()
		t.position = d.position
		t.pressed = false
		Input.parse_input_event(t)
		await wait(2.2)
		await snap("hud", "erstes_aufloesen_karte_das_letzte_stueck")

	# ---- A14: Blässe (alle Welten) und der Vergleich in Welt 4
	if all or args.has("blaesse"):
		for w: Array in [["w01_03", "blaesse_w1"], ["w02_03", "blaesse_w2"], ["w03_03", "blaesse_w3"],
				["w04_03", "blaesse_w4"], ["w05_03", "blaesse_w5"]]:
			await open_level(w[0], 0)
			var tiles: Array = []
			for spent in [0, 1, 2, 3, 4]:
				ink.budget = 4
				ink.report(spent)
				await wait(0.5)
				tiles.append(await grab(cells_rect(s.state.player, s.state.player, Vector2(1.0, 1.0))))
			save(grid(tiles, 5), "blaesse", w[1] + "_tinte_0_bis_4_von_4")
				(load("res://scripts/universally/skins.gd") as GDScript).set("all_free", true)
		for floor_value: float in [0.4, 0.6]:
			for sk: String in LIGHT_SKINS:
				gs.settings["skin"] = sk
				var tiles: Array = []
				# trocken-nass-Folge ohne Regen: Wurf (nass), ein Zug (trocknend), zwei Züge (trocken)
				await open_room("blaesse_nass", "# wet: on\n######\n#S..E#\n######", 4, 4)
				s.act_throw(Vector2i(3, 1))
				await settle()
				tiles.append(await _pale_tile(floor_value))
				s.act_step(1)
				await settle()
				tiles.append(await _pale_tile(floor_value))
				s.act_step(-1)
				await settle()
				tiles.append(await _pale_tile(floor_value))
				# Regen: Echo und Inky unter freiem Himmel
				await open_room("blaesse_regen", "# rain: 3\n......\n.S..E.\n######", 4, 4)
				s.act_throw(Vector2i(3, 1))
				await settle()
				tiles.append(await _pale_tile(floor_value))
				s.act_step(1)
				await settle()
				tiles.append(await _pale_tile(floor_value))
				save(grid(tiles, 3), "blaesse", "welt4_%s_%s_nass_trocknend_trocken_regen_regen_nach_einem_zug" % [sk, ("0%d" % int(floor_value * 10))])
		gs.settings["skin"] = "schwarz"

	# ---- A15: Träne
	if all or args.has("traene"):
		gs.mark_note("seq:welt3")   # die Träne ist da
		for w: Array in [[4, "w04_02"], [5, "w05_02"]]:
			await open_level(w[1], 0)
			var tiles: Array = []
			for a: String in ["idle", "run", "jump", "fall"]:
				for dir in [1, -1]:
					s.set_facing(dir)
					var spr: AnimatedSprite2D = s.player_sprite
					spr.stop()
					spr.animation = a
					spr.frame = 2
					await process_frame
					await process_frame
					tiles.append(await grab(cells_rect(s.state.player, s.state.player, Vector2(0.8, 0.8))))
			save(grid(tiles, 4), "traene", "inky_welt%d_idle_run_jump_fall_beide_richtungen" % w[0])
		# Die vier Bilder der Schleife, groß (schwarzer Inky, Skin Tusche)
		await open_level("w04_02", 0)
		s.player_sprite.play("idle")
		var loop: Array = []
		for i in 4:
			await wait(0.21)
			loop.append(zoomed(await grab(cells_rect(s.state.player, s.state.player, Vector2(0.5, 0.5))), 2))
		save(grid(loop, 4), "traene", "inky_schleife_vier_bilder_2x")
		for sk: String in ["schwarz", "bleistift", "regen"]:
			(load("res://scripts/universally/skins.gd") as GDScript).set("all_free", true)
			gs.settings["skin"] = sk
			await open_level("w04_02", 0)
			await wait(0.3)
			await snap("traene", "inky_skin_%s_original" % sk, cells_rect(s.state.player, s.state.player, Vector2(0.9, 0.9)))
		gs.settings["skin"] = "schwarz"
		# Träne als Sammelobjekt in Welt 5
		await open_room("tropfen5", "#######\n#S..*.E\n#######", 2, 5)
		var drop_cell := Vector2i(4, 1)
		var dl: Array = []
		for i in 4:
			await wait(0.21)
			dl.append(await grab(cells_rect(drop_cell, drop_cell, Vector2(0.9, 0.9))))
		save(grid(dl, 4), "traene", "sammelobjekt_welt5_schleife")
		await snap("traene", "sammelobjekt_welt5_im_raum", Rect2i(0, 0, 720, 1280))

	# ---- A1, A3, A6, A10: Karten
	if all or args.has("karten"):
		var Card: GDScript = load("res://scripts/ui/note_card.gd")
		for group: Array in [[1, ["tropfen", "letztes", "geheimriss", "riss"], "welt1"],
				[2, ["wind", "wind_rechts", "wind_links", "boulder", "waage"], "welt2"],
				[3, ["wind_rechts", "boulder", "waage"], "welt3_faecher"]]:
			var tiles: Array = []
			for id: String in group[1]:
				var holder := Control.new()
				holder.size = Vector2(340, 620)
				var bg := ColorRect.new()
				bg.color = Color(0.965, 0.945, 0.905)
				bg.size = Vector2(340, 620)
				holder.add_child(bg)
				var card: Control = Card.new(id, false, true)
				card.position = Vector2(20, 20)
				holder.add_child(card)
				root.add_child(holder)
				await wait(0.3)
				tiles.append(await grab(Rect2i(0, 0, 340, 440)))
				holder.queue_free()
			save(grid(tiles, tiles.size()), "karten", "karten_%s" % group[2])
		# in einem Raum: die Karte „Ein Riss ...“ beim ersten Betreten von w01_07_03
		gs.notes = {}
		cls.theme_override_world = 0
		var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
		gs.save_run("w01_07", 2, true, false)
		cls.next_level_path = catalog.path_for("w01_07")
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await wait(2.0)
		s = current_scene
		await snap("karten", "w01_07_03_erster_riss_karte")
		# Brocken: Rollen, Fallen, Liegenbleiben als Bildfolge
		await open_room("brocken", "##########\n#S.O....E#\n######..##\n##########", 1, 2)
		var film: Array = []
		film.append(await grab(cells_rect(Vector2i(1, 1), Vector2i(8, 2), Vector2(0.6, 0.7))))
		s.act_step(1)
		await settle()
		s.act_step(1)
		for i in 7:
			await wait(0.2)
			film.append(await grab(cells_rect(Vector2i(1, 1), Vector2i(8, 2), Vector2(0.6, 0.7))))
		save(grid(film, 2), "karten", "brocken_rollt_faellt_bleibt_liegen")
		# Wind: Vorschau zeigt das Ziel, das Echo landet daneben
		await open_room("wind", "# wind: 1\n##########\n#S......E#\n##########", 2, 2)
		var from: Vector2 = root.get_final_transform() * s.cell_screen(Vector2i(1, 1))
		var t := InputEventScreenTouch.new()
		t.position = from
		t.pressed = true
		Input.parse_input_event(t)
		await process_frame
		var d := InputEventScreenDrag.new()
		d.position = root.get_final_transform() * s.cell_screen(Vector2i(3, 1))
		Input.parse_input_event(d)
		await wait(0.4)
		await snap("karten", "wind_vorschau_zeigt_das_ziel")
		t = InputEventScreenTouch.new()
		t.position = d.position
		t.pressed = false
		Input.parse_input_event(t)
		await wait(1.8)
		await snap("karten", "wind_echo_landet_daneben")

	# ---- A7, A11, A13: Levelauswahl
	if all or args.has("auswahl"):
		for w in [1, 2, 3, 4]:
			gs.progress = {}
			var LC: GDScript = load("res://scripts/puzzle/level_catalog.gd")
			for id in LC.ids_for_world(w - 1 if w > 1 else 1):
				gs.progress[id] = {"done": true, "thrifty": true, "drop": true}
			var ids: PackedStringArray = LC.ids_for_world(w)
			for i in 6:
				gs.progress[ids[i]] = {"done": true, "thrifty": i % 2 == 0, "drop": i % 3 == 0}
			gs.map_pos = {"world": w, "level": ids[6]}
			change_scene_to_file("res://scenes/ui/world_map.tscn")
			await wait(1.2)
			await snap("auswahl", "levelauswahl_welt%d_ohne_stand_bild" % w)

	# ---- B7: Hinweis „kein Zug mehr“ und grauer Blitz
	if all or args.has("hinweis"):
		await open_room("festgesessen", "########\n#.....E#\n#.######\n#S######\n########", 0, 1)
		await wait(1.6)
		await snap("hinweis", "kein_zug_mehr_hinweis")
		print("Hinweis sichtbar: ", s.hud.stuck_shown())
		await open_room("beweglich", "########\n#S....E#\n########", 1, 1)
		await wait(1.6)
		await snap("hinweis", "kein_hinweis_solange_ein_zug_geht")
		print("Hinweis sichtbar (mit Tinte): ", s.hud.stuck_shown())
		# grauer Blitz: Tipp auf eine Zelle, die nicht erreichbar ist
		await open_level("w01_02", 0)
		await tap_cell(Vector2i(1, 1))
		await wait(0.1)
		await snap("hinweis", "grauer_blitz_beim_ablehnen")

	print("fertig")
	quit(0)

## Ausschnitt um Inky und das Echo; Deckkraft von Inky nach `floor_value` (Welt 4: 0,4 oder 0,6).
func _pale_tile(floor_value: float, wide := false) -> Image:
	var spr: AnimatedSprite2D = s.player_sprite
	spr.modulate.a = SK.fade(floor_value)
	await wait(0.15)
	spr.modulate.a = SK.fade(floor_value)
	var p: Vector2i = s.state.player
	return await grab(cells_rect(Vector2i(1, p.y), Vector2i(4, p.y), Vector2(0.8, 0.9)))
