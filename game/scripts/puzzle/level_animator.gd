class_name LevelAnimator
extends Node

## Spielt die Ereignisliste der Regeln als Tweens ab (E4-Aufteilung) und
## besitzt alle Aktions-Tweens. Rein kosmetisch: Der Regelzustand steht schon
## fest, bevor hier irgendetwas läuft — ein Abbruch (Reset, Undo) muss nur
## Tweens und Effekte wegräumen.
##
## Feel (E3): Laufwege beschleunigen leicht, Landungen stauchen, Echos federn
## beim Aufsetzen nach. Wartet eine vorgemerkte Eingabe, läuft der Rest der
## Animation schneller (`hurry`).

const BLOB_TEX := "res://textures/quirks/ink.png"
const TARGET_TEX := "res://textures/quirks/circle_01.png"  # Saug-Partikel

const STEP_TIME := 0.09
const STEP_TIME_MIN := 0.058
const STEP_ACCEL := 0.007      # pro weiterem Schritt eines Laufwegs
const HURRY_SCALE := 1.7
const CAMERA_TIME := 0.35

var scene: PuzzleLevelScene
## Generation: Jeder Abbruch erhöht sie; laufende Coroutinen prüfen sie nach
## jedem await und geben auf.
var run_id := 0
var _tweens: Array[Tween] = []
var _speed := 1.0
var _streak := 0

static var _blob_cache: Texture2D
static func _blob_tex() -> Texture2D:
	if _blob_cache == null:
		_blob_cache = load(BLOB_TEX)
	return _blob_cache

# ---------------------------------------------------------------- Verwaltung

## Bricht alles Laufende ab: Tweens, Effekte, wartende Coroutinen.
func cancel() -> void:
	run_id += 1
	for tween in _tweens:
		if tween.is_valid():
			tween.kill()
			# Wartende Aktionen aufwecken, damit ihr Generations-Check sie freigibt.
			tween.finished.emit()
	_tweens.clear()
	_speed = 1.0
	_streak = 0
	for effect in scene.effects.get_children():
		effect.queue_free()

## Eine Eingabe wartet: den Rest zügig zu Ende spielen.
func hurry() -> void:
	_speed = HURRY_SCALE
	for tween in _tweens:
		if tween.is_valid():
			tween.set_speed_scale(_speed)

func relax() -> void:
	_speed = 1.0
	_streak = 0

func tween() -> Tween:
	_tweens = _tweens.filter(func(t: Tween) -> bool: return t.is_valid())
	var tw := create_tween()
	tw.set_speed_scale(_speed)
	_tweens.append(tw)
	return tw

func _wait(seconds: float) -> void:
	var tw := tween()
	tw.tween_interval(seconds)
	await tw.finished

# ---------------------------------------------------------------- Ereignisse

