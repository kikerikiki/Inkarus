class_name EmberArt
extends RefCounted

## Welt 2 „Wüste“ als Wut (Lauf T3, Teil B): Glut, rissige Wand und das
## Gefühl der Welt. Reine Darstellung; die Regeln stehen in PuzzleRules
## (`ember_at`, `burning_cells`, `charred_at`, `burnt_at`, `cracked_open`,
## `ember_eats_next`, Ereignisse `ember`, `quench`, `crack`).
##
##   EmberLayer  je Raum mit Glut oder rissiger Wand: Glut (ruhig/lodert),
##               Fressen, Löschen, Ausgebranntes, Verkohltes, Risse; stellt
##               den WallPainter um, wenn eine Wand wegbrennt oder bricht
##   Rubble      Trümmer einer brechenden rissigen Wand
##   BurnWipe    Neustart in Welt 2: das Bild brennt vom Rand her weg
##   Gefühl      `wut`, `shake`, Flecken (Wurf, Fall)

const CS := PuzzleGrid.CELL_SIZE

## So wird eine Zelle gezeichnet (nur Zellen aus `#`, `g` und `%`).
const NONE := 0     # Wand, wie im Raster
const BURN := 1     # brennt (glut_ruhig / glut_lodert)
const BURNT := 2    # ausgebrannt: Luft mit verkohltem Rand (verbrannt)
const CHARRED := 3  # gelöscht: fester, verkohlter Boden
const CRACK := 4    # rissige Wand, heil
const OPEN := 5     # rissige Wand, zerschlagen: Luft

## Die gelöschte Glut: das letzte Bild von `glut_geloescht` ohne den leeren
## oberen Streifen, über die ganze Zelle gezogen (dunkle Wandkachel).
const CHAR_FRAME := 4
const CHAR_PART := Rect2(0.0, 0.25, 1.0, 0.75)
## Rand von `verbrannt` (Anteil des Bilds).
const RIM := 0.24
## Die Glut warnt: Zellen, die sie am Ende der nächsten Aktion nimmt, glühen
## an der Oberkante (Rot heißt tödlich, das passt).
const WARN := Color(0.95, 0.33, 0.10)
const CRACK_INK := Color(0.09, 0.06, 0.04, 0.92)

# ---------------------------------------------------------------- Gefühl

## Gelten die Effekte von Welt 2 im aktuellen Raum? (Thema mit `wut`; ein Raum
## mit `look: 1` zeichnet mit dem Thema von Welt 1 und hat sie nicht.)
static func wut(scene: PuzzleLevelScene) -> bool:
	if scene == null or scene.rooms.is_empty():
		return false
	var room := scene.current_room()
	return room != null and room.theme_res != null and room.theme_res.wut

## Das Bild wackelt kurz (verschiebt die Level-Szene, nicht den Hintergrund
## und nicht die Knöpfe). Nicht bei „Bewegung reduzieren“.
static func shake(scene: PuzzleLevelScene, px: float, dur: float = 0.24) -> void:
	if scene == null or ObjectArt.reduced() or px <= 0.0:
		return
	if scene.has_meta("shake_tw"):
		var old: Tween = scene.get_meta("shake_tw")
		if old != null and old.is_valid():
			old.kill()
	scene.position = Vector2.ZERO
	var tw := scene.create_tween()
	scene.set_meta("shake_tw", tw)
	scene.set_meta("shakes", int(scene.get_meta("shakes", 0)) + 1)
	var steps := [Vector2(1.0, 0.25), Vector2(-0.8, -0.3), Vector2(0.55, 0.3),
		Vector2(-0.3, -0.1), Vector2.ZERO]
	for v: Vector2 in steps:
		tw.tween_property(scene, "position", v * px, dur / float(steps.size()))

## Stärke des Wackelns von Presse und Brocken: in Welt 2 doppelt.
static func jolt(scene: PuzzleLevelScene) -> float:
	return 2.0 if wut(scene) else 1.0

## Die Presse schlägt zu (MechCell): In Welt 2 ruckt das Bild mit, nur im
## Raum, in dem gespielt wird.
static func press_struck(n: Node) -> void:
	var at := n
	while at != null and not at is RoomView:
		at = at.get_parent()
	var room := at as RoomView
	if room == null or not room.theme_res.wut or room.scene == null:
		return
	if room.scene.rooms.is_empty() or room.scene.current_room() != room:
		return
	shake(room.scene, 4.0)

