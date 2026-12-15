extends SceneTree

## Lauf T8, B2/B3: Tastet die GEZEICHNETE Bahn aller Flüge in allen Räumen ab und zählt,
## welche Bahnen vorher und nachher Tödliches berühren. Die Bahnen kommen aus
## dem Spielcode (SA.throw_point / frog_point und SA.plan_*, dieselben Aufrufe
## wie ShotFx und LevelAnimator._fling_player), die Ereignisse aus den echten Regeln
## (PuzzleRules). Abgetastet wird fein (400 Stellen), unabhängig vom Planen (96).
## Nur Inkys Hand und der Fangpunkt kommen aus einer echten Szene (Messung einmal).
##
##   godot --headless --path game --script res://../tools/dev/t8_bogen_scan.gd -- <aus.json> [cap] [raum,raum]
##
## Zwei Mengen: "loesung" (Haupt, Tropfen, geheim) und "moeglich" (alle Würfe,
## Holzüge und Flüge aus jedem erreichbaren Zustand, bis `cap` Zustände je Raum).

var AM: GDScript
var MS: GDScript
const LevelData := preload("res://scripts/puzzle/puzzle_level_data.gd")
const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")
const CS := 72.0
# Skripte mit Autoload-Abhängigkeit erst nach dem ersten Bild laden (siehe _run).
var SA: GDScript
var AN: GDScript
var ES: GDScript
var PL: GDScript
const FINE := 400
## Eine Überlappung unter 1 px gilt als Rasterrauschen der Spalten (3 px breit), nicht als Berührung.
const TOUCH := 1.0
const DANGER_CHARS := "^x~fdkLz"

var out_records: Dictionary = {}
var hand: Dictionary = {}       # facing -> Versatz der Hand zur Zellmitte
var catch_off: Dictionary = {}
var inky_spr: AnimatedSprite2D
var jump_at := Vector2.ZERO
var mirror_of: Dictionary = {}  # facing -> 1, wenn das Bild gespiegelt gezeichnet wird
var PA: GDScript
var time_by: Dictionary = {}    # Art|Status -> [Anzahl, Summe us, schlechtester us]
var cap := 20000
var memo: Dictionary = {}

func _init() -> void:
	_run()

func _rooms() -> Dictionary:
	var catalog_script: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var manifest_script: GDScript = load("res://scripts/puzzle/level_manifest.gd")
	var rooms: Dictionary = {}
	for id: String in catalog_script.all_ids():
		var m = manifest_script.load_from_file(catalog_script.path_for(id))
		for i in m.room_ids.size():
			rooms[m.room_ids[i]] = m.room_paths[i]
	return rooms

## Hand, Fangpunkt und Gestalt Inkys aus einer echten Szene.
func _measure() -> void:
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.next_level_path = "res://levels/rooms/w01_01_01.txt"
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	var scene: Node = current_scene
	var c: Vector2 = scene.cell_pos(scene.state.player)
	for f in [1, -1]:
		scene.set_facing(f)
		hand[f] = scene.player_art_point(AN.THROW_POINT) - c
		catch_off[f] = scene.player_art_point(AN.CATCH_POINT) - c
		mirror_of[f] = 1 if scene.player_sprite.scale.x < 0.0 else 0
	# Wie im Flug: Die Sprungbahn steht tiefer als der Ruhe-Sprite (Position und Bilder von "jump").
	inky_spr = scene.player_sprite
	jump_at = SA.jump_pos(scene._sprite_rest)
	print("Hand ", hand, " Fang ", catch_off, " gespiegelt ", mirror_of)

func act(data: PuzzleLevelData, s: PuzzleState, a: Array) -> Array:
	match a[0]:
		"m": return Rules.apply_move(data, s, int(a[1]))
		"c": return Rules.apply_climb(data, s, int(a[1]))
		"t": return Rules.apply_throw(data, s, Vector2i(int(a[1][0]), int(a[1][1])))
	return Rules.apply_suck(data, s, Vector2i(int(a[1][0]), int(a[1][1])))

## Versatz, mit dem Inky auf seiner Zelle steht (Echo, Block, Brocken unter ihm).
func sink_of(s: PuzzleState) -> float:
	var below := s.player + Vector2i(0, 1)
	if s.statues.has(below) or s.wet.has(below):
		return ES.head_drop()
	if s.boulders.has(below):
		return PL.BOULDER_DROP
	if s.blocks.has(below):
		return PL.BLOCK_DROP
	return 0.0

