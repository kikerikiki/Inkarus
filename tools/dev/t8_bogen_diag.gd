extends SceneTree

## Lauf T8, Runde 2: Diagnose der Bahnen, die nicht ausweichen können (oder gerade erst können).
## Je Fall: Die ALTE Bahn je Bild (40 Stellen): überlappende Pixel mit der Gefahr (Fläche in px² und
## größte Tiefe) und Wandtiefe. Dann eine Suche über viele glatte Formen (senkrechte Beulen nach oben
## und unten, 13 Formen; schräge Beulen mit 15, 30, 45 Grad) und die Frage: Was ist die kleinste
## Überlappung mit der Gefahr, ohne in die Wand zu ragen, und wie tief ginge es in die Wand, damit
## die Gefahr gar nicht überlappt? Dazu die Pixel der engsten Stelle für ein Standbild.
##
##   godot --headless --path game --script res://../tools/dev/t8_bogen_diag.gd -- <aus.json> [fall,fall]

const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")
const LevelData := preload("res://scripts/puzzle/puzzle_level_data.gd")
const CS := 72.0
## "player": Inkys Zelle vor der Aktion, "act": die Aktion (wie im Scan). Der Zustand wird durch
## Breitensuche über alle Aktionen gefunden (erster Treffer).
const CASES: Array = [
	{"name": "w03_05_03_inky", "room": "w03_05_03", "player": [2, 2], "act": ["m", 1], "kind": "inky", "facing": 1},
	{"name": "w03_13_03_inky", "room": "w03_13_03", "player": [2, 3], "act": ["m", -1], "kind": "inky", "facing": -1},
	{"name": "w03_13_03_echo", "room": "w03_13_03", "player": [2, 3], "act": ["t", [1, 2]], "kind": "echo", "facing": -1},
	{"name": "w03_11_01_wurf", "room": "w03_11_01", "player": [2, 1], "act": ["t", [3, 2]], "kind": "throw", "facing": 1},
]
var SA: GDScript
var AM: GDScript
var AN: GDScript
var ES: GDScript
var PA: GDScript
var PL: GDScript
var MS: GDScript
var hand: Dictionary = {}
var catch_off: Dictionary = {}
var mirror_of: Dictionary = {}
var inky_spr: AnimatedSprite2D
var jump_at := Vector2.ZERO
var org := Vector2.ZERO

func _init() -> void:
	_run()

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
	inky_spr = scene.player_sprite
	jump_at = SA.jump_pos(scene._sprite_rest)

func act(data: PuzzleLevelData, s: PuzzleState, a: Array) -> Array:
	match a[0]:
		"m": return Rules.apply_move(data, s, int(a[1]))
		"c": return Rules.apply_climb(data, s, int(a[1]))
		"t": return Rules.apply_throw(data, s, Vector2i(int(a[1][0]), int(a[1][1])))
	return Rules.apply_suck(data, s, Vector2i(int(a[1][0]), int(a[1][1])))

func sink_of(s: PuzzleState) -> float:
	var below := s.player + Vector2i(0, 1)
	if s.statues.has(below) or s.wet.has(below):
		return ES.head_drop()
	if s.boulders.has(below):
		return PL.BOULDER_DROP
	if s.blocks.has(below):
		return PL.BLOCK_DROP
	return 0.0

