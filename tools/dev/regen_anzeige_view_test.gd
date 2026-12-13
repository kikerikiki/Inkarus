extends SceneTree

## Lauf S2, B3: Das Schildchen über einem nassen Echo (`regen_anzeige`, `nass_anzeige`)
## liegt nie über Inky, bleibt im Raum und unter der Kopfzeile und gehört klar zum Echo.
##   godot --headless --path game --script res://../tools/dev/regen_anzeige_view_test.gd
##   Wahlweise: -- nur=<präfix,präfix>  -- schnell (keine Drop- und Geheim-Lösungen)  -- nurspiel (nur Abschnitt 2)
##
## 1. Gestellt: In jedem Raum von Welt 4 und jedem anderen Raum mit nassen Echos (Welt 5,
##    auch Bonus) steht ein nasses Echo auf jeder freien Zelle, Inky darauf, links und
##    rechts daneben; dazu zwei Echos nebeneinander mit Inky auf dem linken. In den drei
##    Räumen der Regie (w04_08_02, w04_12_01, w04_12_02) zusätzlich mit mehreren Skins.
## 2. Gespielt: Die Lösungszüge aus tools/dev/solutions.json (Haupt-, Tropfen- und
##    Geheimlösung); geprüft wird nach jedem Zug und in jedem Bild der Bewegung.
## Geprüft je Schildchen: schneidet Inkys sichtbare Figur (je Pose, mit Effekten des Skins)
## nicht, liegt im Raum und unter dem Rand der Kopfzeile, höchstens etwa eine Zelle vom Echo
## entfernt. Gezählt wird gleichzeitig, wie es VORHER stand (Standardlage ohne Ausweichen):
## Das ist dieselbe Messung an der festen Lage von früher.
## Zeichnen und Gleiten sind in "Bewegung reduzieren" sofort (eigener Abschnitt).
## Inkys Figur misst FigureBounds (dasselbe Maß wie die Anzeige): Die Prüfung beweist also,
## dass die Anzeige nach ihrem Maß nirgends im Weg steht, nicht, dass das Maß stimmt (das
## belegen die Bilder in docs/screenshots/s2/b3).

const ROOMS := "res://levels/rooms/"
const SOLUTIONS := "res://../tools/dev/solutions.json"
const KEY_ROOMS := ["w04_08_02", "w04_12_01", "w04_12_02"]
const SKINS := ["schwarz", "regen", "frosch", "tusche"]
## Tempo des Spiels beim Abspielen der Lösungen (1 = echtes Tempo; höher spart Zeit,
## verlangt der Anzeige aber mehr Weg je Bild ab).
const SPEED := 1.0
const FREE_CHARS := ".SvJ"
const CS := 72.0
const MARK_GAP := 2.0
const BODY_C := Vector2(0.0, -18.5)
const HEAD_BOTTOM := 236.0   # LevelHud.HEAD_BOTTOM (die Klassen sind beim Laden des Tests noch nicht bereit)

var failures = 0
var gs: Node
var cls: GDScript
var skins_cls: GDScript
var FB: GDScript
var SA: GDScript
var LD: GDScript
var scene: Node
var only = ""
var quick = false