## Unabhängige Messung einer Bahn (arc_measure.gd, eigene Rechnung, nicht die des Planers): an 400
## Stellen die Überlappung der sichtbaren Pixel mit jeder Gefahrenzelle und die Wandtiefe je Wandzelle.
func measure(cx: RefCounted, fig: Callable, pos: Callable, exempt: Array, walls_only: bool = false) -> Dictionary:
	return MS.path(cx, fig, pos, exempt, AM.STEP, walls_only, FINE)

func ctx_sig(cx: RefCounted) -> String:
	var d: Array = cx.danger.keys()
	d.sort()
	return str(d).md5_text().substr(0, 8)

func record(room: String, kind: String, key: String, sol: bool, rec: Dictionary) -> void:
	var k := "%s|%s|%s" % [room, kind, key]
	if out_records.has(k):
		if sol:
			out_records[k]["loesung"] = true
		return
	rec["raum"] = room
	rec["art"] = kind
	rec["bahn"] = key
	rec["loesung"] = sol
	out_records[k] = rec

func known(room: String, kind: String, key: String, sol: bool) -> bool:
	var k := "%s|%s|%s" % [room, kind, key]
	if out_records.has(k):
		if sol:
			out_records[k]["loesung"] = true
		return true
	return false

## Gefahrenzellen in der Nähe der Bahn? (grob, nur um das teure Messen zu sparen)
func near_danger(cx: RefCounted, curve: Callable) -> bool:
	if cx.danger.is_empty():
		return false
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in 17:
		var p: Vector2 = curve.call(float(i) / 16.0, {})
		lo = lo.min(p)
		hi = hi.max(p)
	for c: Vector2i in cx.danger:
		if Rect2(cx.origin + Vector2(c) * CS, Vector2(CS, CS)).grow(70.0).intersects(Rect2(lo, hi - lo), true):
			return true
	return false

func lethal_cells(cx: RefCounted, hz: Dictionary, trap_mode: int) -> Array:
	var out: Array = []
	for c: Vector2i in hz:
		var k: int = cx.kind[c]
		if k == 1 or (k == 2 and trap_mode == 0):
			out.append(c)
	out.sort()
	return out

## Eine geplante Bahn: vorher und nachher unabhängig gemessen.
func eval_curve(room: String, kind: String, key: String, sol: bool, cx: RefCounted,
		fig: Callable, curve: Callable, res: Dictionary, exempt: Array, trap_mode: int) -> void:
	var st := str(res["status"])
	if res.has("us"):
		var tk := "%s|%s" % [kind, st]
		var t: Array = time_by.get(tk, [0, 0, 0])
		t[0] += 1
		t[1] += int(res["us"])
		t[2] = maxi(int(t[2]), int(res["us"]))
		time_by[tk] = t
	if st == "frei" and not near_danger(cx, curve):
		record(room, kind, key, sol, {"status": st, "vorher": 0, "nachher": 0, "zellen": "[]", "rest": "[]",
			"wand": false, "wand_verstoss": false, "falle_neu": false, "us": int(res.get("us", 0))})
		return
	var dodge: Dictionary = res.get("dodge", {})
	var old: Dictionary = measure(cx, fig, func(u: float) -> Vector2: return curve.call(u, {}), exempt)
	var old_l := lethal_cells(cx, old["hz"], trap_mode)
	var now_l := old_l
	var wall_bad := false
	var trap_new := false
	var wall_info := ""
	if st == "ausgewichen":
		var nw: Dictionary = measure(cx, fig, func(u: float) -> Vector2: return curve.call(u, dodge), exempt)
		now_l = lethal_cells(cx, nw["hz"], trap_mode)
		if trap_mode == 1:
			for c: Vector2i in nw["hz"]:
				if int(cx.kind[c]) == 2 and not (old["hz"] as Dictionary).has(c):
					trap_new = true
		# Wände: nicht in neue Zellen, in alte höchstens WALL_TOL tiefer (gemessen auf Spaltenraster: +1 px)
		var ow := _walls_only(cx, fig, func(u: float) -> Vector2: return curve.call(u, {}), exempt)
		var nwl := _walls_only(cx, fig, func(u: float) -> Vector2: return curve.call(u, dodge), exempt)
		for c: Vector2i in nwl:
			var d: float = nwl[c]
			var lim: float = float(ow[c]) + SA.WALL_TOL + 1.0 if ow.has(c) else SA.WALL_NEW + 1.0
			if d > lim:
				wall_bad = true
				wall_info += "%s %.1f>%.1f " % [c, d, lim]
	record(room, kind, key, sol, {"status": st, "vorher": old_l.size(), "nachher": now_l.size(),
		"dodge": var_to_str(res.get("dodge", {})), "zellen": str(old_l), "rest": str(now_l), "wand": bool(res.get("wand", false)),
		"wand_verstoss": wall_bad, "wand_info": wall_info, "falle_neu": trap_new, "us": int(res.get("us", 0))})

