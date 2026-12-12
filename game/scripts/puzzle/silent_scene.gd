class_name SilentScene
extends CanvasLayer

## Lauf T6, B7: stumme Szenen (Masterplan 7.6). Ein kurzer Moment im Raum,
## den der Spieler nicht steuert: höchstens 3 Sekunden, ein Tipp irgendwohin
## überspringt ihn, je Spielstand nur beim ersten Mal (`GameState.scenes`,
## gemerkt, sobald die Szene beginnt; auch übersprungen ist sie gesehen).
## Sie ändert nie den Zustand des Rätsels: Bewegt werden nur das Sprite, die
## gezeichneten Dinge des Raums und eigene Hilfsbilder; am Ende steht alles
## wieder, wie der Zustand es zeigt.
##
## Eine Datei je Szene in `res://data/szenen/<id>.json`:
##   "id"         Kennung (Schlüssel im Spielstand)
##   "raum"       Raumkennung ("w03_12_04"). Mit "*" am Ende und "zeichen":
##                der erste Raum der Welt (in Levelreihenfolge), dessen Raster
##                dieses Zeichen enthält ("w01_*" + "k": erster Raum mit
##                Tintenfresser). Die Szene hängt an der Kennung, nicht am
##                Raster: Ein neu gebauter Raum mit derselben Kennung behält sie.
##   "ausloeser"  "betreten" (Inky steht im Raum, bevor man ihn steuert) oder
##                "ereignis:<typ>" (nach der Aktion, deren Regelereignisse
##                <typ> enthalten, zum Beispiel "ereignis:frog_dive"; stirbt
##                Inky in dieser Aktion, kommt sie nicht)
##   "schritte"   der Reihe nach; jeder hat "art" und "dauer" (Sekunden),
##                "zugleich": true lässt den nächsten Schritt sofort mitlaufen.
##     "schaut"   Inky schaut: "wohin" = oben | unten | links | rechts | ziel
##                ("ziel" mit "ziel": ereignis | frosch | leere_stelle |
##                ausgang | altes_echo | koi | wolke | fresser)
##     "bewegt"   Inky bewegt sich (nur das Bild): "wie" = schritt | hops |
##                tritt | antippen | kopfschuetteln, "vor" in Zellen
##                (negativ: zurück)
##     "objekt"   ein Ding spielt eine Animation: "was" + "animation"
##                frosch: auftauchen | blinzeln | blinzeln_langsam | wirft
##                wolke: erscheinen      koi: ans_ufer      fresser: frisst
##                kiesel: rollt          ringe: ringe       traene: leuchtet
##     "pause"    nichts geschieht
## Am Ende gleitet Inky in RESET Sekunden an seinen Platz zurück, wenn er
## versetzt oder geneigt war; das zählt zu den 3 Sekunden.
##
## „Bewegung reduzieren“: Inkys Bewegungen entfallen (ihre Zeit auch), Dinge
## erscheinen ohne Weg und blinzeln nicht; Blicke und Pausen bleiben.
##
## Ohne Fenster (headless) sind die Szenen aus, damit die bestehenden
## Spieltests ungestört tippen können; der eigene Test schaltet sie an
## (`enabled`).

const DIR := "res://data/szenen"
const MAX_SECONDS := 3.0
const RESET := 0.2
const CS := PuzzleGrid.CELL_SIZE
## Über HUD (2), Schriftrolle (1) und Erklärkarten.
const LAYER := 6
## Die Träne leuchtet: warmes Gold (Gold heißt Licht).
const GLOW := Color(0.93, 0.76, 0.42)
const INK := Color(0.10, 0.09, 0.08)

static var enabled: bool = DisplayServer.get_name() != "headless"
static var _defs: Array = []
static var _loaded := false
static var _resolved: Dictionary = {}
## Die Szene, die gerade läuft (null: keine).
static var current: SilentScene
## Protokoll für Tests: gestartete und übersprungene Szenen.
static var started: Array[String] = []
static var skipped: Array[String] = []
## Ereignisse der laufenden Aktion: {"scene", "undo", "room", "events", "dead"}.
static var _pending: Dictionary = {}