## Zähler: [Stellungen, Ausweichlagen, Verstöße vorher, Verstöße nachher] je Abschnitt.
var stats: Dictionary = {}
var worst: Array = []
var flicker = 0
var flicker_label = ""
var kinds = {"inky": [0, 0], "raum": [0, 0], "weit": [0, 0]}

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func _arg(prefix: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return ""

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/s2-regen-progress.save"
	gs.progress = {}
	skins_cls = load("res://scripts/universally/skins.gd")
	skins_cls.set("all_free", true)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	FB = load("res://scripts/puzzle/figure_bounds.gd")
	SA = load("res://scripts/ui/safe_area.gd")
	LD = load("res://scripts/puzzle/puzzle_level_data.gd")
	root.size = Vector2i(720, 1280)
	only = _arg("nur=")
	quick = OS.get_cmdline_user_args().has("schnell")
	var ids = _room_ids()
	print("Räume mit nassen Echos: ", ids.size())
	if not OS.get_cmdline_user_args().has("nurspiel"):
		await _staged(ids)
		await _skins()
		await _reduced()
	await _played(ids)
	_report()
	print("Fehler: ", failures)
	quit(1 if failures > 0 else 0)

## Alle Räume aus solutions.json mit Regen oder `wet`.
func _room_ids() -> Array:
	var f = FileAccess.open(SOLUTIONS, FileAccess.READ)
	var solutions: Dictionary = JSON.parse_string(f.get_as_text())
	var out: Array = []
	for id: String in solutions:
		if only != "":
			var hit = false
			for pre: String in only.split(","):
				hit = hit or id.begins_with(pre)
			if not hit:
				continue
		var path = ROOMS + id + ".txt"
		if not FileAccess.file_exists(path):
			continue
		var d = LD.load_from_file(path)
		if d.error == "" and (d.rain > 0 or d.wet_on or d.wet_forever):
			out.append(id)
	out.sort()
	return out

func open_room(id: String, skin := "schwarz") -> void:
	gs.settings["skin"] = skin
	gs.settings["reduce_motion"] = false
	var world = int(id.substr(1, 2))
	cls.set("theme_override_world", world)
	cls.set("next_level_path", ROOMS + id + ".txt")
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()
	await create_timer(0.3).timeout

# ---------------------------------------------------------------- Messen

func _room():
	return scene.current_room()

func _inky() -> Rect2:
	if scene.player_node == null or not scene.player_node.visible or not scene.player_sprite.visible:
		return Rect2()
	return FB.inky(scene.player_sprite, Transform2D.IDENTITY)

## Rechteck des Schildchens (global) in seiner Lage `off` (Versätze) oder in der Standardlage.
func _mark_rect(e, standard: bool) -> Rect2:
	var d = e.drops
	var size = d.body_size()
	var tip0 = Vector2(0.0, -MARK_GAP)
	var tip_off = Vector2.ZERO if standard else d.place.tip
	var body_off = Vector2.ZERO if standard else d.place.body
	var r = Rect2(tip0 + BODY_C + body_off - size * 0.5, size).expand(tip0 + tip_off)
	return FB.bbox(d.get_global_transform(), r)

## Wo ein Schildchen liegen darf, unabhängig von MarkPlace gerechnet.
func _allowed() -> Rect2:
	var room = _room()
	var g = room.grid
	var field = FB.bbox(room.get_global_transform(),
		Rect2(g.origin, Vector2(float(g.cols), float(g.rows)) * CS))
	var view: Vector2 = scene.get_viewport_rect().size
	var head = HEAD_BOTTOM + SA.level_push(view).x
	var z = absf(room.get_global_transform().get_scale().y)
	var top = maxf(head, field.position.y - 25.0 * z)
	return Rect2(field.position.x, top, field.size.x, field.end.y - top).grow(1.0)

## Welche Regeln verletzt die Lage `r` des Schildchens von `e`? ["inky", "raum", "weit"].
func _violations(e, r: Rect2, inky: Rect2) -> Array:
	var out: Array = []
	if inky.size != Vector2.ZERO and r.intersects(inky):
		out.append("inky")
	if not _allowed().encloses(r):
		out.append("raum")
	var body = FB.echo(e, Transform2D.IDENTITY)
	if body.size != Vector2.ZERO:
		var cell = CS * absf(_room().get_global_transform().get_scale().y)
		var dx = maxf(0.0, maxf(body.position.x - r.end.x, r.position.x - body.end.x))
		var dy = maxf(0.0, maxf(body.position.y - r.end.y, r.position.y - body.end.y))
		if Vector2(dx, dy).length() > cell * 1.05:
			out.append("weit")
	return out

## Prüft alle sichtbaren Schildchen des Raums und zählt unter `section`.
func sample(section: String, label: String) -> void:
	var inky = _inky()
	for e in _room().echo_sprites():
		if e.drops == null or not e.drops.is_visible_in_tree() or e.drops.flash:
			continue
		var st: Array = stats.get(section, [0, 0, 0, 0])
		st[0] += 1
		if e.drops.place.where != 0:
			st[1] += 1
		var before = _violations(e, _mark_rect(e, true), inky)
		var after = _violations(e, _mark_rect(e, false), inky)
		if not before.is_empty():
			st[2] += 1
		if not after.is_empty():
			st[3] += 1
			if worst.size() < 12:
				worst.append("%s %s: %s Lage %s Inky %s Schild %s Ziel %s/%s Echo %s Ctx %s %s Kosten %s" % [section, label, after, e.drops.place.where, inky, _mark_rect(e, false), e.drops.place.goal_tip, e.drops.place.goal_body, FB.echo(e, Transform2D.IDENTITY), _room().get_meta("mark_ctx").inky_g, _room().get_meta("mark_ctx").full_g, e.drops.place.costs])
		for k: String in before:
			kinds[k][0] += 1
		for k: String in after:
			kinds[k][1] += 1
		stats[section] = st

# ---------------------------------------------------------------- 1. Gestellt

func put(echoes: Array, inky_cell: Vector2i, count := 3) -> void:
	var s = scene.state
	s.wet.clear()
	s.statues.clear()
	_room().sync_objects(s, false)
	await process_frame
	var rain: int = scene.data.rain
	for c: Vector2i in echoes:
		s.wet[c] = clampi(count, 1, maxi(rain, 3))
	s.player = inky_cell
	scene._place_player()
	scene.sync_board()
	_room().sync_objects(s, false)
	# warten, bis Inkys Versatz (Stand auf dem Echo) und die Schildchen stehen
	var last = Rect2()
	var still = 0
	for i in 60:
		await process_frame
		var r = _inky()
		still = still + 1 if r == last else 0
		last = r
		if still >= 3:
			break

func free_cell(c: Vector2i) -> bool:
	return FREE_CHARS.contains(scene.data.at(c))

func _poses(echo: Vector2i) -> Array:
	var out: Array = []
	for off: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
		var at: Vector2i = echo + off
		if free_cell(at):
			out.append(at)
	return out

func _staged(ids: Array) -> void:
	for id: String in ids:
		await open_room(id)
		gs.settings["reduce_motion"] = true
		var d = scene.data
		var n = 0
		for y in d.rows:
			for x in d.cols:
				var c = Vector2i(x, y)
				if not free_cell(c):
					continue
				for at: Vector2i in _poses(c):
					await put([c], at)
					sample("gestellt", "%s %s Inky %s" % [id, c, at])
					n += 1
				# zwei Echos nebeneinander, Inky auf dem linken
				var nb = c + Vector2i.RIGHT
				if free_cell(nb) and free_cell(c + Vector2i.UP):
					await put([c, nb], c + Vector2i.UP)
					sample("gestellt", "%s %s+%s Inky oben" % [id, c, nb])
					n += 1
		print("  gestellt ", id, ": ", n, " Stellungen")

func _skins() -> void:
	for id: String in KEY_ROOMS:
		for skin: String in SKINS:
			await open_room(id, skin)
			gs.settings["reduce_motion"] = true
			var d = scene.data
			for y in d.rows:
				for x in d.cols:
					var c = Vector2i(x, y)
					if not free_cell(c):
						continue
					for at: Vector2i in _poses(c):
						await put([c], at)
						sample("skins", "%s %s %s Inky %s" % [id, skin, c, at])
		print("  Skins ", id)

## „Bewegung reduzieren“: Die Lage steht sofort, ohne Gleiten.
func _reduced() -> void:
	await open_room("w04_12_02")
	gs.settings["reduce_motion"] = true
	await put([Vector2i(4, 3)], Vector2i(4, 3))   # Inky im Echo: zuerst frei
	await put([Vector2i(4, 3)], Vector2i(4, 2))
	var e = _room().echo_node(Vector2i(4, 3))
	check(e != null and e.drops.place.where != 0, "Inky auf dem Echo: Schildchen weicht aus")
	check(e != null and e.drops.place.tip == e.drops.place.goal_tip and e.drops.place.body == e.drops.place.goal_body,
		"bei Bewegung reduzieren steht es sofort in der neuen Lage")
	await put([Vector2i(4, 3)], Vector2i(4, 1))
	e = _room().echo_node(Vector2i(4, 3))
	check(e != null and e.drops.place.where == 0,
		"Inky weit weg: Schildchen in der Standardlage (wie vor S2)")
	check(e != null and e.drops.place.tip == Vector2.ZERO and e.drops.place.body == Vector2.ZERO,
		"Standardlage = keine Verschiebung")

# ---------------------------------------------------------------- 2. Gespielt

func idle_sampling(section: String, label: String) -> void:
	var track: Dictionary = {}
	flicker_label = label
	var t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 20000:
		await process_frame
		sample(section, label)
		_flicker_watch(track)
		if not scene._busy and not scene._transitioning:
			break
	# danach noch kurz stehen lassen
	for i in 20:
		await process_frame
		_flicker_watch(track)
	sample(section + " Ruhe", label)

## Springt ein Schildchen innerhalb von 0,4 s hin und zurück, flackert es.
func _flicker_watch(track: Dictionary) -> void:
	var now = Time.get_ticks_msec() / 1000.0
	for e in _room().echo_sprites():
		if e.drops == null or not e.drops.is_visible_in_tree():
			continue
		var key = e.get_instance_id()
		var w: int = e.drops.place.where
		var t: Array = track.get(key, [w, w, now])   # jetzt, davor, Zeit des Wechsels
		if w != t[0]:
			if w == t[1] and now - float(t[2]) < 0.4:
				flicker += 1
				print("  Flackern: Lage ", t[1], " -> ", t[0], " -> ", w, " (", flicker_label, ") Inky ", _inky(), " Echo ", FB.echo(e, Transform2D.IDENTITY), " Schild ", _mark_rect(e, false))
			t = [w, t[0], now]
		track[key] = t

func play(id: String, variant: String, actions: Array) -> void:
	await open_room(id)
	Engine.time_scale = SPEED
	var label = "%s %s" % [id, variant]
	var n = 0
	for a: Array in actions:
		if scene.state.dead or scene.state.won or scene.level_done:
			break
		match str(a[0]):
			"m": scene.act_walk([["m", int(a[1])]])
			"c": scene.act_walk([["c", int(a[1])]])
			"t": scene.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
			"s": scene.act_suck(Vector2i(int(a[1][0]), int(a[1][1])))
		n += 1
		await idle_sampling("gespielt", "%s Zug %d %s" % [label, n, a])
	Engine.time_scale = 1.0

func _played(ids: Array) -> void:
	var f = FileAccess.open(SOLUTIONS, FileAccess.READ)
	var solutions: Dictionary = JSON.parse_string(f.get_as_text())
	for id: String in ids:
		var entry: Dictionary = solutions[id]
		await play(id, "main", entry["actions"])
		if not quick:
			for v in ["drop", "secret"]:
				if entry.has(v + "_actions"):
					await play(id, v, entry[v + "_actions"])
		print("  gespielt ", id)

func _report() -> void:
	print("\n== Zahlen ==  (Stellungen | Ausweichlagen | Verstöße vorher | Verstöße nachher)")
	var all = [0, 0, 0, 0]
	for k: String in stats:
		var s: Array = stats[k]
		print("  %-16s %6d | %6d | %6d | %6d" % [k, s[0], s[1], s[2], s[3]])
		for i in 4:
			all[i] += s[i]
	print("  %-16s %6d | %6d | %6d | %6d" % ["alle", all[0], all[1], all[2], all[3]])
	print("  Art (vorher | nachher): Inky ", kinds["inky"], "  Raum ", kinds["raum"], "  zu weit ", kinds["weit"])
	print("  Flackern (hin und zurück in 0,4 s): ", flicker)
	for w: String in worst:
		print("  Verstoß nachher: ", w)
	check(all[0] > 0, "es wurden Stellungen geprüft (%d)" % all[0])
	check(all[3] == 0, "nachher kein Verstoß (vorher %d von %d)" % [all[2], all[0]])
	check(flicker == 0, "kein Flackern")