func _walls_only(cx: RefCounted, fig: Callable, pos: Callable, exempt: Array) -> Dictionary:
	return (measure(cx, fig, pos, exempt, true) as Dictionary)["wall"]

var _ctx_key := ""
var _cx: RefCounted
var _sg := ""

func analyze(room: String, data: PuzzleLevelData, before: PuzzleState, a: Array, ev: Array, sol: bool) -> void:
	if ev.is_empty():
		return
	var origin := Vector2.ZERO
	var bk := before.key()
	if bk != _ctx_key:
		_ctx_key = bk
		_cx = SA.context(data, before, origin)
		_sg = ctx_sig(_cx)
	var cx: RefCounted = _cx
	if cx.danger.is_empty():
		return
	var sg := _sg
	var p := before.player
	var sink := sink_of(before)
	match str(a[0]):
		"t":
			_throw(room, data, before, a, ev, cx, origin, sink, sg, sol)
		"s":
			var from := Vector2i(int(a[1][0]), int(a[1][1]))
			var facings: Array = [1, -1] if from.x == p.x else [1 if from.x > p.x else -1]
			for f: int in facings:
				var aa = SA.floor_of(origin, from)
				var bb: Vector2 = SA.center_of(origin, p) + catch_off[f] + Vector2(0, sink)
				var lift: float = CS * 0.25
				var key := "%s von %s Holen %s f%d g%s" % [from, p, from, f, sg]
				if known(room, "Rückflug", key, sol):
					continue
				var res = SA.plan_shot(cx, aa, bb, lift, [from])
				eval_curve(room, "Rückflug", key, sol, cx, SA.shot_fig(),
					func(u: float, d: Dictionary) -> Vector2: return SA.throw_point(aa, bb, lift, d, u),
					res, [from], 1)
	# Inkys Froschflüge in jeder Aktion
	for i in ev.size():
		var e: Dictionary = ev[i]
		if str(e["t"]) == "frog" and e["who"] == "player":
			var fs: Array = [int(a[1])] if str(a[0]) == "m" else [1, -1]
			for f: int in fs:
				_inky_fling(room, data, before, a, ev, i, cx, origin, sg, sol, f)

func _inky_fling(room: String, _data: PuzzleLevelData, before: PuzzleState, a: Array, ev: Array,
		i: int, cx: RefCounted, origin: Vector2, sg: String, sol: bool, facing: int) -> void:
	var e: Dictionary = ev[i]
	var path: Array = e["path"]
	var n := path.size()
	if n == 0:
		return
	# wie LevelAnimator._fling_player: Mitten der Zellen (cell_pos)
	var pts: Array = [SA.center_of(origin, e["from"])]
	for c: Vector2i in path:
		pts.append(SA.center_of(origin, c))
	var cut := 1.0
	for j in range(i + 1, ev.size()):
		var later: Dictionary = ev[j]
		if str(later["t"]) == "death":
			for k in n - 1:
				if later["at"] == path[k]:
					cut = float(k + 1) / float(n)
			break
		if str(later["t"]) == "frog" and later["who"] == "player":
			break
	var ex: Array = [e["from"], path[SA.frog_end_index(cut, n)]]
	var key := "Frosch %s Inky von %s %s f%d g%s" % [e["from"], before.player, str(a), facing, sg]
	if known(room, "Frosch Inky", key, sol):
		return
	var fig: Callable = SA.figure_fig(inky_spr, &"jump", 0.03, PA.FLING_TIME * cut, int(mirror_of[facing]), true, jump_at)
	var res = SA.plan_frog(cx, fig, pts, cut, ex)
	eval_curve(room, "Frosch Inky", key, sol, cx, fig,
		func(u: float, d: Dictionary) -> Vector2:
			var dd := d.duplicate()
			dd["cut"] = cut
			return SA.frog_point(pts, u * cut, dd),
		res, ex, 0)

