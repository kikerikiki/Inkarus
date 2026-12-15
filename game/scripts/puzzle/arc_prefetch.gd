class_name ArcPrefetch
extends RefCounted

## Lauf W1, Strang D: Plant die Ausweichbögen aller Würfe, Rückflüge und Froschflüge, die aus dem
## jetzigen Zustand möglich sind, im Voraus (ArcPlans hält die Pläne). Beim Betreten eines Raums und
## nach jedem Zug (`mark`) beginnt es neu: Die Aktionen werden auf Kopien gespielt (nur die Regeln,
## wie StuckCheck), aus den Ereignissen entstehen dieselben Eingaben, die LevelAnimator.ShotFx und die
## Froschflüge beim Abspielen bilden (Start, Ziel, Hub, Punkte, Ausnahmen). Alles in kleinen Schritten:
## `tick` hält die Zeit je Bild (ArcPlans.BUDGET_US) ein, auch mitten in einer laufenden Animation.
##
## Stimmen vorhergesagte und wirkliche Zahlen nicht (zum Beispiel weil Inky noch im Fallen steht),
## findet der Flug keinen Plan und bleibt beim alten Bogen; ArcPlans zählt das als "unknown".

var scene: PuzzleLevelScene
var _dirty := true
var _todo: Array = []
var _state: PuzzleState
var _data: PuzzleLevelData
var _room: RoomView
var _warmed := 0
var _todo_worst_us := 0
## Messung: wann der letzte Auftrag begann und wann alles fertig war (us seit Beginn).
var started_us := 0
var finished_us := 0
var requested := 0
var aborted := false

func _init(scene_: PuzzleLevelScene) -> void:
	scene = scene_

## Der Zustand hat sich geändert (Raum betreten, Zug, Rückgängig, Neustart).
func mark() -> void:
	_dirty = true

## Alles verwerfen (Raumwechsel, Neustart, Tod, Level verlassen).
func clear() -> void:
	_todo.clear()
	_dirty = true
	finished_us = 0
	ArcPlans.clear()

## Ist alles geplant, was aus dem Zustand möglich ist?
func idle() -> bool:
	return not _dirty and _todo.is_empty() and not ArcPlans.busy()

func tick(budget_us: int = ArcPlans.BUDGET_US) -> int:
	if scene == null or scene.state == null or scene.data == null or scene.rooms.is_empty():
		return 0
	if not ShotArc.enabled or not ArcPlans.enabled:
		return 0
	if scene.is_transitioning():
		return 0
	var t0 := Time.get_ticks_usec()
	if _dirty:
		_restart()
	# Höchstens die Hälfte der Zeit für das Durchspielen der Aktionen, der Rest für die Pläne.
	var share := budget_us / 2
	while not _todo.is_empty():
		var used := Time.get_ticks_usec() - t0
		if used >= share or (used > 0 and used + _todo_worst_us > share):
			break
		var f: Callable = _todo.pop_front()
		var s0 := Time.get_ticks_usec()
		f.call()
		_todo_worst_us = maxi(_todo_worst_us, Time.get_ticks_usec() - s0)
	var spent := Time.get_ticks_usec() - t0
	if ArcPlans.busy():
		ArcPlans.tick(maxi(budget_us - spent, 0))
	elif _todo.is_empty() and finished_us == 0 and started_us > 0:
		finished_us = Time.get_ticks_usec() - started_us
	return Time.get_ticks_usec() - t0

func _restart() -> void:
	_dirty = false
	_todo.clear()
	finished_us = 0
	requested = 0
	var s := scene.state
	_data = scene.data
	_room = scene.current_room()
	started_us = Time.get_ticks_usec()
	if s.dead or s.won:
		ArcPlans.note_group("")
		finished_us = 1
		return
	_state = s.clone()
	ArcPlans.note_group(ArcPlans.group_of(_data, _state))
	# Masken: Geschoss in allen Richtungen, Inky beim Sprung (einmal je Raum, danach liegen sie im Speicher).
	if _warmed != _data.get_instance_id():
		_warmed = _data.get_instance_id()
		var steps := ShotArc.warm_steps(_data, _state, ShotArc.origin_of(_room), scene.player_sprite, scene._sprite_rest)
		for i in range(1, steps.size()):   # Schritt 0 wäre die Szene: die baut ArcPlans in Zeilen
			_todo.append(steps[i])
	var p := _state.player
	for dx in [-1, 1]:
		_todo.append(_act.bind("m", dx))
	for dy in [-1, 1]:
		_todo.append(_act.bind("c", dy))
	var echoes: Array = []
	for cell: Vector2i in _state.statues:
		echoes.append(cell)
	for cell: Vector2i in _state.wet:
		if not echoes.has(cell):
			echoes.append(cell)
	for cell: Vector2i in echoes:
		if PuzzleRules.can_suck(_data, _state, cell):
			_todo.append(_act.bind("s", cell))
	# Würfe: nahe Ziele zuerst.
	var cells: Array = []
	for r in _data.rows:
		for c in _data.cols:
			var cell := Vector2i(c, r)
			if cell != p and PuzzleRules.manhattan(p, cell) <= _data.radius:
				cells.append(cell)
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return PuzzleRules.manhattan(p, a) < PuzzleRules.manhattan(p, b))
	for cell: Vector2i in cells:
		_todo.append(_act.bind("t", cell))

