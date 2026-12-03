class_name LevelAnimator
extends Node

## Spielt die Ereignisliste der Regeln als Tweens ab (E4-Aufteilung) und
## besitzt alle Aktions-Tweens. Rein kosmetisch: Der Regelzustand steht schon
## fest, bevor hier irgendetwas läuft — ein Abbruch (Reset, Undo) muss nur
## Tweens und Effekte wegräumen.
##
## Feel (E3): Laufwege beschleunigen leicht, Landungen stauchen. Wartet eine
## vorgemerkte Eingabe, läuft der Rest der Animation schneller (`hurry`).
##
## Wurf und Zurückholen (Auftrag Wurf/Echo): Die Ereignisschleife hält eine
## Aktion genau so lange auf wie früher (Wurf 0,2 s, Zurückholen 0,18 s). Was
## man sieht, dauert länger — Ausholen, Geschoss im Bogen, Echo wächst und
## trocknet — und läuft als Nachlauf daneben (`ShotFx`, `EchoSprite`), ohne
## die nächste Eingabe aufzuhalten. Beginnt schon der nächste Zug, eilt der
## Nachlauf (`RUSH`).

const BLOB_TEX := "res://textures/quirks/ink.png"

const STEP_TIME := 0.09
const STEP_TIME_MIN := 0.058
const STEP_ACCEL := 0.007      # pro weiterem Schritt eines Laufwegs
const HURRY_SCALE := 1.7
## Tempo eines Nachlaufs, sobald schon die nächste Aktion läuft.
const RUSH := 3.0
## Abwurfpunkt im 96er-Bild von `throw` (LIESMICH) und das Bild, mit dem die
## Kugel den Streifen verlassen hat ("Bild 7", von 0 gezählt): Bild 6 zeichnet
## die gelöste Kugel noch selbst, ab Bild 7 zeigt `throw` keine Tinte mehr.
## Erst dann erscheint das Geschoss, es gibt nie zwei Kugeln.
const THROW_POINT := Vector2(86, 36)
const THROW_RELEASE_FRAME := 7
## Hier zeichnet `suck` (Bild 2) die ankommende Kugel: Dort endet der Rückflug.
const CATCH_POINT := Vector2(80, 51)
## Größe des Geschosses gegenüber Inkys Maßstab: so dick wie die Kugel in
## `throw` Bild 7 (14 px gegen 30 px im Strip `ink_shot`).
const SHOT_SCALE := 0.47
## Raumwechsel: so lange ist zu sehen, wie Inky im Ausgang verschwindet und die
## Echos zerfließen, bevor die Tinte das Bild zuzieht.
const EXIT_TIME := 0.1
## Dasselbe beim harten Schnitt ("Bewegung reduzieren").
const EXIT_TIME_CUT := 0.2

var scene: PuzzleLevelScene
## Generation: Jeder Abbruch erhöht sie; laufende Coroutinen prüfen sie nach
## jedem await und geben auf.
var run_id := 0
var _tweens: Array[Tween] = []
var _speed := 1.0
var _streak := 0
## Zählt die abgespielten Ereignislisten: Ein Nachlauf merkt daran, dass
## schon die nächste Aktion läuft.
var action_seq := 0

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
	stop_slip()
	EchoSprite.rush = 1.0
	for effect in scene.effects.get_children():
		effect.queue_free()
	scene.fx.clear()
	scene.wipe.abort_cover()
	# Geschosse sind weg: Kein Echo wartet mehr auf seine Ankunft.
	for room in scene.rooms:
		room.release_holds()

## Eine Eingabe wartet: den Rest zügig zu Ende spielen.
func hurry() -> void:
	_speed = HURRY_SCALE
	for tween in _tweens:
		if tween.is_valid():
			tween.set_speed_scale(_speed)
	_apply_gesture_speed()

func relax() -> void:
	_speed = 1.0
	_streak = 0
	_apply_gesture_speed()

## Wurf- und Auffang-Animation von Inky und alle Echo-Animationen laufen im
## selben Tempo wie die Tweens.
func _apply_gesture_speed() -> void:
	EchoSprite.rush = _speed
	var spr := scene.player_sprite
	if spr != null and PuzzleLevelScene.GESTURE_ANIMS.has(spr.animation):
		spr.speed_scale = _speed