var scene: PuzzleLevelScene
var def: Dictionary = {}
var events: Array = []
var _cut := false
var _tweens: Array[Tween] = []
var _off := Vector2.ZERO
var _tilt := 0.0
var _end_facing := 0
var _start_facing := 1
var _restore: Array[Callable] = []
var _temp: Array[Node] = []
var _overlay: Control

signal done

# ---------------------------------------------------------------- Dateien

## Alle Szenen, nach Dateiname.
static func defs() -> Array:
	if _loaded:
		return _defs
	_loaded = true
	_defs = []
	var names := Array(DirAccess.get_files_at(DIR))
	names.sort()
	for n: String in names:
		if not n.ends_with(".json"):
			continue
		var d := load_def(DIR + "/" + n)
		if not d.is_empty():
			_defs.append(d)
	return _defs

static func load_def(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Szene nicht lesbar: " + path)
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Szene kaputt: " + path)
		return {}
	return parsed

static func by_id(id: String) -> Dictionary:
	for d: Dictionary in defs():
		if str(d.get("id", "")) == id:
			return d
	return {}

## Dauer der Szene auf der Zeitleiste (mit „Bewegung reduzieren“: `reduced`).
static func duration(d: Dictionary, reduced: bool = false) -> float:
	var t := 0.0
	var end := 0.0
	var moved := false
	for st: Dictionary in d.get("schritte", []):
		var dur := step_time(st, reduced)
		end = maxf(end, t + dur)
		if not bool(st.get("zugleich", false)):
			t += dur
		if str(st.get("art", "")) == "bewegt" and not reduced \
				and str(st.get("wie", "")) in ["schritt", "hops"]:
			moved = true
		if str(st.get("art", "")) == "schaut" and str(st.get("wohin", "")) in ["oben", "unten", "ziel"]:
			moved = true
	end = maxf(end, t)
	return end + (RESET if moved else 0.0)

static func step_time(st: Dictionary, reduced: bool) -> float:
	if reduced and str(st.get("art", "")) == "bewegt":
		return 0.0
	return float(st.get("dauer", 0.0))

## Raumkennung, an der die Szene hängt ("" = es gibt (noch) keinen Raum dafür).
static func room_of(d: Dictionary) -> String:
	var want := str(d.get("raum", ""))
	if not want.ends_with("*"):
		return want
	if _resolved.has(want):
		return _resolved[want]
	var found := ""
	var prefix := want.trim_suffix("*")
	var ch := str(d.get("zeichen", ""))
	var w := int(prefix.substr(1, 2)) if prefix.begins_with("w") else 0
	if w > 0 and ch != "":
		for lid: String in LevelCatalog.ids_for_world(w):
			var m := LevelManifest.load_from_file(LevelCatalog.path_for(lid))
			for i in m.room_ids.size():
				var rid := str(m.room_ids[i])
				if not rid.begins_with(prefix):
					continue
				var rd := PuzzleLevelData.load_from_file(m.room_paths[i])
				if rd.error == "" and _grid_has(rd, ch):
					found = rid
					break
			if found != "":
				break
	_resolved[want] = found
	return found

static func _grid_has(d: PuzzleLevelData, ch: String) -> bool:
	for y in d.rows:
		for x in d.cols:
			if d.at(Vector2i(x, y)) == ch:
				return true
	return false

## Die Szene dieses Raums mit diesem Auslöser, die noch nicht gesehen ist.
static func find(room_id: String, trigger: String, evs: Array = []) -> Dictionary:
	for d: Dictionary in defs():
		var t := str(d.get("ausloeser", ""))
		if GameState.scene_seen(str(d.get("id", ""))) or room_of(d) != room_id:
			continue
		if trigger == "betreten" and t == "betreten":
			return d
		if trigger == "ereignis" and t.begins_with("ereignis:"):
			var want := t.trim_prefix("ereignis:")
			for e: Dictionary in evs:
				if str(e.get("t", "")) == want:
					return d
	return {}

# ---------------------------------------------------------------- Einhängepunkte

## Inky steht im neuen Raum (Levelstart, nach dem Raumwechsel).
static func on_enter(sc: PuzzleLevelScene) -> void:
	_pending = {}
	if not enabled or sc == null or sc.data == null or sc.level_done:
		return
	var d := find(sc.data.id, "betreten")
	if not d.is_empty():
		start(sc, d, [])

## Jede Aktion meldet ihre Regelereignisse (auch jeden Schritt eines Wegs).
static func note_events(sc: PuzzleLevelScene, evs: Array) -> void:
	if not enabled or sc == null:
		return
	var undo_n := sc._undo.size()
	if _pending.get("scene") != sc or int(_pending.get("undo", -1)) != undo_n \
			or int(_pending.get("room", -1)) != sc.room_index:
		_pending = {"scene": sc, "undo": undo_n, "room": sc.room_index, "events": [], "dead": false}
	for e: Dictionary in evs:
		if str(e.get("t", "")) == "death":
			_pending["dead"] = true
		(_pending["events"] as Array).append(e)

## Nach der Aktion: Steht eine Szene an?
static func has_pending(sc: PuzzleLevelScene) -> bool:
	return not _pending_def(sc).is_empty()

static func _pending_def(sc: PuzzleLevelScene) -> Dictionary:
	if not enabled or sc == null or sc.data == null or _pending.is_empty():
		return {}
	if _pending.get("scene") != sc or bool(_pending.get("dead", false)) \
			or int(_pending.get("undo", -1)) != sc._undo.size() \
			or int(_pending.get("room", -1)) != sc.room_index \
			or (sc.state != null and sc.state.dead):
		return {}
	return find(sc.data.id, "ereignis", _pending.get("events", []))

## Spielt die anstehende Szene und kehrt zurück, wenn sie vorbei ist.
static func play_pending(sc: PuzzleLevelScene) -> void:
	var d := _pending_def(sc)
	var evs: Array = _pending.get("events", [])
	_pending = {}
	if d.is_empty():
		return
	var runner := start(sc, d, evs)
	if runner != null and not runner._cut:
		await runner.done

## Startet die Szene `d` sofort. Rückgabe: der Ablauf (null, wenn keiner).
static func start(sc: PuzzleLevelScene, d: Dictionary, evs: Array) -> SilentScene:
	if current != null and is_instance_valid(current):
		current.skip()
	var id := str(d.get("id", ""))
	GameState.mark_scene(id)
	started.append(id)
	if sc.input != null:
		sc.input.clear()
	var r := SilentScene.new()
	r.name = "SilentScene"
	r.scene = sc
	r.def = d
	r.events = evs
	sc.add_child(r)
	current = r
	r._run()
	return r

func is_running() -> bool:
	return not _cut

# ---------------------------------------------------------------- Ablauf

func _ready() -> void:
	layer = LAYER
	_overlay = Control.new()
	_overlay.name = "Skip"
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.gui_input.connect(_on_gui_input)
	add_child(_overlay)

func _on_gui_input(event: InputEvent) -> void:
	var tap := false
	if event is InputEventScreenTouch:
		tap = (event as InputEventScreenTouch).pressed
	elif event is InputEventMouseButton:
		tap = (event as InputEventMouseButton).pressed
	if tap:
		_overlay.accept_event()
		skip()

func _input(event: InputEvent) -> void:
	if _cut:
		return
	if event is InputEventKey and (event as InputEventKey).pressed:
		get_viewport().set_input_as_handled()
		skip()

func _run() -> void:
	_start_facing = scene.facing()
	_end_facing = _start_facing
	var reduced := ObjectArt.reduced()
	var t := 0.0
	var end := 0.0
	for st: Dictionary in def.get("schritte", []):
		if _cut:
			return
		var dur := step_time(st, reduced)
		_begin(st, dur, reduced)
		end = maxf(end, t + dur)
		if bool(st.get("zugleich", false)):
			continue
		t += dur
		await _wait(dur)
		if _cut:
			return
	if end > t:
		await _wait(end - t)
		if _cut:
			return
	if _off != Vector2.ZERO or _tilt != 0.0:
		_pose_to(Vector2.ZERO, 0.0, RESET)
		await _wait(RESET)
		if _cut:
			return
	_finish(false)

## Ein Tipp: sofort zu Ende, alles an seinem Platz.
func skip() -> void:
	if _cut:
		return
	skipped.append(str(def.get("id", "")))
	_finish(true)

func _finish(_was_skipped: bool) -> void:
	if _cut:
		return
	_cut = true
	for tw in _tweens:
		if tw.is_valid():
			tw.kill()
	var waiting := _tweens.duplicate()
	_tweens.clear()
	for c in _restore:
		c.call()
	_restore.clear()
	for n in _temp:
		if is_instance_valid(n):
			n.queue_free()
	_temp.clear()
	if is_instance_valid(scene) and scene.player_sprite != null:
		scene.set_slip(Vector2.ZERO, 0.0)
		scene.set_facing(_end_facing)
	if current == self:
		current = null
	done.emit()
	# wartende Coroutinen aufwecken: Sie sehen `_cut` und enden
	for tw: Tween in waiting:
		tw.finished.emit()
	queue_free()

func _tween() -> Tween:
	var tw := create_tween()
	_tweens.append(tw)
	return tw

func _wait(seconds: float) -> void:
	if seconds <= 0.0:
		return
	var tw := _tween()
	tw.tween_interval(seconds)
	await tw.finished

# ---------------------------------------------------------------- Ziele

## Zelle eines Ziels (-1, -1: gibt es nicht).
func target(name: String) -> Vector2i:
	var d := scene.data
	var s := scene.state
	match name:
		"ereignis":
			for e: Dictionary in events:
				if e.has("at") and typeof(e["at"]) == TYPE_VECTOR2I:
					return e["at"]
		"frosch":
			for e: Dictionary in events:
				if str(e.get("t", "")) in ["frog_dive", "frog"] and typeof(e.get("at")) == TYPE_VECTOR2I:
					return e["at"]
			for y in d.rows:
				for x in d.cols:
					if PuzzleRules.frog_dir(d.at(Vector2i(x, y))) != 0:
						return Vector2i(x, y)
		"leere_stelle":
			if not d.empty_spots.is_empty():
				return d.empty_spots[0]
		"ausgang":
			return d.exit_cell
		"altes_echo":
			for c: Vector2i in s.statues:
				if PuzzleRules.is_old_echo(d, s, c):
					return c
		"koi":
			if not s.koi.is_empty():
				return s.koi[0][0]
		"wolke":
			if s.cloud_x > -99:
				return Vector2i(s.cloud_x, d.cloud.y)
		"fresser":
			if not s.eaters.is_empty():
				return s.eaters[0][0]
		"inky":
			return s.player
	return Vector2i(-1, -1)

func _toward(cell: Vector2i) -> int:
	if cell.x < 0:
		return 0
	return signi(cell.x - scene.state.player.x)

# ---------------------------------------------------------------- Schritte

func _begin(st: Dictionary, dur: float, reduced: bool) -> void:
	match str(st.get("art", "")):
		"schaut":
			_look(st, dur)
		"bewegt":
			if not reduced:
				_move(st, dur)
		"objekt":
			_object(st, dur, reduced)
		_:
			pass

## Inky dreht sich (links, rechts, zum Ziel) und neigt den Kopf (oben, unten).
func _look(st: Dictionary, dur: float) -> void:
	var where := str(st.get("wohin", ""))
	var dir := 0
	var lift := 0
	match where:
		"links":
			dir = -1
		"rechts":
			dir = 1
		"oben":
			lift = 1
		"unten":
			lift = -1
		"ziel":
			var c := target(str(st.get("ziel", "")))
			dir = _toward(c)
			if c.y >= 0 and c.y < scene.state.player.y - 1:
				lift = 1
			elif c.y > scene.state.player.y:
				lift = -1
	if dir != 0:
		scene.set_facing(dir)
		_end_facing = dir
	var f := float(scene.facing())
	var tilt := 0.0
	var off := Vector2.ZERO
	if lift > 0:
		tilt = -0.17 * f
		off = Vector2(0, -2.0)
	elif lift < 0:
		tilt = 0.12 * f
		off = Vector2(2.0 * f, 1.0)
	_pose_to(off, tilt, minf(0.18, dur))

func _pose_to(off: Vector2, tilt: float, time: float) -> void:
	var from_off := _off
	var from_tilt := _tilt
	_off = off
	_tilt = tilt
	if time <= 0.0:
		scene.set_slip(off, tilt)
		return
	var tw := _tween()
	tw.tween_method(func(k: float) -> void:
		scene.set_slip(from_off.lerp(off, k), lerpf(from_tilt, tilt, k)), 0.0, 1.0, time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Inky bewegt sich, nur im Bild.
func _move(st: Dictionary, dur: float) -> void:
	var f := float(scene.facing())
	var vor := float(st.get("vor", 0.0))
	match str(st.get("wie", "")):
		"schritt":
			_pose_to(Vector2(vor * f * CS, _off.y), _tilt, dur)
		"hops":
			var from_off := _off
			var to := Vector2(vor * f * CS, 0.0)
			_off = to
			_tilt = 0.0
			var tw := _tween()
			tw.tween_method(func(k: float) -> void:
				var p := from_off.lerp(to, k) + Vector2(0, -CS * 0.45 * sin(PI * k))
				scene.set_slip(p, 0.0), 0.0, 1.0, dur)
			scene.play_once("jump")
		"tritt":
			var base := _off
			var tw := _tween()
			tw.tween_method(func(k: float) -> void:
				var a := sin(PI * k)
				scene.set_slip(base + Vector2(f * 6.0 * a, -4.0 * a), 0.22 * f * a), 0.0, 1.0, dur)
		"antippen":
			var c := target(str(st.get("ziel", "")))
			var dir := _toward(c)
			if dir != 0:
				scene.set_facing(dir)
				_end_facing = dir
				f = float(dir)
			var base := _off
			var tw := _tween()
			tw.tween_method(func(k: float) -> void:
				var a := sin(PI * k)
				scene.set_slip(base + Vector2(f * CS * 0.2 * a, -2.0 * a), 0.08 * f * a), 0.0, 1.0, dur)
		"kopfschuetteln":
			var c := target(str(st.get("ziel", "")))
			var dir := _toward(c)
			if dir == 0:
				dir = scene.facing()
			_end_facing = dir
			scene.anim.shake_head(dir)

func _object(st: Dictionary, dur: float, reduced: bool) -> void:
	var room := scene.current_room()
	var what := str(st.get("was", ""))
	var how := str(st.get("animation", ""))
	match what:
		"frosch":
			var frog := room.frog_at(target("frosch"))
			if frog != null:
				_frog(frog, how, dur, reduced)
		"wolke":
			if room.rain_layer != null and room.rain_layer.cloud != null:
				_cloud(room.rain_layer.cloud, dur, reduced)
		"koi":
			if not room.koi_nodes().is_empty():
				_koi(room.koi_nodes()[0], dur, reduced)
		"fresser":
			_eater(room, dur, reduced)
		"kiesel":
			if not reduced:
				_pebble(room, dur)
		"ringe":
			_rings(room, target(str(st.get("ziel", "frosch"))), dur, reduced)
		"traene":
			_glow(room, target(str(st.get("ziel", "inky"))), dur)

func _frog(frog: PaperArt.FrogCell, how: String, dur: float, reduced: bool) -> void:
	match how:
		"auftauchen":
			var home := frog.position
			var alpha := frog.modulate.a
			_restore.append(func() -> void:
				if is_instance_valid(frog):
					frog.position = home
					frog.modulate.a = alpha)
			frog.modulate.a = 0.0
			if not reduced:
				frog.position = home + Vector2(0, CS * 0.4)
			var tw := _tween()
			tw.tween_property(frog, "modulate:a", alpha, dur * 0.6)
			if not reduced:
				tw.parallel().tween_property(frog, "position", home, dur) \
					.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"blinzeln", "blinzeln_langsam":
			if reduced or frog.gone():
				return
			frog.blinks += 1
			frog.art.swap(frog._blink_strip())
			frog.art.once(PackedInt32Array([0, 1, 2, 3]), frog._rest,
				0.45 if how == "blinzeln_langsam" else 1.0)
		"wirft":
			if reduced or frog.gone():
				return
			frog._play(PackedInt32Array([1, 2, 2, 3, 3, 0]), 1.6)

func _cloud(cloud: StripSprite, dur: float, reduced: bool) -> void:
	var home := cloud.position
	var alpha := cloud.modulate.a
	_restore.append(func() -> void:
		if is_instance_valid(cloud):
			cloud.position = home
			cloud.modulate.a = alpha)
	cloud.modulate.a = 0.0
	var tw := _tween()
	tw.tween_property(cloud, "modulate:a", alpha, dur * 0.5)
	if not reduced:
		cloud.position = home + Vector2(-CS * 1.4, -CS * 0.5)
		tw.parallel().tween_property(cloud, "position", home, dur) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## Der Koi kommt an die Seite, auf der Inky steht, und hebt den Rücken.
func _koi(koi: PaperArt.KoiNode, dur: float, reduced: bool) -> void:
	var home := koi.position
	_restore.append(func() -> void:
		if is_instance_valid(koi):
			koi.position = home)
	if reduced:
		return
	var side := float(signi(scene.state.player.x - koi.cell.x))
	var near := home + Vector2(side * CS * 0.3, -CS * 0.08)
	var tw := _tween()
	tw.tween_property(koi, "position", near, dur * 0.45) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(koi, "position", near + Vector2(0, -3.0), dur * 0.2)
	tw.tween_property(koi, "position", near, dur * 0.35)

## Der Tintenfresser frisst ein Echo: Neben ihm steht kurz ein Tintenklecks,
## er schnappt danach, der Klecks ist weg.
func _eater(room: RoomView, dur: float, reduced: bool) -> void:
	if room._eater_nodes.is_empty() or scene.state.eaters.is_empty():
		return
	var node: Node2D = room._eater_nodes[0]
	var e: Array = scene.state.eaters[0]
	var side := int(e[1]) if int(e[1]) != 0 else 1
	var blob := Blob.new()
	blob.position = room.grid.cell_center(e[0] + Vector2i(side, 0)) + Vector2(0, CS * 0.18)
	room._objects.add_child(blob)
	_temp.append(blob)
	var home := node.position
	_restore.append(func() -> void:
		if is_instance_valid(node):
			node.position = home)
	var tw := _tween()
	if not reduced:
		tw.tween_property(node, "position", home + Vector2(side * CS * 0.45, 0), dur * 0.35)
		tw.tween_property(blob, "scale", Vector2(0.1, 0.1), dur * 0.2)
		tw.parallel().tween_property(blob, "modulate:a", 0.0, dur * 0.2)
		tw.tween_property(node, "position", home, dur * 0.3)
	else:
		tw.tween_interval(dur * 0.5)
		tw.tween_property(blob, "modulate:a", 0.0, dur * 0.3)

## Welt 2: ein Kiesel vor Inkys Fuß, den er wegtritt; er rollt und bleibt
## liegen. Nur Deko der Szene, weg, wenn sie endet.
func _pebble(room: RoomView, dur: float) -> void:
	var f := float(scene.facing())
	var p := Pebble.new()
	p.position = scene.player_node.position - room.position + Vector2(f * CS * 0.42, CS * 0.38)
	room._objects.add_child(p)
	_temp.append(p)
	var tw := _tween()
	tw.tween_interval(dur * 0.25)
	tw.tween_callback(SoundBank.play.bind("kick"))
	tw.tween_property(p, "position:x", p.position.x + f * CS * 1.3, dur * 0.6) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(p, "rotation", f * TAU * 0.9, dur * 0.6) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

## Welt 3: Ringe im Wasser, wo der Frosch abgetaucht ist.
func _rings(room: RoomView, cell: Vector2i, dur: float, reduced: bool) -> void:
	if cell.x < 0:
		return
	var r := Rings.new()
	r.position = room.grid.cell_center(cell) + Vector2(0, CS * 0.22)
	r.reduced = reduced
	room._objects.add_child(r)
	_temp.append(r)
	var tw := _tween()
	tw.tween_property(r, "t", 1.0, dur)

## Welt 4: Die Träne leuchtet im Dunkel (über `tod_dunkel`).
func _glow(room: RoomView, cell: Vector2i, dur: float) -> void:
	if cell.x < 0:
		return
	var g := Glow.new()
	g.position = room.grid.cell_center(cell) + Vector2(0, -CS * 0.08)
	g.z_index = 7
	g.modulate.a = 0.0
	room._objects.add_child(g)
	_temp.append(g)
	var tw := _tween()
	tw.tween_property(g, "modulate:a", 1.0, dur * 0.4)
	tw.tween_interval(dur * 0.35)
	tw.tween_property(g, "modulate:a", 0.55, dur * 0.25)

# ---------------------------------------------------------------- Hilfsbilder

class Blob:
	extends Node2D
	func _draw() -> void:
		draw_circle(Vector2.ZERO, CS * 0.2, Color(INK, 0.85))
		draw_circle(Vector2(-CS * 0.06, -CS * 0.07), CS * 0.05, Color(1, 1, 1, 0.35))

class Pebble:
	extends Node2D
	func _draw() -> void:
		var pts := PackedVector2Array()
		for i in 12:
			var a := TAU * float(i) / 12.0
			pts.append(Vector2(cos(a) * CS * 0.1, sin(a) * CS * 0.075))
		draw_colored_polygon(pts, Color(0.55, 0.47, 0.38))
		pts.append(pts[0])
		draw_polyline(pts, INK, 2.0, true)

class Rings:
	extends Node2D
	var reduced := false
	var t := 0.0:
		set(v):
			t = v
			queue_redraw()
	func _draw() -> void:
		for i in 3:
			var k := clampf(t * 1.4 - float(i) * 0.25, 0.0, 1.0)
			if reduced:
				k = 0.35 + 0.25 * float(i)
			if k <= 0.0:
				continue
			var w := CS * (0.15 + 0.55 * k)
			var a := (1.0 - k) * 0.7 if not reduced else 0.4
			_ellipse(w, w * 0.28, Color(INK, a))
	func _ellipse(rx: float, ry: float, c: Color) -> void:
		var pts := PackedVector2Array()
		for i in 33:
			var a := TAU * float(i) / 32.0
			pts.append(Vector2(cos(a) * rx, sin(a) * ry))
		draw_polyline(pts, c, 2.0, true)

class Glow:
	extends Node2D
	func _draw() -> void:
		var rings := 12
		for i in rings:
			var f := 1.0 - float(i) / float(rings)
			draw_circle(Vector2.ZERO, CS * 0.9 * f, Color(GLOW, 0.08))
		draw_circle(Vector2.ZERO, CS * 0.1, Color(1.0, 0.92, 0.72, 0.9))
