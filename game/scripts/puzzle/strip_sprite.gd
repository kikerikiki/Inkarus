class_name StripSprite
extends Node2D

## Ein Streifen aus ObjectArt als Node: steht, läuft als Schleife oder spielt
## einmal eine Bildfolge. Die Zeit kommt vom StripPlayer des Raums; gezeichnet
## wird nur, wenn sich das Bild ändert. Reine Darstellung, nichts wartet.

## Was gezeichnet wird: [Zielrechteck, Ausschnitt 0..1], relativ zum Node;
## optional als drittes ein festes Bild für diesen Teil (sonst `frame`).
var parts: Array = []
var strip := ""
var frame := 0
## Zittern in px (nur Schleifen, nicht bei "Bewegung reduzieren").
var shake := 0.0

var _mode := 0          # 0 steht, 1 Schleife, 2 einmal
var _start := 0
var _dir := 1
var _speed := 1.0
var _beat := 0
var _seq := PackedInt32Array()
var _t := 0.0
var _then := Callable()
var _player: StripPlayer

static func make(p_strip: String, at: Vector2 = Vector2.ZERO, p_frame: int = 0) -> StripSprite:
	var s := StripSprite.new()
	s.strip = p_strip
	s.frame = p_frame
	s.position = at
	var cs := PuzzleGrid.CELL_SIZE
	s.parts = [[Rect2(-cs * 0.5, -cs * 0.5, cs, cs), ObjectArt.FULL]]
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return s

func _enter_tree() -> void:
	var n := get_parent()
	while n != null and not (n is RoomView):
		n = n.get_parent()
	if n != null:
		_player = (n as RoomView).strip_player
		_player.add(self)

func _exit_tree() -> void:
	if _player != null:
		_player.remove(self)
		_player = null

func set_parts(p: Array) -> void:
	parts = p
	queue_redraw()

func still(p_frame: int) -> void:
	_mode = 0
	_set_frame(p_frame)

func loop(start: int = 0, backwards: bool = false, speed: float = 1.0) -> void:
	_mode = 1
	_start = start
	_dir = -1 if backwards else 1
	_speed = speed

## Anderer Streifen im selben Node.
func swap(p_strip: String) -> void:
	if strip != p_strip:
		strip = p_strip
		queue_redraw()

## Spielt die Bilder `seq` einmal und bleibt auf dem letzten stehen.
func once(seq: PackedInt32Array, then: Callable = Callable(), speed: float = 1.0) -> void:
	_mode = 2
	_seq = seq
	_speed = speed
	_t = 0.0
	_then = then
	_set_frame(seq[0])

func is_playing_once() -> bool:
	return _mode == 2

func tick(delta: float, clock: float, reduced: bool, on_screen: bool) -> void:
	if _mode == 1:
		if reduced:
			_beat = 0
			_set_frame(0)
		elif on_screen:
			var b := int(clock * ObjectArt.fps(strip) * _speed)
			if b != _beat:
				_beat = b
				if shake > 0.0:
					queue_redraw()
			_set_frame(posmod((_start + b) * _dir, ObjectArt.frames(strip)))
	elif _mode == 2:
		_t += delta * ObjectArt.fps(strip) * _speed
		var i := int(_t)
		if i < _seq.size():
			_set_frame(_seq[i])
		else:
			_mode = 0
			_set_frame(_seq[_seq.size() - 1])
			var cb := _then
			_then = Callable()
			if cb.is_valid():
				cb.call()

func _set_frame(f: int) -> void:
	if f != frame:
		frame = f
		queue_redraw()

func _draw() -> void:
	var off := Vector2.ZERO
	if shake > 0.0 and _mode == 1 and not ObjectArt.reduced():
		off.x = shake if _beat % 2 == 0 else -shake
	for p: Array in parts:
		var r: Rect2 = p[0]
		r.position += off
		ObjectArt.draw(self, strip, int(p[2]) if p.size() > 2 else frame, r, p[1])