## Tempo eines Nachlaufs, der in Aktion `seq` begonnen hat.
func tail_speed(seq: int) -> float:
	return maxf(_speed, RUSH if seq != action_seq else 1.0)

## Läuft noch etwas Sichtbares (Geschoss, Echo-Animation, Inkys Geste)?
func visuals_busy() -> bool:
	for effect in scene.effects.get_children():
		if not effect.is_queued_for_deletion():
			return true
	for room in scene.rooms:
		for echo in room.echo_sprites():
			if not echo.is_settled():
				return true
	var spr := scene.player_sprite
	return PuzzleLevelScene.GESTURE_ANIMS.has(spr.animation) and spr.is_playing()

## Alle Geschosse, die gerade unterwegs sind (Tests).
func shots() -> Array[ShotFx]:
	var out: Array[ShotFx] = []
	for effect in scene.effects.get_children():
		if effect is ShotFx and not effect.is_queued_for_deletion():
			out.append(effect)
	return out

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
	action_seq += 1
	stop_slip()
	# Fliegt noch ein Wurf der vorigen Aktion, zeigen Platten und Türen ab
	# jetzt den echten Zustand (siehe RoomView._plate_state).
	if scene.current_room().has_holds():
		scene.current_room().refresh_elements(scene.state)
	# Was das Geschoss eines Wurfs bei seiner Ankunft selbst auslöst (Echo
	# entsteht, Pfütze füllt sich, Echo geht verloren): Index -> true.
	var owned: Dictionary = {}
	for i in events.size():
		var e: Dictionary = events[i]
		if my_run != run_id:
			return {}
		var type: String = e["t"]
		if type != "step":
			_streak = 0
		if not owned.has(i):
			SoundBank.event(type)
		match type:
			"face":
				scene.set_facing(e["dir"])
			"step":
				scene.play_anim("run")
				await _player_to(e["to"], maxf(STEP_TIME_MIN, STEP_TIME - STEP_ACCEL * _streak))
				_streak += 1
				if my_run == run_id:
					scene.fx.on_step(e["from"], e["to"])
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
				if _on_floor(events, i):
					scene.fx.landing(e["to"], cells)
			"throw":
				await _throw(events, i, owned)
			"echo_fall":
				# Das Geschoss fällt weiter (ShotFx); die Schleife wartet so
				# lange wie früher auf den fallenden Klecks.
				var fall_cells: int = e["to"].y - e["from"].y
				await _wait(clampf(0.045 * fall_cells, 0.04, 0.25))
			"statue":
				if not owned.has(i):
					scene.current_room().spawn_echo(e["at"], scene.state, scene.facing())
				await _wait(0.05)
			"fill":
				if not owned.has(i):
					_fill(scene.current_room(), e["at"], e.get("from", e["at"]))
				scene.sync_board()
				await _wait(0.25)
			"suck":
				_suck(e["from"])
				await _wait(0.18)
				if my_run != run_id:
					return {}
				scene.update_budget_ui()
			"ink_pickup", "ink_drain":
				scene.update_budget_ui()
				if type == "ink_pickup":
					scene.fx.sparkle(e["at"])
			"drop":
				scene.fx.sparkle(e["at"])
				scene.on_drop_collected()
			"echo_lost":
				if not owned.has(i):
					_echo_lost(scene.current_room(), e["at"], scene.facing())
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

## Am Brocken: Inky springt an, greift ins Runde und rutscht zurück. Bewegt
## wird nur das Sprite; die nächste Aktion beendet es sofort (`stop_slip`).
const SLIP_TIME := 0.34
var _slip_tween: Tween

func slip(dir: int) -> void:
	stop_slip()
	scene.set_facing(dir)
	var reach := Vector2(float(dir) * 0.42, -0.34) * PuzzleGrid.CELL_SIZE
	var tilt := 0.2 * float(dir)
	if ObjectArt.reduced():
		reach = Vector2(float(dir) * 4.0, 0.0)
		tilt = 0.0
	elif PuzzleRules.is_solid(scene.data, scene.state, scene.state.player + Vector2i.UP):
		reach.y *= 0.4   # Decke über dem Kopf
	if not ObjectArt.reduced():
		scene.play_anim("jump")
	_slip_tween = tween()
	# hinauf, kurz hängen, abrutschen (erst langsam, dann schnell)
	_slip_tween.tween_method(_slip_to.bind(reach, tilt), 0.0, 1.0, SLIP_TIME * 0.3) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_slip_tween.tween_interval(SLIP_TIME * 0.12)
	_slip_tween.tween_method(_slip_to.bind(reach, tilt), 1.0, 0.0, SLIP_TIME * 0.58) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_slip_tween.tween_callback(stop_slip)
	_slip_tween.tween_callback(scene.play_anim.bind("idle"))

