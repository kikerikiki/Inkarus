class_name RainArt
extends RefCounted

## Welt 4 „Regen“ (Lauf T1, T1.2): alles außer Regen und Wolke (RainLayer).
## Zähler als Tropfen (`regen_anzeige`) über nassen Echos und über Inky,
## Weichpapier `u`, Löschblatt `v`, Wolken-Stopper `I` (Platzhalter),
## Dunkelheit (Platzhalter), das verlaufende Echo (`echo_verlaeuft`) und die
## Frage der Wurfvorschau, ob das Echo am Ziel im Regen steht.
##
## Reine Darstellung: Was nass ist, was reißt und was die Dunkelheit nimmt,
## sagt allein PuzzleRules.

const CS := PuzzleGrid.CELL_SIZE
## Spitze des Schildchens im Bild `regen_anzeige` (Zeile 61 von 144, wie
## `nass_anzeige`).
const MARK_TIP := 61.0
## Farben der selbst gezeichneten Teile: Papier und Rand des Schildchens,
## Regenstriche der Vorschau, Dunkelheit.
const PAPER := Color(0.953, 0.937, 0.871)
const INK := Color(0.10, 0.09, 0.08)
const RAIN_INK := Color(0.36, 0.38, 0.48)
const DARK := Color(0.045, 0.04, 0.06)
## Das Bild `echo_verlaeuft` ist hellgrau wie ein trockenes Echo; was
## verläuft, ist aber immer nass (dunkel). Abgedunkelt, damit es nicht
## aufblitzt.
const WASH_TONE := Color(0.5, 0.5, 0.54)
## Mehr Tropfen passen nicht in ein Schildchen: darüber eine Zahl.
const MAX_SLOTS := 5

# ---------------------------------------------------------------- Zähler

## Bild von `regen_anzeige` für `count` von `total` Zügen, -1 = der Streifen
## hat dafür kein Bild (er kennt nur drei Tropfen: Bild 1 = 3, 2 = 2, 3 = 1).
static func counter_frame(count: int, total: int) -> int:
	if total == 3 and count >= 1 and count <= 3:
		return 3 - count
	return -1

## Der Zähler als Schildchen, die Spitze auf `tip`: `count` volle von `total`
## Tropfen. Für rain 3 aus dem Streifen; für andere Werte im selben Stil
## gezeichnet (so viele Tropfen wie `total`, ab sechs ein Tropfen mit Zahl).
static func draw_counter(ci: CanvasItem, tip: Vector2, count: int, total: int,
		alpha: float = 1.0) -> void:
	var f := counter_frame(count, total)
	if f >= 0:
		ObjectArt.draw(ci, "regen_anzeige", f,
			Rect2(tip.x - CS * 0.5, tip.y - MARK_TIP * CS / 144.0, CS, CS),
			ObjectArt.FULL, Color(1, 1, 1, alpha))
		return
	var slots := clampi(total, 1, MAX_SLOTS)
	var number := total > MAX_SLOTS
	if number:
		slots = 1
	var w := 13.0 + 13.5 * float(slots) + (16.0 if number else 0.0)
	var h := 23.0
	var box := Rect2(tip.x - w * 0.5, tip.y - 6.0 - h, w, h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PAPER, alpha)
	sb.border_color = Color(INK, alpha)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(5)
	sb.anti_aliasing = true
	ci.draw_style_box(sb, box)
	var tail := PackedVector2Array([Vector2(tip.x - 5.0, box.end.y - 2.0),
		Vector2(tip.x + 5.0, box.end.y - 2.0), tip])
	ci.draw_colored_polygon(tail, Color(PAPER, alpha))
	ci.draw_polyline(PackedVector2Array([tail[0] + Vector2(0, 1.5), tip, tail[1] + Vector2(0, 1.5)]),
		Color(INK, alpha), 2.0, true)
	var x0 := box.position.x + 6.5 + 6.75
	for i in slots:
		var full := count > 0 if number else i < count
		PuzzleLevelScene.draw_drop(ci, Vector2(x0 + 13.5 * float(i), box.get_center().y + 1.0),
			6.0, Color(INK, alpha), full)
	if number:
		var font := ThemeDB.fallback_font
		ci.draw_string(font, Vector2(x0 + 9.0, box.get_center().y + 6.0), str(maxi(count, 0)),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(INK, alpha))

# ---------------------------------------------------------------- Inky