## Spielt die Liste sequenziell. Rückgabe: das "win"-Ereignis ({} = keins).
func play(events: Array) -> Dictionary:
	var my_run := run_id
	var won: Dictionary = {}
	for e: Dictionary in events:
		if my_run != run_id:
			return {}
		var type: String = e["t"]
		if type != "step":
			_streak = 0
		SoundBank.event(type)
		match type:
			"face":
				scene.set_facing(e["dir"])
			"step":
				scene.play_anim("run")
				await _player_to(e["to"], maxf(STEP_TIME_MIN, STEP_TIME - STEP_ACCEL * _streak))
				_streak += 1
			"step_up":
				scene.play_anim("jump")
				await _climb(e["to"])
			"climb":
				scene.play_anim("jump")
				await _player_to(e["to"], 0.11)
			"teleport":
				scene.player_node.position = scene.cell_pos(e["to"])
				await _wait(0.06)
			"fall":
				scene.play_anim("fall")
				var cells: int = e["to"].y - e["from"].y
				await _player_to(e["to"], clampf(0.055 * maxi(cells, 1), 0.05, 0.3),
					Tween.TRANS_QUAD, Tween.EASE_IN)
				if my_run != run_id:
					return {}
				scene.play_anim("land")
				_land_squash(cells)
			"throw":
				await _throw(e["from"], e["to"])
			"echo_fall":
				await _echo_fall(e["from"], e["to"])
			"statue":
				scene.sync_objects()
				await _wait(0.05)
			"fill":
				var at: Vector2i = e["at"]
				var puddle := scene.current_room().puddle_at(at)
				if puddle != null:
					# Aufschlagstelle: leicht zur Herkunftsseite versetzt
					var from_cell: Vector2i = e.get("from", at)
					var impact := 0.5 + clampf(float(from_cell.x - at.x), -1.0, 1.0) * 0.25
					puddle.fill_animated(impact)
				scene.sync_board()
				await _wait(0.25)
			"suck":
				scene.current_room().take_echo(e["from"])
				await _suck(e["from"])
				if my_run != run_id:
					return {}
				scene.update_budget_ui()
			"ink_pickup", "ink_drain":
				scene.update_budget_ui()
			"drop":
				scene.on_drop_collected()
			"echo_lost":
				_echo_lost(e["at"], str(e.get("why", "")))
				await _wait(0.12)
			"death":
				await _death(str(e.get("cause", "")))
				return {}
			"win":
				won = e
			_:
				pass  # obj_fall/obj_gone/eaten/... deckt der Objekt-Resync ab
		if my_run != run_id:
			return {}
		scene.sync_board()
	return won

func _player_to(cell: Vector2i, dur: float, trans := Tween.TRANS_LINEAR,
		ease := Tween.EASE_IN_OUT) -> void:
	var tw := tween()
	tw.tween_property(scene.player_node, "position", scene.cell_pos(cell), dur) \
		.set_trans(trans).set_ease(ease)
	await tw.finished

## Eine Stufe hinauf (Runde 5, F3). Keine Diagonale mehr: Inky greift an die
## Kante, zieht sich hoch und richtet sich oben auf. Auf ein eigenes Echo
## fließt er als Tintenstrang hinauf — es ist ein Teil von ihm. Höchstens
## 0.25 s; die Regeln stehen längst fest, der Input-Puffer gilt weiter.
const CLIMB_TIME := 0.23

func _climb(to: Vector2i) -> void:
	var my_run := run_id
	var node := scene.player_node
	var spr := scene.player_sprite
	var start := node.position
	var end := scene.cell_pos(to)
	var dir := signf(end.x - start.x)
	var cs := PuzzleGrid.CELL_SIZE
	var base := scene.player_scale
	var sx := signf(spr.scale.x) if spr.scale.x != 0.0 else 1.0
	var below := to + Vector2i(0, 1)
	var on_echo: bool = scene.state != null \
		and (scene.state.statues.has(below) or scene.state.wet.has(below))
	var tw := tween()
	if on_echo:
		# zerfließen, an der Tinte hinauf, oben wieder formen
		var trail := _make_trail(Color(Skins.color(), 0.55), 0.06, 0.12)
		node.add_child(trail)
		tw.tween_property(spr, "scale", Vector2(absf(base.x) * 0.5 * sx, absf(base.y) * 1.3), 0.06)
		tw.parallel().tween_property(node, "position", start + Vector2(dir * cs * 0.3, -cs * 0.25), 0.06)
		tw.tween_property(node, "position", Vector2(start.x + dir * cs * 0.55, end.y), 0.09) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(node, "position", end, 0.06)
		tw.parallel().tween_property(spr, "scale", Vector2(absf(base.x) * sx, absf(base.y)), 0.08) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await tw.finished
		if is_instance_valid(trail):
			_release_trail(trail)
	else:
		# greifen: an die Wand, Arme nach oben (strecken)
		tw.tween_property(node, "position", start + Vector2(dir * cs * 0.2, 0), 0.05)
		tw.parallel().tween_property(spr, "scale", Vector2(absf(base.x) * 0.9 * sx, absf(base.y) * 1.2), 0.05)
		# hochziehen: senkrecht an der Kante entlang, kurz gestaucht
		tw.tween_property(node, "position", Vector2(start.x + dir * cs * 0.3, end.y + cs * 0.12), 0.1) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(spr, "scale", Vector2(absf(base.x) * 1.08 * sx, absf(base.y) * 0.82), 0.1)
		# aufrichten: auf die Fläche, zurück in die Form
		tw.tween_property(node, "position", end, 0.08) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(spr, "scale", Vector2(absf(base.x) * sx, absf(base.y)), 0.08) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await tw.finished
	if my_run != run_id:
		return
	node.position = end

