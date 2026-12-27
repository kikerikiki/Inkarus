extends SceneTree

## Lauf N17, Strang b: Vergleichsbilder. Dieselben Motive auf dem Paket vorher und nachher.
##   godot --path <leerer Ordner> --resolution 1080x1920 --fixed-fps 30 --audio-driver Dummy --main-pack <pck> \
##     --script <ABSOLUTER Pfad>/tools/dev/n17_shot.gd -- --out=<Ordner> --gruppe=<raum|film|menu> [--nur=<Teil>]
## Eigenes APPDATA je Instanz. Schreibt PNG (1080x1920) je Motiv und motive_<gruppe>.json
## (Szene, Zeitpunkt, Rechteck um Inky in Bildpixeln); die Gruppe `raum` dazu blatt/ mit jedem Einzelbild
## jeder Animation in der Größe im Spiel. Aufrufe und Zusammenfügen: tools/dev/n17_lauf.sh.
## Feste Bildrate, fester Zufall, keine Echtzeit: Räume und Menüs mit „Bewegung reduzieren“, Filme laufen
## vom Start an und werden an einer festen Filmzeit angehalten.

const FPS := 30.0
const SIZE := Vector2i(1080, 1920)

## Ein Raum je Welt für jede Animation von Inky.
const ANIM_RAEUME := ["w01_02_02", "w02_02_01", "w03_02_01", "w04_02_01", "w05_02_01"]
## Weitere Räume (nur Raumbild mit Inky im Stand): mehr Elemente, Wände, Hintergründe.
const MEHR_RAEUME := ["w01_01_01", "w01_08_02", "w01_12_01", "w01_13_01", "w02_08_01", "w02_12_02", "w02_13_01",
	"w03_09_03", "w03_12_04", "w03_13_01", "w04_08_02", "w04_12_01", "w04_13_01", "w05_03_01", "w05_06_01",
	"w05_10_03", "w05_12_05", "w05_13_01"]
const SKIN_RAUM := "w01_02_02"
## Länge der Filme in Sekunden (ffprobe, Stand 1009f904). Gezeigt wird die Mitte.
const DAUER := {"intro": [10, 10, 10, 8], "welt1": [8, 8, 10], "welt2": [8, 8, 8], "welt3": [8, 8, 8],
	"welt4": [8, 15, 10], "finale": [8, 8, 10, 12]}

var gs: Node
var scene: Node
var out := ""
var gruppe := ""
var nur := ""
var motive := {}

func _init() -> void:
	_run()

func frames(n: int) -> void:
	for i in n:
		await process_frame

func snap() -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img

func motiv(name: String, szene: String, zeit: String, inky: Rect2 = Rect2()) -> void:
	var img: Image = await snap()
	img.save_png("%s/%s.png" % [out, name])
	motive[name] = {"szene": szene, "zeit": zeit, "bild": [img.get_width(), img.get_height()],
		"inky": null if inky.size == Vector2.ZERO else [roundi(inky.position.x), roundi(inky.position.y),
			roundi(inky.size.x), roundi(inky.size.y)]}
	print("MOTIV ", name)

func _run() -> void:
	await process_frame
	root.borderless = true
	root.size = SIZE
	DisplayServer.window_set_position(Vector2i.ZERO)
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--gruppe="):
			gruppe = a.substr(9)
		elif a.begins_with("--nur="):
			nur = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out + "/blatt")
	gs = root.get_node("GameState")
	gs.save_path = "user://n17_%s.save" % gruppe
	gs.wipe()
	gs.settings["language"] = "de"
	_ruhe(true)
	_alles_gesehen()
	create_timer(1500.0, true, false, true).timeout.connect(func() -> void:
		printerr("ABBRUCH: Zeit")
		quit(1))
	match gruppe:
		"raum": await _raum_gruppe()
		"film": await _film_gruppe()
		"menu": await _menu_gruppe()
		_: printerr("Gruppe fehlt")
	var f := FileAccess.open("%s/motive_%s.json" % [out, gruppe], FileAccess.WRITE)
	f.store_string(JSON.stringify(motive, "\t", true))
	f.close()
	print("FERTIG %s: %d Motive, Fenster %s" % [gruppe, motive.size(), root.size])
	quit(0 if root.size == SIZE else 1)

func _ruhe(an: bool) -> void:
	gs.settings["reduce_motion"] = an

