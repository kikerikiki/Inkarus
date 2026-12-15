class_name LevelInput
extends Node

## Eingabe und Gesten der Level-Szene (E4-Aufteilung).
## Tap läuft. Ziehen vom Ritter wirft. Ziehen vom Echo zum Ritter saugt.
## Keine Absicht wird aus der Reichweite des Zieles erraten.
##
## Input-Puffer (E3): Eine Eingabe, die während einer laufenden Animation
## fertig wird, wird vorgemerkt und direkt danach ausgeführt. Höchstens eine;
## die jüngste gewinnt.

var scene: PuzzleLevelScene
var gesture := InkGesture.new()
var _buffered: Dictionary = {}

func has_buffered() -> bool:
	return not _buffered.is_empty()

func clear() -> void:
	gesture.clear()
	_buffered = {}

## Von der Szene aufgerufen, sobald sie wieder Eingaben annimmt.
func on_idle() -> void:
	if gesture.finger != -1:
		gesture.classify(source_cell(gesture.origin, gesture.grab), scene.state)
		_preview()
	if _buffered.is_empty():
		return
	var raw := _buffered
	_buffered = {}
	_execute(raw)

# ---------------------------------------------------------------- Ereignisse

func _input(event: InputEvent) -> void:
	# Eine begonnene Geste endet auch über HUD-Controls oder außerhalb des Feldes.
	if gesture.finger == -1:
		return
	if event is InputEventScreenDrag and event.index == gesture.finger:
		gesture.move(event.index, scene.to_field(event.position))
		_preview()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and not event.pressed and event.index == gesture.finger:
		_release(event)
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		gesture.clear()
		if scene != null and scene.hud != null:
			scene.hud.clear_message()
			scene.redraw_board()

func _unhandled_input(event: InputEvent) -> void:
	if scene.state == null or scene.level_done:
		return
	if scene.hud != null and scene.hud.note_open():
		return   # Lauf Playtest: das Notizfeld schluckt jede Eingabe
	if scene.hud != null and (event is InputEventScreenTouch or event is InputEventScreenDrag):
		# Lauf N1: Heftseite offen oder Tipp auf dem Zettel: kein Zug, nichts im Raum rührt sich.
		if scene.hud.page_open() or (event.index != gesture.finger and scene.hud.page_blocks(event.position)):
			return
	if event is InputEventScreenTouch:
		if event.pressed:
			var at := scene.to_field(event.position)
			gesture.begin(event.index, at, scene.figure_at(at))
			if not scene.is_busy():
				gesture.classify(source_cell(gesture.origin, gesture.grab), scene.state)
		else:
			_release(event)
	elif event is InputEventScreenDrag:
		gesture.move(event.index, scene.to_field(event.position))
		_preview()
	elif event is InputEventKey and event.pressed and not event.echo:
		# Desktop-Zweitbelegung fürs Testen
		if event.is_action("move_left"):
			scene.act_step(-1)
		elif event.is_action("move_right"):
			scene.act_step(1)
		elif event.keycode == KEY_R:
			scene.restart_level()
		elif event.keycode == KEY_Z or event.keycode == KEY_BACKSPACE:
			scene.undo()

func _release(event: InputEventScreenTouch) -> void:
	var at := scene.to_field(event.position)
	var raw := gesture.finish(event.index, at, event.canceled)
	if not raw.is_empty():
		# Lauf R1, A16: Worüber losgelassen wurde, gilt jetzt, nicht erst, wenn
		# eine vorgemerkte Eingabe an die Reihe kommt (der Koi schwimmt weiter).
		raw["onto"] = scene.figure_at(at)
	scene.redraw_board()
	scene.hud.clear_message()
	if raw.is_empty():
		return
	if scene.is_busy():
		_buffered = raw
		scene.anim.hurry()
		return
	_execute(raw)

# ---------------------------------------------------------------- Zellen

## Lauf R1, A16: Die Zelle, aus der eine Geste kommt. Beginnt sie auf einer
## Figur, ist es die Zelle, in der diese Figur JETZT steht (ein Koi kann sie
## inzwischen weitergetragen haben), sonst die Zelle unter dem Punkt.
func source_cell(origin: Vector2, grab: Dictionary) -> Vector2i:
	var cell := _figure_cell(grab)
	return cell if cell.x >= 0 else scene.cell_under(origin)

