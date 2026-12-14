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
##   tick+1 -> Trocknen (wet-1) -> Ink Eater -> Koi (zuerst landet, was über ihm
##   fällt, dann schwimmt er) -> Förderband -> Magnet -> Presse -> Bambus
##   (wacher wächst) -> Schwerkraft-Fixpunkt -> Schere (Lichtfalle) ->
##   Lampe (Sofort-Trocknung) -> Sticky-Note-Buchführung -> Bambus wacht auf ->
##   Sieg-Check.
## Pinselstriche werden nach jedem Schritt nachgezogen (_strokes_update): Ein
## Strich ohne trockenes Pinsel-Echo verschwindet, ein trockenes Echo auf
## einem Pinselpunkt ohne Strich zieht ihn. Faltboden wird wie Türen bei jeder
## Abfrage aus dem Plattenstand bestimmt (fold_solid). Froschsprünge und
## Schiffsfahrten laufen innerhalb der auslösenden Aktion.
##
## Objektarten: "s" Statue (trocken), "w" nasses Echo, "b" Schiebeblock,
## "o" Boulder, "A" altes Echo (Lauf T5: eine Statue mit der Marke "A" in
## `used`, siehe is_old_echo). Nasse Echos sind fest wie Statuen, mit zwei Ausnahmen:
## der Player kann nicht auf sie steigen, und seitliches Dagegenlaufen
## schiebt sie. Mechanik-Definitionen: game/levels/LEGEND.md.

const UP := Vector2i(0, -1)
const DOWN := Vector2i(0, 1)
## Höchste Strichlänge eines Pinselpunkts und Abbruch einer Froschkette.
const STROKE_MAX := 6
const FROG_JUMPS := 8
## Lauf T5, 1.1: das alte Echo 'A' (Zellzeichen, Objektart und Marke in `used`).
const OLD := "A"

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
	for cell in data.start_old:
		s.statues[cell] = true
		s.used[PuzzleState.used_key(cell, OLD)] = true
	if data.has_w4:
		s.rn = true
		s.rain_inky = data.rain if data.rain > 0 else -1
		s.cloud_x = data.cloud.x if data.cloud.x >= 0 else -99
		for cell in data.start_dark:
			s.dark[cell] = true
		s.dark_t = 0 if data.dark_k > 0 else -1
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
		return OLD if s.used.has(PuzzleState.used_key(cell, OLD)) else "s"
	if s.wet.has(cell):
		return "w"
	if s.blocks.has(cell):
		return "b"
	if s.boulders.has(cell):
		return "o"
	return ""

static func _remove_obj(s: PuzzleState, cell: Vector2i) -> void:
	if s.statues.has(cell):
		s.statues.erase(cell)
		s.used.erase(PuzzleState.used_key(cell, OLD))  # ein altes Echo nimmt seine Marke mit
	s.wet.erase(cell)
	s.blocks.erase(cell)
	s.boulders.erase(cell)
	s.smashers.erase(cell)

static func _place_obj(s: PuzzleState, cell: Vector2i, kind: String, wet_timer: int = 0) -> void:
	match kind:
		"s": s.statues[cell] = true
		OLD:
			s.statues[cell] = true
			s.used[PuzzleState.used_key(cell, OLD)] = true
		"w": s.wet[cell] = wet_timer
		"b": s.blocks[cell] = true
		"o": s.boulders[cell] = true

## Tinte als Objektart: trocken "s", nass "w", alt "A".
static func _is_ink(kind: String) -> bool:
	return kind == "s" or kind == "w" or kind == OLD

## Trockene Tinte: "s" oder alt "A".
static func _is_dry(kind: String) -> bool:
	return kind == "s" or kind == OLD

