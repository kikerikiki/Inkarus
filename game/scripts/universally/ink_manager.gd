extends Node

## Autoload "Ink": schmaler Signal-Hub für das Echo-Budget.
## Die Wahrheit über Zahlen und Regeln liegt in PuzzleState/PuzzleRules —
## hier läuft nur die Benachrichtigung für UI und Player-Visual
## (Pillar: das Budget wird am Player selbst angezeigt).

signal changed(spent: int, budget: int)

var spent: int = 0
var budget: int = 0

func set_budget(p_budget: int) -> void:
	budget = p_budget
	spent = 0
	changed.emit(spent, budget)

func report(p_spent: int) -> void:
	spent = p_spent
	changed.emit(spent, budget)