# ---------------------------------------------------------------- Aktionen

func _act(kind: String, arg: Variant) -> void:
	var c := _state.clone()
	var ev: Array
	match kind:
		"m":
			ev = PuzzleRules.apply_move(_data, c, int(arg))
		"c":
			ev = PuzzleRules.apply_climb(_data, c, int(arg))
		"t":
			ev = PuzzleRules.apply_throw(_data, c, arg)
		_:
			ev = PuzzleRules.apply_suck(_data, c, arg)
	if ev.is_empty() or c.dead:
		return
	var facing := scene._facing
	if kind == "m":
		facing = int(arg)
	elif kind == "s":
		facing = signi((arg as Vector2i).x - _state.player.x) if (arg as Vector2i).x != _state.player.x else facing
	_walk_flights(ev, facing)
	if kind == "t":
		_throw(ev, c, facing)
	elif kind == "s":
		_suck(ev, facing)

func _origin() -> Vector2:
	return ShotArc.origin_of(_room)

func _ask(prefix: String, nums: PackedFloat64Array, tag: String, origin: Vector2, make: Callable,
		prep: Callable = Callable()) -> void:
	requested += 1
	ArcPlans.request(prefix, nums, tag, _data, _state, origin, make, false, prep)

# ---------------------------------------------------------------- Inky und Objekte auf Fröschen

## Inkys Froschflug (LevelAnimator._fling_player) und die Flüge von Objekten (RoomView._fling_path).
func _walk_flights(ev: Array, facing: int) -> void:
	var in_throw := false
	for i in ev.size():
		var e: Dictionary = ev[i]
		match str(e["t"]):
			"throw":
				in_throw = true
			"statue", "fill", "echo_lost", "jam":
				in_throw = false
			"frog":
				if str(e["who"]) == "player":
					_inky_flight(ev, i, facing)
				elif str(e["who"]) == "obj" and not in_throw:
					_object_flight(e)

func _inky_flight(ev: Array, i: int, facing: int) -> void:
	var e: Dictionary = ev[i]
	var path: Array = e["path"]
	var n := path.size()
	if n == 0:
		return
	var pts: Array = [scene.cell_pos(e["from"])]
	for c: Vector2i in path:
		pts.append(scene.cell_pos(c))
	var cut := 1.0
	for j in range(i + 1, ev.size()):
		var later: Dictionary = ev[j]
		var t := str(later["t"])
		if t == "death":
			for k in n - 1:
				if later["at"] == path[k]:
					cut = float(k + 1) / float(n)
			break
		if t == "fall" or t == "teleport":
			break
		if t == "frog" and later["who"] == "player":
			break
	var mirror := 1 if InkySprite.scale_sign(facing) < 0.0 else 0
	var exempt: Array = [e["from"], path[ShotArc.frog_end_index(cut, n)]]
	var tag := inky_tag(mirror)
	var origin := _origin()
	var prefix := ArcPlans.frog_key(_data, _state, origin, tag, exempt, false)
	_ask(prefix, ArcPlans.frog_nums(pts, cut), "inky", origin,
		ArcPlans.frog_make(inky_fig(scene, mirror, cut), pts, cut, exempt, false), inky_prep(scene, mirror))

## Die Masken der Sprungbilder Inkys in Schritten (vor dem Plan, damit dessen Bau nicht ruckelt).
static func inky_prep(sc: PuzzleLevelScene, mirror: int) -> Callable:
	return func() -> RefCounted:
		return ArcMask.figure_job(sc.player_sprite, &"jump", mirror == 1, ShotArc.jump_pos(sc._sprite_rest))

static func inky_tag(mirror: int) -> String:
	return "inky:%d:%s" % [mirror, str(Skins.current()["id"])]

static func inky_fig(sc: PuzzleLevelScene, mirror: int, cut: float) -> Callable:
	return func() -> Callable:
		return ShotArc.figure_fig(sc.player_sprite, &"jump", 0.03, PaperArt.FLING_TIME * cut, mirror, true,
			ShotArc.jump_pos(sc._sprite_rest))

static func box_tag() -> String:
	return "box"

static func box_fig_make() -> Callable:
	return func() -> Callable:
		var half := PuzzleGrid.CELL_SIZE * 0.4
		return ShotArc.box_fig(half, half, half)

