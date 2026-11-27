class_name InkGesture
extends RefCounted

## Reiner Gestenerkenner. Ein Tap wird nie zu Wurf oder Saugen.
##
## Die Absicht (laufen / werfen / saugen) hängt davon ab, WO die Geste beginnt
## — und damit vom Spielzustand. Läuft gerade eine Animation, wird die Geste
## erst klassifiziert, sobald der Zustand feststeht (`classify`), bzw. beim
## Ausführen der vorgemerkten Eingabe (`resolve`). So geht keine Eingabe
## verloren und keine wird gegen einen veralteten Zustand gedeutet.

const DRAG_DISTANCE := 24.0

var finger := -1
var origin := Vector2.ZERO
var position := Vector2.ZERO
var source := Vector2i.ZERO
var intent := ""   # "" = noch nicht klassifiziert
var dragged := false

func begin(index: int, at: Vector2) -> void:
	if finger != -1:
		return
	finger = index
	origin = at
	position = at
	dragged = false
	intent = ""

## Legt Quelle und Absicht fest (einmalig, sobald der Zustand feststeht).
func classify(grid: PuzzleGrid, state: PuzzleState) -> void:
	if finger == -1 or intent != "":
		return
	source = grid.world_to_cell(origin)
	intent = intent_for(source, state)

static func intent_for(cell: Vector2i, state: PuzzleState) -> String:
	if cell == state.player:
		return "throw"
	if state.statues.has(cell) or state.wet.has(cell):
		return "suck"
	return "walk"

func move(index: int, at: Vector2) -> void:
	if finger != index:
		return
	position = at
	dragged = dragged or origin.distance_to(at) >= DRAG_DISTANCE

## Beendet die Geste. Rückgabe: Rohdaten {"origin", "position", "dragged"}
## oder {} bei Abbruch / fremdem Finger.
func finish(index: int, at: Vector2, canceled: bool = false) -> Dictionary:
	if index != finger or finger == -1:
		return {}
	move(index, at)
	var raw := {"origin": origin, "position": at, "dragged": dragged}
	clear()
	return {} if canceled else raw

## Deutet Rohdaten gegen den aktuellen Zustand:
## {"kind": "walk"|"throw"|"suck", "source", "position"} oder {} (verworfen).
static func resolve(raw: Dictionary, grid: PuzzleGrid, state: PuzzleState) -> Dictionary:
	if raw.is_empty():
		return {}
	var src := grid.world_to_cell(raw["origin"])
	if not raw["dragged"]:
		return {"kind": "walk", "source": src, "position": raw["position"]}
	var kind := intent_for(src, state)
	if kind == "walk":
		return {}  # Wischen über das Feld ist keine Aktion
	return {"kind": kind, "source": src, "position": raw["position"]}

func clear() -> void:
	finger = -1
	intent = ""
	dragged = false
