class_name RainLayer
extends Node2D

## Welt 4 „Regen“ (Lauf T1, T1.2): Regen, Aufprall und Wolke eines Raums.
## In jeder freien Zelle, die laut PuzzleRules.in_rain im Regen liegt, fällt
## der Streifen `regen` (4 Bilder, je Bild eine Viertelzelle tiefer, oben und
## unten nahtlos). Wo die Spalte auf ein Dach trifft (feste Zelle, Echo,
## Weichpapier), spritzt `regen_aufprall`; Inky ist kein Dach, der Regen fällt
## durch ihn hindurch. In jeder Regenzelle liegt der Schleier `regenschleier`
## (Lauf T2; vorher ein graues Rechteck). Mit Wolke (`K`) regnet es nur unter ihr: Das Bild
## `wolke` ist drei Zellen breit, sitzt in ihrer Reihe mittig auf
## `state.cloud_x`, gleitet beim Ziehen und ruckt kurz an, wenn sie gehalten
## wird (`cloud_held`). Nie unter der Kopfzeile; unter einer Erklärkarte schon
## (sie liegt davor, Lauf N5). Bei „Bewegung reduzieren“ steht der Regen still (Lauf F, 2.7)
## und die Wolke springt, statt zu gleiten. Reine Darstellung, keine Regel.

const RAIN_ALPHA := 1.0
## Der Schleier in jeder Regenzelle (Lauf T2, Streifen `regenschleier`): Die
## feinen Striche allein heben die nassen Spalten auf kleinem Bildschirm kaum
## vom Trockenen ab. Bild 1 = linke Spalte der Wolke (läuft nach links aus),
## Bild 2 = Mitte, Bild 3 = rechte Spalte. Ohne Wolke (Regen überall) nur das
## mittlere Bild.
const VEIL_STRIP := "regenschleier"
const VEIL_ALPHA := 1.0
## Lauf N5 R 1.4: Unter der Wolke beginnt der Regen weich: In der ersten Zeile blendet er in
## FADE_N Streifen von oben nach unten ein.
const FADE_N := 9
## So viel der ersten Zeile (Anteil) dauert das Einblenden.
const FADE_LEN := 0.55
## Lauf N6 T 4.3: In flachen Räumen (der Regen hat unter der Wolke nur diese eine Zeile) wirkt die
## Säule bei 55 % zu blass: Dort blendet sie nur über so viel der Zelle ein.
const FADE_LEN_FLAT := 0.25
const GLIDE := 0.18
## So weit ruckt die gehaltene Wolke an (px) und so lange (hin und zurück).
const NUDGE := 9.0
const NUDGE_TIME := 0.16

var room: RoomView
## Zellen im Regen (frei, nicht fest): Vector2i -> true.
var _cells: Dictionary = {}
## Aufprall: Regenzelle, unter der das Dach liegt -> Versatz nach unten in px
## (Echo, Block, Schiff sind kleiner als ihre Zelle).
var _hits: Dictionary = {}
## Echos, die als oberstes Dach ihrer Spalte selbst im Regen stehen.
var _wet_roofs: Dictionary = {}
## Lauf N5 R 1.3: Echos auf dem Löschblatt (trocken, fest), über denen es regnet: Hinter ihnen
## laufen Schleier und Streifen weiter (Hintergrund, Kind `RainBack` hinter den Echos). Reine
## Optik, die Regel bleibt trocken. Vector2i -> true.
var _back: Dictionary = {}
var _back_node: Node2D
var cloud: StripSprite
var _cloud_col := -99
var _cloud_tween: Tween
## Wie oft die Wolke angeruckt ist (Tests).
var nudges := 0
var _clock := 0.0
var _frame := 0
var _sig := ""
## Flacher Raum: aller Regen liegt in der Zeile direkt unter der Wolke.
var _flat := false

