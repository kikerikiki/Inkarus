class_name StuckCheck
extends RefCounted

## Lauf R1, B7: Geht im jetzigen Zustand noch ein Zug? Liest nur aus den Regeln
## ab (PuzzleRules), ändert sie nicht und den Zustand nicht (alles auf Kopien).
##
## Ein Zug ist eine Regelaktion, die die Regeln annehmen:
##   Schritt nach links oder rechts, Leiter hinauf oder hinab, Werfen auf ein
##   gültiges Ziel, Zurückholen eines Echos.
## Nicht dazu zählen
##   - Warten: Takt (Koi, Schere, Regen, Glut) ist keine eigene Aktion;
##   - ein Schritt gegen die Wand, auf einen Brocken oder ins Leere (die Regeln
##     geben dann kein Ereignis zurück);
##   - eine Aktion, nach der Inky tot ist (auch das letzte Stück ohne Tinte und
##     jeder Schritt in Tödliches): Sie führt nur zum Neustart des Raums.
## Ein Sieg zählt als Zug.
##
## Der Test läuft auf einer Kopie je Aktion und hört beim ersten Zug auf; nur
## wer wirklich festsitzt, bezahlt für alle Aktionen (rund 100 Würfe).

static func has_move(data: PuzzleLevelData, s: PuzzleState) -> bool:
	if s == null or s.dead or s.won:
		return true
	for dx in [-1, 1]:
		if _works(PuzzleRules.apply_move, data, s, dx):
			return true
	for dy in [-1, 1]:
		if _works(PuzzleRules.apply_climb, data, s, dy):
			return true
	var echoes: Array = []
	for cell: Vector2i in s.statues:
		echoes.append(cell)
	for cell: Vector2i in s.wet:
		if not echoes.has(cell):
			echoes.append(cell)
	for cell: Vector2i in echoes:
		if PuzzleRules.can_suck(data, s, cell) and _works(PuzzleRules.apply_suck, data, s, cell):
			return true
	for cell: Vector2i in PuzzleRules.valid_throw_targets(data, s):
		if _works(PuzzleRules.apply_throw, data, s, cell):
			return true
	return false

static func _works(action: Callable, data: PuzzleLevelData, s: PuzzleState, arg: Variant) -> bool:
	var c := s.clone()
	var events: Array = action.call(data, c, arg)
	return not events.is_empty() and not c.dead
