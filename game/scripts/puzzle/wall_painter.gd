class_name WallPainter
extends Node2D

## Lauf N7 (Strang R): Die Ebenen eines Raums im gemalten Stil. Der WallPainter hält seinen Namen und
## seine Schnittstelle (`set_override`, `is_wall_drawn`, `fill_tint`, `override`), zeichnet aber keine
## Schraffur mehr, sondern von hinten nach vorne:
##   1. Welt 2: die Schriftrolle (`rolle.webp`, Neun-Feld) mit Brandlöchern, darauf die Wand-Tönung
##   2. alle anderen Welten: die Wand-Tönung (weicher Rand) im Raster plus Rand
##   3. der Boden: alle Zellen, die keine Wand sind, als eine helle Fläche mit `boden/welt<n>.webp`
##      in Bildschirmkoordinaten (nicht pro Zelle gekachelt), die Kante nach außen leicht unregelmäßig
##   4. der Rand: Pinselstrich `striche/rand.png` in `dunkel` entlang der ganzen Kontur des Bodens
##   5. die Standfläche: `striche/standflaeche.png` in `dunkel` unter jeder offenen Zelle mit fester
##      Wand darunter
## Alles wird nur beim Aufbau gezeichnet (und neu, wenn sich Wände ändern). Keine Arbeit pro Frame.
## Welt = die Optik des Raums (`WorldTheme`, auch bei `look`/`skin`), siehe N7Stil.welt_of.
##
## Deterministisch: jede Unregelmäßigkeit hängt nur an Zellkoordinaten und dem Schlüssel des Raums.
##
## Lauf T3 (Welt 2): Brennt eine Wand weg oder bricht eine rissige Wand, zeichnet der WallPainter
## Boden, Rand und Standfläche neu (`set_override`).

var data: PuzzleLevelData
var grid: PuzzleGrid
var theme_res: WorldTheme
## Größe des Bildschirms in Raumpunkten: Boden und Rolle richten sich nach ihm (cover, mittig).
var view := Vector2(720, 1280)
## Welt (1 bis 5), deren Bilder der Raum zeigt.
var welt := 1
## Schlüssel des Raums (Level-ID + Raumnummer): legt die Lage der Brandlöcher fest.
var room_key := ""
var level_id := ""

## Lauf T3, B1: Zellen, die anders gezeichnet werden, als das Raster sagt
## (Zelle -> true Wand, false keine Wand). Glut frisst Wand zu Luft, eine
## rissige Wand bricht, eine gelöschte Glut ist verkohlter Boden. Gesetzt von
## EmberArt.EmberLayer über `set_override`; ohne Glut und Riss bleibt es leer.
var override: Dictionary = {}

## Welt 5 (Lauf T5, 4.2): Ton der Wand-Tönung nach Levelnummer (PinselArt.fill_tint);
## Alpha 0 = ohne. Je heller die Stufe, desto heller die Tönung.
var fill_tint := Color(0, 0, 0, 0)

## Brandlöcher (Welt 2): Array von {c: Vector2 (Mitte), size: float (Durchmesser)}.
var holes: Array = []

const STEP := 9.0                ## Teilung einer Zellkante für die unregelmäßige Kante (72 / 8)
const RIM_WIDTH := 0.10          ## Breite des Rands in Zellen
const STAND_HEIGHT := 0.18       ## Höhe der Standfläche in Zellen
const STAND_OVER := 4.0          ## so weit ragt sie links und rechts über die Zelle
const ROLLE_FIXED := 190.0       ## Holzstab oben und unten, in Bildpunkten der Rolle
const ROLLE_OVER := 1.25         ## so weit reicht die Rolle über das Raster hinaus (Zellen)
const HOLE_MIN := 0.8
const HOLE_MAX := 1.4

var _boden: Texture2D
## Texturen werden beim Aufbau geladen, nie erst in `_draw` (dort geladen, zeigt die Engine sie weiß).
var _tex_stand: Texture2D
var _tex_rolle: Texture2D
var _tex_rim: Texture2D
var _tex_hole: Texture2D
var _rolle_node: RolleNode
var _rolle_tint: RolleNode
var _tint_node: TintNode
var _hole_rims: HoleRims
var _floor_node: FloorNode
var _rim_node: Node2D
var _stand_node: StandNode
var _seed := 0