## Wie in trailer_aufnahme.gd: alle Welten geschafft, alle Karten, Tipps und Szenen gesehen.
func _alles_gesehen() -> void:
	var LC: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	for w in range(1, 6):
		for id: String in LC.ids_for_world(w):
			gs.progress[id] = {"done": true, "thrifty": true, "drop": true, "room": 0}
		gs.unlocks_seen[str(w)] = true
		gs.secrets[str(w)] = true
	var alle: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/notes.json"))
	var ids: Array = []
	_schluessel(alle, ids)
	for id: String in ids:
		gs.notes[id] = true
		gs.notes["_tipp_" + id] = true
	for id: String in ["_aufgeloest", "berg:offen", "berg:gemalt"]:
		gs.notes[id] = true
	var SS: GDScript = load("res://scripts/puzzle/silent_scene.gd")
	for d: Dictionary in SS.defs():
		gs.scenes[str(d["id"])] = true
	var MP: GDScript = load("res://scripts/ui/map_pages.gd")
	for p in 13:
		gs.pages[MP.level_id(p)] = true
	for s: Dictionary in load("res://scripts/universally/skins.gd").all():
		gs.skins_shown[str(s["id"])] = true
	var Story: GDScript = load("res://scripts/universally/story.gd")
	for seq: String in Story.SEQUENCES:
		Story.mark_seen(seq)

func _schluessel(v: Variant, o: Array) -> void:
	if v is Dictionary:
		for k: String in v:
			o.append(k)
			_schluessel(v[k], o)
	elif v is Array:
		for x: Variant in v:
			if x is Dictionary and x.has("id"):
				o.append(str(x["id"]))
			_schluessel(x, o)

func _wechsel(pfad: String) -> void:
	change_scene_to_file(pfad)
	await frames(2)
	scene = current_scene

# ------------------------------------------------------------------ Räume

func _oeffne(rid: String, karten := false) -> void:
	seed(20261227)
	var lid := rid.substr(0, 6)
	gs.save_run(lid, int(rid.substr(7, 2)) - 1, true, false)
	var LC: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	load("res://scripts/puzzle/puzzle_level.gd").set("next_level_path", LC.path_for(lid))
	await _wechsel("res://scenes/puzzle/puzzle_level.tscn")
	if not karten:
		scene.hud.hide_notes()
		scene.hud.set_tip("")
	await frames(60)

## Rechteck des Einzelbildes von Inky in Bildpixeln (aus dessen Größe: die Streifen dürfen kleiner werden).
func _inky_rect(spr: AnimatedSprite2D) -> Rect2:
	var t: Transform2D = root.get_final_transform() * spr.get_global_transform_with_canvas()
	var cell: Vector2 = spr.sprite_frames.get_frame_texture(spr.animation, spr.frame).get_size()
	return t * Rect2(spr.offset - cell * 0.5, cell)

func _setze(spr: AnimatedSprite2D, anim: String, bild: int) -> void:
	spr.play(anim)
	spr.pause()
	spr.set_frame_and_progress(bild, 0.0)

func _raum_gruppe() -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textures/player/anim/meta.json"))
	for rid: String in ANIM_RAEUME:
		if nur != "" and nur != "raum":
			break
		await _oeffne(rid)
		var spr: AnimatedSprite2D = scene.player_sprite
		for anim: String in meta["anims"]:
			var n := int(meta["anims"][anim]["frames"])
			var k := n / 2
			_setze(spr, anim, k)
			await frames(3)
			await motiv("inky_%s_%s" % [rid.substr(0, 3), anim], "Raum " + rid, "%s Bild %d von %d" % [anim, k + 1, n],
				_inky_rect(spr))
	if nur == "" or nur == "raum":
		for rid: String in MEHR_RAEUME:
			await _oeffne(rid)
			await motiv("raum_" + rid, "Raum " + rid, "nach 60 Bildern", _inky_rect(scene.player_sprite))
	if nur == "" or nur == "skin":
		for s: Dictionary in load("res://scripts/universally/skins.gd").all():
			gs.settings["skin"] = str(s["id"])
			await _oeffne(SKIN_RAUM)
			_setze(scene.player_sprite, "idle", 3)
			await frames(3)
			await motiv("skin_raum_%s" % s["id"], "Raum %s, Skin %s" % [SKIN_RAUM, s["id"]], "idle Bild 4",
				_inky_rect(scene.player_sprite))
		gs.settings["skin"] = "schwarz"
	if nur == "" or nur == "karte":
		# Erklärkarte beim ersten Betreten: nichts gilt als gesehen.
		var alt: Dictionary = gs.notes.duplicate()
		for rid: String in ["w01_01_01", "w02_01_01"]:
			gs.notes = {}
			await _oeffne(rid, true)
			await motiv("notizkarte_raum_" + rid.substr(0, 3), "Raum %s, erster Besuch" % rid, "nach 60 Bildern")
		gs.notes = alt
		await _oeffne(SKIN_RAUM)
		var flags: Array[bool] = [true, true, true]
		scene.hud.show_level_end("Vergleich", flags, flags, true, false, "", false, false)
		await frames(90)
		await motiv("sieg_w01", "Raum %s, Siegbildschirm (drei Sterne)" % SKIN_RAUM, "nach 90 Bildern")
	if nur == "" or nur == "blatt":
		await _blaetter()

