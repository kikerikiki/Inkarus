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

## Lauf T7, B2: Inkys Tempo. EIN Wert für alle seine Bewegungen (Gehen, Stufe,
## Leiter, Fallen, Gleiten auf Schiff, Koi und Waage, Froschflug, Abrutschen):
## Jede Dauer ist ihr Wert aus Lauf S2 mal INKY_TEMPO. 1,5 heißt: die Dauer wird
## anderthalbmal so lang, Inky ist also ein Drittel langsamer. Hier nachjustieren
## (größer = langsamer), alles andere leitet sich ab. Nicht davon betroffen sind
## Würfe, Wind und alles, was nicht Inky selbst bewegt.
const INKY_TEMPO := 1.5

const STEP_TIME := 0.09 * INKY_TEMPO
const STEP_TIME_MIN := 0.058 * INKY_TEMPO
const STEP_ACCEL := 0.007 * INKY_TEMPO      # pro weiterem Schritt eines Laufwegs
## Leiter, Fall (je Zelle, Mindest- und Höchstdauer), Fahrt auf der Waage.
const LADDER_TIME := 0.11 * INKY_TEMPO
const FALL_TIME := 0.055 * INKY_TEMPO
const FALL_MIN := 0.05 * INKY_TEMPO
const FALL_MAX := 0.3 * INKY_TEMPO
const SCALE_TIME := ScaleMotion.TIME   # Lauf N12 B5: 0,35 s, nicht mit INKY_TEMPO skaliert
const HURRY_SCALE := 1.7
## Tempo eines Nachlaufs, sobald schon die nächste Aktion läuft.
const RUSH := 3.0
## Abwurfpunkt im 96er-Bild von `throw` (LIESMICH) und das Bild, mit dem die
## Kugel den Streifen verlassen hat ("Bild 7", von 0 gezählt): Bild 6 zeichnet
## die gelöste Kugel noch selbst, ab Bild 7 zeigt `throw` keine Tinte mehr.
## Erst dann erscheint das Geschoss, es gibt nie zwei Kugeln.
const THROW_POINT := Vector2(86, 36)
const THROW_RELEASE_FRAME := 7
## Lauf T7, B3: Ab diesem Stand des Zerfließens (0 bis 1) hat ein zurückgeholtes
## Echo abgehoben: Erst dann geht die Platte unter ihm hoch.
const LIFT_AT := 0.4
## Hier zeichnet `suck` (Bild 2) die ankommende Kugel: Dort endet der Rückflug.
const CATCH_POINT := Vector2(80, 51)
## Größe des Geschosses gegenüber Inkys Maßstab: so dick wie die Kugel in
## `throw` Bild 7 (14 px gegen 30 px im Strip `ink_shot`).
const SHOT_SCALE := 0.47
## Seidenpapier (Lauf D, 4.1): So lange liegt das Geschoss auf dem reißenden
## Papier, bevor es weiterfällt (der Riss, ElementRun.TEAR, braucht 2 Bilder).
const TEAR_PAUSE := 0.14
## Raumwechsel: so lange ist zu sehen, wie Inky im Ausgang verschwindet und die
## Echos zerfließen, bevor die Tinte das Bild zuzieht.
const EXIT_TIME := 0.1
## Dasselbe beim harten Schnitt ("Bewegung reduzieren").
const EXIT_TIME_CUT := 0.2
## Welt 2 (Lauf T3, B3): Der Wurf ist 20 Prozent schneller (Ausholen und Flug).
const WUT_THROW := 1.2

var scene: PuzzleLevelScene
## Generation: Jeder Abbruch erhöht sie; laufende Coroutinen prüfen sie nach
## jedem await und geben auf.
var run_id := 0
var _tweens: Array[Tween] = []
var _speed := 1.0
var _streak := 0
## Lauf N5, K (1.9): Das Geschoss eines Wurfs dieser Aktion, das auf einem Koi landet. Die Koi
## schwimmen erst, wenn es über dem Fangfeld angekommen ist (_catch_wait).
var _catch_fx: ShotFx = null
## Wann (clock) die Koi dieser Aktion zuletzt zu schwimmen begannen, und wann das Geschoss
## über dem Fangfeld ankam (Tests).
var koi_started_at := -1.0
var catch_landed_at := -1.0
## Ton: Ereignis-Indizes dieser Aktion, an denen der Koi klingt (_sound_plan).
var _koi_cue: Dictionary = {}
## Zählt die abgespielten Ereignislisten: Ein Nachlauf merkt daran, dass
## schon die nächste Aktion läuft.
var action_seq := 0
## Zählt die Zeit der Darstellung in Sekunden (nicht an der Uhr, sondern an den
## Bildern): Grundlage der Wartezeiten nach einer Landung und der Zeitmarken im Test.
var clock := 0.0

func _process(delta: float) -> void:
	clock += delta
	_foot_phase()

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
	_speed = base_speed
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

## Grundtempo der Animationen (1,0). Seit Lauf N15 spielt auch „Lösung zeigen“ in diesem Tempo.
var base_speed := 1.0

## Eine Eingabe wartet: den Rest zügig zu Ende spielen.
func hurry() -> void:
	_speed = HURRY_SCALE
	for tween in _tweens:
		if tween.is_valid():
			tween.set_speed_scale(_speed)
	_apply_gesture_speed()

func relax() -> void:
	_speed = base_speed
	_streak = 0
	_apply_gesture_speed()

## Wurf- und Auffang-Animation von Inky und alle Echo-Animationen laufen im
## selben Tempo wie die Tweens.
func _apply_gesture_speed() -> void:
	EchoSprite.rush = _speed
	var spr := scene.player_sprite
	if spr != null and PuzzleLevelScene.GESTURE_ANIMS.has(spr.animation):
		spr.speed_scale = _speed
	elif spr != null and spr.animation == &"run":
		spr.speed_scale = 0.0     # die Füße folgen dem Weg (_process), nicht der Zeit
	elif spr != null and spr.animation == &"jump":
		spr.speed_scale = _jump_scale * _speed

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

## Lauf T7, B2: Bildtempo von `run` und `jump` der laufenden Bewegung (Faktor zum
## Streifen). `_speed` (Eile) kommt dazu.
var _run_scale := 1.0
var _jump_scale := 1.0

## Füße am Weg: Das Laufbild hängt am zurückgelegten Weg, nicht an der Zeit.
## Ein Zyklus des Streifens `run` (FOOT_STRIDE_PX Pixel im Streifen) deckt
## foot_cells Zellen ab (fest 2,0: ruhigere Schrittfolge, Füße rutschen etwas); 0 heißt genau die Schrittlänge des Streifens (kein
## Rutschen). Die Bilder werden je gezeichnetem Bild aus dem Weg gewählt, schneller
## als 60 Bilder/s zeigt also nichts: Bilder fallen von selbst weg.
static var foot_cells := 2.0
const FOOT_STRIDE_PX := 84.0
var _foot_x := 0.0
var _foot_dist := 0.0

func _run_cadence(_step_dur: float) -> void:
	var spr := scene.player_sprite
	if not spr.sprite_frames.has_animation("run"):
		return
	_foot_x = scene.player_node.position.x
	spr.speed_scale = 0.0

## Zellen je Zyklus, wie sie gerade gelten (für Tests und Bilder).
func foot_cycle_cells() -> float:
	if foot_cells > 0.0:
		return foot_cells
	return FOOT_STRIDE_PX * absf(scene.player_sprite.scale.x) / PuzzleGrid.CELL_SIZE

func _foot_phase() -> void:
	var spr := scene.player_sprite
	if spr == null or scene.player_node == null:
		return
	var x: float = scene.player_node.position.x
	if spr.animation != &"run":
		_foot_dist = 0.0
		_foot_x = x
		return
	_foot_dist += absf(x - _foot_x)
	_foot_x = x
	var n := spr.sprite_frames.get_frame_count("run")
	var ph := fposmod(_foot_dist / (foot_cycle_cells() * PuzzleGrid.CELL_SIZE), 1.0)
	spr.speed_scale = 0.0
	spr.frame = mini(int(ph * n), n - 1)

## `jump` der Stufe und der Leiter: so schnell, dass der Streifen in der Dauer der
## Bewegung abläuft, höchstens doppelt so schnell wie im Streifen (sonst flimmert
## die Leiter), mindestens im alten Verhältnis (1 / INKY_TEMPO).
func _jump_cadence(dur: float) -> void:
	var spr := scene.player_sprite
	if not spr.sprite_frames.has_animation("jump"):
		return
	var length := float(spr.sprite_frames.get_frame_count("jump")) \
		/ spr.sprite_frames.get_animation_speed("jump")
	_jump_scale = clampf(length / dur, 1.0 / INKY_TEMPO, 2.0)
	if spr.animation == &"jump":
		spr.speed_scale = _jump_scale * _speed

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
## Lauf T8, B2/B3: Der Zustand VOR der Aktion, die gerade abgespielt wird. Der Regelzustand
## steht beim Abspielen schon nach der Aktion; wo die Bahn eines Flugs zeichnen
## muss, was beim Wurf tödlich war (Dornen, offenes Wasser, Dunkel ...), steht es
## hier. Setzt der Aufrufer ihn nicht, bleibt jede Bahn, wie sie war.
var before_state: PuzzleState = null
var _play_before: PuzzleState = null

## Der Stand vor der Aktion, die gerade läuft (null, wenn der Aufrufer keinen gesetzt hat).
func play_before() -> PuzzleState:
	return _play_before

