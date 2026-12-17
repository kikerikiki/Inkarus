class_name WallPainter
extends Node2D

## Lauf N7 (Strang R): Die Ebenen eines Raums im gemalten Stil. Der WallPainter hält seinen Namen und
## seine Schnittstelle (`set_override`, `is_wall_drawn`, `fill_tint`, `override`), zeichnet aber keine
## Schraffur mehr, sondern von hinten nach vorne:
##   1. Welt 2: die Schriftrolle (`rolle.webp`, Neun-Feld) mit Brandlöchern, darauf die Wand-Tönung
##   2. alle anderen Welten: die Wand-Tönung (weicher Rand) im Raster plus Rand
##   3. der Boden: alle Zellen, die keine Wand sind, als eine helle Fläche mit `boden/welt<n>.webp`
##      in Bildschirmkoordinaten (nicht pro Zelle gekachelt), die Kante nach außen leicht unregelmäßig
##   4. Lauf N8: Rand und Standfläche sind EINE Linie um den Boden: Die Bodenmaske (weiß = Boden) wird einmal
##      in eine Textur gerendert, ein Shader tastet sie in 24 Richtungen in drei Abständen ab (zur Seite und nach
##      unten 10 % einer Zelle, nach oben 18 %: unter dem Boden ist die Standfläche dicker), gibt `dunkel`
##      mit Rauschen aus, und das Ergebnis wird GEBACKEN (zweiter SubViewport, einmal) und als Sprite im
##      Raumraum gezeigt. Neu gebacken wird nur, wenn sich der Boden ändert (`set_override`).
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
## Lauf N8: Breite des Rands in Zellen (seitlich und nach unten) und der Standfläche (nach oben gesucht,
## also unter dem Boden), Rand-Shader und Backen.
const RIM_WIDTH := 0.10
const STAND_HEIGHT := 0.18
const RIM_MARGIN := 24.0         ## Rand der Backtextur um das Raster (Raumpunkte)
const RIM_MAX_PIXELS := 2400000  ## Obergrenze der Backtextur (Pixel), sonst kleinerer Maßstab
const RIM_NOISE_TILE := 2.0      ## eine Kachel Rauschen je zwei Zellen
## Wand-Tönung: Breite des Übergangs und Versatz der Außenkante (in Pixeln der 136er Vorlage)
const TINT_FEATHER := 44.0       ## Smoothstep über 44 px: 10 bis 90 % auf etwa 26 px
const TINT_PAD := 44.0
const TINT_WOBBLE := 10.0
const TINT_CORNER := 34.0
const ROLLE_ROD := 135.0         ## Holzstab samt dunklem Saum oben und unten, in Bildpunkten der Rolle
const ROLLE_FIXED := 190.0       ## Holzstab oben und unten, in Bildpunkten der Rolle
const ROLLE_OVER := 1.25         ## so weit reicht die Rolle über das Raster hinaus (Zellen)
const HOLE_MIN := 1.5            ## Lauf N8: Größe des Lochbilds in Zellen
const HOLE_MAX := 2.2
const HOLE_ROD_GAP := 0.25       ## Abstand der Brandzone zum Holzstab (Zellen)
const HOLE_OPEN_GAP := 0.5       ## Abstand des Lochs zur nächsten offenen Zelle (Zellen)
const HOLE_SHAPES := 3
const HOLE_MAX_N := 4

var _boden: Texture2D
## Texturen werden beim Aufbau geladen, nie erst in `_draw` (dort geladen, zeigt die Engine sie weiß).
var _tex_rolle: Texture2D
var _tex_holes: Array[Texture2D] = []
var _rolle_node: RolleNode
var _rolle_tint: RolleNode
var _tint_node: TintNode
var _hole_rims: HoleRims
var _floor_node: FloorNode
var _seed := 0
## Lauf N8: Rand als gebackene Textur. `_rim_vp` trägt das Ergebnis (zeigt `_rim_sprite`), `_mask_vp`
## (Kind von `_rim_vp`, wird zuerst gerendert) die Bodenmaske.
var _rim_vp: SubViewport
var _mask_vp: SubViewport
var _mask_node: MaskNode
var _rim_rect: ColorRect
var _rim_sprite: Sprite2D
var _rim_origin := Vector2.ZERO
var _rim_scale := 1.0
var _rim_bakes := 0
var _free_token := 0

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
	if welt == 2:
		_tex_rolle = N7Stil.tex(N7Stil.ROLLE)
		_tex_holes.clear()
		for k in HOLE_SHAPES:
			_tex_holes.append(N7Stil.tex(N7Stil.brandloch_rand(k)))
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
	_build_rim()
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

