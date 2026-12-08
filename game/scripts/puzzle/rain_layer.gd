class_name RainLayer
extends Node2D

## Welt 4 „Regen“ (Lauf T1, T1.2): Regen, Aufprall und Wolke eines Raums.
## In jeder freien Zelle, die laut PuzzleRules.in_rain im Regen liegt, fällt
## der Streifen `regen` (4 Bilder, je Bild eine Viertelzelle tiefer, oben und
## unten nahtlos). Wo die Spalte auf ein Dach trifft (feste Zelle, Echo,
## Weichpapier), spritzt `regen_aufprall`; Inky ist kein Dach, der Regen fällt
## durch ihn hindurch. In jeder Regenzelle liegt der Schleier `regenschleier`
## (Lauf T2; vorher ein graues Rechteck). Mit Wolke (`K`) regnet es nur unter ihr: Das Bild
## `wolke` ist drei Zellen breit, sitzt in ihrer Reihe mittig auf
## `state.cloud_x`, gleitet beim Ziehen und ruckt kurz an, wenn sie gehalten
## wird (`cloud_held`). Nie unter der Kopfzeile oder einer Erklärkarte (wie
## WindLayer). Bei „Bewegung reduzieren“ steht der Regen still (Lauf F, 2.7)
## und die Wolke springt, statt zu gleiten. Reine Darstellung, keine Regel.

const RAIN_ALPHA := 1.0
## Der Schleier in jeder Regenzelle (Lauf T2, Streifen `regenschleier`): Die
## feinen Striche allein heben die nassen Spalten auf kleinem Bildschirm kaum
## vom Trockenen ab. Bild 1 = linke Spalte der Wolke (läuft nach links aus),
## Bild 2 = Mitte, Bild 3 = rechte Spalte. Ohne Wolke (Regen überall) nur das
## mittlere Bild.
const VEIL_STRIP := "regenschleier"
const VEIL_ALPHA := 1.0
const GLIDE := 0.18
## So weit ruckt die gehaltene Wolke an (px) und so lange (hin und zurück).
const NUDGE := 9.0
const NUDGE_TIME := 0.16

var room: RoomView
## Zellen im Regen (frei, nicht fest): Vector2i -> true.
var _cells: Dictionary = {}
## Aufprall: Regenzelle, unter der das Dach liegt -> Versatz nach unten in px
## (Echo, Block, Schiff sind kleiner als ihre Zelle).
var _hits: Dictionary = {}
## Echos, die als oberstes Dach ihrer Spalte selbst im Regen stehen.
var _wet_roofs: Dictionary = {}
var cloud: StripSprite
var _cloud_col := -99
var _cloud_tween: Tween
## Wie oft die Wolke angeruckt ist (Tests).
var nudges := 0
var _clock := 0.0
var _frame := 0
var _sig := ""

func setup(p_room: RoomView) -> void:
	room = p_room
	name = "Rain"
	z_index = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var d := room.data
	if d.cloud.x >= 0:
		var cs := PuzzleGrid.CELL_SIZE
		cloud = StripSprite.make("wolke", room.grid.cell_center(d.cloud))
		cloud.name = "Cloud"
		cloud.set_parts([[Rect2(-cs * 1.5, -cs * 0.5, cs * 3.0, cs), ObjectArt.FULL]])
		cloud.loop(0)
		add_child(cloud)
		_cloud_col = d.cloud.x
	set_process(d.rain > 0)
	# Auch ein Raum, der noch nicht betreten ist, zeigt seinen Anfangsstand.
	refresh(PuzzleRules.initial_state(d), true)

# ---------------------------------------------------------------- Zustand

## Nach jeder Aktion, Undo, Neustart (RoomView.refresh_elements). `snap`:
## ohne Bewegung.
func refresh(s: PuzzleState, snap: bool) -> void:
	var d := room.data
	_cells.clear()
	_hits.clear()
	_wet_roofs.clear()
	if d.rain > 0:
		for r in d.rows:
			for c in d.cols:
				var cell := Vector2i(c, r)
				if PuzzleRules.is_solid(d, s, cell) or not PuzzleRules.in_rain(d, s, cell):
					continue
				_cells[cell] = true
				var below := cell + Vector2i.DOWN
				if d.in_bounds(below) and PuzzleRules.is_solid(d, s, below):
					_hits[cell] = _roof_drop(s, below)
					if s.wet.has(below) or s.statues.has(below):
						_wet_roofs[below] = true
	if cloud != null:
		_place_cloud(s.cloud_x, snap)
	queue_redraw()

## Um so viel liegt die Oberkante des Dachs in `cell` unter der Zelloberkante.
func _roof_drop(s: PuzzleState, cell: Vector2i) -> float:
	if room.scene == null or room.scene.state != s:
		return 0.0
	return room.scene.support_drop(cell)

func _place_cloud(col: int, snap: bool) -> void:
	if col == _cloud_col and not snap:
		return
	var goal := room.grid.cell_center(Vector2i(col, room.data.cloud.y))
	_cloud_col = col
	if _cloud_tween != null and _cloud_tween.is_valid():
		_cloud_tween.kill()
	if snap or ObjectArt.reduced() or not is_inside_tree():
		cloud.position = goal
		return
	_cloud_tween = create_tween()
	_cloud_tween.tween_property(cloud, "position", goal, GLIDE) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Die Wolke wollte nach `dx` ziehen und wurde gehalten: ein kurzer Ruck.