## Spritzfleck an der Wand hinter einem gelandeten Echo (bleibt bis zum
## Neustart des Raums) und ein größerer Spritzer.
static func echo_landed(scene: PuzzleLevelScene, room: RoomView, cell: Vector2i) -> void:
	if room == null or not room.theme_res.wut:
		return
	if ObjectArt.reduced():
		return
	var at := room.grid.cell_center(cell) + Vector2(0, CS * 0.34)
	var s := scene.fx._play("spritzer_landung", room.position + at, 0.62)
	s.material = Skins.ink_material()
	_stain(room, room.wall_stains, at + Vector2(0, -CS * 0.42), 0.3, cell, 0.5)

## Nach einem Fall: Tintenfleck unter Inky.
static func player_landed(scene: PuzzleLevelScene, cell: Vector2i, cells: int) -> void:
	if not wut(scene):
		return
	shake(scene, clampf(2.0 + 1.5 * float(cells), 3.0, 7.0), 0.2)
	if ObjectArt.reduced():
		return
	var room := scene.current_room()
	var at := room.grid.cell_center(cell) + Vector2(0, CS * 0.5 - 3.0)
	_stain(room, room.floor_stains, at, 0.22, cell + Vector2i.DOWN, 0.75, true)

const STAIN_MAX := 14
const STAIN_FRAME := 3

static func _stain(room: RoomView, holder: Node2D, at: Vector2, k: float, cell: Vector2i,
		alpha: float, flat: bool = false) -> void:
	if holder == null:
		return
	if holder.get_child_count() >= STAIN_MAX:
		holder.get_child(0).free()
	var tex := load(UiKit.EFFECT_TEX + "spritzer_tod.png") as Texture2D
	var info := LevelFx.info("spritzer_tod")
	var n := int(info.get("frames", 10))
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = n
	s.frame = mini(STAIN_FRAME, n - 1)   # das letzte Bild ist fast leer, 3 ist das vollste
	s.material = Skins.ink_material()
	s.position = at
	s.modulate.a = alpha
	s.scale = Vector2(k * 1.2, k * 0.42) if flat else Vector2(k, k)
	s.rotation = 0.0 if flat else (WallPainter._h01(cell.x, cell.y, holder.get_child_count()) - 0.5) * 1.2
	s.set_meta("cell", cell)
	holder.add_child(s)

## Wirft ein Wurf sein Echo auf eine Glut (oder auf Boden, der in derselben
## Aktion Feuer fängt), ist es verloren, obwohl `throw_outcome` „rest“ sagt:
## gelöscht wird erst am Ende der Aktion. Die Vorschau fragt deshalb hier.
static func throw_outcome(data: PuzzleLevelData, s: PuzzleState, t: Vector2i) -> Dictionary:
	var out := PuzzleRules.throw_outcome(data, s, t)
	if not data.has_ember or out.get("kind", "") != "rest":
		return out
	var rest: Vector2i = out["cell"]
	var lost := PuzzleRules.ember_at(data, s, rest + Vector2i.DOWN)
	if not lost:
		var probe := s.clone()
		for e: Dictionary in PuzzleRules.apply_throw(data, probe, t):
			if e["t"] == "quench" and e["echo"] == rest:
				lost = true
				break
	if lost:
		out = out.duplicate()
		out["kind"] = "lost"
		out["ember"] = true
	return out

# ---------------------------------------------------------------- Ereignisse

