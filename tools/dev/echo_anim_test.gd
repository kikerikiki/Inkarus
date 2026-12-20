extends SceneTree

## Wurf, Echo und Zurückholen (Auftrag Wurf/Echo, Fassung 3):
##   godot --headless --path game --script res://../tools/dev/echo_anim_test.gd
## Geprüft wird über echte Touch-Ereignisse, was man sieht:
##   - das stehende Echo ist `echo_dry`: höchstens das feste Material seines
##     Skins (Tusche und Stile: keines), Modulate Weiß, kein laufender Tween,
##     60 Frames lang dieselbe Position, Fußlinie und Maßstab wie Inky
##   - das Geschoss erscheint am Abwurfpunkt (86, 36) des 96er-Bilds, nach
##     links gespiegelt; nie zugleich mit der Kugel im Streifen; es fliegt in
##     Flugrichtung gedreht und nicht in Zellschritten
##   - Zurückholen: Echo zerfließt, Geschoss fliegt zu Inky, Inky spielt `suck`
##   - verlorener Wurf: danach bleibt kein Echo-Node
##   - nasses Echo (Welt 3): steht als `echo_wet` mit Tropfen, wird `echo_dry`,
##     wenn die Regeln es trocknen
##   - Undo und Neustart: die Echo-Nodes entsprechen genau dem Zustand
##   - Skin: nasse Bilder in Skin-Farbe, trockenes Echo in deren gedecktem Ton
##   - Stil-Skin: eigene Streifen für alles, nirgends ein Material; nur `pixel`
##     ungefiltert
##   - Inky auf einem Echo ist tiefer gezeichnet, sein Node nicht; am Boden,
##     nach dem Absteigen und nach Undo ist der Versatz weg
##   - Zittern beim letzten Stück nicht bei „Bewegung reduzieren“
##   - eine vorgemerkte Eingabe wird nicht später ausgeführt als früher
## Exit-Code 0 = alles grün.

const ROOM_DIR := "res://../build/death_rooms/"
const FLAT := "#########\n#.......#\n#...S...E\n#########\n"

var failures := 0
var scene: Node
var skins: GDScript
var echo_cls: GDScript
var rules: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func send(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.index = 0
	Input.parse_input_event(e)

func tap(cell: Vector2i) -> void:
	var at: Vector2 = scene.cell_screen(cell)
	send(at, true)
	await process_frame
	send(at, false)
	await process_frame

## Zieht und lässt los; kehrt direkt nach dem Loslassen zurück.
func drag(from: Vector2i, to: Vector2i) -> void:
	var a: Vector2 = scene.cell_screen(from)
	var b: Vector2 = scene.cell_screen(to)
	send(a, true)
	await process_frame
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * b
	e.index = 0
	Input.parse_input_event(e)
	await process_frame
	send(b, false)

## Wartet, bis die Aktion fertig ist UND nichts Sichtbares mehr läuft.
func settle() -> void:
	for i in 200000:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			break
	await process_frame

func load_room(name: String, grid: String, header := "# ink: 3\n") -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOM_DIR))
	var path := ROOM_DIR + "echotest_%s.txt" % name
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: Echo\n# par: 1\n" + header + grid)
	f.close()
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	check(scene.state != null, "Raum %s lädt" % name)

## Alle Echo-Nodes, die irgendwo hängen (Raum und Effekte).
func echo_nodes() -> Array:
	var out: Array = []
	for room: Node in scene.rooms:
		for n: Node in room._objects.get_children():
			if n.get_script() == echo_cls and not n.is_queued_for_deletion():
				out.append(n)
	for n: Node in scene.effects.get_children():
		if n.get_script() == echo_cls and not n.is_queued_for_deletion():
			out.append(n)
	return out

## Die Echo-Nodes des Raums entsprechen genau dem Zustand.
func nodes_match_state(what: String) -> void:
	var room: Node = scene.current_room()
	var want := {}
	for c: Vector2i in scene.state.statues:
		want[c] = false
	for c: Vector2i in scene.state.wet:
		want[c] = true
	var ok := echo_nodes().size() == want.size()
	for c: Vector2i in want:
		var n: Node2D = room.echo_node(c)
		if n == null:
			ok = false
			continue
		var wet: bool = want[c]
		ok = ok and n.is_settled() and n.fig.animation == (&"echo_wet" if wet else &"echo_dry")
		ok = ok and n.position.is_equal_approx(room.grid.cell_center(c))
		ok = ok and n.drops.visible == wet
		if wet:
			ok = ok and n.drops.count == clampi(int(scene.state.wet[c]), 1, 3)
	check(ok, "%s: Echo-Nodes entsprechen dem Zustand (%d Nodes, %d Echos)" % [what, echo_nodes().size(), want.size()])
	check(scene.anim.shots().is_empty() and scene.current_room()._echo_holds.is_empty(),
		"%s: kein Geschoss unterwegs, nichts wartet" % what)

func is_white(c: Color) -> bool:
	return c == Color(1, 1, 1, 1)