## Zu hoch: Inky streckt sich an der Wand und gibt auf. Reine Geste, keine
## Aktion.
func strain(dir: int) -> void:
	var spr := scene.player_sprite
	var base := scene.player_scale
	scene.set_facing(dir)
	var sx := signf(spr.scale.x) if spr.scale.x != 0.0 else 1.0
	var tw := tween()
	tw.tween_property(spr, "scale", Vector2(absf(base.x) * 0.88 * sx, absf(base.y) * 1.24), 0.08)
	tw.tween_property(spr, "scale", Vector2(absf(base.x) * 1.06 * sx, absf(base.y) * 0.9), 0.07)
	tw.tween_property(spr, "scale", Vector2(absf(base.x) * sx, absf(base.y)), 0.08) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Landung: kurz stauchen, zurückfedern. Tiefe Fälle stauchen stärker.
## Läuft nebenher und hält die nächste Aktion nicht auf.
func _land_squash(cells: int) -> void:
	var spr := scene.player_sprite
	var base := absf(scene.player_scale.y)
	var amount := clampf(0.10 + 0.04 * float(cells), 0.10, 0.26)
	var tw := tween()
	tw.tween_property(spr, "scale:y", base * (1.0 - amount), 0.045)
	tw.tween_property(spr, "scale:y", base, 0.11) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _throw(from: Vector2i, to: Vector2i) -> void:
	var my_run := run_id
	# Pillar: Das Echo entsteht sichtbar aus dem Player heraus. Inky schaut in
	# Wurfrichtung, staucht kurz, der Tintenbogen fliegt zum Ziel.
	if to.x != from.x:
		scene.set_facing(1 if to.x > from.x else -1)
	scene.update_budget_ui()
	var spr := scene.player_sprite
	var base := absf(scene.player_scale.y)
	var squash := tween()
	squash.tween_property(spr, "scale:y", base * 0.85, 0.06)
	squash.tween_property(spr, "scale:y", base, 0.08)
	var blob := _make_blob()
	scene.effects.add_child(blob)
	var trail := _make_trail(Color(Skins.color(), 0.6), 0.05, 0.1)
	blob.add_child(trail)
	var a := scene.cell_pos(from)
	var b := scene.cell_pos(to)
	var mid := (a + b) * 0.5 + Vector2(0, -PuzzleGrid.CELL_SIZE * 1.2)
	var fly := func(t: float) -> void:
		blob.position = a.lerp(mid, t).lerp(mid.lerp(b, t), t)
	var tw := tween()
	tw.tween_method(fly, 0.0, 1.0, 0.2)
	await tw.finished
	if my_run != run_id:
		return
	_release_trail(trail)
	blob.queue_free()

func _echo_fall(from: Vector2i, to: Vector2i) -> void:
	var my_run := run_id
	var blob := _make_blob()
	blob.position = scene.cell_pos(from)
	scene.effects.add_child(blob)
	var cells := to.y - from.y
	var tw := tween()
	tw.tween_property(blob, "position", scene.cell_pos(to), clampf(0.045 * cells, 0.04, 0.25)) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	if my_run != run_id:
		return
	blob.queue_free()