## Vor dem Abspielen einer Aktion (LevelAnimator._prepare): Zellen, deren
## Glut, Brand oder Riss erst mit ihrem Ereignis kommt, bleiben bis dahin, wie
## sie gezeichnet sind. Ein Echo, das gelöscht wird, gehört ab jetzt nicht
## mehr zum Objekt-Abgleich (sonst zerflösse es wie ein zurückgeholtes).
static func prepare(room: RoomView, events: Array) -> void:
	if room.ember_layer == null:
		return
	var src: Dictionary = {}
	var held: Array = []
	var quench: Dictionary = {}
	for e: Dictionary in events:
		match str(e["t"]):
			"push", "obj_fall":
				var from: Vector2i = e["from"]
				var o: Vector2i = src.get(from, from)
				src.erase(from)
				src[e["to"]] = o
			"ember":
				for c: Vector2i in e["burnt"]:
					held.append(c)
				for p: Array in e["fresh"]:
					held.append(p[0])
			"quench":
				held.append(e["at"])
				var at: Vector2i = e["echo"]
				var key := "e:%s" % src.get(at, at)
				var n: Node2D = room._obj_nodes.get(key)
				if n != null:
					room._obj_nodes.erase(key)
					n.set_meta("dissolving", true)
					quench[at] = n
			"crack":
				held.append(e["at"])
	room.set_meta("w2_quench", quench)
	room.ember_layer.hold(held)

## Ereignisse `ember` und `quench` (LevelAnimator.play). `crack` wartet auf
## den Brocken und läuft über `crack`.
static func event(scene: PuzzleLevelScene, e: Dictionary) -> void:
	var room := scene.current_room()
	if room.ember_layer == null:
		return
	match str(e["t"]):
		"ember":
			room.ember_layer.eat(e["burnt"], e["fresh"], scene.state)
			for c: Vector2i in e["burnt"]:
				_wipe_stains(room, c)
		"quench":
			var held: Dictionary = room.get_meta("w2_quench", {})
			var at: Vector2i = e["echo"]
			var n: Variant = held.get(at)
			held.erase(at)
			quench(scene, room, e["at"], at, n)

## Die Glut auf `glut` erlischt unter dem Echo auf `echo_cell`: Das Echo
## zerfließt, es zischt (`glut_geloescht`), danach ist die Zelle verkohlter
## Boden. `node`: das stehende Echo (null: ein Wurf kommt gerade an).
static func quench(scene: PuzzleLevelScene, room: RoomView, glut: Vector2i, echo_cell: Vector2i,
		node: Variant, facing: int = 1) -> void:
	if room.ember_layer == null:
		return
	if node != null and is_instance_valid(node) and not (node as Node).is_queued_for_deletion():
		if node is EchoSprite:
			(node as EchoSprite).dissolve()
		else:
			(node as Node).queue_free()
	elif node == null:
		var echo := EchoSprite.make(facing)
		echo.position = room.cell_center(echo_cell)
		echo.z_index = 19
		scene.effects.add_child(echo)
		echo.spawn(true)
		echo.dissolve()
	room.ember_layer.quench(glut)

static func _wipe_stains(room: RoomView, cell: Vector2i) -> void:
	for holder: Node2D in [room.floor_stains, room.wall_stains]:
		if holder == null:
			continue
		for s: Node in holder.get_children():
			if s.get_meta("cell", Vector2i(-99, -99)) == cell:
				s.queue_free()

## Die rissige Wand `at` bricht: Trümmer fallen, das Bild wackelt.
static func crack(scene: PuzzleLevelScene, room: RoomView, at: Vector2i) -> void:
	if room.ember_layer == null:
		return
	room.ember_layer.crack(at)
	_wipe_stains(room, at)
	if ObjectArt.reduced():
		return
	var r := Rubble.new()
	r.name = "Rubble"
	r.setup(room, at)
	scene.effects.add_child(r)
	scene.fx.dust(room.cell_center(at) + Vector2(0, -CS * 0.2))
	shake(scene, 5.0 * jolt(scene), 0.26)

# ---------------------------------------------------------------- Ebene

