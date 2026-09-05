class_name InkGesture
extends RefCounted

## Pure gesture recognizer. A tap never becomes a throw or a recall.
const DRAG_DISTANCE := 24.0
var finger := -1
var origin := Vector2.ZERO
var position := Vector2.ZERO
var source := Vector2i.ZERO
var intent := ""
var dragged := false

func begin(index: int, at: Vector2, grid: PuzzleGrid, state: PuzzleState) -> void:
	if finger != -1:
		return
	finger = index
	origin = at
	position = at
	source = grid.world_to_cell(at)
	dragged = false
	intent = "walk"
	if source == state.player:
		intent = "throw"
	elif state.statues.has(source) or state.wet.has(source):
		intent = "suck"

func move(index: int, at: Vector2) -> void:
	if finger != index:
		return
	position = at
	dragged = dragged or origin.distance_to(at) >= DRAG_DISTANCE

func finish(index: int, at: Vector2, canceled: bool = false) -> Dictionary:
	if index != finger or finger == -1:
		return {}
	move(index, at)
	var result := {"kind": intent if dragged else "walk", "source": source, "position": at}
	if canceled or (dragged and intent == "walk"):
		result = {}
	clear()
	return result

func clear() -> void:
	finger = -1
	intent = ""
	dragged = false
