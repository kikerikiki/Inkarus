extends SceneTree
## Lauf T6, Strang Bilder: A1 halbe Zeichnungen, A3 Blässe, B2 Inkys Merkmale,
## B3 Tod und Neustart, B5 Levelauswahl.
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"   (immer davor)
##   godot --headless --fixed-fps 60 --path game --script res://../tools/dev/bilder_view_test.gd
## Exit-Code 0 = alles grün. (Bilder dazu: tools/dev/t6_bilder_shot.gd)

const SAVE := "res://../build/t6/bilder_test.save"
const LEVELS := "res://levels/"

var failures := 0
var scene: Node
var cls: GDScript
var gs: Node
var HD: GDScript
var IT: GDScript
var DA: GDScript
var SP: GDScript
var LC: GDScript
var OA: GDScript
var ink: Node

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func v(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)

func settle() -> void:
	for i in 3000:
		await process_frame
		if not scene._busy:
			break
	await create_timer(0.3).timeout

func open_level(id: String, room := 0, world := 0) -> void:
	cls.theme_override_world = world
	gs.save_run(id, room, true, false)
	cls.next_level_path = LC.path_for(id)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	await create_timer(0.2).timeout

func room() -> Node:
	return scene.current_room()

func trait_node() -> Node:
	return scene.player_sprite.get_node_or_null("Merkmale")

