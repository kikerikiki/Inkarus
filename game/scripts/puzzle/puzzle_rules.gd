class_name PuzzleRules
extends RefCounted

## Die kompletten Spielregeln als pure, deterministische Funktionen über
## (PuzzleLevelData, PuzzleState). Keine Nodes, keine Zeit, kein Zufall.
##
## WICHTIG: tools/solver/solver.py spiegelt dieses Modul 1:1. Wer hier eine
## Regel ändert, ändert sie auch dort — sonst lügt der Solver.
##
## Regelübersicht:
## - Der Player bewegt sich zellweise links/rechts, steigt genau 1 Zelle hoch
##   (Stufe), fällt beliebig tief ohne Schaden. Kein Sprung über Lücken.
## - Tödliche Zellen ('x') und offene Pfützen ('~') sind nicht begehbar;
##   hineinFALLEN tötet (die zwei Todesarten: tödliche Zelle, aus dem Level fallen).
## - Wurf: Zielzelle in Manhattan-Reichweite, Sichtlinie, Zelle frei; das Echo
##   fällt vom Ziel senkrecht bis es aufliegt und wird sofort tragfähig (die
##   "nass"-Phase ist rein visuell, siehe REBUILD_LOG Phase 1).
## - Pfütze: ein hineingeworfenes/fallendes Echo füllt sie dauerhaft (Budget
##   bleibt verbraucht) und macht die Zelle zu festem Boden.
## - Zurücksaugen: Statue in Reichweite + Sichtlinie antippen -> Budget zurück.
## - Druckplatten ('P'/'Q') sind gedrückt, solange Player oder Statue auf der
##   Zelle steht; Türen ('D'/'F') der Gruppe sind offen solange gedrückt oder
##   solange jemand in der Türzelle steht (keine Quetsch-Tode).
## - Nach jeder Aktion wird Schwerkraft bis zum Fixpunkt aufgelöst:
##   Statuen fallen (von unten nach oben iteriert), dann der Player.

const UP := Vector2i(0, -1)
const DOWN := Vector2i(0, 1)

# ---------------------------------------------------------------- Scoring

## Sterne: par -> 3, par+1 -> 2, gelöst -> 1. Zeit spielt nie eine Rolle.
static func stars_for(echoes_used: int, par: int) -> int:
	if echoes_used <= par:
		return 3
	if echoes_used <= par + 1:
		return 2
	return 1

# ---------------------------------------------------------------- Grundlagen

static func initial_state(data: PuzzleLevelData) -> PuzzleState:
	var s := PuzzleState.new()
	s.player = data.spawn
	return s

static func _door_group(ch: String) -> int:
	if ch == "D": return 0
	if ch == "F": return 1
	return -1

static func _plate_group(ch: String) -> int:
	if ch == "P": return 0
	if ch == "Q": return 1
	return -1

static func plate_pressed(data: PuzzleLevelData, s: PuzzleState, group: int) -> bool:
	for cell in data.plate_cells(group):
		if s.player == cell or s.statues.has(cell):
			return true
	return false