## Die Zelle, auf der eine Geste endet. Wer zurückholt, meint Inky, wo er zu
## sehen ist. Werfen und Gehen meinen eine Zelle des Blatts; nur der Tipp auf ein
## Echo auf Koi oder Schiff meint das Echo, auch wenn es gerade schwimmt. (Ein
## Echo, das noch fällt, meint er nicht: Getippt ist die Zelle, die frei wird.)
func target_cell(kind: String, at: Vector2, onto: Dictionary) -> Vector2i:
	if kind == "suck" and onto.get("kind", "") == "inky":
		return scene.state.player
	if kind == "walk" and onto.get("kind", "") == "echo":
		var cell := _figure_cell(onto)
		if cell.x >= 0 and _carried(cell):
			return cell
	return scene.cell_under(at)

## Steht die Säule, zu der diese Zelle gehört, auf einem Koi oder Schiff?
func _carried(cell: Vector2i) -> bool:
	var at := cell
	while PuzzleRules.obj_at(scene.state, at) != "":
		at += Vector2i.DOWN
	return PuzzleRules.koi_at(scene.state, at) or scene.state.ships.has(at)

func _figure_cell(fig: Dictionary) -> Vector2i:
	match str(fig.get("kind", "")):
		"inky":
			return scene.state.player
		"echo":
			var node: Variant = fig["node"]
			if is_instance_valid(node):
				var cell: Vector2i = (node as Node).get_meta("cell", Vector2i(-1, -1))
				if scene.state.statues.has(cell) or scene.state.wet.has(cell):
					return cell
	return Vector2i(-1, -1)

# ---------------------------------------------------------------- Ausführung

## Tap auf eine Bildschirmposition (auch von Tests benutzt).
func tap(screen_pos: Vector2) -> void:
	var at := scene.to_field(screen_pos)
	var raw := {"origin": at, "position": at, "dragged": false, "onto": scene.figure_at(at)}
	if scene.is_busy():
		_buffered = raw
		scene.anim.hurry()
		return
	_execute(raw)

func _execute(raw: Dictionary) -> void:
	if scene.state == null or scene.level_done or scene.state.won or scene.state.dead:
		return
	var src := source_cell(raw["origin"], raw.get("grab", {}))
	var action := InkGesture.resolve(raw, src, scene.state)
	if action.is_empty():
		return
	var cell := target_cell(action["kind"], action["position"], raw.get("onto", {}))
	if not scene.grid.in_bounds(cell):
		if action["kind"] != "walk":
			scene.hud.message(Lang.t("MSG_CANCELLED"))
		return
	if action["kind"] == "walk":
		_walk(cell)
		return
	var source: Vector2i = action["source"]
	var reason := gesture_reason(action["kind"], source, cell)
	if reason != "":
		if action["kind"] == "suck" and PuzzleRules.is_old_echo(scene.data, scene.state, source) \
				and scene.old_echo_no(source):
			return
		scene.reject(cell, reason)
		return
	scene.hud.clear_message()
	if action["kind"] == "throw":
		scene.act_throw(cell)
	else:
		scene.act_suck(source)

func _walk(cell: Vector2i) -> void:
	var state := scene.state
	if cell == state.player:
		scene.hud.message(Lang.t("MSG_DRAG_TO_THROW"))
		return
	# Tap auf etwas Schiebbares (Block, Boulder, nasses Echo) heißt: hingehen
	# und einmal dagegen laufen.
	var kind := PuzzleRules.obj_at(state, cell)
	# Lauf T5: Ein Tipp auf ein altes Echo ist kein Zug: Inky schüttelt den Kopf.
	# (Auf eine trockene Statue hieße er „hinaufsteigen“; auf das alte Echo
	# nicht: Man steigt per Schritt hinauf oder per Tipp auf die Zelle darüber.)
	if kind == PuzzleRules.OLD and scene.old_echo_no(cell):
		return
	if kind == "b" or kind == "o" or kind == "w":
		_push(cell)
		return
	# Tap auf eine feste Statue heißt: hinaufsteigen, nie: einsaugen. Tap auf
	# Frosch, Schiff oder Koi heißt: auf die Zelle darüber (Lauf D, 2.3).
	cell = TapPath.tap_cell(scene.data, state, cell)
	if cell == state.player:
		scene.hud.message(Lang.t("MSG_DRAG_TO_THROW"))
		return
	# Ein Tipp ist ein Auftrag (Lauf D, Teil 2): kürzester Weg, kein Warten,
	# auch in den Tod.
	var moves := TapPath.find(scene.data, state, cell)
	if moves.is_empty():
		# Von unten daneben auf den Brocken wollen: hinauf geht es nicht.
		var side := cell.x - state.player.x
		if absi(side) == 1 and cell.y == state.player.y - 1 \
				and state.boulders.has(cell + Vector2i.DOWN):
			scene.slip(side)
			return
		scene.reject(cell, Lang.t("MSG_NO_PATH"))
		return
	scene.act_walk(moves)

