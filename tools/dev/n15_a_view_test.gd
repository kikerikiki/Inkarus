extends SceneTree

## Lauf N15, Strang a (Teil A, Punkte 2, 3, 5, 6, 7): Bambus (gezeigte Höhe = echte Höhe, Knospe), Inky und
## Echos auf waagerechten Ranken, Saum des Rings, loser Sand in Welt 3, Koi ganz im Wasser, trockenes
## Origami-Echo. Läuft aus dem Projekt und im Export (--main-pack mit absolutem Skriptpfad).
##   export APPDATA="C:\dev\Inkarus\build\n15\a\appdata" INKARUS_LANG=de
##   godot --resolution 1080x1920 --fixed-fps 60 --path game --script res://../tools/dev/n15_a_view_test.gd

const BAMBUS := ["w05_08_01", "w05_08_02", "w05_08_03", "w05_09_03", "w05_10_01", "w05_10_03", "w05_11_03",
	"w05_12_01", "w05_13_05"]
## Lauf N14 D: Wege in w05_12_05 (der Raum hat im Lösungsbuch nur einen), samt den zwei Takt-Fallen.
const WEGE_1205 := ["R R T2,9 L L R L R L R L", "R R T2,9 L L R R L L", "R R T2,9 T3,7 L R L L S2,10 T2,8 R R R R T6,7 R R R R"]

var failures := 0
var checks := 0
var gs: Node
var cls: GDScript
var PR: GDScript
var PA: GDScript
var scene: Node
var solutions: Dictionary = {}
var seen := {"staende": 0, "knospen": 0, "ranke_inky": 0, "ranke_echo": 0, "spitze": 0}

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func wait(t: float) -> void:
	await create_timer(t).timeout

func settle() -> void:
	for i in 900:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			break
	await wait(0.5)

func room() -> Node:
	return scene.current_room()

func open_level(id: String, idx: int) -> void:
	gs.wipe()
	gs.notes = {}
	if idx > 0:
		gs.save_run(id, idx, true, false)
	cls.set("theme_override_world", 0)
	cls.set("next_level_path", "res://levels/%s.level" % id)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.2)
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	await settle()

func open_room(rid: String) -> void:
	await open_level(rid.substr(0, rid.rfind("_")), int(rid.substr(rid.rfind("_") + 1)) - 1)

func parse(line: String) -> Array:
	var res: Array = []
	for tok in line.split(" ", false):
		var k := tok.substr(0, 1)
		match k:
			"R": res.append(["m", 1])
			"L": res.append(["m", -1])
			_:
				var xy := tok.substr(1).split(",")
				res.append([k.to_lower(), [int(xy[0]), int(xy[1])]])
	return res

func act(a: Array) -> void:
	match a[0]:
		"m": scene.act_step(int(a[1]))
		"t": scene.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
		"s": scene.act_suck(Vector2i(int(a[1][0]), int(a[1][1])))
		"c": scene.act_walk([["c", int(a[1])]])
	await process_frame
	await settle()

## Ein ruhender Stand: Bambus und Ranke. `bad` sammelt die Abweichungen.
func check_state(label: String, bad: Array) -> void:
	var s = scene.state
	var data = room().data
	seen["staende"] += 1
	for y in data.rows:
		for x in data.cols:
			var c := Vector2i(x, y)
			if data.at(c) != "Y":
				continue
			var bam = room().paper_at(c)
			var h := int(s.bamboo.get(c, 0))
			var next: bool = PR.bamboo_grows_next(data, s, c)
			if bam.shown_height() != h or not is_equal_approx(bam._shown, float(h)) or bam.n8_pieces().size() != h + 1:
				bad.append("%s: Bambus %s zeigt %.2f, echt %d" % [label, c, bam._shown, h])
			if bam.bud_shown() != next:
				bad.append("%s: Bambus %s Knospe %s, wächst %s" % [label, c, bam.bud_shown(), next])
			if next:
				seen["knospen"] += 1
				var r: Rect2 = bam.bud_rect()
				var above: float = -float(h) * PA.CS
				if r.end.y > above or r.position.y < above - PA.CS:
					bad.append("%s: Knospe %s nicht im Feld über der Spitze" % [label, r])
			var top := c + Vector2i(0, -h - 1)
			if s.player == top:
				seen["spitze"] += 1
				if not is_equal_approx(scene.stand_drop(), scene.support_drop(top + Vector2i.DOWN)):
					bad.append("%s: Inky auf der Spitze um %.1f versetzt" % [label, scene.stand_drop()])
	if s.dead or s.won or s.strokes.is_empty():
		return
	if PR.stroke_at(data, s, s.player + Vector2i.DOWN) == 1:
		seen["ranke_inky"] += 1
		if absf(scene.stand_drop() - PA.STROKE_DROP) > 0.6:
			bad.append("%s: Inky auf der Ranke um %.1f statt %.1f versetzt" % [label, scene.stand_drop(), PA.STROKE_DROP])
	for key: String in room()._obj_nodes:
		var n: Node2D = room()._obj_nodes[key]
		var cell: Vector2i = n.get_meta("cell")
		if key.begins_with("e:") and PR.stroke_at(data, s, cell + Vector2i.DOWN) == 1 and not PR.is_brush(data.at(cell)):
			seen["ranke_echo"] += 1
			if absf(float(n.get_meta("sink", 0.0)) - PA.STROKE_DROP) > 0.6:
				bad.append("%s: Echo auf der Ranke %s um %.1f versetzt" % [label, cell, float(n.get_meta("sink", 0.0))])

