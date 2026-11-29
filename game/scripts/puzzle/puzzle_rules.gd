class_name PuzzleRules
extends RefCounted

## Die kompletten Spielregeln als pure, deterministische Funktionen über
## (PuzzleLevelData, PuzzleState). Keine Nodes, keine Zeit, kein Zufall.
##
## WICHTIG: tools/solver/solver.py spiegelt dieses Modul 1:1. Wer hier eine
## Regel ändert, ändert sie auch dort — sonst lügt der Solver.
## Paritätsbeweis: tools/solver/parity_check.py.
##
## End-of-Action-Pipeline (exakt diese Reihenfolge, wie im Solver):
##   tick+1 -> Trocknen (wet-1) -> Ink Eater -> Förderband -> Magnet ->
##   Presse -> Schwerkraft-Fixpunkt -> Lampe (Sofort-Trocknung) ->
##   Sticky-Note-Buchführung -> Sieg-Check.
##
## Objektarten: "s" Statue (trocken), "w" nasses Echo, "b" Schiebeblock,
## "o" Boulder. Nasse Echos sind fest wie Statuen, mit zwei Ausnahmen:
## der Player kann nicht auf sie steigen, und seitliches Dagegenlaufen
## schiebt sie. Mechanik-Definitionen: game/levels/LEGEND.md.

const UP := Vector2i(0, -1)
const DOWN := Vector2i(0, 1)

# ---------------------------------------------------------------- Grundlagen

static func initial_state(data: PuzzleLevelData) -> PuzzleState:
	var s := PuzzleState.new()
	s.player = data.spawn
	for cell in data.start_blocks:
		s.blocks[cell] = true
	for cell in data.start_boulders:
		s.boulders[cell] = true
	for cell in data.start_eaters:
		s.eaters.append([cell, 1])
	var events: Array = []
	_collect_drop(data, s, events)
	settle(data, s, events)
	if not s.dead and at_exit(data, s.player):
		s.won = true
	return s

## Ausgang 'E' oder geheimer Ausgang 'X' — beide beenden den Raum.
static func is_exit_char(ch: String) -> bool:
	return ch == "E" or ch == "X"

static func at_exit(data: PuzzleLevelData, cell: Vector2i) -> bool:
	return cell == data.exit_cell or cell == data.secret_cell