## Das stehende trockene Echo auf `cell`: starr und grau.
func check_dry(cell: Vector2i, what: String) -> void:
	var n: Node2D = scene.current_room().echo_node(cell)
	check(n != null, "%s: Echo-Node steht auf %s" % [what, cell])
	if n == null:
		return
	check(n.fig.animation == &"echo_dry" and n.fig.animation == &"echo_dry",
		"%s: Sprite ist echo_dry (ist %s)" % [what, n.fig.animation])
	var tex: AtlasTexture = n.fig.sprite_frames.get_frame_texture(n.fig.animation, n.fig.frame)
	var id := str(skins.current()["id"])
	var mat: Material = skins.echo_material(id, 0.0)
	var plain: bool = id == "schwarz"
	if plain:
		check(tex.atlas.resource_path == skins.DEFAULT_ANIM_DIR + "/echo_dry.png", "%s: Bild stammt aus echo_dry.png" % what)
	else:
		# Lauf N3: gebackenes Bild des Skins (Quelle echo_dry.png, im Stil des Skins gerechnet), kein Material
		mat = null
		check(load("res://scripts/puzzle/echo_skin.gd").is_baked(tex, id), "%s: gebackenes Bild des Skins (echo_dry)" % what)
	check((mat == null) and n.fig.material == mat and n.material == null and not n.fig.use_parent_material,
		"%s: %s" % [what, "kein Material" if plain else "kein Material (Stil ist gebacken)"])
	if mat != null:
		check(not (mat as ShaderMaterial).shader.code.contains("TIME"), "%s: im Material läuft nichts" % what)
	check(is_white(n.modulate) and is_white(n.self_modulate) and is_white(n.fig.modulate)
		and is_white(n.fig.self_modulate), "%s: Modulate genau Weiß" % what)
	# auch kein Vorfahr färbt oder blendet
	var p: Node = n.get_parent()
	var clean := true
	while p != null and p is CanvasItem:
		clean = clean and is_white((p as CanvasItem).modulate) and (p as CanvasItem).material == null
		p = p.get_parent()
	check(clean, "%s: kein Vorfahr färbt das Echo (Welt-Thema, Raum)" % what)
	check(not n.fig.is_playing() and not n.is_processing() and not n.has_meta("move"),
		"%s: keine laufende Animation, kein _process, kein Bewegungs-Tween" % what)
	# Fremde Tweens (Inkys Blässe 0,15 s, Meldungszeile 0,25 s) auslaufen
	# lassen; danach darf im ganzen Baum keiner mehr laufen.
	var running := 0
	for i in 2000:
		running = 0
		for tw: Tween in get_processed_tweens():
			if tw.is_valid() and tw.is_running():
				running += 1
		if running == 0 or i > 1500:
			break
		await create_timer(0.02).timeout
	check(running == 0, "%s: kein Tween läuft (%d)" % [what, running])
	check(not n.drops.visible, "%s: keine Tropfen am trockenen Echo" % what)
	# 60 Frames: Position, Bild, Größe unverändert
	var pos: Vector2 = n.fig.global_position
	var xf: Transform2D = n.fig.global_transform
	var frame: int = n.fig.frame
	var same := true
	for i in 60:
		await process_frame
		same = same and n.fig.global_position == pos and n.fig.global_transform == xf \
			and n.fig.frame == frame and n.fig.animation == &"echo_dry" \
			and n.fig.material == mat and is_white(n.fig.modulate) and is_white(n.modulate)
	check(same, "%s: 60 Frames lang dieselbe Pixelposition, dasselbe Bild" % what)
	# Fußlinie und Maßstab wie Inky
	var ps: AnimatedSprite2D = scene.player_sprite
	check(is_equal_approx(absf(n.fig.scale.x), absf(scene.player_scale.x))
		and is_equal_approx(n.fig.scale.y, scene.player_scale.y),
		"%s: Maßstab wie Inky (%.3f gegen %.3f)" % [what, n.fig.scale.y, scene.player_scale.y])
	# Inkys Node steht auf dem Zellmittelpunkt, sein Sprite sitzt darin
	# versetzt; beim Echo muss es derselbe Versatz sein (Füße am Zellboden).
	var foot_echo: float = n.fig.position.y
	check(n.position.is_equal_approx(scene.current_room().grid.cell_center(cell))
		and is_equal_approx(foot_echo, ps.position.y) and n.fig.offset == ps.offset * Vector2(0, 1),
		"%s: Fußlinie wie Inky (Versatz in der Zelle %.2f gegen %.2f)" % [what, foot_echo, ps.position.y])

