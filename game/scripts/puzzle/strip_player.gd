class_name StripPlayer
extends Node

## Die eine Uhr für alle StripSprites eines Raums. Räume außerhalb des
## Bildschirms lassen ihre Schleifen stehen; "Bewegung reduzieren" hält alle
## Schleifen auf Bild 1 (einmalige Animationen laufen weiter).

var room: RoomView
var _sprites: Array[StripSprite] = []
var _clock := 0.0

func add(s: StripSprite) -> void:
	_sprites.append(s)

func remove(s: StripSprite) -> void:
	_sprites.erase(s)

func _process(delta: float) -> void:
	_clock += delta
	var reduced := ObjectArt.reduced()
	var field := Rect2(room.grid.origin, Vector2(room.grid.cols, room.grid.rows) * PuzzleGrid.CELL_SIZE)
	var seen := (room.get_global_transform_with_canvas() * field).intersects(room.get_viewport_rect())
	for i in range(_sprites.size() - 1, -1, -1):
		_sprites[i].tick(delta, _clock, reduced, seen)
