class_name MarkSpot
extends RefCounted

## Lauf S2, B3: Lage eines Schildchens über einem nassen Echo (gehört zu `Drops` in
## EchoSprite, gewählt von MarkPlace). Alle Maße relativ zur Standardlage (Spitze und
## Mitte des Schildchens), im Raum des Drops-Nodes. `where` ist MarkPlace.Where.
var tip := Vector2.ZERO
var body := Vector2.ZERO
var goal_tip := Vector2.ZERO
var goal_body := Vector2.ZERO
var where := 0
var better := 0.0
var last_frame := -100
## Kosten der Lagen im letzten Bild (zur Fehlersuche in Tests).
var costs: Array[float] = []

func copy() -> MarkSpot:
	var s := MarkSpot.new()
	s.tip = tip
	s.body = body
	s.goal_tip = goal_tip
	s.goal_body = goal_body
	s.where = where
	return s
