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
## Rissige Wand (Lauf T3): je Stoß und je Sturz zerschlägt ein Brocken nur
## eine. Gilt nur innerhalb einer Aktion, gehört nicht zum Zustand.
var smashed: bool = false
## Zellen der Brocken, die in der laufenden Aktion schon eine rissige Wand
## zerschlagen haben (Lauf T7). Jede Aktion fängt leer an; nicht im Schlüssel.
var smashers: Dictionary = {}
## So viele Zellen fiel das letzte Objekt (PuzzleRules.drop_object). Nur während
## einer Aktion, nicht im Schlüssel (Lauf R1, A9).
var fell: int = 0
## Waagschalen, solange etwas fällt (PuzzleRules.drop_object); sonst leer. Nicht
## im Schlüssel (Lauf R1, B5).
var pans: Array[Vector2i] = []
var eaters: Array = []         # [[Vector2i, dir], ...]
var ships: Dictionary = {}     # Vector2i -> true (Papierschiff 'b', Wasserzelle)
var koi: Array = []            # [[Vector2i, dir], ...] nach (y, x) sortiert
var bamboo: Dictionary = {}    # Spross-Zelle -> Höhe (nur Höhen > 0)
var strokes: Dictionary = {}   # Pinsel-Echo-Zelle -> Array[Vector2i] Strichzellen
var awake: Dictionary = {}     # Spross-Zelle -> true (wacher Bambus)
## Welt 4 (Lauf T1). `rn`: Der Raum hat `rain` oder `dark`, nur dann stehen
## die vier Werte im Schlüssel. -1 / -99 / -1 heißt: gibt es hier nicht.
var rn: bool = false
var rain_inky: int = -1        # Inkys Regenzähler
var cloud_x: int = -99         # Spalte der Wolkenmitte
var dark: Dictionary = {}      # Vector2i -> true (dunkle Zellen)
var dark_t: int = -1           # Aktionen seit dem letzten Schritt der Dunkelheit
## Art der laufenden Aktion ("m", "c", "t", "s"). Nur während einer Aktion von
## Belang (Lauf T2: Wolke zieht nur beim Gehen, Zähler nach dem Wurf); nicht im
## Schlüssel, jede Aktion setzt ihn neu.
var act: String = ""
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
	s.ships = ships.duplicate()
	s.koi = koi.duplicate(true)
	s.bamboo = bamboo.duplicate()
	s.strokes = strokes.duplicate(true)
	s.awake = awake.duplicate()
	s.rn = rn
	s.rain_inky = rain_inky
	s.cloud_x = cloud_x
	s.dark = dark.duplicate()
	s.dark_t = dark_t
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
	var base := "%s|%s|%s|%s|%s|%s|%s|%s|%d|%d|%d" % [
		player, st, we, fi, bl, bo, us, ea, tick % 2, spent, int(drop)]
	# Räume ohne Schiff, Koi, Bambus und Strich behalten den alten Schlüssel
	# (und die Wegsuche ihre Geschwindigkeit).
	if ships.is_empty() and koi.is_empty() and bamboo.is_empty() and strokes.is_empty() \
			and awake.is_empty():
		return base + _rn_key()
	var sh: Array = ships.keys()
	sh.sort()
	var ko: Array = []
	for k: Array in koi:
		ko.append("%s:%d" % [k[0], k[1]])
	ko.sort()
	var ba: Array = []
	for c: Vector2i in bamboo:
		ba.append("%s:%d" % [c, bamboo[c]])
	ba.sort()
	var sk: Array = []
	for c: Vector2i in strokes:
		sk.append("%s>%s" % [c, strokes[c]])
	sk.sort()
	var aw: Array = awake.keys()
	aw.sort()
	return "%s|%s|%s|%s|%s|%s" % [base, sh, ko, ba, sk, aw] + _rn_key()

## Zusatz für Räume mit Regen oder Dunkelheit (sonst leer).
func _rn_key() -> String:
	if not rn:
		return ""
	var da: Array = dark.keys()
	da.sort()
	return "|R%d|%d|%s|%d" % [rain_inky, cloud_x, da, dark_t]