## Tintentropfen '*': eingesammelt, sobald der Player die Zelle betritt oder
## hindurchfällt. Kein Einfluss auf Budget oder Regeln.
static func _collect_drop(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	if s.drop or s.player != data.drop_cell:
		return
	s.drop = true
	events.append({"t": "drop", "at": s.player})

static func _door_group(ch: String) -> int:
	if ch == "D": return 0
	if ch == "F": return 1
	return -1

static func _plate_group(ch: String) -> int:
	if ch == "P": return 0
	if ch == "Q": return 1
	return -1

static func ink_bonus(s: PuzzleState) -> int:
	var n := 0
	for k: String in s.used:
		if k.ends_with("|i"):
			n += 1
	return n

static func budget_of(data: PuzzleLevelData, s: PuzzleState) -> int:
	return data.ink + ink_bonus(s)

static func plate_pressed(data: PuzzleLevelData, s: PuzzleState, group: int) -> bool:
	for cell in data.plate_cells(group):
		if s.player == cell or s.statues.has(cell) or s.blocks.has(cell) \
				or s.boulders.has(cell):
			return true
	return false

## Objektart in Zelle: "s"/"w"/"b"/"o" oder "".
static func obj_at(s: PuzzleState, cell: Vector2i) -> String:
	if s.statues.has(cell):
		return "s"
	if s.wet.has(cell):
		return "w"
	if s.blocks.has(cell):
		return "b"
	if s.boulders.has(cell):
		return "o"
	return ""

static func _remove_obj(s: PuzzleState, cell: Vector2i) -> void:
	s.statues.erase(cell)
	s.wet.erase(cell)
	s.blocks.erase(cell)
	s.boulders.erase(cell)

static func _place_obj(s: PuzzleState, cell: Vector2i, kind: String, wet_timer: int = 0) -> void:
	match kind:
		"s": s.statues[cell] = true
		"w": s.wet[cell] = wet_timer
		"b": s.blocks[cell] = true
		"o": s.boulders[cell] = true

## Aktuelle Waagschalen-Zellen (abgeleitet): die schwerere Seite hängt eine
## Zelle tiefer. Gewicht = Player/Objekt in der Schalen-Spalte auf Höhe
## home-1 oder home. Rückgabe [links, rechts] oder [] ohne Waage.
static func scale_pans(data: PuzzleLevelData, s: PuzzleState) -> Array[Vector2i]:
	if data.scale_l.x < 0:
		return []
	var weights: Array[int] = []
	for home in [data.scale_l, data.scale_r]:
		var wsum := 0
		for dy in [-1, 0]:
			var cell := Vector2i(home.x, home.y + dy)
			if cell == s.player or obj_at(s, cell) != "":
				wsum += 1
		weights.append(wsum)
	var ly := data.scale_l.y
	var ry := data.scale_r.y
	if weights[0] > weights[1]:
		ly += 1
		ry -= 1
	elif weights[1] > weights[0]:
		ly -= 1
		ry += 1
	return [Vector2i(data.scale_l.x, ly), Vector2i(data.scale_r.x, ry)]

## Zahnrad: offen bei geradem Takt ODER wenn ein Objekt es verklemmt.
static func gear_open(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	if obj_at(s, cell) != "":
		return true
	return s.tick % 2 == 0

## Tür 'D'/'F' (Runde 6, Phase 5a): offen, solange eine Platte ihrer Gruppe
## gedrückt ist ODER etwas in der Türzelle steckt (Inky, Echo nass oder
## trocken, Block, Brocken). Eine Tür schließt nie auf etwas: Sie bleibt
## verklemmt offen, bis die Zelle frei ist, und fällt dann zu. Dasselbe
## Prinzip wie beim Zahnrad (gear_open). Folgen: Inky geht aus einer
## verklemmten Tür nach beiden Seiten hinaus; schiebt er ein nasses Echo,
## einen Block oder Brocken aus der Türzelle, steht er selbst darin und hält
## sie offen; ein trockenes Echo versperrt die offene Tür, bis man es
## zurückholt. Die Darstellung zeichnet die Tür nach DIESER Funktion, nicht
## nach is_solid (das Objekt in der Zelle ist selbst fest).
static func door_open(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	var dg := _door_group(data.at(cell))
	if dg < 0:
		return false
	if plate_pressed(data, s, dg):
		return true
	return s.player == cell or obj_at(s, cell) != ""

## Fest im Sinne von: blockiert Bewegung, Sichtlinie und trägt Gewicht.
static func is_solid(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	var ch := data.at(cell)
	if ch == "#" or ch == "h":
		return true
	if obj_at(s, cell) != "":
		return true
	if (ch == "~" or ch == "a") and s.filled.has(cell):
		return true
	if ch == "N":
		return not s.used.has(PuzzleState.used_key(cell, "gone"))
	if ch == "p":
		return not s.used.has(PuzzleState.used_key(cell, "p"))
	if ch == "j":
		return not s.used.has(PuzzleState.used_key(cell, "j"))
	if ch == "L":
		return s.tick % 2 == 1
	if ch == "z":
		return s.tick % 2 == 1
	if ch == "G":
		return not gear_open(data, s, cell)
	if ch == "V":
		return false  # Runde 6: betretbar; ohne Tinte löst sich Inky auf
	if _door_group(ch) >= 0:
		return not door_open(data, s, cell)
	var pans := scale_pans(data, s)
	if not pans.is_empty() and (cell == pans[0] or cell == pans[1]):
		return true
	return false

## Beim ENDEN eines Falls in dieser Zelle stirbt der Player.
static func is_lethal_for_player(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	var ch := data.at(cell)
	if ch == "x" or ch == "f":
		return true
	return ch == "~" and not s.filled.has(cell)

## Runde 6, R1: Tödliches ist betretbar. Wer in eine tödliche Zelle
## (ungefüllte Pfütze, Radiergummi, Sperrzone) oder in den Fresser LÄUFT,
## stirbt dort. Dornen bleiben seitlich passierbar (tödlich nur im Fall).
static func walk_kills(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	# Dornen töten immer, auch seitlich: was tödlich aussieht, tötet.
	if data.at(cell) == "^" or is_lethal_for_player(data, s, cell):
		return true
	for e: Array in s.eaters:
		if e[0] == cell:
			return true
	return false

## Woran man in dieser Zelle stirbt (für die Todes-Animation).
static func cause_at(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> String:
	for e: Array in s.eaters:
		if e[0] == cell:
			return "eater"
	match data.at(cell):
		"~": return "puddle"
		"x": return "eraser"
		"^": return "spikes"
		"f": return "zone"
		"z": return "press"
		"L": return "light"
	return "abyss"

## Tod im laufenden Zug: Zustand markieren und das Ereignis anhängen.
static func _die(s: PuzzleState, events: Array, cause: String) -> void:
	s.dead = true
	s.cause = cause
	events.append({"t": "death", "at": s.player, "cause": cause})

static func manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)

static func line_of_sight(data: PuzzleLevelData, s: PuzzleState, a: Vector2i, b: Vector2i) -> bool:
	var dx := absi(b.x - a.x)
	var dy := -absi(b.y - a.y)
	var sx := 1 if b.x > a.x else -1
	var sy := 1 if b.y > a.y else -1
	var err := dx + dy
	var cur := a
	while true:
		if cur != a and cur != b and is_solid(data, s, cur):
			return false
		if cur == b:
			break
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			cur.x += sx
		if e2 <= dx:
			err += dx
			cur.y += sy
	return true

static func on_ladder(data: PuzzleLevelData, cell: Vector2i) -> bool:
	return data.at(cell) == "H"

# ---------------------------------------------------------------- Fallenlassen

## Lässt ein Objekt ab `cell` fallen. Rückgabe {"status": "rest"|"fill"|
## "gone"|"invalid", "cell": Vector2i}. "invalid" nur bei throw_probe.
## Das Objekt ist währenddessen NICHT in den Mengen enthalten.
static func drop_object(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i,
		kind: String, wet_timer: int = 0, throw_probe: bool = false,
		events: Array = []) -> Dictionary:
	var ink := kind == "s" or kind == "w"
	var pos := cell
	var guard := 0
	while guard < 200:
		guard += 1
		var ch := data.at(pos)
		if ch == "R":
			var partner := data.rift_partner(pos)
			if partner.x >= 0 and obj_at(s, partner) == "" \
					and partner != s.player and not is_solid(data, s, partner):
				events.append({"t": "obj_teleport", "from": pos, "to": partner})
				pos = partner
				ch = data.at(pos)
		if throw_probe and is_exit_char(ch):
			return {"status": "invalid"}
		if ch == "^" or ch == "x":
			return {"status": "gone", "cell": pos}
		if ch == "~" and not s.filled.has(pos):
			if ink:
				s.filled[pos] = true
				return {"status": "fill", "cell": pos}
			return {"status": "gone", "cell": pos}
		if ch == "a" and not s.filled.has(pos):
			if ink:
				s.filled[pos] = true
				return {"status": "fill", "cell": pos}
			return {"status": "gone", "cell": pos}
		if ch == "f" and kind == "s":
			return {"status": "gone", "cell": pos}
		if ink and ch == "c":
			break
		var below := pos + DOWN
		if not data.in_bounds(below):
			return {"status": "gone", "cell": pos}
		if below == s.player:
			if throw_probe:
				return {"status": "invalid"}
			break
		if is_solid(data, s, below):
			break
		pos = below
	_place_obj(s, pos, kind, wet_timer)
	return {"status": "rest", "cell": pos}

# ---------------------------------------------------------------- Pipeline

static func end_of_action(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	s.tick += 1
	_dry_step(data, s, events)
	_eater_step(data, s, events)
	_belt_step(data, s, events)
	_magnet_step(data, s, events)
	_press_step(data, s, events)
	settle(data, s, events)
	if s.dead:
		if s.cause == "":
			s.cause = cause_at(data, s, s.player)
		events.append({"t": "death", "at": s.player, "cause": s.cause})
		return
	_lamp_step(data, s, events)
	_note_step(data, s, events)
	if not s.dead and at_exit(data, s.player):
		s.won = true
		events.append({"t": "win", "at": s.player,
			"secret": s.player == data.secret_cell})

static func _dry_step(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	if data.wet_forever:
		return  # nur die Lampe trocknet
	for cell: Vector2i in s.wet.keys():
		s.wet[cell] -= 1
		if s.wet[cell] <= 0:
			s.wet.erase(cell)
			if data.at(cell) == "f":
				events.append({"t": "obj_gone", "at": cell})
			else:
				s.statues[cell] = true
				events.append({"t": "dried", "at": cell})

static func _eater_step(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	var new_eaters: Array = []
	var sorted_eaters := s.eaters.duplicate()
	sorted_eaters.sort_custom(func(a: Array, b: Array) -> bool:
		var pa: Vector2i = a[0]
		var pb: Vector2i = b[0]
		return pa.y < pb.y or (pa.y == pb.y and pa.x < pb.x))
	for e: Array in sorted_eaters:
		var pos: Vector2i = e[0]
		var direction: int = e[1]
		var moved := false
		for dir_try in [direction, -direction]:
			var target := pos + Vector2i(dir_try, 0)
			var below := target + DOWN
			var obj := obj_at(s, target)
			if obj == "s" or obj == "w":
				_remove_obj(s, target)
				events.append({"t": "eaten", "at": target})
				new_eaters.append([target, dir_try])
				moved = true
				break
			if target == s.player:
				s.dead = true
				s.cause = "eater"
				new_eaters.append([target, dir_try])
				moved = true
				break
			if not is_solid(data, s, target) and data.in_bounds(target) \
					and (is_solid(data, s, below) or not data.in_bounds(below)):
				new_eaters.append([target, dir_try])
				moved = true
				break
		if not moved:
			new_eaters.append([pos, direction])
	s.eaters = new_eaters

static func _belt_step(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	var moves: Array = []
	for r in data.rows:
		for c in data.cols:
			var ch := data.at(Vector2i(c, r))
			if ch != "[" and ch != "]":
				continue
			var direction := -1 if ch == "[" else 1
			var above := Vector2i(c, r - 1)
			var kind := obj_at(s, above)
			if kind == "":
				continue
			moves.append([above, direction, kind])
	moves.sort_custom(func(a: Array, b: Array) -> bool:
		var ax: int = (a[0] as Vector2i).x * (a[1] as int)
		var bx: int = (b[0] as Vector2i).x * (b[1] as int)
		return ax > bx)
	for m: Array in moves:
		var cell: Vector2i = m[0]
		var direction: int = m[1]
		var kind: String = m[2]
		if obj_at(s, cell) != kind:
			continue
		var target := cell + Vector2i(direction, 0)
		if target == s.player or is_solid(data, s, target) \
				or not data.in_bounds(target):
			continue
		var timer: int = s.wet.get(cell, 0)
		_remove_obj(s, cell)
		drop_object(data, s, target, kind, timer, false, events)

static func _magnet_step(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	for magnet in data.magnets:
		for dirv: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var cur := magnet + dirv
			while data.in_bounds(cur):
				var kind := obj_at(s, cur)
				if kind == "s" or kind == "w":
					if manhattan(cur, magnet) <= 1:
						_remove_obj(s, cur)
						events.append({"t": "obj_gone", "at": cur})
					else:
						var target := cur - dirv
						var timer: int = s.wet.get(cur, 0)
						_remove_obj(s, cur)
						_place_obj(s, target, kind, timer)
					break
				if kind != "" or is_solid(data, s, cur) or cur == s.player:
					break
				cur += dirv

## Takt-Stempel: Presse 'z' UND Lichtfalle 'L' schlagen bei ungeradem Takt
## zu — Tinte in der Zelle wird zerstört, der Player stirbt.
static func _press_step(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	if s.tick % 2 != 1:
		return
	for r in data.rows:
		for c in data.cols:
			var ch := data.at(Vector2i(c, r))
			if ch != "z" and ch != "L":
				continue
			var cell := Vector2i(c, r)
			var obj := obj_at(s, cell)
			if obj == "s" or obj == "w":
				_remove_obj(s, cell)
				events.append({"t": "obj_gone", "at": cell})
			if s.player == cell:
				s.dead = true
				s.cause = "press" if ch == "z" else "light"

static func _lamp_step(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	for lamp in data.lamps:
		var cur := lamp + DOWN
		while data.in_bounds(cur):
			if s.wet.has(cur):
				s.wet.erase(cur)
				if data.at(cur) == "f":
					events.append({"t": "obj_gone", "at": cur})
				else:
					s.statues[cur] = true
					events.append({"t": "dried", "at": cur})
				break
			if is_solid(data, s, cur):
				break
			cur += DOWN

static func _note_step(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	for r in data.rows:
		for c in data.cols:
			if data.at(Vector2i(c, r)) != "N":
				continue
			var cell := Vector2i(c, r)
			if s.used.has(PuzzleState.used_key(cell, "gone")):
				continue
			var standing := s.player == Vector2i(c, r - 1)
			if standing:
				s.used[PuzzleState.used_key(cell, "armed")] = true
			elif s.used.has(PuzzleState.used_key(cell, "armed")):
				s.used[PuzzleState.used_key(cell, "gone")] = true
				events.append({"t": "note_gone", "at": cell})

# ---------------------------------------------------------------- Schwerkraft

static func settle(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	var guard := 0
	while guard < 300:
		guard += 1
		var changed := false
		var objs: Array = []
		for cell: Vector2i in s.statues:
			objs.append([cell, "s"])
		for cell: Vector2i in s.wet:
			objs.append([cell, "w"])
		for cell: Vector2i in s.blocks:
			objs.append([cell, "b"])
		for cell: Vector2i in s.boulders:
			objs.append([cell, "o"])
		objs.sort_custom(func(a: Array, b: Array) -> bool:
			var pa: Vector2i = a[0]
			var pb: Vector2i = b[0]
			if pa.y != pb.y:
				return pa.y > pb.y
			if pa.x != pb.x:
				return pa.x < pb.x
			return (a[1] as String) < (b[1] as String))
		# Dünnes Papier bricht unter einer (trockenen) Statue — der Träger
		# verschwindet dauerhaft, die Statue fällt in derselben Settle-Runde.
		for cell: Vector2i in s.statues.keys():
			var below_p := cell + DOWN
			if data.at(below_p) == "p" \
					and not s.used.has(PuzzleState.used_key(below_p, "p")):
				s.used[PuzzleState.used_key(below_p, "p")] = true
				events.append({"t": "paper_break", "at": below_p})
				changed = true
		for o: Array in objs:
			var cell: Vector2i = o[0]
			var kind: String = o[1]
			if obj_at(s, cell) != kind:
				continue
			if (kind == "s" or kind == "w") and data.at(cell) == "c":
				continue  # Kaffeefleck: Tinte klebt, Schwerkraft greift nicht
			var below := cell + DOWN
			if data.in_bounds(below) and (below == s.player or is_solid(data, s, below)):
				continue
			var timer: int = s.wet.get(cell, 0)
			_remove_obj(s, cell)
			if not data.in_bounds(below):
				events.append({"t": "obj_gone", "at": cell})
				changed = true
				continue
			var res := drop_object(data, s, below, kind, timer, false, events)
			if res["status"] != "rest" or res.get("cell", cell) != cell:
				changed = true
				if res["status"] == "rest":
					events.append({"t": "obj_fall", "from": cell, "to": res["cell"], "kind": kind})
				elif res["status"] == "fill":
					events.append({"t": "fill", "from": cell, "at": res["cell"]})
				else:
					events.append({"t": "obj_gone", "at": cell})
		# Player fallen lassen
		var from := s.player
		var moved := false
		var drop_ev: Array = []  # hinter dem fall-Ereignis einsortiert
		while true:
			if on_ladder(data, s.player):
				break
			var below := s.player + DOWN
			if not data.in_bounds(below):
				s.dead = true
				s.cause = "abyss"
				events.append({"t": "fall", "from": from, "to": s.player})
				return
			if is_solid(data, s, below):
				break
			s.player = below
			moved = true
			_collect_drop(data, s, drop_ev)
			var pch := data.at(s.player)
			if pch == "R":
				var partner := data.rift_partner(s.player)
				if partner.x >= 0 and not is_solid(data, s, partner) \
						and obj_at(s, partner) == "":
					events.append({"t": "teleport", "from": s.player, "to": partner})
					s.player = partner
					pch = data.at(s.player)
			if pch == "^" or is_lethal_for_player(data, s, s.player):
				s.dead = true
				s.cause = cause_at(data, s, s.player)
				events.append({"t": "fall", "from": from, "to": s.player})
				return
		if moved:
			events.append({"t": "fall", "from": from, "to": s.player})
		events.append_array(drop_ev)
		changed = changed or moved
		if not changed:
			return

# ---------------------------------------------------------------- Aktionen

## Betreten-Effekte: Tintenfass, Tintensauger.
static func _enter_cell_effects(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	var cell := s.player
	var ch := data.at(cell)
	_collect_drop(data, s, events)
	if ch == "i" and not s.used.has(PuzzleState.used_key(cell, "i")):
		s.used[PuzzleState.used_key(cell, "i")] = true
		events.append({"t": "ink_pickup", "at": cell})
	elif ch == "V" and not s.used.has(PuzzleState.used_key(cell, "V")):
		if s.spent >= budget_of(data, s):
			_die(s, events, "dissolve")  # R2: nichts mehr herzugeben
			return
		s.used[PuzzleState.used_key(cell, "V")] = true
		s.spent += 1
		s.peak = maxi(s.peak, s.spent)
		events.append({"t": "ink_drain", "at": cell})

static func _roll_boulder(data: PuzzleLevelData, s: PuzzleState, start: Vector2i,
		dx: int, events: Array) -> void:
	var pos := start
	var guard := 0
	while guard < 200:
		guard += 1
		var res := drop_object(data, s, pos, "o", 0, false, events)
		if res["status"] != "rest":
			if res["status"] == "gone":
				events.append({"t": "obj_gone", "at": pos})
			return
		var rest: Vector2i = res["cell"]
		var nxt := rest + Vector2i(dx, 0)
		if not data.in_bounds(nxt) or is_solid(data, s, nxt) or nxt == s.player \
				or obj_at(s, nxt) != "":
			return
		_remove_obj(s, rest)
		events.append({"t": "obj_roll", "from": rest, "to": nxt})
		pos = nxt

## Ein Schritt nach links (-1) oder rechts (+1), inkl. Stufe und Schieben.
static func apply_move(data: PuzzleLevelData, s: PuzzleState, dx: int) -> Array:
	if s.dead or s.won:
		return []
	var events: Array = []
	var from := s.player
	var t := from + Vector2i(dx, 0)
	if not data.in_bounds(t):
		return []
	var kind := obj_at(s, t)
	if kind == "w" or kind == "b" or kind == "o":
		var target := t + Vector2i(dx, 0)
		if is_solid(data, s, target) or target == s.player or not data.in_bounds(target):
			return []
		var timer: int = s.wet.get(t, 0)
		_remove_obj(s, t)
		events.append({"t": "push", "from": t, "to": target, "kind": kind})
		if kind == "o":
			_roll_boulder(data, s, target, dx, events)
		else:
			drop_object(data, s, target, kind, timer, false, events)
		s.player = t
		events.append({"t": "step", "from": from, "to": t})
	elif not is_solid(data, s, t):
		var why := cause_at(data, s, t) if walk_kills(data, s, t) else ""
		s.player = t
		events.append({"t": "step", "from": from, "to": t})
		if why != "":
			_die(s, events, why)
			return events
		if data.at(t) == "R":
			var partner := data.rift_partner(t)
			if partner.x >= 0 and not is_solid(data, s, partner) \
					and obj_at(s, partner) == "":
				events.append({"t": "teleport", "from": t, "to": partner})
				s.player = partner
	else:
		var above := from + UP
		var t_up := t + UP
		if not data.in_bounds(t_up):
			return []
		if s.wet.has(t):
			return []  # auf ein nasses Echo steigt man nicht
		if is_solid(data, s, above) or is_solid(data, s, t_up):
			return []
		var why_up := cause_at(data, s, t_up) if walk_kills(data, s, t_up) else ""
		s.player = t_up
		events.append({"t": "step_up", "from": from, "to": t_up})
		if why_up != "":
			_die(s, events, why_up)
			return events
	_enter_cell_effects(data, s, events)
	if s.dead:
		return events
	end_of_action(data, s, events)
	return events

## Leiter: eine Zelle hoch/runter, wenn Start- oder Zielzelle Leiter ist.
static func apply_climb(data: PuzzleLevelData, s: PuzzleState, dy: int) -> Array:
	if s.dead or s.won:
		return []
	var events: Array = []
	var from := s.player
	var t := from + Vector2i(0, dy)
	if not data.in_bounds(t):
		return []
	if not (on_ladder(data, from) or on_ladder(data, t)):
		return []
	if is_solid(data, s, t):
		return []
	var why := cause_at(data, s, t) if walk_kills(data, s, t) else ""
	s.player = t
	events.append({"t": "climb", "from": from, "to": t})
	if why != "":
		_die(s, events, why)
		return events
	if data.at(t) == "R":
		var partner := data.rift_partner(t)
		if partner.x >= 0 and not is_solid(data, s, partner) \
				and obj_at(s, partner) == "":
			events.append({"t": "teleport", "from": t, "to": partner})
			s.player = partner
	_enter_cell_effects(data, s, events)
	if s.dead:
		return events
	end_of_action(data, s, events)
	return events

# ---------------------------------------------------------------- Werfen

## {} = ungültig, sonst {"kind": "fill"|"rest"|"jam"|"lost", "cell",
## "target", "entry", "dissolve"}.
## Runde 6: Ein Wurf ohne verfügbare Tinte ist gültig und tötet (R2,
## "dissolve"); ein Wurf, der nichts hinterlässt, ist gültig und kostet die
## Tinte für immer ("lost", R3). Ungültig bleiben nur echte Regelgrenzen:
## Reichweite, Sichtlinie, festes oder besetztes Ziel, Ausgang, Platte, eigene
## Zelle, Punkte-Regel.
static func throw_outcome(data: PuzzleLevelData, s: PuzzleState, t: Vector2i) -> Dictionary:
	var out := _throw_outcome(data, s, t)
	if not out.is_empty():
		out["dissolve"] = s.spent >= budget_of(data, s)
	return out

static func _throw_outcome(data: PuzzleLevelData, s: PuzzleState, t: Vector2i) -> Dictionary:
	if s.dead or s.won:
		return {}
	if not data.in_bounds(t) or t == s.player:
		return {}
	var ch := data.at(t)
	if ch == "j" and not s.used.has(PuzzleState.used_key(t, "j")):
		if manhattan(s.player, t) > data.radius:
			return {}
		if not line_of_sight(data, s, s.player, t):
			return {}
		return {"kind": "jam", "cell": t, "target": t}
	if is_solid(data, s, t) or obj_at(s, t) != "":
		return {}
	if is_exit_char(ch):
		return {}
	if _plate_group(ch) >= 0:
		return {}
	if data.has_placement_points and ch != "o" and ch != "~":
		return {}
	if manhattan(s.player, t) > data.radius:
		return {}
	if not line_of_sight(data, s, s.player, t):
		return {}
	# Wind: Drift um eine Zelle, wenn frei
	var entry := t
	if data.wind != 0:
		var drift := t + Vector2i(data.wind, 0)
		if data.in_bounds(drift) and not is_solid(data, s, drift) \
				and obj_at(s, drift) == "" and not is_exit_char(data.at(drift)) \
				and drift != s.player:
			entry = drift
	var ech := data.at(entry)
	if ech == "~" and not s.filled.has(entry):
		return {"kind": "fill", "cell": entry, "target": t, "entry": entry}
	var okind := "w" if data.wet_on else "s"
	var timer := data.wet_actions + 1 if data.wet_on else 0
	var probe := s.clone()
	var res := drop_object(data, probe, entry, okind, timer, true)
	if res["status"] == "fill":
		return {"kind": "fill", "cell": res["cell"], "target": t, "entry": entry}
	if res["status"] == "gone":
		return {"kind": "lost", "cell": res.get("cell", entry), "target": t, "entry": entry}
	if res["status"] != "rest":
		return {}  # Ausgang berührt oder Landung auf dem Player
	return {"kind": "rest", "cell": res["cell"], "target": t, "entry": entry}

static func apply_throw(data: PuzzleLevelData, s: PuzzleState, t: Vector2i) -> Array:
	var outcome := throw_outcome(data, s, t)
	if outcome.is_empty():
		return []
	var events: Array = []
	events.append({"t": "throw", "from": s.player, "to": outcome.get("entry", t)})
	s.spent += 1
	s.peak = maxi(s.peak, s.spent)
	var entry: Vector2i = outcome.get("entry", t)
	match outcome["kind"]:
		"jam":
			s.used[PuzzleState.used_key(outcome["cell"], "j")] = true
			events.append({"t": "jam", "at": outcome["cell"]})
		"fill":
			var fcell: Vector2i = outcome["cell"]
			if fcell != entry:
				events.append({"t": "echo_fall", "from": entry, "to": fcell})
			s.filled[fcell] = true
			events.append({"t": "fill", "from": entry, "at": fcell})
		"rest":
			var okind := "w" if data.wet_on else "s"
			var timer := data.wet_actions + 1 if data.wet_on else 0
			var res := drop_object(data, s, entry, okind, timer, false, events)
			var rest: Vector2i = res.get("cell", entry)
			if rest != entry:
				events.append({"t": "echo_fall", "from": entry, "to": rest})
			events.append({"t": "statue", "at": rest, "wet": data.wet_on})
		"lost":
			# R3: Das Echo geht verloren, die Tinte bleibt für immer verbraucht.
			var lcell: Vector2i = outcome["cell"]
			if lcell != entry:
				events.append({"t": "echo_fall", "from": entry, "to": lcell})
			events.append({"t": "echo_lost", "at": lcell, "why": cause_at(data, s, lcell)})
	if bool(outcome.get("dissolve", false)):
		_die(s, events, "dissolve")  # R2: das letzte Stück geworfen
		return events
	end_of_action(data, s, events)
	return events

static func valid_throw_targets(data: PuzzleLevelData, s: PuzzleState) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r in data.rows:
		for c in data.cols:
			var cell := Vector2i(c, r)
			if not throw_outcome(data, s, cell).is_empty():
				out.append(cell)
	return out

# ---------------------------------------------------------------- Zurücksaugen

static func can_suck(data: PuzzleLevelData, s: PuzzleState, t: Vector2i) -> bool:
	if s.dead or s.won:
		return false
	if not s.statues.has(t) and not s.wet.has(t):
		return false
	if data.at(t) == "t":
		return false  # Klebestreifen: festgeklebt
	if manhattan(s.player, t) > data.radius:
		return false
	return line_of_sight(data, s, s.player, t)

static func apply_suck(data: PuzzleLevelData, s: PuzzleState, t: Vector2i) -> Array:
	if not can_suck(data, s, t):
		return []
	var events: Array = []
	_remove_obj(s, t)
	s.spent -= 1
	events.append({"t": "suck", "from": t, "to": s.player})
	end_of_action(data, s, events)
	return events

# ---------------------------------------------------------------- Pathfinding

## BFS über Bewegungs- UND Kletterzüge zum Ziel. Liefert Aktionsliste
## [["m", dx] | ["c", dy], ...] oder [] wenn unerreichbar.
static func pathfind(data: PuzzleLevelData, s: PuzzleState, target: Vector2i) -> Array:
	if s.dead or s.won:
		return []
	if not data.in_bounds(target):
		return []
	if is_solid(data, s, target):
		return []
	if s.player == target:
		return []
	var start := s.clone()
	var queue: Array = [[start, []]]
	var seen := {start.key(): true}
	var expanded := 0
	while not queue.is_empty():
		expanded += 1
		if expanded > 20000:
			return []
		var item: Array = queue.pop_front()
		var st: PuzzleState = item[0]
		var path: Array = item[1]
		for action: Array in [["m", -1], ["m", 1], ["c", -1], ["c", 1]]:
			var nx := st.clone()
			var ev: Array
			if action[0] == "m":
				ev = apply_move(data, nx, action[1])
			else:
				ev = apply_climb(data, nx, action[1])
			if ev.is_empty():
				continue
			var npath := path.duplicate()
			npath.append(action)
			if nx.dead:
				# R1: Der Weg führt nie DURCH Tödliches. Nur wer direkt auf
				# die tödliche Zelle tippt, geht den letzten Schritt mit.
				if nx.player == target:
					return npath
				continue
			if nx.player == target:
				return npath
			if nx.won:
				continue
			var k := nx.key()
			if not seen.has(k):
				seen[k] = true
				queue.append([nx, npath])
	return []