## Pillar: sichtbarer Tintenstrom vom Echo zurück in den Player. Der
## Objekt-Node selbst verschwindet über den Resync; hier fliegt ein
## Geist-Klecks mit Trail zum Player.
func _suck(from: Vector2i) -> void:
	var my_run := run_id
	var ghost := _stream_to_player(scene.cell_pos(from), 0.18)
	await ghost.finished
	if my_run != run_id:
		return

func _stream_to_player(from_pos: Vector2, dur: float) -> Tween:
	var ghost := _make_blob()
	ghost.position = from_pos
	scene.effects.add_child(ghost)
	var trail := _make_trail(Color(Skins.color(), 0.55), 0.03, 0.06, load(TARGET_TEX))
	ghost.add_child(trail)
	var tw := tween()
	tw.set_parallel(true)
	tw.tween_property(ghost, "position", scene.player_node.position, dur) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(ghost, "modulate:a", 0.3, dur)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(ghost):
			_release_trail(trail)
			ghost.queue_free())
	return tw

## Todes-Animationen (Runde 6, R1/R2). Jede Todesart hat ihre eigene, kurze,
## lesbare Bewegung; danach setzt der Raum sofort zurück. Eigene Animation
## haben die Arten, die im Spiel vorkommen: Pfütze, Radiergummi, Dornen,
## Presse, Abgrund und Auflösen. Alles andere zeigt die allgemeine.
const DEATH_OWN := ["puddle", "eraser", "spikes", "press", "abyss", "dissolve"]

func _death(cause: String = "") -> void:
	var my_run := run_id
	var spr := scene.player_sprite
	var node := scene.player_node
	var base := scene.player_scale
	var sx := signf(spr.scale.x) if spr.scale.x != 0.0 else 1.0
	var cs := PuzzleGrid.CELL_SIZE
	scene.stop_tremble()
	var tw := tween()
	match cause:
		"puddle":
			# In der Pfütze zerfließen: Inky sinkt ein, wird breit und blau.
			tw.tween_property(spr, "scale", Vector2(absf(base.x) * 1.7 * sx, absf(base.y) * 0.12), 0.32) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(node, "position:y", node.position.y + cs * 0.38, 0.32)
			tw.parallel().tween_property(spr, "modulate", Color(0.45, 0.62, 0.9, 0.0), 0.36)
			_ring(node.position + Vector2(0, cs * 0.3), Color(0.45, 0.62, 0.78), 0.34)
		"eraser":
			# Ausradiert: Strich für Strich weg, es bleiben Krümel.
			for i in 3:
				tw.tween_property(node, "position:x", node.position.x + (6.0 if i % 2 == 0 else -6.0), 0.05)
				tw.parallel().tween_property(spr, "modulate:a", maxf(0.0, spr.modulate.a * (0.6 - 0.25 * float(i))), 0.05)
			tw.tween_property(spr, "modulate:a", 0.0, 0.08)
			_burst(node.position, Color(0.75, 0.72, 0.68), 9, cs * 0.35, 0.3, 3.0)
		"spikes":
			# An Dornen zerplatzen: kurz prall, dann Tropfen in alle Richtungen.
			tw.tween_property(spr, "scale", Vector2(absf(base.x) * 1.3 * sx, absf(base.y) * 1.3), 0.07)
			tw.tween_property(spr, "modulate:a", 0.0, 0.04)
			tw.tween_callback(func() -> void:
				_burst(node.position, Skins.color(), 12, cs * 0.75, 0.3, 5.0))
			tw.tween_interval(0.24)
		"press":
			# Gestampft: platt auf den Boden der Zelle, ein Fleck bleibt.
			tw.tween_property(spr, "scale", Vector2(absf(base.x) * 1.6 * sx, absf(base.y) * 0.08), 0.06)
			tw.parallel().tween_property(node, "position:y", node.position.y + cs * 0.42, 0.06)
			tw.tween_interval(0.16)
			tw.tween_property(spr, "modulate:a", 0.0, 0.12)
		"abyss":
			# Aus dem Raum gefallen: kleiner werden und nach unten verschwinden.
			scene.play_anim("fall")
			tw.tween_property(node, "position:y", node.position.y + cs * 1.6, 0.3) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(spr, "scale", Vector2(absf(base.x) * 0.5 * sx, absf(base.y) * 0.5), 0.3)
			tw.parallel().tween_property(spr, "modulate:a", 0.0, 0.3)
		"dissolve":
			# Alles hergegeben: Inky hält einen Atemzug still, dann löst er
			# sich von oben nach unten in Tropfen auf, die aufsteigen und
			# verblassen. Zurück bleibt ein blasser Umriss, der nachgibt.
			tw.tween_property(spr, "modulate:a", 0.5, 0.08)
			tw.tween_interval(0.1)
			tw.tween_callback(func() -> void:
				_rise(node.position, Skins.color(), 16, cs))
			tw.tween_property(spr, "scale", Vector2(absf(base.x) * 0.82 * sx, absf(base.y) * 1.12), 0.2)
			tw.parallel().tween_property(spr, "modulate:a", 0.12, 0.2)
			tw.tween_property(spr, "scale", Vector2(absf(base.x) * 0.5 * sx, absf(base.y) * 0.2), 0.22) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(node, "position:y", node.position.y + cs * 0.36, 0.22)
			tw.parallel().tween_property(spr, "modulate:a", 0.0, 0.22)
		_:
			scene.play_anim("death")
			tw.tween_property(spr, "modulate", Color(1, 0.3, 0.3, 0.6), 0.25)
	last_death = cause
	await tw.finished
	if my_run != run_id:
		return
	# Sofortiger Raum-Reset — kein Game-Over-Screen, kein Szenenreload.
	scene.on_death()

