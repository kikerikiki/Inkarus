class_name WindLayer
extends Node2D

## Wind im Raum sichtbar (Lauf E, statt der Pfeilstriche aus Runde 6):
## Windwellen aus dem Streifen `windwelle` (6 Bilder, einmal). In kurzen
## Abständen erscheint an einer zufälligen freien Stelle eine Welle, zieht
## während ihrer sechs Bilder in Windrichtung und verschwindet. Lauf F, 2.4:
## Stärke 1 alle 0,2 bis 0,4 s, 1,5 Zellen weit, höchstens 6 zugleich;
## Stärke 2 und mehr alle 0,1 bis 0,2 s, 2,5 Zellen weit, höchstens 10. Über
## den ganzen Raum verteilt (nicht dicht an einer anderen Welle), nie unter
## der Kopfzeile oder einer Erklärkarte. Hat der Raum einen Fächer, startet
## gut die Hälfte vor ihm. Das Bild zieht nach rechts: für Wind nach links
## gespiegelt. Nur solange der Raum der aktuelle ist; bei "Bewegung
## reduzieren" keine Wellen (Lauf F, 2.7). Reine Darstellung, keine Regel.

## Je Stärke (1, 2+): Abstand min/max in s, Weg in Zellen, höchstens zugleich.
const GAPS := [[0.2, 0.4], [0.1, 0.2]]
const TRAVELS := [1.5, 2.5]
const MAX_WAVES := [6, 10]
## Drift im Streifen von Bild 1 bis 6 (gemessen: 33 von 144 px).
const ART_DRIFT := 33.0 / 144.0
## So lange lebt eine Welle (Lauf F: statt 0,67 s aus 9 fps, sonst liegen bei
## Stärke 2 kaum mehr Wellen zugleich als bei Stärke 1 und die Obergrenzen
## 6 und 10 greifen nie). Stärke 2 zieht dadurch auch sichtbar schneller.
const LIFE := 1.1
## Anteil der Wellen, die vor dem Fächer starten (wenn es einen gibt).
const FAN_SHARE := 0.55
## Eine neue Welle startet nicht näher als so viele Zellen an einer anderen.
const SPREAD := 1.2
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
	# Eine Welle braucht Luft auf ihrem Weg: bei Stärke 2 zwei Zellen weit
	# (wenn der Raum dafür keine Stelle hat, wie bei Stärke 1 eine).
	for reach in range(_level() + 1, 0, -1):
		for r in d.rows:
			for c in d.cols:
				var cell := Vector2i(c, r)
				if _free(d, cell) and _clear(d, cell, reach):
					_spots.append(cell)
		if not _spots.is_empty():
			break
	z_index = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_next = _rng.randf_range(0.0, _gap()[0])
	set_process(not _spots.is_empty())

## 0 für Stärke 1, 1 für Stärke 2 und mehr.
func _level() -> int:
	return 0 if strength <= 1 else 1

func _gap() -> Array:
	return GAPS[_level()]

func travel() -> float:
	return TRAVELS[_level()]

func max_waves() -> int:
	return MAX_WAVES[_level()]

func _clear(d: PuzzleLevelData, cell: Vector2i, reach: int) -> bool:
	for k in range(1, reach + 1):
		var next := cell + Vector2i(dir * k, 0)
		if not d.in_bounds(next) or not _air(d, next):
			return false
	return true

## Der Fächer steht (RoomView._build_fan): die zwei Spalten vor ihm, seine
## Reihe und die Nachbarreihen.
func set_fan_cell(fan_cell: Vector2i) -> void:
	_fan_spots.clear()
	for cell: Vector2i in _spots:
		var ahead := (cell.x - fan_cell.x) * dir
		if ahead >= 1 and ahead <= 2 and absi(cell.y - fan_cell.y) <= 1:
			_fan_spots.append(cell)

## Lauf N7 E: Mit dem gemalten Fächer (Welt 3) übernehmen die Windlinien (FanArt); die Wellen
## entfallen.
func hide_waves() -> void:
	_waves.clear()
	_spots.clear()
	_fan_spots.clear()
	set_process(false)
	queue_redraw()

## Wie viele Wellen gerade ziehen (Tests).
func wave_count() -> int:
	return _waves.size()

## Wo die Wellen gerade sind, in Bildschirmkoordinaten (Tests).
func wave_screen_points() -> PackedVector2Array:
	var out := PackedVector2Array()
	for w: Array in _waves:
		out.append(get_global_transform_with_canvas() * _pos(w))
	return out

static func _air(d: PuzzleLevelData, cell: Vector2i) -> bool:
	var ch := d.at(cell)
	return ch != "#" and ch != "h"

