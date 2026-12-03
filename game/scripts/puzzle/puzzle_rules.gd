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
##   tick+1 -> Trocknen (wet-1) -> Ink Eater -> Koi -> Förderband -> Magnet ->
##   Presse/Lichtfalle (Schere) -> Bambus -> Schwerkraft-Fixpunkt ->
##   Lampe (Sofort-Trocknung) -> Sticky-Note-Buchführung -> Sieg-Check.
## Pinselstriche werden nach jedem Schritt nachgezogen (_strokes_update): Ein
## Strich ohne trockenes Pinsel-Echo verschwindet, ein trockenes Echo auf
## einem Pinselpunkt ohne Strich zieht ihn. Faltboden wird wie Türen bei jeder
## Abfrage aus dem Plattenstand bestimmt (fold_solid). Froschsprünge und
## Schiffsfahrten laufen innerhalb der auslösenden Aktion.
##
## Objektarten: "s" Statue (trocken), "w" nasses Echo, "b" Schiebeblock,
## "o" Boulder. Nasse Echos sind fest wie Statuen, mit zwei Ausnahmen:
## der Player kann nicht auf sie steigen, und seitliches Dagegenlaufen
## schiebt sie. Mechanik-Definitionen: game/levels/LEGEND.md.

const UP := Vector2i(0, -1)
const DOWN := Vector2i(0, 1)
## Höchste Strichlänge eines Pinselpunkts und Abbruch einer Froschkette.
const STROKE_MAX := 6
const FROG_JUMPS := 8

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
	for cell in data.start_ships:
		s.ships[cell] = true
	for cell in data.start_koi:
		s.koi.append([cell, 1])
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

## Faltfrosch: '(' schleudert nach links (-1), ')' nach rechts (+1).
static func frog_dir(ch: String) -> int:
	if ch == "(": return -1
	if ch == ")": return 1
	return 0

static func _fold_group(ch: String) -> int:
	if ch == "U": return 0
	if ch == "W": return 1
	return -1

## Pinselpunkt 'e' / 'w' / 'n'.
static func is_brush(ch: String) -> bool:
	return ch == "e" or ch == "w" or ch == "n"

## Tinte bleibt kleben: Kaffeefleck und Pinselpunkte.
static func _is_sticky(ch: String) -> bool:
	return ch == "c" or ch == "e" or ch == "w" or ch == "n"

static func _cell_less(a: Vector2i, b: Vector2i) -> bool:
	return a.y < b.y or (a.y == b.y and a.x < b.x)