func _slip_to(v: float, reach: Vector2, tilt: float) -> void:
	# Beim Hängen und Rutschen kippt Inky vom Stein weg.
	scene.set_slip(reach * v, -tilt * v)

func is_slipping() -> bool:
	return _slip_tween != null

func stop_slip() -> void:
	if _slip_tween == null:
		return
	if _slip_tween.is_valid():
		_slip_tween.kill()
	_slip_tween = null
	scene.set_slip(Vector2.ZERO, 0.0)

## Endet der Fall `events[i]` auf festem Boden? Nicht, wenn Inky darin stirbt,
## in einen Riss fällt oder sich an einer Leiter hält.
func _on_floor(events: Array, i: int) -> bool:
	for j in range(i + 1, events.size()):
		var t: String = events[j]["t"]
		if t == "death" or t == "teleport":
			return false
		if t == "fall" or t == "step":
			break
	return scene.data.at(events[i]["to"]) != "H"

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

## Wurf (LIESMICH): Inky spielt `throw`; mit Bild 7 löst sich die Kugel und
## fliegt als `ink_shot` im flachen Bogen zum Ziel, fällt dort gegebenenfalls
## weiter, und bei der Ankunft entsteht das Echo (`echo_spawn`). Die Schleife
## wartet nur die 0,2 s, die der alte Tintenbogen brauchte.
func _throw(events: Array, index: int, owned: Dictionary) -> void:
	var e: Dictionary = events[index]
	var from: Vector2i = e["from"]
	var to: Vector2i = e["to"]
	if to.x != from.x:
		scene.set_facing(1 if to.x > from.x else -1)
	scene.update_budget_ui()
	var room := scene.current_room()
	var fx := ShotFx.new()
	fx.anim = self
	fx.scene = scene
	fx.room = room
	fx.seq = action_seq
	fx.kind = "throw"
	fx.facing = scene.facing()
	fx.entry = to
	fx.rest = to
	# Was aus dem Wurf wird, steht weiter hinten in derselben Liste.
	for j in range(index + 1, events.size()):
		var ev: Dictionary = events[j]
		var t: String = ev["t"]
		if t == "echo_fall":
			fx.rest = ev["to"]
			continue
		if t == "statue":
			fx.outcome = "statue"
			fx.rest = ev["at"]
			room.hold_echo(fx.rest, action_seq)
		elif t == "fill":
			fx.outcome = "fill"
			fx.rest = ev["at"]
			fx.fill_from = ev.get("from", fx.rest)
			room.hold_fill(fx.rest)
		elif t == "echo_lost":
			fx.outcome = "lost"
			fx.rest = ev["at"]
		elif t != "jam":
			break
		owned[j] = true
		break
	scene.effects.add_child(fx)
	fx.windup(scene.play_once("throw", 0, _speed))
	scene.fx.watch_shot(fx)
	await _wait(0.2)

## Zurückholen (LIESMICH): Das Echo zerfließt (`echo_dissolve`), die Tinte
## fliegt als `ink_shot` zu Inky, bei der Ankunft spielt er `suck`. Läuft als
## Nachlauf; die Schleife wartet die 0,18 s des alten Tintenstroms.
func _suck(from: Vector2i) -> void:
	var room := scene.current_room()
	var fx := ShotFx.new()
	fx.anim = self
	fx.scene = scene
	fx.room = room
	fx.seq = action_seq
	fx.kind = "return"
	fx.entry = from
	fx.rest = from
	fx.echo = room.take_echo(from)
	scene.effects.add_child(fx)

## Tinte trifft in eine Pfütze: Sie breitet sich von der Aufschlagstelle aus.
func _fill(room: RoomView, at: Vector2i, from_cell: Vector2i) -> void:
	room.release_fill(at)
	var puddle := room.puddle_at(at)
	if puddle != null:
		# Aufschlagstelle: leicht zur Herkunftsseite versetzt
		var impact := 0.5 + clampf(float(from_cell.x - at.x), -1.0, 1.0) * 0.25
		puddle.fill_animated(impact)