func _push(cell: Vector2i) -> void:
	var state := scene.state
	var dir := signi(cell.x - state.player.x)
	var approach := cell - Vector2i(dir, 0)
	var moves: Array = []
	if dir == 0:
		scene.reject(cell, Lang.t("MSG_PUSH_SIDE"))
		return
	if approach != state.player:
		var way := TapPath.search(scene.data, state, approach)
		if way.is_empty():
			scene.reject(cell, Lang.t("MSG_NO_PATH"))
			return
		moves = way["moves"]
		if int(way["ghost"]) >= 0:
			# Der Weg endet vorher (Tod, Sturz, Flug): kein Schieben mehr.
			scene.act_walk(moves)
			return
		if state.boulders.has(cell):
			# Steht der Brocken nach dem Weg noch da und lässt sich nicht
			# schieben, rutscht Inky an ihm ab, statt nichts zu tun.
			var end := state.clone()
			for m: Array in moves:
				if m[0] == "m":
					PuzzleRules.apply_move(scene.data, end, m[1])
				else:
					PuzzleRules.apply_climb(scene.data, end, m[1])
			var here := end.boulders.has(cell) and end.player == approach
			if here and PuzzleRules.apply_move(scene.data, end, dir).is_empty() and not end.dead:
				scene.act_walk(moves, dir)
				return
	else:
		var probe := state.clone()
		if PuzzleRules.apply_move(scene.data, probe, dir).is_empty():
			if state.boulders.has(cell):
				scene.slip(dir)
				return
			scene.reject(cell, Lang.t("MSG_CANT_PUSH"))
			return
	moves.append(["m", dir])
	scene.act_walk(moves)

## Warum eine Wurf-/Sauggeste nicht geht — "" heißt: sie geht.
func gesture_reason(kind: String, source: Vector2i, target: Vector2i) -> String:
	var data := scene.data
	var state := scene.state
	if kind == "throw":
		if PuzzleRules.manhattan(state.player, target) > data.radius:
			return Lang.t("MSG_TOO_FAR")
		if not PuzzleRules.line_of_sight(data, state, state.player, target):
			return Lang.t("MSG_NO_SIGHT")
		if PuzzleRules.throw_outcome(data, state, target).is_empty():
			if target == state.player:
				return Lang.t("MSG_DRAG_AWAY")
			if PuzzleRules.is_solid(data, state, target) or PuzzleRules.obj_at(state, target) != "":
				return Lang.t("MSG_OCCUPIED")
			if data.at(target) == "E":
				return Lang.t("MSG_EXIT_FREE")
			if data.has_placement_points and data.at(target) != "o" and PuzzleRules.cell_at(data, state, target) != "~":
				return Lang.t("MSG_MARKED_ONLY")
			return Lang.t("MSG_NO_HOLD")
	else:
		if target != state.player:
			return Lang.t("MSG_DRAG_BACK")
		if PuzzleRules.is_old_echo(data, state, source):
			return Lang.t("MSG_ECHO_STAYS")
		if data.at(source) == "t":
			return Lang.t("MSG_ECHO_STUCK")
		if PuzzleRules.manhattan(state.player, source) > data.radius:
			return Lang.t("MSG_ECHO_FAR")
		if not PuzzleRules.line_of_sight(data, state, state.player, source):
			return Lang.t("MSG_NO_SIGHT")
		if not PuzzleRules.can_suck(data, state, source):
			return Lang.t("MSG_CANT_RECALL")
	return ""

## Live-Vorschau während des Ziehens (nur wenn der Zustand feststeht).
func _preview() -> void:
	if gesture.finger == -1 or not gesture.dragged or gesture.intent == "" \
			or gesture.intent == "walk" or scene.is_busy():
		return
	var target := target_cell(gesture.intent, gesture.position, scene.figure_at(gesture.position))
	var reason := Lang.t("MSG_RELEASE_CANCEL") if not scene.grid.in_bounds(target) \
		else gesture_reason(gesture.intent, gesture.source, target)
	var hint := Lang.t("MSG_RELEASE_THROW") if gesture.intent == "throw" else Lang.t("MSG_RELEASE_SUCK")
	if gesture.intent == "throw" and reason == "":
		# Die Vorschau sagt ehrlich, was passiert. Sie verhindert nichts.
		var outcome := EmberArt.throw_preview(scene.data, scene.state, target)
		# Lauf R1, A3: kein Hinweis auf das letzte Stück (die Karte kommt erst, wenn es geschieht)
		if not bool(outcome.get("dissolve", false)) and outcome.get("kind", "") == "lost":
			hint = Lang.t("MSG_ECHO_LOST")
	scene.hud.message(reason if reason != "" else hint, false)
	scene.redraw_board()