## Frei: leere Luft ohne Element (kein Wasser, keine Falle, kein Ausgang).
static func _free(d: PuzzleLevelData, cell: Vector2i) -> bool:
	var ch := d.at(cell)
	return (ch == "." or ch == "S") and cell != d.exit_cell

func _current() -> bool:
	return room.scene != null and room.scene.rooms.size() > room.scene.room_index 		and room.scene.current_room() == room

## Lebensdauer einer Welle: Ihre sechs Bilder laufen über LIFE Sekunden.
func _life() -> float:
	return LIFE

func _process(delta: float) -> void:
	if not _current():
		return
	if ObjectArt.reduced():
		# Bewegung reduzieren: keine Wellen, auch nicht die schon ziehenden.
		if not _waves.is_empty():
			_waves.clear()
			queue_redraw()
		return
	var life := _life()
	for i in range(_waves.size() - 1, -1, -1):
		_waves[i][1] = float(_waves[i][1]) + delta
		if float(_waves[i][1]) >= life:
			_waves.remove_at(i)
	_next -= delta
	if _next <= 0.0:
		var gap := _gap()
		_next = _rng.randf_range(gap[0], gap[1])
		if _waves.size() < max_waves():
			_spawn()
	_acc += delta
	if _acc >= REDRAW:
		_acc = 0.0
		queue_redraw()

## Bildschirmflächen, in denen keine Welle sein darf: die Kopfzeile (bis
## zur Oberkante der Karten) und die liegende Erklärkarte.
func _blocked() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var view := get_viewport_rect().size
	out.append(Rect2(0.0, 0.0, view.x, LevelHud.card_top(view)))
	var hud: LevelHud = room.scene.hud if room.scene != null else null
	if hud != null and hud.notes_visible() and hud.card_box != null:
		out.append(hud.card_box.get_global_rect())
	return out

## Liegt eine Welle (Mitte `at`, eine Zelle groß, Feld) mit ihrem ganzen Weg
## frei von Kopfzeile und Karte?
func _visible_path(at: Vector2, blocked: Array[Rect2]) -> bool:
	var cs := PuzzleGrid.CELL_SIZE
	var a := at - Vector2(cs, cs) * 0.5
	var b := a + Vector2(float(dir) * (travel() - ART_DRIFT) * cs, 0.0)
	var field := Rect2(a, Vector2(cs, cs)).merge(Rect2(b, Vector2(cs, cs))).grow(-cs * 0.2)
	var scr := get_global_transform_with_canvas() * field
	for r: Rect2 in blocked:
		if r.intersects(scr):
			return false
	return true

func _spawn() -> void:
	var pool := _fan_spots if not _fan_spots.is_empty() and _rng.randf() < FAN_SHARE else _spots
	var state: PuzzleState = room.scene.state if room.scene != null else null
	var blocked := _blocked()
	var cs := PuzzleGrid.CELL_SIZE
	for attempt in 10:
		var cell: Vector2i = pool[_rng.randi_range(0, pool.size() - 1)]
		if state != null and (state.player == cell or PuzzleRules.obj_at(state, cell) != ""):
			continue
		var at := room.grid.cell_center(cell) + Vector2(
			_rng.randf_range(-0.25, 0.1) * cs * float(dir), _rng.randf_range(-0.18, 0.12) * cs)
		if not _visible_path(at, blocked):
			continue
		# verteilt: nicht dicht an einer Welle, die gerade dort ist
		var crowded := false
		for w: Array in _waves:
			if _pos(w).distance_to(at) < SPREAD * cs and attempt < 8:
				crowded = true
				break
		if crowded:
			continue
		_waves.append([at, 0.0])
		return

## Mitte einer Welle jetzt (Startpunkt plus gezogener Weg).
func _pos(w: Array) -> Vector2:
	var move := (travel() - ART_DRIFT) * PuzzleGrid.CELL_SIZE
	return w[0] + Vector2(float(dir) * move * float(w[1]) / _life(), 0.0)

func _draw() -> void:
	var cs := PuzzleGrid.CELL_SIZE
	var life := _life()
	var n := ObjectArt.frames("windwelle")
	for w: Array in _waves:
		var age: float = w[1]
		var frame := clampi(int(age / life * float(n)), 0, n - 1)
		draw_set_transform(_pos(w), 0.0, Vector2(float(dir), 1.0))
		ObjectArt.draw(self, "windwelle", frame, Rect2(-cs * 0.5, -cs * 0.5, cs, cs))
	draw_set_transform(Vector2.ZERO)