## Das Geschoss von Wurf und Rückflug: `ink_shot` in Skin-Farbe, in
## Flugrichtung gedreht, die Position jedes Bild neu aus der Bahn berechnet
## (nie in Zellschritten). Lebt in `scene.effects` — ein Abbruch (Undo,
## Neustart) räumt es mit allen Effekten weg.
class ShotFx:
	extends Node2D
	var anim: LevelAnimator
	var scene: PuzzleLevelScene
	var room: RoomView
	var seq := 0
	var kind := "throw"       # "throw" oder "return"
	var facing := 1
	var entry := Vector2i.ZERO   # Zielzelle des Bogens (Wurf) / Echo-Zelle (Rückflug)
	var rest := Vector2i.ZERO    # wo die Tinte am Ende liegt
	var outcome := ""            # "statue", "fill", "lost", "" (Klemme)
	var fill_from := Vector2i.ZERO
	var echo: EchoSprite         # das zerfließende Echo (Rückflug)
	var catch_anim := true       # Rückflug endet mit `suck`
	var spr: AnimatedSprite2D
	## 0 wartet (Ausholen / Zerfließen), 1 Bogen, 2 Fall
	var phase := 0
	## Wo das Geschoss erschienen ist (Tests).
	var start_pos := Vector2.INF
	var _a := Vector2.ZERO
	var _b := Vector2.ZERO
	var _lift := 0.0
	var _dur := 0.2
	var _t := 0.0
	var _has_windup := false
	## Deckkraft beim Abwurf: Inky ist blasser, je mehr Tinte fehlt, und die
	## Kugel in seiner Hand mit ihm. Das Geschoss übernimmt das und wird im
	## ersten Drittel des Flugs voll.
	var _alpha0 := 1.0

	func _ready() -> void:
		spr = AnimatedSprite2D.new()
		spr.sprite_frames = EchoSprite.frames()
		var sc := EchoSprite.art_scale() * LevelAnimator.SHOT_SCALE
		spr.scale = Vector2(sc, sc)
		InkySprite.dress(spr, str(Skins.current()["id"]))
		spr.play(EchoSprite.A_SHOT)
		add_child(spr)
		z_index = 20
		visible = false

	## `has_anim`: Inky spielt `throw` (sonst fliegt die Kugel sofort).
	func windup(has_anim: bool) -> void:
		_has_windup = has_anim

	func _floor_point(cell: Vector2i) -> Vector2:
		return room.cell_center(cell) + Vector2(0, PuzzleGrid.CELL_SIZE * 0.34)

	func _process(delta: float) -> void:
		var speed := anim.tail_speed(seq)
		match phase:
			0:
				if kind == "throw":
					var ps := scene.player_sprite
					if not _has_windup or ps.animation != &"throw" \
							or ps.frame >= LevelAnimator.THROW_RELEASE_FRAME or speed >= LevelAnimator.RUSH:
						_launch_throw()
				elif not is_instance_valid(echo) or echo.dissolve_progress() >= 0.7 \
						or speed >= LevelAnimator.RUSH:
					_launch_return()
			1:
				if kind == "return":
					_b = _catch_point()
				_t += delta * speed / _dur
				var t := minf(_t, 1.0)
				var mid := (_a + _b) * 0.5 + Vector2(0, -_lift)
				_place(_a.lerp(mid, t).lerp(mid.lerp(_b, t), t),
					2.0 * (1.0 - t) * (mid - _a) + 2.0 * t * (_b - mid))
				spr.modulate.a = lerpf(_alpha0, 1.0, minf(t * 3.0, 1.0))
				if _t >= 1.0:
					if kind == "throw" and rest != entry:
						_begin_drop()
					else:
						_arrive(speed)
			2:
				_t += delta * speed / _dur
				var t2 := minf(_t, 1.0)
				_place(_a.lerp(_b, t2 * t2), Vector2.DOWN)
				if _t >= 1.0:
					_arrive(speed)

	func _place(pos: Vector2, dir: Vector2) -> void:
		position = pos
		if dir.length_squared() > 0.0001:
			rotation = dir.angle()
			# Die Grafik zeigt nach rechts; nach links gedreht stünde sie Kopf.
			spr.flip_v = dir.x < 0.0

	func _launch_throw() -> void:
		_a = scene.player_art_point(LevelAnimator.THROW_POINT)
		start_pos = _a
		if _has_windup:
			_alpha0 = scene.player_sprite.modulate.a
		var dist := float(absi(entry.x - scene.state.player.x) + absi(entry.y - scene.state.player.y))
		if rest != entry:
			_b = room.cell_center(entry)
		elif outcome == "fill":
			_b = room.cell_center(entry)
		else:
			_b = _floor_point(entry)
		_lift = PuzzleGrid.CELL_SIZE * (0.3 + 0.12 * dist)
		_dur = 0.16 + 0.035 * dist
		_begin_flight()

	func _launch_return() -> void:
		_a = _floor_point(entry)
		start_pos = _a
		_b = _catch_point()
		var cells := _a.distance_to(_b) / PuzzleGrid.CELL_SIZE
		_lift = PuzzleGrid.CELL_SIZE * 0.25
		_dur = 0.14 + 0.03 * cells
		_begin_flight()

	func _begin_flight() -> void:
		phase = 1
		_t = 0.0
		var mid := (_a + _b) * 0.5 + Vector2(0, -_lift)
		_place(_a, mid - _a)
		spr.modulate.a = _alpha0
		visible = true

	func _begin_drop() -> void:
		phase = 2
		_t = 0.0
		_a = _b
		_b = room.cell_center(rest) if outcome == "fill" else _floor_point(rest)
		_dur = clampf(0.045 * float(rest.y - entry.y), 0.04, 0.25)

	## Ziel des Rückflugs: Inkys Auffangpunkt, jedes Bild neu — er kann
	## inzwischen weitergelaufen sein.
	func _catch_point() -> Vector2:
		if catch_anim and _can_catch():
			return scene.player_art_point(LevelAnimator.CATCH_POINT)
		return scene.player_drawn()

	func _can_catch() -> bool:
		var a := scene.player_sprite.animation
		return a == &"idle" or a == &"suck" or a == &"throw"

	func _arrive(speed: float) -> void:
		set_process(false)
		queue_free()
		var boost := LevelAnimator.RUSH if speed >= LevelAnimator.RUSH else 1.0
		if kind == "return":
			if catch_anim and _can_catch() and not scene.state.dead:
				# Bild 1 von `suck` ist die Ruhepose; ab Bild 2 ist die Kugel da.
				scene.play_once("suck", 1, anim._speed)
			return
		var current := scene.current_room() == room
		match outcome:
			"statue":
				SoundBank.event("statue")
				room.spawn_echo(rest, scene.state if current else null, facing, boost)
				if current:
					scene.sync_board()
			"fill":
				SoundBank.event("fill")
				anim._fill(room, rest, fill_from)
			"lost":
				anim._echo_lost(room, rest, facing, boost)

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
	# Effekte gehören dorthin, wo Inky gezeichnet ist (auf einem Echo tiefer).
	var sunk := Vector2(0, scene.stand_drop())
	scene.stop_tremble()
	var tw := tween()
	# Im Abgrund stehen Stacheln (Korrektur C7): Man stirbt dort auch so.
	var look := cause
	if cause == "abyss" and RoomView.abyss_spikes(scene.data, scene.state.player):
		look = "spikes"
	match look:
		"puddle":
			# In der Pfütze zerfließen: Inky sinkt ein, wird breit und blau.
			tw.tween_property(spr, "scale", Vector2(absf(base.x) * 1.7 * sx, absf(base.y) * 0.12), 0.32) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(node, "position:y", node.position.y + cs * 0.38, 0.32)
			tw.parallel().tween_property(spr, "modulate", Color(0.45, 0.62, 0.9, 0.0), 0.36)
			_ring(node.position + sunk + Vector2(0, cs * 0.3), Color(0.45, 0.62, 0.78), 0.34)
		"eraser":
			# Ausradiert: Strich für Strich weg, es bleiben Krümel.
			for i in 3:
				tw.tween_property(node, "position:x", node.position.x + (6.0 if i % 2 == 0 else -6.0), 0.05)
				tw.parallel().tween_property(spr, "modulate:a", maxf(0.0, spr.modulate.a * (0.6 - 0.25 * float(i))), 0.05)
			tw.tween_property(spr, "modulate:a", 0.0, 0.08)
			_burst(node.position + sunk, Color(0.75, 0.72, 0.68), 9, cs * 0.35, 0.3, 3.0)
		"spikes":
			# An Dornen zerplatzen: kurz prall, dann Tropfen in alle Richtungen.
			tw.tween_property(spr, "scale", Vector2(absf(base.x) * 1.3 * sx, absf(base.y) * 1.3), 0.07)
			tw.tween_property(spr, "modulate:a", 0.0, 0.04)
			tw.tween_callback(func() -> void:
				_burst(node.position + sunk, Skins.color(), 12, cs * 0.75, 0.3, 5.0))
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
				_rise(node.position + sunk, Skins.color(), 16, cs))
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
	scene.fx.death(look, node.position + sunk)
	await tw.finished
	if my_run != run_id:
		return
	# Sofortiger Raum-Reset — kein Game-Over-Screen, kein Szenenreload.
	scene.on_death()