## Zuletzt gespielte Todesart (für den death_test).
var last_death := ""

## Ein Echo geht verloren (R3): es verpufft dort, wo es verschwindet.
func _echo_lost(cell: Vector2i, why: String) -> void:
	var at := scene.cell_pos(cell)
	var col := Color(0.75, 0.72, 0.68) if why == "eraser" else Skins.color()
	_burst(at, col, 7, PuzzleGrid.CELL_SIZE * 0.45, 0.26, 3.5)
	_cross(at)

func _dot(at: Vector2, col: Color, r: float) -> Node2D:
	var d := InkDot.new()
	d.color = col
	d.radius = r
	d.position = at
	d.z_index = 25
	scene.effects.add_child(d)
	return d

## Tropfen fliegen vom Punkt weg und verblassen.
func _burst(at: Vector2, col: Color, count: int, reach: float, dur: float, r: float) -> void:
	for i in count:
		var ang := TAU * float(i) / float(count) + 0.3
		var d := _dot(at, col, r * (0.7 + 0.6 * WallPainter._h01(i, count, 3)))
		var tw := d.create_tween().set_parallel(true)
		tw.tween_property(d, "position", at + Vector2.from_angle(ang) * reach * (0.6 + 0.4 * WallPainter._h01(i, 7, count)), dur) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(d, "modulate:a", 0.0, dur)
		tw.chain().tween_callback(d.queue_free)

## Tropfen steigen aus Inkys Umriss auf (Auflösen).
func _rise(at: Vector2, col: Color, count: int, cs: float) -> void:
	for i in count:
		var off := Vector2((WallPainter._h01(i, 5, 11) - 0.5) * cs * 0.5,
			(WallPainter._h01(i, 9, 13) - 0.6) * cs * 0.7)
		var d := _dot(at + off, col, 2.5 + 2.5 * WallPainter._h01(i, 2, 17))
		d.modulate.a = 0.85
		var tw := d.create_tween().set_parallel(true)
		var delay := 0.02 * float(i)
		tw.tween_property(d, "position:y", d.position.y - cs * (0.5 + 0.6 * WallPainter._h01(i, 3, 19)), 0.5).set_delay(delay)
		tw.tween_property(d, "position:x", d.position.x + (WallPainter._h01(i, 4, 23) - 0.5) * 18.0, 0.5).set_delay(delay)
		tw.tween_property(d, "modulate:a", 0.0, 0.42).set_delay(delay + 0.08)
		tw.chain().tween_callback(d.queue_free)

