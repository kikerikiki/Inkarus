class_name PuzzleGrid
extends RefCounted

## Single Source of Truth für Zelle <-> Weltkoordinate.
## Niemand außer dieser Klasse rechnet Zellkoordinaten um.

const CELL_SIZE := 72.0

var cols: int
var rows: int
var origin: Vector2

func _init(p_cols: int, p_rows: int, viewport_size: Vector2 = Vector2(720.0, 1280.0)) -> void:
	cols = p_cols
	rows = p_rows
	var field := Vector2(cols, rows) * CELL_SIZE
	origin = ((viewport_size - field) * 0.5).floor()

func cell_center(cell: Vector2i) -> Vector2:
	return origin + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL_SIZE

func cell_top_left(cell: Vector2i) -> Vector2:
	return origin + Vector2(cell) * CELL_SIZE

func cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(cell_top_left(cell), Vector2(CELL_SIZE, CELL_SIZE))

func world_to_cell(pos: Vector2) -> Vector2i:
	var local := (pos - origin) / CELL_SIZE
	return Vector2i(floori(local.x), floori(local.y))

func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < cols and cell.y >= 0 and cell.y < rows
