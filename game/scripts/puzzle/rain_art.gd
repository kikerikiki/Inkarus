class_name RainArt
extends RefCounted

## Welt 4 „Regen“ (Lauf T1, T1.2; Grafik aus Lauf T2): alles außer Regen und
## Wolke (RainLayer). Zähler als Tropfen (`regen_anzeige`) über nassen Echos
## und über Inky, Weichpapier `u`, Löschblatt `v`, Wolken-Stopper `I`
## (`wolken_stopper`), Haken `J` (`haken`), Dunkelheit (`dunkel`,
## `dunkel_rand`, `dunkel_ansage`, `dunkel_frisst`), das verlaufende Echo
## (`echo_verlaeuft`), die Tode im Regen und im Dunkel (`tod_regen`,
## `tod_dunkel`), das Schlussbild von `end: dark` und die Frage der
## Wurfvorschau, ob das Echo am Ziel im Regen steht.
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
## verläuft, ist aber immer nass, also in der Farbe des Skins (Lauf T2). Das
## Grau des Bildes wird mit ihr eingefärbt; WASH_LIFT hellt sie so weit auf,
## dass die Zeichnung im Bild auch bei schwarzer Tinte lesbar bleibt.
const WASH_LIFT := 0.38
## Das hängende Echo am Haken hängt so viel tiefer (6 px im 144er-Bild).
const HOOK_DROP := PuzzleGrid.CELL_SIZE * 6.0 / 144.0
## Nach `tod_dunkel` im Abschlussraum (`end: dark`) steht die Träne so lange
## allein, bevor der Raum als geschafft gilt.
const TEAR_HOLD := 0.9

## Farbe des verlaufenden Echos: die Tinte des gewählten Skins.
static func wash_tone() -> Color:
	var ink := Skins.color()
	return Color(lerpf(ink.r, 1.0, WASH_LIFT), lerpf(ink.g, 1.0, WASH_LIFT),
		lerpf(ink.b, 1.0, WASH_LIFT), 1.0)
## Mehr Tropfen passen nicht in ein Schildchen: darüber eine Zahl.
const MAX_SLOTS := 5

# ---------------------------------------------------------------- Zähler

## Bild von `regen_anzeige` für `count` von `total` Zügen, -1 = der Streifen
## hat dafür kein Bild (er kennt nur drei Tropfen: Bild 1 = 3, 2 = 2, 3 = 1).
static func counter_frame(count: int, total: int) -> int:
	if total == 3 and count >= 1 and count <= 3:
		return 3 - count
	return -1

## Größe des Schildchens (ohne Zeiger) für `count` von `total` Tropfen.
static func counter_size(count: int, total: int) -> Vector2:
	if counter_frame(count, total) >= 0:
		return Vector2(60.0, 23.0)
	var slots := clampi(total, 1, MAX_SLOTS)
	var number := total > MAX_SLOTS
	if number:
		slots = 1
	return Vector2(13.0 + 13.5 * float(slots) + (16.0 if number else 0.0), 23.0)

## Der Zähler als Schildchen, die Spitze auf `tip`: `count` volle von `total`
## Tropfen. Für rain 3 aus dem Streifen; für andere Werte im selben Stil
## gezeichnet (so viele Tropfen wie `total`, ab sechs ein Tropfen mit Zahl).
## `shift` (Lauf S2, B3): rückt das Schildchen gegen die Standardlage über der
## Spitze (MarkPlace); der Zeiger folgt und zeigt weiter auf `tip`. Die Tropfen
## bleiben aufrecht.
static func draw_counter(ci: CanvasItem, tip: Vector2, count: int, total: int,
		alpha: float = 1.0, shift: Vector2 = Vector2.ZERO) -> void:
	var f := counter_frame(count, total)
	var moved := shift.length() >= 0.05
	if f >= 0:
		if not moved:
			ObjectArt.draw(ci, "regen_anzeige", f,
				Rect2(tip.x - CS * 0.5, tip.y - MARK_TIP * CS / 144.0, CS, CS),
				ObjectArt.FULL, Color(1, 1, 1, alpha))
			return
		var cut := 47.0 / 144.0   # ohne den Zeiger des Bildes (ab Zeile 47)
		ObjectArt.draw(ci, "regen_anzeige", f,
			Rect2(tip.x - CS * 0.5 + shift.x, tip.y - MARK_TIP * CS / 144.0 + shift.y, CS, CS * cut),
			Rect2(0, 0, 1, cut), Color(1, 1, 1, alpha))
		MarkPlace.close_gap(ci, "regen_anzeige", f, tip, shift, alpha)
		var bs := counter_size(count, total)
		MarkPlace.draw_tail(ci, tip, Rect2(tip + MarkPlace.BODY_C + shift - bs * 0.5, bs), alpha)
		return
	var slots := clampi(total, 1, MAX_SLOTS)
	var number := total > MAX_SLOTS
	if number:
		slots = 1
	var w := 13.0 + 13.5 * float(slots) + (16.0 if number else 0.0)
	var h := 23.0
	var box := Rect2(tip.x - w * 0.5 + shift.x, tip.y - 6.0 - h + shift.y, w, h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PAPER, alpha)
	sb.border_color = Color(INK, alpha)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(5)
	sb.anti_aliasing = true
	ci.draw_style_box(sb, box)
	if moved:
		MarkPlace.draw_tail(ci, tip, box, alpha)
	else:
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

