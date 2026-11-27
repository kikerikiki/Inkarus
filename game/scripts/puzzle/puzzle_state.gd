class_name PuzzleState
extends RefCounted

## Kompletter dynamischer Levelzustand (Runde 3: volles Mechanik-Set).
## Alles, was sich zur Laufzeit ändert, steht hier — Reset heißt: neuen
## PuzzleState aus den Leveldaten bauen. Gespiegelt im Solver-Zustandstupel.

var player: Vector2i = Vector2i.ZERO
var statues: Dictionary = {}   # Vector2i -> true (trockene Statuen)
var wet: Dictionary = {}       # Vector2i -> Restaktionen (nasse Echos, D2)
var filled: Dictionary = {}    # Vector2i -> true (gefüllte Pfützen/Sand)
var blocks: Dictionary = {}    # Vector2i -> true (Schiebeblöcke 'B')
var boulders: Dictionary = {}  # Vector2i -> true (Boulder 'O')
var used: Dictionary = {}      # "x,y|tag" -> true (Einmal-Bits i/V/N/p/j)
var eaters: Array = []         # [[Vector2i, dir], ...]
var tick: int = 0              # Aktionszähler (Takt = tick % 2)
var spent: int = 0             # aktuell verbrauchtes Budget
var peak: int = 0              # höchster gleichzeitiger Verbrauch (Sterne)
var drop: bool = false         # Tintentropfen dieses Raums eingesammelt
var dead: bool = false
var cause: String = ""        # woran gestorben (nur Darstellung, nicht im Schlüssel)
var won: bool = false

static func used_key(cell: Vector2i, tag: String) -> String:
	return "%d,%d|%s" % [cell.x, cell.y, tag]

func clone() -> PuzzleState:
	var s := PuzzleState.new()
	s.player = player
	s.statues = statues.duplicate()
	s.wet = wet.duplicate()
	s.filled = filled.duplicate()
	s.blocks = blocks.duplicate()
	s.boulders = boulders.duplicate()
	s.used = used.duplicate()
	s.eaters = eaters.duplicate(true)
	s.tick = tick
	s.spent = spent
	s.peak = peak
	s.drop = drop
	s.dead = dead
	s.cause = cause
	s.won = won
	return s

## Deterministischer Schlüssel für Suche/Vergleich und den Paritätscheck.
## peak absichtlich nicht enthalten; vom Takt zählt nur die Parität.
func key() -> String:
	var st: Array = statues.keys()
	st.sort()
	var we: Array = []
	for c: Vector2i in wet:
		we.append("%s:%d" % [c, wet[c]])
	we.sort()
	var fi: Array = filled.keys()
	fi.sort()
	var bl: Array = blocks.keys()
	bl.sort()
	var bo: Array = boulders.keys()
	bo.sort()
	var us: Array = used.keys()
	us.sort()
	var ea: Array = []
	for e: Array in eaters:
		ea.append("%s:%d" % [e[0], e[1]])
	ea.sort()
	return "%s|%s|%s|%s|%s|%s|%s|%s|%d|%d|%d" % [
		player, st, we, fi, bl, bo, us, ea, tick % 2, spent, int(drop)]