## Die Bahn des Falls: {curve(u, dodge), fig, exempt, trap, pix(u) -> [Punkte, Fläche je Punkt]}
func route(c: Dictionary, data: PuzzleLevelData, before: PuzzleState, ev: Array) -> Dictionary:
	var origin := org
	var f: int = int(c["facing"])
	match str(c["kind"]):
		"inky":
			for i in ev.size():
				var e: Dictionary = ev[i]
				if str(e["t"]) == "frog" and e["who"] == "player":
					var path: Array = e["path"]
					var pts: Array = [SA.center_of(origin, e["from"])]
					for cc: Vector2i in path:
						pts.append(SA.center_of(origin, cc))
					var cut := 1.0
					var dur: float = PA.FLING_TIME * cut
					var fig: Callable = SA.figure_fig(inky_spr, &"jump", 0.03, dur, int(mirror_of[f]), true, jump_at)
					var sf := inky_spr.sprite_frames
					var nfr := sf.get_frame_count(&"jump")
					var fps := sf.get_animation_speed(&"jump")
					var mirrored: bool = int(mirror_of[f]) == 1
					return {"curve": func(u: float, d: Dictionary) -> Vector2:
							var dd := d.duplicate()
							dd["cut"] = cut
							return SA.frog_point(pts, u * cut, dd),
						"fig": fig, "exempt": [e["from"], path[SA.frog_end_index(cut, path.size())]], "trap": 0,
						"pix": func(u: float, _dir: Vector2) -> Array:
							var fr := mini(int((0.03 + u * dur) * fps), nfr - 1)
							return [AM.figure_pixels(inky_spr, &"jump", mirrored, fr, jump_at), AM.figure_cell_area(inky_spr), fr]}
		"echo":
			var flings: Array = []
			for e: Dictionary in ev:
				if str(e["t"]) == "frog":
					flings.append(e)
			var fl: Dictionary = flings[0]
			var path2: Array = fl["path"]
			var pts2: Array = [SA.floor_of(origin, fl["from"])]
			for cc: Vector2i in path2:
				pts2.append(SA.floor_of(origin, cc))
			var cut2 := 1.0
			return {"curve": func(u: float, d: Dictionary) -> Vector2:
					var dd := d.duplicate()
					dd["cut"] = cut2
					return SA.frog_point(pts2, u * cut2, dd),
				"fig": SA.shot_fig(), "exempt": [fl["from"], path2[SA.frog_end_index(cut2, path2.size())]], "trap": 0,
				"pix": func(_u: float, dir: Vector2) -> Array:
					return [AM.shot_pixels(dir), AM.shot_cell_area(), -1]}
		"throw":
			var p := before.player
			var entry := Vector2i(-1, -1)
			var rest := Vector2i(-1, -1)
			for e: Dictionary in ev:
				if str(e["t"]) == "throw":
					entry = e["to"]
					rest = entry
					break
			var aa: Vector2 = SA.center_of(origin, p) + hand[f] + Vector2(0, sink_of(before))
			var bb: Vector2 = SA.throw_end(origin, entry, rest, false)
			var lift: float = SA.throw_lift(aa, entry, p)
			return {"curve": func(u: float, d: Dictionary) -> Vector2: return SA.throw_point(aa, bb, lift, d, u),
				"fig": SA.shot_fig(), "exempt": [entry], "trap": 1,
				"pix": func(_u: float, dir: Vector2) -> Array:
					return [AM.shot_pixels(dir), AM.shot_cell_area(), -1]}
	return {}

func plan_of(c: Dictionary, data: PuzzleLevelData, before: PuzzleState, ev: Array, cx: RefCounted) -> Dictionary:
	var f: int = int(c["facing"])
	var origin := org
	match str(c["kind"]):
		"inky":
			for e: Dictionary in ev:
				if str(e["t"]) == "frog" and e["who"] == "player":
					var path: Array = e["path"]
					var pts: Array = [SA.center_of(origin, e["from"])]
					for cc: Vector2i in path:
						pts.append(SA.center_of(origin, cc))
					var fig: Callable = SA.figure_fig(inky_spr, &"jump", 0.03, PA.FLING_TIME, int(mirror_of[f]), true, jump_at)
					var res: Dictionary = SA.plan_frog(cx, fig, pts, 1.0, [e["from"], path[path.size() - 1]])
					return {"status": res["status"], "dodge": res.get("dodge", {})}
		"echo":
			for e: Dictionary in ev:
				if str(e["t"]) == "frog":
					var path2: Array = e["path"]
					var pts2: Array = [SA.floor_of(origin, e["from"])]
					for cc: Vector2i in path2:
						pts2.append(SA.floor_of(origin, cc))
					var res2: Dictionary = SA.plan_frog(cx, SA.shot_fig(), pts2, 1.0, [e["from"], path2[path2.size() - 1]], true)
					return {"status": res2["status"], "dodge": res2.get("dodge", {})}
	return {}

