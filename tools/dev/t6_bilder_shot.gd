extends SceneTree

## Bilder zu Lauf T6, Strang Bilder (A1, A3, B2, B3, B5). Nur mit Fenster:
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"   (immer davor)
##   godot --path game --script res://../tools/dev/t6_bilder_shot.gd [-- doc] [welt1|blaesse|merkmale|tod|auswahl|menues]
## Ohne Auswahl alle Abschnitte. Ergebnis: build/t6/bilder_shot/<name>.png; mit `doc` auch
## nach docs/screenshots/t6/<welt1|merkmale|tod|auswahl>/.

const OUT := "res://../build/t6/bilder_shot/"
const DOC := "res://../docs/screenshots/t6/"
const ANIMS := ["idle", "run", "jump", "fall", "land", "throw", "suck", "death"]

var gs: Node
var ink: Node
var cls: GDScript
var s: Node
var doc_too := false

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func grab(crop := Rect2i()) -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if crop.size != Vector2i.ZERO:
		img = img.get_region(crop)
	return img

func save(img: Image, folder: String, name: String) -> void:
	img.save_png(OUT + name + ".png")
	if doc_too:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC + folder))
		img.save_png(DOC + folder + "/" + name + ".png")
	print("Bild: ", folder, "/", name)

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

func settle() -> void:
	for i in 600:
		await process_frame
		if not s._busy and not s.anim.visuals_busy():
			break
	await wait(0.4)

## Quadrat um Inky, `cells` Zellen breit.
func inky_rect(cells: float, shift := Vector2.ZERO) -> Rect2i:
	var tf := root.get_final_transform()
	var px: float = 72.0 * s.zoom * tf.get_scale().x
	var c: Vector2 = tf * s.cell_screen(s.state.player) + shift * px
	return Rect2i(Rect2(c - Vector2(cells, cells) * px * 0.5, Vector2(cells, cells) * px)).intersection(Rect2i(Vector2i.ZERO, root.size))

## Inky in `anim`, Bild `frame`, Blick `dir` (+1 rechts), angehalten.
func pose(anim: String, frame: int, dir: int) -> void:
	s.set_facing(dir)
	var spr: AnimatedSprite2D = s.player_sprite
	spr.stop()
	spr.animation = anim
	spr.frame = frame
	await process_frame
	await process_frame

func tile(img: Image, size: int) -> Image:
	img.convert(Image.FORMAT_RGBA8)
	img.resize(size, size, Image.INTERPOLATE_NEAREST)
	return img

## Setzt Bilder in ein Raster (Spalten `cols`) und gibt es zurück.
func sheet(tiles: Array, cols: int, size: int) -> Image:
	var rows := int(ceil(float(tiles.size()) / float(cols)))
	var out := Image.create(cols * size, rows * size, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.96, 0.94, 0.9, 1.0))
	for i in tiles.size():
		var t: Image = tiles[i]
		out.blit_rect(t, Rect2i(0, 0, size, size), Vector2i((i % cols) * size, (i / cols) * size))
	return out

## Alle Animationen, je drei Bilder, beide Blickrichtungen: Zeilen = Animationen
## (idle, run, jump, fall, land, throw, suck, death), Spalten = Bild 1, mittleres,
## letztes nach rechts, dann dieselben nach links.
func eye_sheet(name: String, folder: String) -> void:
	var meta: Dictionary = load("res://scripts/ui/inky_sprite.gd").read_meta("res://textures/player/anim")
	var tiles: Array = []
	for a: String in ANIMS:
		var n := int((meta["anims"][a] as Dictionary)["frames"])
		for dir in [1, -1]:
			for f in [0, n / 2, n - 1]:
				await pose(a, f, dir)
				tiles.append(tile(await grab(inky_rect(1.6, Vector2(0, -0.05))), 160))
	save(sheet(tiles, 6, 160), folder, name)