func _ring(at: Vector2, col: Color, dur: float) -> void:
	var ring := InkDot.new()
	ring.color = col
	ring.radius = 10.0
	ring.hollow = true
	ring.position = at
	ring.z_index = 24
	scene.effects.add_child(ring)
	var tw := ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(3.4, 1.2), dur)
	tw.tween_property(ring, "modulate:a", 0.0, dur)
	tw.chain().tween_callback(ring.queue_free)

func _cross(at: Vector2) -> void:
	var x := InkDot.new()
	x.color = PuzzleLevelScene.COLOR_DANGER
	x.radius = 11.0
	x.cross = true
	x.position = at
	x.z_index = 26
	scene.effects.add_child(x)
	var tw := x.create_tween()
	tw.tween_interval(0.18)
	tw.tween_property(x, "modulate:a", 0.0, 0.22)
	tw.tween_callback(x.queue_free)

class InkDot:
	extends Node2D
	var color := Color.BLACK
	var radius := 3.0
	var hollow := false
	var cross := false
	func _draw() -> void:
		if cross:
			draw_line(Vector2(-radius, -radius), Vector2(radius, radius), color, 4.0, true)
			draw_line(Vector2(radius, -radius), Vector2(-radius, radius), color, 4.0, true)
		elif hollow:
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, color, 2.5, true)
		else:
			draw_circle(Vector2.ZERO, radius, color)

# ---------------------------------------------------------------- Raumwechsel

