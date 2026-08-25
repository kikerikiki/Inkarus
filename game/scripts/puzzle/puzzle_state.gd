class_name PuzzleState
extends RefCounted

## Kompletter dynamischer Levelzustand. Alles, was sich zur Laufzeit ändert,
## steht hier — Reset heißt: neuen PuzzleState aus den Leveldaten bauen.

var player: Vector2i = Vector2i.ZERO
var statues: Dictionary = {}   # Vector2i -> true
var filled: Dictionary = {}    # Vector2i -> true (gefüllte Pfützen)
var spent: int = 0             # aktuell verbrauchtes Budget (Statuen + Opfer)
var peak: int = 0              # höchster gleichzeitiger Verbrauch (für Sterne)
var dead: bool = false
var won: bool = false

func clone() -> PuzzleState:
	var s := PuzzleState.new()
	s.player = player
	s.statues = statues.duplicate()
	s.filled = filled.duplicate()
	s.spent = spent
	s.peak = peak
	s.dead = dead
	s.won = won
	return s

## Deterministischer Schlüssel für Suche/Vergleich (peak absichtlich nicht Teil
## des Schlüssels für Pathfinding — reine Bewegung ändert ihn nie).
func key() -> String:
	var st: Array = statues.keys()
	st.sort()
	var fi: Array = filled.keys()
	fi.sort()
	return "%s|%s|%s|%d" % [player, st, fi, spent]