func play(events: Array) -> Dictionary:
	_play_before = before_state
	before_state = null
	var my_run := run_id
	var won: Dictionary = {}
	PinselArt.finish_reform(scene)
	action_seq += 1
	SoundBank.begin_action(action_seq)
	stop_slip()
	_settle_carry()
	scene.current_room().finish_elements()   # Lauf N12 W: Tür, Faltboden, Frosch springen ans Ende
	_catch_fx = null
	koi_started_at = -1.0
	catch_landed_at = -1.0
	var mute := _sound_plan(events)
	# Fliegt noch ein Wurf der vorigen Aktion, zeigen Platten und Türen ab
	# jetzt den echten Zustand (siehe RoomView._plate_state). Vor dem Staffeln dieser
	# Aktion (Lauf T7), sonst hielte ihre Warteschlange die Tür wieder zurück.
	if scene.current_room().has_holds():
		scene.current_room().release_followers()
		scene.current_room().refresh_elements(scene.state)
	var barrier := _stage(events)
	_prepare(events)
	# Was das Geschoss eines Wurfs bei seiner Ankunft selbst auslöst (Echo
	# entsteht, Pfütze füllt sich, Echo geht verloren): Index -> true.
	var owned: Dictionary = {}
	for i in events.size():
		var e: Dictionary = events[i]
		if my_run != run_id:
			return {}
		var type: String = e["t"]
		if i == barrier:
			await _barrier()
			if my_run != run_id:
				return {}
		if type != "step" and type != "ship_step":
			_streak = 0
		if not owned.has(i) and not mute.has(i):
			SoundBank.event(type)
		if type == "ship_step" and (i == 0 or events[i - 1]["t"] != "ship_step"):
			SoundBank.cue("ship")   # das Schiff fährt los
		if _koi_cue.has(i) and not owned.has(i):
			SoundBank.cue("koi")
		match type:
			"face":
				scene.set_facing(e["dir"])
			"step":
				var dur := maxf(STEP_TIME_MIN, STEP_TIME - STEP_ACCEL * _streak)
				scene.play_anim("run")
				_run_cadence(dur)
				await _player_to(e["to"], dur)
				_streak += 1
				if my_run == run_id:
					scene.fx.on_step(e["from"], e["to"])
			"step_up":
				await _climb(e["to"])
			"climb":
				scene.play_anim("jump")
				_jump_cadence(LADDER_TIME)
				await _player_to(e["to"], LADDER_TIME)
			"teleport":
				scene.player_node.position = scene.cell_pos(e["to"])
				await _wait(0.06)
			"fall":
				scene.current_room()._trace("fall_inky")
				scene.play_anim("fall")
				var cells: int = e["to"].y - e["from"].y
				await _player_to(e["to"], clampf(FALL_TIME * maxi(cells, 1), FALL_MIN, FALL_MAX),
					Tween.TRANS_QUAD, Tween.EASE_IN)
				if my_run != run_id:
					return {}
				scene.play_anim("land")
				_land_squash(cells)
				if _on_floor(events, i):
					scene.fx.landing(e["to"], cells)
					EmberArt.player_landed(scene, e["to"], cells)   # Welt 2: Wackeln, Fleck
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
			"frog":
				# Inky fliegt hier. Ein Echo fliegt als Geschoss (ShotFx), ein
				# geschobenes oder gefallenes Objekt im Objekt-Abgleich
				# (RoomView._fling_path); beide melden dem Frosch das Federn.
				if e["who"] == "player":
					await _fling_player(events, i)
			"ship_step":
				await _ship_step(events, i)
			"koi_move", "koi_turn":
				# Lauf N5, K: Fängt ein Koi das Echo dieses Wurfs, schwimmt er erst, wenn es da ist.
				if _catch_fx != null:
					await _catch_wait()
					if my_run != run_id:
						return {}
				if koi_started_at < 0.0:
					koi_started_at = clock
				await _koi_event(events, i)
			"scale_ride":
				# Lauf R1, B5: Inky fährt mit seiner Schale (Echos, Blöcke
				# und Brocken bewegt der Objekt-Abgleich).
				for c: Dictionary in e["cargo"]:
					if c["kind"] == "player":
						await _player_to(c["to"], SCALE_TIME, ScaleMotion.trans(), ScaleMotion.ease_type())
			"death":
				scene.current_room().action_end(scene.state)
				await _death(str(e.get("cause", "")))
				return {}
			"win":
				won = e
			"obj_gone":
				_snipped(e["at"])
				if bool(e.get("dark", false)):
					RainArt.event(scene, e)   # Welt 4: die Dunkelheit frisst ein Echo
			"washed", "cloud_held", "dark":
				RainArt.event(scene, e)   # Welt 4: Echo verläuft, Wolke ruckt an, das Dunkel wächst
			"ember":
				# Welt 2: Die Glut frisst (alle zugleich), was darauf stand, fällt
				# im Abgleich danach.
				EmberArt.event(scene, e)
				await _wait(0.12)
			"quench":
				if not owned.has(i):
					EmberArt.event(scene, e)
					await _wait(0.1)
			"crack":
				await _crack(e)
			"dark_end":
				# Abschlussraum `end: dark` (Lauf T2, 2.5): Das Dunkel schließt
				# sich um Inky, die Träne bleibt allein stehen. Danach kommt
				# `win` und der gewohnte Ablauf „Raum geschafft“.
				await _dark_end(e["at"])
			_:
				pass  # obj_fall/eaten/... deckt der Objekt-Resync ab
		if my_run != run_id:
			return {}
		scene.sync_board()
	if _has_crack_fall(events):
		# Der Brocken fällt noch durch die Lücke: Erst wenn er liegt, geht es weiter
		# (die stumme Szene `w2_risswand` kommt danach).
		await _objects_settle()
		if my_run != run_id:
			return {}
	scene.current_room().action_end(scene.state)
	_unstage_later()
	return won

func _has_crack_fall(events: Array) -> bool:
	for e: Dictionary in events:
		if e["t"] == "crack" and bool(e.get("fall", false)):
			return true
	return false

## Wartet (höchstens 2 s), bis kein Objekt der Szene mehr unterwegs ist.
func _objects_settle() -> void:
	var my_run := run_id
	var room := scene.current_room()
	var t := 0.0
	await get_tree().process_frame
	while room.objects_moving() and t < 2.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if my_run != run_id:
			return

# ---------------------------------------------------------------- Reihenfolge (Lauf T7, B3)

## Was auf eine Landung (oder einen Schritt auf eine Platte) folgt, wartet auf
## sie. Die Ereignisliste nennt zuerst den Auslöser, danach die Folgen der
## Regeln; die Darstellung hält die Folgen zurück, bis alles davor zu sehen war:
##   1. Das Echo fliegt und landet (oder hebt ab), Inky kommt an.
##   2. Die Platte wird sichtbar gedrückt (oder geht hoch).
##   3. Tür, Faltboden und Waagschale bewegen sich.
##   4. Erst dann fällt, was fallen muss: Inky (Ereignis `fall`), Echos, Blöcke
##      und Brocken (der Abgleich der Objekte, `RoomView._gate`).
## Die Regeln, ihre Ereignisse und der Zustand bleiben, wie sie sind.
## Auslöser und Folgen, nach Ereignisart:
const BARRIER_TRIGGER := ["statue", "fill", "suck", "step", "step_up", "climb", "teleport",
	"ship_step", "koi_move", "echo_lost", "jam"]
const BARRIER_FOLLOW := ["fall", "obj_fall", "scale_ride", "ember"]
## Längste Zeit, die ein Warten auf die Landung dauern darf.
const BARRIER_MAX := 2.0

## Nur für Belegbilder „vorher“: schaltet die Reihenfolge nach der Landung ab
## (alles startet wie vor Lauf T7). Im Spiel immer false.
static var order_legacy := false

## Nur für Belege „vorher“ (Lauf N5, K): schaltet das Warten der Koi auf das Geschoss und die
## tiefere Landung auf dem Koi ab (alles wie vor N5). Im Spiel immer false.
static var catch_legacy := false

## Index des ersten Ereignisses, das auf einen Auslöser folgt und etwas fallen
## lässt (-1 = keins: dann bleibt alles, wie es war).
static func find_barrier(events: Array) -> int:
	var seen := false
	for i in events.size():
		var t: String = events[i]["t"]
		if seen and BARRIER_FOLLOW.has(t):
			return i
		if BARRIER_TRIGGER.has(t):
			seen = true
	return -1

## Beginn der Aktion: Türen, Faltböden und Waage warten auf die Platte, die
## Objekte, die nach der Landung fallen, auf die Folgen (siehe oben).
## Rückgabe: der Index des Ereignisses, vor dem gewartet wird (-1 = keins).
func _stage(events: Array) -> int:
	var room := scene.current_room()
	if order_legacy:
		room.end_staging()
		return -1
	var barrier := find_barrier(events)
	var fall_to: Dictionary = {}
	var scale_to: Dictionary = {}
	var push := 0.0
	for i in events.size():
		var e: Dictionary = events[i]
		match str(e["t"]):
			"obj_fall":
				if barrier >= 0 and i >= barrier:
					fall_to.erase(e["from"])
					fall_to[e["to"]] = true
			"scale_ride":
				for c: Dictionary in e["cargo"]:
					if c["kind"] == "player":
						continue
					scale_to[c["to"]] = SCALE_TIME
					if barrier >= 0 and i >= barrier:
						fall_to[c["to"]] = true
			"push":
				if e["kind"] == "b" or e["kind"] == "w":
					push = maxf(STEP_TIME_MIN, STEP_TIME - STEP_ACCEL * _streak)
	room.begin_staging(scene.state.clone(), fall_to, scale_to, push)
	var stops: Dictionary = {}
	for e: Dictionary in events:
		if e["t"] == "crack" and bool(e.get("fall", false)) and not bool(e.get("gone", false)):
			stops[e["to"]] = {"at": e["at"], "from": e["from"]}
	room.set_crack_stops(stops)
	for e: Dictionary in events:
		if e["t"] == "crack" and bool(e.get("fall", false)) and bool(e.get("gone", false)):
			room.hold_boulders = true
	return barrier

## Vor dem ersten Ereignis, das etwas fallen lässt: die Landung abwarten, die
## Platte, dann Tür und Faltboden, dann geht es los. Kostet nur Zeit, wenn wirklich
## etwas wartet.
func _barrier() -> void:
	var my_run := run_id
	var room := scene.current_room()
	var t0 := clock
	var t := 0.0
	while room.landing_pending() and t < BARRIER_MAX:
		await get_tree().process_frame
		if my_run != run_id:
			return
		t += get_process_delta_time()
	var plate := room.plate_settle_left()
	if plate > 0.0:
		await _wait(plate)
		if my_run != run_id:
			return
	var moving := room.release_followers()
	if moving > 0.0:
		await _wait(moving)
		if my_run != run_id:
			return
	room.release_gate()
	waited += clock - t0