## Wirft von `from` nach `to` und beobachtet das Geschoss bis zum Stillstand.
func watch_throw(from: Vector2i, to: Vector2i, dir: int, what: String) -> void:
	await drag(from, to)
	var start := Vector2.INF
	var expect := Vector2.INF
	var two_balls := 0
	var early_node := 0
	var points: Array = []
	var wrong_rot := 0
	var max_step := 0.0
	var last := Vector2.INF
	var saw_spawn := false
	var saw_throw := false
	var room: Node = scene.current_room()
	for i in 200000:
		await process_frame
		var ps: AnimatedSprite2D = scene.player_sprite
		if ps.animation == &"throw":
			saw_throw = true
		var shots: Array = scene.anim.shots()
		if not shots.is_empty():
			var fx: Node2D = shots[0]
			if fx.visible:
				if start == Vector2.INF:
					start = fx.start_pos
					# erwarteter Punkt, unabhängig nachgerechnet
					var sc: Vector2 = ps.scale
					expect = scene.player_node.position + ps.position \
						+ Vector2((86.0 - 48.0) * absf(sc.x) * float(dir), (36.0 - 48.0) * sc.y)
				if ps.animation == &"throw" and ps.frame < 7:
					two_balls += 1
				points.append(fx.position)
				if last != Vector2.INF:
					max_step = maxf(max_step, fx.position.distance_to(last))
				last = fx.position
				if fx.phase == 1 and signf(cos(fx.rotation)) != float(dir):
					wrong_rot += 1
			if room.echo_node(to) != null:
				early_node += 1
		var n: Node2D = room.echo_node(to)
		if n != null and n.fig.animation == &"echo_spawn":
			saw_spawn = true
		if not scene._busy and not scene.anim.visuals_busy():
			break
	check(saw_throw, "%s: Inky spielt throw" % what)
	check(start != Vector2.INF and start.distance_to(expect) < 1.5,
		"%s: Geschoss startet am Punkt (86, 36)%s (ist %s, erwartet %s)" % [
		what, " gespiegelt" if dir < 0 else "", start, expect])
	check(signf(start.x - scene.player_node.position.x) == float(dir),
		"%s: Abwurfpunkt liegt auf der Blickseite" % what)
	check(two_balls == 0, "%s: nie zwei Kugeln (Geschoss erst, wenn throw keine Tinte mehr zeigt)" % what)
	check(early_node == 0, "%s: kein Echo, solange das Geschoss fliegt" % what)
	var distinct := {}
	for p: Vector2 in points:
		distinct[p] = true
	check(distinct.size() >= 8 and max_step < 72.0 * 0.5,
		"%s: Flug weich berechnet (%d verschiedene Positionen, größter Sprung %.1f px)" % [what, distinct.size(), max_step])
	check(wrong_rot == 0, "%s: Geschoss in Flugrichtung gedreht" % what)
	check(saw_spawn, "%s: Echo entsteht mit echo_spawn" % what)
	check(scene.state.statues.has(to) or scene.state.wet.has(to), "%s: Echo steht laut Regeln auf %s" % [what, to])

func _run() -> void:
	await process_frame
	var gs := root.get_node("GameState")
	gs.save_path = "res://../build/echo-anim-progress.save"
	gs.progress = {}
	for i in 40:
		gs.progress["x%02d" % i] = {"done": true, "thrifty": true, "drop": true}
	gs.settings["skin"] = "schwarz"
	create_timer(180).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	root.size = Vector2i(360, 800)
	skins = load("res://scripts/universally/skins.gd")
	echo_cls = load("res://scripts/puzzle/echo_sprite.gd")
	rules = load("res://scripts/puzzle/puzzle_rules.gd")
	print("== Wurf / Echo / Zurückholen ==")
	await _check_throw_and_dry()
	await _check_suck()
	await _check_lost()
	await _check_wet()
	await _check_undo_restart()
	await _check_skin()
	await _check_styles()
	await _check_buffer()
	await _check_plate()
	await _check_stand()
	await _check_tremble()
	gs.settings["skin"] = "schwarz"
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

func _check_throw_and_dry() -> void:
	await load_room("wurf", FLAT)
	var me := Vector2i(4, 2)
	await watch_throw(me, Vector2i(7, 2), 1, "Wurf nach rechts")
	await check_dry(Vector2i(7, 2), "Echo rechts")
	check(scene.current_room().echo_node(Vector2i(7, 2)).fig.scale.x > 0.0, "Echo rechts schaut nach rechts")
	await watch_throw(me, Vector2i(1, 2), -1, "Wurf nach links")
	await check_dry(Vector2i(1, 2), "Echo links")
	check(scene.current_room().echo_node(Vector2i(1, 2)).fig.scale.x < 0.0, "Echo links ist gespiegelt")
	nodes_match_state("nach zwei Würfen")

func _check_suck() -> void:
	await load_room("saugen", FLAT)
	var me := Vector2i(4, 2)
	var cell := Vector2i(6, 2)
	await drag(me, cell)
	await settle()
	var node: Node2D = scene.current_room().echo_node(cell)
	await drag(cell, me)
	var saw_dissolve := false
	var saw_shot := false
	var saw_suck := false
	var shot_before_puddle := 0
	var order_ok := true
	for i in 200000:
		await process_frame
		if is_instance_valid(node) and node.fig.animation == &"echo_dissolve":
			saw_dissolve = true
		for fx: Node2D in scene.anim.shots():
			if fx.visible:
				saw_shot = true
				if not saw_dissolve:
					order_ok = false
				if is_instance_valid(node) and not node.is_queued_for_deletion() and node.fig.frame < 4:
					shot_before_puddle += 1
		if scene.player_sprite.animation == &"suck":
			if not saw_shot:
				order_ok = false
			saw_suck = true
		if not scene._busy and not scene.anim.visuals_busy():
			break
	check(saw_dissolve, "Zurückholen: Echo spielt echo_dissolve")
	check(saw_shot and shot_before_puddle == 0, "Zurückholen: Geschoss fliegt erst aus der Lache zu Inky")
	check(saw_suck, "Zurückholen: Inky spielt suck bei der Ankunft")
	check(order_ok, "Zurückholen: Reihenfolge zerfließen, fliegen, auffangen")
	await process_frame
	check(echo_nodes().is_empty() and scene.state.statues.is_empty(), "Zurückholen: kein Echo-Node bleibt")
	check(scene.player_sprite.animation == &"idle", "Zurückholen: Inky steht wieder im Idle")