## Fest im Sinne von: blockiert Bewegung, Sichtlinie und trägt Gewicht.
static func is_solid(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	var ch := data.at(cell)
	if ch == "#":
		return true
	if s.statues.has(cell):
		return true
	if ch == "~" and s.filled.has(cell):
		return true
	var dg := _door_group(ch)
	if dg >= 0:
		if plate_pressed(data, s, dg):
			return false
		return s.player != cell  # besetzte Tür bleibt offen (kein Quetschen)
	return false

## Tödlich beim Betreten (nur durch Fallen erreichbar, Laufen dorthin ist geblockt).
static func is_lethal(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	var ch := data.at(cell)
	if ch == "x":
		return true
	return ch == "~" and not s.filled.has(cell)

static func manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)

## Sichtlinie zwischen zwei Zellen (Endpunkte zählen nicht als Blocker).
## Bresenham — exakt so auch im Solver implementiert.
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

# ---------------------------------------------------------------- Schwerkraft

## Löst Schwerkraft bis zum Fixpunkt auf. Statuen zuerst (unterste zuerst),
## dann der Player. Türen sind abgeleiteter Zustand und wirken sofort.
static func settle(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	var guard := 0
	while guard < 300:
		guard += 1
		var changed := false
		var cells: Array = s.statues.keys()
		cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return a.y > b.y or (a.y == b.y and a.x < b.x))
		for from: Vector2i in cells:
			if not s.statues.has(from):
				continue
			if _drop_statue(data, s, from, events):
				changed = true
		if _drop_player(data, s, events):
			changed = true
		if s.dead:
			return
		if not changed:
			return

static func _drop_statue(data: PuzzleLevelData, s: PuzzleState, from: Vector2i, events: Array) -> bool:
	var pos := from
	while true:
		var below := pos + DOWN
		if not data.in_bounds(below):
			s.statues.erase(from)
			events.append({"t": "statue_lost", "from": from, "at": pos})
			return true
		if below == s.player:
			break  # ruht auf dem Player; nächstes Settle prüft erneut
		if is_solid(data, s, below):
			break
		if data.at(below) == "x":
			s.statues.erase(from)
			events.append({"t": "statue_lost", "from": from, "at": below})
			return true
		if data.at(below) == "~" and not s.filled.has(below):
			s.statues.erase(from)
			s.filled[below] = true
			events.append({"t": "fill", "from": from, "at": below})
			return true
		pos = below
	if pos == from:
		return false
	s.statues.erase(from)
	s.statues[pos] = true
	events.append({"t": "statue_fall", "from": from, "to": pos})
	return true

static func _drop_player(data: PuzzleLevelData, s: PuzzleState, events: Array) -> bool:
	var from := s.player
	while true:
		var below := s.player + DOWN
		if not data.in_bounds(below):
			s.dead = true
			events.append({"t": "fall", "from": from, "to": s.player})
			events.append({"t": "death", "at": s.player, "cause": "fell_out"})
			return true
		if is_solid(data, s, below):
			break
		s.player = below
		if is_lethal(data, s, s.player):
			s.dead = true
			events.append({"t": "fall", "from": from, "to": s.player})
			events.append({"t": "death", "at": s.player, "cause": "lethal"})
			return true
	if s.player == from:
		return false
	events.append({"t": "fall", "from": from, "to": s.player})
	return true

static func _check_win(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	if not s.dead and not s.won and s.player == data.exit_cell:
		s.won = true
		events.append({"t": "win", "at": s.player})

# ---------------------------------------------------------------- Bewegung

## Ein Schritt nach links (-1) oder rechts (+1), inklusive 1-Zellen-Stufe.
## Gibt die Ereignisliste zurück; leer = Zug ungültig, Zustand unverändert.
static func apply_move(data: PuzzleLevelData, s: PuzzleState, dx: int) -> Array:
	if s.dead or s.won:
		return []
	var events: Array = []
	var from := s.player
	var t := from + Vector2i(dx, 0)
	if not data.in_bounds(t):
		return []
	if not is_solid(data, s, t):
		if is_lethal(data, s, t):
			return []  # in den Tod laufen gibt es nicht; nur Fallen tötet
		s.player = t
		events.append({"t": "step", "from": from, "to": t})
	else:
		var above := from + UP
		var t_up := t + UP
		if not data.in_bounds(t_up):
			return []
		if is_solid(data, s, above) or is_solid(data, s, t_up) or is_lethal(data, s, t_up):
			return []
		s.player = t_up
		events.append({"t": "step_up", "from": from, "to": t_up})
	settle(data, s, events)
	_check_win(data, s, events)
	return events

# ---------------------------------------------------------------- Werfen

## Prüft ein Wurfziel und liefert das Ergebnis der Fallsimulation:
## {} = ungültig, sonst {"rest": Zelle} oder {"fill": Pfützenzelle}.
static func throw_outcome(data: PuzzleLevelData, s: PuzzleState, t: Vector2i) -> Dictionary:
	if s.dead or s.won:
		return {}
	if s.spent >= data.ink:
		return {}
	if not data.in_bounds(t) or t == s.player:
		return {}
	if is_solid(data, s, t):
		return {}
	var ch := data.at(t)
	if ch == "E" or ch == "x":
		return {}
	# Druckplatten sind bewusst kein direktes Wurfziel: das Echo landet dort
	# durch Fallen (Zelle darüber antippen). So bleibt "Platte antippen" als
	# Laufbefehl frei. Siehe docs/DESIGN.md.
	if _plate_group(ch) >= 0:
		return {}
	if data.has_placement_points and ch != "o" and ch != "~":
		return {}
	if manhattan(s.player, t) > data.radius:
		return {}
	if not line_of_sight(data, s, s.player, t):
		return {}
	if ch == "~" and not s.filled.has(t):
		return {"fill": t, "target": t}
	# Fallsimulation vom Ziel senkrecht nach unten
	var pos := t
	while true:
		var below := pos + DOWN
		if not data.in_bounds(below):
			return {}
		if below == s.player:
			return {}
		if is_solid(data, s, below):
			return {"rest": pos, "target": t}
		var bch := data.at(below)
		if bch == "x" or bch == "E":
			return {}
		if bch == "~" and not s.filled.has(below):
			return {"fill": below, "target": t}
		pos = below
	return {}

static func apply_throw(data: PuzzleLevelData, s: PuzzleState, t: Vector2i) -> Array:
	var outcome := throw_outcome(data, s, t)
	if outcome.is_empty():
		return []
	var events: Array = []
	events.append({"t": "throw", "from": s.player, "to": t})
	s.spent += 1
	s.peak = maxi(s.peak, s.spent)
	if outcome.has("fill"):
		var fcell: Vector2i = outcome["fill"]
		if fcell != t:
			events.append({"t": "echo_fall", "from": t, "to": fcell})
		s.filled[fcell] = true
		events.append({"t": "fill", "from": t, "at": fcell})
	else:
		var rest: Vector2i = outcome["rest"]
		if rest != t:
			events.append({"t": "echo_fall", "from": t, "to": rest})
		s.statues[rest] = true
		events.append({"t": "statue", "at": rest})
	settle(data, s, events)
	_check_win(data, s, events)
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
	if not s.statues.has(t):
		return false
	if manhattan(s.player, t) > data.radius:
		return false
	return line_of_sight(data, s, s.player, t)

static func apply_suck(data: PuzzleLevelData, s: PuzzleState, t: Vector2i) -> Array:
	if not can_suck(data, s, t):
		return []
	var events: Array = []
	s.statues.erase(t)
	s.spent -= 1
	events.append({"t": "suck", "from": t, "to": s.player})
	settle(data, s, events)
	_check_win(data, s, events)
	return events

# ---------------------------------------------------------------- Pathfinding

## BFS über reine Bewegungszüge zum Ziel. Liefert die dx-Folge oder [] wenn
## unerreichbar. Bewegung kann Zustand ändern (Platten -> Türen -> Statuen
## fallen), deshalb läuft die Suche über komplette Zustände.
static func pathfind(data: PuzzleLevelData, s: PuzzleState, target: Vector2i) -> Array[int]:
	if s.dead or s.won:
		return []
	if not data.in_bounds(target):
		return []
	if is_lethal(data, s, target) or is_solid(data, s, target):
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
		for dx in [-1, 1]:
			var nx := st.clone()
			var ev := apply_move(data, nx, dx)
			if ev.is_empty() or nx.dead:
				continue
			var npath := path.duplicate()
			npath.append(dx)
			if nx.player == target:
				var typed: Array[int] = []
				typed.assign(npath)
				return typed
			if nx.won:
				continue  # Level vorbei; dahinter wird nicht weitergesucht
			var k := nx.key()
			if not seen.has(k):
				seen[k] = true
				queue.append([nx, npath])
	return []