class EmberLayer:
	extends Node2D

	var room: RoomView
	## Zelle -> Zustand, wie er gerade gezeichnet ist (ohne NONE).
	var _shown: Dictionary = {}
	## Zellen, deren Ereignis in dieser Aktion noch aussteht.
	var _held: Dictionary = {}
	## Zelle -> StripSprite der brennenden Glut.
	var _fire: Dictionary = {}
	## Zelle -> StripSprite von `glut_frisst`, solange es läuft (die Wand
	## bleibt darunter gezeichnet, bis die Glut die Zelle ganz hat).
	var _eating: Dictionary = {}
	## Lodert die Glut (sie frisst am Ende der nächsten Aktion)?
	var _blaze := false
	var _warn: Array[Vector2i] = []
	var _clock := 0.0
	var _cells: Array[Vector2i] = []
	## Zähler für Tests.
	var eats := 0
	var quenches := 0
	var cracks := 0

	func setup(p_room: RoomView) -> void:
		room = p_room
		name = "Ember"
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var d := room.data
		for r in d.rows:
			for c in d.cols:
				var ch := d.at(Vector2i(c, r))
				if ch == "#" or ch == "g" or ch == "%":
					_cells.append(Vector2i(c, r))
		refresh(PuzzleRules.initial_state(d), true)

	# ------------------------------------------------------------ Abfragen

	## Wie die Zelle gerade gezeichnet ist (NONE, BURN, BURNT, CHARRED, CRACK, OPEN).
	func shown(cell: Vector2i) -> int:
		return int(_shown.get(cell, NONE))

	## Zeigt die Glut „lodert“ (true) oder „ruhig“ (false)?
	func blazing() -> bool:
		return _blaze

	## Strip einer brennenden Zelle ("" = keine Glut gezeichnet).
	func fire_strip(cell: Vector2i) -> String:
		var s: StripSprite = _fire.get(cell)
		return s.strip if s != null else ""

	func warn_cells() -> Array[Vector2i]:
		return _warn

	func eating() -> int:
		return _eating.size()

	static func state_of(d: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> int:
		var ch := d.at(cell)
		if ch == "%":
			return OPEN if PuzzleRules.cracked_open(s, cell) else CRACK
		if PuzzleRules.burnt_at(s, cell):
			return BURNT
		if PuzzleRules.charred_at(s, cell):
			return CHARRED
		if PuzzleRules.ember_at(d, s, cell):
			return BURN
		return NONE

	# ------------------------------------------------------------ Zustand

	func refresh(s: PuzzleState, snap: bool) -> void:
		if s == null:
			return
		if snap:
			_held.clear()
			for c: Vector2i in _eating.keys():
				_end_eat(c)
		for cell in _cells:
			if _held.has(cell):
				continue
			_put(cell, state_of(room.data, s, cell))
		var live := not s.dead and not s.won
		_blaze = live and PuzzleRules.ember_eats_next(s)
		_warn.clear()
		if _blaze:
			for c in PuzzleRules.burning_cells(room.data, s):
				for n: Vector2i in [c + Vector2i.LEFT, c + Vector2i.RIGHT]:
					if PuzzleRules._burnable(room.data, s, n) and not _warn.has(n):
						_warn.append(n)
		for c: Vector2i in _fire:
			_dress(c)
		_update_walls()
		set_process(_blaze and not _warn.is_empty())
		queue_redraw()

	## Vor einer Aktion (EmberArt.prepare).
	func hold(cells: Array) -> void:
		_held.clear()
		for c: Vector2i in cells:
			_held[c] = true

	func _put(cell: Vector2i, st: int) -> void:
		if st == NONE:
			_shown.erase(cell)
		else:
			_shown[cell] = st
		if st == BURN:
			if not _fire.has(cell) and not _eating.has(cell):
				_add_fire(cell)
		elif _fire.has(cell):
			(_fire[cell] as Node).queue_free()
			_fire.erase(cell)

	func _add_fire(cell: Vector2i) -> StripSprite:
		var s := StripSprite.make("glut_ruhig", room.grid.cell_center(cell))
		s.name = "Glut_%d_%d" % [cell.x, cell.y]
		s.set_meta("cell", cell)
		add_child(s)
		_fire[cell] = s
		_dress(cell)
		return s

	## ruhig oder lodert, je nach Takt.
	func _dress(cell: Vector2i) -> void:
		var s: StripSprite = _fire[cell]
		var strip := "glut_lodert" if _blaze else "glut_ruhig"
		s.swap(strip)
		s.loop(ObjectArt.start_of(strip, cell))

	## Ereignis `ember`: Die alten Gluten werden Luft, die neuen fressen sich
	## von ihrer Herkunft her in die Zelle (`glut_frisst`, nach links
	## gespiegelt).
	func eat(burnt: Array, fresh: Array, s: PuzzleState) -> void:
		eats += 1
		for c: Vector2i in burnt:
			_held.erase(c)
			var old: StripSprite = _fire.get(c)
			_fire.erase(c)
			_shown[c] = BURNT
			if old != null:
				if ObjectArt.reduced():
					old.queue_free()
				else:
					var tw := old.create_tween()
					tw.tween_property(old, "modulate:a", 0.0, 0.22)
					tw.tween_callback(old.queue_free)
		for p: Array in fresh:
			var c: Vector2i = p[0]
			var from: Vector2i = p[1]
			_held.erase(c)
			_shown[c] = BURN
			if ObjectArt.reduced():
				if not _fire.has(c):
					_add_fire(c)
				continue
			var f := StripSprite.make("glut_frisst", room.grid.cell_center(c))
			f.name = "Frisst_%d_%d" % [c.x, c.y]
			f.scale.x = -1.0 if from.x > c.x else 1.0   # das Bild frisst von links her
			add_child(f)
			_eating[c] = f
			f.once(PackedInt32Array(range(ObjectArt.frames("glut_frisst"))), _end_eat.bind(c))
		if s != null and _held.is_empty():
			refresh(s, false)
		else:
			_update_walls()
			queue_redraw()

	func _end_eat(c: Vector2i) -> void:
		var f: StripSprite = _eating.get(c)
		_eating.erase(c)
		if f != null and is_instance_valid(f):
			f.queue_free()
		if int(_shown.get(c, NONE)) == BURN and not _fire.has(c):
			_add_fire(c)
		_update_walls()
		queue_redraw()

	## Ereignis `quench`: Es zischt, danach verkohlter Boden.
	func quench(cell: Vector2i) -> void:
		quenches += 1
		_held.erase(cell)
		if _eating.has(cell):
			_end_eat(cell)
		_shown[cell] = CHARRED
		if _fire.has(cell):
			(_fire[cell] as Node).queue_free()
			_fire.erase(cell)
		if not ObjectArt.reduced():
			var f := StripSprite.make("glut_geloescht", room.grid.cell_center(cell))
			f.name = "Geloescht_%d_%d" % [cell.x, cell.y]
			f.z_index = 1
			add_child(f)
			f.once(PackedInt32Array(range(ObjectArt.frames("glut_geloescht"))), func() -> void:
				var tw := f.create_tween()
				tw.tween_property(f, "modulate:a", 0.0, 0.2)
				tw.tween_callback(f.queue_free))
		_update_walls()
		queue_redraw()

	## Ereignis `crack`: Die rissige Wand ist Luft.
	func crack(cell: Vector2i) -> void:
		cracks += 1
		_held.erase(cell)
		_shown[cell] = OPEN
		_update_walls()
		queue_redraw()

	## Der WallPainter zeichnet, was wir zeigen: Brennendes, Ausgebranntes und
	## Zerschlagenes ist keine Wand, Verkohltes und rissige Wand sind eine.
	## Während `glut_frisst` läuft, bleibt die Wand darunter.
	func _update_walls() -> void:
		var o: Dictionary = {}
		for c: Vector2i in _shown:
			match int(_shown[c]):
				BURN:
					o[c] = _eating.has(c)
				BURNT, OPEN:
					o[c] = false
				CHARRED, CRACK:
					o[c] = true
		room.wall_painter.set_override(o)

	# ------------------------------------------------------------ Zeichnung

	func _process(delta: float) -> void:
		_clock += delta
		queue_redraw()

	func _draw() -> void:
		var g := room.grid
		for c: Vector2i in _shown:
			var st := int(_shown[c])
			var rect := g.cell_rect(c)
			match st:
				CHARRED:
					ObjectArt.draw(self, "glut_geloescht", CHAR_FRAME, rect, CHAR_PART)
				BURNT:
					_draw_rim(c, rect)
				CRACK:
					_draw_crack(c, rect)
		if _blaze and not _warn.is_empty():
			var pulse := 1.0 if ObjectArt.reduced() else 0.72 + 0.28 * sin(_clock * TAU * 1.6)
			for c in _warn:
				var r := g.cell_rect(c)
				var top := Rect2(r.position.x + 3.0, r.position.y - 1.0, r.size.x - 6.0, 8.0)
				draw_rect(Rect2(top.position + Vector2(0, -6.0), Vector2(top.size.x, 14.0)),
					Color(WARN, 0.16 * pulse))
				draw_rect(top, Color(WARN, 0.85 * pulse))

	## `verbrannt` als Neuner-Teilung: Rand nur zu Seiten, an denen Festes
	## steht (dort hat die Glut ihre Kante gefressen).
	func _draw_rim(c: Vector2i, rect: Rect2) -> void:
		var sides := []
		for dir: Vector2i in [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]:
			sides.append(_solid_drawn(c + dir))
		var a := RIM
		var b := 1.0 - RIM
		var w := rect.size.x
		var h := rect.size.y
		# Seiten
		if sides[0]:
			_part(rect, Rect2(0, a, a, b - a), w, h)
		if sides[1]:
			_part(rect, Rect2(a, 0, b - a, a), w, h)
		if sides[2]:
			_part(rect, Rect2(b, a, a, b - a), w, h)
		if sides[3]:
			_part(rect, Rect2(a, b, b - a, a), w, h)
		# Ecken, wo eine der beiden Seiten Rand hat
		if sides[0] or sides[1]:
			_part(rect, Rect2(0, 0, a, a), w, h)
		if sides[2] or sides[1]:
			_part(rect, Rect2(b, 0, a, a), w, h)
		if sides[0] or sides[3]:
			_part(rect, Rect2(0, b, a, a), w, h)
		if sides[2] or sides[3]:
			_part(rect, Rect2(b, b, a, a), w, h)

	func _part(rect: Rect2, p: Rect2, w: float, h: float) -> void:
		var dst := Rect2(rect.position + Vector2(p.position.x * w, p.position.y * h),
			Vector2(p.size.x * w, p.size.y * h))
		ObjectArt.draw(self, "verbrannt", 0, dst, p)

	func _solid_drawn(c: Vector2i) -> bool:
		if not room.data.in_bounds(c):
			return false
		if room.wall_painter.is_wall_drawn(c):
			return true
		return int(_shown.get(c, NONE)) == BURN

	## Platzhalter der rissigen Wand: die Wandkachel (WallPainter) mit einem
	## dunklen, gezackten Riss von oben nach unten und einem Seitenast.
	func _draw_crack(c: Vector2i, rect: Rect2) -> void:
		var pts := PackedVector2Array()
		var n := 6
		var x0 := rect.position.x + rect.size.x * (0.38 + 0.24 * WallPainter._h01(c.x, c.y, 31))
		for i in n + 1:
			var t := float(i) / float(n)
			var jag := (WallPainter._h01(c.x + i, c.y, 37) - 0.5) * rect.size.x * 0.34
			pts.append(Vector2(x0 + jag, rect.position.y + 3.0 + t * (rect.size.y - 6.0)))
		draw_polyline(pts, CRACK_INK, 4.2, true)
		var k := 2 + int(WallPainter._h01(c.x, c.y, 41) * 2.0)
		var side := 1.0 if WallPainter._h01(c.x, c.y, 43) < 0.5 else -1.0
		var tip := pts[k] + Vector2(side * rect.size.x * 0.3, rect.size.y * 0.12)
		draw_polyline(PackedVector2Array([pts[k], pts[k].lerp(tip, 0.5) + Vector2(0, -4.0), tip]),
			CRACK_INK, 2.6, true)
		draw_polyline(pts, Color(1, 0.93, 0.8, 0.25), 1.2, true)

# ---------------------------------------------------------------- Trümmer

## Die rissige Wand bricht: vier Stücke der Wandkachel fallen, drehen sich
## und verblassen; dazu Krümel. Lebt in `scene.effects` (Abbruch räumt auf).
class Rubble:
	extends Node2D
	var _tex: Texture2D
	var _mod := Color.WHITE
	var _rect := Rect2()
	var _t := 0.0
	const DUR := 0.42
	const FALL := 1.1   # Zellen

	func setup(room: RoomView, cell: Vector2i) -> void:
		_tex = room.theme_res.wall_fill_texture
		_mod = room.theme_res.wall_fill_modulate
		_rect = room.grid.cell_rect(cell)
		position = room.position
		z_index = 18
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

	func _process(delta: float) -> void:
		_t += delta
		if _t >= DUR:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var u := clampf(_t / DUR, 0.0, 1.0)
		var half := _rect.size * 0.5
		var ink := Color(0.24, 0.16, 0.09)
		for i in 4:
			var q := Vector2(float(i % 2), float(i / 2))
			var src := Rect2(_rect.position + q * half, half)
			var spread := Vector2((q.x - 0.5) * 2.0, 0.0) * CS * 0.25 * u
			var drop := Vector2(0, CS * FALL * u * u)
			var ang := (q.x - 0.5) * 1.4 * u
			var center := src.get_center() + spread + drop
			draw_set_transform(center, ang, Vector2.ONE * (1.0 - 0.3 * u))
			var local := Rect2(-half * 0.5, half)
			var a := 1.0 - u * u
			if _tex != null:
				draw_texture_rect_region(_tex, local, src, Color(_mod, a))
			else:
				draw_rect(local, Color(0.7, 0.55, 0.35, a))
			draw_rect(local, Color(ink, a), false, 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for k in 8:
			var x := _rect.position.x + _rect.size.x * WallPainter._h01(k, 3, 51)
			var y := _rect.position.y + _rect.size.y * (0.3 + 0.5 * WallPainter._h01(k, 5, 53)) \
				+ CS * 1.4 * u * u * (0.7 + 0.6 * WallPainter._h01(k, 7, 57))
			draw_circle(Vector2(x, y), 2.0 + 2.0 * WallPainter._h01(k, 9, 59), Color(ink, 1.0 - u))

# ---------------------------------------------------------------- Neustart

## Neustart in Welt 2: Das alte Bild brennt vom Rand her weg, darunter steht
## schon der frische Raum (die Regeln warten nicht). Das alte Bild ist eine
## Aufnahme des letzten Frames; ohne Bild (headless) ein Blatt in
## Papierfarbe. Bei „Bewegung reduzieren“ blendet es nur kurz aus.
class BurnWipe:
	extends CanvasLayer
	const TIME := 0.5
	const FADE := 0.15
	const SHADER := "
shader_type canvas_item;
uniform float amount = 0.0;
uniform vec2 aspect = vec2(1.0, 2.0);
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	vec2 e = min(UV, 1.0 - UV) * aspect;
	float d = min(e.x, e.y) / (0.5 * min(aspect.x, aspect.y));
	vec2 q = UV * aspect;
	vec2 w = vec2(noise(q * 3.0), noise(q * 3.0 + 17.3)) - 0.5;
	q += w * 0.12;
	float n = noise(q * 6.0) * 0.55 + noise(q * 13.0) * 0.3 + noise(q * 29.0) * 0.15;
	float f = d + (n - 0.5) * 0.4;
	float edge = amount * 1.35 - 0.15;
	if (f < edge) {
		discard;
	}
	float band = smoothstep(edge + 0.12, edge, f);
	vec3 col = mix(c.rgb, vec3(0.09, 0.055, 0.035), clamp(band * 1.3, 0.0, 1.0));
	float glow = smoothstep(edge + 0.03, edge, f);
	col = mix(col, vec3(1.0, 0.52, 0.14), glow * 0.95);
	COLOR = vec4(col, c.a);
}
"
	static var _shader: Shader
	var rect: TextureRect
	var amount := 0.0
	var _mat: ShaderMaterial

	func start(img: Image, view: Vector2) -> void:
		layer = 1   # über dem Feld, unter der Kopfzeile (2)
		name = "BurnWipe"
		rect = TextureRect.new()
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		if img != null and not img.is_empty():
			rect.texture = ImageTexture.create_from_image(img)
		else:
			var blank := Image.create(4, 4, false, Image.FORMAT_RGBA8)
			blank.fill(UiKit.COLOR_PAPER)
			rect.texture = ImageTexture.create_from_image(blank)
		add_child(rect)
		var tw := create_tween()
		if ObjectArt.reduced():
			tw.tween_property(rect, "modulate:a", 0.0, FADE)
		else:
			if _shader == null:
				_shader = Shader.new()
				_shader.code = SHADER
			_mat = ShaderMaterial.new()
			_mat.shader = _shader
			_mat.set_shader_parameter("aspect", Vector2(1.0, view.y / maxf(view.x, 1.0)))
			rect.material = _mat
			tw.tween_method(_set_amount, 0.0, 1.0, TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(queue_free)

	func _set_amount(v: float) -> void:
		amount = v
		_mat.set_shader_parameter("amount", v)