# ---------------------------------------------------------------- Rand (Lauf N8)

const RIM_SHADER := "
shader_type canvas_item;
render_mode blend_disabled;
uniform sampler2D boden_maske : filter_linear, repeat_disable;
uniform sampler2D rauschen : filter_linear, repeat_enable;
uniform vec4 farbe = vec4(0.0, 0.0, 0.0, 1.0);
uniform float rand_px = 10.0;        // 0.10 * Zelle in Pixeln der Backtextur
uniform float stand_px = 18.0;       // 0.18 * Zelle in Pixeln
uniform float rauschen_skala = 0.001; // Kacheln je Pixel
void fragment() {
	vec2 px = 1.0 / vec2(textureSize(boden_maske, 0));
	float m = texture(boden_maske, UV).a;
	float h = 0.0;
	for (int i = 0; i < 24; i++) {
		float a = 6.2831853 * float(i) / 24.0;
		vec2 d = vec2(cos(a), sin(a));
		// y wächst nach unten: d.y < 0 sucht nach OBEN, dort liegt der Boden über einem Pixel der Standfläche
		float ry = d.y < 0.0 ? stand_px : rand_px;
		for (int k = 1; k <= 3; k++) {
			float f = float(k) / 3.0;
			h = max(h, texture(boden_maske, UV + vec2(d.x * rand_px, d.y * ry) * f * px).a);
		}
	}
	float rand = clamp(h - m, 0.0, 1.0);
	vec2 n = texture(rauschen, FRAGCOORD.xy * rauschen_skala).rg;
	rand = clamp(rand * (0.78 + 0.45 * (0.6 * n.r + 0.4 * n.g)) * 1.25, 0.0, 1.0);
	rand = clamp((rand - 0.12) * 1.5, 0.0, 1.0);
	COLOR = vec4(farbe.rgb, farbe.a * rand);
}
"
static var _rim_shader: Shader
## Nur für Messungen (`tools/dev/n8_r_perf.gd`): Der Rand wird nicht gebacken, sondern der Shader läuft
## in jedem Bild über das Rechteck des Rasters. Im Spiel immer aus.
static var rim_live := false

## Rechteck (Raumpunkte) der Backtextur: das Raster samt Rand.
func rim_rect() -> Rect2:
	return grid_rect().grow(RIM_MARGIN)

## Maßstab der Backtextur (Pixel je Raumpunkt): wie der Raum am Schirm erscheint, höchstens bis zu einer
## Obergrenze an Pixeln.
func _rim_px_scale() -> float:
	var zoom := 1.0
	var par := get_parent()
	if par != null and "zoom" in par:
		zoom = float(par.zoom)
	var win := 720.0
	if is_inside_tree():
		win = float(get_tree().root.size.x)
	var s := clampf(win / maxf(view.x, 1.0) * zoom, 1.0, 2.5)
	var r := rim_rect()
	var px := r.size.x * r.size.y * s * s
	if px > float(RIM_MAX_PIXELS):
		s *= sqrt(float(RIM_MAX_PIXELS) / px)
	return maxf(s, 0.75)