func play(rid: String, actions: Array, tag: String, bad: Array) -> void:
	await open_room(rid)
	check_state("%s %s Start" % [rid, tag], bad)
	var n := 0
	for a: Array in actions:
		await act(a)
		n += 1
		if scene.state.dead or scene.state.won:
			break
		check_state("%s %s Aktion %d" % [rid, tag, n], bad)
	# Rückgängig bis zum Anfang
	if not scene.state.won:
		for i in n:
			scene.undo()
			await settle()
			check_state("%s %s zurück %d" % [rid, tag, i + 1], bad)

func _rooms() -> void:
	print("== A2 Bambus und A3 Ranke entlang der Lösungen, mit Rückgängig ==")
	var bad: Array = []
	for rid: String in BAMBUS:
		await play(rid, solutions[rid]["actions"], "Lösung", bad)
	for i in WEGE_1205.size():
		await play("w05_12_05", parse(WEGE_1205[i]), "Weg %d" % (i + 1), bad)
	for b: String in bad.slice(0, 20):
		print("   ", b)
	check(bad.is_empty(), "%d Stände: Bambus zeigt die echte Höhe, Knospe nur vor dem Wachsen, Füße auf Ranke (%d Abweichungen)" % [seen["staende"], bad.size()])
	check(seen["knospen"] > 0 and seen["spitze"] > 0, "Stände mit Knospe: %d, mit Inky auf der Spitze: %d" % [seen["knospen"], seen["spitze"]])
	check(seen["ranke_inky"] > 0, "Stände mit Inky auf der Ranke: %d, mit Echo darauf: %d" % [seen["ranke_inky"], seen["ranke_echo"]])

## Wirft ein Echo auf eine Ranke (erstes passendes Wurfziel eines Stands entlang der Lösungen/Wege).
func _echo_auf_ranke() -> void:
	print("== A3 Echo auf der Ranke ==")
	for rid: String in ["w05_12_05", "w05_12_01", "w05_12_02", "w05_12_03", "w05_12_04", "w05_10_01", "w05_10_03"]:
		var actions: Array = solutions[rid]["actions"] if rid != "w05_12_05" else parse(WEGE_1205[2])
		await open_room(rid)
		for a: Array in actions:
			await act(a)
			if scene.state.won or scene.state.dead:
				break
			if scene.state.strokes.is_empty():
				continue
			var data = room().data
			for t: Vector2i in PR.valid_throw_targets(data, scene.state):
				var c = scene.state.clone()
				PR.apply_throw(data, c, t)
				for cell: Vector2i in c.statues:
					if not scene.state.statues.has(cell) and PR.stroke_at(data, c, cell + Vector2i.DOWN) == 1 \
							and not PR.is_brush(data.at(cell)) and not c.dead:
						await act(["t", [t.x, t.y]])
						var n: Node2D = room()._obj_nodes.get("e:%s" % cell)
						var sink := float(n.get_meta("sink", 0.0)) if n != null else -1.0
						check(absf(sink - PA.STROKE_DROP) < 0.6, "%s: Echo auf der Ranke %s um %.1f px tiefer" % [rid, cell, sink])
						scene.hud.hide_notes()
						return
	check(false, "kein Wurf auf eine Ranke gefunden")