func _throw(room: String, _data: PuzzleLevelData, before: PuzzleState, a: Array, ev: Array,
		cx: RefCounted, origin: Vector2, sink: float, sg: String, sol: bool) -> void:
	var p := before.player
	var entry := Vector2i(-1, -1)
	var rest := Vector2i(-1, -1)
	var outcome := ""
	var flings: Array = []
	for j in ev.size():
		var e: Dictionary = ev[j]
		var t := str(e["t"])
		if t == "throw":
			entry = e["to"]
			rest = entry
			for k in range(j + 1, ev.size()):
				var ev2: Dictionary = ev[k]
				var t2 := str(ev2["t"])
				if t2 == "frog":
					flings.append(ev2)
					continue
				if t2 == "echo_fall":
					rest = ev2["to"]
					continue
				if t2 == "statue":
					outcome = "statue"
					rest = ev2["at"]
				elif t2 == "fill":
					outcome = "fill"
					rest = ev2["at"]
				elif t2 == "echo_lost":
					outcome = "lost"
					rest = ev2["at"]
				elif t2 != "jam":
					break
				break
			break
	if entry.x < 0:
		return
	var tgt := Vector2i(int(a[1][0]), int(a[1][1]))
	var facings: Array = [1, -1] if entry.x == p.x else [1 if entry.x > p.x else -1]
	var first_stop: Vector2i = rest if flings.is_empty() else (flings[0]["from"] as Vector2i)
	for f: int in facings:
		var aa: Vector2 = SA.center_of(origin, p) + hand[f] + Vector2(0, sink)
		var direct := outcome == "fill" and flings.is_empty()
		var bb = SA.throw_end(origin, entry, first_stop, direct)
		var lift = SA.throw_lift(aa, entry, p)
		var key := "%s von %s Wurf %s f%d g%s" % [tgt, p, entry, f, sg]
		if known(room, "Wurf", key, sol):
			continue
		var res = SA.plan_shot(cx, aa, bb, lift, [entry])
		eval_curve(room, "Wurf", key, sol, cx, SA.shot_fig(),
			func(u: float, d: Dictionary) -> Vector2: return SA.throw_point(aa, bb, lift, d, u),
			res, [entry], 1)
		# Abschnitt danach: Fall (mit Wind schräg) vom Einwurf zur Ruhezelle: gerade Linie, nie ausgewichen
		if first_stop != entry:
			var stop := first_stop
			var e2 = SA.center_of(origin, stop) if (outcome == "fill" and flings.is_empty()) else SA.floor_of(origin, stop)
			var drop_cur = func(u: float) -> Vector2: return bb.lerp(e2, u * u)
			var ex2: Array = [entry, stop]
			var fall := measure(cx, SA.shot_fig(), drop_cur, ex2)
			var fl := lethal_cells(cx, fall["hz"], 1)
			record(room, "Fall/Wind", "%s von %s Fall %s->%s g%s" % [tgt, p, entry, stop, sg], sol,
				{"status": "unveraendert", "vorher": fl.size(), "nachher": fl.size(), "zellen": str(fl),
				"rest": str(fl), "wand": false, "wand_verstoss": false, "falle_neu": false, "us": 0})
	# Froschsprünge des Echos
	var cur := first_stop
	for n in flings.size():
		var fl: Dictionary = flings[n]
		var path: Array = fl["path"]
		if path.is_empty():
			continue
		var pts: Array = [SA.floor_of(origin, fl["from"])]
		for c: Vector2i in path:
			pts.append(SA.floor_of(origin, c))
		var cut := 1.0
		if n == flings.size() - 1:
			for k in path.size() - 1:
				if rest == path[k]:
					cut = float(k + 1) / float(path.size())
		var ex: Array = [fl["from"], path[SA.frog_end_index(cut, path.size())]]
		var key := "Frosch %s Echo von %s Wurf %s g%s" % [fl["from"], p, tgt, sg]
		if known(room, "Frosch Echo", key, sol):
			continue
		var res = SA.plan_frog(cx, SA.shot_fig(), pts, cut, ex, true)
		eval_curve(room, "Frosch Echo", key, sol, cx, SA.shot_fig(),
			func(u: float, d: Dictionary) -> Vector2:
				var dd := d.duplicate()
				dd["cut"] = cut
				return SA.frog_point(pts, u * cut, dd),
			res, ex, 0)
		cur = fl["to"]

func has_danger_chars(data: PuzzleLevelData) -> bool:
	for y in data.rows:
		for x in data.cols:
			if DANGER_CHARS.contains(data.at(Vector2i(x, y))):
				return true
	return false