## Lauf N7 R: Der Regen hat die Farbe `N7Stil.REGEN_FARBE`; Lauf N8 (Teil 6): `#b4c6e8`, Deckkraft 40 % höher
## (gekappt bei 1), Strichbreite x 1,5. Form, Streifen und Logik bleiben. Ein Farbtausch im Shader: Die Striche
## (5 von 144 Bildpunkten breit) werden je Seite um 1,25 Bildpunkte verbreitert (5 + 2 x 1,25 = 7,5 = x 1,5),
## das Alpha (samt dem Einblenden unter der Wolke, das in der Eckenfarbe steckt) wird mit 1,4 multipliziert.
const STRIPE_PX := 5.0
## Lauf N9 (Teil 3): Über dem Boden bekommt der Regen die dunklere Farbe `N7Stil.REGEN_BODEN` (`#4a5a86`), sonst
## gleich (Deckkraft, Breite, Form). Über Hintergrund und Wand bleibt es `#b4c6e8`. Ob ein Bildpunkt über dem
## Boden liegt, sagt die geglättete Bodenmaske des Rand-Schritts (`WallPainter.keep_floor_mask`): Der Shader
## tastet sie an der Raumstelle des Strichs ab (VERTEX im Raumraum); sie ist dieselbe Fläche, auf der der Rand
## sitzt. Sie wird neu gerendert, wenn sich der Boden ändert, die Textur bleibt dieselbe. Ohne Maske (kein
## WallPainter) bleibt alles hell.
const TINT_SHADER := "
shader_type canvas_item;
uniform vec3 rain = vec3(0.7059, 0.7765, 0.9098);
uniform vec3 rain_floor = vec3(0.2902, 0.3529, 0.5255);
uniform float alpha_k = 1.4;
uniform float widen = 1.25;     // Bildpunkte der Streifen je Seite
uniform bool use_mask = false;
uniform sampler2D floor_mask : filter_linear, repeat_disable;
uniform vec4 mask_rect = vec4(0.0, 0.0, 1.0, 1.0);   // Raumpunkte: x, y, Breite, Höhe der Maske
varying vec4 vcol;
varying vec2 lp;
void vertex() { vcol = COLOR; lp = VERTEX; }
void fragment() {
	vec2 dx = vec2(TEXTURE_PIXEL_SIZE.x * widen, 0.0);
	float a = max(texture(TEXTURE, UV).a, max(texture(TEXTURE, UV + dx).a, texture(TEXTURE, UV - dx).a));
	float f = 0.0;
	if (use_mask) {
		vec2 mu = (lp - mask_rect.xy) / mask_rect.zw;
		f = texture(floor_mask, mu).a;
	}
	COLOR = vec4(mix(rain, rain_floor, smoothstep(0.3, 0.7, f)), min(a * vcol.a * alpha_k, 1.0));
}
"
static var _tint_shader: Shader