func _check_lost() -> void:
	await load_room("verloren", "#########\n#.......#\n#.S..x..E\n#########\n")
	await drag(Vector2i(2, 2), Vector2i(5, 2))
	var saw_dissolve := false
	var saw_return := false
	for i in 200000:
		await process_frame
		for n: Node2D in echo_nodes():
			if n.fig.animation == &"echo_dissolve":
				saw_dissolve = true
		# Lauf N12 B1: Im Radiergummi wischt EraserFx das Echo weg (statt echo_dissolve).
		for e in scene.effects.get_children():
			if e.name.begins_with("EraserFx"):
				saw_dissolve = true
		for fx: Node in scene.anim.shots():
			if fx.kind == "return":
				saw_return = true
		if not scene._busy and not scene.anim.visuals_busy():
			break
	await process_frame
	check(scene.state.spent == 1 and scene.state.statues.is_empty() and scene.state.wet.is_empty(),
		"verlorener Wurf: Tinte verbraucht, kein Echo im Zustand")
	check(saw_dissolve, "verlorener Wurf: echo_dissolve am Ziel")
	check(not saw_return, "verlorener Wurf: kein Rückflug")
	check(echo_nodes().is_empty(), "verlorener Wurf: kein Echo-Node bleibt (%d)" % echo_nodes().size())
	check(scene.effects.get_child_count() == 0, "verlorener Wurf: keine Effekte bleiben hängen")

func _check_wet() -> void:
	await load_room("nass", FLAT, "# ink: 3\n# wet: on\n")
	var me := Vector2i(4, 2)
	var cell := Vector2i(6, 2)
	await drag(me, cell)
	await settle()
	var n: Node2D = scene.current_room().echo_node(cell)
	check(scene.state.wet.has(cell), "nass: Echo ist laut Regeln nass")
	check(n != null and n.fig.animation == &"echo_wet" and n.fig.animation != &"echo_dry",
		"nass: Sprite ist echo_wet, nicht echo_dry")
	if n == null:
		return
	var tex: AtlasTexture = n.fig.sprite_frames.get_frame_texture(n.fig.animation, n.fig.frame)
	var styled_wet: bool = str(skins.current()["id"]) != "schwarz"
	check(int(tex.region.position.x) == 6 * 96 and (styled_wet or tex.atlas.resource_path.ends_with("anim/echo_spawn.png")),
		"nass: steht auf dem letzten nassen Bild von echo_spawn (Bild 7)")
	check(n.fig.material == (null if styled_wet else skins.material()), "nass: in Skin-Farbe wie Inky")
	check(n.drops.visible and n.drops.count == int(scene.state.wet[cell]),
		"nass: Tropfen zeigen die Restaktionen (%d)" % n.drops.count)
	var pos: Vector2 = n.fig.global_position
	var rigid: bool = not n.fig.is_playing() and not n.is_processing()
	for i in 60:
		await process_frame
		rigid = rigid and n.fig.global_position == pos and n.fig.animation == &"echo_wet"
	check(rigid, "nass: steht starr (60 Frames)")
	var before: int = n.drops.count
	await tap(Vector2i(3, 2))
	await settle()
	check(scene.state.wet.has(cell) and n.drops.count == before - 1 and n.fig.animation == &"echo_wet",
		"nass: nach einer Aktion ein Tropfen weniger (%d), noch nass" % n.drops.count)
	await tap(Vector2i(4, 2))
	var saw_drying := false
	for i in 200000:
		await process_frame
		if is_instance_valid(n) and n.fig.animation == &"echo_drying":
			saw_drying = true
		if not scene._busy and not scene.anim.visuals_busy():
			break
	check(scene.state.statues.has(cell) and not scene.state.wet.has(cell), "nass: die Regeln haben es getrocknet")
	check(saw_drying, "nass: trocknet sichtbar (Bild 8 bis 12)")
	check(is_instance_valid(n) and scene.current_room().echo_node(cell) == n, "nass: derselbe Node trocknet")
	await check_dry(cell, "getrocknetes Echo")
	# Undo: wieder nass, mit dem alten Zeitzünder, sofort
	scene.undo()
	await process_frame
	nodes_match_state("Undo nach dem Trocknen")
	var back: Node2D = scene.current_room().echo_node(cell)
	check(back != null and back.fig.animation == &"echo_wet" and back.drops.count == 1,
		"Undo nach dem Trocknen: wieder nass, ein Tropfen")