## Inkys Zähler nach dem Zustand (PuzzleLevelScene.sync_board): sichtbar,
## solange er unter `rain` steht oder Inky im Regen ist; in Räumen ohne Regen
## nie.
static func sync_inky(scene: PuzzleLevelScene) -> void:
	if scene.player_node == null:
		return
	var mark := scene.player_node.get_node_or_null("RainMark") as InkyMark
	var d := scene.data
	var s := scene.state
	var on := d != null and s != null and d.rain > 0 and not s.dead and not s.won \
		and (s.rain_inky < d.rain or PuzzleRules.in_rain(d, s, s.player))
	if mark == null:
		if not on:
			return
		mark = InkyMark.new()
		mark.name = "RainMark"
		mark.scene = scene
		scene.player_node.add_child(mark)
	mark.show_count(on, s.rain_inky if on else 0, d.rain if on else 0)

## Das Schildchen über Inkys Kopf (Kind von `player_node`, läuft mit ihm).
class InkyMark:
	extends Node2D
	## Abstand der Spitze über dem Scheitel.
	const GAP := 3.0
	var scene: PuzzleLevelScene
	var count := 0
	var total := 0

	func _ready() -> void:
		z_index = 4
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func show_count(on: bool, p_count: int, p_total: int) -> void:
		visible = on
		set_process(on)
		if p_count != count or p_total != total:
			count = p_count
			total = p_total
			queue_redraw()
		_place()

	func _place() -> void:
		position = Vector2(0, RainArt.CS * (0.5 - PuzzleLevelScene.INKY_HEIGHT) - GAP
			+ (scene.stand_drop() if scene != null else 0.0))

	func _process(_delta: float) -> void:
		_place()

	func _draw() -> void:
		RainArt.draw_counter(self, Vector2.ZERO, count, total)

# ---------------------------------------------------------------- Vorschau

static var _wet_cache: Array = []

## Steht das Echo eines Wurfs auf `target` danach im Regen? Rückgabe: -1 =
## nein (trocken, kein Regenraum, kein Echo), sonst der Zähler, den es nach
## dem Wurf trägt (0 = es verläuft noch im selben Zug). Gerechnet wird der
## Wurf auf einer Kopie des Zustands; die Regeln bleiben, wie sie sind.
static func throw_wet(data: PuzzleLevelData, s: PuzzleState, target: Vector2i) -> int:
	if data.rain <= 0 or s == null:
		return -1
	if _wet_cache.size() == 5 and is_same(_wet_cache[0], s) and _wet_cache[1] == s.tick \
			and _wet_cache[2] == target and is_same(_wet_cache[3], data):
		return _wet_cache[4]
	var out := _throw_wet(data, s, target)
	_wet_cache = [s, s.tick, target, data, out]
	return out

static func _throw_wet(data: PuzzleLevelData, s: PuzzleState, target: Vector2i) -> int:
	var probe := s.clone()
	var events := PuzzleRules.apply_throw(data, probe, target)
	var rest := Vector2i(-1, -1)
	for e: Dictionary in events:
		match str(e["t"]):
			"statue":
				rest = e["at"]
			"washed":
				if e["at"] == rest:
					return 0
	if rest.x < 0 or not probe.wet.has(rest):
		return -1
	return int(probe.wet[rest])

## Regen am Zielring der Vorschau: schräge Striche über dem Ring und der
## Zähler, den das Echo nach dem Wurf trägt.
static func draw_preview(ci: CanvasItem, land: Vector2, left: int, total: int) -> void:
	var col := Color(RAIN_INK, 0.9)
	for i in 5:
		var x := land.x - 22.0 + 11.0 * float(i)
		var y := land.y - 31.0 + (5.0 if i % 2 == 1 else 0.0)
		ci.draw_line(Vector2(x + 3.0, y - 9.0), Vector2(x, y + 5.0), col, 2.4, true)
	draw_counter(ci, land + Vector2(0, -44.0), left, total, 0.95)

# ---------------------------------------------------------------- Ereignisse

## Vor dem Abspielen einer Aktion (LevelAnimator._prepare): Ein Echo, das in
## dieser Aktion verläuft, gehört ab jetzt nicht mehr zum Objekt-Abgleich. Es
## bleibt stehen, bis sein `washed` gespielt wird (sonst zerflösse es wie ein
## zurückgeholtes).
static func prepare(room: RoomView, events: Array) -> void:
	var src: Dictionary = {}     # Zelle jetzt -> Zelle des Nodes
	var wash: Dictionary = {}    # Zelle des Verlaufens -> Node
	for e: Dictionary in events:
		match str(e["t"]):
			"push", "obj_fall":
				var from: Vector2i = e["from"]
				var o: Vector2i = src.get(from, from)
				src.erase(from)
				src[e["to"]] = o
			"washed":
				var at: Vector2i = e["at"]
				var key := "e:%s" % src.get(at, at)
				var n: Node2D = room._obj_nodes.get(key)
				if n != null:
					room._obj_nodes.erase(key)
					n.set_meta("dissolving", true)
					wash[at] = n
	room.set_meta("w4_wash", wash)