## Lauf T5, 1.1: Steht in der Zelle ein altes Echo? Für die Darstellung (eigenes
## Bild, Kopfschütteln beim Tipp) und für die Eingabe.
static func is_old_echo(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	return s.statues.has(cell) and s.used.has(PuzzleState.used_key(cell, OLD))

## Lauf T5, 1.1: Ein Tipp auf ein altes Echo. Kein Zug, der Zustand bleibt
## unverändert (kein Takt, kein Undo-Schritt): Rückgabe [{"t": "reject", "at":
## Zelle}] für das Kopfschütteln mit Ton `reject`, sonst [] (dort ist kein altes
## Echo).
static func old_echo_reject(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> Array:
	if s.dead or s.won or not is_old_echo(data, s, cell):
		return []
	return [{"t": "reject", "at": cell}]

## Lauf R1, B5: die Last einer Waagschale als [[Zelle, Art], ...] von unten nach
## oben, Art "player" ist Inky. `home` ist ihre Ruhelage. Die Schale hängt dort,
## eine Zelle tiefer oder eine höher; was auf ihr steht, steht also auf Höhe home
## (gesenkt), home-1 (Ruhe) oder home-2 (gehoben). Die Last beginnt beim untersten
## Ding in diesen drei Zellen und reicht bis zur ersten Lücke. Was sich selbst
## hält, steht nicht auf der Schale, wiegt nicht und beendet die Last: Inky an
## einer Leiter, Tinte am Kaffeefleck, Pinselpunkt oder Haken.
static func scale_load(data: PuzzleLevelData, s: PuzzleState, home: Vector2i) -> Array:
	for up in 3:
		var out: Array = []
		var cur := home - Vector2i(0, up)
		while true:
			var kind := "player"
			if cur == s.player:
				if is_ladder(data, s, cur):
					return out
			else:
				kind = obj_at(s, cur)
				if kind == "":
					break
				if _is_ink(kind) and (_is_sticky(data.at(cur)) or data.at(cur) == "J"):
					return out
			out.append([cur, kind])
			cur += UP
		if not out.is_empty():
			return out
	return []

## Aktuelle Waagschalen-Zellen (abgeleitet): Die schwerere Seite hängt eine
## Zelle tiefer als in Ruhe, die leichtere eine höher; bei Gleichstand hängen
## beide in Ruhe. Gewicht = Zahl der Dinge in der Last (scale_load), jedes wiegt
## gleich viel. Während etwas fällt, stehen die Schalen still (s.pans). Ist über
## der Last einer steigenden Schale nicht genug Platz, klemmt die Waage: Beide
## Schalen fahren nur so weit, wie die Last hinauf kann. Liegt oder steht etwas
## in der Zelle unter einer Schale in Ruhe, sinkt sie nicht; hält sich in der Zelle
## über ihr etwas selbst fest, steigt sie nicht. Niemand wird zerdrückt.
## Rückgabe [links, rechts] oder [] ohne Waage.
static func scale_pans(data: PuzzleLevelData, s: PuzzleState) -> Array[Vector2i]:
	if data.scale_l.x < 0:
		return []
	if not s.pans.is_empty():
		return s.pans
	var ly := data.scale_l.y
	var ry := data.scale_r.y
	var left := scale_load(data, s, data.scale_l)
	var right := scale_load(data, s, data.scale_r)
	var tilt := signi(left.size() - right.size())
	if tilt != 0:
		var blocked: Array[Vector2i] = [(data.scale_l if tilt > 0 else data.scale_r) + DOWN]
		if (right if tilt > 0 else left).is_empty():
			blocked.append((data.scale_r if tilt > 0 else data.scale_l) + UP)
		for c in blocked:
			if c == s.player or obj_at(s, c) != "":
				tilt = 0
	if not left.is_empty() and ly + tilt <= (left[0][0] as Vector2i).y:
		tilt = maxi(tilt, _scale_stop(data, s, left, ly + tilt) - ly)
	if not right.is_empty() and ry - tilt <= (right[0][0] as Vector2i).y:
		tilt = mini(tilt, ry - _scale_stop(data, s, right, ry - tilt))
	return [data.scale_l + Vector2i(0, tilt), data.scale_r - Vector2i(0, tilt)]

## Reihe, bis zu der eine Schale unter ihrer Last steigt: `goal` oder tiefer, wenn
## über der Last nicht genug frei ist.
static func _scale_stop(data: PuzzleLevelData, s: PuzzleState, cargo: Array, goal: int) -> int:
	var top: Vector2i = cargo[-1][0]
	var row := (cargo[0][0] as Vector2i).y + 1
	s.pans = [Vector2i(-9, -9), Vector2i(-9, -9)]   # die Frage nach freien Zellen fragt nicht nach der Waage
	while row > goal and _cargo_free(data, s, top + UP):
		row -= 1
		top += UP
	s.pans = []
	return row

## Gehört, was in dieser Zelle ist, zur Last einer Waagschale?
static func _on_scale(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	if data.scale_l.x < 0:
		return false
	for home: Vector2i in [data.scale_l, data.scale_r]:
		if home.x == cell.x:
			for p: Array in scale_load(data, s, home):
				if p[0] == cell:
					return true
	return false

## Lauf R1, B5: Die Last fährt mit ihrer Schale, als Ganzes und Zelle für Zelle:
## hinauf, wenn sie nicht mehr über der Schale liegt, hinab,
## wenn zwischen ihr und der Schale Luft ist. Die neuen Zellen gelten als betreten
## wie beim Tragen auf dem Koi (_carry). true, wenn etwas gefahren ist.
## Ereignis "scale_ride": "cargo" wie _cargo_list.
static func _scale_ride(data: PuzzleLevelData, s: PuzzleState, events: Array) -> bool:
	if data.scale_l.x < 0:
		return false
	var rode := false
	for i in 2:
		var cargo := scale_load(data, s, data.scale_l if i == 0 else data.scale_r)
		if cargo.is_empty():
			continue
		var pan := scale_pans(data, s)[i]
		var low: Vector2i = cargo[0][0]
		var dy := 0
		if low.y >= pan.y:
			dy = -1   # frei ist es dort: sonst klemmte die Waage (_scale_stop)
		elif low.y + 1 < pan.y and _cargo_free(data, s, low + DOWN):
			dy = 1
		else:
			continue
		events.append({"t": "scale_ride", "cargo": _cargo_list(cargo, 0, dy)})
		_carry(data, s, cargo, 0, events, dy)
		rode = true
		if s.dead:
			events.pop_back()  # "death" hängt wie bei jedem Sturz der Aufrufer an
			break
	return rode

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

## Lauf T4 B: Ist der Frosch in dieser Zelle abgetaucht (Header `frog_uses`)?
## Dann ist die Zelle Wasser '~'. Für die Darstellung: Frosch nicht mehr zeichnen.
static func frog_gone(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	return data.frog_uses > 0 and s.used.has(PuzzleState.used_key(cell, "fg"))

## Das Zeichen der Zelle JETZT: wie data.at, nur ist ein abgetauchter Frosch
## Wasser '~' (Lauf T4 B). Ohne `frog_uses` immer data.at.
static func cell_at(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> String:
	var ch := data.at(cell)
	if data.frog_uses > 0 and (ch == "(" or ch == ")") \
			and s.used.has(PuzzleState.used_key(cell, "fg")):
		return "~"
	return ch

## Wie oft der Frosch in `frog` schon geworfen hat (nur mit `frog_uses`; im
## Zustand als Marke "x,y|f<k>" in `used`, nach dem letzten Wurf "x,y|fg").
static func frog_thrown(data: PuzzleLevelData, s: PuzzleState, frog: Vector2i) -> int:
	if data.frog_uses <= 0:
		return 0
	if s.used.has(PuzzleState.used_key(frog, "fg")):
		return data.frog_uses
	for k in range(data.frog_uses - 1, 0, -1):
		if s.used.has(PuzzleState.used_key(frog, "f%d" % k)):
			return k
	return 0

## Verbleibende Würfe des Froschs in `frog` (für die kleine Zahl über ihm):
## -1 ohne `frog_uses` (unbegrenzt, keine Zahl), 0 nach dem Abtauchen.
static func frog_left(data: PuzzleLevelData, s: PuzzleState, frog: Vector2i) -> int:
	if data.frog_uses <= 0:
		return -1
	return data.frog_uses - frog_thrown(data, s, frog)

## Lauf T4 B: Ein Wurf hat stattgefunden (der Flieger hat die Zelle über dem
## Frosch verlassen; ein Hüpfer zählt nicht). Mit `frog_uses` zählt der Frosch
## ihn; war es sein letzter, taucht er sofort ab: Seine Zelle ist ab jetzt
## Wasser. Ereignis "frog_dive" an der Froschzelle. Rückgabe: true, wenn er
## abgetaucht ist.
static func _frog_count(data: PuzzleLevelData, s: PuzzleState, frog: Vector2i,
		events: Array) -> bool:
	if data.frog_uses <= 0:
		return false
	var k := frog_thrown(data, s, frog)
	if k > 0:
		s.used.erase(PuzzleState.used_key(frog, "f%d" % k))
	k += 1
	if k >= data.frog_uses:
		s.used[PuzzleState.used_key(frog, "fg")] = true
		events.append({"t": "frog_dive", "at": frog})
		return true
	s.used[PuzzleState.used_key(frog, "f%d" % k)] = true
	return false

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
## 'n' oben. Vector2i.ZERO, wenn dort kein Pinselpunkt ist.
static func stroke_dir(data: PuzzleLevelData, owner: Vector2i) -> Vector2i:
	match data.at(owner):
		"e": return Vector2i(1, 0)
		"w": return Vector2i(-1, 0)
		"n": return Vector2i(0, -1)
	return Vector2i.ZERO

## 0 = kein Strich, 1 = waagerechter Strich (fest wie Wand), 2 = senkrechter
## Strich (Leiterzelle wie 'H', nicht fest).
static func stroke_at(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> int:
	for owner: Vector2i in s.strokes:
		if (s.strokes[owner] as Array).has(cell):
			return 2 if data.at(owner) == "n" else 1
	return 0

## Fest im Sinne von: blockiert Bewegung, Sichtlinie und trägt Gewicht.
## Lauf T3, B1: Brennt die Zelle gerade? Glut ist eine Startzelle 'g' oder ein
## Wandstück, in das sie sich gefressen hat ("gi"), solange sie weder
## ausgebrannt ("gb", Luft) noch gelöscht ("gc", verkohlt und fest) ist.
static func ember_at(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	if s.used.has(PuzzleState.used_key(cell, "gb")) \
			or s.used.has(PuzzleState.used_key(cell, "gc")):
		return false
	return s.used.has(PuzzleState.used_key(cell, "gi")) or data.at(cell) == "g"

## Für die Anzeige: verkohlt (gelöscht, fest) und ausgebrannt (Luft).
static func charred_at(s: PuzzleState, cell: Vector2i) -> bool:
	return s.used.has(PuzzleState.used_key(cell, "gc"))

static func burnt_at(s: PuzzleState, cell: Vector2i) -> bool:
	return s.used.has(PuzzleState.used_key(cell, "gb"))

static func cracked_open(s: PuzzleState, cell: Vector2i) -> bool:
	return s.used.has(PuzzleState.used_key(cell, "cr"))

## Für die Anzeige: Frisst die Glut am Ende der nächsten Aktion weiter?
static func ember_eats_next(s: PuzzleState) -> bool:
	return s.tick % 2 == 1

## Fester Grund im Sinn der Glut: Wand, Glut, Verkohltes, rissige Wand,
## gefülltes Wasser, gefüllter Sand. Dinge (Echo, Block, Brocken), Türen und
## Inky zählen nicht.
static func _ember_ground(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	var ch := cell_at(data, s, cell)
	if ch == "#" or ch == "g":
		return not s.used.has(PuzzleState.used_key(cell, "gb"))
	if ch == "h":
		return true
	if ch == "%":
		return not s.used.has(PuzzleState.used_key(cell, "cr"))
	if ch == "~" or ch == "a":
		return s.filled.has(cell)
	return false

## Kann sich die Glut in diese Zelle fressen? Nur in eine Bodenzelle aus Wand:
## fest, und die Zelle darüber ist kein fester Grund. Sand, Wasser,
## Verkohltes, Ausgebranntes und rissige Wand brennen nicht.
static func _burnable(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	if not data.in_bounds(cell) or data.at(cell) != "#":
		return false
	if s.used.has(PuzzleState.used_key(cell, "gb")) \
			or s.used.has(PuzzleState.used_key(cell, "gc")) \
			or s.used.has(PuzzleState.used_key(cell, "gi")):
		return false
	var above := cell + UP
	return data.in_bounds(above) and not _ember_ground(data, s, above)

## Alle Zellen, die gerade brennen, zeilenweise.
static func burning_cells(data: PuzzleLevelData, s: PuzzleState) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in data.embers:
		if ember_at(data, s, c):
			out.append(c)
	for key: String in s.used:
		if key.ends_with("|gi"):
			var xy := key.substr(0, key.length() - 3).split(",")
			var c := Vector2i(int(xy[0]), int(xy[1]))
			if ember_at(data, s, c):
				out.append(c)
	out.sort_custom(_cell_less)
	return out

## Ein Echo (nass oder trocken), das direkt auf einer Glut liegt, löscht sie
## und ist verloren (die Tinte bleibt verbraucht, Ereignis "quench"). Die
## Zelle bleibt fest und verkohlt. Danach fällt, was auf dem Echo stand. Steht
## am Ende Inky auf einer Glut, stirbt er (cause "ember"; das Ereignis "death"
## hängt end_of_action an).
static func _ember_quench(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	var guard := 0
	while guard < 50:
		guard += 1
		var hit := false
		var inks: Array = s.statues.keys() + s.wet.keys()
		inks.sort_custom(_cell_less)
		for cell: Vector2i in inks:
			var below := cell + DOWN
			if ember_at(data, s, below):
				_remove_obj(s, cell)
				s.used[PuzzleState.used_key(below, "gc")] = true
				events.append({"t": "quench", "at": below, "echo": cell})
				hit = true
		if not hit:
			break
		settle(data, s, events)
		if s.dead or s.won:
			return
	if ember_at(data, s, s.player + DOWN) and not at_exit(data, s.player):
		s.dead = true
		s.cause = "ember"

## Die Glut, am Ende der Aktion nach Schwerkraft und Sieg.
## 1. Löschen und Tod (_ember_quench).
## 2. Bei geradem Takt (alle zwei Aktionen) frisst jede Glut sich in die
##    Bodenzellen links und rechts (_burnable) und ist selbst danach für immer
##    Luft. Alle zugleich. Ereignis "ember": "burnt" (ausgebrannt), "fresh"
##    (neu entzündet, je [Zelle, Herkunft]).
## 3. Schwerkraft, dann wieder Löschen und Tod: Ein Echo auf einer Zelle, die
##    gerade Feuer fängt, löscht sie sofort; Inky dort stirbt.
static func _ember_step(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	_ember_quench(data, s, events)
	if s.dead or s.won or s.tick % 2 == 1:
		return
	var burning := burning_cells(data, s)
	if burning.is_empty():
		return
	var fresh: Array = []
	var pairs: Array = []
	for c in burning:
		for n: Vector2i in [c + Vector2i.LEFT, c + Vector2i.RIGHT]:
			if _burnable(data, s, n):
				fresh.append(n)
				pairs.append([n, c])
	for c in burning:
		s.used[PuzzleState.used_key(c, "gb")] = true
	for n: Vector2i in fresh:
		s.used[PuzzleState.used_key(n, "gi")] = true
	events.append({"t": "ember", "burnt": burning, "fresh": pairs})
	settle(data, s, events)
	if s.dead or s.won:
		return
	_ember_quench(data, s, events)

static func is_solid(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	var ch := cell_at(data, s, cell)  # Lauf T4 B: ein abgetauchter Frosch ist Wasser
	if ch == "#":
		# Lauf T3: Boden, den die Glut gefressen hat, ist für immer Luft.
		return not (data.has_ember and s.used.has(PuzzleState.used_key(cell, "gb")))
	if ch == "h":
		return true
	if ch == "g":
		return not s.used.has(PuzzleState.used_key(cell, "gb"))  # Glut und Verkohltes sind fest
	if ch == "%" and not s.used.has(PuzzleState.used_key(cell, "cr")):
		return true  # rissige Wand, bis sie bricht; danach Luft (ein Brocken darin ist fest)
	if not s.dark.is_empty() and s.dark.has(cell):
		return true  # Dunkelheit: nicht betretbar
	if ch == "u" and not s.used.has(PuzzleState.used_key(cell, "ug")):
		return true  # Weichpapier: fest, bis es reißt. Gerissen ist die Zelle Luft,
		# und was darin liegt, ist fest wie überall (Lauf T2).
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
	if ch == "z":  # die Schere 'L' ist nie fest (Lauf B, 0.1)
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
	var ch := cell_at(data, s, cell)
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
	match cell_at(data, s, cell):
		"~": return "puddle"
		"x": return "eraser"
		"^": return "spikes"
		"f": return "zone"
		"z": return "press"
		"L": return "light"
	if not s.dark.is_empty() and s.dark.has(cell):
		return "dark"
	return "abyss"

## Tod im laufenden Zug: Zustand markieren und das Ereignis anhängen.
## Inky ist selbst in eine dunkle Zelle gegangen: Tod mit Ereignis, oder der
## Abschluss von `end: dark`.
static func _dark_enter(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	_dark_touch(data, s, events)
	if s.dead:
		events.append({"t": "death", "at": s.player, "cause": "dark"})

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
		var step_x := e2 >= dy
		var step_y := e2 <= dx
		# Lauf D, 1.1: Ein Diagonalschritt geht nicht zwischen zwei festen
		# Eckzellen hindurch (ist nur eine fest, bleibt er frei).
		if step_x and step_y and is_solid(data, s, Vector2i(cur.x + sx, cur.y)) \
				and is_solid(data, s, Vector2i(cur.x, cur.y + sy)):
			return false
		if step_x:
			err += dy
			cur.x += sx
		if step_y:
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
	return data.in_bounds(cell) and cell_at(data, s, cell) == "~" and not is_solid(data, s, cell)

## Bahn eines Froschwurfs ab `pos` (Zelle über dem Frosch) in Richtung fd:
## die zwei Zellen eine Reihe höher, dann die Zielzelle drei weiter. Lauf D,
## 1.2: Der Frosch wirft immer. Rückgabe: die freien Bahnzellen bis vor die
## erste belegte (außerhalb des Raums, fest, Objekt oder Inky), also 0 bis 3
## Zellen; die letzte ist das Ende des Flugs. [] heißt: er hüpft nur.
static func frog_path(data: PuzzleLevelData, s: PuzzleState, pos: Vector2i, fd: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var cells: Array[Vector2i] = [pos + Vector2i(fd, -1), pos + Vector2i(2 * fd, -1),
			pos + Vector2i(3 * fd, 0)]
	for i in cells.size():
		var cell := cells[i]
		if not data.in_bounds(cell) or is_solid(data, s, cell) or cell == s.player:
			break
		# Lauf F, 1.2: Die zwei schrägen Schritte (erster und letzter) gehen wie
		# die Sichtlinie nicht zwischen zwei festen Eckzellen hindurch.
		if i == 0 and is_solid(data, s, pos + Vector2i(fd, 0)) and is_solid(data, s, pos + Vector2i(0, -1)):
			break
		if i == 2 and is_solid(data, s, pos + Vector2i(3 * fd, -1)) and is_solid(data, s, pos + Vector2i(2 * fd, 0)):
			break
		out.append(cell)
	return out

## Die Zelle, an der ein verkürzter Flug anstößt (die Bahnzelle nach dem
## Ende), oder (-1, -1), wenn er die Zielzelle erreicht.
static func frog_hit(pos: Vector2i, fd: int, flown: int) -> Vector2i:
	match flown:
		0: return pos + Vector2i(fd, -1)
		1: return pos + Vector2i(2 * fd, -1)
		2: return pos + Vector2i(3 * fd, 0)
	return Vector2i(-1, -1)

## Hindernis für einen Pinselstrich: Raumrand, feste Zelle (Wand, geschlossene
## Tür, fester Faltboden, Bambus, Schiff, Koi), jedes Objekt, Inky, ein
## Tintenfresser, ein anderer Pinselpunkt, eine Leiter 'H', 'x' '^' 'z' 'L' 'E'
## 'X' '*' und jede Zelle eines schon gezogenen Strichs.
static func stroke_blocked(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	if not data.in_bounds(cell) or is_solid(data, s, cell) or cell == s.player:
		return true
	var ch := data.at(cell)
	if is_brush(ch) or ch == "x" or ch == "^" or ch == "z" or ch == "L" \
			or ch == "H" or ch == "E" or ch == "X" or ch == "*":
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
		# Lauf T5: ein altes Echo auf einem Pinselpunkt zieht keinen Strich
		if is_brush(data.at(cell)) and not s.strokes.has(cell) 				and not s.used.has(PuzzleState.used_key(cell, OLD)):
			var drawn := stroke_cells(data, s, cell)
			s.strokes[cell] = drawn
			events.append({"t": "stroke", "owner": cell, "cells": drawn,
				"dir": stroke_dir(data, cell), "ladder": data.at(cell) == "n"})
	return gone

## Lauf T5 (1.2, 4.1): die Striche, die JETZT liegen, für das Bild aus den
## Strichen und den letzten Raum. Je Strich ein Dictionary:
##   "start": erste Strichzelle (Nachbar des Pinselpunkts in Strichrichtung)
##   "dir":   Richtung, Vector2i (1,0) rechts, (-1,0) links, (0,-1) oben
##   "len":   Länge in Zellen (1 bis STROKE_MAX)
##   "kind":  "waagerecht" (e, w) oder "leiter" (n)
##   "owner": der Pinselpunkt, auf dem das Pinsel-Echo steht
## Ein Strich der Länge 0 (kein Platz) ist kein Strich und fehlt. Sortiert nach
## der Startzelle (Zeile, dann Spalte). Gespiegelt in solver.strokes_of.
static func strokes(data: PuzzleLevelData, s: PuzzleState) -> Array:
	var out: Array = []
	for owner: Vector2i in s.strokes:
		var cells: Array = s.strokes[owner]
		if cells.is_empty():
			continue
		out.append({"start": cells[0], "dir": stroke_dir(data, owner), "len": cells.size(),
			"kind": "leiter" if data.at(owner) == "n" else "waagerecht", "owner": owner})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _cell_less(a["start"], b["start"]))
	return out

## Bambus: Kann der Spross jetzt wachsen? Er muss wach sein (Lauf B, 0.6), die
## Zelle über seiner Spitze ganz leer (im Raum, nicht fest, kein Objekt, nicht
## Inky, kein Strich, kein 'E', 'X', '*', keine Schere 'L'), und die
## Höchstgrenze darf nicht erreicht sein.
static func bamboo_can_grow(data: PuzzleLevelData, s: PuzzleState, sprout: Vector2i) -> bool:
	if not s.awake.has(sprout):
		return false
	var height: int = s.bamboo.get(sprout, 0)
	if height >= data.bamboo_max:
		return false
	var above := sprout + Vector2i(0, -height - 1)
	if not data.in_bounds(above) or is_solid(data, s, above) or above == s.player:
		return false
	var ach := data.at(above)
	return stroke_at(data, s, above) == 0 and ach != "E" and ach != "X" and ach != "*" \
		and ach != "L"

## Für die Darstellung: Wächst der Bambus bei der NÄCHSTEN Aktion, wenn sich
## sonst nichts ändert? (Der nächste Takt ist ungerade und der Platz frei.)
static func bamboo_grows_next(data: PuzzleLevelData, s: PuzzleState, sprout: Vector2i) -> bool:
	return s.tick % 2 == 0 and bamboo_can_grow(data, s, sprout)

## Für die Darstellung: Schere 'L' und Siegel 'z' schlagen bei der NÄCHSTEN
## Aktion zu (der nächste Takt ist ungerade). Die Schere schnappt an deren Ende
## und ist danach wieder offen; sie ist nie fest.
static func takt_strikes_next(s: PuzzleState) -> bool:
	return s.tick % 2 == 0

# ---------------------------------------------------------------- Fallenlassen

## Lauf B, 0.8: Was auf einer Platte landet (trockenes Echo, Block, Brocken;
## Inky ohnehin), hält den Faltboden SEINER Gruppe direkt darunter. Nasses
## drückt keine Platte und fällt hindurch; mit `fold: inverse` öffnet das
## Gewicht den Boden, hier wird also nichts gehalten. (Steht schon etwas in der
## Faltbodenzelle, ist sie ohnehin belegt: der Aufrufer prüft das.)
static func own_plate_holds(data: PuzzleLevelData, pos: Vector2i, below: Vector2i,
		kind: String) -> bool:
	if kind == "w" or data.fold_inverse:
		return false
	var pg := _plate_group(data.at(pos))
	return pg >= 0 and pg == _fold_group(data.at(below))

## Lässt ein Objekt ab `cell` fallen. Rückgabe {"status": "rest"|"fill"|
## "gone"|"invalid", "cell": Vector2i}. "invalid" nur bei throw_probe.
## Das Objekt ist währenddessen NICHT in den Mengen enthalten.
## Faltfrosch: Landet ein Echo (auch nass) oder ein Block in der Zelle direkt
## über einem Frosch, wirft er es (Lauf D, 1.2: immer) die Bahn entlang bis
## vor das erste Hindernis (frog_path); dort fällt es normal weiter (Ketten
## bis FROG_JUMPS). Ist schon die erste Bahnzelle belegt, hüpft es nur und
## bleibt liegen. Jeder Wurf steht als Ereignis "frog" in `events` ("path":
## die durchflogenen Zellen, "hit": wo er anstößt, sonst (-1, -1)).
## Zerschlägt ein fallender Brocken eine rissige Wand, steht "crack" in `events`:
## "at" (die Wand), "from" (Zelle darüber), "fall": true, "to" (Zelle, in der der
## Sturz endet) und "gone" (true: dort ist er weg, sonst liegt er dort).
static func drop_object(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i,
		kind: String, wet_timer: int = 0, throw_probe: bool = false,
		events: Array = [], fell: int = 0) -> Dictionary:
	# Die Waagschalen stehen still, solange es fällt: Erst wenn es liegt, gilt
	# sein Gewicht (Lauf R1, B5).
	var first := events.size()
	var out: Dictionary
	if data.scale_l.x < 0 or not s.pans.is_empty():
		out = _drop(data, s, cell, kind, wet_timer, throw_probe, events, fell)
	else:
		s.pans = scale_pans(data, s)
		out = _drop(data, s, cell, kind, wet_timer, throw_probe, events, fell)
		s.pans = []
	if kind == "o" and data.has_crack:
		# Lauf T7, B4.1: Wo endet der Sturz, der die rissige Wand zerschlug?
		for i in range(first, events.size()):
			if events[i]["t"] == "crack":
				events[i]["to"] = out["cell"]
				events[i]["gone"] = out["status"] == "gone"
	return out

static func _drop(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i,
		kind: String, wet_timer: int, throw_probe: bool,
		events: Array, fell: int) -> Dictionary:
	var ink := _is_ink(kind)
	var pos := cell
	var guard := 0
	var jumps := 0
	while guard < 200:
		guard += 1
		var ch := cell_at(data, s, pos)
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
		if ch == "f" and _is_dry(kind):
			return {"status": "gone", "cell": pos}
		if ink and _is_sticky(ch):
			break  # Kaffeefleck/Pinselpunkt: Tinte bleibt kleben
		if ink and ch == "J":
			break  # Haken (Lauf T2, 2.1): das Echo bleibt hängen
		if not ink and not s.dark.is_empty() and s.dark.has(pos):
			return {"status": "gone", "cell": pos}  # Block/Brocken im Dunkel ist weg (2.4)
		var below := pos + DOWN
		if not data.in_bounds(below):
			return {"status": "gone", "cell": pos}
		if below == s.player:
			if throw_probe:
				return {"status": "invalid"}
			break
		if not ink and not s.dark.is_empty() and s.dark.has(below):
			return {"status": "gone", "cell": below}  # fällt ins Dunkel
		if kind == "o" and fell > 0 and data.has_crack and not s.smashed \
				and data.at(below) == "%" \
				and not s.used.has(PuzzleState.used_key(below, "cr")):
			# Lauf T3, B1 / T7, B4.1: Ein fallender Brocken zerschlägt die
			# rissige Wand und fällt durch die Lücke weiter, bis er landet.
			# Je Stoß und je Sturz eine: Eine zweite trägt ihn. "to" (wo der
			# Sturz endet) und "gone" (dort ist er weg) trägt drop_object nach.
			s.used[PuzzleState.used_key(below, "cr")] = true
			s.smashed = true
			events.append({"t": "crack", "at": below, "from": pos, "fall": true})
			pos = below
			fell += 1
			continue
		if is_solid(data, s, below) \
				or (data.has_fold and own_plate_holds(data, pos, below, kind)):
			var fd := frog_dir(cell_at(data, s, below)) if data.has_frog and kind != "o" else 0
			if fd == 0 or jumps >= FROG_JUMPS:
				break
			# Froschwurf: die Bahn entlang bis vor das erste Hindernis
			jumps += 1
			var flight := frog_path(data, s, pos, fd)
			var end: Vector2i = pos if flight.is_empty() else flight[flight.size() - 1]
			var fev := {"t": "frog", "who": "obj", "kind": kind, "from": pos,
				"to": end, "path": flight, "hit": frog_hit(pos, fd, flight.size()),
				"frog": below, "n": jumps}
			events.append(fev)
			if flight.is_empty():
				fev["left"] = frog_left(data, s, below)
				break  # nur ein Hüpfer: es bleibt auf dem Frosch liegen
			_frog_count(data, s, below, events)  # Lauf T4 B: frog_uses
			fev["left"] = frog_left(data, s, below)
			for k in flight.size() - 1:
				var ach := data.at(flight[k])
				if throw_probe and is_exit_char(ach):
					return {"status": "invalid"}
				if ach == "^" or ach == "x" or (ach == "f" and _is_dry(kind)):
					return {"status": "gone", "cell": flight[k]}
			pos = end
			continue
		pos = below
		fell += 1
	s.fell = fell
	_place_obj(s, pos, kind, wet_timer)
	if kind == "o" and s.smashed:
		s.smashers[pos] = true
	return {"status": "rest", "cell": pos}

# ---------------------------------------------------------------- Pipeline

## `tops`: was zu Beginn der Aktion auf den schlafenden Bambussen stand
## (_bamboo_tops; {} in Räumen ohne Bambus).
## Welt 4 (Lauf T1): Nach dem Takt wird der Regen abgeglichen und die Wolke
## zieht; Regen zählt und Dunkelheit kommen NACH der Schwerkraft, damit zählt,
## wo Inky und die Echos die Aktion BEENDEN. Wer im Ausgang steht, hat
## gewonnen, bevor Regen und Dunkelheit zählen.
static func end_of_action(data: PuzzleLevelData, s: PuzzleState, events: Array,
		tops: Dictionary = {}) -> void:
	s.tick += 1
	if data.has_w4:
		_rain_sync(data, s, events)
		_cloud_step(data, s, events)
	_pipeline(data, s, events, tops)
	if s.dead or s.won:
		return
	if data.has_w4 and not at_exit(data, s.player):
		_rain_end(data, s, events)
		if not s.dead:
			_dark_step(data, s, events)
		if s.won:
			return
		if s.dead:
			if s.cause == "":
				s.cause = cause_at(data, s, s.player)
			events.append({"t": "death", "at": s.player, "cause": s.cause})
			return
	if data.has_ember and not at_exit(data, s.player):
		_ember_step(data, s, events)
		if s.won:
			return
		if s.dead:
			if s.cause == "":
				s.cause = cause_at(data, s, s.player)
			events.append({"t": "death", "at": s.player, "cause": s.cause})
			return
	if at_exit(data, s.player):
		s.won = true
		events.append({"t": "win", "at": s.player,
			"secret": s.player == data.secret_cell})

static func _pipeline(data: PuzzleLevelData, s: PuzzleState, events: Array,
		tops: Dictionary) -> void:
	var left := _bamboo_left(s, tops)
	_dry_step(data, s, events)
	_strokes_update(data, s, events)  # fällige Pinselstriche entstehen beim Trocknen
	_eater_step(data, s, events)
	_strokes_update(data, s, events)
	var was_dead := s.dead
	_koi_step(data, s, events)
	if s.dead and not was_dead:
		return  # im Fall auf den Koi oder vom Koi in Tödliches getragen (gemeldet)
	_strokes_update(data, s, events)
	_belt_step(data, s, events)
	_strokes_update(data, s, events)
	_magnet_step(data, s, events)
	_strokes_update(data, s, events)
	_press_step(data, s, events)
	_strokes_update(data, s, events)
	left.merge(_bamboo_left(s, tops))
	_bamboo_step(data, s, events)
	settle(data, s, events)
	if s.won:
		return  # end: dark: in das Dunkel gefallen
	if not s.dead:
		_scissor_step(data, s, events)
	if s.dead:
		if s.cause == "":
			s.cause = cause_at(data, s, s.player)
		events.append({"t": "death", "at": s.player, "cause": s.cause})
		return
	_lamp_step(data, s, events)
	_strokes_update(data, s, events)  # unter der Laterne ist der Strich sofort da
	_note_step(data, s, events)
	left.merge(_bamboo_left(s, tops))
	_bamboo_wake(data, s, left, events)

# ---------------------------------------------------------------- Welt 4

## Liegt die Zelle im Regen? Ohne Wolke: wenn in ihrer Spalte bis zur
## Raumdecke nichts Festes über ihr ist. Mit Wolke: nur in den drei Spalten
## unter der Wolke, und nichts Festes zwischen Wolke und Zelle. Dach ist alles
## Feste (is_solid): Wand, Block, Brocken, fester Faltboden, geschlossene Tür,
## Schiff, heiles Seidenpapier, Weichpapier, ein Echo (nass oder trocken),
## Dunkelheit. Inky ist kein Dach.
static func in_rain(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	if data.rain <= 0:
		return false
	var top := 0
	if data.cloud.x >= 0:
		if absi(cell.x - s.cloud_x) > 1 or cell.y <= data.cloud.y:
			return false
		top = data.cloud.y + 1
	for r in range(top, cell.y):
		if is_solid(data, s, Vector2i(cell.x, r)):
			return false
	return true

## Regen-Abgleich: Ein Echo im Regen ist nass (schiebbar, kein Tritt, drückt
## keine Platte) mit Zähler n; ein Echo unter einem Dach oder auf einem
## Löschblatt 'v' ist trocken und fest, der Zähler ist weg. Alle Echos werden
## am selben Stand gemessen. true, wenn sich etwas ändert.
static func _rain_sync(data: PuzzleLevelData, s: PuzzleState, events: Array) -> bool:
	if data.rain <= 0:
		return false
	var to_wet: Array = []
	var to_dry: Array = []
	for c: Vector2i in s.statues:
		# Lauf T5: Ein altes Echo ist schon lange trocken, der Regen macht es
		# nicht nass (es verläuft also auch nie).
		if data.at(c) != "v" and not s.used.has(PuzzleState.used_key(c, OLD)) 				and in_rain(data, s, c):
			to_wet.append(c)
	for c: Vector2i in s.wet:
		if data.at(c) == "v" or not in_rain(data, s, c):
			to_dry.append(c)
	to_wet.sort()
	to_dry.sort()
	# Lauf T2, 2.2: Ein Echo, das in einer Wurf-Aktion nass wird, hat nach dem
	# Zählen am Ende der Aktion n (drei volle Züge nach dem Wurf).
	var fresh := data.rain + (1 if s.act == "t" else 0)
	for c: Vector2i in to_wet:
		s.statues.erase(c)
		s.wet[c] = fresh
		events.append({"t": "soaked", "at": c})
	for c: Vector2i in to_dry:
		s.wet.erase(c)
		s.statues[c] = true
		events.append({"t": "dried", "at": c, "blot": data.at(c) == "v"})
	return not (to_wet.is_empty() and to_dry.is_empty())

## Abgleich und Schwerkraft im Wechsel, höchstens dreimal (eine Tür über ihrer
## eigenen Platte könnte sonst endlos pendeln).
static func _rain_settle(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	for _i in 3:
		if not _rain_sync(data, s, events):
			return
		settle(data, s, events)
		if s.dead:
			return

## Die Wolke zieht eine Zelle in Richtung von Inkys Spalte, gemessen an ihrer
## Mitte. Die Zelle, die sie neu bedecken würde, muss im Raum liegen, darf
## nicht fest und kein Wolken-Stopper 'I' sein.
static func _cloud_step(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	if data.cloud.x < 0 or s.act != "m":
		return  # Lauf T2, 2.3: sie zieht nur, wenn Inky gegangen ist
	var dx := signi(s.player.x - s.cloud_x)
	if dx == 0:
		return
	var cell := Vector2i(s.cloud_x + 2 * dx, data.cloud.y)
	if not data.in_bounds(cell) or data.at(cell) == "I" or is_solid(data, s, cell):
		events.append({"t": "cloud_held", "x": s.cloud_x, "dx": dx})
		return
	s.cloud_x += dx
	events.append({"t": "cloud", "from": s.cloud_x - dx, "to": s.cloud_x})
	_rain_sync(data, s, events)

## Regen zählt, nach der Schwerkraft: erst jedes nasse Echo minus eins, dann
## Inky (ein Echo, das gerade auf null fällt, ist in dieser Aktion noch Dach).
## Dann verlaufen die Echos mit Zähler null: Die Tinte ist sofort wieder bei
## Inky. Was darauf stand, fällt.
static func _rain_end(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	if data.rain <= 0:
		return
	_rain_settle(data, s, events)
	if s.dead:
		return
	for c: Vector2i in s.wet.keys():
		s.wet[c] -= 1
	if in_rain(data, s, s.player):
		s.rain_inky -= 1
		if s.rain_inky <= 0:
			s.dead = true
			s.cause = "rain"
			return
	else:
		s.rain_inky = data.rain
	var gone: Array = []
	for c: Vector2i in s.wet:
		if s.wet[c] <= 0:
			gone.append(c)
	if gone.is_empty():
		return
	gone.sort()
	for c: Vector2i in gone:
		s.wet.erase(c)
		s.spent -= 1
		events.append({"t": "washed", "at": c})
	settle(data, s, events)
	if s.dead:
		return
	_rain_settle(data, s, events)

## Dunkelheit: Alle k Aktionen nimmt sie jede Zelle neben einer dunklen
## (waagerecht, senkrecht), die keine Wand ist. Steht dort ein Echo, frisst
## sie das Echo und nimmt die Zelle in diesem Schritt nicht: Die Tinte ist für
## den Raum verloren. Block, Brocken, Schiff und Koi in einer geschluckten
## Zelle sind weg, Inky zerfließt.
## Inky berührt das Dunkel (Lauf T2, 2.4): Er stirbt. Im Abschlussraum
## `end: dark` (2.5) ist der Raum damit geschafft (Ereignis `dark_end`).
static func _dark_touch(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	if data.end_dark:
		s.won = true
		events.append({"t": "dark_end", "at": s.player})
		events.append({"t": "win", "at": s.player, "secret": false, "dark": true})
	else:
		s.dead = true
		s.cause = "dark"

static func _dark_step(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	if data.dark_k <= 0:
		return
	s.dark_t += 1
	if s.dark_t < data.dark_k:
		return
	s.dark_t = 0
	var targets := {}
	for c: Vector2i in s.dark:
		for n: Vector2i in [c + Vector2i.RIGHT, c + Vector2i.LEFT, c + DOWN, c + UP]:
			if data.in_bounds(n) and not s.dark.has(n) \
					and data.at(n) != "#" and data.at(n) != "h":
				targets[n] = true
	if targets.is_empty():
		return
	var order: Array = targets.keys()
	order.sort_custom(_cell_less)
	var taken: Array = []
	var touched := false
	for n: Vector2i in order:
		var kind := obj_at(s, n)
		if _is_ink(kind):
			_remove_obj(s, n)   # das Echo hält sie einen Schritt auf
			events.append({"t": "obj_gone", "at": n, "dark": true})
			continue
		if kind != "":
			_remove_obj(s, n)
			events.append({"t": "obj_gone", "at": n, "dark": true})
		s.ships.erase(n)
		for i in range(s.koi.size() - 1, -1, -1):
			if s.koi[i][0] == n:
				s.koi.remove_at(i)
		s.dark[n] = true
		taken.append(n)
		if s.player == n:
			touched = true
	events.append({"t": "dark", "cells": taken})
	if touched:
		_dark_touch(data, s, events)
	if s.dead or s.won:
		return
	_strokes_update(data, s, events)
	settle(data, s, events)
	if s.dead or s.won:
		return
	_rain_settle(data, s, events)

## Weichpapier 'u': fest, bis es reißt. Es reißt, wenn die Last es verlässt
## (es hat einmal getragen), und sofort unter zwei Lasten übereinander oder
## unter einem Block oder Brocken. true, wenn eines reißt.
static func _soft_step(data: PuzzleLevelData, s: PuzzleState, events: Array) -> bool:
	var torn := false
	for cell in data.soft:
		var gone_key := PuzzleState.used_key(cell, "ug")
		if s.used.has(gone_key):
			continue
		var armed_key := PuzzleState.used_key(cell, "ua")
		var a: Vector2i = cell + UP
		var kind := obj_at(s, a)
		if kind != "" or s.player == a:
			var a2 := a + UP
			if kind == "b" or kind == "o" or obj_at(s, a2) != "" or s.player == a2:
				s.used.erase(armed_key)
				s.used[gone_key] = true
				events.append({"t": "soft_tear", "at": cell})
				torn = true
			else:
				s.used[armed_key] = true
		elif s.used.has(armed_key):
			s.used.erase(armed_key)
			s.used[gone_key] = true
			events.append({"t": "soft_tear", "at": cell})
			torn = true
	return torn

## Für die Anzeige: Steht der nächste Schritt der Dunkelheit bevor?
static func dark_steps_left(data: PuzzleLevelData, s: PuzzleState) -> int:
	if data.dark_k <= 0:
		return -1
	return data.dark_k - s.dark_t

static func _dry_step(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	if data.wet_forever or data.rain > 0:
		return  # nur die Lampe trocknet; im Regen zählt _rain_end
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
			if _is_ink(obj):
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

## Die Säule auf einem Schiff oder Koi: ab `base` (Zelle darüber) nach oben
## alles, was dort steht, bis zur ersten Lücke, als [[Zelle, Art], ...] von unten
## nach oben; Art "player" ist Inky. Festgeklebte Tinte (Kaffeefleck,
## Pinselpunkt) hängt am Papier und beendet die Säule.
static func column_on(data: PuzzleLevelData, s: PuzzleState, base: Vector2i) -> Array:
	var out: Array = []
	var cur := base
	while true:
		if cur == s.player:
			out.append([cur, "player"])
		else:
			var kind := obj_at(s, cur)
			if kind == "" or (_is_ink(kind) and _is_sticky(data.at(cur))):
				return out
			out.append([cur, kind])
		cur += UP
	return out

## Kann ein Stück der Säule in diese Zelle getragen werden?
static func _cargo_free(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> bool:
	return data.in_bounds(cell) and not is_solid(data, s, cell) and cell != s.player

## Die Stücke einer Säule für ein Ereignis: [{"kind", "from", "to"}, ...] von
## unten nach oben (kind "player", "s", "w", "b", "o").
static func _cargo_list(pieces: Array, dx: int, dy: int = 0) -> Array:
	var out: Array = []
	for p: Array in pieces:
		out.append({"kind": p[1], "from": p[0], "to": (p[0] as Vector2i) + Vector2i(dx, dy)})
	return out

## Trägt die Stücke der Säule (von unten nach oben) eine Zelle weit. Erst
## rücken alle, dann gelten die Zellen von unten nach oben als betreten: Inky
## wie bei einem Schritt (_passive_enter; stirbt er, ist Schluss), Fracht wie
## beim Hineinfallen (_cargo_enter). Das Ereignis hängt der Aufrufer vorher an.
## `dy` -1/1: Die Last fährt mit ihrer Waagschale (Lauf R1).
static func _carry(data: PuzzleLevelData, s: PuzzleState, pieces: Array, dx: int,
		events: Array, dy: int = 0) -> void:
	var timers: Array = []
	var smashers: Array = []
	for p: Array in pieces:
		timers.append(int(s.wet.get(p[0], 0)))
		smashers.append(s.smashers.has(p[0]))
		if p[1] != "player":
			_remove_obj(s, p[0])
	for i in pieces.size():
		var to: Vector2i = (pieces[i][0] as Vector2i) + Vector2i(dx, dy)
		if pieces[i][1] == "player":
			s.player = to
		else:
			_place_obj(s, to, pieces[i][1], timers[i])
			if smashers[i]:
				s.smashers[to] = true
	for p: Array in pieces:
		var to: Vector2i = (p[0] as Vector2i) + Vector2i(dx, dy)
		if p[1] == "player":
			_passive_enter(data, s, events)
			if s.dead:
				return
		else:
			_cargo_enter(data, s, to, p[1], events)

## Fracht wird in eine Zelle getragen: 'x' und '^' zerstören sie, offenes Wasser
## und Sand verschlucken sie (Tinte füllt), die Sperrzone löscht trockene Tinte.
## Wie in drop_object.
static func _cargo_enter(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i,
		kind: String, events: Array) -> void:
	var ch := cell_at(data, s, cell)
	if ch == "x" or ch == "^" or (ch == "f" and _is_dry(kind)):
		_remove_obj(s, cell)
		events.append({"t": "obj_gone", "at": cell})
	elif (ch == "~" or ch == "a") and not s.filled.has(cell):
		_remove_obj(s, cell)
		if _is_ink(kind):
			s.filled[cell] = true
			events.append({"t": "fill", "from": cell, "at": cell})
		else:
			events.append({"t": "obj_gone", "at": cell})

## Lauf B, 0.3: Bevor die Koi schwimmen, landet, was in dieser Aktion in ihrer
## Spalte auf sie fällt (Inky oder Objekt mit freiem Weg bis auf den Koi oder
## auf seine Säule), von unten nach oben. Alles andere fällt erst in der
## Schwerkraft. Stirbt Inky dabei, hängt der Aufrufer "death" an.
static func _koi_land(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	for k: Array in s.koi:
		var cur: Vector2i = (k[0] as Vector2i) + UP
		while data.in_bounds(cur):
			var below := cur + DOWN
			if cur == s.player:
				var moved := _player_fall(data, s, events)
				if moved and not s.dead and data.has_frog:
					_frog_player(data, s, events)  # über einen Riss auf einen Frosch
				if s.dead:
					return
			else:
				var kind := obj_at(s, cur)
				if kind == "":
					if is_solid(data, s, cur):
						break
				elif _is_ink(kind) and _is_sticky(data.at(cur)):
					break
				elif below != s.player and not is_solid(data, s, below):
					_fall_object(data, s, cur, kind, events)
			cur += UP

## Ein Objekt ohne Halt fällt ab der Zelle darunter (mit Ereignis). true, wenn
## sich dabei etwas geändert hat.
static func _fall_object(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i,
		kind: String, events: Array) -> bool:
	var timer: int = s.wet.get(cell, 0)
	s.pans = scale_pans(data, s)   # bleiben stehen, wie sie mit ihm standen
	# Lauf T7, B4.1: Je Aktion zerschlägt ein Brocken höchstens eine rissige
	# Wand, auch wenn ihm danach noch einmal der Boden wegbricht.
	s.smashed = s.smashers.has(cell)
	_remove_obj(s, cell)
	var res := drop_object(data, s, cell + DOWN, kind, timer, false, events, 1)
	s.pans = []
	if res["status"] == "rest" and res.get("cell", cell) == cell:
		return false
	if res["status"] == "rest":
		events.append({"t": "obj_fall", "from": cell, "to": res["cell"], "kind": kind})
	elif res["status"] == "fill":
		events.append({"t": "fill", "from": cell, "at": res["cell"]})
	else:
		events.append({"t": "obj_gone", "at": cell})
	return true

## Koi 'C': schwimmt nach jeder Aktion eine Zelle in seiner Richtung, wenn dort
## offenes Wasser ist. Sonst dreht er um und schwimmt, wenn möglich, sofort
## eine Zelle zurück. Geht beides nicht, bleibt er umgedreht stehen. Vorher
## landet, was auf ihn fällt (_koi_land). Er trägt die ganze Säule über sich
## (column_on; Lauf B, 0.4). Ist die Zelle am Ziel eines Stücks nicht frei,
## wird die Säule ab dort abgestreift: dieses Stück und alle darüber bleiben und
## fallen in der Schwerkraft, die darunter fahren mit. Reihenfolge mehrerer
## Koi: nach (y, x). Ereignis "koi_move": "carried" (Stücke, die mitfahren) und
## "shed" (abgestreifte) als Listen wie _cargo_list, "player": Inky fährt mit.
static func _koi_step(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	if s.koi.is_empty():
		return
	s.koi.sort_custom(func(a: Array, b: Array) -> bool:
		return _cell_less(a[0], b[0]))
	if not s.dead:
		_koi_land(data, s, events)
		if s.dead:
			events.append({"t": "death", "at": s.player, "cause": s.cause})
			return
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
			var column := column_on(data, s, pos + UP)
			var keep := 0
			while keep < column.size() and _cargo_free(data, s,
					(column[keep][0] as Vector2i) + Vector2i(dir_try, 0)):
				keep += 1
			var riding := column.slice(0, keep)
			var with_player := false
			for p: Array in riding:
				with_player = with_player or p[1] == "player"
			events.append({"t": "koi_move", "from": pos, "to": target, "dir": dir_try,
				"turned": dir_try != direction, "carried": _cargo_list(riding, dir_try),
				"shed": _cargo_list(column.slice(keep), dir_try), "player": with_player})
			_carry(data, s, riding, dir_try, events)
			if s.dead:
				return
			break
		if not moved:
			s.koi[i] = [pos, -direction]
			events.append({"t": "koi_turn", "at": pos, "dir": -direction})

## Bambus 'Y': Ist er wach, wächst er bei ungeradem Takt um eine Zelle nach
## oben, wenn die Zelle über seiner Spitze ganz leer ist (bamboo_can_grow).
## Höchstens bamboo_max Zellen über dem Spross. Gewachsenes bleibt für immer.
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

## Was auf der Spitze steht: "p" Inky, "i" Echo (nass oder trocken), "b" Block,
## "o" Brocken, "" nichts.
static func _bamboo_top(s: PuzzleState, sprout: Vector2i) -> String:
	var cell := sprout + Vector2i(0, -int(s.bamboo.get(sprout, 0)) - 1)
	if cell == s.player:
		return "p"
	var kind := obj_at(s, cell)
	return "i" if _is_ink(kind) else kind

## Zu Beginn einer Aktion: Was steht auf den schlafenden Bambussen?
static func _bamboo_tops(data: PuzzleLevelData, s: PuzzleState) -> Dictionary:
	var out: Dictionary = {}
	for sprout in data.sprouts:
		if not s.awake.has(sprout):
			var top := _bamboo_top(s, sprout)
			if top != "":
				out[sprout] = top
	return out

## Schlafende Sprosse, die das, was zu Beginn der Aktion auf ihnen stand,
## inzwischen verlassen hat (Inky geht, ein Echo wird zurückgeholt, gefressen
## oder zerstört, ein Block geschoben, etwas weggetragen). Menge als Dictionary.
static func _bamboo_left(s: PuzzleState, tops: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for sprout: Vector2i in tops:
		if _bamboo_top(s, sprout) != tops[sprout]:
			out[sprout] = true
	return out

## Lauf B, 0.6: Am Ende der Aktion wacht auf, wen etwas verlassen hat oder neben
## dessen oberstem Stück (Spross oder Spitze) Inky steht. Er wächst also
## frühestens in der nächsten Aktion. Einmal wach, immer wach. Ereignis
## "bamboo_wake": "sprout", "by" ("left" verlassen, "near" Inky daneben).
static func _bamboo_wake(data: PuzzleLevelData, s: PuzzleState, left: Dictionary,
		events: Array) -> void:
	for sprout in data.sprouts:
		if s.awake.has(sprout):
			continue
		var tip_y: int = sprout.y - int(s.bamboo.get(sprout, 0))
		var near := s.player.y == tip_y and absi(s.player.x - sprout.x) == 1
		if left.has(sprout) or near:
			s.awake[sprout] = true
			events.append({"t": "bamboo_wake", "sprout": sprout,
				"by": "left" if left.has(sprout) else "near"})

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
		s.smashed = s.smashers.has(cell)
		_remove_obj(s, cell)
		drop_object(data, s, target, kind, timer, false, events)

static func _magnet_step(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	for magnet in data.magnets:
		for dirv: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var cur := magnet + dirv
			while data.in_bounds(cur):
				var kind := obj_at(s, cur)
				if _is_ink(kind):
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

## Takt-Stempel: Die Presse 'z' schlägt bei ungeradem Takt zu — Tinte in der
## Zelle wird zerstört, der Player stirbt.
static func _press_step(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	if s.tick % 2 != 1:
		return
	for r in data.rows:
		for c in data.cols:
			var ch := data.at(Vector2i(c, r))
			if ch != "z":
				continue
			var cell := Vector2i(c, r)
			var obj := obj_at(s, cell)
			if _is_ink(obj):
				_remove_obj(s, cell)
				events.append({"t": "obj_gone", "at": cell})
			if s.player == cell:
				s.dead = true
				s.cause = "press"

## Schere (Lichtfalle) 'L', Lauf B, 0.1: nie fest. Am Ende jeder Aktion mit
## ungeradem Takt, nach der Schwerkraft, schnappt sie: Inky in der Zelle stirbt,
## Tinte in der Zelle wird zerstört (Block und Brocken nicht). Was dadurch
## nachfällt, fällt sofort; fällt es in eine Schere, gilt dasselbe. Danach steht
## am Ende einer ungeraden Aktion nie Inky oder Tinte in ihr.
static func _scissor_step(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	if data.scissors.is_empty() or s.tick % 2 != 1:
		return
	while true:
		var hit := false
		for cell in data.scissors:
			var obj := obj_at(s, cell)
			if _is_ink(obj):
				_remove_obj(s, cell)
				events.append({"t": "obj_gone", "at": cell})
				hit = true
			if s.player == cell:
				s.dead = true
				s.cause = "light"
		if s.dead or not hit:
			return
		settle(data, s, events)
		if s.dead:
			return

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
		if not data.soft.is_empty() and _soft_step(data, s, events):
			changed = true
		var objs: Array = []
		for cell: Vector2i in s.statues:
			objs.append([cell, OLD if s.used.has(PuzzleState.used_key(cell, OLD)) else "s"])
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
			if _is_ink(kind) and data.at(cell) == "J":
				continue  # am Haken hängt das Echo
			if _is_ink(kind) and _is_sticky(data.at(cell)):
				continue  # Kaffeefleck/Pinselpunkt: Tinte klebt, Schwerkraft greift nicht
			var below := cell + DOWN
			if data.in_bounds(below) and (below == s.player or is_solid(data, s, below)):
				continue
			if _on_scale(data, s, cell):
				continue  # fährt mit der Waagschale (_scale_ride)
			if not data.in_bounds(below):
				_remove_obj(s, cell)
				events.append({"t": "obj_gone", "at": cell})
				changed = true
				continue
			if _fall_object(data, s, cell, kind, events):
				changed = true
		# Player fallen lassen
		var moved := _player_fall(data, s, events)
		if s.dead or s.won:
			return
		if moved and data.has_frog:
			# nach einem Sturz über einem Frosch gelandet: er schleudert
			_frog_player(data, s, events)
			if s.dead:
				return
		if _scale_ride(data, s, events):
			moved = true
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
## Die Waagschalen stehen dabei still wie in drop_object.
static func _player_fall(data: PuzzleLevelData, s: PuzzleState, events: Array) -> bool:
	if _on_scale(data, s, s.player):
		return false  # er fährt mit der Waagschale (_scale_ride)
	s.pans = scale_pans(data, s)
	var moved := _player_drop(data, s, events)
	s.pans = []
	return moved

static func _player_drop(data: PuzzleLevelData, s: PuzzleState, events: Array) -> bool:
	var from := s.player
	var moved := false
	var drop_ev: Array = []  # hinter dem fall-Ereignis einsortiert
	if at_exit(data, s.player):
		return false  # T4 A2.3: der Ausgang zählt beim Betreten, auch ohne Boden
	while true:
		if is_ladder(data, s, s.player):
			break
		var below := s.player + DOWN
		if not data.in_bounds(below):
			s.dead = true
			s.cause = "abyss"
			events.append({"t": "fall", "from": from, "to": s.player})
			return moved
		if not s.dark.is_empty() and s.dark.has(below):
			s.player = below    # Sturz ins Dunkel (2.4)
			events.append({"t": "fall", "from": from, "to": s.player})
			events.append_array(drop_ev)
			_dark_touch(data, s, events)
			return true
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
## Stufe, Leiter, Sturz, anderer Frosch). Lauf D, 1.2: Der Frosch wirft immer.
## Inky fliegt die Bahn (frog_path) bis vor das erste Hindernis und fällt von
## dort sofort normal weiter. Durchflogene Bahnzellen gelten wie Zellen eines
## Sturzes (Tropfen, Tödliches); die Endzelle wie eine Landezelle (_fall_cell,
## ein Riss wirkt nur dort). Ketten bis FROG_JUMPS. Ist schon die erste
## Bahnzelle belegt, hüpft er nur und bleibt stehen (kein neuer Wurf in
## derselben Aktion). Stirbt Inky, sind s.dead und s.cause gesetzt; das
## Ereignis "death" hängt der Aufrufer an.
static func _frog_player(data: PuzzleLevelData, s: PuzzleState, events: Array) -> void:
	var jumps := 0
	while jumps < FROG_JUMPS:
		var pos := s.player
		var frog := pos + DOWN
		var fd := frog_dir(cell_at(data, s, frog))
		if fd == 0:
			return
		jumps += 1
		var flight := frog_path(data, s, pos, fd)
		var end: Vector2i = pos if flight.is_empty() else flight[flight.size() - 1]
		var fev := {"t": "frog", "who": "player", "kind": "", "from": pos,
			"to": end, "path": flight, "hit": frog_hit(pos, fd, flight.size()),
			"frog": frog, "n": jumps}
		events.append(fev)
		if flight.is_empty():
			fev["left"] = frog_left(data, s, frog)
			return  # nur ein Hüpfer
		_frog_count(data, s, frog, events)  # Lauf T4 B: frog_uses
		fev["left"] = frog_left(data, s, frog)
		for k in flight.size() - 1:
			var arc: Vector2i = flight[k]
			s.player = arc
			_collect_drop(data, s, events)
			if data.at(arc) == "^" or is_lethal_for_player(data, s, arc):
				s.dead = true
				s.cause = cause_at(data, s, arc)
				return
		s.player = end
		if _fall_cell(data, s, events, events):
			return
		_player_fall(data, s, events)
		if s.dead:
			return

## Papierschiff: Inky ist mit einem Schritt von der Seite auf ein Schiff
## getreten oder auf etwas, das (in beliebiger Höhe) auf ihm steht. Das Schiff
## gleitet mit der ganzen Säule (column_on) in Schrittrichtung weiter, solange
## die nächste Zelle der Wasserreihe offenes Wasser ist UND die Zielzelle JEDES
## Stücks der Säule frei (Lauf B, 0.5). Überfahrene Zellen gelten für Inky als
## betreten (_passive_enter), Fracht geht in tödlichen Zellen verloren
## (_cargo_enter). Ein Ausgang oder Riss beendet die Fahrt; ebenso, wenn die
## Säule unter Inky abreißt (Fracht zerstört oder an einem Pinselpunkt
## festgeklebt). Je Zelle ein Ereignis "ship_step" mit "cargo" (_cargo_list
## ohne Inky).
static func _ship_ride(data: PuzzleLevelData, s: PuzzleState, dx: int, events: Array) -> void:
	var ship := s.player + DOWN
	while obj_at(s, ship) != "":
		ship += DOWN
	if not s.ships.has(ship):
		return
	while true:
		var column := column_on(data, s, ship + UP)
		var cargo: Array = []
		for p: Array in column:
			if p[1] != "player":
				cargo.append(p)
		if cargo.size() == column.size():
			return
		var nxt := ship + Vector2i(dx, 0)
		if not open_water(data, s, nxt):
			return
		for p: Array in column:
			if not _cargo_free(data, s, (p[0] as Vector2i) + Vector2i(dx, 0)):
				return
		s.ships.erase(ship)
		s.ships[nxt] = true
		var to := s.player + Vector2i(dx, 0)
		events.append({"t": "ship_step", "from": ship, "to": nxt,
			"player_from": s.player, "player_to": to, "dir": dx,
			"cargo": _cargo_list(cargo, dx)})
		ship = nxt
		_carry(data, s, column, dx, events)
		if s.dead or s.player != to or at_exit(data, to):
			return

## Was ein Schritt in derselben Aktion noch auslöst: Schiffsfahrt (nur
## seitlicher Schritt oder Stufe, dx != 0), dann Froschsprung. Steht Inky schon im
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

## Der Brocken rollt in Schubrichtung, bis ihn etwas aufhält. Lauf R1, A9: Er
## rollt nur auf Boden. Hat eine Zelle, die er rollend erreicht, keinen Boden
## unter sich (auch die Zelle einer eben zerschlagenen rissigen Wand, und die, in
## die der Stoß ihn schiebt), fällt er dort senkrecht, bis er landet oder
## verschwindet (x/^/~/a/Dunkel/Rand), und bleibt liegen. Boden ist, was einen
## Brocken trägt (drop_object): alles Feste, Inkys Kopf, der Faltboden unter
## seiner eigenen Platte.
static func _roll_boulder(data: PuzzleLevelData, s: PuzzleState, start: Vector2i,
		dx: int, events: Array) -> void:
	var pos := start
	var guard := 0
	s.smashed = false
	while guard < 200:
		guard += 1
		var res := drop_object(data, s, pos, "o", 0, false, events)
		if res["status"] != "rest":
			if res["status"] == "gone":
				events.append({"t": "obj_gone", "at": pos})
			return
		var rest: Vector2i = res["cell"]
		if s.fell > 0:
			return  # gefallen: Er bleibt liegen, wo er landet (Lauf R1, A9)
		var under := rest + DOWN
		if not data.soft.is_empty() and data.at(under) == "u" 				and not s.used.has(PuzzleState.used_key(under, "ug")):
			# Lauf T3, A1.3: Der rollende Brocken reißt das Weichpapier, auf das
			# er rollt, und fällt hinein (Lauf R1, A9: und bleibt liegen).
			s.used.erase(PuzzleState.used_key(under, "ua"))
			s.used[PuzzleState.used_key(under, "ug")] = true
			events.append({"t": "soft_tear", "at": under})
			_remove_obj(s, rest)
			pos = rest
			continue
		var nxt := rest + Vector2i(dx, 0)
		if not s.dark.is_empty() and s.dark.has(nxt):
			_remove_obj(s, rest)    # rollt ins Dunkel und ist weg (2.4)
			events.append({"t": "obj_roll", "from": rest, "to": nxt})
			events.append({"t": "obj_gone", "at": nxt, "dark": true})
			return
		if data.has_crack and data.at(nxt) == "%" \
				and not s.used.has(PuzzleState.used_key(nxt, "cr")):
			# Lauf T4, A2.2: Der rollende Brocken zerschlägt die rissige Wand
			# und rollt in die Lücke und weiter. Je Stoß eine: Eine zweite
			# hält ihn auf, er bleibt davor liegen.
			if s.smashed:
				return
			s.used[PuzzleState.used_key(nxt, "cr")] = true
			s.smashed = true
			events.append({"t": "crack", "at": nxt, "from": rest, "fall": false})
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
	var tops := _bamboo_tops(data, s)
	var teleported := false
	var from := s.player
	var t := from + Vector2i(dx, 0)
	if not data.in_bounds(t):
		return []
	s.act = "m"
	s.smashers.clear()
	if not s.dark.is_empty() and s.dark.has(t):
		s.player = t            # Schritt ins Dunkel (2.4)
		events.append({"t": "step", "from": from, "to": t})
		_dark_enter(data, s, events)
		return events
	var kind := obj_at(s, t)
	if kind == "w" or kind == "b" or kind == "o":
		var target := t + Vector2i(dx, 0)
		var into_dark := kind != "w" and not s.dark.is_empty() and s.dark.has(target) \
			and data.in_bounds(target)
		if not into_dark and (is_solid(data, s, target) or target == s.player \
				or not data.in_bounds(target)):
			return []
		var timer: int = s.wet.get(t, 0)
		_remove_obj(s, t)
		events.append({"t": "push", "from": t, "to": target, "kind": kind})
		if kind == "o":
			_roll_boulder(data, s, target, dx, events)
		else:
			var pushed := drop_object(data, s, target, kind, timer, false, events)
			if into_dark and pushed["status"] == "gone":
				events.append({"t": "obj_gone", "at": target, "dark": true})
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
		var over_dark: bool = s.dark.has(above)
		var up_dark: bool = s.dark.has(t_up)
		if (is_solid(data, s, above) and not over_dark) \
				or (is_solid(data, s, t_up) and not up_dark):
			return []
		# Lauf T7, B1.1: Die Stufe führt durch die Zelle direkt über Inky (erst
		# hoch, dann seitlich). Ist sie tödlich, stirbt er dort, wie wenn er
		# hineinliefe; sonst löst sie nichts aus. Das Ereignis endet dann in
		# dieser Zelle ("to") und nennt in "goal", wohin die Stufe führen sollte.
		if over_dark or walk_kills(data, s, above):
			var why_over := cause_at(data, s, above)
			s.player = above
			events.append({"t": "step_up", "from": from, "to": above, "goal": t_up})
			if over_dark:
				_dark_enter(data, s, events)
			else:
				_die(s, events, why_over)
			return events
		var why_up := cause_at(data, s, t_up) if walk_kills(data, s, t_up) else ""
		s.player = t_up
		events.append({"t": "step_up", "from": from, "to": t_up})
		if up_dark:
			_dark_enter(data, s, events)   # Stufe ins Dunkel (2.4)
			return events
		if why_up != "":
			_die(s, events, why_up)
			return events
	_enter_cell_effects(data, s, events)
	if s.dead:
		return events
	_after_step(data, s, dx, teleported, events)
	if s.dead:
		return events
	end_of_action(data, s, events, tops)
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
	var tops := _bamboo_tops(data, s)
	var from := s.player
	var t := from + Vector2i(0, dy)
	if not data.in_bounds(t):
		return []
	if not (is_ladder(data, s, from) or is_ladder(data, s, t)):
		return []
	s.act = "c"
	s.smashers.clear()
	if not s.dark.is_empty() and s.dark.has(t):
		s.player = t            # Leiter ins Dunkel (2.4)
		events.append({"t": "climb", "from": from, "to": t})
		_dark_enter(data, s, events)
		return events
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
	end_of_action(data, s, events, tops)
	return events

# ---------------------------------------------------------------- Werfen

## Was aus dem Wurf auf `t` wird, mit Wind. {} = ungültig, sonst {"kind":
## "fill"|"rest"|"jam"|"lost", "cell", "target", "entry", "dissolve", "flings"}
## und bei einem Pinselpunkt "stroke", "stroke_wet". Was die Vorschau zeigt, sagt
## throw_preview (dieselben Felder):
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
	return _last_piece(data, s, _throw_outcome(data, s, t))

## Wurfvorschau. Lauf R1, A10: Sie rechnet ohne Wind, wie überall; wohin das
## Echo wirklich fällt, sagt throw_outcome. Gültig sind beide für dieselben
## Zellen: An der Vorschau ist nicht abzulesen, dass Wind weht.
static func throw_preview(data: PuzzleLevelData, s: PuzzleState, t: Vector2i) -> Dictionary:
	return _last_piece(data, s, _throw_at(data, s, t, 0))

static func _last_piece(data: PuzzleLevelData, s: PuzzleState, out: Dictionary) -> Dictionary:
	if not out.is_empty():
		out["dissolve"] = s.spent >= budget_of(data, s)
		# Lauf T2, 2.5: Im Abschlussraum (end: dark) wirft Inky sein letztes Stück
		# nicht. Der Raum kennt keinen Tod (E3).
		# Lauf T5, 1.2: im offenen Blatt (`free`) auch nicht: Dort kann nichts töten.
		if (data.end_dark or data.free) and out["dissolve"]:
			return {}
	return out

## Lauf R1, A10: Gültig ist ein Wurf genau dann, wenn er ohne Wind gültig wäre:
## Sonst verriete die Vorschau, die ohne Wind rechnet, die Drift, oder sie
## widerspräche der Regel. Dann trägt der Wind das Echo eine Zelle weit. Er
## trägt es nie in einen Ausgang und nie auf Inky: Fiele es von der verschobenen
## Zelle aus in einen Ausgang oder auf Inky, weht er nicht, und es fällt gerade
## (so war es schon, wenn die verschobene Zelle selbst nicht frei, ein Ausgang
## oder Inkys Zelle ist).
static func _throw_outcome(data: PuzzleLevelData, s: PuzzleState, t: Vector2i) -> Dictionary:
	var calm := _throw_at(data, s, t, 0)
	if data.wind == 0 or calm.is_empty():
		return calm
	var blown := _throw_at(data, s, t, data.wind)
	return calm if blown.is_empty() else blown

## `wind` verschiebt den Einwurf um so viele Zellen (0: nicht).
static func _throw_at(data: PuzzleLevelData, s: PuzzleState, t: Vector2i, wind: int) -> Dictionary:
	if s.dead or s.won:
		return {}
	if not data.in_bounds(t) or t == s.player:
		return {}
	var ch := cell_at(data, s, t)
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
	if wind != 0:
		var drift := t + Vector2i(wind, 0)
		if data.in_bounds(drift) and not is_solid(data, s, drift) \
				and obj_at(s, drift) == "" and not is_exit_char(data.at(drift)) \
				and drift != s.player:
			entry = drift
	var ech := cell_at(data, s, entry)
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

## Ein Wurf, der in Wasser oder Sand endet oder verloren geht, wird nicht noch
## einmal fallen gelassen: Seine Froschsprünge stehen aus der Probe in
## `flings`. Lauf T4 B: Mit `frog_uses` zählt jeder echte Wurf darin hier
## für seinen Frosch (in derselben Reihenfolge wie in drop_object).
static func _replay_flings(data: PuzzleLevelData, s: PuzzleState, flings: Array,
		events: Array) -> void:
	for e: Dictionary in flings:
		events.append(e)
		if data.frog_uses > 0 and not (e["path"] as Array).is_empty():
			_frog_count(data, s, e["frog"], events)

static func _throw(data: PuzzleLevelData, s: PuzzleState, t: Vector2i) -> Array:
	var outcome := throw_outcome(data, s, t)
	if outcome.is_empty():
		return []
	s.act = "t"
	s.smashers.clear()
	var events: Array = []
	var tops := _bamboo_tops(data, s)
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
			_replay_flings(data, s, outcome["flings"], events)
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
			_replay_flings(data, s, outcome["flings"], events)
			if lcell != entry:
				events.append({"t": "echo_fall", "from": entry, "to": lcell})
			events.append({"t": "echo_lost", "at": lcell, "why": cause_at(data, s, lcell)})
	_strokes_update(data, s, events)  # trockenes Echo auf einem Pinselpunkt: Strich sofort
	if bool(outcome.get("dissolve", false)):
		_die(s, events, "dissolve")  # R2: das letzte Stück geworfen
		return events
	end_of_action(data, s, events, tops)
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
	if s.used.has(PuzzleState.used_key(t, OLD)):
		return false  # Lauf T5: ein altes Echo lässt sich nicht zurückholen (old_echo_reject)
	if data.at(t) == "t" or data.at(t) == "v":
		return false  # Klebestreifen: festgeklebt; Löschblatt: gebunden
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
	s.act = "s"
	s.smashers.clear()
	var events: Array = []
	var tops := _bamboo_tops(data, s)
	_remove_obj(s, t)
	s.spent -= 1
	events.append({"t": "suck", "from": t, "to": s.player})
	_strokes_update(data, s, events)  # Pinsel-Echo zurückgeholt: der Strich ist sofort weg
	end_of_action(data, s, events, tops)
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
				or (t == "koi_move" and e["player"])):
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