func _check_undo_restart() -> void:
	await load_room("undo", FLAT)
	var me := Vector2i(4, 2)
	# Undo mitten im Wurf: nichts bleibt
	await drag(me, Vector2i(6, 2))
	for i in 6:
		await process_frame
	scene.undo()
	await process_frame
	await process_frame
	check(scene.state.spent == 0, "Undo mitten im Wurf: Tinte zurück")
	nodes_match_state("Undo mitten im Wurf")
	check(scene.effects.get_child_count() == 0 and scene.player_sprite.animation == &"idle",
		"Undo mitten im Wurf: kein Geschoss, Inky im Idle")
	for i in 90:
		await process_frame
	nodes_match_state("1,5 s nach dem Undo")
	# Wurf, Schritt, Undo: Echo steht unverändert trocken
	await drag(me, Vector2i(6, 2))
	await settle()
	await tap(Vector2i(3, 2))
	await settle()
	scene.undo()
	await process_frame
	nodes_match_state("Undo eines Schritts")
	await check_dry(Vector2i(6, 2), "Echo nach Undo")
	# Zurückholen, Undo mitten im Zerfließen: Echo steht sofort wieder trocken
	await drag(Vector2i(6, 2), me)
	for i in 6:
		await process_frame
	scene.undo()
	await process_frame
	await process_frame
	nodes_match_state("Undo mitten im Zurückholen")
	await check_dry(Vector2i(6, 2), "Echo nach Undo des Zurückholens")
	# Undo des Wurfs selbst: Echo weg
	scene.undo()
	await process_frame
	await process_frame
	nodes_match_state("Undo des Wurfs")
	check(echo_nodes().is_empty(), "Undo des Wurfs: kein Echo-Node")
	# Neustart mitten im Wurf und danach
	await drag(me, Vector2i(6, 2))
	for i in 6:
		await process_frame
	scene.restart_level()
	await process_frame
	await process_frame
	nodes_match_state("Neustart mitten im Wurf")
	await drag(me, Vector2i(6, 2))
	await settle()
	scene.restart_level()
	await process_frame
	await process_frame
	nodes_match_state("Neustart mit stehendem Echo")
	check(echo_nodes().is_empty(), "Neustart: kein Echo-Node")
	# Undo des Neustarts: Echo steht wieder, trocken
	scene.undo()
	await process_frame
	await process_frame
	nodes_match_state("Undo des Neustarts")
	await check_dry(Vector2i(6, 2), "Echo nach Undo des Neustarts")

func _check_skin() -> void:
	root.get_node("GameState").settings["skin"] = "regen"
	# (120 Sterne aus dem Aufbau: Regen, 110 Sterne, ist frei)
	await load_room("skin", FLAT)
	var me := Vector2i(4, 2)
	var cell := Vector2i(6, 2)
	check(scene.player_sprite.material == skins.body_material("regen"), "Skin Regen: Inky trägt den Skin-Shader")
	await drag(me, cell)
	var shot_ok := true
	var saw_shot := false
	var wet_ok := true
	var saw_wet := false
	var mixed := 0
	var last_w := 1.0
	var steady := true
	for i in 200000:
		await process_frame
		for fx: Node in scene.anim.shots():
			saw_shot = true
			shot_ok = shot_ok and fx.spr.material == null and load("res://scripts/puzzle/echo_skin.gd").is_baked(
				fx.spr.sprite_frames.get_frame_texture(fx.spr.animation, fx.spr.frame), "regen")   # N3: gebacken
		var n: Node2D = scene.current_room().echo_node(cell)
		if n != null and n.fig.animation == &"echo_spawn":
			saw_wet = true
			wet_ok = wet_ok and n.fig.material == null and load("res://scripts/puzzle/echo_skin.gd").is_baked(
				n.fig.sprite_frames.get_frame_texture(n.fig.animation, n.fig.frame), "regen")
		if n != null and n.fig.animation == &"echo_drying" and n.fig.frame < 4:
			# N3: jedes Trockenbild ist ein eigenes gebackenes Bild (nass -> trocken in Stufen, nie zurück)
			var w: float = load("res://scripts/puzzle/echo_skin.gd").wetness("echo_spawn", 7 + n.fig.frame)
			if n.fig.material == null and load("res://scripts/puzzle/echo_skin.gd").is_baked(
					n.fig.sprite_frames.get_frame_texture(n.fig.animation, n.fig.frame), "regen"):
				mixed += 1
				steady = steady and w <= last_w and last_w - w < 0.25
				last_w = w
		if not scene._busy and not scene.anim.visuals_busy():
			break
	check(saw_shot and shot_ok, "Skin regen: Geschoss im Skin-Shader")
	check(saw_wet and wet_ok, "Skin regen: nasse Bilder von echo_spawn in Skin-Farbe")
	check(mixed > 0 and steady, "Skin regen: beim Trocknen geht die Farbe in kleinen Stufen in den trockenen Ton über")
	check(skins.dry_color("schwarz") == Color.WHITE and skins.dry_color("regen") != Color.WHITE,
		"trockener Ton: Tusche grau, Rot getönt")
	await check_dry(cell, "Skin Regen: trockenes Echo")
	root.get_node("GameState").settings["skin"] = "schwarz"