func _run() -> void:
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	doc_too = args.has("doc")
	var all := true
	for a in args:
		if a != "doc":
			all = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	gs = root.get_node("GameState")
	ink = root.get_node("Ink")
	gs.save_path = "res://../build/t6/bilder-shot.save"
	gs.wipe()
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(540, 960)
	cls = load("res://scripts/puzzle/puzzle_level.gd")

	# ---- A1: halbe Zeichnungen, Stufen 1 bis 4, Bonus, letzter Raum ohne
	if all or args.has("welt1"):
		for entry: Array in [["w01_01", 0, "stufe1_level01"], ["w01_05", 0, "stufe2_level05"],
				["w01_08", 0, "stufe3_level08"], ["w01_11", 0, "stufe4_level11"],
				["w01_13", 0, "stufe1_bonus13"], ["w01_12", 3, "stufe4_level12_raum4"],
				["w01_12", 4, "ohne_level12_letzter_raum"]]:
			await open_level(entry[0], entry[1])
			await snap("welt1", entry[2])
		# Parallaxe aus: Bewegung reduzieren
		gs.settings["reduce_motion"] = true
		await open_level("w01_05", 0)
		await snap("welt1", "stufe2_bewegung_reduziert")
		gs.settings["reduce_motion"] = false

	# ---- A3: Blässe
	if all or args.has("blaesse"):
		for w: Array in [["w01_03", "blaesse_w1"], ["w03_03", "blaesse_w3"], ["w02_03", "blaesse_w2"]]:
			await open_level(w[0], 0)
			var tiles: Array = []
			for spent in [0, 1, 2, 3, 4]:
				ink.budget = 4
				ink.report(spent)
				await wait(0.5)
				tiles.append(tile(await grab(inky_rect(1.9)), 160))
			save(sheet(tiles, 5, 160), "welt1", w[1])
			print(w[0], " Deckkraft bei voller Tinte: ", s.player_sprite.modulate.a)

	# ---- B2: Merkmale
	if all or args.has("merkmale"):
		root.size = Vector2i(720, 1280)   # Entwurfsgröße: scharfe Ausschnitte
		gs.mark_note("seq:welt3")   # die Träne ist da
		for w: Array in [[2, "w02_02"], [3, "w03_02"], [4, "w04_02"], [5, "w05_02"]]:
			await open_level(w[1], 0)
			var tiles: Array = []
			for a: String in ["idle", "run", "jump", "fall"]:
				for dir in [1, -1]:
					await pose(a, 2, dir)
					tiles.append(tile(await grab(inky_rect(1.6)), 256))
			save(sheet(tiles, 4, 256), "merkmale", "welt%d_merkmale" % w[0])
			if w[0] == 4:
				await eye_sheet("traene_augenlage_alle_animationen", "merkmale")
		# Klebestreifen: Level 1 (ein Streifen), Level 7 (zwei)
		var tiles2: Array = []
		for id: String in ["w03_01", "w03_06", "w03_07", "w03_12"]:
			await open_level(id, 0)
			await pose("idle", 3, 1)
			tiles2.append(tile(await grab(inky_rect(1.6)), 256))
		save(sheet(tiles2, 4, 256), "merkmale", "welt3_klebestreifen_level1_6_7_12")
		# Tropfen (Welt 4) und Spritzer (Welt 2): Folge über die Zeit
		await open_level("w04_02", 0)
		var drops: Array = []
		for i in 8:
			await wait(0.16)
			drops.append(tile(await grab(inky_rect(1.6)), 256))
		save(sheet(drops, 4, 256), "merkmale", "welt4_tropfen_folge")
		await open_level("w02_02", 0)
		var steps: Array = []
		s.act_step(1)
		for i in 6:
			await wait(0.07)
			steps.append(tile(await grab(inky_rect(2.2, Vector2(-0.3, 0))), 256))
		save(sheet(steps, 3, 256), "merkmale", "welt2_spritzer_folge")
		# Welt 1 ohne Träne, Welt 4 ohne die Bildfolge (Träne weg)
		gs.notes = {}
		await open_level("w04_02", 0)
		var base_tear: Node = s.player_sprite.get_node_or_null("Merkmale/Traene")
		print("Welt 4: Träne vorhanden ", base_tear != null)
		root.size = Vector2i(540, 960)

	# ---- B3: Tode (je Welt eine Bildfolge über die Zeit)
	if all or args.has("tod"):
		var cases := [["w01_02", "welt1_verblassen", "spikes"], ["w02_02", "welt2_zerplatzen", "spikes"],
			["w03_02", "welt3_zerknittern", "spikes"], ["w04_02", "welt4_zerfliessen", "rain"],
			["w04_02", "welt4_dunkel", "dark"], ["w05_02", "welt5_strich", "spikes"]]
		for c: Array in cases:
			await open_level(c[0], 0)
			var tiles: Array = []
			var done := [false]
			var t0 := Time.get_ticks_msec()
			var cb := func() -> void:
				await s.anim._death(c[2])
				done[0] = true
			cb.call()
			for i in 8:
				await RenderingServer.frame_post_draw
				tiles.append(tile(root.get_texture().get_image().get_region(inky_rect(1.9)), 160))
				await wait(0.045)
			save(sheet(tiles, 8, 160), "tod", c[1])
			while not done[0]:
				await process_frame
			print(c[1], " Dauer ", Time.get_ticks_msec() - t0, " ms")

	# ---- B5: Levelauswahl
	if all or args.has("auswahl"):
		var map_scene := "res://scenes/ui/world_map.tscn"
		for w: Array in [[1, "w1_heft"], [2, "w2_rolle"], [4, "w4_blatt"]]:
			for n in [0, 4, 8, 13]:
				gs.progress = {}
				var ids: PackedStringArray = load("res://scripts/puzzle/level_catalog.gd").ids_for_world(w[0])
				for i in n:
					gs.progress[ids[i]] = {"done": true, "thrifty": true, "drop": true}
				gs.map_pos = {"world": w[0], "level": ids[mini(n, ids.size() - 1)]}
				change_scene_to_file(map_scene)
				await wait(1.2)
				await snap("auswahl", "%s_%02d_karte" % [w[1], n])
			# oben und unten am Pfad (Bild fest, nichts verdeckt)
			var map: Node = current_scene
			map.scroll.scroll_vertical = map.scroll.limit()
			await wait(0.3)
			await snap("auswahl", "%s_13_karte_oben" % w[1])
			map.scroll.scroll_vertical = 0.0
			await wait(0.3)
			await snap("auswahl", "%s_13_karte_unten" % w[1])
		gs.progress = {}

	# ---- B2: Träne in den Menüs
	if all or args.has("menues"):
		gs.mark_note("seq:welt3")
		gs.progress = {}
		gs.map_pos = {"world": 4, "level": "w04_01"}
		var map_cls: GDScript = load("res://scripts/ui/world_map.gd")
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await wait(1.2)
		await snap("merkmale", "menue_levelkarte_traene")
		map_cls.set("open_overview", true)
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await wait(1.0)
		await snap("merkmale", "menue_weltkarte_traene")
		change_scene_to_file("res://scenes/ui/skin_select.tscn")
		await wait(1.0)
		await snap("merkmale", "menue_skinauswahl_traene")
		gs.notes = {}
		change_scene_to_file("res://scenes/ui/skin_select.tscn")
		await wait(1.0)
		await snap("merkmale", "menue_skinauswahl_ohne_traene")
	print("fertig")
	quit()