## Ereignisse der Regeln, die mehr brauchen als den Abgleich mit dem Zustand
## (LevelAnimator.play).
static func event(scene: PuzzleLevelScene, e: Dictionary) -> void:
	var room := scene.current_room()
	match str(e["t"]):
		"washed":
			wash(room, e["at"])
			scene.update_budget_ui()   # die Tinte ist sofort wieder bei Inky
		"cloud_held":
			if room.rain_layer != null:
				room.rain_layer.cloud_held(int(e["dx"]))

## Das Echo auf `at` verläuft: Sein Bild ist sofort weg, an der Zelle läuft
## einmal `echo_verlaeuft` (6 Bilder).
static func wash(room: RoomView, at: Vector2i) -> void:
	var held: Dictionary = room.get_meta("w4_wash", {})
	var facing := 1
	var n: Variant = held.get(at)
	held.erase(at)
	if n != null and is_instance_valid(n) and not (n as Node).is_queued_for_deletion():
		if n is EchoSprite:
			facing = (n as EchoSprite).facing
		(n as Node).queue_free()
	var fx := StripSprite.make("echo_verlaeuft", room.grid.cell_center(at))
	fx.name = "Verlaeuft"
	fx.scale.x = float(facing)
	fx.set_meta("dissolving", true)
	fx.set_meta("washed_at", at)
	fx.modulate = WASH_TONE
	room._objects.add_child(fx)
	room.set_meta("w4_washed", int(room.get_meta("w4_washed", 0)) + 1)
	fx.once(PackedInt32Array(range(ObjectArt.frames("echo_verlaeuft"))), fx.queue_free)

## Inky zerfließt im Regen (Tod "rain"): dasselbe Bild an seiner Stelle, in
## seiner Farbe. Platzhalter.
static func melt_fx(room: RoomView, field_pos: Vector2, facing: int) -> void:
	var fx := StripSprite.make("echo_verlaeuft", field_pos)
	fx.name = "Zerfliesst"
	fx.scale.x = float(facing)
	fx.modulate = Color(0.25, 0.25, 0.3)
	fx.set_meta("dissolving", true)
	room._objects.add_child(fx)
	fx.once(PackedInt32Array([2, 3, 4, 5]), fx.queue_free)

# ---------------------------------------------------------------- Zellen

## Weichpapier 'u' aus dem Streifen `weichpapier`: Bild 1 heil, Bild 2
## durchhängend (es trägt gerade: "ua"), Bild 3 reißt, Bild 4 gerissen
## ("ug"). Fest oder Luft sagt PuzzleRules.is_solid.
class SoftCell:
	extends PaperArt.Cell
	## Die Reste des gerissenen Papiers bleiben blass stehen.
	const TORN_ALPHA := 0.5
	## 0 heil, 1 belastet, 2 gerissen
	var _look := 0
	## Wie oft es gerissen ist (Tests).
	var tears := 0

	func _built() -> void:
		art = _strip("weichpapier")

	func look() -> int:
		return _look

	func tearing() -> bool:
		return art.is_playing_once()

	func refresh(s: PuzzleState, snap: bool = false) -> void:
		var now := 0
		if s.used.has(PuzzleState.used_key(cell, "ug")):
			now = 2
		elif s.used.has(PuzzleState.used_key(cell, "ua")):
			now = 1
		if snap or not _known:
			_show_look(now)
		elif now != _look:
			if now == 2:
				_look = 2
				tears += 1
				art.modulate.a = 1.0
				art.once(PackedInt32Array([2, 2, 3]), _show_look.bind(2))
			else:
				_show_look(now)
		_known = true

	func _show_look(now: int) -> void:
		_look = now
		art.still([0, 1, 3][now])
		art.modulate.a = TORN_ALPHA if now == 2 else 1.0

## Löschblatt 'v' aus dem Streifen `loeschblatt`: Bild 1 leer, Bild 2 saugt,
## Bild 3 vollgesogen (ein Echo ist hier gebunden).
class BlotCell:
	extends PaperArt.Cell
	var _bound := false

	func _built() -> void:
		art = _strip("loeschblatt")

	func bound() -> bool:
		return _bound

	func refresh(s: PuzzleState, snap: bool = false) -> void:
		var now := s.statues.has(cell) or s.wet.has(cell)
		if snap or not _known:
			_bound = now
			art.still(2 if now else 0)
		elif now != _bound:
			_bound = now
			if now:
				art.once(PackedInt32Array([1, 2]))
			else:
				art.still(0)
		_known = true