## Skin-Shader auf den Strips des Standardordners (Lauf S1: keine eigenen Strips mehr).
## Der Shader zählt, nicht die Instanz: SkinFx.own_material darf ihn kopieren.
func style_look_ok(id: String, spr: AnimatedSprite2D) -> bool:
	var tex: AtlasTexture = spr.sprite_frames.get_frame_texture(spr.animation, spr.frame)
	var want: ShaderMaterial = skins.body_material(id)
	return spr.material is ShaderMaterial and (spr.material as ShaderMaterial).shader == want.shader \
		and tex.atlas.resource_path.begins_with(skins.DEFAULT_ANIM_DIR + "/")

## Echo-Bilder tragen die Farbe über das Echo-Material, die Strips sind dieselben. Ausnahme (Lauf S2, A4):
## Beim Frosch tragen die Echos den Froschkopf; ihre Streifen liegen in skins/frosch/echo (nur Bild, keine
## Regel), Ankunftsbilder wie ink_shot bleiben die Standardstreifen.
func echo_look_ok(spr: AnimatedSprite2D) -> bool:
	var tex: AtlasTexture = spr.sprite_frames.get_frame_texture(spr.animation, spr.frame)
	if str(skins.current()["id"]) != "schwarz":
		# Lauf N3: mit Skin sind Echo und Geschoss im Stil des Skins gebacken (EchoSkin), ohne Material
		return load("res://scripts/puzzle/echo_skin.gd").is_baked(tex, str(skins.current()["id"])) and spr.material == null
	var path := tex.atlas.resource_path
	if str(skins.current()["id"]) == "frosch" and spr.animation != &"ink_shot":
		return path.begins_with("res://textures/player/skins/frosch/echo/")
	return path.begins_with(skins.DEFAULT_ANIM_DIR + "/")

func _check_styles() -> void:
	var gs := root.get_node("GameState")
	for i in range(40, 65):   # 195 Sterne: alle Skins mit Sternschwelle frei
		gs.progress["x%02d" % i] = {"done": true, "thrifty": true, "drop": true}
	gs.notes["seq:welt3"] = true    # der Frosch kommt mit der Bildfolge
	# Lauf N12: Bambus hängt am Sammelstück von Welt 5
	gs.progress["w05_01"] = {"done": true, "drop": true}
	var ink: Material = skins.material_for("schwarz")
	var inky: GDScript = load("res://scripts/ui/inky_sprite.gd")
	var me := Vector2i(4, 2)
	var cell := Vector2i(6, 2)
	var styles := 0
	for skin: Dictionary in skins.all():
		if str(skin["id"]) in ["schwarz", "katze", "origami"]:   # die Katze und (N14) Gefaltete Hoffnung sind gezeichnet (kein Shader): katze_view_test, n14_b_view_test
			continue
		styles += 1
		var id := str(skin["id"])
		gs.settings["skin"] = id
		check(skins.current()["id"] == id, "Stil %s: gewählt" % id)
		check(ResourceLoader.exists("res://shaders/skins/%s.gdshader" % id), "Skin %s: Shader da" % id)
		var menu: AnimatedSprite2D = inky.build(80.0, id)
		check(style_look_ok(id, menu), "Skin %s: Karte und Menü tragen den Skin-Shader" % id)
		menu.free()
		await load_room("stil_" + id, FLAT)
		var ps: AnimatedSprite2D = scene.player_sprite
		check(ps.animation == &"idle" and style_look_ok(id, ps), "Skin %s: Idle im Skin-Shader" % id)
		var seen := {}
		var wrong := 0
		for step: Array in [["tap", Vector2i(3, 2)], ["tap", me], ["throw", cell], ["suck", cell],
				["throw", cell], ["undo", me]]:
			match step[0]:
				"tap": await tap(step[1])
				"throw": await drag(me, step[1])
				"suck": await drag(step[1], me)
				"undo":
					scene.undo()
			for i in 200000:
				await process_frame
				seen[ps.animation] = true
				if not style_look_ok(id, ps):
					wrong += 1
				for fx: Node in scene.anim.shots():
					seen[&"shot"] = true
					wrong += int(not echo_look_ok(fx.spr))   # N3: das Geschoss ist im Stil gebacken
				var n: Node2D = scene.current_room().echo_node(cell)
				if n != null:
					seen[n.fig.animation] = true
					wrong += int(not echo_look_ok(n.fig))
				if not scene._busy and not scene.anim.visuals_busy():
					break
			await process_frame
			if step[0] == "suck":
				check(ps.animation == &"idle" and style_look_ok(id, ps), "Skin %s: nach dem Einsaugen im Skin-Shader" % id)
		for a: StringName in [&"idle", &"run", &"throw", &"suck", &"shot",
				&"echo_spawn", &"echo_drying", &"echo_dry"]:
			check(seen.has(a), "Stil %s: %s kam vor" % [id, a])
		check(wrong == 0, "Skin %s: Skin-Shader und Standardstreifen in jedem Bild richtig (%d falsch)" % [id, wrong])
		check(ps.animation == &"idle" and style_look_ok(id, ps), "Skin %s: nach Undo wieder im Skin-Shader" % id)
	check(styles == 9, "neun Skins mit Shader geladen (%d)" % styles)
	# Abbruch mitten im Wurf: das Material bleibt das des Skins
	var last_id := str(skins.current()["id"])
	await load_room("stil_abbruch", FLAT)
	await drag(me, cell)
	for i in 200000:
		await process_frame
		if scene.player_sprite.animation == &"throw":
			break
	check(style_look_ok(last_id, scene.player_sprite), "Skin: auch im Wurf im Skin-Shader")
	scene.undo()
	await process_frame
	check(scene.player_sprite.animation == &"idle" and style_look_ok(last_id, scene.player_sprite),
		"Skin: Undo mitten im Wurf, Skin-Shader bleibt")
	await load_room("stil_trocken", FLAT)
	await drag(me, cell)
	await settle()
	await check_dry(cell, "Skin: trockenes Echo")
	# nasses Echo aus den Standardstreifen
	await load_room("stil_nass", FLAT, "# ink: 3\n# wet: on\n")
	await drag(me, cell)
	await settle()
	var wet: Node2D = scene.current_room().echo_node(cell)
	check(wet != null and wet.fig.animation == &"echo_wet" and echo_look_ok(wet.fig),
		"Skin: nasses Echo aus den Standardstreifen")
	# unbekannter Skin im Spielstand: Tusche
	gs.settings["skin"] = "gibtsnicht"
	check(skins.current()["id"] == "schwarz", "unbekannter Skin: Tusche")
	await load_room("stil_unbekannt", FLAT)
	check(scene.player_sprite.material == ink, "unbekannter Skin: Inky in Tusche")
	gs.settings["skin"] = "schwarz"