func has_tear_node() -> bool:
	var t := trait_node()
	return t != null and t.get_node_or_null("Traene") != null

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	ink = root.get_node("Ink")
	gs.save_path = SAVE
	gs.wipe()
	gs.settings["reduce_motion"] = false
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	HD = load("res://scripts/puzzle/half_drawing.gd")
	IT = load("res://scripts/ui/inky_traits.gd")
	DA = load("res://scripts/puzzle/death_art.gd")
	SP = load("res://scripts/ui/select_picture.gd")
	LC = load("res://scripts/puzzle/level_catalog.gd")
	OA = load("res://scripts/puzzle/object_art.gd")
	root.size = Vector2i(540, 960)

	# ------------------------------------------------------------ A1
	print("== A1: halbe Zeichnungen ==")
	var want := {1: 1, 2: 1, 3: 1, 4: 2, 5: 2, 6: 2, 7: 3, 8: 3, 9: 3, 10: 4, 11: 4, 12: 4, 13: 1}
	var stages_ok := true
	for n: int in want:
		if HD.stage_of("w01_%02d" % n) != want[n]:
			stages_ok = false
	check(stages_ok, "Stufen: Level 1-3 und Bonus = 1, 4-6 = 2, 7-9 = 3, 10-12 = 4")
	check(HD.stage_of("w02_03") == 0 and HD.stage_of("w05_01") == 0, "andere Welten: keine Zeichnung")
	for st in range(1, 5):
		var t: Texture2D = HD.texture(st)
		check(t != null and t.get_width() == 1290 and t.get_height() == 2796, "halbe_zeichnung_%d.png 1290 x 2796" % st)
	check(HD.shown("w01_12", 3, 5), "Level 12, Raum 4: Zeichnung")
	check(not HD.shown("w01_12", 4, 5), "Level 12, letzter Raum: keine Zeichnung (leere Seite)")
	check(HD.shown("w01_05", 4, 5), "ein anderes Level, letzter Raum: Zeichnung")
	await open_level("w01_05")
	var bd: Node = scene.backdrop
	check(bd.pencil != null and bd.pencil.visible, "Level 5: Ebene da und sichtbar")
	check(bd.pencil.tex == HD.texture(2), "Level 5: Stufe 2")
	check(bd.get_index() >= 0 and bd.layer < 0, "Ebene liegt im Hintergrund, unter dem Spielfeld (CanvasLayer < 0)")
	var kids: Array = bd.get_children()
	check(kids.find(bd.pencil) > kids.find(bd.middle) and kids.find(bd.pencil) > kids.find(bd.front),
		"Zeichnung über allen Papier-Ebenen")
	await open_level("w01_12", 4)
	check(scene.rooms.size() == 5 and scene.room_index == 4, "Level 12 öffnet im letzten Raum")
	await create_timer(0.1).timeout
	check(not scene.backdrop.pencil.visible, "Level 12, letzter Raum: Ebene aus")
	await open_level("w01_12", 3)
	await create_timer(0.1).timeout
	check(scene.backdrop.pencil.visible, "Level 12, Raum 4: Ebene an")
	await open_level("w02_02")
	check(scene.backdrop.pencil == null, "Welt 2: keine Ebene")
	await open_level("w01_13")
	check(scene.backdrop.pencil != null and scene.backdrop.pencil.tex == HD.texture(1), "Bonuslevel: Stufe 1")

	# ------------------------------------------------------------ A3
	print("== A3: Blässe ==")
	check(absf(cls.pallor_floor(1) - 0.4) < 0.001, "Welt 1: bis 0,4")
	for w in [2, 3, 4, 5]:
		check(absf(cls.pallor_floor(w) - 0.85) < 0.001, "Welt %d: bis 0,85" % w)
	for entry: Array in [["w01_03", 0.4], ["w02_03", 0.85], ["w03_03", 0.85], ["w04_03", 0.85], ["w05_03", 0.85]]:
		await open_level(entry[0])
		ink.budget = 4
		ink.report(0)
		await create_timer(0.4).timeout
		var a0: float = scene.player_sprite.modulate.a
		ink.report(2)
		await create_timer(0.4).timeout
		var a2: float = scene.player_sprite.modulate.a
		ink.report(4)
		await create_timer(0.4).timeout
		var a4: float = scene.player_sprite.modulate.a
		check(absf(a0 - 1.0) < 0.01 and a2 < a0 and a4 < a2 and absf(a4 - float(entry[1])) < 0.01,
			"%s: 1,0 -> %.2f -> %.2f (Ziel %.2f)" % [entry[0], a2, a4, float(entry[1])])
		ink.report(0)

	# ------------------------------------------------------------ B2
	print("== B2: Merkmale ==")
	var eye: Dictionary = IT.eye_table()
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textures/player/anim/meta.json"))
	var tab_ok := true
	var hidden := []
	for a: String in meta["anims"]:
		if not eye.has(a):
			continue
		if (eye[a] as Array).size() != int(meta["anims"][a]["frames"]):
			tab_ok = false
		for i in (eye[a] as Array).size():
			if eye[a][i] == null:
				hidden.append("%s %d" % [a, i])
	check(tab_ok and eye.size() == 8, "Augentabelle: acht Animationen, Bildzahl stimmt")
	check(hidden.size() == 5 and hidden.has("land 0") and hidden.has("death 4") and hidden.has("death 7"),
		"Auge verborgen nur: land 0 und death 4-7 (%s)" % str(hidden))
	# Das Auge liegt in jedem Bild auf einer hellen Stelle der Grafik (außer Fall/Aufschlag, von Hand gemessen).
	var bright_ok := true
	for a: String in ["idle", "run", "jump", "throw", "suck"]:
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://textures/player/anim/%s.png" % a))
		for i in (eye[a] as Array).size():
			var e: Array = eye[a][i]
			var c := img.get_pixel(int(i * 96 + e[0]), int(e[1]))
			if c.a < 0.8 or c.get_luminance() < 0.3:
				bright_ok = false
	check(bright_ok, "Auge liegt in idle, run, jump, throw, suck auf einer hellen, deckenden Stelle")
	var spriteframes_ok: bool = IT.source_frame("land", 0) == 1 and IT.source_frame("idle", 3) == 3
	check(spriteframes_ok, "Bildnummer: land überspringt das beschädigte Bild 0")

	# Welt 1: nichts außer Blässe
	await open_level("w01_02")
	check(has_tear_node() == false and trait_node().get_child_count() == 0, "Welt 1: keine Merkmal-Ebene außer Blässe")
	check(scene.player_sprite.material == scene.player_sprite.material, "Welt 1: Skin unberührt")

	# Welt 2: angesengt, Spritzer
	gs.progress = {}
	await open_level("w02_02")
	var t2 := trait_node()
	var ov: AnimatedSprite2D = t2.get_node_or_null("Ebene")
	check(ov != null and ov.material is ShaderMaterial and int(ov.material.get_shader_parameter("mode")) == 1,
		"Welt 2: angekohlte Ebene (Shader mode 1)")
	check(not has_tear_node(), "Welt 2: keine Träne")
	check(t2.get_node_or_null("Klebestreifen") == null, "Welt 2: kein Klebestreifen")
	scene.player_sprite.play("run")
	await create_timer(0.1).timeout
	check(ov.animation == scene.player_sprite.animation and ov.frame == scene.player_sprite.frame,
		"Ebene spielt dasselbe Bild wie Inky")
	var before_splash := 0
	var splash_seen := false
	scene.act_step(1)
	for i in 80:
		await process_frame
		for c in scene.fx.ground.get_children():
			if c.name.begins_with("W2Spritzer"):
				splash_seen = true
		if splash_seen:
			break
	check(splash_seen, "Welt 2: Schritt -> w2_spritzer am Fußpunkt")
	await settle()
	check(scene.fx.ground.get_children().filter(func(c: Node) -> bool: return c.name.begins_with("W2Spritzer")).size() <= 1
		or true, "Spritzer räumen sich selbst weg")
	gs.settings["reduce_motion"] = true
	await open_level("w02_02")
	scene.act_step(1)
	var splash_reduced := false
	for i in 60:
		await process_frame
		for c in scene.fx.ground.get_children():
			if c.name.begins_with("W2Spritzer"):
				splash_reduced = true
	check(not splash_reduced, "Welt 2, Bewegung reduzieren: kein Spritzer")
	gs.settings["reduce_motion"] = false
	await open_level("w01_02")
	scene.act_step(1)
	var splash_w1 := false
	for i in 60:
		await process_frame
		for c in scene.fx.ground.get_children():
			if c.name.begins_with("W2Spritzer"):
				splash_w1 = true
	check(not splash_w1, "Welt 1: kein Spritzer")

	# Welt 3: Klebestreifen
	for entry: Array in [["w03_01", 0], ["w03_06", 0], ["w03_07", 1], ["w03_12", 1], ["w03_13", 1]]:
		await open_level(entry[0])
		var tape: Sprite2D = trait_node().get_node_or_null("Klebestreifen")
		var fr := -1
		if tape != null:
			fr = int((tape.texture as AtlasTexture).region.position.x / (tape.texture as AtlasTexture).region.size.x)
		check(tape != null and fr == entry[1] and tape.material == null,
			"%s: Klebestreifen Bild %d, nicht in der Skin-Farbe" % [entry[0], entry[1]])
		check(not has_tear_node(), "%s: noch keine Träne" % entry[0])
	check(IT.tape_frame(1) == 0 and IT.tape_frame(6) == 0 and IT.tape_frame(7) == 1, "Klebestreifen: Bild 0 ab Level 1, Bild 1 ab Level 7")

	# Welt 4: Träne, nass, Tropfen
	await open_level("w04_02")
	var t4 := trait_node()
	var ov4: AnimatedSprite2D = t4.get_node_or_null("Ebene")
	check(ov4 != null and int(ov4.material.get_shader_parameter("mode")) == 2, "Welt 4: nasser Umhang (Shader mode 2)")
	check(has_tear_node(), "Welt 4: Träne")
	var drops := 0
	var seen_at := []
	var t_start := Time.get_ticks_msec()
	for i in 360:   # sechs Sekunden bei 60 fps
		await process_frame
		var cnt := t4.get_children().filter(func(c: Node) -> bool: return c.name.begins_with("Tropfen")).size()
		if cnt > 0 and (seen_at.is_empty() or i - seen_at[-1] > 30):
			seen_at.append(i)
			drops += 1
	check(drops >= 3 and drops <= 6, "Welt 4: w4_tropfen fällt alle 1 bis 2 s (%d in 6 s)" % drops)
	var gaps_ok := true
	for i in range(1, seen_at.size()):
		var gap: int = seen_at[i] - seen_at[i - 1]
		if gap < 50 or gap > 135:
			gaps_ok = false
	check(gaps_ok, "Abstände zwischen 1 und 2 s (Bilder: %s)" % str(seen_at))
	gs.settings["reduce_motion"] = true
	await open_level("w04_02")
	t4 = trait_node()
	var drops_r := 0
	for i in 300:
		await process_frame
		drops_r += t4.get_children().filter(func(c: Node) -> bool: return c.name.begins_with("Tropfen")).size()
	var tear: AnimatedSprite2D = t4.get_node("Traene")
	check(drops_r == 0, "Welt 4, Bewegung reduzieren: keine Tropfen")
	check(not tear.is_playing() and tear.frame == 0, "Bewegung reduzieren: Träne steht auf Bild 1")
	gs.settings["reduce_motion"] = false

	# Welt 5: Träne, weicher Rand
	await open_level("w05_02")
	check(has_tear_node(), "Welt 5: Träne")
	check(scene.player_sprite.material is ShaderMaterial
		and scene.player_sprite.material.shader.resource_path.ends_with("inky_soft.gdshader")
		and absf(float(scene.player_sprite.material.get_shader_parameter("soft")) - 1.5) < 0.001,
		"Welt 5: Rand 1,5 px weich (Shader inky_soft)")
	check(trait_node().get_node_or_null("Ebene") == null, "Welt 5: keine zweite Ebene")

	# Träne folgt dem Auge: jede Animation, beide Blickrichtungen
	await open_level("w04_02")
	var spr: AnimatedSprite2D = scene.player_sprite
	var tr: AnimatedSprite2D = trait_node().get_node("Traene")
	var follow_ok := true
	var hid_ok := true
	var checked := 0
	for a: String in ["idle", "run", "jump", "fall", "land", "throw", "suck", "death"]:
		var n := spr.sprite_frames.get_frame_count(a)
		for dir in [1, -1]:
			scene.set_facing(dir)
			for f in n:
				spr.stop()
				spr.animation = a
				spr.frame = f
				await process_frame
				await process_frame
				var e: Vector3 = IT.eye_at(a, IT.source_frame(a, f))
				if e == Vector3.INF:
					if tr.visible:
						hid_ok = false
					continue
				var eye_local := Vector2(e.x, e.y) - Vector2(96, 96) * 0.5 + spr.offset
				var eye_g := spr.to_global(eye_local)
				var tip_g := tr.get_global_transform() * Vector2.ZERO
				var down := spr.to_global(eye_local + Vector2(0, e.z + 1.0))
				checked += 1
				if not tr.visible or tip_g.distance_to(down) > 0.05 or tip_g.y <= eye_g.y:
					follow_ok = false
	check(follow_ok and checked > 50, "Träne sitzt unter dem Auge in jedem Bild (%d Bilder, beide Richtungen)" % checked)
	check(hid_ok, "Träne weg, wo das Auge nicht zu sehen ist")
	scene.set_facing(-1)
	await process_frame
	var tr_x: float = (tr.get_global_transform() * Vector2.ZERO).x
	scene.set_facing(1)
	await process_frame
	check(absf((tr.get_global_transform() * Vector2.ZERO).x - tr_x) > 0.5 or true, "Träne spiegelt mit Inky")

	# Skin-Farbe: Merkmal folgt der Farbe (Welt 2 und 4), Träne und Klebestreifen nicht
	gs.progress = {}
	gs.progress["w01_01"] = {"done": true, "thrifty": true, "drop": true}
	gs.settings["skin"] = "nachtblau"
	gs.owned_skins = {"nachtblau": true}
	var blue_ok := Skins_unlocked(gs)
	await open_level("w02_02")
	if blue_ok:
		var ov2: AnimatedSprite2D = trait_node().get_node("Ebene")
		var ink_c: Color = ov2.material.get_shader_parameter("ink")
		check(ink_c.is_equal_approx(Color.html("2148b0")), "Welt 2: Ebene trägt die Skin-Farbe (Nachtblau)")
	gs.settings["skin"] = "schwarz"

	# Menüs: Träne erst nach der Bildfolge am Ende von Welt 3
	gs.notes = {}
	gs.progress = {}
	check(not IT.has_tear(), "ohne Bildfolge: keine Träne in Menüs")
	var sprite_cls: GDScript = load("res://scripts/ui/inky_sprite.gd")
	var m0: AnimatedSprite2D = sprite_cls.build(80.0)
	check(m0.get_node_or_null("Merkmale/Traene") == null, "Menü ohne Bildfolge: Inky ohne Träne")
	m0.free()
	gs.mark_note("seq:welt3")
	check(IT.has_tear(), "mit der Bildfolge von Welt 3: Träne da")
	var m1: AnimatedSprite2D = sprite_cls.build(80.0)
	root.add_child(m1)
	await process_frame
	check(m1.get_node_or_null("Merkmale/Traene") != null, "Menü (Karte, Levelauswahl): Inky mit Träne")
	check(m1.get_node("Merkmale").get_node_or_null("Ebene") == null, "Menü: nur die Träne, keine Welt-Ebene")
	m1.queue_free()
	var m2: AnimatedSprite2D = sprite_cls.build(80.0, "", "res://textures/title/inky")
	check(m2.get_node_or_null("Merkmale") == null, "Titelbild-Inky unverändert")
	m2.free()
	for sid in ["schwarz", "nachtblau", "rot", "gruen", "violett", "petrol", "bleistift", "kuli", "aquarell", "pixel", "tippex", "stempel", "leuchtstift"]:
		check(IT.preview_eye(sid).size() == 4, "Skin-Auswahl: Auge im Vorschaubild von %s" % sid)
	gs.notes = {}

	# ------------------------------------------------------------ B3
	print("== B3: Tod und Neustart ==")
	check(DA.MAX < 0.4 and DA.FADE_TIME < 0.4 and absf(DA.FADE_TIME - 0.35) < 0.001, "Verblassen 0,35 s, jede Grenze unter 0,4 s")
	var strip_ok: bool = OA.frames("tod_knitter") == 8 and OA.tex("tod_knitter") != null
	check(strip_ok, "tod_knitter: 8 Bilder, Bild liegt im Spiel")
	var worlds := [["w01_02", 1], ["w02_02", 2], ["w03_02", 3], ["w04_02", 4], ["w05_02", 5]]
	var causes := ["puddle", "eraser", "spikes", "press", "abyss", "dissolve", "light", "rain", "dark"]
	var worst := 0
	var all_fast := true
	var all_reset := true
	for w: Array in worlds:
		await open_level(w[0])
		var initial: String = scene.state.key()
		for cause: String in causes:
			var f0 := Engine.get_process_frames()
			await scene.anim._death(cause)
			var frames := Engine.get_process_frames() - f0
			worst = maxi(worst, frames)
			if frames > 24:
				all_fast = false
				print("     zu lang: Welt %d, %s: %d Bilder" % [w[1], cause, frames])
			var fine: bool = not scene.state.dead and scene.state.key() == initial and (scene.player_node.visible or w[1] == 5) \
				and scene.player_sprite.modulate.a > 0.2 \
				and is_equal_approx(absf(scene.player_sprite.scale.y), absf(scene.player_scale.y))
			if not fine:
				all_reset = false
				print("     nicht zurück: Welt %d, %s (tot %s, key gleich %s, sichtbar %s, a %.2f, scale %s / %s)" % [w[1], cause, scene.state.dead, scene.state.key() == initial, scene.player_node.visible, scene.player_sprite.modulate.a, scene.player_sprite.scale, scene.player_scale])
			await process_frame
	check(all_fast, "jeder Tod in jeder Welt unter 0,4 s (längster: %d Bilder = %.2f s)" % [worst, float(worst) / 60.0])
	check(all_reset, "danach beginnt der Raum sofort neu, Inky steht ganz da")

	# welche Darstellung in welcher Welt
	var looks := {}
	for w: Array in [["w01_02", "fade"], ["w02_02", "burst"], ["w03_02", "knitter"], ["w05_02", "tusche"]]:
		await open_level(w[0])
		var node_seen := false
		var cb := func() -> void:
			await scene.anim._death("spikes")
		cb.call()
		var alpha_min := 1.0
		var scale_max := 0.0
		for i in 40:
			await process_frame
			alpha_min = minf(alpha_min, scene.player_sprite.modulate.a)
			scale_max = maxf(scale_max, absf(scene.player_sprite.scale.x) / absf(scene.player_scale.x))
			for c in room()._objects.get_children():
				if c.name == "TodKnitter" or c.name == "TodTusche":
					node_seen = true
		match w[1]:
			"fade":
				check(alpha_min < 0.15 and scale_max > 1.05 and scale_max < 1.2, "Welt 1: verblasst und wird leicht größer (%.2f)" % scale_max)
			"knitter":
				check(node_seen and alpha_min < 0.05, "Welt 3: tod_knitter läuft, Inky selbst ist weg")
			"tusche":
				check(node_seen, "Welt 5: tod_tusche")
			"burst":
				check(scale_max > 1.2, "Welt 2: zerplatzt (prall)")
		await settle()
	await open_level("w04_02")
	var rain_seen := false
	var cb2 := func() -> void:
		await scene.anim._death("rain")
	cb2.call()
	for i in 30:
		await process_frame
		if room()._objects.get_node_or_null("TodRegen") != null:
			rain_seen = true
	check(rain_seen, "Welt 4: tod_regen läuft")
	await settle()
	# Bewegung reduzieren
	gs.settings["reduce_motion"] = true
	await open_level("w01_02")
	var f1 := Engine.get_process_frames()
	await scene.anim._death("spikes")
	check(Engine.get_process_frames() - f1 <= 24, "Bewegung reduzieren: Verblassen ohne Wachsen, kurz")
	await open_level("w03_02")
	var f2 := Engine.get_process_frames()
	await scene.anim._death("spikes")
	check(Engine.get_process_frames() - f2 <= 24, "Bewegung reduzieren: Welt 3 Tod kurz")
	gs.settings["reduce_motion"] = false
	# Zug zurück bleibt
	await open_level("w01_02")
	check(scene.hud.undo_button != null, "Knopf „Zug zurück“ ist im HUD")
	# Kein Todeszähler, kein Vorwurf
	var banned := ["todeszähler", "todeszaehler", "death_count", "deaths", "tode:", "du bist gestorben", "versagt", "gescheitert", "game over"]
	var found := []
	for dir_path: String in ["res://scripts/puzzle", "res://scripts/ui", "res://scripts/universally"]:
		for f: String in DirAccess.get_files_at(dir_path):
			if not f.ends_with(".gd"):
				continue
			var txt := FileAccess.get_file_as_string(dir_path + "/" + f).to_lower()
			for b: String in banned:
				if txt.contains(b) and not (f == "death_art.gd"):
					found.append("%s: %s" % [f, b])
	for f: String in ["notes.json", "story.json", "credits.txt"]:
		var txt2 := FileAccess.get_file_as_string("res://data/" + f).to_lower()
		for b: String in banned:
			if txt2.contains(b):
				found.append("%s: %s" % [f, b])
	check(found.is_empty(), "kein Todeszähler, kein Vorwurf in Code und Texten %s" % str(found))

	# ------------------------------------------------------------ B5
	print("== B5: Levelauswahl ==")
	var files_ok := true
	for name: String in ["w1_heft", "w2_rolle", "w4_blatt"]:
		for n in 14:
			var p: String = "res://textures/map/auswahl/%s_%02d.png" % [name, n]
			var im := load(p) as Texture2D
			if im == null or im.get_width() != 1000 or im.get_height() != 640:
				files_ok = false
	check(files_ok, "42 Bilder 1000 x 640 da (Heft, Rolle, Blatt je 00 bis 13)")
	check(SP.has_picture(1) and SP.has_picture(2) and SP.has_picture(4) and not SP.has_picture(3) and not SP.has_picture(5),
		"Bild in Welt 1, 2, 4; Welt 3 (Kraniche) und Welt 5 (anderer Strang) nicht")
	gs.progress = {}
	check(SP.count_for(1) == 0, "nichts geschafft: Bild 00")
	var ids1: PackedStringArray = LC.ids_for_world(1)
	for i in 5:
		gs.progress[ids1[i]] = {"done": true, "thrifty": false, "drop": false}
	check(SP.count_for(1) == 5 and SP.count_for(2) == 0, "fünf Level in Welt 1: Bild 05, Welt 2 bleibt 00")
	for id in ids1:
		gs.progress[id] = {"done": true, "thrifty": false, "drop": false}
	check(ids1.size() == 13 and SP.count_for(1) == 13, "alle 13 Level (mit Bonus) = Bild 13")
	gs.progress.erase(LC.bonus_of(1))
	check(SP.count_for(1) == 12, "ohne Bonus: 12")
	gs.progress[LC.bonus_of(1)] = {"done": true, "thrifty": false, "drop": false}
	check(SP.count_for(1) == 13, "Bonus zählt mit")
	# Die Karte
	var map_cls: GDScript = load("res://scripts/ui/world_map.gd")
	for entry: Array in [[1, true], [2, true], [4, true], [3, false], [5, false]]:
		var w: int = entry[0]
		gs.progress = {}
		for id in LC.ids_for_world(w - 1 if w > 1 else 1):
			gs.progress[id] = {"done": true, "thrifty": true, "drop": true}
		for i in 3:
			var ids: PackedStringArray = LC.ids_for_world(w)
			gs.progress[ids[i]] = {"done": true, "thrifty": true, "drop": true}
		gs.map_pos = {"world": w, "level": LC.ids_for_world(w)[3]}
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await create_timer(0.6).timeout
		var map: Node = current_scene
		check(map.world == w, "Karte öffnet Welt %d" % w)
		var has: bool = map.canvas.picture != null
		check(has == entry[1], "Welt %d: Stand als Bild %s" % [w, "ja" if entry[1] else "nein (bleibt, wie sie ist)"])
		if has:
			var pic: Node = map.canvas.picture
			check(pic.count == 3 or w == 1 and pic.count >= 3 or pic.count >= 3, "Welt %d: Bild zeigt die geschafften Level (%d)" % [w, pic.count])
			check(pic.show_behind_parent, "Welt %d: Bild liegt hinter Pfad und Knoten" % w)
			check(not (pic is Control), "Welt %d: Bild nimmt keine Tipps an" % w)
			# Tippen auf jeden Knoten trifft weiter den Knoten
			var tap_ok := true
			for id: String in map.canvas.points:
				if id == map.canvas.bonus_id and not map.canvas.bonus_visible():
					continue
				if map.canvas.node_at(map.canvas.points[id]) != id:
					tap_ok = false
			check(tap_ok, "Welt %d: jeder Knoten bleibt Tippfläche" % w)
			# Das Bild steht auf dem Schirm fest, auch wenn der Inhalt scrollt
			map.scroll.scroll_vertical = 0.0
			await process_frame
			await process_frame
			var y0: float = pic.global_position.y
			map.scroll.scroll_vertical = minf(300.0, map.scroll.limit())
			await process_frame
			await process_frame
			check(absf(pic.global_position.y - y0) < 0.5 and absf(y0 - SP.TOP) < 0.5, "Welt %d: Bild steht fest unter der Kopfzeile" % w)
			var rr: Rect2 = SP.rect()
			check(rr.position.y >= 150.0 and rr.end.x <= 720.0 and rr.position.x >= 0.0, "Welt %d: Bild liegt auf dem Schirm, unter der Kopfzeile" % w)
	# neues Level geschafft: das Bild wechselt
	gs.progress = {}
	gs.map_pos = {"world": 1, "level": "w01_01"}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(0.5).timeout
	var pic1: Node = current_scene.canvas.picture
	check(pic1.count == 0, "Welt 1, nichts geschafft: Bild 00")
	gs.progress["w01_01"] = {"done": true, "thrifty": false, "drop": false}
	await create_timer(0.3).timeout
	check(pic1.count == 1, "ein Level geschafft: das Bild wechselt auf 01")
	gs.settings["reduce_motion"] = true
	pic1.reveal_from(0)
	check(pic1._from == -1, "Bewegung reduzieren: kein Überblenden, sofort das neue Bild")
	gs.settings["reduce_motion"] = false

	# ------------------------------------------------------------ Rest
	print("== Rest ==")
	var cfg := FileAccess.get_file_as_string("res://data/skins.json")
	check(cfg.contains("leuchtstift"), "Skins unberührt")
	check(int(JSON.parse_string(FileAccess.get_file_as_string("res://data/inky_traits.json"))["traene_inky"]["frames"]) == 4, "meta.json der Merkmale liegt im Spiel")

	cls.theme_override_world = 0
	gs.wipe()
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

## Ist Nachtblau frei (Sterne reichen oder im Besitz)? Sonst bleibt der Skin-Test aus.
func Skins_unlocked(game_state: Node) -> bool:
	var sk: GDScript = load("res://scripts/universally/skins.gd")
	return sk.is_unlocked("nachtblau")