func _build_rim() -> void:
	var r := rim_rect()
	_rim_origin = r.position
	_rim_scale = _rim_px_scale()
	var size := Vector2i(ceili(r.size.x * _rim_scale), ceili(r.size.y * _rim_scale))
	_rim_vp = SubViewport.new()
	_rim_vp.name = "RandBacken"
	_rim_vp.size = size
	_rim_vp.transparent_bg = true
	_rim_vp.disable_3d = true
	_rim_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_rim_vp)
	_rim_rect = ColorRect.new()
	_rim_rect.name = "RandShader"
	_rim_rect.size = Vector2(size)
	_rim_rect.color = Color.WHITE
	_rim_vp.add_child(_rim_rect)
	if _rim_shader == null:
		_rim_shader = Shader.new()
		_rim_shader.code = RIM_SHADER
	var m := ShaderMaterial.new()
	m.shader = _rim_shader
	var col := N7Stil.dunkel(welt)
	m.set_shader_parameter("farbe", Vector4(col.r, col.g, col.b, col.a))
	m.set_shader_parameter("rand_px", PuzzleGrid.CELL_SIZE * RIM_WIDTH * _rim_scale)
	m.set_shader_parameter("stand_px", PuzzleGrid.CELL_SIZE * STAND_HEIGHT * _rim_scale)
	m.set_shader_parameter("rauschen", N7Stil.tex(N7Stil.RAND_RAUSCHEN))
	m.set_shader_parameter("rauschen_skala", 1.0 / (PuzzleGrid.CELL_SIZE * RIM_NOISE_TILE * _rim_scale))
	_rim_rect.material = m
	if rim_live:
		# Messfassung: derselbe Shader, jedes Bild, direkt im Raum (UV 0..1 über dem Rechteck)
		_rim_rect.get_parent().remove_child(_rim_rect)
		_rim_rect.position = _rim_origin
		_rim_rect.size = r.size
		add_child(_rim_rect)
		_rim_sprite = Sprite2D.new()
		_rim_sprite.name = "Rand"
		add_child(_rim_sprite)
		return
	_rim_sprite = Sprite2D.new()
	_rim_sprite.name = "Rand"
	_rim_sprite.centered = false
	_rim_sprite.position = _rim_origin
	_rim_sprite.scale = Vector2.ONE / _rim_scale
	_rim_sprite.texture = _rim_vp.get_texture()
	_rim_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_rim_sprite)

## Boden hat sich geändert (oder erster Aufbau): Maske und Ergebnis einmal neu rendern.
func _rebuild_rim() -> void:
	if _rim_vp == null:
		return
	_rim_bakes += 1
	if _mask_vp == null:
		_mask_vp = SubViewport.new()
		_mask_vp.name = "BodenMaske"
		_mask_vp.size = _rim_vp.size
		_mask_vp.transparent_bg = true
		_mask_vp.disable_3d = true
		_mask_node = MaskNode.new()
		_mask_node.name = "Maske"
		_mask_node.p = self
		_mask_vp.add_child(_mask_node)
		_rim_vp.add_child(_mask_vp)   # Kind: wird vor dem Elternteil gerendert
		_mask_vp.canvas_transform = Transform2D(Vector2(_rim_scale, 0.0), Vector2(0.0, _rim_scale),
			-_rim_origin * _rim_scale)
	else:
		_mask_node.queue_redraw()
	(_rim_rect.material as ShaderMaterial).set_shader_parameter("boden_maske", _mask_vp.get_texture())
	_mask_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_mask_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_rim_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_rim_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_free_mask_later()

## Die Maske wird nur zum Backen gebraucht: zwei Bilder nach dem letzten Backen freigeben.
func _free_mask_later() -> void:
	_free_token += 1
	var token := _free_token
	if not is_inside_tree() or rim_live:
		return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(self) or token != _free_token or _mask_vp == null:
		return
	_mask_vp.queue_free()
	_mask_vp = null
	_mask_node = null

## Ergebnis der Backtextur als Bild (Tests, Bilder; nur mit echtem Renderer).
func rim_image() -> Image:
	if _rim_vp == null:
		return null
	return _rim_vp.get_texture().get_image()

## Raumpunkt -> Pixel der Backtextur.
func rim_px(p: Vector2) -> Vector2:
	return (p - _rim_origin) * _rim_scale

# ---------------------------------------------------------------- Boden: Zeichnung

## Bildschirmkoordinate -> Texturkoordinate (0..1) des Bodenbilds (cover, mittig auf dem Schirm).
func _uv(p: Vector2, ts: Vector2) -> Vector2:
	var k := maxf(view.x / ts.x, view.y / ts.y)
	var off := (view - ts * k) * 0.5
	return (p - off) / (ts * k)

