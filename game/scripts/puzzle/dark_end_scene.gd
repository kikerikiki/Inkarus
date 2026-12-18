class_name DarkEndScene
extends Node

## Lauf N12 C (C7): Der letzte Raum von Welt 4 (`end: dark`). Nachdem die Dunkelheit Inky verschlungen hat
## (`tod_dunkel`), wird alles ruhig. Dann fließt ganz langsam, in etwa 2,5 s, die goldene Träne aus der
## Dunkelheit, löst sich, fällt und trifft den Boden. Beim Aufprall breitet sich ein warmer Lichtkreis aus,
## wächst in etwa 2 s über den ganzen Raum und löst die Dunkelheit auf. Erst danach geht es weiter wie bisher
## (Raum geschafft). Reine Darstellung: Der Zustand im Regelwerk steht längst.
##
## Die Szene darf lang sein und lässt sich NICHT durch Tippen abkürzen, außer sie wurde schon einmal gesehen
## (Merker: `GameState.scene_seen("w4_dunkel")`, vorhanden; die stumme Szene gleichen Namens setzt ihn danach).
## Ohne Fenster (SilentScene.enabled = false) entfällt sie; mit „Bewegung reduzieren“ bleibt eine ruhige
## Fassung ohne Fließen, Fallen und wachsenden Kreis: die Träne liegt am Boden, das Licht blendet ein.
## Die goldene Träne ist neu im Stil von N7 bis N10 gezeichnet (gemalte Fläche, Rand in `dunkel`).

const SEEN_ID := "w4_dunkel"
const LAYER := 6
const CS := PuzzleGrid.CELL_SIZE
## Zeiten in Sekunden.
const T_CALM := 0.6
const T_FLOW := 2.5
const T_SPLASH := 0.35
const T_LIGHT := 2.0
const T_FADE := 0.5
const T_REDUCED := 0.9
const GRAVITY := 900.0
## Mitte der Träne im letzten Bild von `tod_dunkel` (Anteil des 144er Bilds): leicht rechts über der Mitte.
const DOT := Vector2(0.54, 0.47)
const GOLD := Color(0.93, 0.74, 0.34)
const GOLD_LIGHT := Color(1.0, 0.90, 0.62)

static var plays := 0          # Tests
static var last_total := 0.0   # Tests: Dauer der letzten Szene in Sekunden
static var last_skippable := false

var scene: PuzzleLevelScene
var room: RoomView
var cell: Vector2i
var skippable := false
var reduced := false
var t := 0.0
var total := 0.0
var finished := false
var _p0 := Vector2.ZERO        # Ansatz der Träne im Dunkel
var _floor_y := 0.0
var _fall := 0.0               # Dauer des Falls
var _sag := 0.0                # wie tief die Träne am Faden hängt, bevor sie sich löst
var _impact := Vector2.ZERO
var _max_r := 1.0
var _visual: Visual
var _light: Node2D
var _overlay: Control
var _fx_faded := false
var _dissolved := 0.0

signal done

## Läuft die Szene in diesem Spiel (Fenster vorhanden)?
static func applies() -> bool:
	return SilentScene.enabled

## Startet die Szene; `done` kommt, wenn sie vorbei ist. Rückgabe: der Ablauf.
static func start(sc: PuzzleLevelScene, c: Vector2i) -> DarkEndScene:
	var s := DarkEndScene.new()
	s.name = "DarkEndScene"
	s.scene = sc
	s.room = sc.current_room()
	s.cell = c
	sc.add_child(s)
	return s

func _ready() -> void:
	plays += 1
	skippable = GameState.scene_seen(SEEN_ID)
	last_skippable = skippable
	reduced = ObjectArt.reduced()
	var g := room.grid
	# Ansatz der Träne: Ist die Zelle darüber dunkel, hängt sie unter dieser Dunkelheit (Oberkante der Zelle);
	# sonst fließt sie aus dem Goldpunkt im Schlussbild von `tod_dunkel`.
	if scene.state.dark.has(cell + Vector2i.UP):
		_p0 = Vector2(g.cell_center(cell).x, g.cell_top_left(cell).y + 1.0)
	else:
		_p0 = g.cell_center(cell) + (DOT - Vector2(0.5, 0.5)) * CS
	_floor_y = _floor_of(cell)
	var avail := _floor_y - _p0.y
	_sag = clampf(avail - Visual.R * 2.9, 0.0, Visual.R * 2.2)
	var dist := maxf(avail - _sag - Visual.R * 2.9, 4.0)
	_fall = clampf(sqrt(2.0 * dist / GRAVITY), 0.25, 0.7)
	_impact = Vector2(_p0.x, _floor_y)
	var rect := Rect2(g.cell_top_left(Vector2i.ZERO), Vector2(g.cols, g.rows) * CS)
	for corner: Vector2 in [rect.position, rect.position + Vector2(rect.size.x, 0.0),
			rect.position + Vector2(0.0, rect.size.y), rect.end]:
		_max_r = maxf(_max_r, corner.distance_to(_impact))
	_max_r += CS * 0.8
	total = (T_REDUCED + T_FADE) if reduced else (T_CALM + T_FLOW + _fall + T_SPLASH + T_LIGHT + T_FADE)
	last_total = total
	_build(rect)
	set_process(true)