func setup(p_data: PuzzleLevelData, p_grid: PuzzleGrid, p_theme: WorldTheme,
		p_view: Vector2 = Vector2(720, 1280), p_key: String = "", p_level_id: String = "") -> void:
	data = p_data
	grid = p_grid
	theme_res = p_theme
	view = p_view
	room_key = p_key
	level_id = p_level_id
	welt = N7Stil.welt_of(theme_res)
	_seed = absi(room_key.hash()) % 65521
	_boden = N7Stil.tex(N7Stil.boden_pfad(welt))
	_tex_stand = N7Stil.tex(N7Stil.strich_pfad("standflaeche"))
	_tex_rim = N7Stil.tex(N7Stil.strich_pfad("rand"))
	if welt == 2:
		_tex_rolle = N7Stil.tex(N7Stil.ROLLE)
		_tex_hole = N7Stil.tex(N7Stil.BRANDLOCH_RAND)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for ch in get_children():
		ch.queue_free()
	if welt == 2:
		holes = compute_holes(hole_count())
		_rolle_node = RolleNode.new()
		_rolle_node.name = "Rolle"
		_rolle_node.p = self
		add_child(_rolle_node)
		_rolle_tint = RolleNode.new()
		_rolle_tint.name = "RolleToenung"
		_rolle_tint.p = self
		_rolle_tint.tint = true
		add_child(_rolle_tint)
		_hole_rims = HoleRims.new()
		_hole_rims.name = "Brandlochraender"
		_hole_rims.p = self
		add_child(_hole_rims)
	else:
		_tint_node = TintNode.new()
		_tint_node.name = "WandToenung"
		_tint_node.p = self
		add_child(_tint_node)
	_floor_node = FloorNode.new()
	_floor_node.name = "Boden"
	_floor_node.p = self
	add_child(_floor_node)
	_rim_node = Node2D.new()
	_rim_node.name = "Rand"
	add_child(_rim_node)
	_stand_node = StandNode.new()
	_stand_node.name = "Standflaeche"
	_stand_node.p = self
	add_child(_stand_node)
	_rebuild_rim()

func _is_wall(cell: Vector2i) -> bool:
	if not data.in_bounds(cell):
		return false
	if override.has(cell):
		return bool(override[cell])
	return data.at(cell) == "#"

## Neue Abweichungen vom Raster; gezeichnet wird nur, wenn sich etwas ändert.
func set_override(o: Dictionary) -> void:
	if o == override:
		return
	override = o.duplicate()
	if _floor_node != null:
		_floor_node.queue_redraw()
		_stand_node.queue_redraw()
		_rebuild_rim()

## Wird die Zelle gerade als Wand gezeichnet? (Darstellung und Tests)
func is_wall_drawn(cell: Vector2i) -> bool:
	return _is_wall(cell)

## Gehört die Zelle zur Bodenfläche? Alles im Raster, was keine Wand ist (Tür und Faltboden
## eingeschlossen). Außerhalb des Rasters nie.
func is_floor(cell: Vector2i) -> bool:
	return data.in_bounds(cell) and not _is_wall(cell)

func floor_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r in data.rows:
		for c in data.cols:
			if is_floor(Vector2i(c, r)):
				out.append(Vector2i(c, r))
	return out

## Zellen, unter denen die Standfläche liegt: offene Zelle mit fester Wand darunter.
func stand_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell in floor_cells():
		if _is_wall(cell + Vector2i.DOWN):
			out.append(cell)
	return out

func grid_rect() -> Rect2:
	return Rect2(grid.cell_top_left(Vector2i.ZERO), Vector2(data.cols, data.rows) * PuzzleGrid.CELL_SIZE)

# ---------------------------------------------------------------- Hashes

## Deterministischer Hash -> [0,1). Nur ganzzahlige Eingaben, kein Zufall.
static func _h01(a: int, b: int, c: int) -> float:
	var x := a * 374761393 + b * 668265263 + c * 1442695041
	x = (x ^ (x >> 13)) * 1274126177
	x = x ^ (x >> 16)
	return float(posmod(x, 10000)) / 10000.0