## Wolken-Stopper 'I': Platzhalter. Ein blasser gestrichelter Pfosten mit
## zwei Querstrichen; die Wolke bedeckt diese Zelle nie.
class StopperCell:
	extends PaperArt.Cell

	func _draw() -> void:
		var cs := PaperArt.CS
		var col := Color(ink, 0.38)
		var x := cs * 0.5
		draw_dashed_line(Vector2(x, cs * 0.12), Vector2(x, cs * 0.88), col, 2.5, 7.0, true)
		draw_line(Vector2(x - 9.0, cs * 0.12), Vector2(x + 9.0, cs * 0.12), col, 2.5, true)
		draw_line(Vector2(x - 9.0, cs * 0.88), Vector2(x + 9.0, cs * 0.88), col, 2.5, true)

# ---------------------------------------------------------------- Dunkelheit

## Dunkelheit (Platzhalter): Dunkle Zellen sind tintenschwarz mit weichem
## Rand. Zellen, die ein Schritt nimmt, blenden ein. In der Aktion vor dem
## nächsten Schritt (PuzzleRules.dark_steps_left == 1) pulsiert ein dunkler
## Schleier in den Zellen, nach denen sie greift; bei „Bewegung reduzieren“
## steht er still.
class DarkLayer:
	extends Node2D
	const FADE := 0.3
	const EDGE := [[3.0, 0.42], [6.0, 0.24], [9.0, 0.12]]
	const WARN_LOW := 0.14
	const WARN_HIGH := 0.38
	const PULSE := 1.1   # s je Puls

	var room: RoomView
	## Zelle -> Deckkraft 0..1
	var _alpha: Dictionary = {}
	var _next: Array[Vector2i] = []
	var _warn := false
	var _t := 0.0

	func setup(p_room: RoomView) -> void:
		room = p_room
		name = "Dark"
		z_index = 5
		set_process(false)
		refresh(PuzzleRules.initial_state(room.data), true)

	func refresh(s: PuzzleState, snap: bool) -> void:
		var d := room.data
		var instant := snap or ObjectArt.reduced()
		for cell: Vector2i in _alpha.keys():
			if not s.dark.has(cell):
				_alpha.erase(cell)
		for cell: Vector2i in s.dark:
			if not _alpha.has(cell):
				_alpha[cell] = 1.0 if instant else 0.0
			elif instant:
				_alpha[cell] = 1.0
		_warn = PuzzleRules.dark_steps_left(d, s) == 1 and not s.dead and not s.won
		_next.clear()
		if _warn:
			var seen: Dictionary = {}
			for c: Vector2i in s.dark:
				for n: Vector2i in [c + Vector2i.RIGHT, c + Vector2i.LEFT, c + Vector2i.DOWN, c + Vector2i.UP]:
					if d.in_bounds(n) and not s.dark.has(n) and not seen.has(n) \
							and d.at(n) != "#" and d.at(n) != "h":
						seen[n] = true
						_next.append(n)
		set_process(true)
		queue_redraw()

	## Tests.
	func dark_cells() -> Array:
		var out := _alpha.keys()
		out.sort()
		return out

	func alpha_of(cell: Vector2i) -> float:
		return float(_alpha.get(cell, 0.0))

	func warns() -> bool:
		return _warn

	func next_cells() -> Array:
		var out: Array = _next.duplicate()
		out.sort()
		return out

	func warn_alpha() -> float:
		if not _warn:
			return 0.0
		if ObjectArt.reduced():
			return (WARN_LOW + WARN_HIGH) * 0.5
		return lerpf(WARN_LOW, WARN_HIGH, 0.5 - 0.5 * cos(_t * TAU / PULSE))

	func _process(delta: float) -> void:
		var busy := false
		for cell: Vector2i in _alpha:
			if float(_alpha[cell]) < 1.0:
				_alpha[cell] = minf(1.0, float(_alpha[cell]) + delta / FADE)
				busy = true
		if _warn and not ObjectArt.reduced():
			_t += delta
			busy = true
		if busy:
			queue_redraw()
		else:
			set_process(false)

	func _draw() -> void:
		var g := room.grid
		for cell: Vector2i in _next:
			var r := g.cell_rect(cell)
			var a := warn_alpha()
			draw_rect(r.grow(-3.0), Color(RainArt.DARK, a))
			draw_rect(r.grow(-11.0), Color(RainArt.DARK, a * 0.6))
		for cell: Vector2i in _alpha:
			var a := float(_alpha[cell])
			var r := g.cell_rect(cell)
			for e: Array in EDGE:
				draw_rect(r.grow(float(e[0])), Color(RainArt.DARK, float(e[1]) * a))
		for cell: Vector2i in _alpha:
			draw_rect(g.cell_rect(cell), Color(RainArt.DARK, float(_alpha[cell])))