func relevant(cx: RefCounted, hz: Dictionary, trap: int) -> Dictionary:
	var out: Dictionary = {}
	for c: Vector2i in hz:
		var k: int = cx.kind[c]
		if k == 1 or (k == 2 and trap == 0):
			out[c] = hz[c]
	return out

func hz_max(d: Dictionary) -> float:
	var m := 0.0
	for c: Vector2i in d:
		m = maxf(m, float(d[c]))
	return m

## Bahn als Callable(u) für ein Ausweichen `dd` (leer = alt).
func pos_fn(r: Dictionary, dd: Dictionary, tilt: Vector2 = Vector2.ZERO, sh: Array = []) -> Callable:
	var curve: Callable = r["curve"]
	if tilt == Vector2.ZERO:
		return func(u: float) -> Vector2: return curve.call(u, dd)
	var pp := maxf(1.0, float(sh[1]) * float(sh[0]))
	var qq := maxf(1.0, float(sh[1]) * (1.0 - float(sh[0])))
	var h: float = float(dd["h"])
	return func(u: float) -> Vector2:
		return (curve.call(u, {}) as Vector2) + tilt * h * SA.bump(u, pp, qq)

func evaluate(cx: RefCounted, r: Dictionary, pf: Callable, n: int) -> Dictionary:
	var m: Dictionary = MS.path(cx, r["fig"], pf, r["exempt"], AM.STEP, false, n)
	return {"hz": relevant(cx, m["hz"], int(r["trap"])), "wall": m["wall"]}

## Das ungünstigste Bild einer Bahn: u, Tiefe, Zelle; dazu alles für das Standbild.
func worst(cx: RefCounted, r: Dictionary, pf: Callable, old_wall: Dictionary, by_wall: bool) -> Dictionary:
	var best := {"u": 0.0, "v": -1.0}
	var n := 200
	for i in n + 1:
		var u := float(i) / float(n)
		var p: Vector2 = pf.call(u)
		var dir: Vector2 = (pf.call(minf(u + 0.005, 1.0)) as Vector2) - (pf.call(maxf(u - 0.005, 0.0)) as Vector2)
		var m: Dictionary = (r["fig"] as Callable).call(u, dir)
		var hz: Dictionary = {}
		var wall: Dictionary = {}
		MS.at(cx, m, p, r["exempt"], hz if u >= 0.03 and u <= 0.97 else {}, wall, false, AM.STEP)
		var rel := relevant(cx, hz, int(r["trap"]))
		var val := -1.0
		var cell := Vector2i(-99, -99)
		if by_wall:
			for c: Vector2i in wall:
				var ex := float(wall[c]) - float(old_wall.get(c, 0.0))
				if ex > val:
					val = ex
					cell = c
		else:
			for c: Vector2i in rel:
				if float(rel[c]) > val:
					val = float(rel[c])
					cell = c
		if val > float(best["v"]):
			best = {"u": u, "v": val, "cell": cell, "pos": p, "dir": dir}
	return best