func _run() -> void:
	await process_frame
	SA = load("res://scripts/puzzle/shot_arc.gd")
	AN = load("res://scripts/puzzle/level_animator.gd")
	ES = load("res://scripts/puzzle/echo_sprite.gd")
	PA = load("res://scripts/puzzle/paper_art.gd")
	AM = load("res://scripts/puzzle/arc_mask.gd")
	MS = load("res://../tools/dev/arc_measure.gd")
	PL = load("res://scripts/puzzle/puzzle_level.gd")
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		cap = int(args[1])
	var only: PackedStringArray = args[2].split(",") if args.size() > 2 else PackedStringArray()
	await _measure()
	# Masken vorbauen, damit die Zeitmessung nicht die einmalige Arbeit zählt
	for k in range(-12, 13):
		AM.shot(Vector2.from_angle(float(k) * PI / 12.0))
	AM.figure_frames(inky_spr, &"jump", false, jump_at)
	AM.figure_frames(inky_spr, &"jump", true, jump_at)
	for strips: Array in [["stacheln"], ["radiergummi"], ["radiergummi", "gefahr_rand"], ["pfuetze_wasser"], ["schere"], ["presse_ruhe", "presse_schlag"]]:
		for ang in [0.0, PI, PI * 0.5, -PI * 0.5]:
			AM.strip_in_cell(strips, ang)
	SA.plans = 0
	SA.plan_us = 0
	SA.plan_us_worst = 0
	SA.plan_us_worst_stay = 0
	var f := FileAccess.open("res://../tools/dev/solutions.json", FileAccess.READ)
	var solutions: Dictionary = JSON.parse_string(f.get_as_text())
	var rooms := _rooms()
	var ids: Array = rooms.keys()
	ids.sort()
	var info: Dictionary = {}
	var t_all := Time.get_ticks_msec()
	for rid: String in ids:
		if not only.is_empty() and not only.has(rid):
			continue
		var data := LevelData.load_from_file(rooms[rid])
		if not has_danger_chars(data):
			continue
		var t0 := Time.get_ticks_msec()
		# (a) gespeicherte Lösungen
		if solutions.has(rid):
			for field: String in ["actions", "drop_actions", "secret_actions"]:
				if not solutions[rid].has(field):
					continue
				var s := Rules.initial_state(data)
				for a: Array in solutions[rid][field]:
					var sb: PuzzleState = s.clone()
					var sev := act(data, s, a)
					if sev.is_empty():
						break
					analyze(rid, data, sb, a, sev, true)
		# (b) alles aus jedem erreichbaren Zustand
		var start := Rules.initial_state(data)
		var order: Array = [start]
		var seen := {start.key(): true}
		var j := 0
		while j < order.size() and j < cap:
			var st: PuzzleState = order[j]
			order[j] = null
			j += 1
			if st.dead or st.won:
				continue
			var acts: Array = [["m", -1], ["m", 1], ["c", -1], ["c", 1]]
			for r in data.rows:
				for c in data.cols:
					if not Rules.throw_outcome(data, st, Vector2i(c, r)).is_empty():
						acts.append(["t", [c, r]])
			for t: Vector2i in st.statues.keys() + st.wet.keys():
				if Rules.can_suck(data, st, t):
					acts.append(["s", [t.x, t.y]])
			for a: Array in acts:
				var n := st.clone()
				var ev := act(data, n, a)
				if ev.is_empty():
					continue
				analyze(rid, data, st, a, ev, false)
				if not n.dead and not n.won and order.size() < cap:
					var k := n.key()
					if not seen.has(k):
						seen[k] = true
						order.append(n)
		info[rid] = {"zustaende": j, "ganz": order.size() < cap, "ms": Time.get_ticks_msec() - t0}
		print(rid, " ", j, " ", "ganz" if order.size() < cap else "ABGESCHNITTEN", " ", Time.get_ticks_msec() - t0, " ms")
	var fo := FileAccess.open(args[0], FileAccess.WRITE)
	fo.store_string(JSON.stringify({"info": info, "records": out_records.values(),
		"geplant": {"ausgewichen": SA.dodged, "bleibt": SA.failed},
		"zeit": {"plaene": SA.plans, "us_summe": SA.plan_us, "us_schlechtest": SA.plan_us_worst,
			"us_schlechtest_bleibt": SA.plan_us_worst_stay, "je_art": time_by}}, " "))
	print("Pläne ", SA.plans, " Mittel ", float(SA.plan_us) / maxf(1.0, float(SA.plans)), " us, schlechtester ", SA.plan_us_worst, " us, bleibt ", SA.plan_us_worst_stay)
	print("fertig ", out_records.size(), " Bahnen, ", (Time.get_ticks_msec() - t_all) / 1000, " s")
	quit(0)