func cloud_held(dx: int) -> void:
	if cloud == null:
		return
	nudges += 1
	if ObjectArt.reduced() or not is_inside_tree():
		return
	var home := room.grid.cell_center(Vector2i(_cloud_col, room.data.cloud.y))
	if _cloud_tween != null and _cloud_tween.is_valid():
		_cloud_tween.kill()
	_cloud_tween = create_tween()
	_cloud_tween.tween_property(cloud, "position", home + Vector2(NUDGE * float(dx), 0), NUDGE_TIME * 0.4) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_cloud_tween.tween_property(cloud, "position", home, NUDGE_TIME * 0.6) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

# ---------------------------------------------------------------- Abfragen (Tests)

func has_rain(cell: Vector2i) -> bool:
	return _cells.has(cell)

func rain_cells() -> Array:
	var out := _cells.keys()
	out.sort()
	return out

func hit_cells() -> Array:
	var out := _hits.keys()
	out.sort()
	return out

## Spalte, in der die Wolke steht (ihr Ziel, wenn sie noch gleitet).
func cloud_col() -> int:
	return _cloud_col

## Spalte, in der das Wolkenbild gerade gezeichnet ist.
func cloud_drawn_col() -> float:
	if cloud == null:
		return -99.0
	return (cloud.position.x - room.grid.origin.x) / PuzzleGrid.CELL_SIZE - 0.5

## Bild von `regenschleier` in dieser Zelle: 0 links, 1 Mitte, 2 rechts unter
## der Wolke; ohne Wolke immer 1.
func veil_frame(cell: Vector2i) -> int:
	if cloud == null:
		return 1
	return clampi(cell.x - _cloud_col, -1, 1) + 1

## Bild des Regens gerade (0 bei „Bewegung reduzieren“).
func rain_frame() -> int:
	return _frame

## Die Regenzellen, die gerade wirklich gezeichnet werden, als Flächen auf
## dem Bildschirm (ohne die unter Kopfzeile und Karte).
func drawn_screen_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var blocked := _blocked()
	for cell: Vector2i in _cells:
		if _shown(cell, blocked):
			out.append(get_global_transform_with_canvas() * room.grid.cell_rect(cell))
	return out

# ---------------------------------------------------------------- Bild

func _current() -> bool:
	return room.scene != null and room.scene.rooms.size() > room.scene.room_index \
		and room.scene.current_room() == room

## Bildschirmflächen, in denen kein Regen sein darf (wie WindLayer._blocked).
func _blocked() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if not is_inside_tree():
		return out
	var view := get_viewport_rect().size
	out.append(Rect2(0.0, 0.0, view.x, LevelHud.card_top(view)))
	var hud: LevelHud = room.scene.hud if room.scene != null else null
	if hud != null and hud.notes_visible() and hud.card_box != null:
		out.append(hud.card_box.get_global_rect())
	return out

func _shown(cell: Vector2i, blocked: Array[Rect2]) -> bool:
	var scr := get_global_transform_with_canvas() * room.grid.cell_rect(cell).grow(-2.0)
	for r: Rect2 in blocked:
		if r.intersects(scr):
			return false
	return true

func _process(delta: float) -> void:
	if _cells.is_empty() and _sig == "":
		return
	var reduced := ObjectArt.reduced()
	var f := 0
	if not reduced and _current():
		_clock += delta
		f = int(_clock * ObjectArt.fps("regen")) % ObjectArt.frames("regen")
	# Neu zeichnen nur, wenn sich das Bild ändert oder eine Karte kommt/geht.
	var hud: LevelHud = room.scene.hud if room.scene != null else null
	var sig := "%d|%s|%d" % [f, hud != null and hud.notes_visible(), _cells.size()]
	if sig != _sig:
		_sig = sig
		_frame = f
		queue_redraw()

func _draw() -> void:
	if _cells.is_empty():
		return
	var g := room.grid
	var cs := PuzzleGrid.CELL_SIZE
	var blocked := _blocked()
	var n := ObjectArt.frames("regen")
	var hn := ObjectArt.frames("regen_aufprall")
	var mod := Color(1, 1, 1, RAIN_ALPHA)
	var veil := Color(1, 1, 1, VEIL_ALPHA)
	for cell: Vector2i in _cells:
		if not _shown(cell, blocked):
			continue
		ObjectArt.draw(self, VEIL_STRIP, veil_frame(cell), g.cell_rect(cell), ObjectArt.FULL, veil)
		# je Spalte um ein Bild (eine Viertelzelle) versetzt: kein Kachelmuster
		ObjectArt.draw(self, "regen", posmod(_frame + cell.x * 3, n), g.cell_rect(cell),
			ObjectArt.FULL, mod)
	for cell: Vector2i in _hits:
		if not _shown(cell, blocked):
			continue
		var r := g.cell_rect(cell)
		var drop := float(_hits[cell])
		if drop > 0.5:
			# das Dach ist kleiner als seine Zelle: Der Regen fällt bis darauf
			# Ein Echo als oberstes Dach steht selbst im Regen: der Schleier
			# liegt über seiner ganzen Zelle, die Striche enden auf dem Kopf.
			var whole: bool = _wet_roofs.has(cell + Vector2i.DOWN)
			var part := 1.0 if whole else drop / cs
			ObjectArt.draw(self, VEIL_STRIP, veil_frame(cell),
				Rect2(r.position + Vector2(0, cs), Vector2(cs, cs * part)),
				Rect2(0, 0, 1, part), veil)
			ObjectArt.draw(self, "regen", posmod(_frame + cell.x * 3, n),
				Rect2(r.position + Vector2(0, cs), Vector2(cs, drop)),
				Rect2(0, 0, 1, drop / cs), mod)
		r.position.y += drop
		ObjectArt.draw(self, "regen_aufprall",
			1 if ObjectArt.reduced() else posmod(_frame + cell.x, hn), r)
