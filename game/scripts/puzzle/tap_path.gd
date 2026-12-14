class_name TapPath
extends RefCounted

## Wegsuche für den Tipp (Lauf D, Teil 2): Ein Tipp ist ein Auftrag.
##
## Inky geht den kürzesten Weg zum Ziel, Zelle für Zelle, ohne Rücksicht auf
## Takt, Trocknen oder Gefahr:
##   - Jede Zelle wird höchstens einmal betreten. Damit gibt es kein Warten,
##     kein Hin und Her, keinen Umweg für eine offene Schere, einen Koi oder
##     ein trockenes Echo (2.2).
##   - Gesucht wird auf den echten Folgezuständen (apply_move/apply_climb).
##     Kommt Inky in einer Zelle, die er betritt, nicht zum Stehen, obwohl sie
##     vor dem Schritt Boden hatte (er stirbt dort, eine Platte faltet den Boden
##     unter ihm weg, ein Frosch schleudert ihn, ein Schiff oder Koi trägt ihn),
##     geht die Suche zusätzlich von dieser Zelle aus weiter, als stünde die
##     Welt still („Geist“). Damit ist jede Zelle antippbar, zu der es einen
##     Weg gibt, auch einen tödlichen (2.1, 2.4).
##   - Ausgeführt wird der Weg nur bis zu diesem ersten Geist-Schritt: Dort
##     endet der Auftrag mit dem, was die Regeln tun (Tod, Sturz, Flug).
##   - Ziel erreicht heißt: Inky betritt die Zielzelle (Schritt, Stufe,
##     Leiter) oder endet in ihr (2.3: Frosch, Schiff, Koi = Zelle darüber).
##   - Bei gleicher Länge gewinnt der Weg ohne Geist-Schritt.
## Die Regeln selbst (PuzzleRules) bleiben unberührt, und der Solver kennt
## weiter nur Einzelschritte.

const ACTIONS := [["m", -1], ["m", 1], ["c", -1], ["c", 1]]

## Aktionsliste [["m", dx] | ["c", dy], ...] für den Tipp auf `target`, schon
## gekürzt bis zum ersten Geist-Schritt; [] ohne Weg.
static func find(data: PuzzleLevelData, s: PuzzleState, target: Vector2i) -> Array:
	return search(data, s, target).get("moves", [])

## Gibt es einen Weg, auf dem Inky lebend und ungestört ankommt (Anzeige des
## Ausgangs)?
static func clean(data: PuzzleLevelData, s: PuzzleState, target: Vector2i) -> bool:
	var res := search(data, s, target, false)
	return not res.is_empty()

## {"path": ganzer Weg, "moves": ausgeführter Teil, "ghost": Index des ersten
## Geist-Schritts oder -1} oder {} ohne Weg. `ghosts` false: nur echte Wege.
static func search(data: PuzzleLevelData, s: PuzzleState, target: Vector2i,
		ghosts := true) -> Dictionary:
	if s.dead or s.won or not data.in_bounds(target) or s.player == target:
		return {}
	# Breitensuche in Lagen; je Zelle ein Eintrag [Zustand, Weg, erster Geist].
	var seen := {s.player: true}
	var layer: Array = [[s.clone(), [], -1]]
	var guard := 0
	while not layer.is_empty():
		var next := {}
		var order: Array[Vector2i] = []
		var hit: Dictionary = {}
		for item: Array in layer:
			var st: PuzzleState = item[0]
			var first: int = item[2]
			for action: Array in ACTIONS:
				guard += 1
				if guard > 6000:
					return _result(hit)
				var nx := st.clone()
				var ev: Array = PuzzleRules.apply_move(data, nx, action[1]) if action[0] == "m" \
					else PuzzleRules.apply_climb(data, nx, action[1])
				if ev.is_empty():
					continue
				var npath: Array = (item[1] as Array).duplicate()
				npath.append(action)
				var step := npath.size() - 1
				var t := _entered_cell(ev)
				# Inky steht nicht, wo er hintrat, obwohl dort Boden war.
				var ghost_at := Vector2i(-1, -1)
				if t.x >= 0 and (nx.dead or nx.player != t) and not _teleported(ev) \
						and _supported(data, st, t):
					ghost_at = t
				var g_first := first if first >= 0 else (step if ghost_at.x >= 0 or nx.dead else -1)
				if not ghosts and g_first >= 0:
					continue
				if nx.player == target or t == target:
					hit = _better(hit, npath, g_first)
					continue
				# echte Fortsetzung
				if not nx.dead and not nx.won:
					_offer(next, order, seen, nx.player, nx, npath, first)
				# Geist: die Welt steht still, Inky steht in der betretenen Zelle
				if ghost_at.x >= 0 and ghosts:
					var gs := st.clone()
					gs.player = ghost_at
					_offer(next, order, seen, ghost_at, gs, npath, g_first)
		if not hit.is_empty():
			return _result(hit)
		layer = []
		for c: Vector2i in order:
			seen[c] = true
			layer.append(next[c])
	return {}

static func _offer(next: Dictionary, order: Array[Vector2i], seen: Dictionary,
		cell: Vector2i, st: PuzzleState, path: Array, first: int) -> void:
	if seen.has(cell):
		return
	var have: Array = next.get(cell, [])
	if have.is_empty():
		order.append(cell)
		next[cell] = [st, path, first]
	elif int(have[2]) >= 0 and first < 0:
		next[cell] = [st, path, first]

static func _better(hit: Dictionary, path: Array, first: int) -> Dictionary:
	if hit.is_empty() or (int(hit["ghost"]) >= 0 and first < 0):
		return {"path": path, "ghost": first}
	return hit

static func _result(hit: Dictionary) -> Dictionary:
	if hit.is_empty():
		return {}
	var path: Array = hit["path"]
	var g: int = hit["ghost"]
	hit["moves"] = path if g < 0 else path.slice(0, g + 1)
	return hit

## Die Zelle, die Inky mit diesem Zug betreten hat (Schritt, Stufe, Leiter),
## sonst (-1, -1). Stirbt er auf halber Stufe in der Zelle über sich (Lauf T7,
## B1.1), gilt die Zelle, in die die Stufe führen sollte ("goal"): Auch sie ist
## antippbar, der Auftrag endet mit dem Tod auf dem Weg.
static func _entered_cell(events: Array) -> Vector2i:
	for e: Dictionary in events:
		var t: String = e["t"]
		if t == "step" or t == "step_up" or t == "climb":
			return e.get("goal", e["to"])
	return Vector2i(-1, -1)

static func _teleported(events: Array) -> bool:
	for e: Dictionary in events:
		if e["t"] == "teleport":
			return true
	return false

## Hatte `cell` vor dem Zug Boden unter sich (oder eine Leiter)?
static func _supported(data: PuzzleLevelData, before: PuzzleState, cell: Vector2i) -> bool:
	var below := cell + Vector2i.DOWN
	if not data.in_bounds(below):
		return false
	return PuzzleRules.is_solid(data, before, below) or PuzzleRules.is_ladder(data, before, cell)

## Tipp auf einen Frosch, ein Schiff oder einen Koi (2.3) und auf eine
## Statue: gemeint ist die Zelle darüber.
static func tap_cell(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> Vector2i:
	if s.statues.has(cell):
		return cell + Vector2i.UP
	if data.has_new:
		if PuzzleRules.frog_dir(PuzzleRules.cell_at(data, s, cell)) != 0 or s.ships.has(cell) \
				or (not s.koi.is_empty() and PuzzleRules.koi_at(s, cell)):
			return cell + Vector2i.UP
	return cell