## Hash -> [-1,1].
static func _hs(a: int, b: int, c: int) -> float:
	return _h01(a, b, c) * 2.0 - 1.0

# ---------------------------------------------------------------- Boden: Kanten

const SIDES := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

## Ecke (Gitterpunkt) -> Bildpunkt.
func _corner(c: Vector2i) -> Vector2:
	return grid.cell_top_left(Vector2i.ZERO) + Vector2(c) * PuzzleGrid.CELL_SIZE

## Alle Außenkanten der Bodenfläche als Array von {a: Vector2i, b: Vector2i, n: Vector2i, cell, side}.
## Umlaufsinn: Boden immer auf derselben Seite (im Uhrzeigersinn).
func _edges() -> Array:
	var out: Array = []
	for cell in floor_cells():
		for s in 4:
			var dir: Vector2i = SIDES[s]
			if is_floor(cell + dir):
				continue
			var a: Vector2i
			var b: Vector2i
			match s:
				0: a = cell; b = cell + Vector2i(1, 0)
				1: a = cell + Vector2i(1, 0); b = cell + Vector2i(1, 1)
				2: a = cell + Vector2i(1, 1); b = cell + Vector2i(0, 1)
				_: a = cell + Vector2i(0, 1); b = cell
			out.append({"a": a, "b": b, "n": dir, "cell": cell, "side": s})
	return out

## Läuft die Kante an dieser Ecke in einer geraden Linie weiter (gleiche Außenkante der
## Nachbarzelle)? Dann teilen sich beide Kanten den Versatz der Ecke, sonst bleibt die Ecke fest.
func _continues(e: Dictionary, at_end: bool) -> bool:
	var s: int = e["side"]
	var dir: Vector2i = SIDES[s]
	var along := Vector2i(-dir.y, dir.x)      # in Umlaufrichtung (Uhrzeigersinn)
	var step := along if at_end else -along
	var nb: Vector2i = (e["cell"] as Vector2i) + step
	return is_floor(nb) and not is_floor(nb + dir)

## Versatz (nach außen) des Punkts i (0..8) der Kante e in Bildpunkten.
func _offset(e: Dictionary, i: int) -> float:
	var amp := N7Stil.px(3.0)
	var span := N7Stil.px(2.0)
	var a: Vector2i = e["a"]
	var b: Vector2i = e["b"]
	var n: Vector2i = e["n"]
	if i == 0 or i == 8:
		if not _continues(e, i == 8):
			return 0.0
		var corner := b if i == 8 else a
		return amp + span * _h01(corner.x * 7 + n.x * 3 + _seed, corner.y * 5 + n.y * 3, 61)
	var lo := Vector2i(mini(a.x, b.x), mini(a.y, b.y))
	var k := i if (b.x > a.x or b.y > a.y) else 8 - i      # unabhängig von der Laufrichtung
	return amp + span * _h01(lo.x * 11 + n.x * 2 + _seed, lo.y * 13 + n.y * 2, 100 + k)

## Die Punkte der Kante (9 Stück) mit Versatz nach außen.
func _edge_points(e: Dictionary) -> PackedVector2Array:
	var pa := _corner(e["a"])
	var pb := _corner(e["b"])
	var nv := Vector2(e["n"] as Vector2i)
	var pts := PackedVector2Array()
	for i in 9:
		var p := pa.lerp(pb, float(i) / 8.0)
		pts.append(p + nv * _offset(e, i))
	return pts

## Linienzüge der Kontur (Umlaufsinn): Array von PackedVector2Array, geschlossene enden auf ihrem Anfang.
func contour() -> Array:
	var edges := _edges()
	var by_start: Dictionary = {}
	for i in edges.size():
		var key: Vector2i = edges[i]["a"]
		if not by_start.has(key):
			by_start[key] = []
		(by_start[key] as Array).append(i)
	var used: Dictionary = {}
	var out: Array = []
	for i in edges.size():
		if used.has(i):
			continue
		var pts := PackedVector2Array()
		var cur := i
		while cur >= 0 and not used.has(cur):
			used[cur] = true
			var ep := _edge_points(edges[cur])
			if pts.is_empty():
				pts.append_array(ep)
			else:
				pts.append_array(ep.slice(1))
			var nxt := -1
			var lst: Array = by_start.get(edges[cur]["b"], [])
			for j: int in lst:
				if not used.has(j):
					nxt = j
					break
			cur = nxt
		out.append(pts)
	return out