## Pixel an der engsten Stelle für das Standbild.
func spot(cx: RefCounted, r: Dictionary, pf: Callable, w: Dictionary, data: PuzzleLevelData, before: PuzzleState) -> Dictionary:
	if float(w["v"]) < 0.0:
		return {}
	var u: float = w["u"]
	var p: Vector2 = w["pos"]
	var info: Array = (r["pix"] as Callable).call(u, w["dir"])
	var pts: PackedVector2Array = info[0]
	var fig_pts: Array = []
	for q in pts:
		fig_pts.append([snappedf(q.x + p.x, 0.1), snappedf(q.y + p.y, 0.1)])
	var cell: Vector2i = w["cell"]
	var hz_pts: Array = []
	var wall_cells: Array = []
	for cy in range(cell.y - 2, cell.y + 3):
		for cxx in range(cell.x - 2, cell.x + 3):
			var cc := Vector2i(cxx, cy)
			if cx.danger.has(cc):
				var spec: Dictionary = SA.art_spec(data, before, cc)
				var o := Vector2(cc) * CS
				if spec.is_empty():
					hz_pts.append([o.x, o.y, CS, CS])
				else:
					var set: Dictionary = AM.strip_pixels(spec["strips"], spec["angle"])
					for k: Vector2i in set:
						hz_pts.append([o.x + k.x, o.y + k.y, 1, 1])
			elif cx.blocked(cc):
				wall_cells.append([cc.x * CS, cc.y * CS])
	return {"u": u, "frame": info[2], "pos": [p.x, p.y], "wert": w["v"], "zelle": str(cell),
		"figur": fig_pts, "gefahr": hz_pts, "waende": wall_cells}

func find_state(data: PuzzleLevelData, c: Dictionary) -> Array:
	var start := Rules.initial_state(data)
	var order: Array = [start]
	var seen := {start.key(): true}
	var j := 0
	var want := Vector2i(int(c["player"][0]), int(c["player"][1]))
	while j < order.size() and j < 20000:
		var st: PuzzleState = order[j]
		j += 1
		if st.dead or st.won:
			continue
		if st.player == want:
			var t: PuzzleState = st.clone()
			var ev := act(data, t, c["act"])
			if not ev.is_empty():
				var has_frog := false
				for e: Dictionary in ev:
					if str(e["t"]) == "frog":
						has_frog = true
				if has_frog or str(c["kind"]) == "throw":
					return [st, ev]
		var acts: Array = [["m", -1], ["m", 1], ["c", -1], ["c", 1]]
		for r in data.rows:
			for cc in data.cols:
				if not Rules.throw_outcome(data, st, Vector2i(cc, r)).is_empty():
					acts.append(["t", [cc, r]])
		for t2: Vector2i in st.statues.keys() + st.wet.keys():
			if Rules.can_suck(data, st, t2):
				acts.append(["s", [t2.x, t2.y]])
		for a: Array in acts:
			var n := st.clone()
			var ev2 := act(data, n, a)
			if ev2.is_empty() or n.dead or n.won:
				continue
			var k := n.key()
			if not seen.has(k):
				seen[k] = true
				order.append(n)
	return []

