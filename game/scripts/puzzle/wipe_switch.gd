class_name WipeSwitch
extends InkWipe

## Raumwechsel mit der Animation der Welt, deren Optik der Raum trägt (Lauf N14, Strang C, für das Bonuslevel
## von Welt 5, dessen Räume `# skin: n` haben). Hält je Optik einen eigenen Wischer (Tinte, Rolle, Falten,
## Regenvorhang) und gibt jeden Aufruf an den Wischer des gezeigten Raums weiter: Zudecken mit dem Wischer des
## Raums, den man verlässt, Aufgehen mit dem des Raums, den man betritt. Wechselt die Welt dabei, wird der erste
## Wischer unter der Decke abgebrochen und der zweite beginnt geschlossen: Die Welt darf an der Stelle sichtbar
## springen. Levels ohne `skin` bekommen keinen WipeSwitch und laufen wie bisher.

var scene: PuzzleLevelScene
## Wischer der eigenen Welt des Levels (schon gebaut, hängt nicht unter diesem Knoten).
var own: InkWipe
var own_world := 0
var _wipes := {}        # Optik (Welt 1..5) -> InkWipe
var _cur: InkWipe

func _ready() -> void:
	layer = 60

## Optik (Welt) des gezeigten Raums.
func look_of(room: RoomView) -> int:
	if room == null or room.data == null or room.data.skin <= 0:
		return own_world
	return room.data.skin

func wipe_for(world: int) -> InkWipe:
	if world == own_world:
		return own
	if not _wipes.has(world):
		var w := make_wipe(WorldTheme.for_level("w%02d_01" % world), scene, world)
		w.name = "Wipe%d" % world
		scene.add_child(w)
		_wipes[world] = w
	return _wipes[world]

## Der Wischer, den das Thema der Welt verlangt (wie im Level selbst).
static func make_wipe(theme: WorldTheme, p_scene: PuzzleLevelScene, world: int) -> InkWipe:
	var w: InkWipe
	if theme.scroll_wipe:
		w = ScrollWipe.new()
		(w as ScrollWipe).scene = p_scene
	elif theme.rain_wipe:
		w = RainWipe.new()
	elif theme.fold_wipe:
		w = FoldWipe.new()
		(w as FoldWipe).scene = p_scene
	else:
		w = InkWipe.new()
	w.ink_world = world
	return w

## Alle Wischer dieses Levels (Tests).
func all_wipes() -> Array[InkWipe]:
	var a: Array[InkWipe] = [own]
	for k: int in _wipes:
		a.append(_wipes[k])
	return a

## Der Wischer, der gerade zugedeckt hat oder aufgeht (Tests).
func current() -> InkWipe:
	return _cur

func is_running() -> bool:
	for w in all_wipes():
		if w.is_running():
			return true
	return false

func lead() -> float:
	return wipe_for(look_of(scene.current_room())).lead()

func cover(tw: Tween) -> void:
	var w := wipe_for(look_of(scene.current_room()))
	if _cur != null and _cur != w:
		_cur._stop()
	_cur = w
	w.cover(tw)

func reveal() -> void:
	var w := wipe_for(look_of(scene.current_room()))
	if _cur != null and _cur != w:
		_cur._stop()
	_cur = w
	w.reveal()

func abort_cover() -> void:
	if _cur != null:
		_cur.abort_cover()
