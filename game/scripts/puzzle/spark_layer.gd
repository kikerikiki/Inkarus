class_name SparkLayer
extends Node2D

## Lauf N7 (Strang R, Teil 1 Punkt 9): Welt 2 bekommt wenige helle Funken im Raum. Höchstens `MAX`
## Teilchen, langsam aufsteigend, gezeichnet nur dort, wo keine Bodenzelle ist (sie steigen hinter
## dem Boden weiter, sind aber unsichtbar, solange sie darüber liegen). Gold (Licht), nie Gelb.
## Bei „Bewegung reduzieren“ stehen sie still und glimmen nicht. Reine Darstellung; die einzige Arbeit
## pro Frame im neuen Raumaufbau.

const MAX := 40
const COUNT := 32
const COLOR := Color(1.0, 0.86, 0.62)

var room: RoomView
## Teilchen: Position, Geschwindigkeit (px/s, aufwärts), Radius, Phase.
var _pos := PackedVector2Array()
var _speed := PackedFloat32Array()
var _rad := PackedFloat32Array()
var _phase := PackedFloat32Array()
var _view := Vector2(720, 1280)
var _t := 0.0

func _ready() -> void:
	_view = room.wall_painter.view
	for i in COUNT:
		_pos.append(Vector2(WallPainter._h01(i, 1, 501) * _view.x, WallPainter._h01(i, 2, 502) * _view.y))
		_speed.append(6.0 + 10.0 * WallPainter._h01(i, 3, 503))
		_rad.append(1.0 + 1.4 * WallPainter._h01(i, 4, 504))
		_phase.append(WallPainter._h01(i, 5, 505) * TAU)
	z_index = 0
	set_process(true)

func count() -> int:
	return _pos.size()

## Liegt der Punkt über einer Bodenzelle (dann zeichnen wir ihn nicht)?
func over_floor(p: Vector2) -> bool:
	var cell := room.grid.world_to_cell(p)
	return room.wall_painter.is_floor(cell)

func _process(delta: float) -> void:
	if bool(GameState.setting("reduce_motion")):
		return
	if room.scene != null and not room.scene.rooms.is_empty() and room.scene.current_room() != room:
		return
	_t += delta
	for i in _pos.size():
		var p := _pos[i]
		p.y -= _speed[i] * delta
		p.x += sin(_t * 0.7 + _phase[i]) * 4.0 * delta
		if p.y < -4.0:
			p.y = _view.y + 4.0
		_pos[i] = p
	queue_redraw()

func _draw() -> void:
	var calm := bool(GameState.setting("reduce_motion"))
	for i in _pos.size():
		var p := _pos[i]
		if over_floor(p):
			continue
		var glow := 0.75 if calm else 0.6 + 0.4 * sin(_t * 2.0 + _phase[i])
		draw_circle(p, _rad[i] * 1.8, Color(COLOR, 0.18 * glow))
		draw_circle(p, _rad[i], Color(COLOR, 0.9 * glow))