# ---------------------------------------------------------------- Schub-Pfeil

## Blau der Pfeile an den Pinselpunkten (`pinselpunkt_rechts`): gut für dich.
const PUSH_BLUE := Color(0.16, 0.30, 0.63)

## Würde ein Schritt von Inky das nasse Echo auf `cell` schieben? Rückgabe:
## die Schubrichtung (-1 links, 1 rechts), 0 = nein. Gefragt wird die Regel
## selbst: der Schritt auf einer Kopie des Zustands (Lauf T3, A2.1).
static func push_dir(data: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> int:
	if data == null or s == null or s.dead or s.won or not s.wet.has(cell) \
			or cell.y != s.player.y or absi(cell.x - s.player.x) != 1:
		return 0
	var dx := cell.x - s.player.x
	for e: Dictionary in PuzzleRules.apply_move(data, s.clone(), dx):
		if str(e["t"]) == "push" and e["from"] == cell:
			return dx
	return 0

## Nach jedem Abgleich (PuzzleLevelScene.sync_board): Steht Inky direkt neben
## einem nassen Echo, das ein Schritt schieben würde, trägt es einen kleinen
## Pfeil in Schubrichtung. In jeder Welt mit nassen Echos.
static func sync_push(scene: PuzzleLevelScene) -> void:
	if scene.rooms.is_empty():
		return
	var room := scene.current_room()
	var hint := room.get_node_or_null("PushHint") as PushHint
	var s := scene.state
	var at := Vector2i(-1, -1)
	var dir := 0
	if s != null and not s.wet.is_empty():
		for dx: int in [-1, 1]:
			var cell: Vector2i = s.player + Vector2i(dx, 0)
			if push_dir(scene.data, s, cell) != 0:
				at = cell
				dir = dx
				break
	if hint == null:
		if dir == 0:
			return
		hint = PushHint.new()
		hint.name = "PushHint"
		hint.scene = scene
		room.add_child(hint)
	var center := Vector2.ZERO
	if dir != 0:
		center = room.grid.cell_center(at) + Vector2(0, scene.cargo_drop(at))
	hint.point(at, dir, center)

## Der Pfeil am nassen Echo: an der Seite, zu der es rutscht, auf halber Höhe
## der Gestalt. Gezeichnet im Stil der Pfeile an den Pinselpunkten (blauer
## Schaft mit Spitze), mit hellem Rand, damit er auch vor Regen und Dunkel
## steht. Er wippt leicht in Schubrichtung; bei „Bewegung reduzieren“ steht
## er. Solange eine Aktion läuft, ist er weg.
class PushHint:
	extends Node2D
	## Maße in px bei 72er-Zellen: wie der Pfeil im Pinselpunkt, etwas größer.
	const LEN := 24.0
	const HEAD := 10.0
	const HEAD_H := 16.0
	const SHAFT_H := 5.0
	## Mitte des Pfeils: so weit neben und unter der Zellmitte.
	const SIDE := 0.40
	const DOWN := 0.14
	const BOB := 3.0
	var scene: PuzzleLevelScene
	var cell := Vector2i(-1, -1)
	var dir := 0
	var _base := Vector2.ZERO
	var _clock := 0.0

	func _ready() -> void:
		z_index = 4

	func point(p_cell: Vector2i, p_dir: int, center: Vector2) -> void:
		if p_cell != cell or p_dir != dir:
			_clock = 0.0
			queue_redraw()
		cell = p_cell
		dir = p_dir
		_base = center + Vector2(RainArt.CS * SIDE * float(dir), RainArt.CS * DOWN)
		position = _base
		visible = shown()
		set_process(dir != 0)

	## Ist der Pfeil gerade zu sehen (Tests)?
	func shown() -> bool:
		return dir != 0 and scene != null and not scene._busy and not scene._transitioning \
			and not scene.level_done

	func _process(delta: float) -> void:
		visible = shown()
		if not visible or ObjectArt.reduced():
			position = _base
			return
		_clock += delta
		position = _base + Vector2(float(dir) * BOB * (0.5 - 0.5 * cos(_clock * TAU * 1.2)), 0)

	func _draw() -> void:
		if dir == 0:
			return
		var d := float(dir)
		var x0 := -LEN * 0.5 * d
		var x1 := (LEN * 0.5 - HEAD) * d
		var x2 := LEN * 0.5 * d
		var pts := PackedVector2Array([Vector2(x0, -SHAFT_H * 0.5), Vector2(x1, -SHAFT_H * 0.5),
			Vector2(x1, -HEAD_H * 0.5), Vector2(x2, 0), Vector2(x1, HEAD_H * 0.5),
			Vector2(x1, SHAFT_H * 0.5), Vector2(x0, SHAFT_H * 0.5)])
		var rim := pts.duplicate()
		rim.append(pts[0])
		draw_polyline(rim, RainArt.PAPER, 5.0, true)
		draw_colored_polygon(pts, RainArt.PUSH_BLUE)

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
	var wind := data.wind
	data.wind = 0   # die Vorschau zeigt den Wurf ohne Wind (Lauf R1, A10)
	var events := PuzzleRules.apply_throw(data, probe, target)
	data.wind = wind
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
## dieser Aktion verläuft oder von der Dunkelheit gefressen wird, gehört ab
## jetzt nicht mehr zum Objekt-Abgleich. Es bleibt stehen, bis sein Ereignis
## gespielt wird (sonst zerflösse es wie ein zurückgeholtes). Zellen, die die
## Dunkelheit in dieser Aktion nimmt, bleiben hell bis zu ihrem Ereignis.
static func prepare(room: RoomView, events: Array) -> void:
	var src: Dictionary = {}     # Zelle jetzt -> Zelle des Nodes
	var wash: Dictionary = {}    # Zelle des Verlaufens -> Node
	var eaten: Dictionary = {}   # Zelle des Gefressenen -> Node
	var growth: Array = []
	for e: Dictionary in events:
		match str(e["t"]):
			"push", "obj_fall":
				var from: Vector2i = e["from"]
				var o: Vector2i = src.get(from, from)
				src.erase(from)
				src[e["to"]] = o
			"washed":
				var at: Vector2i = e["at"]
				var n := _take(room, src.get(at, at))
				if n != null:
					wash[at] = n
			"obj_gone":
				if bool(e.get("dark", false)):
					var at: Vector2i = e["at"]
					var n := _take(room, src.get(at, at))
					if n != null:
						eaten[at] = n
			"dark":
				growth.append_array(e["cells"])
	room.set_meta("w4_wash", wash)
	room.set_meta("w4_eaten", eaten)
	if room.dark_layer != null:
		room.dark_layer.hold(growth)

## Den Echo-Node der Zelle aus dem Objekt-Abgleich nehmen (null: dort steht
## kein Echo, z. B. ein Block).
static func _take(room: RoomView, cell: Vector2i) -> Node2D:
	var key := "e:%s" % cell
	var n: Node2D = room._obj_nodes.get(key)
	if n != null:
		room._obj_nodes.erase(key)
		n.set_meta("dissolving", true)
	return n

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
		"dark":
			if room.dark_layer != null:
				room.dark_layer.grow(e["cells"], scene.state)
		"obj_gone":
			if bool(e.get("dark", false)):
				eaten(room, e["at"])

## Das Echo auf `at` verläuft: Sein Bild ist sofort weg, an der Zelle läuft
## einmal `echo_verlaeuft` (6 Bilder) in der Farbe des Skins.
static func wash(room: RoomView, at: Vector2i) -> void:
	var held: Dictionary = room.get_meta("w4_wash", {})
	var facing := 1
	var sink := 0.0
	var n: Variant = held.get(at)
	held.erase(at)
	if n != null and is_instance_valid(n) and not (n as Node).is_queued_for_deletion():
		if n is EchoSprite:
			facing = (n as EchoSprite).facing
		sink = float((n as Node).get_meta("sink", 0.0))
		(n as Node).queue_free()
	var fx := StripSprite.make(FroschEcho.strip("echo_verlaeuft"), room.grid.cell_center(at) + Vector2(0, sink))
	fx.name = "Verlaeuft"
	fx.scale.x = float(facing)
	fx.set_meta("dissolving", true)
	fx.set_meta("washed_at", at)
	fx.modulate = wash_tone()
	room._objects.add_child(fx)
	room.set_meta("w4_washed", int(room.get_meta("w4_washed", 0)) + 1)
	fx.once(PackedInt32Array(range(ObjectArt.frames("echo_verlaeuft"))), fx.queue_free)

## Die Dunkelheit frisst das Echo auf `at` (die Zelle bleibt hell): Sie
## schnappt zu (`dunkel_frisst`), das Echo ist weg, sie zieht sich zurück.
static func eaten(room: RoomView, at: Vector2i) -> void:
	var held: Dictionary = room.get_meta("w4_eaten", {})
	var n: Variant = held.get(at)
	held.erase(at)
	var gone := func() -> void:
		if n != null and is_instance_valid(n) and not (n as Node).is_queued_for_deletion():
			(n as Node).queue_free()
	room.set_meta("w4_eaten_count", int(room.get_meta("w4_eaten_count", 0)) + 1)
	if room.dark_layer == null or ObjectArt.reduced():
		gone.call()
		return
	room.dark_layer.snap_at(at, gone)

## Inky zerfließt im Regen (Tod "rain"): `tod_regen` an seiner Stelle, sein
## eigenes Bild ist weg. Rückgabe: Dauer in Sekunden.
static func rain_death(room: RoomView, field_pos: Vector2, facing: int) -> float:
	var fx := StripSprite.make("tod_regen", field_pos)
	fx.name = "TodRegen"
	fx.scale.x = float(facing)
	fx.material = Skins.material()   # Lauf T3: in der Farbe des Skins, wie Inky
	fx.set_meta("dissolving", true)
	room._objects.add_child(fx)
	var n := ObjectArt.frames("tod_regen")
	# Lauf T6, B3: jeder Tod unter 0,4 s (DeathArt): der Streifen läuft schneller.
	var sp := DeathArt.strip_speed("tod_regen", n)
	fx.once(PackedInt32Array(range(n)), func() -> void:
		var tw := fx.create_tween()
		tw.tween_property(fx, "modulate:a", 0.0, 0.1)
		tw.tween_callback(fx.queue_free), sp)
	return float(n) / ObjectArt.fps("tod_regen") / sp

## Material für `tod_dunkel` (Lauf T3): färbt nur Inky in der Farbe des Skins,
## Dunkel und Träne bleiben (shaders/dark_death_tint.gdshader). Eines je Farbe.
const DARK_DEATH_SHADER := "res://shaders/dark_death_tint.gdshader"
static var _dark_death_mats: Dictionary = {}

static func dark_death_material() -> ShaderMaterial:
	var ink := Skins.color()
	var key := ink.to_html(false)
	if not _dark_death_mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(DARK_DEATH_SHADER)
		m.set_shader_parameter("ink", ink)
		m.set_shader_parameter("frames", float(ObjectArt.frames("tod_dunkel")))
		_dark_death_mats[key] = m
	return _dark_death_mats[key]

## Das Dunkel schließt sich um Inky (Tod "dark" und Schlussbild `end: dark`):
## `tod_dunkel` auf seiner Zelle, über der Dunkelheit; die Zelle selbst bleibt
## darunter so lange hell. Das letzte Bild (dunkel, nur die Träne) bleibt
## stehen, bis der Raum neu beginnt. Rückgabe: Dauer in Sekunden.
static func dark_death(room: RoomView, cell: Vector2i, facing: int, fast: bool = false) -> float:
	# Stand die Zelle schon dunkel da (Inky ist hineingegangen), beginnt das
	# Bild dort, wo das Dunkel ihn schon umschließt (Bild 3).
	var first := 2 if room.dark_layer != null and room.dark_layer.shown(cell) else 0
	var old := room._objects.get_node_or_null("TodDunkel")
	if old != null:
		old.name = "TodDunkelAlt"
		old.queue_free()
	var fx := StripSprite.make("tod_dunkel", room.grid.cell_center(cell))
	fx.name = "TodDunkel"
	fx.scale.x = float(facing)
	fx.material = dark_death_material()
	fx.z_index = 6   # über der Dunkelheit (5)
	fx.set_meta("dissolving", true)
	fx.set_meta("cell", cell)
	room._objects.add_child(fx)
	if room.dark_layer != null:
		room.dark_layer.cover(cell, fx)
	var n := ObjectArt.frames("tod_dunkel")
	if ObjectArt.reduced():
		fx.still(n - 1)
		return 0.25
	# `fast` (Tod, Lauf T6 B3): unter 0,4 s. Das Schlussbild von `end: dark` bleibt langsam.
	var sp := 1.0
	if fast:
		sp = maxf(1.0, float(n - first) / ObjectArt.fps("tod_dunkel") / DeathArt.STRIP_TIME)
	fx.once(PackedInt32Array(range(first, n)), Callable(), sp)
	return float(n - first) / ObjectArt.fps("tod_dunkel") / sp

# ---------------------------------------------------------------- Zellen

## Weichpapier 'u' aus dem Streifen `weichpapier`: Bild 1 heil, Bild 2
## durchhängend (es trägt gerade: "ua"), Bild 3 reißt, Bild 4 gerissen
## ("ug"). Fest oder Luft sagt PuzzleRules.is_solid.
class SoftCell:
	extends PaperArt.Cell
	## Die Reste des gerissenen Papiers bleiben blass stehen.
	const TORN_ALPHA := 0.5
	## Lauf N9 E: gerissen wird mit dem gemalten Bild gezeichnet (volle Deckkraft).
	var _torn_painted := false
	## 0 heil, 1 belastet, 2 gerissen
	var _look := 0
	## Wie oft es gerissen ist (Tests).
	var tears := 0

	func _built() -> void:
		art = Outlined.new()
		art.strip = "weichpapier"
		art.position = Vector2(PaperArt.CS, PaperArt.CS) * 0.5
		art.parts = [[Rect2(-PaperArt.CS * 0.5, -PaperArt.CS * 0.5, PaperArt.CS, PaperArt.CS), ObjectArt.FULL]]
		art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		art.n7_welt = n7_welt
		# Lauf N10 R: Kante in `ui_tinte` von Welt 4 um das ganze Papier (heil, belastet, gerissen: gleiches
		# Material), damit die Fetzen auf dem Boden nicht verschwimmen
		if n7_welt == 4:
			art.material = N7Stil.kante_tinte_material(4)
		# Lauf N8 E: heil und belastet (Bild 1 und 2) zeigen das gemalte Bild; das Reißen und die Reste
		# (Bild 3 und 4, blass) bleiben wie heute
		art.set_n7("weichpapier")
		if N7Stil.hat_element(n7_welt, "weichpapier_gerissen"):
			# Lauf N9 E: auch das Reißen (Bild 3) und die Reste (Bild 4) sind gemalt: zwei Fetzen an den
			# Nadeln, in voller Deckkraft; sie bleiben bis zum Ende des Raums
			art.n7_wechsel = {2: "weichpapier_gerissen", 3: "weichpapier_gerissen"}
			_torn_painted = true
		else:
			art.n7_bis = 1
		add_child(art)

	## Der Streifen mit dunklem Rand (Lauf T2): Das Bild liegt achtmal um
	## RIM px versetzt in dunkler Tinte unter sich selbst. So folgt der Rand
	## jeder Form, auch der gerissenen, und das blasse Papier hebt sich vom
	## hellen Raumpapier ab.
	class Outlined:
		extends StripSprite
		const RIM := 1.3
		const RIM_INK := Color(0.16, 0.16, 0.22, 0.9)

		func _draw() -> void:
			if n7_tex() != null and frame <= n7_bis:
				super()   # Lauf N8 E: das gemalte Bild bringt seinen Rand mit
				return
			for p: Array in parts:
				for i in 8:
					var r: Rect2 = p[0]
					r.position += Vector2.from_angle(TAU * float(i) / 8.0) * RIM
					ObjectArt.draw(self, strip, frame, r, p[1], RIM_INK)
			super()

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
		art.modulate.a = TORN_ALPHA if now == 2 and not _torn_painted else 1.0

## Löschblatt 'v' aus dem Streifen `loeschblatt`: Bild 1 leer, Bild 2 saugt,
## Bild 3 vollgesogen (ein Echo ist hier gebunden).
class BlotCell:
	extends PaperArt.Cell
	var _bound := false

	func _built() -> void:
		art = _strip("loeschblatt")
		art.set_n7("loeschblatt")
		art.n7_dunkel = 0.3   # Lauf N8 E: ein Bild für alle Zustände; vollgesogen ist es dunkler

	## Lauf N12: Der Ton kommt ein Bild nach der Landung, sonst schluckt ihn der Landeton des Echos
	## (SoundBank spielt je Bild nur die höchste Stufe).
	func _cue_blot() -> void:
		if is_inside_tree():
			RoomView.cue_from(self, "blot")

	func bound() -> bool:
		return _bound

	func refresh(s: PuzzleState, snap: bool = false) -> void:
		var now := s.statues.has(cell) or s.wet.has(cell)
		if _known and snap and now and not _bound:
			# Lauf N12 C5: Das Echo ist gelandet (`sync_board` ruft mit snap): Jetzt saugt das Blatt,
			# nicht schon beim Abwurf. Rückgängig/Neustart führen nie von „trocken“ nach „vollgesogen“.
			_bound = true
			_cue_blot.call_deferred()
			if ObjectArt.reduced():
				art.still(2)
			else:
				art.once(PackedInt32Array([1, 2]))
		elif snap or not _known:
			_bound = now
			art.still(2 if now else 0)
		elif now != _bound:
			_bound = now
			if now:
				_cue_blot.call_deferred()
				art.once(PackedInt32Array([1, 2]))
			else:
				art.still(0)
		_known = true

## Wolken-Stopper 'I' (Lauf T2, Bild `wolken_stopper`): eine Reißzwecke im
## oberen Rand der Zelle; die Wolke bedeckt diese Zelle nie.
class StopperCell:
	extends PaperArt.Cell

	func _built() -> void:
		art = _strip("wolken_stopper")
		art.set_n7("stopper")

## Haken 'J' (Lauf T2, 2.1; Streifen `haken`): Bild 1 leer, Bild 2 belastet
## (ein Echo hängt in der Zelle; es ist HOOK_DROP tiefer gezeichnet, siehe
## PuzzleLevelScene.cargo_drop). Der Haken selbst ist nicht fest.
class HookCell:
	extends PaperArt.Cell
	var _loaded := false

	func _built() -> void:
		art = _strip("haken")
		art.set_n7("haken")

	func loaded() -> bool:
		return _loaded

	func refresh(s: PuzzleState, _snap: bool = false) -> void:
		_loaded = s.statues.has(cell) or s.wet.has(cell)
		art.still(1 if _loaded else 0)

# ---------------------------------------------------------------- Dunkelheit

## Dunkelheit (Lauf T2, Grafik `dunkel*`). Dunkle Zellen tragen die Kachel
## `dunkel`. In jeder Zelle daneben, die keine Wand ist, liegt `dunkel_rand`
## (Schleife), die dunkle Kante zur Dunkelheit gedreht. Auf jeder Zelle, nach
## der sie als Nächstes greift (auch auf der mit einem Echo), liegt
## `dunkel_stufe`: je näher der Schritt, desto dunkler (Lauf T3, stage_for).
## In der Aktion vor dem Schritt (PuzzleRules.dark_steps_left == 1) pulsiert
## dort zusätzlich `dunkel_ansage` (Schleife). Nimmt sie eine Zelle, läuft dort einmal `dunkel_frisst`; frisst sie
## ein Echo, schnappt dasselbe Bild zu und zieht sich wieder zurück. Bei
## „Bewegung reduzieren“ steht alles auf Bild 1 und Neues ist sofort da.
##
## Rand und Ansage liegen unter Echos und Inky (dieser Node), die Kachel und
## das Fressen über allem (Kind `Fill`, z 5).
class DarkLayer:
	extends Node2D
	## Seite, auf der das Dunkel liegt -> Drehung von `dunkel_rand` (im Bild
	## liegt die dunkle Kante links): links 0, oben 90°, rechts 180°, unten 270°.
	const SIDES := [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]
	## Bilder beim Fressen eines Echos: zu, dann wieder auf.
	const SNAP_SEQ := [0, 1, 2, 3, 4, 4, 3, 2, 1, 0]
	const SNAP_SPEED := 1.6
	## Bei diesem Bild von SNAP_SEQ ist das Echo weg.
	const SNAP_GONE := 4

	var room: RoomView
	var fill: Fill
	## Dunkle Zellen laut Zustand.
	var _dark: Dictionary = {}
	## Davon noch hell: Ihr Schritt (`dark`) ist in dieser Aktion noch nicht
	## gespielt.
	var _held: Dictionary = {}
	## Zelle, über der `tod_dunkel` liegt (ihre Kachel ist so lange weg).
	var _covered := Vector2i(-1, -1)
	var _cover_fx: Node
	## Zelle -> Fortschritt in Bildern von `dunkel_frisst` (läuft gerade).
	var _eat: Dictionary = {}
	## Zelle -> [Fortschritt, Callable „Echo weg“, schon gerufen]
	var _snaps: Dictionary = {}
	## [Zelle, Seite 0..3] für `dunkel_rand`.
	var _edges: Array = []
	var _next: Array[Vector2i] = []
	var _warn := false
	## Bild von `dunkel_stufe` auf den Zellen in `_next` (-1: keines).
	var _stage := -1
	var _clock := 0.0
	var _edge_frame := 0
	var _warn_frame := 0
	## Wie oft `dunkel_frisst` gestartet ist (Tests).
	var eats := 0
	var snaps := 0
	## Lauf N12 C (C6): die zusammenhängende Fläche (null: altes Bild je Zelle) und ob ihre Maske neu gebacken muss.
	var field: DarkField
	var _mask_dirty := true
	## Das Wachsen einer Zelle dauert so lange (Lauf N12 C): von der Kante her über die Zelle.
	const EAT_TIME := 0.4

	func setup(p_room: RoomView) -> void:
		room = p_room
		name = "Dark"
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		fill = Fill.new()
		fill.name = "Fill"
		fill.layer = self
		fill.z_index = 5
		fill.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(fill)
		refresh(PuzzleRules.initial_state(room.data), true)

	# ------------------------------------------------------------ Zustand

	func refresh(s: PuzzleState, snap: bool) -> void:
		var instant := snap or ObjectArt.reduced()
		if snap:
			_held.clear()
			_eat.clear()
			_finish_snaps()
		for cell: Vector2i in _dark.keys():
			if not s.dark.has(cell):
				_dark.erase(cell)
				_eat.erase(cell)
		for cell: Vector2i in _held.keys():
			if not s.dark.has(cell):
				_held.erase(cell)
		for cell: Vector2i in s.dark:
			if not _dark.has(cell):
				_dark[cell] = true
				if not instant and not _held.has(cell):
					_start_eat(cell)
		# `tod_dunkel` bleibt nur, solange Inky tot oder der Raum geschafft ist.
		if _covered.x >= 0 and (snap or not (s.dead or s.won)):
			_uncover()
		# Solange ein Schritt noch aussteht, bleibt die Ansage, wie sie war.
		if _held.is_empty():
			_read_warning(s)
		_rebuild_edges()
		set_process(true)
		_redraw()

	func _read_warning(s: PuzzleState) -> void:
		var d := room.data
		var left := PuzzleRules.dark_steps_left(d, s)
		var live := not s.dead and not s.won
		_warn = left == 1 and live
		_stage = stage_for(left) if live else -1
		_next.clear()
		if _stage < 0:
			return
		# die Wachstumsregel aus PuzzleRules._dark_step: jede Zelle neben einer
		# dunklen, die keine Wand ('#', 'h') ist
		var seen: Dictionary = {}
		for c: Vector2i in s.dark:
			for n: Vector2i in [c + Vector2i.RIGHT, c + Vector2i.LEFT, c + Vector2i.DOWN, c + Vector2i.UP]:
				if d.in_bounds(n) and not s.dark.has(n) and not seen.has(n) \
						and d.at(n) != "#" and d.at(n) != "h":
					seen[n] = true
					_next.append(n)

	## Bild von `dunkel_stufe`, wenn das Dunkel in `left` Aktionen wächst
	## (Lauf T3, A3): das letzte Bild = der nächste Zug frisst, das davor =
	## noch zwei Züge, und so weiter. Der Streifen hat vier Bilder; bei
	## `dark: k` kommen also die letzten k davon vor, bei k > 4 steht bis vier
	## Züge vor dem Schritt nichts (-1).
	static func stage_for(left: int) -> int:
		var n := ObjectArt.frames("dunkel_stufe")
		return n - left if left >= 1 and left <= n else -1

	## Rand: jede Zelle neben einer sichtbar dunklen, die nicht selbst dunkel
	## und keine Wand ist, je Seite einmal.
	func _rebuild_edges() -> void:
		var d := room.data
		_edges.clear()
		for c: Vector2i in _dark:
			if not shown(c):
				continue
			for i in SIDES.size():
				# das Dunkel `c` liegt auf der Seite SIDES[i] der Zelle `n`
				var n: Vector2i = c - SIDES[i]
				if d.in_bounds(n) and d.at(n) != "#" and not (_dark.has(n) and shown(n)):
					_edges.append([n, i])

	## Vor einer Aktion (RainArt.prepare): Diese Zellen nimmt die Dunkelheit
	## erst mit ihrem Ereignis `dark`. Was von der vorigen Aktion noch hell
	## gehalten war, ist jetzt dunkel.
	func hold(cells: Array) -> void:
		_held.clear()
		for c: Vector2i in cells:
			_held[c] = true
		_mask_dirty = true

	## Ereignis `dark`: Die Zellen werden dunkel (`dunkel_frisst`). Die Zelle,
	## in der Inky dabei steht, bleibt hell, bis `tod_dunkel` sie schließt.
	func grow(cells: Array, s: PuzzleState) -> void:
		for c: Vector2i in cells:
			_held.erase(c)
			_dark[c] = true
			if s != null and c == s.player and (s.dead or s.won):
				_covered = c
			elif not ObjectArt.reduced():
				_start_eat(c)
		if _held.is_empty() and s != null:
			_read_warning(s)
		_rebuild_edges()
		set_process(true)
		_redraw()

	func _start_eat(cell: Vector2i) -> void:
		_eat[cell] = 0.0
		eats += 1

	## Sie schnappt nach dem Echo auf `cell` und zieht sich zurück; `gone`
	## wird gerufen, wenn sie ganz zu ist.
	func snap_at(cell: Vector2i, gone: Callable) -> void:
		_snaps[cell] = [0.0, gone, false]
		snaps += 1
		set_process(true)
		_redraw()

	func _finish_snaps() -> void:
		for cell: Vector2i in _snaps:
			var sn: Array = _snaps[cell]
			if not bool(sn[2]) and (sn[1] as Callable).is_valid():
				(sn[1] as Callable).call()
		_snaps.clear()

	## `tod_dunkel` liegt über `cell`: Ihre Kachel ist weg, solange `fx` lebt.
	func cover(cell: Vector2i, fx: Node) -> void:
		_covered = cell
		_cover_fx = fx
		_eat.erase(cell)
		_rebuild_edges()
		_redraw()

	func _uncover() -> void:
		_covered = Vector2i(-1, -1)
		if field != null:
			field.set_dissolve(Vector2.ZERO, -1.0)   # Lauf N12 C (C7): Neustart, die Dunkelheit steht wieder
			field.set_fade(1.0)
			field.speed = 1.0
		fill.modulate.a = 1.0
		if _cover_fx != null and is_instance_valid(_cover_fx) and not _cover_fx.is_queued_for_deletion():
			_cover_fx.queue_free()
		_cover_fx = null

	func _redraw() -> void:
		_mask_dirty = true
		queue_redraw()
		fill.queue_redraw()

	# ------------------------------------------------------------ Abfragen (Tests)

	func dark_cells() -> Array:
		var out := _dark.keys()
		out.sort()
		return out

	## Trägt die Zelle gerade ihre Kachel (oder das Bild, das sie schließt)?
	func shown(cell: Vector2i) -> bool:
		return _dark.has(cell) and not _held.has(cell) and cell != _covered

	## 0 = hell, 1 = ganz dunkel, dazwischen läuft `dunkel_frisst`.
	func alpha_of(cell: Vector2i) -> float:
		if not shown(cell):
			return 0.0
		if _eat.has(cell):
			return clampf((float(_eat[cell]) + 0.5) / float(ObjectArt.frames("dunkel_frisst")), 0.05, 0.95)
		return 1.0

	## Lauf N12 C: wie weit die Zelle dunkel ist (0 bis 1): dunkel = 1, beim Wachsen der Anteil über die Zelle
	## (in `EAT_TIME` von der Kante her), beim Schnappen nach einem Echo dasselbe hin und zurück.
	func growth_of(cell: Vector2i) -> float:
		var v := 0.0
		if shown(cell):
			v = 1.0
			if _eat.has(cell):
				v = clampf(float(_eat[cell]) / float(ObjectArt.frames("dunkel_frisst")), 0.0, 1.0)
		if _snaps.has(cell):
			var seq: Array = SNAP_SEQ
			var i := mini(int(float((_snaps[cell] as Array)[0])), seq.size() - 1)
			v = maxf(v, float(seq[i]) / float(SNAP_GONE))
		return v

	func eating(cell: Vector2i) -> bool:
		return _eat.has(cell)

	func covered_cell() -> Vector2i:
		return _covered

	func warns() -> bool:
		return _warn

	## Zellen, nach denen das Dunkel als Nächstes greift und die deshalb eine
	## Stufe tragen (in der letzten Stufe dazu die Ansage).
	func next_cells() -> Array:
		var out: Array = _next.duplicate()
		out.sort()
		return out

	## Bild von `dunkel_stufe` gerade (-1: keine Stufe).
	func stage_frame() -> int:
		return _stage

	## Bild von `dunkel_ansage` gerade (-1: keine Ansage).
	func warn_frame() -> int:
		return _warn_frame if _warn else -1

	func edge_frame() -> int:
		return _edge_frame

	## Seiten (0 links, 1 oben, 2 rechts, 3 unten), auf denen `cell` einen
	## dunklen Rand trägt.
	func edge_sides(cell: Vector2i) -> Array:
		var out: Array = []
		for e: Array in _edges:
			if e[0] == cell:
				out.append(int(e[1]))
		out.sort()
		return out

	func edge_cells() -> Array:
		var seen: Dictionary = {}
		for e: Array in _edges:
			seen[e[0]] = true
		var out := seen.keys()
		out.sort()
		return out

	static func edge_angle(side: int) -> float:
		return float(side) * PI * 0.5

	# ------------------------------------------------------------ Bild

	func _process(delta: float) -> void:
		var busy := false
		var dirty := false
		var last := float(ObjectArt.frames("dunkel_frisst"))
		var per := last / EAT_TIME   # Lauf N12 C: in 0,4 s über die Zelle
		var smooth := field != null
		for cell: Vector2i in _eat.keys():
			var before := int(float(_eat[cell]))
			_eat[cell] = float(_eat[cell]) + delta * per
			if float(_eat[cell]) >= last:
				_eat.erase(cell)
				dirty = true
			else:
				busy = true
				dirty = dirty or int(float(_eat[cell])) != before
		for cell: Vector2i in _snaps.keys():
			var sn: Array = _snaps[cell]
			var before := int(float(sn[0]))
			sn[0] = float(sn[0]) + delta * per * SNAP_SPEED
			if not bool(sn[2]) and float(sn[0]) >= float(SNAP_GONE):
				sn[2] = true
				if (sn[1] as Callable).is_valid():
					(sn[1] as Callable).call()
			if float(sn[0]) >= float(SNAP_SEQ.size()):
				_snaps.erase(cell)
				dirty = true
			else:
				busy = true
				dirty = dirty or int(float(sn[0])) != before
		if smooth and field.bounds.size.x > 0.0 and not ObjectArt.reduced():
			busy = true
			field.tick(delta)   # die Fläche wabert und zieht Schlieren: nur der Shader rechnet
		if smooth and (not _eat.is_empty() or not _snaps.is_empty()):
			dirty = true   # die Fläche wächst stetig: jedes Bild neu backen (nur in diesen 0,4 s)
		if dirty:
			_mask_dirty = true
			fill.queue_redraw()
		var loops := not _edges.is_empty() or _warn
		if loops and not ObjectArt.reduced():
			busy = true
			_clock += delta
			var ef := int(_clock * ObjectArt.fps("dunkel_rand")) % ObjectArt.frames("dunkel_rand")
			var wf := int(_clock * ObjectArt.fps("dunkel_ansage")) % ObjectArt.frames("dunkel_ansage")
			if ef != _edge_frame or wf != _warn_frame:
				_edge_frame = ef
				_warn_frame = wf
				queue_redraw()
		elif _edge_frame != 0 or _warn_frame != 0:
			_edge_frame = 0
			_warn_frame = 0
			queue_redraw()
		if not busy:
			set_process(false)

	func _draw() -> void:
		var g := room.grid
		var cs := PuzzleGrid.CELL_SIZE
		var box := Rect2(-cs * 0.5, -cs * 0.5, cs, cs)
		var n := ObjectArt.frames("dunkel_rand")
		for e: Array in _edges:
			if field != null:
				break   # Lauf N12 C: Die Fläche hat ihren eigenen weichen Rand
			var cell: Vector2i = e[0]
			draw_set_transform(g.cell_center(cell), edge_angle(int(e[1])))
			# je Zelle und Seite um ein Bild versetzt: Die Ränder wabern nicht im Takt
			ObjectArt.draw(self, "dunkel_rand",
				posmod(_edge_frame + cell.x * 3 + cell.y + int(e[1]), n) if not ObjectArt.reduced() else 0, box)
		draw_set_transform(Vector2.ZERO)
		if _stage >= 0:
			for cell: Vector2i in _next:
				ObjectArt.draw(self, "dunkel_stufe", _stage, g.cell_rect(cell))
		if _warn:
			for cell: Vector2i in _next:
				ObjectArt.draw(self, "dunkel_ansage", _warn_frame, g.cell_rect(cell))

	## Die Kacheln und das Fressen, über Echos, Inky und Regen.
	class Fill:
		extends Node2D
		var layer: DarkLayer

		## Lauf N7 E: eine gemalte Kachel, je Zelle um 0, 90, 180 oder 270 Grad gedreht (fest pro
		## Zelle). `p` 0..1: so weit ist sie aufgezogen (beim Fressen), 1 = ganz da.
		func _n7_tile(tex: Texture2D, cell: Vector2i, p: float) -> void:
			var cs := PuzzleGrid.CELL_SIZE
			var side := cs * N7Stil.ELEMENT_BILD / N7Stil.ELEMENT_ZELLE
			var sc := lerpf(0.55, 1.0, clampf(p, 0.0, 1.0))
			draw_set_transform(layer.room.grid.cell_center(cell), N7Stil.dunkel_drehung(cell), Vector2(sc, sc))
			draw_texture_rect(tex, Rect2(-side * 0.5, -side * 0.5, side, side), false,
				Color(1, 1, 1, clampf(p * 2.0, 0.0, 1.0)))
			draw_set_transform(Vector2.ZERO)

		func _draw() -> void:
			var g := layer.room.grid
			var last := ObjectArt.frames("dunkel_frisst") - 1
			var tile := N7Stil.element_tex(layer.room.n7_welt, "dunkel")
			if tile != null:
				# Lauf N12 C (C6): eine zusammenhängende Fläche statt Kacheln je Zelle
				if layer.field == null:
					layer.field = DarkField.new()
					layer.field.setup(layer)
					material = layer.field.material
					layer.set_process(true)
				if layer._mask_dirty:
					layer._mask_dirty = false
					layer.field.bake()
				if layer.field.bounds.size.x > 0.0:
					draw_rect(layer.field.bounds, Color.WHITE)
				return
			for cell: Vector2i in layer._dark:
				if not layer.shown(cell):
					continue
				if tile != null:
					_n7_tile(tile, cell, layer.alpha_of(cell))
				elif layer._eat.has(cell):
					ObjectArt.draw(self, "dunkel_frisst", mini(int(float(layer._eat[cell])), last),
						g.cell_rect(cell))
				else:
					ObjectArt.draw(self, "dunkel", 0, g.cell_rect(cell))
			for cell: Vector2i in layer._snaps:
				var seq: Array = layer.SNAP_SEQ
				var i := mini(int(float((layer._snaps[cell] as Array)[0])), seq.size() - 1)
				if tile != null:
					_n7_tile(tile, cell, float(seq[i]) / float(layer.SNAP_GONE))
					continue
				ObjectArt.draw(self, "dunkel_frisst", int(seq[i]), g.cell_rect(cell))