## Zuletzt gespielte Todesart (für den death_test).
var last_death := ""

## Ein Echo geht verloren (R3): Die Tinte zerfließt dort, wo sie verschwindet
## (`echo_dissolve`, kein Rückflug), dazu das rote Kreuz.
func _echo_lost(room: RoomView, cell: Vector2i, facing: int, boost: float = 1.0) -> void:
	var at := room.cell_center(cell)
	var echo := EchoSprite.make(facing)
	echo.position = at
	echo.z_index = 19
	scene.effects.add_child(echo)
	echo.spawn(true)       # nass, in Skin-Farbe ...
	echo.dissolve(boost)   # ... und zerfließt ab dem nassen Bild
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
## verschwindet im Ausgang, Tinte zieht über das Bild (InkWipe). Unter der
## Tinte wird getauscht: `enter` setzt den neuen Zustand, die Kamera steht
## sofort auf dem neuen Raum. Ab da gilt der Wechsel als fertig und Eingaben
## zählen; die Tinte läuft nebenher ab. Rückgabe false = abgebrochen.
func room_transition(from_room: RoomView, to_room: RoomView, echoes: Array[Vector2i],
		enter: Callable) -> bool:
	var my_run := run_id
	var node := scene.player_node
	if from_room.exit_node != null:
		from_room.exit_node.pulse()
	# Würfe, die noch unterwegs sind, enden hier: Im verlassenen Raum
	# entsteht nichts mehr.
	for shot in shots():
		shot.queue_free()
	from_room.release_holds()
	for cell in echoes:
		# Echos zerfließen und fliegen als Geschoss zu Inky zurück.
		var fx := ShotFx.new()
		fx.anim = self
		fx.scene = scene
		fx.room = from_room
		fx.seq = -1          # eilt: Inky verschwindet in 0,14 s im Ausgang
		fx.kind = "return"
		fx.catch_anim = false
		fx.entry = cell
		fx.rest = cell
		fx.echo = from_room.take_echo(cell, RUSH)
		scene.effects.add_child(fx)
	from_room.clear_objects()
	var out := tween()
	out.tween_interval(EXIT_TIME_CUT if ObjectArt.reduced() else EXIT_TIME)
	scene.wipe.cover(out)
	var shrink := tween()
	shrink.tween_property(node, "scale", Vector2(0.2, 0.2), 0.14) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	shrink.tween_callback(node.hide)
	await out.finished
	if my_run != run_id:
		return false
	# Alles verdeckt: Was aus dem alten Raum noch läuft, endet hier.
	for effect in scene.effects.get_children():
		effect.queue_free()
	scene.fx.clear()
	if shrink.is_valid():
		shrink.kill()
	scene.apply_camera(scene.rooms.find(to_room))
	enter.call()
	node.position = to_room.cell_center(scene.state.player)
	scene.backdrop.jump()
	node.visible = true
	node.scale = Vector2.ONE
	scene.wipe.reveal()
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

## Tinten-Trail (Hinauffließen an einem Echo). Partikel entstehen pro
## Ereignis, nie pro Frame.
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

## Probe-Klecks der Vorführung (`demo_fall`) — ink.png auf ~30 px. Wurf und
## Rückflug benutzen ihn nicht mehr: Dort fliegt `ink_shot` (ShotFx).
func _make_blob() -> Sprite2D:
	var blob := Sprite2D.new()
	var tex := _blob_tex()
	blob.texture = tex
	if tex != null:
		var sc := 30.0 / float(tex.get_height())
		blob.scale = Vector2(sc, sc)
	blob.material = Skins.material()
	return blob