## Unterkante der Zelle, auf die die Träne fällt: die erste feste Zelle darunter.
func _floor_of(c: Vector2i) -> float:
	var y := c.y
	while room.data.in_bounds(Vector2i(c.x, y + 1)) and not PuzzleRules.is_solid(room.data, scene.state, Vector2i(c.x, y + 1)):
		y += 1
	return room.grid.cell_top_left(Vector2i(c.x, y + 1)).y

func _build(rect: Rect2) -> void:
	_light = Node2D.new()
	_light.name = "Licht"
	_light.z_index = 7
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/n12_licht.gdshader")
	m.set_shader_parameter("center", _impact)
	m.set_shader_parameter("radius", 1.0)
	m.set_shader_parameter("strength", 0.0)
	m.set_shader_parameter("room_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
	m.set_shader_parameter("cell", CS)
	_light.material = m
	_light.draw.connect(func() -> void: _light.draw_rect(rect.grow(CS * 3.0), Color.WHITE))
	room.add_child(_light)
	_visual = Visual.new()
	_visual.name = "Traene"
	_visual.z_index = 8
	_visual.owner_scene = self
	room.add_child(_visual)
	# Eingaben: Tippen und Tasten gehören der Szene (überspringen nur, wenn schon gesehen)
	var cl := CanvasLayer.new()
	cl.layer = LAYER
	cl.name = "Sperre"
	add_child(cl)
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.gui_input.connect(_on_gui_input)
	cl.add_child(_overlay)
	if scene.input != null:
		scene.input.clear()

func _on_gui_input(event: InputEvent) -> void:
	var tap := false
	if event is InputEventScreenTouch:
		tap = (event as InputEventScreenTouch).pressed
	elif event is InputEventMouseButton:
		tap = (event as InputEventMouseButton).pressed
	if tap:
		_overlay.accept_event()
		if skippable:
			skip()

func _input(event: InputEvent) -> void:
	if finished:
		return
	if event is InputEventKey and (event as InputEventKey).pressed:
		get_viewport().set_input_as_handled()
		if skippable:
			skip()

## Ein Tipp (nur bei schon gesehener Szene): sofort ans Ende.
func skip() -> void:
	if finished:
		return
	t = total
	_apply()
	_finish()

func _process(delta: float) -> void:
	if finished:
		return
	t += delta
	if t >= total:
		t = total
		_apply()
		_finish()
		return
	_apply()

# ---------------------------------------------------------------- Zeitleiste

## Fortschritt des Lichtkreises, 0 bis 1 (ruhige Fassung: Einblenden).
func light_progress() -> float:
	if reduced:
		return clampf(t / T_REDUCED, 0.0, 1.0)
	var t0 := T_CALM + T_FLOW + _fall + T_SPLASH * 0.3
	return clampf((t - t0) / T_LIGHT, 0.0, 1.0)

func _apply() -> void:
	var lp := light_progress()
	var fade_out := clampf((t - (total - T_FADE)) / T_FADE, 0.0, 1.0)
	var dl := room.dark_layer
	# Alles wird ruhig: Das Wabern der Dunkelheit läuft aus.
	if dl != null and dl.field != null:
		dl.field.speed = lerpf(1.0, 0.12, clampf(t / T_CALM, 0.0, 1.0))
	if reduced:
		if dl != null and dl.field != null:
			dl.field.set_fade(1.0 - lp)
		elif dl != null:
			dl.fill.modulate.a = 1.0 - lp
	else:
		var e := ease(lp, -1.7) if lp > 0.0 else 0.0   # langsam an, dann zügig, am Ende ruhig
		var r := lerpf(0.0, _max_r, 1.0 - pow(1.0 - lp, 2.2)) if lp > 0.0 else 0.0
		if dl != null and dl.field != null:
			dl.field.set_dissolve(_impact, r if lp > 0.0 else -1.0)
		elif dl != null:
			dl.fill.modulate.a = 1.0 - clampf(lp * 1.4, 0.0, 1.0)
		_dissolved = e
	var m := _light.material as ShaderMaterial
	var rr := (lerpf(0.0, _max_r, 1.0 - pow(1.0 - lp, 2.2)) if not reduced else _max_r * 0.6)
	m.set_shader_parameter("radius", maxf(rr, 0.001))
	m.set_shader_parameter("strength", (clampf(lp * 3.0, 0.0, 1.0) if lp > 0.0 else 0.0) * (1.0 - fade_out))
	# Das Schlussbild von `tod_dunkel` (Dunkel mit dem Goldpunkt) löst sich auf, sobald das Licht es erreicht.
	var fx := room._objects.get_node_or_null("TodDunkel")
	if fx != null and not fx.is_queued_for_deletion():
		var reach := _impact.distance_to(room.grid.cell_center(cell))
		var cur := rr if not reduced else 0.0
		var a := 1.0
		if reduced:
			a = 1.0 - lp
		elif lp > 0.0:
			a = 1.0 - clampf((cur - reach + CS * 0.5) / (CS * 0.8), 0.0, 1.0)
		(fx as CanvasItem).modulate.a = a
	_visual.queue_redraw()

func _finish() -> void:
	if finished:
		return
	finished = true
	var dl := room.dark_layer
	if dl != null and dl.field != null:
		dl.field.set_dissolve(_impact, _max_r * 2.0)
		dl.field.set_fade(0.0 if reduced else 1.0)
	elif dl != null:
		dl.fill.modulate.a = 0.0
	var fx := room._objects.get_node_or_null("TodDunkel")
	if fx != null and not fx.is_queued_for_deletion():
		(fx as CanvasItem).modulate.a = 0.0
	if is_instance_valid(_light):
		_light.queue_free()
	if is_instance_valid(_visual):
		_visual.queue_free()
	if is_instance_valid(_overlay):
		_overlay.get_parent().queue_free()
	done.emit()
	queue_free()

# ---------------------------------------------------------------- Bild

## Die goldene Träne samt Spritzer, gezeichnet im neuen Stil: gemalte Fläche, Rand in `dunkel` von Welt 4.
class Visual:
	extends Node2D
	## Halbmesser des Tropfens.
	const R := 9.0
	var owner_scene: DarkEndScene

	## Zustand der Träne zur Zeit `t`: {"pos": Mitte, "r": Halbmesser, "h": Höhe der Spitze über der Mitte,
	## "thread": Länge des Fadens bis zum Dunkel (0 = abgelöst), "stage": 0 Ruhe, 1 Fließen, 2 Fall, 3 Aufprall}.
	func state_at(t: float) -> Dictionary:
		var o := owner_scene
		if o.reduced:
			return {"pos": o._impact + Vector2(0.0, -R), "r": R, "h": R * 1.9, "thread": 0.0, "stage": 3, "k": 0.0}
		var calm := DarkEndScene.T_CALM
		var flow_end := calm + DarkEndScene.T_FLOW
		var fall_end := flow_end + o._fall
		if t < calm:
			return {"stage": 0}
		if t < flow_end:
			var k := (t - calm) / DarkEndScene.T_FLOW
			var grow := ease(k, 0.55)               # schwillt langsam, am Ende schwer
			var r := lerpf(1.2, R, grow)
			var h := lerpf(r * 1.1, R * 1.9, grow)
			var sag := o._sag * pow(k, 1.6)         # hängt immer tiefer
			var apex := o._p0 + Vector2(sin(t * 5.0) * 0.5 * k, sag)
			return {"pos": apex + Vector2(0.0, h), "r": r, "h": h, "thread": sag, "stage": 1, "k": k}
		if t < fall_end:
			var k := (t - flow_end) / o._fall
			var y0 := o._p0.y + o._sag + R * 1.9
			var y1 := o._floor_y - R
			var y := lerpf(y0, y1, k * k)
			return {"pos": Vector2(o._p0.x, y), "r": R * (1.0 - 0.1 * k), "h": R * (1.9 + 0.7 * k), "thread": 0.0, "stage": 2, "k": k}
		return {"pos": o._impact + Vector2(0.0, -R), "stage": 3, "k": clampf((t - fall_end) / DarkEndScene.T_SPLASH, 0.0, 1.0)}

	func _draw() -> void:
		var o := owner_scene
		if o == null:
			return
		var t := o.t
		var st := state_at(t)
		var stage := int(st["stage"])
		if stage == 0:
			return
		if stage == 3:
			_splash(float(st.get("k", 0.0)))
			if o.reduced:
				_drop(st["pos"], R, R * 1.9, 0.0, 1.0)
			return
		_drop(st["pos"], float(st["r"]), float(st["h"]), float(st["thread"]), 1.0)

	## Ein Tropfen mit Spitze nach oben: Kreis um `c`, Tangenten zur Spitze `h` darüber. `thread`: Faden nach oben bis
	## zum Dunkel.
	func _drop(c: Vector2, r: float, h: float, thread: float, alpha: float) -> void:
		var rim := N7Stil.dunkel(4)
		var glow := Color(DarkEndScene.GOLD, 0.22 * alpha)
		draw_circle(c, r * 2.4, glow)
		draw_circle(c, r * 1.7, Color(DarkEndScene.GOLD, 0.18 * alpha))
		var pts := _shape(c, r, maxf(h, r * 1.05))
		if thread > 0.6:
			# Faden: schmal, vom Dunkel bis zur Spitze
			var top := c + Vector2(0.0, -maxf(h, r * 1.05))
			var base := top + Vector2(0.0, -thread)
			var w := maxf(r * 0.28, 0.8)
			var fth := PackedVector2Array([base + Vector2(-w, 0), base + Vector2(w, 0), top + Vector2(w * 0.5, 0), top + Vector2(-w * 0.5, 0)])
			draw_colored_polygon(fth, Color(DarkEndScene.GOLD, alpha))
			draw_polyline(PackedVector2Array([fth[0], fth[3]]), rim, 1.4, true)
			draw_polyline(PackedVector2Array([fth[1], fth[2]]), rim, 1.4, true)
		draw_colored_polygon(pts, Color(DarkEndScene.GOLD.darkened(0.18), alpha))
		# Licht von oben links: heller Kern, kleiner Glanz
		var inner := _shape(c + Vector2(-r * 0.12, -r * 0.1), r * 0.72, maxf(h * 0.78, r * 0.8))
		draw_colored_polygon(inner, Color(DarkEndScene.GOLD, alpha))
		var core := _shape(c + Vector2(-r * 0.2, -r * 0.2), r * 0.36, r * 0.55)
		draw_colored_polygon(core, Color(DarkEndScene.GOLD_LIGHT, alpha))
		draw_circle(c + Vector2(-r * 0.38, -r * 0.1), r * 0.13, Color(1, 1, 1, 0.9 * alpha))
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, Color(rim, alpha), 1.8, true)

	static func _shape(c: Vector2, r: float, h0: float) -> PackedVector2Array:
		var h := maxf(h0, r * 1.05)
		var pts := PackedVector2Array()
		var s := sqrt(maxf(1.0 - (r / h) * (r / h), 0.0))
		var a1 := atan2(-r * r / h, r * s)
		var a2 := PI - a1
		pts.append(c + Vector2(0.0, -h))
		var n := 16
		for i in n + 1:
			var a := lerpf(a1, a2, float(i) / float(n))
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		return pts

	## Aufprall: ein flacher Ring und Funken, die kurz hochspringen.
	func _splash(k: float) -> void:
		var o := owner_scene
		var p := o._impact
		var rim := N7Stil.dunkel(4)
		var ring := lerpf(2.0, DarkEndScene.CS * 0.55, 1.0 - pow(1.0 - k, 2.0))
		var a := (1.0 - k) * 0.9
		draw_set_transform(p, 0.0, Vector2(1.0, 0.32))
		draw_arc(Vector2.ZERO, ring, 0.0, TAU, 28, Color(DarkEndScene.GOLD_LIGHT, a), 3.0, true)
		draw_arc(Vector2.ZERO, ring * 0.7, 0.0, TAU, 24, Color(DarkEndScene.GOLD, a * 0.8), 2.0, true)
		draw_set_transform(Vector2.ZERO)
		for i in 8:
			var ang := -PI * 0.5 + (float(i) - 3.5) * 0.28
			var v := Vector2(cos(ang), sin(ang)) * (DarkEndScene.CS * 0.9 + float(i % 3) * 9.0)
			var pos := p + Vector2(v.x * k, v.y * k + 80.0 * k * k * 0.6 - 4.0)
			draw_circle(pos, 2.4 * (1.0 - k) + 0.6, Color(DarkEndScene.GOLD_LIGHT, (1.0 - k)))
		if k < 0.5:
			var sq := 1.0 - k * 2.0
			draw_set_transform(p + Vector2(0, -2.0), 0.0, Vector2(1.0 + 0.8 * sq, 0.45))
			draw_circle(Vector2.ZERO, R * 0.9 * sq, Color(DarkEndScene.GOLD, sq))
			draw_set_transform(Vector2.ZERO)
		var _unused := rim