func run_case(c: Dictionary) -> Dictionary:
	var data := LevelData.load_from_file("res://levels/rooms/%s.txt" % c["room"])
	var found := find_state(data, c)
	if found.is_empty():
		return {"name": c["name"], "fehler": "Zustand nicht gefunden"}
	var before: PuzzleState = found[0]
	var ev: Array = found[1]
	var cx = SA.context(data, before, org)
	var r := route(c, data, before, ev)
	var out := {"name": c["name"]}
	if r.is_empty():
		out["fehler"] = "keine Bahn"
		return out
	# Was der Planer sagt (Ursprung wie im Spiel)
	var planned := plan_of(c, data, before, ev, cx)
	out["plan"] = planned
	# Die alte Bahn je Bild
	var old_pf := pos_fn(r, {})
	var rows: Array = []
	var old_full: Dictionary = MS.path(cx, r["fig"], old_pf, r["exempt"], AM.STEP, false, 400)
	var old_wall: Dictionary = old_full["wall"]
	var pix_total := 0.0
	for i in 41:
		var u := float(i) / 40.0
		var p: Vector2 = old_pf.call(u)
		var dir: Vector2 = (old_pf.call(minf(u + 0.0125, 1.0)) as Vector2) - (old_pf.call(maxf(u - 0.0125, 0.0)) as Vector2)
		var m: Dictionary = (r["fig"] as Callable).call(u, dir)
		var hz: Dictionary = {}
		var wall: Dictionary = {}
		MS.at(cx, m, p, r["exempt"], hz if u >= 0.03 and u <= 0.97 else {}, wall, false, AM.STEP)
		var rel := relevant(cx, hz, int(r["trap"]))
		var info: Array = (r["pix"] as Callable).call(u, dir)
		var pts: PackedVector2Array = info[0]
		var area_pt: float = info[1]
		var overlap_px := 0
		for cell: Vector2i in rel:
			var spec: Dictionary = SA.art_spec(data, before, cell)
			var o := Vector2(cell) * CS
			var set: Dictionary = {} if spec.is_empty() else AM.strip_pixels(spec["strips"], spec["angle"])
			for q in pts:
				var wpt := q + p - o
				var li := Vector2i(floori(wpt.x), floori(wpt.y))
				if (spec.is_empty() and li.x >= 0 and li.y >= 0 and li.x < 72 and li.y < 72) or set.has(li):
					overlap_px += 1
		var wall_txt := ""
		var wmax := 0.0
		for cell: Vector2i in wall:
			wmax = maxf(wmax, float(wall[cell]))
			wall_txt += "%s:%.1f " % [cell, wall[cell]]
		rows.append({"u": snappedf(u, 0.001), "bild": info[2], "pos": [snappedf(p.x, 0.1), snappedf(p.y, 0.1)],
			"gefahr_zellen": str(rel.keys()), "gefahr_tiefe": snappedf(hz_max(rel), 0.1),
			"gefahr_px2": snappedf(float(overlap_px) * area_pt, 0.1), "wand_tiefe": snappedf(wmax, 0.1), "wand": wall_txt})
		pix_total += float(overlap_px) * area_pt
	out["alt"] = rows
	var old_rel := relevant(cx, old_full["hz"], int(r["trap"]))
	out["alt_gefahr_tiefe"] = hz_max(old_rel)
	out["alt_wand_max"] = hz_max(old_wall)
	# Suche
	var cands: Array = []   # [gefahr_tiefe, wand_extra, beschreibung, wall-Dict]
	var curve: Callable = r["curve"]
	var shapes: Array = SA.SHAPES
	for sg: float in [1.0, -1.0]:
		for si in shapes.size():
			var sp: Array = shapes[si]
			var pp := maxf(1.0, float(sp[1]) * float(sp[0]))
			var qq := maxf(1.0, float(sp[1]) * (1.0 - float(sp[0])))
			var h := 4.0
			while h <= 200.0:
				var dd := {"h": sg * h, "p": pp, "q": qq}
				var ev2 := evaluate(cx, r, pos_fn(r, dd), 100)
				cands.append(cand(ev2, old_wall, "senkrecht %s h=%.0f Form %d (p %.1f q %.1f)" % ["oben" if sg > 0 else "unten", h, si, pp, qq], dd, Vector2.ZERO, sp))
				h += 4.0
	for deg: float in [-45.0, -30.0, -15.0, 15.0, 30.0, 45.0]:
		var tilt := Vector2(sin(deg_to_rad(deg)), -cos(deg_to_rad(deg)))
		for si in 7:
			var sp2: Array = shapes[si]
			var h2 := 6.0
			while h2 <= 200.0:
				var dd2 := {"h": h2}
				var ev3 := evaluate(cx, r, pos_fn(r, dd2, tilt, sp2), 100)
				cands.append(cand(ev3, old_wall, "schräg %d° h=%.0f Form %d" % [int(deg), h2, si], dd2, tilt, sp2))
				h2 += 6.0
	out["kandidaten"] = cands.size()
	# beste ohne Wandverstoß (Wand höchstens um TOL+1 tiefer als alt)
	var lim: float = SA.WALL_TOL + 1.0
	var best_free: Array = []
	var best_clear: Array = []
	var pareto: Dictionary = {}
	for cd: Array in cands:
		if float(cd[1]) <= lim and (best_free.is_empty() or float(cd[0]) < float(best_free[0])):
			best_free = cd
		if float(cd[0]) <= 1.0 and (best_clear.is_empty() or float(cd[1]) < float(best_clear[1])):
			best_clear = cd
		for t: float in [6.0, 10.0, 15.0, 20.0, 30.0, 45.0, 60.0]:
			if float(cd[1]) <= t and (not pareto.has(t) or float(cd[0]) < float(pareto[t][0])):
				pareto[t] = cd
	var par_out: Dictionary = {}
	for t: float in pareto:
		par_out["wand_extra<=%d" % int(t)] = {"gefahr_tiefe": snappedf(float(pareto[t][0]), 0.1), "wie": pareto[t][2]}
	out["pareto"] = par_out
	if not best_free.is_empty():
		out["beste_ohne_wand"] = {"gefahr_tiefe": snappedf(float(best_free[0]), 0.1), "wand_extra": snappedf(float(best_free[1]), 0.1), "wie": best_free[2]}
	if not best_clear.is_empty():
		out["frei_von_gefahr_mit_wand"] = {"wand_extra": snappedf(float(best_clear[1]), 0.1), "gefahr_tiefe": snappedf(float(best_clear[0]), 0.1), "wie": best_clear[2]}
	# Standbilder der engsten Stellen
	out["stelle_alt"] = spot(cx, r, old_pf, worst(cx, r, old_pf, old_wall, false), data, before)
	if not best_free.is_empty():
		var bf := _pf_of(r, best_free)
		out["stelle_beste_ohne_wand"] = spot(cx, r, bf, worst(cx, r, bf, old_wall, false), data, before)
	if not best_clear.is_empty():
		var bc := _pf_of(r, best_clear)
		out["stelle_frei_mit_wand"] = spot(cx, r, bc, worst(cx, r, bc, old_wall, true), data, before)
	return out