## Material einer Regen-Ebene: Farben, Deckkraft und Strichbreite wie N8, dazu die Bodenmaske des Raums.
static func tint_material(wp: WallPainter = null) -> ShaderMaterial:
	if _tint_shader == null:
		_tint_shader = Shader.new()
		_tint_shader.code = TINT_SHADER
	var m := ShaderMaterial.new()
	m.shader = _tint_shader
	var c := N7Stil.REGEN_FARBE
	m.set_shader_parameter("rain", Vector3(c.r, c.g, c.b))
	var cf := N7Stil.REGEN_BODEN
	m.set_shader_parameter("rain_floor", Vector3(cf.r, cf.g, cf.b))
	m.set_shader_parameter("alpha_k", N7Stil.REGEN_ALPHA_K)
	m.set_shader_parameter("widen", STRIPE_PX * (N7Stil.REGEN_BREITE_K - 1.0) * 0.5)
	if wp != null:
		var tex := wp.keep_floor_mask()
		if tex != null:
			var r := wp.mask_rect()
			m.set_shader_parameter("floor_mask", tex)
			m.set_shader_parameter("mask_rect", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
			m.set_shader_parameter("use_mask", true)
	return m

func setup(p_room: RoomView) -> void:
	room = p_room
	name = "Rain"
	material = tint_material(room.wall_painter)
	z_index = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var d := room.data
	if d.cloud.x >= 0:
		var cs := PuzzleGrid.CELL_SIZE
		cloud = StripSprite.make("wolke", room.grid.cell_center(d.cloud))
		cloud.name = "Cloud"
		cloud.set_parts([[Rect2(-cs * 1.5, -cs * 0.5, cs * 3.0, cs), ObjectArt.FULL]])
		cloud.loop(0)
		cloud.n7_welt = room.n7_welt
		if N7Stil.hat_element(room.n7_welt, "wolke"):
			# Lauf N8 E: Das Bild (448 x 192) deckt drei Zellen plus je 32 px Rand, seine Mitte liegt
			# über der Wolkenzelle.
			var k := cs / N7Stil.ELEMENT_ZELLE
			cloud.n7_parts = [[Rect2(-224.0 * k, -96.0 * k, 448.0 * k, 192.0 * k), ObjectArt.FULL]]
			cloud.set_n7("wolke")
		add_child(cloud)
		_cloud_col = d.cloud.x
	set_process(d.rain > 0)
	_back_node = Node2D.new()
	_back_node.name = "RainBack"
	_back_node.material = material
	_back_node.z_index = -3   # 3 (diese Ebene) - 3 = 0: hinter den Echos, die später im Baum stehen
	_back_node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_back_node.draw.connect(_draw_back)
	add_child(_back_node)
	# Auch ein Raum, der noch nicht betreten ist, zeigt seinen Anfangsstand.
	refresh(PuzzleRules.initial_state(d), true)

# ---------------------------------------------------------------- Zustand

## Nach jeder Aktion, Undo, Neustart (RoomView.refresh_elements). `snap`:
## ohne Bewegung.
func refresh(s: PuzzleState, snap: bool) -> void:
	var d := room.data
	_cells.clear()
	_hits.clear()
	_wet_roofs.clear()
	_back.clear()
	if d.rain > 0:
		for c: Vector2i in s.statues:
			if d.at(c) == "v" and PuzzleRules.in_rain(d, s, c):
				_back[c] = true
		for r in d.rows:
			for c in d.cols:
				var cell := Vector2i(c, r)
				if PuzzleRules.is_solid(d, s, cell) or not PuzzleRules.in_rain(d, s, cell):
					continue
				_cells[cell] = true
				var below := cell + Vector2i.DOWN
				if d.in_bounds(below) and PuzzleRules.is_solid(d, s, below):
					_hits[cell] = _roof_drop(s, below)
					if s.wet.has(below) or s.statues.has(below):
						_wet_roofs[below] = true
	_flat = _only_first_row()
	if cloud != null:
		_place_cloud(s.cloud_x, snap)
	queue_redraw()
	if _back_node != null:
		_back_node.queue_redraw()

## Liegt aller Regen (und aller Regen hinter Echos) in der ersten Zeile unter der Wolke?
func _only_first_row() -> bool:
	if cloud == null:
		return false
	var row: int = room.data.cloud.y + 1
	for c: Vector2i in _cells:
		if c.y != row:
			return false
	for c: Vector2i in _back:
		if c.y != row:
			return false
	return not _cells.is_empty() or not _back.is_empty()

## Wie lang (Anteil der ersten Zeile) das Einblenden dauert.
func fade_len() -> float:
	return FADE_LEN_FLAT if _flat else FADE_LEN

## Um so viel liegt die Oberkante des Dachs in `cell` unter der Zelloberkante.
func _roof_drop(s: PuzzleState, cell: Vector2i) -> float:
	if room.scene == null or room.scene.state != s:
		return 0.0
	return room.scene.support_drop(cell)

func _place_cloud(col: int, snap: bool) -> void:
	if col == _cloud_col and not snap:
		return
	var goal := room.grid.cell_center(Vector2i(col, room.data.cloud.y))
	_cloud_col = col
	if _cloud_tween != null and _cloud_tween.is_valid():
		_cloud_tween.kill()
	if snap or ObjectArt.reduced() or not is_inside_tree():
		cloud.position = goal
		return
	_cloud_tween = create_tween()
	_cloud_tween.tween_property(cloud, "position", goal, GLIDE) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Die Wolke wollte nach `dx` ziehen und wurde gehalten: ein kurzer Ruck.
func cloud_held(dx: int) -> void:
	if cloud == null:
		return
	nudges += 1
	if ObjectArt.reduced() or not is_inside_tree():
		return
	var home := room.grid.cell_center(Vector2i(_cloud_col, room.data.cloud.y))
	if _cloud_tween != null and _cloud_tween.is_valid():
		_cloud_tween.kill()
	_cloud_tween = create_tween()
	_cloud_tween.tween_property(cloud, "position", home + Vector2(NUDGE * float(dx), 0), NUDGE_TIME * 0.4) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_cloud_tween.tween_property(cloud, "position", home, NUDGE_TIME * 0.6) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

# ---------------------------------------------------------------- Abfragen (Tests)

func has_rain(cell: Vector2i) -> bool:
	return _cells.has(cell)

## Zellen mit einem Echo auf dem Löschblatt, hinter denen der Regen weiterläuft.
func back_cells() -> Array:
	var out := _back.keys()
	out.sort()
	return out

func rain_cells() -> Array:
	var out := _cells.keys()
	out.sort()
	return out

func hit_cells() -> Array:
	var out := _hits.keys()
	out.sort()
	return out

## Spalte, in der die Wolke steht (ihr Ziel, wenn sie noch gleitet).
func cloud_col() -> int:
	return _cloud_col

## Spalte, in der das Wolkenbild gerade gezeichnet ist.
func cloud_drawn_col() -> float:
	if cloud == null:
		return -99.0
	return (cloud.position.x - room.grid.origin.x) / PuzzleGrid.CELL_SIZE - 0.5

## Bild von `regenschleier` in dieser Zelle: 0 links, 1 Mitte, 2 rechts unter
## der Wolke; ohne Wolke immer 1.
func veil_frame(cell: Vector2i) -> int:
	if cloud == null:
		return 1
	return clampi(cell.x - _cloud_col, -1, 1) + 1

## Bild des Regens gerade (0 bei „Bewegung reduzieren“).
func rain_frame() -> int:
	return _frame

## Die Regenzellen, die gerade wirklich gezeichnet werden, als Flächen auf
## dem Bildschirm (ohne die unter Kopfzeile und Karte).
func drawn_screen_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var blocked := _blocked()
	for cell: Vector2i in _cells:
		if _shown(cell, blocked):
			out.append(get_global_transform_with_canvas() * room.grid.cell_rect(cell))
	return out

# ---------------------------------------------------------------- Bild

func _current() -> bool:
	return room.scene != null and room.scene.rooms.size() > room.scene.room_index \
		and room.scene.current_room() == room

## Bildschirmflächen, in denen kein Regen sein darf: die Kopfzeile.
func _blocked() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if not is_inside_tree():
		return out
	var view := get_viewport_rect().size
	out.append(Rect2(0.0, 0.0, view.x, LevelHud.card_top(view)))
	# Lauf N5 R 1.2: Unter der Erklärkarte regnet es auch (sie liegt davor). Vorher fehlten die
	# obersten Regenfelder, solange die Karte lag, und standen erst nach dem ersten Zug da.
	return out

func _shown(cell: Vector2i, blocked: Array[Rect2]) -> bool:
	var scr := get_global_transform_with_canvas() * room.grid.cell_rect(cell).grow(-2.0)
	for r: Rect2 in blocked:
		if r.intersects(scr):
			return false
	return true

func _process(delta: float) -> void:
	if _cells.is_empty() and _back.is_empty() and _sig == "":
		return
	var reduced := ObjectArt.reduced()
	var f := 0
	if not reduced and _current():
		_clock += delta
		f = int(_clock * ObjectArt.fps("regen")) % ObjectArt.frames("regen")
	# Neu zeichnen nur, wenn sich das Bild ändert.
	var sig := "%d|%d|%d" % [f, _cells.size(), _back.size()]
	if sig != _sig:
		_sig = sig
		_frame = f
		queue_redraw()
		_back_node.queue_redraw()

## Ein Stück des Streifens `strip`; `fade`: von oben her einblenden (weicher Anfang unter der Wolke).
func _paint(ci: CanvasItem, strip: String, frame: int, rect: Rect2, part: Rect2, col: Color, fade: bool) -> void:
	if not fade:
		ObjectArt.draw(ci, strip, frame, rect, part, col)
		return
	for i in FADE_N:
		var t0 := float(i) / FADE_N
		var t1 := float(i + 1) / FADE_N
		var k := smoothstep(0.0, 1.0, (t0 + t1) * 0.5 / fade_len())
		var c := Color(col.r, col.g, col.b, col.a * k)
		ObjectArt.draw(ci, strip, frame,
			Rect2(rect.position + Vector2(0, rect.size.y * t0), Vector2(rect.size.x, rect.size.y / FADE_N)),
			Rect2(part.position + Vector2(0, part.size.y * t0), Vector2(part.size.x, part.size.y / FADE_N)), c)

## Die erste Regenzeile unter der Wolke.
func _is_first_row(cell: Vector2i) -> bool:
	return cloud != null and cell.y == room.data.cloud.y + 1

func _draw_back() -> void:
	if _back.is_empty():
		return
	var g := room.grid
	var n := ObjectArt.frames("regen")
	var blocked := _blocked()
	for cell: Vector2i in _back:
		if not _shown(cell, blocked):
			continue
		var fade := _is_first_row(cell)
		_paint(_back_node, VEIL_STRIP, veil_frame(cell), g.cell_rect(cell), ObjectArt.FULL, Color(1, 1, 1, VEIL_ALPHA), fade)
		_paint(_back_node, "regen", posmod(_frame + cell.x * 3, n), g.cell_rect(cell), ObjectArt.FULL,
			Color(1, 1, 1, RAIN_ALPHA), fade)

func _draw() -> void:
	if _cells.is_empty():
		return
	var g := room.grid
	var cs := PuzzleGrid.CELL_SIZE
	var blocked := _blocked()
	var n := ObjectArt.frames("regen")
	var hn := ObjectArt.frames("regen_aufprall")
	var mod := Color(1, 1, 1, RAIN_ALPHA)
	var veil := Color(1, 1, 1, VEIL_ALPHA)
	for cell: Vector2i in _cells:
		if not _shown(cell, blocked):
			continue
		var fade := _is_first_row(cell)
		_paint(self, VEIL_STRIP, veil_frame(cell), g.cell_rect(cell), ObjectArt.FULL, veil, fade)
		# je Spalte um ein Bild (eine Viertelzelle) versetzt: kein Kachelmuster
		_paint(self, "regen", posmod(_frame + cell.x * 3, n), g.cell_rect(cell), ObjectArt.FULL, mod, fade)
	for cell: Vector2i in _hits:
		if not _shown(cell, blocked):
			continue
		var r := g.cell_rect(cell)
		var drop := float(_hits[cell])
		if drop > 0.5 and not _back.has(cell + Vector2i.DOWN):   # Löschblatt: der Hintergrund regnet schon
			# das Dach ist kleiner als seine Zelle: Der Regen fällt bis darauf
			# Ein Echo als oberstes Dach steht selbst im Regen: der Schleier
			# liegt über seiner ganzen Zelle, die Striche enden auf dem Kopf.
			var whole: bool = _wet_roofs.has(cell + Vector2i.DOWN)
			var part := 1.0 if whole else drop / cs
			ObjectArt.draw(self, VEIL_STRIP, veil_frame(cell),
				Rect2(r.position + Vector2(0, cs), Vector2(cs, cs * part)),
				Rect2(0, 0, 1, part), veil)
			ObjectArt.draw(self, "regen", posmod(_frame + cell.x * 3, n),
				Rect2(r.position + Vector2(0, cs), Vector2(cs, drop)),
				Rect2(0, 0, 1, drop / cs), mod)
		r.position.y += drop
		ObjectArt.draw(self, "regen_aufprall",
			1 if ObjectArt.reduced() else posmod(_frame + cell.x, hn), r)