## Jedes Einzelbild jeder Animation in der Größe im Spiel (Maßstab und Material aus dem Raum), auf Papier.
func _blaetter() -> void:
	var blatt := {}
	for id: String in ["schwarz", "katze", "origami"]:
		gs.settings["skin"] = id
		await _oeffne(SKIN_RAUM)
		var spr: AnimatedSprite2D = scene.player_sprite
		var t: Transform2D = spr.get_global_transform_with_canvas()
		var massstab := t.get_scale().abs()
		var cell: Vector2 = spr.sprite_frames.get_frame_texture("idle", 0).get_size()
		var layer := CanvasLayer.new()
		layer.layer = 100
		var papier := ColorRect.new()
		papier.color = Color(0.957, 0.933, 0.867)
		papier.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(papier)
		var probe := AnimatedSprite2D.new()
		probe.sprite_frames = spr.sprite_frames
		probe.material = spr.material
		probe.texture_filter = spr.texture_filter
		probe.scale = massstab
		probe.position = Vector2(360, 640)
		layer.add_child(probe)
		root.add_child(layer)
		var px := cell * massstab * root.get_final_transform().get_scale()
		var mitte := root.get_final_transform() * probe.position
		var feld := Rect2i(Vector2i((mitte - px * 0.5).floor()) - Vector2i(6, 6), Vector2i(px.ceil()) + Vector2i(12, 12))
		var anims := {}
		for anim: String in spr.sprite_frames.get_animation_names():
			if anim == "default":
				continue
			var n := spr.sprite_frames.get_frame_count(anim)
			anims[anim] = {"frames": n, "fps": spr.sprite_frames.get_animation_speed(anim)}
			for i in n:
				_setze(probe, anim, i)
				await frames(2)
				var img: Image = await snap()
				img.get_region(feld).save_png("%s/blatt/%s__%s__%02d.png" % [out, id, anim, i])
		blatt[id] = {"anims": anims, "feld": [feld.size.x, feld.size.y], "bild_px": [px.x, px.y],
			"raum": SKIN_RAUM}
		print("BLATT ", id, " ", anims.size(), " Animationen, Bild im Spiel ", px)
		layer.free()
	gs.settings["skin"] = "schwarz"
	var f := FileAccess.open(out + "/blatt/blatt.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(blatt, "\t", true))
	f.close()

# ------------------------------------------------------------------ Filme

func _bis(p: VideoStreamPlayer, t: float) -> void:
	p.paused = false
	var n := 0
	while p.stream_position < t - 0.001 and n < 4000:
		await process_frame
		n += 1
	p.paused = true
	await frames(2)

func _folge(seq: String, nummer: int) -> Node:
	var SSq: GDScript = load("res://scripts/ui/story_sequence.gd")
	var s: Control = SSq.play_frame(root, seq, nummer)
	await process_frame
	var n := 0
	while (s.current_slot() == null or not s.current_slot().picture_ready) and n < 600:
		await process_frame
		n += 1
	return s

func _film_gruppe() -> void:
	seed(20261227)
	var hinten := ColorRect.new()
	hinten.color = Color.BLACK
	hinten.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(hinten)
	for seq: String in DAUER:
		if nur != "" and nur != "folge":
			break
		for i in DAUER[seq].size():
			var nr: int = i + 1
			var mitte: float = float(DAUER[seq][i]) * 0.5
			var name := "film_%s_%02d" % [seq, nr]
			_ruhe(false)
			var s: Control = await _folge(seq, nr)
			var slot: Control = s.current_slot()
			if slot.has_video():
				var p: VideoStreamPlayer = slot.get_node("Video")
				await _bis(p, mitte)
				await frames(20)   # Einblendung der Folge ist vorbei
				await motiv(name + "_mitte", "Bildfolge %s, Film %d" % [seq, nr], "Film %.2f s (Soll %.1f)" % [p.stream_position, mitte])
				if slot.is_einmal():
					p.paused = false
					slot.jump_to_end()
					var n := 0
					while not slot.held and n < 300:
						await process_frame
						n += 1
					await frames(3)
					await motiv(name + "_ende", "Bildfolge %s, Film %d" % [seq, nr], "ans Ende gesprungen")
			else:
				printerr("Film läuft nicht: ", name)
			s.free()
			await frames(2)
			_ruhe(true)
			s = await _folge(seq, nr)
			await frames(20)
			await motiv(name + "_standbild", "Bildfolge %s, Bild %d" % [seq, nr], "Bewegung reduzieren: Standbild")
			s.free()
			await frames(2)
	hinten.free()
	if nur == "" or nur == "titel":
		await _titel()
	if nur == "" or nur == "abspann":
		await _abspann()

func _titel() -> void:
	var T: GDScript = load("res://scripts/ui/title_screen.gd")
	_ruhe(true)
	T.set("intro_played", false)
	await _wechsel("res://scenes/ui/title_screen.tscn")
	scene.set_process(false)
	scene.label.modulate.a = 0.65
	scene.gear.modulate.a = 1.0
	await frames(10)
	await motiv("titel_standbild", "Titelbild, Bewegung reduzieren", "Standbild")
	_ruhe(false)
	T.set("intro_played", false)
	await _wechsel("res://scenes/ui/title_screen.tscn")
	scene.set_process(false)
	await _bis(scene.intro_player, 12.0)
	await motiv("titel_intro_12s", "Titelbild, Vorspannfilm", "Film %.2f s" % scene.intro_player.stream_position)
	scene.intro_player.stop()
	scene.intro_player.visible = false
	scene._start_loop(0.0)
	scene.label.modulate.a = 0.65
	scene.gear.modulate.a = 1.0
	await _bis(scene.loop_player, 4.0)
	await motiv("titel_schleife_4s", "Titelbild, Schleife", "Film %.2f s" % scene.loop_player.stream_position)

func _abspann() -> void:
	_ruhe(false)
	await _wechsel("res://scenes/ui/settings_menu.tscn")
	var AF: GDScript = load("res://scripts/ui/abspann_film.gd")
	var film: CanvasLayer = AF.play(root, root.get_visible_rect().size)
	film.set_process(false)
	for e: Array in [["hell", 10.0], ["dunkel", 41.5]]:
		await _bis(film.player, float(e[1]))
		film._update_blocks(float(e[1]))
		await frames(2)
		await motiv("abspann_" + str(e[0]), "Abspann", "Film %.2f s, Text für %.1f s" % [film.player.stream_position, e[1]])
	film.leave()
	film.free()

# ------------------------------------------------------------------ Menüs

func _karte(w: int, uebersicht: bool) -> void:
	seed(20261227)
	gs.map_pos = {"world": w, "level": "w%02d_05" % w}
	load("res://scripts/ui/world_map.gd").set("open_overview", uebersicht)
	await _wechsel("res://scenes/ui/world_map.tscn")
	var n := 0
	while not uebersicht and n < 900 and (scene.canvas == null or (scene.canvas.berg != null
			and (scene.canvas.berg.is_composing() or scene.canvas.berg.reveal_running())) or scene._busy_intro):
		await process_frame
		n += 1
	await frames(60)
	# Inkys Stand läuft auch bei „Bewegung reduzieren“ weiter, und wie lange das Bild von Welt 5 rechnet,
	# schwankt: vor der Aufnahme auf Bild 1 anhalten.
	_anhalten(scene.get("inky"))
	await frames(3)

func _anhalten(k: Variant) -> void:
	if not (k is Node):
		return
	if k is AnimatedSprite2D:
		(k as AnimatedSprite2D).pause()
		(k as AnimatedSprite2D).set_frame_and_progress(0, 0.0)
	for c: Node in (k as Node).get_children():
		_anhalten(c)

func _karten_inky() -> Rect2:
	var spr: Variant = scene.get("inky")
	if not (spr is CanvasItem) or not (spr as CanvasItem).is_visible_in_tree():
		return Rect2()
	var p: Vector2 = root.get_final_transform() * (spr as CanvasItem).get_global_transform_with_canvas().origin
	return Rect2(p - Vector2(90, 150), Vector2(180, 180))

func _scrolle(sc: Control, v: int) -> void:
	sc.set("scroll_vertical", v)
	await frames(20)

func _menu_gruppe() -> void:
	await _karte(1, true)
	await motiv("weltkarte_uebersicht", "Weltkarte, Übersicht", "nach 60 Bildern", _karten_inky())
	await _karte(1, false)
	await motiv("weltkarte_w1", "Weltkarte Welt 1, Level 5", "nach 60 Bildern", _karten_inky())
	for w in [2, 3, 4]:
		await _karte(w, false)
		await motiv("levelauswahl_w%d" % w, "Levelauswahl Welt %d" % w, "nach 60 Bildern", _karten_inky())
	await _karte(5, false)
	await motiv("levelauswahl_w5", "Levelauswahl Welt 5", "Stelle von Level 5", _karten_inky())
	await _scrolle(scene.scroll, 0)
	await motiv("levelauswahl_w5_oben", "Levelauswahl Welt 5", "ganz oben", _karten_inky())
	await _scrolle(scene.scroll, 100000)
	await motiv("levelauswahl_w5_unten", "Levelauswahl Welt 5", "ganz unten", _karten_inky())

	await _wechsel("res://scenes/ui/skin_select.tscn")
	scene.snap = false
	await frames(60)
	await motiv("skinauswahl_oben", "Skin-Auswahl", "oben", _inky_rect_menue(scene.hero))
	await _scrolle(scene.list, 620)   # zwei Reihen weiter (Reihenabstand 310)
	await motiv("skinauswahl_mitte", "Skin-Auswahl", "Reihen 3 und 4")
	await _scrolle(scene.list, 100000)
	await motiv("skinauswahl_unten", "Skin-Auswahl", "unten")

	await _wechsel("res://scenes/ui/settings_menu.tscn")
	await frames(30)
	await motiv("einstellungen", "Einstellungen", "nach 30 Bildern")
	await _wechsel("res://scenes/ui/settings_menu.tscn")
	var panel: Control = load("res://scripts/ui/notes_panel.gd").new()
	scene.add_child(panel)
	await frames(30)
	await motiv("notizen_karten", "Notizen, Karten", "oben")
	await _scrolle(panel._scroll, 1500)
	await motiv("notizen_karten_2", "Notizen, Karten", "gescrollt 1500")
	panel.show_tab("geschichte")
	await frames(30)
	await motiv("notizen_geschichte", "Notizen, Geschichte", "oben")
	await _scrolle(panel._scroll, 100000)
	await motiv("notizen_geschichte_bilder", "Notizen, Geschichte (kleine Standbilder)", "unten")
	panel.show_tab("heftseiten")
	await frames(30)
	await motiv("notizen_heftseiten", "Notizen, Heftseiten", "oben")
	var seiten: Array[int] = []
	for p in 13:
		seiten.append(p)
	for p in [0, 6, 12]:
		var v: Node = load("res://scripts/ui/page_viewer.gd").open(panel, seiten, p)
		await frames(45)
		await motiv("heftseite_%02d" % (p + 1), "Heftseite %d groß" % (p + 1), "nach 45 Bildern")
		v.free()

	# „Neuer Morgen“: alle Bildstücke und Lichter, ohne Spielstand.
	await _wechsel("res://scenes/ui/settings_menu.tscn")
	scene.visible = false
	var PS: GDScript = load("res://scripts/ui/picture_sheet.gd")
	var blatt: Node2D = PS.new()
	blatt.use_override = true
	blatt.override_pieces = PS.piece_order()
	blatt.override_lights = PS.level_ids()
	root.add_child(blatt)
	blatt.setup(720.0)
	blatt.refresh()
	blatt.load_all_now()
	var h: float = blatt.height()
	var stufen := [0.0, -(h - 1280.0) * 0.5, -(h - 1280.0)]
	for i in 3:
		blatt.position = Vector2(0, roundf(stufen[i]))
		await frames(10)
		await motiv("neuer_morgen_%d" % (i + 1), "Neuer Morgen, alle Bildstücke (Blatt 720x%d)" % int(h), "Ausschnitt %d von 3" % (i + 1))
	blatt.free()

func _inky_rect_menue(hero: Variant) -> Rect2:
	if not (hero is CanvasItem):
		return Rect2()
	var p: Vector2 = root.get_final_transform() * (hero as CanvasItem).get_global_transform_with_canvas().origin
	return Rect2(p - Vector2(150, 250), Vector2(300, 300))