## Raum geschafft -> nächster Raum (E2): Echos fließen zurück, Inky
## verschwindet im Ausgang, die Kamera fährt 0,35 s mit weicher Kurve, Inky
## tritt am Spawn des nächsten Raums ein. `enter` setzt den neuen Zustand,
## sobald Inky unsichtbar ist. Rückgabe false = abgebrochen.
func room_transition(from_room: RoomView, to_room: RoomView, echoes: Array[Vector2i],
		enter: Callable) -> bool:
	var my_run := run_id
	var node := scene.player_node
	if from_room.exit_node != null:
		from_room.exit_node.pulse()
	for cell in echoes:
		_stream_to_player(from_room.cell_center(cell), 0.16)
	from_room.clear_objects()
	var out := tween()
	out.tween_property(node, "scale", Vector2(0.2, 0.2), 0.14) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await out.finished
	if my_run != run_id:
		return false
	node.visible = false
	enter.call()
	node.position = to_room.cell_center(scene.state.player)
	var pan := tween()
	var to_index := scene.rooms.find(to_room)
	scene.zoom = to_room.zoom
	pan.tween_property(scene.world, "position", scene.camera_pos(to_index), CAMERA_TIME) 		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pan.parallel().tween_property(scene.world, "scale", Vector2(to_room.zoom, to_room.zoom), CAMERA_TIME) 		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Inky tritt ein, während die Kamera ausläuft.
	pan.parallel().tween_callback(func() -> void:
		node.visible = true).set_delay(CAMERA_TIME - 0.12)
	pan.parallel().tween_property(node, "scale", Vector2.ONE, 0.14) \
		.set_delay(CAMERA_TIME - 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await pan.finished
	if my_run != run_id:
		return false
	node.visible = true
	node.scale = Vector2.ONE
	return true

# ---------------------------------------------------------------- Vorführen

## "Zeigen vor Sagen": Ein Probe-Klecks fällt von `cell` und zeigt, was mit
## fallender Tinte passiert — im Radiergummi verschwindet er, in der Pfütze
## versinkt er, auf Boden bleibt er kurz liegen. Reine Darstellung: Er gehört
## nicht zum Regelzustand, kostet nichts und hält keine Eingabe auf.
func demo_fall(room: RoomView, cell: Vector2i) -> void:
	var data := room.data
	var state := scene.state
	var end := cell
	var guard := 0
	while guard < 20:
		guard += 1
		var ch := data.at(end)
		if ch == "x" or ch == "^" or ch == "~" or ch == "a" or ch == "f":
			break
		var below := end + Vector2i.DOWN
		if not data.in_bounds(below) or PuzzleRules.is_solid(data, state, below) \
				or below == state.player:
			break
		end = below
	var blob := _make_blob()
	blob.material = null  # Probe-Klecks: Akzentblau, nicht die Skin-Farbe
	blob.modulate = Color(PuzzleLevelScene.COLOR_ACCENT, 0.0)
	blob.position = room.cell_center(cell)
	scene.effects.add_child(blob)
	var cells := maxi(end.y - cell.y, 1)
	var landing := data.at(end)
	var tw := blob.create_tween()
	tw.tween_interval(0.45)
	tw.tween_property(blob, "modulate:a", 0.9, 0.12)
	tw.tween_property(blob, "position", room.cell_center(end), 0.11 * float(cells)) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if landing == "x" or landing == "^" or landing == "f":
		# gelöscht: roter Blitz, weg
		tw.tween_property(blob, "modulate", Color(PuzzleLevelScene.COLOR_DANGER, 1.0), 0.05)
		tw.parallel().tween_property(blob, "scale", blob.scale * 2.2, 0.16)
		tw.tween_property(blob, "modulate:a", 0.0, 0.14)
	elif landing == "~" or landing == "a":
		# versinkt
		tw.tween_property(blob, "scale", blob.scale * Vector2(1.8, 0.3), 0.18)
		tw.parallel().tween_property(blob, "modulate:a", 0.0, 0.25)
	else:
		tw.tween_property(blob, "scale", blob.scale * Vector2(1.5, 0.5), 0.08)
		tw.tween_interval(0.5)
		tw.tween_property(blob, "modulate:a", 0.0, 0.3)
	tw.tween_callback(blob.queue_free)

# ---------------------------------------------------------------- Effekte

## Tinten-Trail hinter bewegten Objekten (Wurfbogen, Rücksaug-Strom).
## Partikel entstehen pro Ereignis, nie pro Frame.
func _make_trail(color: Color, scale_min: float, scale_max: float,
		tex: Texture2D = null) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = tex if tex != null else _blob_tex()
	p.amount = 14
	p.lifetime = 0.3
	p.local_coords = false
	p.direction = Vector2.ZERO
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 12.0
	p.scale_amount_min = scale_min
	p.scale_amount_max = scale_max
	p.color = color
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	p.emitting = true
	return p

## Trail vom Träger lösen, ausklingen lassen, dann aufräumen.
func _release_trail(trail: CPUParticles2D) -> void:
	if not is_instance_valid(trail):
		return
	trail.reparent(scene.effects)
	trail.emitting = false
	# Methoden-Callable statt Lambda: Wird der Trail vorher freigegeben
	# (Reset, Szenenwechsel), löst sich die Verbindung von selbst.
	get_tree().create_timer(0.4).timeout.connect(trail.queue_free)

## Fliegender Tintenklecks (Wurf/Fall) — ink.png auf ~30 px.
func _make_blob() -> Sprite2D:
	var blob := Sprite2D.new()
	var tex := _blob_tex()
	blob.texture = tex
	if tex != null:
		var sc := 30.0 / float(tex.get_height())
		blob.scale = Vector2(sc, sc)
	blob.material = Skins.material()
	return blob