## Eine vorgemerkte Eingabe läuft nicht später los als vor dem Umbau
## (gemessen: Wurf rund 170 ms, Zurückholen rund 155 ms; frei 267 / 190 ms).
func _check_buffer() -> void:
	await load_room("puffer", FLAT)
	var me := Vector2i(4, 2)
	await drag(me, Vector2i(6, 2))
	var t0 := Time.get_ticks_msec()
	await process_frame
	await tap(Vector2i(3, 2))
	for i in 200000:
		if scene.state.player != me:
			break
		await process_frame
	var dt := Time.get_ticks_msec() - t0
	check(dt < 230, "vorgemerkter Schritt nach dem Wurf startet nach %d ms (früher rund 170)" % dt)
	check(scene.state.statues.has(Vector2i(6, 2)), "Wurf mit vorgemerktem Schritt: Echo steht laut Regeln")
	await settle()
	nodes_match_state("Wurf mit vorgemerktem Schritt")
	await check_dry(Vector2i(6, 2), "Echo nach eiligem Wurf")
	# frei: die Szene nimmt die nächste Eingabe so früh an wie früher
	await tap(me)
	await settle()
	await drag(me, Vector2i(2, 2))
	t0 = Time.get_ticks_msec()
	for i in 200000:
		await process_frame
		if not scene._busy and scene.state.spent == 2:
			break
	dt = Time.get_ticks_msec() - t0
	check(dt < 320, "nach dem Wurf wieder frei nach %d ms (früher rund 267), das Bild läuft weiter" % dt)
	check(scene.anim.visuals_busy(), "der Nachlauf (Geschoss, Echo) hält die Eingabe nicht auf")
	await settle()
	await drag(Vector2i(2, 2), me)
	t0 = Time.get_ticks_msec()
	await process_frame
	await tap(Vector2i(3, 2))
	for i in 200000:
		if scene.state.player != me:
			break
		await process_frame
	dt = Time.get_ticks_msec() - t0
	check(dt < 215, "vorgemerkter Schritt nach dem Zurückholen startet nach %d ms (früher rund 155)" % dt)
	await settle()
	nodes_match_state("Zurückholen mit vorgemerktem Schritt")

## Platte und Tür folgen dem Bild: Die Tür geht auf, wenn das Echo steht,
## nicht schon während das Geschoss fliegt. Läuft schon der nächste Zug,
## gilt sofort der echte Zustand.
func _check_plate() -> void:
	# Auf eine Platte wirft man nicht direkt: Das Echo fällt in die Mulde.
	var grid := "#########