func _rebuild_rim() -> void:
	for ch in _rim_node.get_children():
		_rim_node.remove_child(ch)
		ch.free()
	var rim_tex := _tex_rim
	var col := N7Stil.dunkel(welt)
	for pts in contour():
		var l := Line2D.new()
		l.points = pts
		l.width = PuzzleGrid.CELL_SIZE * RIM_WIDTH
		l.default_color = col
		l.texture = rim_tex
		l.texture_mode = Line2D.LINE_TEXTURE_TILE
		l.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		l.joint_mode = Line2D.LINE_JOINT_ROUND
		l.begin_cap_mode = Line2D.LINE_CAP_ROUND
		l.end_cap_mode = Line2D.LINE_CAP_ROUND
		l.antialiased = false
		_rim_node.add_child(l)

# ---------------------------------------------------------------- Boden: Zeichnung

## Bildschirmkoordinate -> Texturkoordinate (0..1) des Bodenbilds (cover, mittig auf dem Schirm).
func _uv(p: Vector2, ts: Vector2) -> Vector2:
	var k := maxf(view.x / ts.x, view.y / ts.y)
	var off := (view - ts * k) * 0.5
	return (p - off) / (ts * k)

func _draw_floor(ci: CanvasItem) -> void:
	if _boden == null:
		return
	var ts := _boden.get_size()
	var white4 := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	# Zeilenweise Läufe: ein Viereck je Lauf.
	for r in data.rows:
		var c := 0
		while c < data.cols:
			if not is_floor(Vector2i(c, r)):
				c += 1
				continue
			var c0 := c
			while c < data.cols and is_floor(Vector2i(c, r)):
				c += 1
			var tl := grid.cell_top_left(Vector2i(c0, r))
			var br := grid.cell_top_left(Vector2i(c, r + 1))
			var pts := PackedVector2Array([tl, Vector2(br.x, tl.y), br, Vector2(tl.x, br.y)])
			var uvs := PackedVector2Array()
			for p in pts:
				uvs.append(_uv(p, ts))
			ci.draw_polygon(pts, white4, uvs, _boden)
	# Die unregelmäßige Kante: nur nach außen (in die Wand), nie über Boden.
	for e in _edges():
		var pts := _edge_points(e)
		var poly := PackedVector2Array()
		var pa := _corner(e["a"])
		var pb := _corner(e["b"])
		if not pts[0].is_equal_approx(pa):
			poly.append(pa)
		for p in pts:
			poly.append(p)
		if not pts[8].is_equal_approx(pb):
			poly.append(pb)
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		for p in poly:
			uvs.append(_uv(p, ts))
			cols.append(Color.WHITE)
		ci.draw_polygon(poly, cols, uvs, _boden)

func _draw_stand(ci: CanvasItem) -> void:
	var tex := _tex_stand
	if tex == null:
		return
	var cs := PuzzleGrid.CELL_SIZE
	var h := cs * STAND_HEIGHT
	var col := N7Stil.dunkel(welt)
	var stands := {}
	for cell in stand_cells():
		stands[cell] = true
	for r in data.rows:
		var c := 0
		while c < data.cols:
			if not stands.has(Vector2i(c, r)):
				c += 1
				continue
			var c0 := c
			while c < data.cols and stands.has(Vector2i(c, r)):
				c += 1
			# Läufe in Stücke zu höchstens zwei Zellen: Der Strich bleibt Strich, wird nicht gezerrt.
			var a := c0
			while a < c:
				var b := mini(a + 2, c)
				var x0 := grid.cell_top_left(Vector2i(a, r)).x - (STAND_OVER if a == c0 else 0.0)
				var x1 := grid.cell_top_left(Vector2i(b, r)).x + (STAND_OVER if b == c else 0.0)
				var y := grid.cell_top_left(Vector2i(a, r + 1)).y
				ci.draw_texture_rect(tex, Rect2(x0, y - h * 0.3, x1 - x0, h), false, col)
				a = b

# ---------------------------------------------------------------- Wand-Tönung