## Faltboden 'U'/'W': fest, solange eine Platte seiner Gruppe gedrückt ist
## (Header `fold: inverse`: solange KEINE gedrückt ist). Er faltet sich nie in
## etwas hinein: Steht Inky oder ein Objekt in der Zelle, bleibt sie offen,
## bis sie frei ist (dasselbe Prinzip wie door_open). Die Darstellung zeichnet
## den Faltboden nach DIESER Funktion.
static func fold_solid(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	var fg := _fold_group(data.at(cell))
	if fg < 0:
		return false
	if plate_pressed(data, s, fg) == data.fold_inverse:
		return false
	return s.player != cell and obj_at(s, cell) == ""

static func koi_at(s: PuzzleState, cell: Vector2i) -> bool:
	for k: Array in s.koi:
		if k[0] == cell:
			return true
	return false

## Gewachsene Bambuszelle (der Spross 'Y' selbst ist statisch fest).
static func bamboo_at(s: PuzzleState, cell: Vector2i) -> bool:
	for sprout: Vector2i in s.bamboo:
		var height: int = s.bamboo[sprout]
		if sprout.x == cell.x and sprout.y - height <= cell.y and cell.y < sprout.y:
			return true
	return false

## Richtung des Strichs eines Pinsel-Echos auf `owner`: 'e' rechts, 'w' links,
## 'n' oben; mit Header `stroke: inverse` liegt der Strich auf der Gegenseite
## (er läuft auf das Echo zu). Vector2i.ZERO, wenn dort kein Pinselpunkt ist.
static func stroke_dir(data: PuzzleLevelData, owner: Vector2i) -> Vector2i:
	var v := Vector2i.ZERO
	match data.at(owner):
		"e": v = Vector2i(1, 0)
		"w": v = Vector2i(-1, 0)
		"n": v = Vector2i(0, -1)
	if data.stroke_inverse:
		v = -v
	return v

## 0 = kein Strich, 1 = waagerechter Strich (fest wie Wand), 2 = senkrechter
## Strich (Leiterzelle wie 'H', nicht fest).
static func stroke_at(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> int:
	for owner: Vector2i in s.strokes:
		if (s.strokes[owner] as Array).has(cell):
			return 2 if data.at(owner) == "n" else 1
	return 0

## Fest im Sinne von: blockiert Bewegung, Sichtlinie und trägt Gewicht.
static func is_solid(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	var ch := data.at(cell)
	if ch == "#" or ch == "h":
		return true
	if obj_at(s, cell) != "":
		return true
	if data.has_new:
		if ch == "(" or ch == ")" or ch == "Y":
			return true  # Faltfrosch, Bambus-Spross
		if s.ships.has(cell) or (not s.koi.is_empty() and koi_at(s, cell)):
			return true  # Schiff und Koi sind fester Boden
		if not s.bamboo.is_empty() and bamboo_at(s, cell):
			return true
		if not s.strokes.is_empty() and stroke_at(data, s, cell) == 1:
			return true
		if ch == "U" or ch == "W":
			return fold_solid(data, s, cell)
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

## Leiterzelle: 'H' oder eine Zelle eines senkrechten Pinselstrichs.
static func is_ladder(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	if data.at(cell) == "H":
		return true
	return not s.strokes.is_empty() and stroke_at(data, s, cell) == 2

## Offenes Wasser für Schiff und Koi: ungefüllte Pfütze ohne Schiff, Koi,
## Strich oder Bambus.
static func open_water(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	return data.in_bounds(cell) and data.at(cell) == "~" and not is_solid(data, s, cell)

## Flacher Bogen eines Froschsprungs ab `pos` in Richtung fd: die zwei Zellen
## dazwischen eine Reihe höher und die Zielzelle drei weiter müssen frei sein
## (im Raum, nicht fest, kein Objekt, nicht Inky).
static func arc_free(data: PuzzleLevelData, s: PuzzleState, pos: Vector2i, fd: int) -> bool:
	for cell: Vector2i in [pos + Vector2i(fd, -1), pos + Vector2i(2 * fd, -1),
			pos + Vector2i(3 * fd, 0)]:
		if not data.in_bounds(cell) or is_solid(data, s, cell) or cell == s.player:
			return false
	return true

## Hindernis für einen Pinselstrich: Raumrand, feste Zelle (Wand, geschlossene
## Tür, fester Faltboden, Bambus, Schiff, Koi), jedes Objekt, Inky, ein
## Tintenfresser, ein anderer Pinselpunkt, 'x' '^' 'z' 'L' 'E' 'X' '*' und jede
## Zelle eines schon gezogenen Strichs.
static func stroke_blocked(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	if not data.in_bounds(cell) or is_solid(data, s, cell) or cell == s.player:
		return true
	var ch := data.at(cell)
	if is_brush(ch) or ch == "x" or ch == "^" or ch == "z" or ch == "L" \
			or ch == "E" or ch == "X" or ch == "*":
		return true
	if stroke_at(data, s, cell) != 0:
		return true
	for e: Array in s.eaters:
		if e[0] == cell:
			return true
	return false

## Die Zellen, die ein Pinsel-Echo auf `owner` JETZT ziehen würde: ab der
## Nachbarzelle in Strichrichtung, Zelle für Zelle, bis vor das erste
## Hindernis, höchstens STROKE_MAX. Reine Funktion (auch für die Wurfvorschau).
static func stroke_cells(data: PuzzleLevelData, s: PuzzleState, owner: Vector2i) -> Array:
	var out: Array = []
	var v := stroke_dir(data, owner)
	if v == Vector2i.ZERO:
		return out
	var cur := owner + v
	while out.size() < STROKE_MAX and not stroke_blocked(data, s, cur):
		out.append(cur)
		cur += v
	return out

## Zieht die Striche nach. Ein Strich, dessen Pinsel-Echo nicht mehr trocken
## auf seinem Punkt steht (zurückgesaugt, zerstört, weggezogen), verschwindet
## sofort. Ein trockenes Echo auf einem Pinselpunkt, das noch keinen Strich
## hat, zieht ihn jetzt, einmal und endgültig (auch wenn er leer bleibt).
## Rückgabe: true, wenn ein Strich verschwunden ist.
static func _strokes_update(data: PuzzleLevelData, s: PuzzleState, events: Array) -> bool:
	if not data.has_brush:
		return false
	var gone := false
	var owners: Array = s.strokes.keys()
	owners.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return _cell_less(a, b))
	for owner: Vector2i in owners:
		if not s.statues.has(owner):
			events.append({"t": "stroke_gone", "owner": owner, "cells": s.strokes[owner]})
			s.strokes.erase(owner)
			gone = true
	var cells: Array = s.statues.keys()
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return _cell_less(a, b))
	for cell: Vector2i in cells:
		if is_brush(data.at(cell)) and not s.strokes.has(cell):
			var drawn := stroke_cells(data, s, cell)
			s.strokes[cell] = drawn
			events.append({"t": "stroke", "owner": cell, "cells": drawn,
				"dir": stroke_dir(data, cell), "ladder": data.at(cell) == "n"})
	return gone

## Bambus: Kann der Spross jetzt wachsen? Die Zelle über seiner Spitze muss
## ganz leer sein (im Raum, nicht fest, kein Objekt, nicht Inky, kein Strich,
## kein 'E', 'X', '*'), und die Höchstgrenze darf nicht erreicht sein.
static func bamboo_can_grow(data: PuzzleLevelData, s: PuzzleState, sprout: Vector2i) -> bool:
	var height: int = s.bamboo.get(sprout, 0)
	if height >= data.bamboo_max:
		return false
	var above := sprout + Vector2i(0, -height - 1)
	if not data.in_bounds(above) or is_solid(data, s, above) or above == s.player:
		return false
	var ach := data.at(above)
	return stroke_at(data, s, above) == 0 and ach != "E" and ach != "X" and ach != "*"

## Für die Darstellung: Wächst der Bambus bei der NÄCHSTEN Aktion, wenn sich
## sonst nichts ändert? (Der nächste Takt ist ungerade und der Platz frei.)
static func bamboo_grows_next(data: PuzzleLevelData, s: PuzzleState, sprout: Vector2i) -> bool:
	return s.tick % 2 == 0 and bamboo_can_grow(data, s, sprout)

## Für die Darstellung: Schere 'L' und Siegel 'z' schlagen bei der NÄCHSTEN
## Aktion zu (der nächste Takt ist ungerade).
static func takt_strikes_next(s: PuzzleState) -> bool:
	return s.tick % 2 == 0

# ---------------------------------------------------------------- Fallenlassen

## Lässt ein Objekt ab `cell` fallen. Rückgabe {"status": "rest"|"fill"|
## "gone"|"invalid", "cell": Vector2i}. "invalid" nur bei throw_probe.
## Das Objekt ist währenddessen NICHT in den Mengen enthalten.
## Faltfrosch: Landet ein Echo (auch nass) oder ein Block in der Zelle direkt
## über einem Frosch und ist der Bogen frei, fliegt es drei Zellen weiter und
## fällt dort normal weiter (Ketten bis FROG_JUMPS). Jeder Sprung steht als
## Ereignis "frog" in `events`.
static func drop_object(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i,
		kind: String, wet_timer: int = 0, throw_probe: bool = false,
		events: Array = []) -> Dictionary:
	var ink := kind == "s" or kind == "w"
	var pos := cell
	var guard := 0
	var jumps := 0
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
		if ink and _is_sticky(ch):
			break  # Kaffeefleck/Pinselpunkt: Tinte bleibt kleben
		var below := pos + DOWN
		if not data.in_bounds(below):
			return {"status": "gone", "cell": pos}
		if below == s.player:
			if throw_probe:
				return {"status": "invalid"}
			break
		if is_solid(data, s, below):
			var fd := frog_dir(data.at(below)) if data.has_frog and kind != "o" else 0
			if fd == 0 or jumps >= FROG_JUMPS or not arc_free(data, s, pos, fd):
				break
			# Froschsprung: flacher Bogen über zwei Zellen, Landung drei weiter
			jumps += 1
			var target := pos + Vector2i(3 * fd, 0)
			var arcs: Array[Vector2i] = [pos + Vector2i(fd, -1), pos + Vector2i(2 * fd, -1)]
			events.append({"t": "frog", "who": "obj", "kind": kind, "from": pos,
				"to": target, "path": [arcs[0], arcs[1], target], "frog": below, "n": jumps})
			for arc in arcs:
				var ach := data.at(arc)
				if throw_probe and is_exit_char(ach):
					return {"status": "invalid"}
				if ach == "^" or ach == "x" or (ach == "f" and kind == "s"):
					return {"status": "gone", "cell": arc}
			pos = target
			continue
		pos = below
	_place_obj(s, pos, kind, wet_timer)
	return {"status": "rest", "cell": pos}

# ---------------------------------------------------------------- Pipeline

static func end_of_action(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	s.tick += 1
	_dry_step(data, s, events)
	_strokes_update(data, s, events)  # fällige Pinselstriche entstehen beim Trocknen
	_eater_step(data, s, events)
	_strokes_update(data, s, events)
	var was_dead := s.dead
	_koi_step(data, s, events)
	if s.dead and not was_dead:
		return  # vom Koi in eine tödliche Zelle getragen (_die hat es gemeldet)
	_strokes_update(data, s, events)
	_belt_step(data, s, events)
	_strokes_update(data, s, events)
	_magnet_step(data, s, events)
	_strokes_update(data, s, events)
	_press_step(data, s, events)
	_strokes_update(data, s, events)
	_bamboo_step(data, s, events)
	settle(data, s, events)
	if s.dead:
		if s.cause == "":
			s.cause = cause_at(data, s, s.player)
		events.append({"t": "death", "at": s.player, "cause": s.cause})
		return
	_lamp_step(data, s, events)
	_strokes_update(data, s, events)  # unter der Laterne ist der Strich sofort da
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

## Inky wird in eine Zelle GETRAGEN (Schiffsfahrt, Koi). Die Zelle gilt als
## betreten: Tödliches tötet (R1), ein Riss versetzt, Tropfen, Fass und Sauger
## wirken wie bei einem Schritt.
static func _passive_enter(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	var cell := s.player
	if walk_kills(data, s, cell):
		_die(s, events, cause_at(data, s, cell))
		return
	if data.at(cell) == "R":
		var partner := data.rift_partner(cell)
		if partner.x >= 0 and not is_solid(data, s, partner) and obj_at(s, partner) == "":
			events.append({"t": "teleport", "from": cell, "to": partner})
			s.player = partner
	_enter_cell_effects(data, s, events)

## Koi 'C': schwimmt nach jeder Aktion eine Zelle in seiner Richtung, wenn dort
## offenes Wasser ist. Sonst dreht er um und schwimmt, wenn möglich, sofort
## eine Zelle zurück. Geht beides nicht, bleibt er umgedreht stehen. Was direkt
## auf ihm steht (Inky, Echo, Block, Brocken), trägt er mit, wenn die Zelle
## darüber am Ziel frei ist; sonst schwimmt er allein, und das Getragene fällt
## in der Schwerkraft. Festgeklebte Tinte (Kaffeefleck, Pinselpunkt) trägt er
## nicht. Reihenfolge mehrerer Koi: nach (y, x).
static func _koi_step(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	if s.koi.is_empty():
		return
	s.koi.sort_custom(func(a: Array, b: Array) -> bool:
		return _cell_less(a[0], b[0]))
	for i in s.koi.size():
		var pos: Vector2i = s.koi[i][0]
		var direction: int = s.koi[i][1]
		var moved := false
		for dir_try: int in [direction, -direction]:
			var target := pos + Vector2i(dir_try, 0)
			if not open_water(data, s, target):
				continue
			s.koi[i] = [target, dir_try]
			moved = true
			var above := pos + UP
			var above_to := target + UP
			var free := data.in_bounds(above_to) and not is_solid(data, s, above_to) \
				and above_to != s.player
			var on_top := "player" if s.player == above else obj_at(s, above)
			var carried := ""
			if on_top == "player":
				if free:
					s.player = above_to
					carried = "player"
			elif on_top != "" and free \
					and not ((on_top == "s" or on_top == "w") and _is_sticky(data.at(above))):
				var timer: int = s.wet.get(above, 0)
				_remove_obj(s, above)
				_place_obj(s, above_to, on_top, timer)
				carried = on_top
			events.append({"t": "koi_move", "from": pos, "to": target, "dir": dir_try,
				"turned": dir_try != direction, "carried": carried,
				"shed": on_top if carried == "" else ""})
			if carried == "player":
				_passive_enter(data, s, events)
				if s.dead:
					return
			break
		if not moved:
			s.koi[i] = [pos, -direction]
			events.append({"t": "koi_turn", "at": pos, "dir": -direction})

## Bambus 'Y': wächst bei ungeradem Takt um eine Zelle nach oben, wenn die
## Zelle über seiner Spitze ganz leer ist (bamboo_can_grow). Höchstens
## bamboo_max Zellen über dem Spross. Gewachsenes bleibt für immer.
static func _bamboo_step(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	if s.tick % 2 != 1:
		return
	for sprout in data.sprouts:
		if not bamboo_can_grow(data, s, sprout):
			continue
		var height: int = s.bamboo.get(sprout, 0) + 1
		s.bamboo[sprout] = height
		events.append({"t": "bamboo_grow", "sprout": sprout,
			"at": sprout + Vector2i(0, -height), "height": height})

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
		# Ein Strich ohne Pinsel-Echo verschwindet: was darauf stand, fällt.
		var changed := _strokes_update(data, s, events)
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
			if (kind == "s" or kind == "w") and _is_sticky(data.at(cell)):
				continue  # Kaffeefleck/Pinselpunkt: Tinte klebt, Schwerkraft greift nicht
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
		var moved := _player_fall(data, s, events)
		if s.dead:
			return
		if moved and data.has_frog:
			# nach einem Sturz über einem Frosch gelandet: er schleudert
			_frog_player(data, s, events)
			if s.dead:
				return
		changed = changed or moved
		if not changed:
			return

## Inky ist in eine Zelle gefallen oder geflogen: Tropfen einsammeln (nach
## `drop_ev`), Riss versetzt, Tödliches tötet. Rückgabe: true, wenn er tot ist.
static func _fall_cell(data: PuzzleLevelData, s: PuzzleState, drop_ev: Array,
		events: Array) -> bool:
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
		return true
	return false

## Lässt Inky fallen, bis er steht (oder stirbt). true, wenn er gefallen ist.
static func _player_fall(data: PuzzleLevelData, s: PuzzleState, events: Array) -> bool:
	var from := s.player
	var moved := false
	var drop_ev: Array = []  # hinter dem fall-Ereignis einsortiert
	while true:
		if is_ladder(data, s, s.player):
			break
		var below := s.player + DOWN
		if not data.in_bounds(below):
			s.dead = true
			s.cause = "abyss"
			events.append({"t": "fall", "from": from, "to": s.player})
			return moved
		if is_solid(data, s, below):
			break
		s.player = below
		moved = true
		if _fall_cell(data, s, drop_ev, events):
			events.append({"t": "fall", "from": from, "to": s.player})
			return moved
	if moved:
		events.append({"t": "fall", "from": from, "to": s.player})
	events.append_array(drop_ev)
	return moved

## Inky ist gerade in der Zelle direkt über einem Frosch GELANDET (Schritt,
## Stufe, Leiter, Sturz, anderer Frosch). Ist der Bogen frei, fliegt er drei
## Zellen weiter und fällt dort sofort normal weiter. Die zwei Bogenzellen und
## die Zielzelle gelten als durchflogen wie Zellen eines Sturzes (Tropfen,
## Tödliches; ein Riss wirkt nur am Ziel). Ketten bis FROG_JUMPS Sprünge. Ist
## der Bogen belegt, passiert nichts. Stirbt Inky, sind s.dead und s.cause
## gesetzt; das Ereignis "death" hängt der Aufrufer an.
static func _frog_player(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	var jumps := 0
	while jumps < FROG_JUMPS:
		var pos := s.player
		var frog := pos + DOWN
		var fd := frog_dir(data.at(frog))
		if fd == 0 or not arc_free(data, s, pos, fd):
			return
		jumps += 1
		var target := pos + Vector2i(3 * fd, 0)
		var arcs: Array[Vector2i] = [pos + Vector2i(fd, -1), pos + Vector2i(2 * fd, -1)]
		events.append({"t": "frog", "who": "player", "kind": "", "from": pos,
			"to": target, "path": [arcs[0], arcs[1], target], "frog": frog, "n": jumps})
		for arc in arcs:
			s.player = arc
			_collect_drop(data, s, events)
			if data.at(arc) == "^" or is_lethal_for_player(data, s, arc):
				s.dead = true
				s.cause = cause_at(data, s, arc)
				return
		s.player = target
		if _fall_cell(data, s, events, events):
			return
		_player_fall(data, s, events)
		if s.dead:
			return

## Papierschiff: Inky hat mit einem Schritt die Zelle direkt über einem Schiff
## betreten. Das Schiff gleitet mit ihm in Schrittrichtung weiter, solange die
## nächste Zelle der Wasserreihe offenes Wasser ist UND die Zelle darüber
## frei. Überfahrene Zellen gelten als betreten (_passive_enter); ein Ausgang
## beendet die Fahrt, ein Riss auch. Je Zelle ein Ereignis "ship_step".
static func _ship_ride(data: PuzzleLevelData, s: PuzzleState, dx: int, events: Array) -> void:
	var ship := s.player + DOWN
	if not s.ships.has(ship):
		return
	while true:
		var nxt := ship + Vector2i(dx, 0)
		var up := nxt + UP
		if not open_water(data, s, nxt):
			return
		if not data.in_bounds(up) or is_solid(data, s, up):
			return
		s.ships.erase(ship)
		s.ships[nxt] = true
		events.append({"t": "ship_step", "from": ship, "to": nxt,
			"player_from": s.player, "player_to": up, "dir": dx})
		ship = nxt
		s.player = up
		_passive_enter(data, s, events)
		if s.dead or s.player != up or at_exit(data, up):
			return

## Was ein Schritt in derselben Aktion noch auslöst: Schiffsfahrt (nur
## seitlicher Schritt, dx != 0), dann Froschsprung. Steht Inky schon im
## Ausgang, passiert beides nicht.
static func _after_step(data: PuzzleLevelData, s: PuzzleState, dx: int,
		teleported: bool, events: Array) -> void:
	if at_exit(data, s.player):
		return
	if dx != 0 and not teleported and not s.ships.is_empty():
		_ship_ride(data, s, dx, events)
		if s.dead or at_exit(data, s.player):
			return
	if data.has_frog:
		_frog_player(data, s, events)
		if s.dead:
			events.append({"t": "death", "at": s.player, "cause": s.cause})

## Faltboden-Ereignisse für die Darstellung: welche Faltböden haben in dieser
## Aktion ihren Zustand gewechselt? {"t": "fold", "at": Zelle, "solid": bool}
static func _fold_snapshot(data: PuzzleLevelData, s: PuzzleState) -> Dictionary:
	var out: Dictionary = {}
	for group in 2:
		for cell in data.fold_cells(group):
			out[cell] = fold_solid(data, s, cell)
	return out

static func _fold_events(data: PuzzleLevelData, s: PuzzleState, before: Dictionary,
		events: Array) -> void:
	if events.is_empty():
		return
	for cell: Vector2i in before:
		var now := fold_solid(data, s, cell)
		if now != before[cell]:
			events.append({"t": "fold", "at": cell, "solid": now})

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
## Löst in derselben Aktion Schiffsfahrt und Froschsprung aus (_after_step).
static func apply_move(data: PuzzleLevelData, s: PuzzleState, dx: int) -> Array:
	if not data.has_fold:
		return _move(data, s, dx)
	var before := _fold_snapshot(data, s)
	var events := _move(data, s, dx)
	_fold_events(data, s, before, events)
	return events

static func _move(data: PuzzleLevelData, s: PuzzleState, dx: int) -> Array:
	if s.dead or s.won:
		return []
	var events: Array = []
	var teleported := false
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
				teleported = true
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
	_after_step(data, s, dx, teleported, events)
	if s.dead:
		return events
	end_of_action(data, s, events)
	return events

## Leiter: eine Zelle hoch/runter, wenn Start- oder Zielzelle Leiter ist.
static func apply_climb(data: PuzzleLevelData, s: PuzzleState, dy: int) -> Array:
	if not data.has_fold:
		return _climb(data, s, dy)
	var before := _fold_snapshot(data, s)
	var events := _climb(data, s, dy)
	_fold_events(data, s, before, events)
	return events

static func _climb(data: PuzzleLevelData, s: PuzzleState, dy: int) -> Array:
	if s.dead or s.won:
		return []
	var events: Array = []
	var from := s.player
	var t := from + Vector2i(0, dy)
	if not data.in_bounds(t):
		return []
	if not (is_ladder(data, s, from) or is_ladder(data, s, t)):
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
	_after_step(data, s, 0, false, events)
	if s.dead:
		return events
	end_of_action(data, s, events)
	return events

# ---------------------------------------------------------------- Werfen

## {} = ungültig, sonst {"kind": "fill"|"rest"|"jam"|"lost", "cell",
## "target", "entry", "dissolve", "flings"} und bei einem Pinselpunkt "stroke",
## "stroke_wet". Das ist zugleich die Wurfvorschau:
##   cell    wo die Tinte am Ende liegt (auch nach Froschsprüngen)
##   flings  Froschsprünge des Echos, je ein "frog"-Ereignis (from, to, path)
##   stroke  nur bei kind "rest" auf einem Pinselpunkt: die Strichzellen, die
##           das Echo ziehen würde (auch [] = kein Platz)
##   stroke_wet  true, wenn der Strich erst beim Trocknen kommt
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
		return {"kind": "jam", "cell": t, "target": t, "flings": []}
	if is_solid(data, s, t) or obj_at(s, t) != "":
		return {}
	if is_exit_char(ch):
		return {}
	if _plate_group(ch) >= 0:
		return {}
	if data.has_placement_points and ch != "o" and ch != "~" and not is_brush(ch):
		return {}  # ein Pinselpunkt ist immer ein Wurfziel, wie ein Ring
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
		return {"kind": "fill", "cell": entry, "target": t, "entry": entry, "flings": []}
	var okind := "w" if data.wet_on else "s"
	var timer := data.wet_actions + 1 if data.wet_on else 0
	var probe := s.clone()
	var probe_events: Array = []
	var res := drop_object(data, probe, entry, okind, timer, true, probe_events)
	var flings: Array = []
	for e: Dictionary in probe_events:
		if e["t"] == "frog":
			flings.append(e)
	if res["status"] == "fill":
		return {"kind": "fill", "cell": res["cell"], "target": t, "entry": entry,
			"flings": flings}
	if res["status"] == "gone":
		return {"kind": "lost", "cell": res.get("cell", entry), "target": t,
			"entry": entry, "flings": flings}
	if res["status"] != "rest":
		return {}  # Ausgang berührt oder Landung auf dem Player
	var rest: Vector2i = res["cell"]
	var out := {"kind": "rest", "cell": rest, "target": t, "entry": entry, "flings": flings}
	if is_brush(data.at(rest)):
		out["stroke"] = stroke_cells(data, probe, rest)
		out["stroke_wet"] = data.wet_on
	return out

static func apply_throw(data: PuzzleLevelData, s: PuzzleState, t: Vector2i) -> Array:
	if not data.has_fold:
		return _throw(data, s, t)
	var before := _fold_snapshot(data, s)
	var events := _throw(data, s, t)
	_fold_events(data, s, before, events)
	return events

static func _throw(data: PuzzleLevelData, s: PuzzleState, t: Vector2i) -> Array:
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
			events.append_array(outcome["flings"])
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
			events.append_array(outcome["flings"])
			if lcell != entry:
				events.append({"t": "echo_fall", "from": entry, "to": lcell})
			events.append({"t": "echo_lost", "at": lcell, "why": cause_at(data, s, lcell)})
	_strokes_update(data, s, events)  # trockenes Echo auf einem Pinselpunkt: Strich sofort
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
	if not data.has_fold:
		return _suck(data, s, t)
	var before := _fold_snapshot(data, s)
	var events := _suck(data, s, t)
	_fold_events(data, s, before, events)
	return events

static func _suck(data: PuzzleLevelData, s: PuzzleState, t: Vector2i) -> Array:
	if not can_suck(data, s, t):
		return []
	var events: Array = []
	_remove_obj(s, t)
	s.spent -= 1
	events.append({"t": "suck", "from": t, "to": s.player})
	_strokes_update(data, s, events)  # Pinsel-Echo zurückgeholt: der Strich ist sofort weg
	end_of_action(data, s, events)
	return events

# ---------------------------------------------------------------- Pathfinding

## Inky hat mit diesem Zug die Zelle `target` betreten und ist von dort in
## derselben Aktion weitergetragen worden (Schiffsfahrt, Froschsprung, Koi).
## Für die Wegsuche gilt das als Ankunft: Wer die Zelle über dem Schiff, dem
## Frosch oder dem Koi antippt, will genau dorthin, auch wenn er dort nicht
## stehen bleibt.
static func _carried_from(events: Array, target: Vector2i) -> bool:
	var stepped := false
	for e: Dictionary in events:
		var t: String = e["t"]
		if (t == "step" or t == "step_up" or t == "climb") and e["to"] == target:
			stepped = true
		elif stepped and (t == "ship_step" or (t == "frog" and e["who"] == "player")
				or (t == "koi_move" and e["carried"] == "player")):
			return true
	return false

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
			if nx.player == target or _carried_from(ev, target):
				return npath
			if nx.won:
				continue
			var k := nx.key()
			if not seen.has(k):
				seen[k] = true
				queue.append([nx, npath])
	return []