func cand(ev: Dictionary, old_wall: Dictionary, text: String, dd: Dictionary, tilt: Vector2, sp: Array) -> Array:
	var ex := 0.0
	for c: Vector2i in ev["wall"]:
		ex = maxf(ex, float(ev["wall"][c]) - float(old_wall.get(c, 0.0)))
	return [hz_max(ev["hz"]), ex, text, dd, tilt, sp]

func _pf_of(r: Dictionary, cd: Array) -> Callable:
	return pos_fn(r, cd[3], cd[4], cd[5])

func _run() -> void:
	await process_frame
	SA = load("res://scripts/puzzle/shot_arc.gd")
	AM = load("res://scripts/puzzle/arc_mask.gd")
	AN = load("res://scripts/puzzle/level_animator.gd")
	ES = load("res://scripts/puzzle/echo_sprite.gd")
	PA = load("res://scripts/puzzle/paper_art.gd")
	PL = load("res://scripts/puzzle/puzzle_level.gd")
	MS = load("res://../tools/dev/arc_measure.gd")
	var args := OS.get_cmdline_user_args()
	var eo := OS.get_environment("T8_ORIGIN")
	if eo != "":
		org = Vector2(float(eo.split(",")[0]), float(eo.split(",")[1]))
	var only: PackedStringArray = args[1].split(",") if args.size() > 1 else PackedStringArray()
	await _measure()
	print("MIRROR ", mirror_of, " hand ", hand, " catch ", catch_off)
	var res: Array = []
	for c: Dictionary in CASES:
		if not only.is_empty() and not only.has(str(c["name"])):
			continue
		var t0 := Time.get_ticks_msec()
		res.append(run_case(c))
		print(c["name"], " ", Time.get_ticks_msec() - t0, " ms")
	var fo := FileAccess.open(args[0], FileAccess.WRITE)
	fo.store_string(JSON.stringify(res, " "))
	quit(0)