#.......#
#.S....DE
####P####
#########
"
	await load_room("platte", grid)
	var plate_cell := Vector2i(4, 3)
	var over := Vector2i(4, 2)
	var door_cell := Vector2i(7, 2)
	var room: Node = scene.current_room()
	check(room.plate_at(plate_cell) != null and room.door_at(door_cell) != null, "Platte und Tür stehen im Raum")
	await drag(Vector2i(2, 2), over)
	var early := 0
	var flying := 0
	for i in 200000:
		await process_frame
		if not scene.anim.shots().is_empty():
			flying += 1
			if room.door_at(door_cell)._open > 0.0 or room.plate_at(plate_cell)._press > 0.0:
				early += 1
		if not scene._busy and not scene.anim.visuals_busy():
			break
	check(flying > 0 and early == 0, "Tür und Platte bleiben zu, solange das Geschoss fliegt (%d Frames zu früh)" % early)
	await create_timer(0.4).timeout
	check(is_equal_approx(room.door_at(door_cell)._open, 1.0) and is_equal_approx(room.plate_at(plate_cell)._press, 1.0),
		"steht das Echo, ist die Platte gedrückt und die Tür offen")
	check(not rules.is_solid(scene.data, scene.state, door_cell), "laut Regeln ist die Tür offen")
	await check_dry(plate_cell, "Echo in der Mulde (nach Fall)")
	# eilig: Mit dem nächsten Zug zeigt die Tür sofort den echten Zustand
	await load_room("platte_eilig", grid)
	room = scene.current_room()
	await drag(Vector2i(2, 2), over)
	await process_frame
	await tap(Vector2i(3, 2))
	for i in 200000:
		if scene.state.player != Vector2i(2, 2):
			break
		await process_frame
	await process_frame
	check(room.door_at(door_cell)._open > 0.0 or (room.door_at(door_cell)._tween != null and room.door_at(door_cell)._tween.is_running()),
		"eilig: Mit dem nächsten Zug öffnet die Tür sofort")
	await settle()
	nodes_match_state("Wurf auf die Platte, eilig")

## Inky auf dem Echo: tiefer gezeichnet, Logik unverändert.
func _check_stand() -> void:
	await load_room("stand", "#######\n#.....#\n#.S...E\n#######\n")
	var me := Vector2i(2, 2)
	var echo := Vector2i(3, 2)
	var top := Vector2i(3, 1)
	var ps: AnimatedSprite2D = scene.player_sprite
	var rest: float = ps.position.y
	check(scene.get("_inkbar") == null and scene.player_node.get_children().all(
		func(c: Node) -> bool: return c.get("drops") == null),
		"Stand: unter Inky hängt keine Tintenleiste mehr (Lauf C)")
	check(scene.stand_drop() == 0.0, "Stand: am Boden kein Versatz")
	await drag(me, echo)
	await settle()
	check(scene.stand_drop() == 0.0 and ps.position.y == rest, "Stand: neben dem Echo kein Versatz")
	await tap(top)
	for i in 200000:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			break
	var drop: float = scene.stand_drop()
	check(scene.state.player == top and drop > 72.0 * 0.15 and drop < 72.0 * 0.28,
		"Stand: auf dem Echo rund ein Fünftel Zelle tiefer (%.1f px)" % drop)
	check(is_equal_approx(drop, echo_cls.head_drop()) and is_equal_approx(ps.position.y, rest + drop),
		"Stand: genau der Versatz des Echo-Kopfs, am Sprite")
	check(scene.player_node.position.is_equal_approx(scene.cell_pos(top)), "Stand: Inkys Node bleibt auf der Zellmitte")
	# Wurfpunkt folgt der Zeichnung (watch_throw rechnet ihn am Sprite nach)
	await watch_throw(top, Vector2i(5, 2), 1, "Wurf vom Echo")
	check(is_equal_approx(scene.stand_drop(), drop), "Stand: nach dem Wurf unverändert")
	# Absteigen, Undo, Undo
	await tap(me)
	await settle()
	check(scene.state.player == me and scene.stand_drop() == 0.0 and is_equal_approx(ps.position.y, rest),
		"Stand: abgestiegen, Versatz weg")
	scene.undo()
	await process_frame
	check(scene.state.player == top and is_equal_approx(scene.stand_drop(), drop), "Stand: Undo zurück aufs Echo, Versatz sofort da")
	scene.undo()
	scene.undo()
	await process_frame
	check(scene.state.player == me and scene.stand_drop() == 0.0, "Stand: Undo auf den Boden, Versatz sofort weg")
	# Das Echo wird unter ihm weggesaugt: er fällt, ohne sich erst zu heben
	await tap(top)
	await settle()
	await drag(echo, top)
	var highest := 0.0
	var from: float = scene.player_drawn().y
	for i in 200000:
		await process_frame
		highest = maxf(highest, from - scene.player_drawn().y)
		if not scene._busy and not scene.anim.visuals_busy():
			break
	check(scene.state.player == echo and scene.stand_drop() == 0.0, "Stand: Echo weggesaugt, unten kein Versatz")
	check(highest < 1.0, "Stand: beim Wegsaugen hebt er sich nicht (%.1f px)" % highest)
	scene.restart_level()
	await process_frame
	check(scene.stand_drop() == 0.0, "Stand: Neustart, kein Versatz")

func _check_tremble() -> void:
	var gs := root.get_node("GameState")
	for calm: bool in [false, true]:
		gs.settings["reduce_motion"] = calm
		await load_room("zittern", FLAT, "# ink: 1\n")
		await drag(Vector2i(4, 2), Vector2i(6, 2))
		await settle()
		var moved := 0.0
		for i in 60:
			await create_timer(0.02).timeout
			moved = maxf(moved, absf(scene.player_sprite.offset.x))
		check(scene.last_piece() and (moved == 0.0) == calm, "letztes Stück, Bewegung reduzieren %s: Ausschlag %.1f px" % [
			"an" if calm else "aus", moved])
	gs.settings["reduce_motion"] = false