## Wie lange die Aktionen insgesamt vor einem Wartepunkt gewartet haben (Tests).
var waited := 0.0

## Ende der Liste ohne Wartepunkt: Die Platte hat sich eben erst bewegt, Tür und
## Faltboden folgen gleich danach, ohne die Eingabe aufzuhalten. Die nächste
## Aktion räumt alles Übrige ab (`RoomView.begin_staging`).
func _unstage_later() -> void:
	var room := scene.current_room()
	var wait := room.plate_settle_left()
	if wait <= 0.0:
		room.end_staging()
		return
	var tw := tween()
	tw.tween_interval(wait)
	tw.tween_callback(func() -> void:
		if is_instance_valid(room):
			room.end_staging())

## Ton-Auftrag: Was die Ereignisliste für den Ton bedeutet, ohne die Regeln zu
## fragen. Rückgabe: Indizes, deren Regelton entfällt (`obj_gone` eines Blocks
## oder Brockens ist kein verlorenes Echo; im Wasser klingt `dissolve`, siehe
## RoomView._dissolve_in_water). Nebenbei `_koi_cue`: Indizes, an denen etwas
## auf einem Koi landet (Sturz, Fall eines Objekts, Schritt auf ihn) oder von
## ihm abgestreift wird. Ein Koi steht zu Beginn der Aktion dort, wo sein
## Ereignis (koi_move "from", koi_turn "at") ihn nennt.
func _sound_plan(events: Array) -> Dictionary:
	var room := scene.current_room()
	var mute: Dictionary = {}
	_koi_cue = {}
	var koi: Dictionary = {}
	var moved: Dictionary = {}    # Zelle eines geschobenen Blocks/Brockens zuletzt
	for e: Dictionary in events:
		match str(e["t"]):
			"koi_move":
				koi[e["from"]] = true
			"koi_turn":
				koi[e["at"]] = true
	for i in events.size():
		var e: Dictionary = events[i]
		match str(e["t"]):
			"push":
				if e["kind"] == "b" or e["kind"] == "o":
					moved[e["to"]] = true
			"obj_roll":
				moved.erase(e["from"])
				moved[e["to"]] = true
			"obj_gone":
				var kind := room.object_kind_at(e["at"])
				if moved.has(e["at"]) or kind == "b" or kind == "o":
					mute[i] = true
			"fall", "obj_fall", "step", "step_up":
				if koi.has((e["to"] as Vector2i) + Vector2i.DOWN):
					_koi_cue[i] = true
			"koi_move":
				if not (e.get("shed", []) as Array).is_empty():
					_koi_cue[i] = true
	return mute

## Die Schere zerschneidet Tinte in ihrer Zelle: Bis hierhin war das Echo noch
## zu sehen (RoomView.hold_gone).
func _snipped(cell: Vector2i) -> void:
	var room := scene.current_room()
	if room.release_gone(cell):
		_slash(room.cell_center(cell), PuzzleGrid.CELL_SIZE)

func _player_to(cell: Vector2i, dur: float, trans := Tween.TRANS_LINEAR,
		ease := Tween.EASE_IN_OUT) -> void:
	var tw := tween()
	tw.tween_property(scene.player_node, "position", scene.cell_pos(cell), dur) \
		.set_trans(trans).set_ease(ease)
	await tw.finished

## Eine Stufe hinauf (Runde 5, F3). Keine Diagonale: Inky greift an die Kante,
## zieht sich hoch und richtet sich oben auf. Auf ein eigenes Echo fließt er als
## Tintenstrang hinauf — es ist ein Teil von ihm. Lauf T7, B1: Der gezeichnete
## Weg ist genau der der Regel: erst senkrecht in die Zelle über Inky (x bleibt
## stehen), dann seitlich auf die Stufe. Stirbt er in der Zelle über sich
## (`to` ist diese Zelle, die Stufe selbst steht in `goal`), endet die Bewegung
## dort, und der Tod spielt an dieser Stelle. Dauer CLIMB_TIME (mit INKY_TEMPO);
## die Regeln stehen längst fest, der Input-Puffer gilt weiter.
const CLIMB_TIME := 0.23 * INKY_TEMPO

func _climb(to: Vector2i) -> void:
	var my_run := run_id
	var node := scene.player_node
	var spr := scene.player_sprite
	var start := node.position
	var end := scene.cell_pos(to)
	var up := Vector2(start.x, end.y)     # die Zelle über Inky, senkrecht darüber
	var cs := PuzzleGrid.CELL_SIZE
	var base := scene.player_scale
	var sx := signf(spr.scale.x) if spr.scale.x != 0.0 else 1.0
	var below := to + Vector2i(0, 1)
	var on_echo: bool = scene.state != null \
		and (scene.state.statues.has(below) or scene.state.wet.has(below))
	var tw := tween()
	var T := INKY_TEMPO
	var sideways := absf(end.x - start.x) > 0.5   # nicht, wenn er über sich stirbt
	scene.play_anim("jump")
	_jump_cadence(CLIMB_TIME)
	var trail: CPUParticles2D = null
	if on_echo:
		# zerfließen, an der Tinte hinauf, oben wieder formen
		trail = _make_trail(Color(Skins.color(), 0.55), 0.06, 0.12)
		node.add_child(trail)
		tw.tween_property(spr, "scale", Vector2(absf(base.x) * 0.5 * sx, absf(base.y) * 1.3), 0.06 * T)
		tw.tween_property(node, "position", up, 0.09 * T) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if sideways:
			tw.tween_property(node, "position", end, 0.06 * T)
		tw.parallel().tween_property(spr, "scale", Vector2(absf(base.x) * sx, absf(base.y)), 0.08 * T) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		# greifen: strecken, ohne die Zelle zu verlassen
		tw.tween_property(spr, "scale", Vector2(absf(base.x) * 0.9 * sx, absf(base.y) * 1.2), 0.05 * T)
		# hochziehen: senkrecht in die Zelle über sich, kurz gestaucht
		tw.tween_property(node, "position", up, 0.1 * T) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(spr, "scale", Vector2(absf(base.x) * 1.08 * sx, absf(base.y) * 0.82), 0.1 * T)
		# aufrichten: seitlich auf die Fläche, zurück in die Form
		if sideways:
			tw.tween_property(node, "position", end, 0.08 * T) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(spr, "scale", Vector2(absf(base.x) * sx, absf(base.y)), 0.08 * T) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	if is_instance_valid(trail):
		_release_trail(trail)
	if my_run != run_id:
		return
	node.position = end

## Lauf T5, 1.1: Kopfschütteln vor einem alten Echo: Inky schaut hin, dann
## dreimal weg und hin, danach wieder wie vorher. Reine Geste, keine Aktion;
## nicht bei „Bewegung reduzieren“ (dann bleiben nur Meldung und Ton).
const SHAKE_STEP := 0.09

func shake_head(toward: int) -> void:
	if ObjectArt.reduced() or scene.state == null or scene.player_sprite == null:
		return
	stop_slip()
	var before := scene.facing()
	var dir := toward if toward != 0 else before
	var tw := tween()
	tw.tween_callback(scene.set_facing.bind(dir))
	for i in 3:
		tw.tween_interval(SHAKE_STEP)
		tw.tween_callback(scene.set_facing.bind(-dir if i % 2 == 0 else dir))
	tw.tween_interval(SHAKE_STEP)
	tw.tween_callback(scene.set_facing.bind(before))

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
const SLIP_TIME := 0.34 * INKY_TEMPO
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
	return not PuzzleRules.is_ladder(scene.data, scene.state, events[i]["to"])

# ---------------------------------------------------------------- Frosch, Schiff, Koi

## Das Schiff der laufenden Fahrt (von `_prepare` übernommen).
var _ride_ship: PaperArt.ShipNode
## Die Fracht der Fahrt: [{"src", "at", "to"}], Zellen beim Start, gerade jetzt
## und am Ende der Fahrt.
var _ride_cargo: Array = []
## Index des letzten Koi-Ereignisses der laufenden Liste (-1 = keins).
var _last_koi := -1
## Ein Koi trägt Inky noch, während schon wieder Eingaben zählen.
var _carry: Tween
var _carry_to := Vector2.INF

## Trägt ein Koi Inky noch aus der vorigen Aktion, steht er jetzt am Ziel.
func _settle_carry() -> void:
	if _carry != null and _carry.is_valid():
		_carry.kill()
		scene.player_node.position = _carry_to
	_carry = null