func toenung() -> Color:
	var col := N7Stil.wand(welt)
	if fill_tint.a > 0.0:
		var t := clampf(inverse_lerp(PinselArt.FILL_DARK, PinselArt.FILL_LIGHT, fill_tint.r), 0.0, 1.0)
		var rgb := Color(col.r, col.g, col.b).lerp(Color.WHITE, 0.4 * t)
		col = Color(rgb.r, rgb.g, rgb.b, col.a)
	return col

const SOFT_SHADER := "
shader_type canvas_item;
uniform vec4 box = vec4(0.0);      // Raster: links, oben, rechts, unten
uniform float pad = 5.0;
uniform float feather = 14.0;
uniform vec4 tint = vec4(1.0);
uniform bool on_rolle = false;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec3 holes[5];
uniform int hole_count = 0;
varying vec2 lp;
void vertex() { lp = VERTEX; }
float cut_at(vec2 p) {
	float cut = 0.0;
	for (int i = 0; i < 5; i++) {
		if (i >= hole_count) { break; }
		vec2 uv = (p - holes[i].xy) / holes[i].z + 0.5;
		if (uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0) {
			cut = max(cut, texture(mask, uv).r);
		}
	}
	return cut;
}
void fragment() {
	vec2 c = (box.xy + box.zw) * 0.5;
	vec2 h = (box.zw - box.xy) * 0.5;
	vec2 d = abs(lp - c) - h;
	float sd = length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
	float soft = 1.0 - smoothstep(pad - feather * 0.5, pad + feather * 0.5, sd);
	if (on_rolle) {
		float k = 1.0 - cut_at(lp);
		if (tint.a > 0.0) {
			COLOR = vec4(tint.rgb, tint.a * texture(TEXTURE, UV).a * k * soft);
		} else {
			vec4 t = texture(TEXTURE, UV);
			COLOR = vec4(t.rgb, t.a * k);
		}
	} else {
		COLOR = vec4(tint.rgb, tint.a * soft);
	}
}
"

static var _soft_shader: Shader

func _soft_material(on_rolle: bool, with_tint: bool) -> ShaderMaterial:
	if _soft_shader == null:
		_soft_shader = Shader.new()
		_soft_shader.code = SOFT_SHADER
	var m := ShaderMaterial.new()
	m.shader = _soft_shader
	var gr := grid_rect()
	m.set_shader_parameter("box", Vector4(gr.position.x, gr.position.y, gr.end.x, gr.end.y))
	m.set_shader_parameter("pad", N7Stil.px(10.0))
	m.set_shader_parameter("feather", N7Stil.px(26.0))
	m.set_shader_parameter("on_rolle", on_rolle)
	var t := toenung() if with_tint else Color(0, 0, 0, 0)
	m.set_shader_parameter("tint", Vector4(t.r, t.g, t.b, t.a))
	if on_rolle:
		m.set_shader_parameter("mask", N7Stil.tex(N7Stil.BRANDLOCH_MASKE))
		m.set_shader_parameter("hole_count", holes.size())
		var arr := PackedVector3Array()
		for i in 5:
			if i < holes.size():
				var hd: Dictionary = holes[i]
				var hc: Vector2 = hd["c"]
				arr.append(Vector3(hc.x, hc.y, float(hd["size"])))
			else:
				arr.append(Vector3.ZERO)
		m.set_shader_parameter("holes", arr)
	return m

class TintNode:
	extends Node2D
	var p: WallPainter
	func _ready() -> void:
		material = p._soft_material(false, true)
	func _draw() -> void:
		var r := p.grid_rect().grow(N7Stil.px(10.0 + 26.0) + 2.0)
		draw_rect(r, Color.WHITE)

class FloorNode:
	extends Node2D
	var p: WallPainter
	func _draw() -> void:
		p._draw_floor(self)

class StandNode:
	extends Node2D
	var p: WallPainter
	func _draw() -> void:
		p._draw_stand(self)

# ---------------------------------------------------------------- Welt 2: Rolle, Brandlöcher

## Rechteck der Rolle: bildschirmbreit, 1,25 Zellen über das Raster hinaus (oben und unten).
func rolle_rect() -> Rect2:
	var gr := grid_rect()
	var over := PuzzleGrid.CELL_SIZE * ROLLE_OVER
	return Rect2(0.0, gr.position.y - over, view.x, gr.size.y + over * 2.0)

