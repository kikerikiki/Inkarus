class_name KoiCatch
extends RefCounted

## Lauf N5, K (1.9): Wo fängt ein Koi ein geworfenes Echo? Der Solver ist maßgeblich
## (_koi_land in tools/solver/solver.py): Ein Echo, das beim Wurf in der Spalte eines Koi
## liegen bleibt, liegt auf ihm (oder auf der Säule über ihm), bevor er schwimmt.
## Das FANGFELD ist die Zelle des Koi in diesem Augenblick (offenes Wasser); das Echo
## liegt eine Zelle darüber (oder oben auf der Säule). Danach schwimmt der Koi und trägt es.
## Kein Eingriff in die Regeln: Das hier liest nur, was PuzzleRules.throw_preview sagt.

const NONE := Vector2i(-1, -1)

## Das Fangfeld für ein Echo, das bei `rest` liegen bleibt (NONE = liegt auf keinem Koi).
static func field_of(s: PuzzleState, rest: Vector2i) -> Vector2i:
	if s.koi.is_empty():
		return NONE
	var below := rest + Vector2i.DOWN
	while PuzzleRules.obj_at(s, below) != "":
		below += Vector2i.DOWN
	return below if PuzzleRules.koi_at(s, below) else NONE

## Das Fangfeld eines Wurfs auf `t` (ohne Wind, wie die Vorschau). NONE: der Wurf ist
## ungültig, fällt nicht auf einen Koi oder endet nicht als liegendes Echo.
static func field(data: PuzzleLevelData, s: PuzzleState, t: Vector2i) -> Vector2i:
	if s.koi.is_empty():
		return NONE
	var out := PuzzleRules.throw_preview(data, s, t)
	if out.is_empty() or out.get("kind", "") != "rest":
		return NONE
	return field_of(s, out["cell"])

## Alle Zellen, auf die ein Wurf ein Fangfeld hat: Fangfeld -> Liste der Ziele.
static func catch_targets(data: PuzzleLevelData, s: PuzzleState) -> Dictionary:
	var res: Dictionary = {}
	if s.koi.is_empty():
		return res
	for y in data.rows:
		for x in data.cols:
			var f := field(data, s, Vector2i(x, y))
			if f != NONE:
				if not res.has(f):
					res[f] = []
				res[f].append(Vector2i(x, y))
	return res