## Vor dem Abspielen: Der Zustand steht schon fest, der Raum würde beim
## ersten Abgleich alles sofort an sein Ziel setzen. Was die Ereignisse dieser
## Liste erst später bewegen, wird hier festgehalten: das Schiff einer Fahrt,
## die Koi samt dem, was sie tragen, und die Froschsprünge von Objekten, die
## kein Wurf sind (geschobener Block, nasses Echo, etwas, das hinabfällt).
func _prepare(events: Array) -> void:
	var room := scene.current_room()
	if scene.data.has_w4:
		RainArt.prepare(room, events)
	if scene.data.has_ember or scene.data.has_crack:
		EmberArt.prepare(room, events)   # Welt 2: Glut und rissige Wand warten auf ihr Ereignis
	_hold_frog_counts(room, events)
	_ride_ship = null
	_ride_cargo = []
	_last_koi = -1
	var chains: Array = []
	var in_throw := false
	var ship_from := Vector2i(-1, -1)
	var ship_to := Vector2i(-1, -1)
	# Blöcke und Brocken dieser Aktion: Zelle des Nodes -> Zelle zuletzt
	var moved: Dictionary = {}
	for i in events.size():
		var e: Dictionary = events[i]
		match str(e["t"]):
			"push":
				if e["kind"] == "b" or e["kind"] == "o":
					moved[e["from"]] = e["to"]
			"obj_roll":
				for k: Vector2i in moved:
					if moved[k] == e["from"]:
						moved[k] = e["to"]
			"obj_gone":
				if not moved.values().has(e["at"]):
					moved[e["at"]] = e["at"]
			"throw":
				in_throw = true
			"statue", "fill", "echo_lost", "jam":
				in_throw = false
			"ship_step":
				if ship_from.x < 0:
					ship_from = e["from"]
				ship_to = e["to"]
				for c: Dictionary in e["cargo"]:
					var known := false
					for ride: Dictionary in _ride_cargo:
						if ride["to"] == c["from"]:
							ride["to"] = c["to"]
							known = true
							break
					if not known:
						_ride_cargo.append({"src": c["from"], "at": c["from"], "to": c["to"]})
			"obj_gone":
				if scene.data.scissors.has(e["at"]):
					room.hold_gone(e["at"])
			"koi_move", "koi_turn":
				_last_koi = i
				for c: Dictionary in e.get("carried", []):
					if c["kind"] != "player":
						room.hold_carry(c["from"], c["to"])
			"frog":
				if e["who"] != "obj" or in_throw:
					continue
				var kind := "b" if e["kind"] == "b" else "e"
				if int(e["n"]) > 1 and not chains.is_empty() and chains[-1]["kind"] == kind:
					(chains[-1]["jumps"] as Array).append(e)
				else:
					chains.append({"kind": kind, "jumps": [e]})
	for k: Vector2i in moved:
		var water := _water_below(moved[k])
		if water.x >= 0:
			room.sink_into_water(k, water)
	if ship_from.x >= 0:
		_ride_ship = room.ship_ride(ship_from, ship_to)
	for ride: Dictionary in _ride_cargo:
		room.hold_carry(ride["src"], ride["to"])
	room.koi_hold(_last_koi >= 0)
	room.set_flings(chains)

## Lauf T4 B (`frog_uses`): Die Zahl über jedem Frosch bleibt auf dem Stand vor
## der Aktion, bis er springt (der Zustand steht schon am Ende der Aktion).
## Vorher = übrige Würfe jetzt plus die Würfe dieser Aktion.
func _hold_frog_counts(room: RoomView, events: Array) -> void:
	if scene.data.frog_uses <= 0:
		return
	var thrown: Dictionary = {}
	for e: Dictionary in events:
		if str(e["t"]) == "frog" and not (e["path"] as Array).is_empty():
			thrown[e["frog"]] = int(thrown.get(e["frog"], 0)) + 1
	for c: Vector2i in thrown:
		room.frog_hold(c, PuzzleRules.frog_left(scene.data, scene.state, c) + int(thrown[c]))

## Lauf D, 4.4: Fällt, was in `cell` zuletzt war, ins offene Wasser? Gesucht
## wird im Endzustand nach unten bis zur ersten festen Zelle; steht das Ding
## noch (es ist selbst fest), ist es nicht versunken. (-1, -1) = nein.
func _water_below(cell: Vector2i) -> Vector2i:
	var data := scene.data
	var c := cell
	while data.in_bounds(c):
		if PuzzleRules.open_water(data, scene.state, c):
			return c
		if PuzzleRules.is_solid(data, scene.state, c):
			break
		c += Vector2i.DOWN
	return Vector2i(-1, -1)

## Bewegt ein späteres Ereignis der Liste Inky noch (oder endet der Raum)?
func _player_moves_after(events: Array, i: int) -> bool:
	for j in range(i + 1, events.size()):
		var e: Dictionary = events[j]
		match str(e["t"]):
			"fall", "teleport", "death", "win", "step", "step_up", "climb", "ship_step":
				return true
			"frog":
				if e["who"] == "player":
					return true
			"koi_move":
				if e["player"]:
					return true
	return false

## Der Frosch wirft Inky: ducken, dann den Bahnzellen entlang
## (PaperArt.flight_point) bis zur Endzelle. Lauf D, 1.2: Ist der Flug
## verkürzt, stößt er am Hindernis an ("hit"), dann fällt er (eigenes
## Ereignis "fall"); ist schon die erste Bahnzelle belegt, hüpft er nur.
## Stirbt er in einer Bahnzelle, endet der Flug dort. Gehört zur auslösenden
## Aktion wie ein Sturz.
func _fling_player(events: Array, i: int) -> void:
	var my_run := run_id
	var e: Dictionary = events[i]
	var path: Array = e["path"]
	var pts: Array = [scene.cell_pos(e["from"])]
	for c: Vector2i in path:
		pts.append(scene.cell_pos(c))
	var n := path.size()
	var cut := 1.0
	var lands := true
	var dies := false
	for j in range(i + 1, events.size()):
		var later: Dictionary = events[j]
		var t := str(later["t"])
		if t == "death":
			for k in n - 1:
				if later["at"] == path[k]:
					cut = float(k + 1) / float(n)
			lands = false
			dies = true
			break
		if t == "fall" or t == "teleport":
			lands = false
			break
		if t == "frog" and later["who"] == "player":
			break
	scene.current_room().frog_spring(e["frog"], int(e.get("left", -1)))
	scene.play_anim("jump")
	var node := scene.player_node
	var hit: Vector2i = e.get("hit", Vector2i(-1, -1))
	# Lauf T8, B3: Das Bild streift die Ecke einer tödlichen Zelle nicht (Stand vor der Aktion).
	var dodge: Dictionary = {}
	if _play_before != null and n > 0:
		var room := scene.current_room()
		var end_i := ShotArc.frog_end_index(cut, n)
		var mirror := 1 if scene.player_sprite.scale.x < 0.0 else 0
		var res := ArcPlans.frog_get(room.data, _play_before, ShotArc.origin_of(room), ArcPrefetch.inky_tag(mirror),
			ArcPrefetch.inky_fig(scene, mirror, cut), pts, cut, [e["from"], path[end_i]], false, "inky", "",
			ArcPrefetch.inky_prep(scene, mirror))
		if str(res.get("status", "")) == "ausgewichen":
			dodge = res["dodge"]
			ShotArc.dodged += 1
		elif str(res.get("status", "")) == "bleibt":
			ShotArc.failed += 1
	var tw := tween()
	tw.tween_interval(0.03)
	if n > 0:
		tw.tween_method(func(t: float) -> void:
			node.position = ShotArc.frog_point(pts, t, dodge), 0.0, cut, PaperArt.FLING_TIME * cut)
	if hit.x >= 0 and not dies:
		var at: Vector2 = pts[n]
		var hp := scene.cell_pos(hit)
		tw.tween_method(func(t: float) -> void:
			node.position = PaperArt.impact_point(at, hp, t), 0.0, 1.0, PaperArt.IMPACT_TIME)
		tw.tween_callback(func() -> void:
			scene.current_room().cue("frog_bonk")
			scene.fx.dust(at.lerp(hp, 0.5)))
	await tw.finished
	if my_run != run_id:
		return
	node.position = ShotArc.frog_point(pts, cut, dodge) if n > 0 else pts[0]
	if lands:
		scene.play_anim("land")
		_land_squash(1)
		scene.fx.landing(e["to"], 1)

## Eine Zelle Schiffsfahrt: Schiff, Inky und Fracht gleiten gemeinsam weiter.
func _ship_step(events: Array, i: int) -> void:
	var my_run := run_id
	var e: Dictionary = events[i]
	var room := scene.current_room()
	var dur := maxf(STEP_TIME_MIN, STEP_TIME - STEP_ACCEL * _streak)
	scene.play_anim("idle")
	var ship := _ride_ship
	var tw := tween()
	tw.tween_property(scene.player_node, "position", scene.cell_pos(e["player_to"]), dur)
	if is_instance_valid(ship):
		if not ObjectArt.reduced():
			ship.rotation = 0.06 * float(e["dir"])   # der Bug hebt sich in der Fahrt
		tw.parallel().tween_property(ship, "position", room.grid.cell_center(e["to"]), dur)
	for c: Dictionary in e["cargo"]:
		for ride: Dictionary in _ride_cargo:
			if ride["at"] != c["from"]:
				continue
			ride["at"] = c["to"]
			var node := room.carried_node(ride["src"], ride["to"])
			if node != null:
				tw.parallel().tween_property(node, "position", room.grid.cell_center(c["to"]), dur)
			break
	await tw.finished
	if my_run != run_id:
		return
	_streak += 1
	if i + 1 < events.size() and events[i + 1]["t"] == "ship_step":
		return
	# die Fahrt ist zu Ende: Schiff und Fracht gehören wieder dem Raum
	for ride: Dictionary in _ride_cargo:
		room.land_carry(ride["to"])
	_ride_cargo = []
	if is_instance_valid(ship):
		ship.driven = false
		ship.rotation = 0.0
		ship.position = room.grid.cell_center(ship.cell)
	_ride_ship = null

## Lauf N5, K: Wartet, bis das Geschoss über dem Fangfeld angekommen ist (höchstens BARRIER_MAX).
## Ein Abbruch (Undo, Neustart) räumt das Geschoss weg; dann geht es sofort weiter.
func _catch_wait() -> void:
	var my_run := run_id
	var fx := _catch_fx
	var t := 0.0
	while is_instance_valid(fx) and not fx.landed and t < BARRIER_MAX:
		await get_tree().process_frame
		if my_run != run_id:
			return
		t += get_process_delta_time()
	_catch_fx = null