func _ranke_bild() -> void:
	print("== A3 Maß der Ranke und Ring ==")
	var N7: GDScript = load("res://scripts/puzzle/n7_stil.gd")
	var img: Image = (N7.element_tex(5, "ranke") as Texture2D).get_image()
	var sum := 0.0
	var n := 0
	for x in range(32, 160):
		for y in 192:
			if img.get_pixel(x, y).a > 0.5:
				sum += y
				n += 1
				break
	var top: float = (sum / n - 96.0) * PA.CS / 128.0   # Oberkante gegen die Feldmitte
	check(absf(top - (-PA.CS * 0.5 + PA.STROKE_DROP)) < 1.0, "Oberkante der Ranke %.1f px unter der Feldoberkante, Versatz %.1f" % [top + PA.CS * 0.5, PA.STROKE_DROP])
	var ring: Image = (PA.ring_tex() as Texture2D).get_image()
	var seam := ring.get_pixel(64 + int(round(0.915 * 64.0)), 64)
	var light := ring.get_pixel(64 + int(round(0.80 * 64.0)), 64)
	check(seam.r < 0.3 and seam.b > seam.r and absf(seam.a - 0.5) < 0.08, "Saum dunkel (%s), halbe Deckkraft" % seam)
	check(light.r > 0.95 and light.a > 0.9, "Ring innen hell (%s)" % light)

func _sand() -> void:
	print("== A5 loser Sand in Welt 3 ==")
	await open_room("w03_03_02")
	var cells := 0
	var bad := 0
	for run in room()._runs:
		if run.kind != "a":
			continue
		for c in run.cells:
			var sp = run._spr[c]
			cells += 1
			var p: String = sp.n7_tex().resource_path if sp.n7_tex() != null else "-"
			if not (sp.n7_name_jetzt() == "sand" and p.ends_with("welt2/sand.png")):
				bad += 1
				print("   ", c, " ", p)
	check(cells > 0 and bad == 0, "%d lose Sandzellen zeigen welt2/sand.png" % cells)

func _koi() -> void:
	print("== A6 Koi ganz im Wasser ==")
	await open_room("w05_07_01")
	var kois: Array = room().koi_nodes()
	check(not kois.is_empty() and kois[0].pic != null, "Welt 5: Koi da")
	if kois.is_empty():
		return
	var pic = kois[0].pic
	var hi := 1.0e9
	var lo := -1.0e9
	var k: float = PA.CS / 128.0 * pic.SIZE_K
	var top: float = PA.WATERLINE_N7 + pic.UNDER_LINE + pic.BOB
	for tex: Texture2D in [pic._still, pic._strip]:
		var img := tex.get_image()
		for f in img.get_width() / 192:
			var r := img.get_region(Rect2i(f * 192, 0, 192, 192))
			for y in 192:
				for x in 192:
					if r.get_pixel(x, y).a > 0.05:
						var py: float = top + (y - pic.TOP_ROW) * k
						hi = minf(hi, py)
						lo = maxf(lo, py + k)
	var line: float = PA.WATERLINE_N7
	check(hi - pic.BOB >= line + 4.0 - 0.6, "höchster Punkt im höchsten Stand %.1f px unter der Wasserlinie (Soll 4)" % (hi - pic.BOB - line))
	check(lo + pic.BOB <= PA.CS * 0.5 + 0.6, "tiefster Punkt im tiefsten Stand %.1f px über der Feldunterkante" % (PA.CS * 0.5 - lo - pic.BOB))
	var mx := 0.0
	for i in 90:
		await process_frame
		mx = maxf(mx, absf(pic.position.y))
	check(mx <= 3.01, "Auf und Ab höchstens 3 px (%.2f)" % mx)

func _sat(img: Image) -> float:
	var sum := 0.0
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.8:
				sum += c.s
				n += 1
	return sum / maxf(n, 1)

func _origami() -> void:
	print("== A7 trockenes Origami-Echo ==")
	var dir := "res://textures/player/skins/origami/"
	var dry: Image = (load(dir + "echo_dry.png") as Texture2D).get_image()
	var full: Image = (load(dir + "idle.png") as Texture2D).get_image().get_region(Rect2i(0, 0, 96, 96))
	var k := _sat(dry) / _sat(full)
	check(absf(k - 0.7) < 0.03, "Sättigung trocken / voll = %.2f (Soll 0,70)" % k)
	var diff := 0
	for y in 96:
		for x in 96:
			if absf(dry.get_pixel(x, y).a - full.get_pixel(x, y).a) > 0.02:
				diff += 1
	check(diff == 0, "dieselbe Figur wie Inky (Deckung, %d abweichende Bildpunkte)" % diff)

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "user://n15-a-view-test.save"
	gs.wipe()
	gs.settings["reduce_motion"] = false
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	PR = load("res://scripts/puzzle/puzzle_rules.gd")
	PA = load("res://scripts/puzzle/paper_art.gd")
	var f := FileAccess.open(get_script().resource_path.get_base_dir() + "/solutions.json", FileAccess.READ)
	solutions = JSON.parse_string(f.get_as_text())
	_ranke_bild()
	_origami()
	await _sand()
	await _koi()
	await _rooms()
	await _echo_auf_ranke()
	gs.wipe()
	print("== %d Prüfungen, %d Fehler ==" % [checks, failures])
	quit(1 if failures > 0 else 0)