func _draw_floor(ci: CanvasItem, mask := false) -> void:
	if _boden == null and not mask:
		return
	var ts := _boden.get_size() if _boden != null else Vector2.ONE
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
			if mask:
				ci.draw_colored_polygon(pts, Color.WHITE)
			else:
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
		if mask:
			ci.draw_colored_polygon(poly, Color.WHITE)
		else:
			ci.draw_polygon(poly, cols, uvs, _boden)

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
uniform float wobble = 5.0;
uniform float corner = 18.0;
uniform vec3 wseed = vec3(0.0);
uniform float wavek = 0.09;
uniform vec4 tint = vec4(1.0);
uniform bool on_rolle = false;
uniform sampler2D mask1 : filter_linear, repeat_disable;
uniform sampler2D mask2 : filter_linear, repeat_disable;
uniform sampler2D mask3 : filter_linear, repeat_disable;
uniform vec4 holes[4];       // Mitte x, y, Größe, Drehung (Bogenmaß)
uniform float shapes[4];     // Form 0, 1, 2
uniform int hole_count = 0;
varying vec2 lp;
void vertex() { lp = VERTEX; }
float cut_at(vec2 p) {
	float cut = 0.0;
	for (int i = 0; i < 4; i++) {
		if (i >= hole_count) { break; }
		vec2 d = p - holes[i].xy;
		float cs = cos(holes[i].w);
		float sn = sin(holes[i].w);
		// Umkehrung der Drehung des Bilds (draw_set_transform dreht um +w)
		vec2 q = vec2(cs * d.x + sn * d.y, -sn * d.x + cs * d.y);
		vec2 uv = q / holes[i].z + 0.5;
		if (uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0) {
			float sh = shapes[i];
			float v = sh < 0.5 ? texture(mask1, uv).r : (sh < 1.5 ? texture(mask2, uv).r : texture(mask3, uv).r);
			cut = max(cut, v);
		}
	}
	return cut;
}
void fragment() {
	vec2 c = (box.xy + box.zw) * 0.5;
	vec2 h = (box.zw - box.xy) * 0.5;
	float rc = min(corner, min(h.x, h.y));
	vec2 d = abs(lp - c) - (h - vec2(rc));
	float sd = length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - rc;
	// niederfrequentes Wackeln der Außenkante, je Raum fest
	float w = sin(lp.x * wavek + wseed.x) + sin(lp.y * wavek * 1.13 + wseed.y)
		+ sin((lp.x - lp.y) * wavek * 0.8 + wseed.z) * 0.8
		+ 0.6 * (sin(lp.x * wavek * 2.4 + wseed.y) + sin(lp.y * wavek * 2.9 + wseed.z));
	sd += w * wobble * 0.4;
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
	# Reicht das Raster bis an den Bildrand, läuft die Tönung dort aus, statt als Band bis zum Rand zu gehen.
	var inset := N7Stil.px(TINT_PAD + 30.0)
	var x0 := maxf(gr.position.x, inset)
	var x1 := minf(gr.end.x, view.x - inset)
	var y0 := maxf(gr.position.y, inset)
	var y1 := minf(gr.end.y, view.y - inset)
	m.set_shader_parameter("box", Vector4(x0, y0, maxf(x1, x0 + 1.0), maxf(y1, y0 + 1.0)))
	m.set_shader_parameter("pad", N7Stil.px(TINT_PAD))
	m.set_shader_parameter("feather", N7Stil.px(TINT_FEATHER))
	m.set_shader_parameter("wobble", N7Stil.px(TINT_WOBBLE))
	m.set_shader_parameter("corner", N7Stil.px(TINT_CORNER))
	m.set_shader_parameter("wavek", 0.045 * 136.0 / float(PuzzleGrid.CELL_SIZE) * 0.55)
	m.set_shader_parameter("wseed", Vector3(_h01(_seed, 1, 71), _h01(_seed, 2, 71), _h01(_seed, 3, 71)) * TAU)
	m.set_shader_parameter("on_rolle", on_rolle)
	var t := toenung() if with_tint else Color(0, 0, 0, 0)
	m.set_shader_parameter("tint", Vector4(t.r, t.g, t.b, t.a))
	if on_rolle:
		for k in HOLE_SHAPES:
			m.set_shader_parameter("mask%d" % (k + 1), N7Stil.tex(N7Stil.brandloch_maske(k)))
		m.set_shader_parameter("hole_count", mini(holes.size(), HOLE_MAX_N))
		var arr := PackedVector4Array()
		var shp := PackedFloat32Array()
		for i in HOLE_MAX_N:
			if i < holes.size():
				var hd: Dictionary = holes[i]
				var hc: Vector2 = hd["c"]
				arr.append(Vector4(hc.x, hc.y, float(hd["size"]), float(hd["rot"])))
				shp.append(float(hd["shape"]))
			else:
				arr.append(Vector4.ZERO)
				shp.append(0.0)
		m.set_shader_parameter("holes", arr)
		m.set_shader_parameter("shapes", shp)
	return m

class TintNode:
	extends Node2D
	var p: WallPainter
	func _ready() -> void:
		material = p._soft_material(false, true)
	func _draw() -> void:
		var r := p.grid_rect().grow(N7Stil.px(WallPainter.TINT_PAD + WallPainter.TINT_FEATHER * 0.5 + WallPainter.TINT_WOBBLE * 1.6) + 2.0)
		draw_rect(r, Color.WHITE)

class FloorNode:
	extends Node2D
	var p: WallPainter
	func _draw() -> void:
		p._draw_floor(self)

## Die Bodenmaske für das Backen des Rands: dieselbe Fläche wie der Boden, weiß auf durchsichtig.
class MaskNode:
	extends Node2D
	var p: WallPainter
	func _draw() -> void:
		p._draw_floor(self, true)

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
		for h: Dictionary in p.holes:
			var tex: Texture2D = p._tex_holes[int(h["shape"])]
			if tex == null:
				continue
			var sz: float = h["size"]
			draw_set_transform(h["c"], float(h["rot"]), Vector2.ONE)
			draw_texture_rect(tex, Rect2(Vector2(-sz, -sz) * 0.5, Vector2(sz, sz)), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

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

## Umriss einer Brandzone je Form als Halbmesser nach Winkel (Anteil der Bildbreite): `kind` 0 = das Loch
## (Maske über 0,5), 1 = die Brandzone samt Hof (Rand-Alpha über 0,25). 96 Strahlen, je der größte Halbmesser
## der Nachbarstrahlen (kein Spalt zwischen zwei Zacken). Einmal berechnet, dann gemerkt.
const PROFILE_N := 96
static var _profiles: Dictionary = {}

static func hole_profile(shape: int, kind: int) -> PackedFloat32Array:
	var key := shape * 2 + kind
	if _profiles.has(key):
		return _profiles[key]
	var out := PackedFloat32Array()
	out.resize(PROFILE_N)
	var tex: Texture2D = N7Stil.tex(N7Stil.brandloch_maske(shape) if kind == 0 else N7Stil.brandloch_rand(shape))
	var img: Image = tex.get_image() if tex != null else null
	if img != null and img.is_compressed():
		img.decompress()
	if img == null or img.is_empty():
		out.fill(0.5)
		_profiles[key] = out
		return out
	var w := img.get_width()
	var raw := PackedFloat32Array()
	raw.resize(PROFILE_N)
	for i in PROFILE_N:
		var a := TAU * float(i) / float(PROFILE_N)
		var dir := Vector2(cos(a), sin(a))
		var last := 0.0
		var rr := 0.0
		while rr < 0.5 * float(w):
			var pt := Vector2(w, w) * 0.5 + dir * rr
			var px := img.get_pixel(clampi(int(pt.x), 0, w - 1), clampi(int(pt.y), 0, w - 1))
			var v := px.r if kind == 0 else px.a
			if v > (0.5 if kind == 0 else 0.25):
				last = rr
			rr += 1.0
		raw[i] = last / float(w)
	for i in PROFILE_N:
		out[i] = maxf(raw[i], maxf(raw[(i + 1) % PROFILE_N], raw[(i + PROFILE_N - 1) % PROFILE_N]))
	_profiles[key] = out
	return out

## Eckpunkte einer Brandzone (Raumpunkte): Mitte `c`, Bildgröße `size`, Drehung `rot`.
static func hole_outline(shape: int, kind: int, c: Vector2, size: float, rot: float) -> PackedVector2Array:
	var prof := hole_profile(shape, kind)
	var pts := PackedVector2Array()
	for i in PROFILE_N:
		var a := TAU * float(i) / float(PROFILE_N) + rot
		pts.append(c + Vector2(cos(a), sin(a)) * prof[i] * size)
	return pts

static func _rect_dist(pt: Vector2, r: Rect2) -> float:
	var d := (pt - r.get_center()).abs() - r.size * 0.5
	return Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length() + minf(maxf(d.x, d.y), 0.0)

## Kleinster Abstand zwischen dem Umriss und dem Rechteck; negativ, wenn sich beide überdecken.
static func outline_rect_dist(pts: PackedVector2Array, c: Vector2, r: Rect2) -> float:
	var best := INF
	for pt in pts:
		best = minf(best, _rect_dist(pt, r))
	# Rechteck ganz im Umriss: seine Ecken liegen innen
	if Geometry2D.is_point_in_polygon(r.get_center(), pts):
		return -1.0
	return best

## Lage der Brandlöcher: fest pro Raum (Hash des Schlüssels). Je Loch Form (eine von dreien), Drehung
## und Größe 1,5 bis 2,2 Zellen, fest. Die Brandzone (Loch samt Hof) berührt nie einen Holzstab (Abstand
## mindestens 0,25 Zellen), das Loch selbst hält mindestens 0,5 Zellen zu jeder offenen Zelle; passt die
## Anzahl nicht, gibt es weniger Löcher. Bevorzugt an den Seitenrändern, keine zwei Löcher übereinander.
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
	var rod := ROLLE_ROD * view.x / 1080.0
	var rods: Array[Rect2] = [Rect2(0.0, rr.position.y, view.x, rod), Rect2(0.0, rr.end.y - rod, view.x, rod)]
	var cands: Array = []
	for i in 900:
		var size := cs * lerpf(HOLE_MIN, HOLE_MAX, _h01(_seed, i, 3))
		var x := lerpf(0.0, view.x, _h01(_seed, i, 1))
		var y := lerpf(rr.position.y, rr.end.y, _h01(_seed, i, 2))
		var side := minf(x, view.x - x)
		cands.append({"c": Vector2(x, y), "size": size, "shape": mini(int(_h01(_seed, i, 5) * HOLE_SHAPES), HOLE_SHAPES - 1),
			"rot": _h01(_seed, i, 6) * TAU, "score": side + _h01(_seed, i, 4) * cs * 1.2})
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["score"] < b["score"])
	for cd: Dictionary in cands:
		if out.size() >= count:
			break
		var c: Vector2 = cd["c"]
		var size: float = cd["size"]
		var shape: int = cd["shape"]
		var rot: float = cd["rot"]
		var zone := hole_outline(shape, 1, c, size, rot)
		var hole := hole_outline(shape, 0, c, size, rot)
		var fine := true
		for pt in zone:
			if pt.x < 0.0 or pt.x > view.x:
				fine = false
				break
		if not fine:
			continue
		for rd in rods:
			if outline_rect_dist(zone, c, rd) < cs * HOLE_ROD_GAP:
				fine = false
				break
		if not fine:
			continue
		var reach := size * 0.5 * 1.45 + cs * HOLE_OPEN_GAP + cs
		for o in open:
			if o.get_center().distance_to(c) > reach + o.size.x:
				continue
			if outline_rect_dist(hole, c, o) < cs * HOLE_OPEN_GAP:
				fine = false
				break
		if not fine:
			continue
		for h: Dictionary in out:
			if c.distance_to(h["c"]) < (size + float(h["size"])) * 0.5 + cs * 0.25:
				fine = false
				break
		if fine:
			out.append({"c": c, "size": size, "shape": shape, "rot": rot})
	return out