func _object_flight(e: Dictionary) -> void:
	var path: Array = e["path"]
	if path.is_empty():
		return
	var g := _room.grid
	var start: Vector2i = e["from"]
	var way: Array = [g.cell_center(start)]
	for c: Vector2i in path:
		way.append(g.cell_center(c))
	var exempt: Array = [start, path[path.size() - 1]]
	var origin := g.cell_top_left(Vector2i.ZERO)
	var prefix := ArcPlans.frog_key(_data, _state, origin, box_tag(), exempt, false)
	_ask(prefix, ArcPlans.frog_nums(way, 1.0), "objekt", origin,
		ArcPlans.frog_make(box_fig_make(), way, 1.0, exempt, false))

# ---------------------------------------------------------------- Wurf

func _floor_point(cell: Vector2i) -> Vector2:
	return _room.cell_center(cell) + Vector2(0, PuzzleGrid.CELL_SIZE * 0.34)

## LevelAnimator._throw und ShotFx._launch_throw / _build_legs.
func _throw(ev: Array, after: PuzzleState, facing: int) -> void:
	var index := -1
	for i in ev.size():
		if str(ev[i]["t"]) == "throw":
			index = i
			break
	if index < 0:
		return
	var e: Dictionary = ev[index]
	var from: Vector2i = e["from"]
	var entry: Vector2i = e["to"]
	var rest := entry
	var outcome := ""
	var flings: Array = []
	for j in range(index + 1, ev.size()):
		var ev2: Dictionary = ev[j]
		var t := str(ev2["t"])
		if t == "frog":
			flings.append(ev2)
			continue
		if t == "echo_fall":
			rest = ev2["to"]
			continue
		if t == "statue":
			outcome = "statue"
			rest = ev2["at"]
		elif t == "fill":
			outcome = "fill"
			rest = ev2["at"]
		elif t == "echo_lost":
			outcome = "lost"
			rest = ev2["at"]
		elif t != "jam":
			break
		break
	var face := facing
	if entry.x != from.x:
		face = 1 if entry.x > from.x else -1
	var first_stop: Vector2i = rest if flings.is_empty() else (flings[0]["from"] as Vector2i)
	var a := scene.rest_art_point(LevelAnimator.THROW_POINT, from, _state, face)
	var b: Vector2
	if first_stop != entry:
		b = _room.cell_center(entry)
	elif outcome == "fill" and flings.is_empty():
		b = _room.cell_center(entry)
	else:
		b = _floor_point(entry)
	var dist := float(absi(entry.x - after.player.x) + absi(entry.y - after.player.y))
	var lift := PuzzleGrid.CELL_SIZE * (0.3 + 0.12 * dist)
	var origin := _origin()
	var exempt: Array = [entry]
	_ask(ArcPlans.shot_key(_data, _state, origin, exempt), ArcPlans.shot_nums(a, b, lift), "wurf", origin,
		ArcPlans.shot_make(a, b, lift, exempt))
	# Die Bögen über die Frösche (ShotFx._build_legs): im Flug (Weltkoordinaten) und in der Vorschau (Feld).
	for n in flings.size():
		var f: Dictionary = flings[n]
		var path: Array = f["path"]
		if path.is_empty():
			continue
		var cut := 1.0
		if n == flings.size() - 1:
			for k in path.size() - 1:
				if rest == path[k]:
					cut = float(k + 1) / float(path.size())
		var ex: Array = [f["from"], path[ShotArc.frog_end_index(cut, path.size())]]
		var pts: Array = [_floor_point(f["from"])]
		for c: Vector2i in path:
			pts.append(_floor_point(c))
		_ask(ArcPlans.frog_key(_data, _state, origin, "shot", ex, true), ArcPlans.frog_nums(pts, cut), "bein", origin,
			ArcPlans.frog_make(shot_fig_make(), pts, cut, ex, true))
		var g := _room.grid
		var vorigin := g.cell_top_left(Vector2i.ZERO)
		if vorigin != origin:
			var drop := Vector2(0, PuzzleGrid.CELL_SIZE * 0.34)
			var vpts: Array = [g.cell_center(f["from"]) + drop]
			for c: Vector2i in path:
				vpts.append(g.cell_center(c) + drop)
			_ask(ArcPlans.frog_key(_data, _state, vorigin, "shot", ex, true), ArcPlans.frog_nums(vpts, cut), "bein_v", vorigin,
				ArcPlans.frog_make(shot_fig_make(), vpts, cut, ex, true))
		if cut < 1.0:
			return

static func shot_fig_make() -> Callable:
	return func() -> Callable:
		return ShotArc.shot_fig()

## LevelAnimator._suck und ShotFx._launch_return.
func _suck(ev: Array, facing: int) -> void:
	for e: Dictionary in ev:
		if str(e["t"]) != "suck":
			continue
		var from: Vector2i = e["from"]
		var a := _floor_point(from)
		var b := scene.rest_art_point(LevelAnimator.CATCH_POINT, _state.player, _state, facing)
		var lift := PuzzleGrid.CELL_SIZE * 0.25
		var origin := _origin()
		var exempt: Array = [from]
		_ask(ArcPlans.shot_key(_data, _state, origin, exempt), ArcPlans.shot_nums(a, b, lift), "rueck", origin,
			ArcPlans.shot_make(a, b, lift, exempt))
		return