## Der Koi schwimmt (oder dreht um) und trägt mit, was auf ihm steht. Läuft
## nebenher; gewartet wird nur, wenn die Liste Inky danach noch bewegt (Sturz,
## Tod, Ausgang), damit das am richtigen Ort geschieht.
func _koi_event(events: Array, i: int) -> void:
	var my_run := run_id
	var e: Dictionary = events[i]
	var room := scene.current_room()
	room.koi_event(e, scene.state)
	if i >= _last_koi:
		room.koi_hold(false)
	if e["t"] != "koi_move" or not e["player"]:
		return
	var target := Vector2.ZERO
	for c: Dictionary in e["carried"]:
		if c["kind"] == "player":
			target = scene.cell_pos(c["to"])
	var tw := tween()
	tw.tween_property(scene.player_node, "position", target, PaperArt.KOI_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if _player_moves_after(events, i):
		await tw.finished
		if my_run == run_id:
			scene.player_node.position = target
		return
	_carry = tw
	_carry_to = target

## Landung: kurz stauchen, zurückfedern. Tiefe Fälle stauchen stärker.
## Läuft nebenher und hält die nächste Aktion nicht auf.
func _land_squash(cells: int) -> void:
	var spr := scene.player_sprite
	var base := absf(scene.player_scale.y)
	var amount := clampf(0.10 + 0.04 * float(cells), 0.10, 0.26)
	var tw := tween()
	if PinselArt.soft_landing(scene):
		# Welt 5: weich. Nur ein leises, langsames Einsinken, kein Zurückfedern
		# über die Ruhelage hinaus (kein Wackeln); nicht bei „Bewegung reduzieren“.
		if ObjectArt.reduced():
			return
		tw.tween_property(spr, "scale:y", base * (1.0 - amount * 0.5), 0.09) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(spr, "scale:y", base, 0.2) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		return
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
	fx.before = _play_before
	fx.facing = scene.facing()
	fx.entry = to
	fx.rest = to
	# Was aus dem Wurf wird, steht weiter hinten in derselben Liste.
	for j in range(index + 1, events.size()):
		var ev: Dictionary = events[j]
		var t: String = ev["t"]
		if t == "frog":
			# Das Echo landet auf einem Frosch: Das Geschoss fliegt den Bogen.
			fx.flings.append(ev)
			owned[j] = true
			continue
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
	if fx.outcome == "statue" and _play_before != null and not catch_legacy \
			and KoiCatch.field_of(_play_before, fx.rest) != KoiCatch.NONE:
		# Lauf N5, K: Das Echo landet auf einem Koi. Es liegt tiefer (wie auf Deck gezeichnet),
		# und die Koi schwimmen erst, wenn das Geschoss da ist.
		fx.rest_drop = PaperArt.koi_drop(room.n7_welt)
		fx.catches = true
		_catch_fx = fx
	elif fx.outcome == "statue":
		# Lauf N15 A3: Landet das Echo auf einer Ranke (oder auf etwas, das darauf steht), kommt das Geschoss
		# dort an, wo es gezeichnet wird.
		var at: Vector2i = fx.rest
		while PuzzleRules.obj_at(scene.state, at + Vector2i.DOWN) != "":
			at += Vector2i.DOWN
		if PuzzleRules.stroke_at(scene.data, scene.state, at + Vector2i.DOWN) == 1:
			fx.rest_drop = PaperArt.STROKE_DROP
	if fx.outcome == "statue":
		# Landet das Echo auf einem Koi, trägt er es in derselben Aktion weiter:
		# Das Geschoss kommt dort an, wo das Echo danach steht.
		for j in range(index + 1, events.size()):
			var ev: Dictionary = events[j]
			if ev["t"] != "koi_move":
				continue
			var found := false
			for c: Dictionary in ev["carried"]:
				if (c["kind"] == "s" or c["kind"] == "w") and c["from"] == fx.rest:
					fx.carry_to = c["to"]
					room.move_echo_hold(fx.rest, fx.carry_to)
					found = true
					break
			if found:
				break
	if fx.outcome == "statue" and fx.carry_to.x < 0:
		_tear_after(fx, events, index, owned)
	if fx.outcome == "statue" and fx.carry_to.x < 0 and fx.tear_cell.x < 0:
		# Lauf N12 B5: Landet das Echo auf einer Waagschale, fährt es danach mit ihr (scale_ride):
		# Es entsteht dort, wo es landet, und der Objekt-Abgleich fährt es mit der Schale. Bis zur
		# Landung bleibt auch die Zielzelle leer (sonst stünde es schon vor der Landung unten).
		for j in range(index + 1, events.size()):
			var ev: Dictionary = events[j]
			if ev["t"] != "scale_ride":
				continue
			for c: Dictionary in ev["cargo"]:
				if (c["kind"] == "s" or c["kind"] == "w") and c["from"] == fx.rest:
					fx.ride_to = c["to"]
					room.hold_echo(fx.ride_to, action_seq)
					break
			if fx.ride_to.x >= 0:
				break
	if fx.outcome == "statue" and scene.data.has_ember:
		# Welt 2: Das Echo landet auf der Glut und löscht sie. Das zeigt das
		# Geschoss bei seiner Ankunft (EmberArt.quench).
		for j in range(index + 1, events.size()):
			var ev: Dictionary = events[j]
			if ev["t"] == "quench" and ev["echo"] == fx.spawn_cell():
				fx.quench_at = ev["at"]
				owned[j] = true
				break
	fx.wut = EmberArt.wut(scene)
	fx.pace = WUT_THROW if fx.wut else PinselArt.throw_pace(scene)   # Welt 5: 15 % langsamer
	scene.effects.add_child(fx)
	fx.windup(scene.play_once("throw", 0, _speed * fx.pace))
	scene.fx.watch_shot(fx)
	await _wait(0.2)

## Seidenpapier (Lauf D, 4.1): Landet das geworfene Echo auf dünnem Papier,
## reißt es darunter, und das Echo fällt weiter. Reihenfolge im Bild: Flug,
## Aufschlag auf dem Papier, das Papier reißt, erst dann fällt das Echo. Bis
## dahin halten Raum und Papier still (hold_echo am Ziel, hold_paper).
func _tear_after(fx: ShotFx, events: Array, index: int, owned: Dictionary) -> void:
	var room := scene.current_room()
	var paper := fx.rest + Vector2i.DOWN
	var broke := false
	for j in range(index + 1, events.size()):
		var ev: Dictionary = events[j]
		var t: String = ev["t"]
		if t == "paper_break" and ev["at"] == paper:
			broke = true
		elif broke and t == "obj_fall" and ev["from"] == fx.rest:
			fx.tear(paper, ev["to"], false)
			room.move_echo_hold(fx.rest, ev["to"])
			room.hold_paper(paper)
			return
		elif broke and t == "fill" and ev.get("from", Vector2i(-1, -1)) == fx.rest:
			fx.tear(paper, ev["at"], true)
			room.move_echo_hold(fx.rest, ev["at"])
			room.hold_fill(ev["at"])
			room.hold_paper(paper)
			owned[j] = true
			return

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
	fx.before = _play_before
	fx.entry = from
	fx.rest = from
	fx.echo = room.take_echo(from)
	if fx.echo != null:
		room.hold_lift(from)   # die Platte darunter geht erst hoch, wenn es oben ist
	scene.effects.add_child(fx)
	if room.stroke_layer != null and room.stroke_layer.owns(from):
		# Lauf N14 A1: Der Tropfen der Ranke fliegt selbst zu Inky (StrokeLayer); hier fliegt nichts mit.
		fx.spr.visible = false
		fx.catch_anim = false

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
	## Stand vor der Aktion (LevelAnimator.before_state), Grundlage fürs Ausweichen.
	var before: PuzzleState
	## Lauf T8: Ausweichbeule des ersten Bogens ({} = alter Bogen) und was die Planung sagte.
	var dodge: Dictionary = {}
	var plan_status := ""
	var kind := "throw"       # "throw" oder "return"
	var facing := 1
	var entry := Vector2i.ZERO   # Zielzelle des Bogens (Wurf) / Echo-Zelle (Rückflug)
	var rest := Vector2i.ZERO    # wo die Tinte am Ende liegt
	var outcome := ""            # "statue", "fill", "lost", "" (Klemme)
	var ride_to := Vector2i(-1, -1)   # Lauf N12 B5: Zelle, in die die Waagschale das gelandete Echo fährt
	var fill_from := Vector2i.ZERO
	var echo: EchoSprite         # das zerfließende Echo (Rückflug)
	var catch_anim := true       # Rückflug endet mit `suck`
	## Froschsprünge des Echos (frog-Ereignisse), in der Reihenfolge der Regeln.
	## Lauf T7, B2: Ein Wurf bleibt, wie er war; die Bögen rechnen darum die
	## Verlangsamung von Inkys Flug wieder heraus.
	var flings: Array = []
	## Ein Koi trägt das gelandete Echo in derselben Aktion hierhin.
	var carry_to := Vector2i(-1, -1)
	## Lauf N5, K: Das Echo landet auf einem Koi (Fangfeld). `rest_drop`: so viel tiefer liegt es
	## dort. `landed`: das Geschoss ist über dem Fangfeld angekommen (die Koi dürfen schwimmen).
	var catches := false
	var rest_drop := 0.0
	var landed := false
	## Welt 2: Das Echo landet auf dieser Glut und löscht sie ((-1, -1) = nein).
	var quench_at := Vector2i(-1, -1)
	## Welt 2: härterer Wurf (WUT_THROW), größerer Spritzer, Fleck an der Wand.
	var wut := false
	## Tempo des Wurfs (Faktor): Welt 2 schneller (WUT_THROW), Welt 5 langsamer.
	var pace := 1.0
	## Flugdauer des ersten Bogens in Sekunden (Tests).
	var flight_time := 0.0
	## Seidenpapier (4.1): Nach dem Aufschlag reißt das Papier `tear_cell`, und
	## das Echo fällt nach `tear_to` (in eine Pfütze, wenn `tear_fill`).
	var tear_cell := Vector2i(-1, -1)
	var tear_to := Vector2i(-1, -1)
	var tear_fill := false
	var spr: AnimatedSprite2D
	## 0 wartet (Ausholen / Zerfließen), 1 Bogen, 2 Fall, 3 Strecke danach
	## (Froschbogen, Fall dazwischen, vom Koi getragen)
	var phase := 0
	## Rückflug: Das Echo ist abgehoben, die Platte unter ihm darf hoch.
	var _lifted := false
	var _legs: Array = []
	var _leg: Dictionary = {}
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
		spr.sprite_frames = EchoSprite.drawn_frames()
		var sc := EchoSprite.art_scale() * LevelAnimator.SHOT_SCALE
		spr.scale = Vector2(sc, sc)
		if EchoSkin.active():
			spr.material = null   # Lauf N3: das Geschoss ist im Stil des Skins gebacken (wie das Echo, das daraus wird)
		else:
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

	## Wo das Geschoss auf einer Zelle liegen bleibt (auf dem Koi tiefer, wie das Echo dort steht).
	func _rest_point(cell: Vector2i) -> Vector2:
		var ride := 0.0
		if catches:
			for koi in room.koi_nodes():
				if koi.cell == cell + Vector2i.DOWN:
					ride = koi.rise()
		return _floor_point(cell) + Vector2(0, rest_drop + ride if cell == rest or cell == carry_to else 0.0)

	func _process(delta: float) -> void:
		var speed := anim.tail_speed(seq)
		match phase:
			0:
				if kind == "throw":
					var ps := scene.player_sprite
					if not _has_windup or ps.animation != &"throw" \
							or ps.frame >= LevelAnimator.THROW_RELEASE_FRAME or speed >= LevelAnimator.RUSH:
						_launch_throw()
				else:
					if not _lifted and (not is_instance_valid(echo) \
							or echo.dissolve_progress() >= LevelAnimator.LIFT_AT \
							or speed >= LevelAnimator.RUSH):
						_lifted = true
						room.release_lift(entry)
					if not is_instance_valid(echo) or echo.dissolve_progress() >= 0.7 \
							or speed >= LevelAnimator.RUSH:
						_launch_return()
			1:
				if kind == "return":
					_b = _catch_point()
				_t += delta * speed / _dur
				var t := minf(_t, 1.0)
				_place(ShotArc.throw_point(_a, _b, _lift, dodge, t),
					ShotArc.throw_tangent(_a, _b, _lift, dodge, t))
				spr.modulate.a = lerpf(_alpha0, 1.0, minf(t * 3.0, 1.0))
				if _t >= 1.0:
					if kind == "throw" and first_stop() != entry:
						_begin_drop()
					else:
						_next(speed)
			2:
				_t += delta * speed / _dur
				var t2 := minf(_t, 1.0)
				_place(_a.lerp(_b, t2 * t2), Vector2.DOWN)
				if _t >= 1.0:
					_next(speed)
			3:
				_t += delta * speed / _dur
				var t3 := minf(_t, 1.0)
				var lift := float(_leg["lift"])
				if _leg.has("pts"):
					var pts: Array = _leg["pts"]
					var cut := float(_leg["cut"])
					var ld: Dictionary = _leg.get("dodge", {})
					var p := ShotArc.frog_point(pts, t3 * cut, ld)
					_place(p, ShotArc.frog_point(pts, minf(t3 * cut + 0.02, 1.0), ld) - p
						if t3 * cut < 0.98 else p - ShotArc.frog_point(pts, t3 * cut - 0.02, ld))
				elif _leg.has("hit"):
					_place(PaperArt.impact_point(_b, _leg["hit"], t3), Vector2.ZERO)
				elif lift > 0.0:
					var tt := t3 * float(_leg["cut"])
					_place(_a.lerp(_b, tt) + Vector2(0, -lift * 4.0 * tt * (1.0 - tt)),
						(_b - _a) + Vector2(0, -lift * 4.0 * (1.0 - 2.0 * tt)))
				elif bool(_leg.get("fall", false)):
					_place(_a.lerp(_b, t3 * t3), Vector2.DOWN)
				else:
					_place(_a.lerp(_b, t3), _b - _a)
				if _t >= 1.0:
					_next(speed)

	## Wo der Wurf zum ersten Mal liegen bleibt: auf dem ersten Frosch, sonst
	## am Ende.
	func first_stop() -> Vector2i:
		return rest if flings.is_empty() else (flings[0]["from"] as Vector2i)

	func tear(paper: Vector2i, to: Vector2i, fill: bool) -> void:
		tear_cell = paper
		tear_to = to
		tear_fill = fill

	## Wo das Echo entsteht (nach einem Koi: dort, wohin er es getragen hat).
	func spawn_cell() -> Vector2i:
		return carry_to if carry_to.x >= 0 else rest

	## Die Strecken nach dem ersten Liegenbleiben: je Froschsprung ein Bogen
	## (der letzte endet in der Bogenzelle, wenn das Echo dort verloren geht),
	## dazwischen und danach Fall, zuletzt die Zelle, die ein Koi es trägt.
	func _build_legs() -> void:
		_legs.clear()
		var cur := first_stop()
		for n in flings.size():
			var f: Dictionary = flings[n]
			var from: Vector2i = f["from"]
			var to: Vector2i = f["to"]
			if from != cur:
				_legs.append({"b": _floor_point(from), "lift": 0.0, "cut": 1.0, "fall": true,
					"dur": clampf(0.045 * float(from.y - cur.y), 0.04, 0.25)})
			# Lauf D, 1.2: den Bahnzellen entlang, verkürzt bis vor das
			# Hindernis, dort anstoßen; ein Hüpfer stößt nur an.
			var path: Array = f["path"]
			var pts: Array = [_floor_point(from)]
			for c: Vector2i in path:
				pts.append(_floor_point(c))
			var cut := 1.0
			if n == flings.size() - 1:
				for k in path.size() - 1:
					if rest == path[k]:
						cut = float(k + 1) / float(path.size())
			if path.is_empty():
				_legs.append({"b": pts[0], "lift": 0.0, "cut": 1.0, "frog": f["frog"],
					"hit": _floor_point(f["hit"]), "dur": PaperArt.IMPACT_TIME * 1.5 / LevelAnimator.INKY_TEMPO,
					"left": int(f.get("left", -1))})
			else:
				var end_i := ShotArc.frog_end_index(cut, path.size())
				_legs.append({"b": pts[pts.size() - 1], "pts": pts, "lift": 0.0, "cut": cut,
					"dur": PaperArt.FLING_TIME * cut / LevelAnimator.INKY_TEMPO, "frog": f["frog"],
					"left": int(f.get("left", -1)),
					"dodge": _leg_dodge(pts, cut, [from, path[end_i]])})
			if cut < 1.0:
				return
			var hit: Vector2i = f.get("hit", Vector2i(-1, -1))
			if hit.x >= 0 and not path.is_empty():
				_legs.append({"b": pts[pts.size() - 1], "lift": 0.0, "cut": 1.0,
					"hit": _floor_point(hit), "dur": PaperArt.IMPACT_TIME / LevelAnimator.INKY_TEMPO})
			cur = to
		if not flings.is_empty() and rest != cur:
			_legs.append({"b": room.cell_center(rest) if outcome == "fill" else _floor_point(rest),
				"lift": 0.0, "cut": 1.0, "fall": true,
				"dur": clampf(0.045 * float(rest.y - cur.y), 0.04, 0.25)})
		if carry_to.x >= 0:
			_legs.append({"b": _rest_point(carry_to), "lift": 0.0, "cut": 1.0,
				"dur": PaperArt.KOI_TIME})

	## Nächste Strecke, oder die Ankunft.
	func _next(speed: float) -> void:
		if phase <= 2 and not landed:
			# Der erste Halt ist erreicht: über dem Fangfeld, oder (ohne Koi) wo das Echo liegt.
			landed = true
			anim.catch_landed_at = anim.clock
		if _legs.is_empty():
			_arrive(speed)
			return
		_leg = _legs.pop_front()
		phase = 3
		_t = 0.0
		_a = position
		_b = _leg["b"]
		_dur = _leg["dur"]
		if _leg.has("frog"):
			room.frog_spring(_leg["frog"], int(_leg.get("left", -1)))
		if _leg.has("hit"):
			room.cue("frog_bonk")
			scene.fx.dust(_b.lerp(_leg["hit"], 0.5))

	func _place(pos: Vector2, dir: Vector2) -> void:
		position = pos
		if dir.length_squared() > 0.0001:
			rotation = dir.angle()
			# Die Grafik zeigt nach rechts; nach links gedreht stünde sie Kopf.
			spr.flip_v = dir.x < 0.0

	## Lauf T8, B2: Weicht der Bogen Tödlichem aus? Stand vor der Aktion, die Landezelle
	## zählt nicht. Ohne Stand (Tests, die Ereignisse selbst abspielen) bleibt der alte Bogen.
	func _plan_arc(exempt: Array) -> void:
		dodge = {}
		plan_status = ""
		if before == null or room == null:
			return
		# Lauf W1, D: Der Plan liegt im Voraus bereit (ArcPlans). Ist er es nicht, fliegt der alte Bogen.
		var res := ArcPlans.shot_get(room.data, before, ShotArc.origin_of(room), _a, _b, _lift, exempt,
			"wurf" if kind == "throw" else "rueck")
		if res.is_empty():
			plan_status = "offen"
			return
		plan_status = str(res["status"])
		if plan_status == "ausgewichen":
			dodge = res["dodge"]
			ShotArc.dodged += 1
		elif plan_status == "bleibt":
			ShotArc.failed += 1

	## Dasselbe für eine Strecke den Bahnzellen eines Frosches entlang. Zeigte die Vorschau für diese
	## Strecke zuletzt noch den alten Bogen, bleibt auch der Flug dabei (derselbe Bogen wie gezeigt).
	func _leg_dodge(pts: Array, cut: float, exempt: Array) -> Dictionary:
		if before == null or room == null:
			return {}
		var res := ArcPlans.frog_get(room.data, before, ShotArc.origin_of(room), "shot", ArcPrefetch.shot_fig_make(),
			pts, cut, exempt, true, "bein", ArcPlans.pin_key(room.data, before, exempt, cut))
		var st := str(res.get("status", ""))
		if st == "ausgewichen":
			ShotArc.dodged += 1
			return res["dodge"]
		if st == "bleibt":
			ShotArc.failed += 1
		return {}

	func _launch_throw() -> void:
		_a = scene.player_art_point(LevelAnimator.THROW_POINT)
		start_pos = _a
		if _has_windup:
			_alpha0 = scene.player_sprite.modulate.a
		var dist := float(absi(entry.x - scene.state.player.x) + absi(entry.y - scene.state.player.y))
		if kind == "throw" and (not flings.is_empty() or carry_to.x >= 0):
			_build_legs()
		if first_stop() != entry:
			_b = room.cell_center(entry)
		elif outcome == "fill" and flings.is_empty():
			_b = room.cell_center(entry)
		else:
			_b = _rest_point(entry)
		_lift = PuzzleGrid.CELL_SIZE * (0.3 + 0.12 * dist)
		_dur = 0.16 + 0.035 * dist
		if pace != 1.0:
			_dur /= pace
		flight_time = _dur
		# Lauf W1, D: Geplant wird von Inkys Hand, wie sie in Ruhe steht (rest_art_point), damit der Plan im
		# Voraus bereitliegt. Mitten im Umdrehen sitzt die Hand bis zu etwa 2 px anders; geflogen wird ab der
		# wirklichen Hand, die Beule fängt an ihrem Anfang bei null an.
		var live_a := _a
		if before != null:
			_a = scene.rest_art_point(LevelAnimator.THROW_POINT, before.player, before, facing)
		_plan_arc([entry])
		_a = live_a
		_begin_flight()

	func _launch_return() -> void:
		_a = _floor_point(entry)
		start_pos = _a
		_b = _catch_point()
		var cells := _a.distance_to(_b) / PuzzleGrid.CELL_SIZE
		_lift = PuzzleGrid.CELL_SIZE * 0.25
		_dur = 0.14 + 0.03 * cells
		# Lauf W1, D: Geplant wird auf Inkys Fangpunkt in Ruhe (im Flug folgt `_b` ihm jedes Bild).
		var live_b := _b
		if before != null:
			_b = scene.rest_art_point(LevelAnimator.CATCH_POINT, before.player, before, scene.facing())
		_plan_arc([entry])
		_b = live_b
		_begin_flight()

	func _begin_flight() -> void:
		phase = 1
		_t = 0.0
		_place(_a, ShotArc.throw_tangent(_a, _b, _lift, dodge, 0.0))
		spr.modulate.a = _alpha0
		visible = true

	func _begin_drop() -> void:
		phase = 2
		_t = 0.0
		_a = _b
		var stop := first_stop()
		_b = room.cell_center(stop) if (outcome == "fill" and flings.is_empty()) else _rest_point(stop)
		_dur = clampf(0.045 * float(stop.y - entry.y), 0.04, 0.25)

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
		if kind == "throw" and tear_cell.x >= 0:
			_tear_paper(speed)
			return
		set_process(false)
		queue_free()
		room._trace("land")
		var boost := LevelAnimator.RUSH if speed >= LevelAnimator.RUSH else 1.0
		if kind == "return":
			if catch_anim and _can_catch() and not scene.state.dead:
				# Bild 1 von `suck` ist die Ruhepose; ab Bild 2 ist die Kugel da.
				scene.play_once("suck", 1, anim._speed)
			return
		var current := scene.current_room() == room
		match outcome:
			"statue":
				if quench_at.x >= 0:
					# Welt 2: auf der Glut gelandet, sie erlischt, das Echo auch.
					room._echo_holds.erase(spawn_cell())
					SoundBank.event("echo_lost")
					EmberArt.quench(scene, room, quench_at, spawn_cell(), null, facing)
					if current:
						scene.sync_board()
					return
				SoundBank.event("statue")
				room.spawn_echo(spawn_cell(), scene.state if current else null, facing, boost, ride_to)
				if wut and current:
					EmberArt.echo_landed(scene, room, spawn_cell())
				if current:
					scene.sync_board()
			"fill":
				SoundBank.event("fill")
				anim._fill(room, rest, fill_from)
			"lost":
				SoundBank.event("echo_lost")
				anim._echo_lost(room, rest, facing, boost)

	## Aufschlag auf dem Papier: Es reißt, das Geschoss hält kurz inne und
	## fällt dann durch das Loch weiter.
	func _tear_paper(speed: float) -> void:
		var paper := tear_cell
		tear_cell = Vector2i(-1, -1)
		room.release_paper(paper)
		_legs.append({"b": position, "lift": 0.0, "cut": 1.0, "dur": LevelAnimator.TEAR_PAUSE})
		var b := room.cell_center(tear_to) if tear_fill else _floor_point(tear_to)
		_legs.append({"b": b, "lift": 0.0, "cut": 1.0, "fall": true,
			"dur": clampf(0.045 * float(tear_to.y - rest.y), 0.04, 0.25)})
		if tear_fill:
			outcome = "fill"
			fill_from = rest
		rest = tear_to
		_next(speed)

## Schlussbild von `end: dark`: `tod_dunkel` auf Inkys Zelle, er selbst ist
## weg; das letzte Bild (die Träne im Dunkel) bleibt RainArt.TEAR_HOLD stehen.
func _dark_end(cell: Vector2i) -> void:
	var my_run := run_id
	var spr := scene.player_sprite
	var sx := signf(spr.scale.x) if spr.scale.x != 0.0 else 1.0
	scene.stop_tremble()
	scene.current_room().action_end(scene.state)
	scene.sync_board()
	var dur := RainArt.dark_death(scene.current_room(), cell, int(sx))
	scene.player_node.visible = false
	dark_ends += 1
	if DarkEndScene.applies():
		# Lauf N12 C (C7): Es wird ruhig, die goldene Träne fließt aus dem Dunkel, fällt, und das Licht löst das
		# Dunkel auf. Die Szene hat ihre eigene Zeit (kein Tempo des Animators) und ist nicht abkürzbar, außer sie
		# wurde schon gesehen.
		await _wait(dur)
		if my_run != run_id:
			return
		var end_scene := DarkEndScene.start(scene, cell)
		await end_scene.done
		return
	await _wait(dur + RainArt.TEAR_HOLD)
	if my_run != run_id:
		return

## Wie oft das Schlussbild gespielt wurde (Tests).
var dark_ends := 0

## Todes-Animationen (Runde 6, R1/R2). Jede Todesart hat ihre eigene, kurze,
## lesbare Bewegung; danach setzt der Raum sofort zurück. Eigene Animation
## haben die Arten, die im Spiel vorkommen: Pfütze, Radiergummi, Dornen,
## Presse, Abgrund und Auflösen. Alles andere zeigt die allgemeine.
## Lauf A, A3: dazu "light", die Schere (Lichtfalle 'L').
## Lauf T1, T1.2: "rain" (Inkys Zähler ist abgelaufen) und "dark" (die
## Dunkelheit nimmt seine Zelle, oder er geht hinein); seit Lauf T2 aus den
## Streifen `tod_regen` und `tod_dunkel`.
## Lauf T3, B1: "ember", Inky verbrennt auf der Glut. In Welt 2 zerplatzt
## Inky bei jedem Tod (B3, Darstellung "burst").
## Lauf R1, B2: "eater", der Tintenfresser. Er steht nur in Welt 1, dort
## verblasst Inky bei jedem Tod (Lauf T6, B3, Darstellung "fade").
const DEATH_OWN := ["puddle", "eraser", "spikes", "press", "abyss", "dissolve", "light", "rain", "dark", "ember", "eater"]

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
	if EmberArt.wut(scene) and look != "rain" and look != "dark":
		look = "burst"
	if PinselArt.active(scene) and look != "rain" and look != "dark":
		look = "tusche"   # Welt 5: Inky zerfließt zu einem Strich
	elif Crumple.applies(scene) and look != "rain" and look != "dark":
		look = "knitter"  # Welt 3 (Lauf T6, B3): Inky zerknittert (`tod_knitter`)
	elif look != "rain" and look != "dark" and look != "burst" and not _rain_world(scene):
		look = "fade"     # Welt 1 (Lauf T6, B3): Inky verblasst
	match look:
		"burst":
			# Welt 2: Inky zerplatzt. Kurz prall, dann fliegt die Tinte weit in
			# alle Richtungen; auf der Glut sprühen dazu Funken.
			tw.tween_property(spr, "scale", Vector2(absf(base.x) * 1.45 * sx, absf(base.y) * 1.35), 0.08) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(spr, "modulate:a", 0.0, 0.03)
			tw.tween_callback(func() -> void:
				_burst(node.position + sunk, Skins.color(), 18, cs * 1.05, 0.34, 6.0)
				_burst(node.position + sunk, Skins.color(), 8, cs * 0.5, 0.26, 4.0)
				if cause == "ember":
					_rise(node.position + sunk + Vector2(0, cs * 0.3), EmberArt.WARN, 10, cs)
				EmberArt.shake(scene, 6.0, 0.22))
			tw.tween_interval(0.24)   # Lauf T6, B3: zusammen unter 0,4 s
		"ember":
			# Auf der Glut verbrannt (außerhalb von Welt 2): Inky glüht auf,
			# sackt ein, Funken steigen, er ist weg.
			tw.tween_property(spr, "modulate", Color(1.0, 0.55, 0.3, 1.0), 0.08)
			tw.tween_callback(func() -> void:
				_rise(node.position + sunk + Vector2(0, cs * 0.3), EmberArt.WARN, 12, cs))
			tw.tween_property(spr, "scale", Vector2(absf(base.x) * 0.9 * sx, absf(base.y) * 0.25), 0.22) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(node, "position:y", node.position.y + cs * 0.34, 0.22)
			tw.parallel().tween_property(spr, "modulate", Color(0.1, 0.06, 0.04, 0.0), 0.24)
		"puddle":
			# In der Pfütze zerfließen: Inky sinkt ein, wird breit und blau.
			tw.tween_property(spr, "scale", Vector2(absf(base.x) * 1.7 * sx, absf(base.y) * 0.12), 0.3) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(node, "position:y", node.position.y + cs * 0.38, 0.3)
			tw.parallel().tween_property(spr, "modulate", Color(0.45, 0.62, 0.9, 0.0), 0.34)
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
		"light":
			# Von der Schere geschnitten: ein Ruck, Inky knickt in der Mitte
			# ein, ein heller Schnitt geht quer durch, die Tinte spritzt nach
			# beiden Seiten weg.
			tw.tween_property(spr, "scale", Vector2(absf(base.x) * 1.2 * sx, absf(base.y) * 0.55), 0.05)
			tw.tween_callback(func() -> void:
				_slash(node.position + sunk, cs)
				for side: float in [-1.0, 1.0]:
					_burst(node.position + sunk + Vector2(side * cs * 0.18, 0), Skins.color(), 6, cs * 0.5, 0.28, 4.0))
			tw.tween_property(spr, "modulate:a", 0.0, 0.08)
			tw.parallel().tween_property(spr, "scale", Vector2(absf(base.x) * 1.5 * sx, absf(base.y) * 0.1), 0.08)
			tw.tween_interval(0.16)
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
			tw.tween_property(spr, "modulate:a", 0.5, 0.05)
			tw.tween_interval(0.04)
			tw.tween_callback(func() -> void:
				_rise(node.position + sunk, Skins.color(), 16, cs))
			tw.tween_property(spr, "scale", Vector2(absf(base.x) * 0.82 * sx, absf(base.y) * 1.12), 0.12)
			tw.parallel().tween_property(spr, "modulate:a", 0.12, 0.12)
			tw.tween_property(spr, "scale", Vector2(absf(base.x) * 0.5 * sx, absf(base.y) * 0.2), 0.14) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(node, "position:y", node.position.y + cs * 0.36, 0.14)
			tw.parallel().tween_property(spr, "modulate:a", 0.0, 0.14)
		"tusche":
			# Welt 5: Inky zerfließt zu einem Strich (`tod_tusche`). Das Bild steht
			# an seiner Stelle, er selbst ist weg; kein Spritzer.
			spr.modulate.a = 0.0
			tw.tween_interval(PinselArt.death(scene.current_room(),
				node.position + sunk - scene.current_room().position, int(sx)) + PinselArt.DEATH_HOLD)
		"knitter":
			# Welt 3: Inky zerknittert (`tod_knitter`); das Bild steht an seiner
			# Stelle, er selbst ist weg; kein Spritzer.
			spr.modulate.a = 0.0
			tw.tween_interval(DeathArt.knitter(scene.current_room(),
				node.position + sunk - scene.current_room().position, int(sx)))
		"fade":
			# Welt 1: Inky verblasst, in 0,35 s durchsichtig und leicht größer.
			DeathArt.fade(tw, spr, base, sx)
		"rain":
			# Im Regen zerflossen (`tod_regen`): Inky sackt zusammen und
			# läuft aus. Das Bild steht an seiner Stelle, er selbst ist weg.
			spr.modulate.a = 0.0
			tw.tween_interval(RainArt.rain_death(scene.current_room(),
				node.position + sunk - scene.current_room().position, int(sx)))
		"dark":
			# Von der Dunkelheit genommen (`tod_dunkel`): Sie schließt sich
			# um ihn, die Träne bleibt. Das Bild liegt auf seiner Zelle.
			spr.modulate.a = 0.0
			tw.tween_interval(RainArt.dark_death(scene.current_room(),
				scene.state.player, int(sx), true))
		_:
			scene.play_anim("death")
			tw.tween_property(spr, "modulate", Color(1, 0.3, 0.3, 0.6), 0.25)
	last_death = cause
	if look != "rain" and look != "dark" and look != "tusche" and look != "knitter" and look != "fade":   # zerfließen, zerknittern, verblassen spritzen nicht
		scene.fx.death(look, node.position + sunk)
	await tw.finished
	if my_run != run_id:
		return
	# Sofortiger Raum-Reset — kein Game-Over-Screen, kein Szenenreload.
	scene.on_death()

## Welt 2: Ein Brocken zerschlägt die rissige Wand. Sie bricht erst, wenn
## sein Bild sie erreicht hat (er rollt oder fällt noch), höchstens 0,6 s.
func _crack(e: Dictionary) -> void:
	var my_run := run_id
	var room := scene.current_room()
	var at: Vector2i = e["at"]
	var from: Vector2i = e["from"]
	if bool(e.get("fall", false)) and not bool(e.get("gone", false)):
		# Lauf T7, B4: Der fallende Brocken bricht die Wand im Fall selbst
		# (RoomView._crack_hit) und fällt dann weiter; hier wird nur gewartet.
		var tt := 0.0
		while not room.cracked_at.has(at) and tt < 1.5:
			await get_tree().process_frame
			tt += get_process_delta_time()
			if my_run != run_id:
				return
		if not room.cracked_at.has(at):
			EmberArt.crack(scene, room, at)   # der Brocken kam nicht an: trotzdem brechen
		return
	if bool(e.get("fall", false)) and bool(e.get("gone", false)) and e.has("to"):
		if await _crack_fall_gone(room, e, my_run):
			return
	var dir := Vector2(at - from)
	var goal := room.grid.cell_center(from)
	var node: Node2D = null
	var best := INF
	for key: String in room._obj_nodes:
		if not key.begins_with("o:"):
			continue
		var n: Node2D = room._obj_nodes[key]
		var d := (n.get_meta("cell", from) as Vector2i).distance_to(from)
		if d < best:
			best = d
			node = n
	var t := 0.0
	while node != null and is_instance_valid(node) and t < 0.6:
		var mv: Variant = node.get_meta("move") if node.has_meta("move") else null
		if not (mv is Tween and (mv as Tween).is_running()):
			break
		if (node.position - goal).dot(dir) >= -2.0:
			break
		await get_tree().process_frame
		t += get_process_delta_time()
		if my_run != run_id:
			return
	EmberArt.crack(scene, room, at)
	await _wait(0.08)

## Lauf T7, B4 (gone): Der fallende Brocken zerschlägt die Wand und fällt durch die
## Lücke weiter bis `to`, dort ist er weg (Dunkel, Wasser, Dornen, unter dem Rand):
## erst fällt er bis auf die Wand, sie bricht, er fällt weiter und löst sich auf. Sein
## Knoten bleibt für das spätere `obj_gone` stehen (es blendet ihn nur noch aus).
## Rückgabe false: kein Brocken gefunden, es bleibt beim alten Ablauf.
func _crack_fall_gone(room: RoomView, e: Dictionary, my_run: int) -> bool:
	var at: Vector2i = e["at"]
	var from: Vector2i = e["from"]
	var to: Vector2i = e["to"]
	var node: Node2D = null
	var best := INF
	for key: String in room._obj_nodes:
		if not key.begins_with("o:"):
			continue
		var n: Node2D = room._obj_nodes[key]
		var d := (n.get_meta("cell", from) as Vector2i).distance_to(from)
		if d < best:
			best = d
			node = n
	if node == null or not is_instance_valid(node):
		room.hold_boulders = false
		return false
	var snap := ObjectArt.reduced()
	var tw := tween()
	var fc := room.grid.cell_center(from)
	if absf(node.position.x - fc.x) > 1.0:
		tw.tween_property(node, "position:x", fc.x, STEP_TIME)   # er wird in die Kante geschoben
	tw.tween_property(node, "position:y", fc.y,
		clampf(0.05 * maxf(best, 1.0), 0.04, 0.25)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(EmberArt.crack.bind(scene, room, at))
	tw.tween_interval(0.0 if snap else 0.12)
	var below := float(maxi(to.y - at.y, 1))
	tw.tween_property(node, "position:y", room.grid.cell_center(to).y,
		clampf(0.05 * below, 0.04, 0.25)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(node, "modulate:a", 0.0, 0.12)
	await tw.finished
	room.hold_boulders = false
	return true

## Hat der Raum das Thema von Welt 4 (Regen)? Dort bleibt es bei den Toden
## `rain` und `dark`; alles andere zeigt die allgemeine Animation.
func _rain_world(sc: PuzzleLevelScene) -> bool:
	var room := sc.current_room()
	return room != null and room.theme_res != null and room.theme_res.rain_wipe

## Zuletzt gespielte Todesart (für den death_test).
var last_death := ""

## Ein Echo geht verloren (R3): Die Tinte zerfließt dort, wo sie verschwindet
## (`echo_dissolve`, kein Rückflug), dazu das rote Kreuz.
func _echo_lost(room: RoomView, cell: Vector2i, facing: int, boost: float = 1.0) -> void:
	if room.data.at(cell) == "x":
		EraserFx.play(scene, room, cell, facing)   # Lauf N12 B1: Radiergummi wischt das Echo weg
		return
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

## Der Schnitt der Schere: ein heller Strich quer durch Inky, der sich
## öffnet und verblasst.
func _slash(at: Vector2, cs: float) -> void:
	var s := InkDot.new()
	s.color = Color(0.97, 0.97, 0.95)
	s.radius = cs * 0.2
	s.slash = true
	s.position = at
	s.z_index = 26
	scene.effects.add_child(s)
	var tw := s.create_tween().set_parallel(true)
	tw.tween_property(s, "scale", Vector2(2.6, 1.0), 0.12)
	tw.tween_property(s, "modulate:a", 0.0, 0.2)
	tw.chain().tween_callback(s.queue_free)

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
	var slash := false
	func _draw() -> void:
		if slash:
			draw_line(Vector2(-radius, 0), Vector2(radius, 0), Color(0.1, 0.09, 0.08, 0.8), 6.0, true)
			draw_line(Vector2(-radius, 0), Vector2(radius, 0), color, 3.0, true)
		elif cross:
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
	# Lauf N12 W (A4): Inky verlässt den Raum mit der Animation der Welt (höchstens 0,6 s), danach geht es wie
	# bisher weiter. Bewegung reduzieren: der alte kurze Abgang.
	var leave := N12Exit.start(scene, from_room.n7_welt)
	if leave != null:
		var lt := tween()
		lt.tween_method(leave.set_t, 0.0, 1.0, N12Exit.DUR)
		await lt.finished
		if my_run != run_id:
			return false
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
	if scene.wipe.lead() > 0.0:
		out.tween_interval(scene.wipe.lead())
	scene.wipe.cover(out)
	var shrink: Tween = null
	if leave == null:
		shrink = tween()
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
	if shrink != null and shrink.is_valid():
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