class RolleNode:
	extends Node2D
	var p: WallPainter
	var tint := false
	func _ready() -> void:
		material = p._soft_material(true, tint)
	func _draw() -> void:
		var tex := p._tex_rolle
		if tex == null:
			return
		var rr := p.rolle_rect()
		var ts := tex.get_size()
		var sx := rr.size.x / ts.x
		var band := minf(WallPainter.ROLLE_FIXED * sx, rr.size.y * 0.5)
		var src_band := band / sx
		draw_texture_rect_region(tex, Rect2(rr.position, Vector2(rr.size.x, band)),
			Rect2(0, 0, ts.x, src_band))
		draw_texture_rect_region(tex, Rect2(rr.position + Vector2(0, band), Vector2(rr.size.x, rr.size.y - band * 2.0)),
			Rect2(0, src_band, ts.x, ts.y - src_band * 2.0))
		draw_texture_rect_region(tex, Rect2(rr.position + Vector2(0, rr.size.y - band), Vector2(rr.size.x, band)),
			Rect2(0, ts.y - src_band, ts.x, src_band))

class HoleRims:
	extends Node2D
	var p: WallPainter
	func _draw() -> void:
		var tex := p._tex_hole
		if tex == null:
			return
		for h: Dictionary in p.holes:
			var s: float = h["size"]
			var c: Vector2 = h["c"]
			draw_texture_rect(tex, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false)

## Anzahl Brandlöcher des Raums: Welt 2 nach Fortschritt, sonst (Optik von Welt 2 in einem
## anderen Level, `look`/`skin`) nach dem Fortschritt dieses Levels in seiner eigenen Welt.
func hole_count() -> int:
	var id := level_id
	if not (id.begins_with("w") and id.contains("_")):
		return 0
	var world := LevelCatalog.world_of(id)
	var first := 1
	var last := LevelCatalog.BOSS_NUMBER
	var ids := LevelCatalog.path_ids(world)
	if not ids.is_empty():
		first = LevelCatalog.number_of(ids[0])
		last = LevelCatalog.number_of(ids[ids.size() - 1])
	return N7Stil.brandloecher(LevelCatalog.number_of(id), first, last)

## Lage der Brandlöcher: fest pro Raum (Hash des Schlüssels), nie über einer offenen Zelle und die
## Lochkante mindestens eine Zelle davon entfernt, bevorzugt nahe den Seitenrändern, keine zwei
## Löcher übereinander.
func compute_holes(count: int) -> Array:
	var out: Array = []
	if count <= 0:
		return out
	var cs := PuzzleGrid.CELL_SIZE
	var rr := rolle_rect()
	var open: Array[Rect2] = []
	for r in data.rows:
		for c in data.cols:
			if data.at(Vector2i(c, r)) != "#":   # auch Glut und rissige Wand: sie werden offen
				open.append(grid.cell_rect(Vector2i(c, r)))
	var cands: Array = []
	for i in 600:
		var size := cs * lerpf(HOLE_MIN, HOLE_MAX, _h01(_seed, i, 3))
		var rad := size * 0.5
		var x := lerpf(rad, view.x - rad, _h01(_seed, i, 1))
		var y := lerpf(rr.position.y + rad, rr.end.y - rad, _h01(_seed, i, 2))
		var pos := Vector2(x, y)
		var ok := true
		for o in open:
			var d := (pos - o.get_center()).abs() - o.size * 0.5
			var dist := Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length() + minf(maxf(d.x, d.y), 0.0)
			if dist < rad + cs:
				ok = false
				break
		if ok:
			var side := minf(x, view.x - x)
			cands.append({"c": pos, "size": size, "score": side + _h01(_seed, i, 4) * cs * 1.2})
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["score"] < b["score"])
	for cd: Dictionary in cands:
		if out.size() >= count:
			break
		var fine := true
		for h: Dictionary in out:
			if (cd["c"] as Vector2).distance_to(h["c"]) < (float(cd["size"]) + float(h["size"])) * 0.5 + cs * 0.25:
				fine = false
				break
		if fine:
			out.append({"c": cd["c"], "size": cd["size"]})
	return out
