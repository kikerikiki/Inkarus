class_name WindLayer
extends Node2D

## Wind im Raum sichtbar (Lauf E, statt der Pfeilstriche aus Runde 6):
## Windwellen aus dem Streifen `windwelle` (6 Bilder, einmal). Alle 0,4 bis
## 0,9 s erscheint an einer zufälligen freien Stelle eine Welle, zieht während
## ihrer sechs Bilder etwa anderthalb Zellen in Windrichtung und verschwindet;
## höchstens MAX_WAVES zugleich. Hat der Raum einen Fächer, starten die Wellen
## bevorzugt vor ihm. Das Bild zieht nach rechts: für Wind nach links
## gespiegelt. Nur solange der Raum der aktuelle ist. Reine Darstellung, keine
## Regel.

const MAX_WAVES := 6
const GAP_MIN := 0.4
const GAP_MAX := 0.9
## So weit zieht eine Welle (in Zellen), samt der Drift im Bild selbst.
const TRAVEL := 1.5
## Drift im Streifen von Bild 1 bis 6 (gemessen: 33 von 144 px).
const ART_DRIFT := 33.0 / 144.0
## Anteil der Wellen, die vor dem Fächer starten (wenn es einen gibt).
const FAN_SHARE := 0.55
const REDRAW := 1.0 / 30.0

var room: RoomView
var dir := 1
var strength := 1
## Freie Zellen, in denen eine Welle starten kann (die Nachbarzelle in
## Windrichtung ist auch frei), und die davon vor dem Fächer.
var _spots: Array[Vector2i] = []
var _fan_spots: Array[Vector2i] = []
## Jede Welle: [Startpunkt (Mitte), Alter in s]
var _waves: Array = []
var _next := 0.0
var _acc := 0.0
var _rng := RandomNumberGenerator.new()

func setup(p_room: RoomView) -> void:
	room = p_room
	var d := room.data
	dir = signi(d.wind)
	strength = absi(d.wind)
	_rng.seed = hash(d.display_name) + room.index * 31
	for r in d.rows:
		for c in d.cols:
			var cell := Vector2i(c, r)
			if _free(d, cell) and d.in_bounds(cell + Vector2i(dir, 0)) \
					and _air(d, cell + Vector2i(dir, 0)):
				_spots.append(cell)
	z_index = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_next = _rng.randf_range(0.0, GAP_MIN)
	set_process(not _spots.is_empty())

## Der Fächer steht (RoomView._build_fan): die zwei Spalten vor ihm, seine
## Reihe und die Nachbarreihen.
func set_fan_cell(fan_cell: Vector2i) -> void:
	_fan_spots.clear()
	for cell: Vector2i in _spots:
		var ahead := (cell.x - fan_cell.x) * dir
		if ahead >= 1 and ahead <= 2 and absi(cell.y - fan_cell.y) <= 1:
			_fan_spots.append(cell)

## Wie viele Wellen gerade ziehen (Tests).
func wave_count() -> int:
	return _waves.size()

static func _air(d: PuzzleLevelData, cell: Vector2i) -> bool:
	var ch := d.at(cell)
	return ch != "#" and ch != "h"

## Frei: leere Luft ohne Element (kein Wasser, keine Falle, kein Ausgang).
static func _free(d: PuzzleLevelData, cell: Vector2i) -> bool:
	var ch := d.at(cell)
	return (ch == "." or ch == "S") and cell != d.exit_cell

func _current() -> bool:
	return room.scene != null and room.scene.rooms.size() > room.scene.room_index \
		and room.scene.current_room() == room

func _life() -> float:
	return float(ObjectArt.frames("windwelle")) / maxf(1.0, ObjectArt.fps("windwelle"))

func _process(delta: float) -> void:
	if not _current():
		return
	var life := _life()
	for i in range(_waves.size() - 1, -1, -1):
		_waves[i][1] = float(_waves[i][1]) + delta
		if float(_waves[i][1]) >= life:
			_waves.remove_at(i)
	_next -= delta
	if _next <= 0.0:
		_next = _rng.randf_range(GAP_MIN, GAP_MAX)
		if _waves.size() < MAX_WAVES:
			_spawn()
	_acc += delta
	if _acc >= REDRAW:
		_acc = 0.0
		queue_redraw()

func _spawn() -> void:
	var pool := _fan_spots if not _fan_spots.is_empty() and _rng.randf() < FAN_SHARE else _spots
	var state: PuzzleState = room.scene.state if room.scene != null else null
	for attempt in 6:
		var cell: Vector2i = pool[_rng.randi_range(0, pool.size() - 1)]
		if state != null and (state.player == cell or PuzzleRules.obj_at(state, cell) != ""):
			continue
		var cs := PuzzleGrid.CELL_SIZE
		var at := room.grid.cell_center(cell) + Vector2(
			_rng.randf_range(-0.25, 0.1) * cs * float(dir), _rng.randf_range(-0.18, 0.12) * cs)
		_waves.append([at, 0.0])
		return

func _draw() -> void:
	var cs := PuzzleGrid.CELL_SIZE
	var life := _life()
	var n := ObjectArt.frames("windwelle")
	var move := (TRAVEL - ART_DRIFT) * cs
	for w: Array in _waves:
		var age: float = w[1]
		var frame := clampi(int(age / life * float(n)), 0, n - 1)
		var at: Vector2 = w[0] + Vector2(float(dir) * move * age / life, 0.0)
		draw_set_transform(at, 0.0, Vector2(float(dir), 1.0))
		ObjectArt.draw(self, "windwelle", frame, Rect2(-cs * 0.5, -cs * 0.5, cs, cs))
	draw_set_transform(Vector2.ZERO)
