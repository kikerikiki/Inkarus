class_name N12Exit
extends Node2D

## Lauf N12, Strang W (A4): Inky verlässt den Raum. Je Welt eine kurze Animation (DUR = 0,5 s, höchstens 0,6 s):
##   1 Notizbuch: von unten nach oben mit dem Radiergummi weggewischt
##   2 Wüste: verglüht zu Funken, die nach oben steigen
##   3 Origami: faltet sich zusammen (zwei Knicke) und verschwindet
##   4 Regen: zerfließt nach unten in eine Pfütze
##   5 Tusche: wird zu einem Pinselstrich, der in die Tür zieht
## Reine Darstellung. Das Bild des Spielers (sein aktuelles Bild samt Material des Skins) wird nachgezeichnet, der
## echte Spieler ist währenddessen unsichtbar. Der Raumwechsel hängt an `RoomTransition` im LevelAnimator
## (`room_transition`): Er spielt diese Animation vor dem Zudecken ab und wartet DUR, nie länger.

const DUR := 0.5
const GX := 9
const GY := 12

var welt := 1
var cs := 72.0
var tex: Texture2D
var xf := Transform2D.IDENTITY       # Bild -> Welt (Position, Maßstab, Spiegelung des Sprites)
var rect := Rect2()                  # Bild in Bildkoordinaten
var t := 0.0
var _alpha_cells: Array = []         # je Kästchen: deckt es etwas?
var _tween: Tween
var _player: Node = null
var base_mod := Color.WHITE         # Welt 5: nur Inky trägt die Tönung des Sprites, der Strich nicht

## Startet die Animation für Inky in `scene`. null: „Bewegung reduzieren“ (dann bleibt der alte Abgang) oder kein Bild.
static func start(scene: PuzzleLevelScene, p_welt: int) -> N12Exit:
	if ObjectArt.reduced() or scene.player_sprite == null or scene.player_node == null:
		return null
	var spr := scene.player_sprite
	if spr.sprite_frames == null or not spr.sprite_frames.has_animation(spr.animation):
		return null
	var ftex := spr.sprite_frames.get_frame_texture(spr.animation, spr.frame)
	if ftex == null:
		return null
	var fx := N12Exit.new()
	fx.welt = clampi(p_welt, 1, 5) if p_welt > 0 else 1
	fx.cs = PuzzleGrid.CELL_SIZE
	fx.tex = ftex
	fx.xf = Transform2D(0.0, spr.scale, 0.0, spr.position + spr.offset)
	var sz := ftex.get_size()
	fx.rect = Rect2(-sz * 0.5, sz)
	fx.position = scene.player_node.position
	fx.modulate = spr.modulate
	if fx.welt == 5:
		fx.base_mod = spr.modulate
		fx.modulate = Color.WHITE
	fx.material = spr.material
	fx.z_index = 6
	fx.name = "N12Exit"
	scene.effects.add_child(fx)
	fx._player = scene.player_node
	scene.player_node.hide()
	fx._grid()
	return fx

## Spielt die Animation allein ab (Ende eines Levels ohne Raumwechsel) und räumt auf.
func play_alone() -> void:
	_tween = create_tween()
	_tween.tween_method(set_t, 0.0, 1.0, DUR)
	_tween.tween_callback(queue_free)

func set_t(v: float) -> void:
	t = v
	queue_redraw()

static func ease_io(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

func _hash(i: int, j: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(j) * 78.233) * 43758.5453, 1.0)

func _grid() -> void:
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var w := img.get_width()
	var h := img.get_height()
	_alpha_cells.clear()
	for j in GY:
		for i in GX:
			var seen := false
			for k in 4:
				var px := clampi(int((float(i) + 0.25 + 0.5 * float(k % 2)) / float(GX) * float(w)), 0, w - 1)
				var py := clampi(int((float(j) + 0.25 + 0.5 * float(k / 2)) / float(GY) * float(h)), 0, h - 1)
				if img.get_pixel(px, py).a > 0.1:
					seen = true
			_alpha_cells.append(seen)

# ---------------------------------------------------------------- Zeichnen

func _draw() -> void:
	match welt:
		2: _ember()
		3: _origami()
		4: _melt()
		5: _brush()
		_: _eraser()

## Bildausschnitt `uv` (0..1 in Bildkoordinaten) in das Zielrechteck `r` (Bildkoordinaten) zeichnen.
func _part(r: Rect2, uv: Rect2, col := Color.WHITE) -> void:
	draw_set_transform_matrix(xf)
	var s := tex.get_size()
	draw_texture_rect_region(tex, r, Rect2(uv.position * s, uv.size * s), col)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _world(p: Vector2) -> Vector2:
	return xf * p

var _gum: Sprite2D = null

## 1: Radiergummi wischt von unten nach oben (zweimal hin und her).
func _eraser() -> void:
	var k := ease_io(t)
	var keep := 1.0 - k
	if keep > 0.0:
		_part(Rect2(rect.position, Vector2(rect.size.x, rect.size.y * keep)), Rect2(0, 0, 1, keep))
	var y := rect.position.y + rect.size.y * keep
	var mid := _world(Vector2(0.0, y))
	# hin und her wischend, leicht schräg; das gemalte Bild des Raums (Block etwa so breit wie Inky)
	var wob := sin(t * TAU * 2.5)
	var a := clampf((1.0 - t) * 4.0, 0.0, 1.0) if t > 0.75 else 1.0
	var et := N7Stil.element_tex(1, "radiergummi")
	if et != null:
		var inky_w := rect.size.x * absf(xf.get_scale().x)
		var size := maxf(inky_w, cs * 0.4) / 0.59   # der Block ist 114 von 192 Pixeln breit
		# Eigenes Kind ohne Material: Dieser Knoten trägt Inkys Skin-Shader, der das Bild grau färben würde.
		if _gum == null:
			_gum = Sprite2D.new()
			_gum.texture = et
			_gum.use_parent_material = false
			add_child(_gum)
		_gum.position = Vector2(mid.x + wob * cs * 0.18, mid.y - size * 0.1)
		_gum.rotation = -0.28 + wob * 0.07
		_gum.scale = Vector2.ONE * (0.6 * size / float(et.get_width()))
		_gum.modulate = Color(1, 1, 1, a)
	# ein paar Krümel hinter dem Radiergummi
	for n in 8:
		var h := _hash(n, 3)
		var cy := mid.y + cs * (0.1 + 0.35 * h) * t
		draw_circle(Vector2(mid.x + (h - 0.5) * cs * 0.8, cy), 1.6 + 1.6 * h, Color(0.93, 0.93, 0.95, 0.8 * (1.0 - t)))

## 2: Verglühen: Kästchen glühen auf, lösen sich als Funken und steigen nach oben.
func _ember() -> void:
	var cw := rect.size.x / float(GX)
	var ch := rect.size.y / float(GY)
	var gold := Color("#f0b040")
	var ember := Color("#ff8a3c")
	for j in GY:
		for i in GX:
			if not _alpha_cells[j * GX + i]:
				continue
			var h := _hash(i, j)
			var start := 0.04 + 0.5 * clampf((1.0 - float(j) / float(GY)) * 0.45 + h * 0.55, 0.0, 1.0)
			var q := (t - start) / 0.36
			var cell := Rect2(rect.position.x + cw * float(i), rect.position.y + ch * float(j), cw, ch)
			if q <= 0.0:
				var glow := clampf((t - (start - 0.16)) / 0.16, 0.0, 1.0)
				_part(cell, Rect2(float(i) / GX, float(j) / GY, 1.0 / GX, 1.0 / GY), Color(1.0 + glow * 0.5, 1.0 + glow * 0.15, 1.0 - glow * 0.3))
				continue
			if q >= 1.0:
				continue
			var p0 := _world(cell.position + cell.size * 0.5)
			var rise := q * cs * (1.0 + 0.9 * h)
			var pos := p0 + Vector2(sin(h * 40.0 + q * 5.0) * cs * 0.12 * q, -rise)
			var r := maxf(1.5, cs * 0.115 * (1.0 - q * 0.6))
			draw_circle(pos, r * 2.1, Color(ember, 0.35 * (1.0 - q)))
			draw_circle(pos, r, Color(gold, 1.0 - q * q))

## Polygon mit der Bildtextur; UV in 0..1 des Bildes (auch wenn das Bild ein Ausschnitt eines Streifens ist).
func _poly(pts: PackedVector2Array, uv: PackedVector2Array, col: Color) -> void:
	var base: Texture2D = tex
	var out := uv
	if tex is AtlasTexture:
		var at := tex as AtlasTexture
		base = at.atlas
		var bs := base.get_size()
		out = PackedVector2Array()
		for u in uv:
			out.append((at.region.position + u * at.region.size) / bs)
	draw_polygon(pts, PackedColorArray([col]), out, base)

## 3: Origami: drei sichtbare Faltschritte (links über rechts, oben über unten, zum Dreieck), helle und dunkle Hälfte,
## am Ende ein kleines gefaltetes Dreieck, das verschwindet.
func _origami() -> void:
	var c := rect.get_center()
	var hw := rect.size.x * 0.5
	var hh := rect.size.y * 0.5
	var f1 := ease_io(t / 0.27)
	var f2 := ease_io((t - 0.27) / 0.27)
	var f3 := ease_io((t - 0.54) / 0.24)
	var gone := ease_io((t - 0.8) / 0.2)
	var a := 1.0 - gone
	var sc := 1.0 - 0.75 * gone
	draw_set_transform_matrix(xf)
	# Schritt 1 und 2 nur solange das Blatt nicht schon ein Viertel ist; das Päckchen sitzt unten rechts vom Mittelpunkt
	var ang1 := PI * f1
	var ang2 := PI * f2
	# Breite des Stapels nach Schritt 1: Rechte Hälfte (x 0..hw); linke Hälfte klappt um die Mittellinie
	# Basis-Hälfte rechts (u 0.5..1), unten (v 0.5..1) nach Schritt 2
	if t < 0.54:
		# die Teile des Blatts als Rechtecke in Koordinaten (x: -hw..hw, y: -hh..hh); jedes Viertel klappt zur Mitte
		for qy in 2:
			for qx in 2:
				var sxn := -1.0 if qx == 0 else 1.0
				var syn := -1.0 if qy == 0 else 1.0
				var kx := 1.0
				var ky := 1.0
				var shade := 1.0
				if qx == 0:
					kx = cos(ang1)
					shade += 0.14 * cos(ang1) if ang1 < PI * 0.5 else -0.28 * (-cos(ang1))
				else:
					shade -= 0.12 * sin(ang1)
				if qy == 0:
					ky = cos(ang2)
					shade += 0.1 * cos(ang2) if ang2 < PI * 0.5 else -0.2 * (-cos(ang2))
				else:
					shade -= 0.1 * sin(ang2)
				var x1 := c.x + sxn * hw * kx
				var y1 := c.y + syn * hh * ky
				var xs := PackedVector2Array([Vector2(c.x, c.y), Vector2(x1, c.y), Vector2(x1, y1), Vector2(c.x, y1)])
				var ux := 1.0 if qx == 1 else 0.0
				var vy := 1.0 if qy == 1 else 0.0
				var uv := PackedVector2Array([Vector2(0.5, 0.5), Vector2(ux, 0.5), Vector2(ux, vy), Vector2(0.5, vy)])
				if kx < 0.0 or ky < 0.0:
					# nach der Kante: umgedreht, Punktfolge wenden
					xs.reverse()
					uv.reverse()
				shade = clampf(shade, 0.45, 1.25)
				# die Stapel-Knicke liegen auf der Mittellinie, das Päckchen schrumpft dabei zur Ecke hin
				_safe_tex(xs, uv, Color(shade, shade, shade, a))
	else:
		# Schritt 3: das Viertel (unten rechts) wird zum Dreieck: eine Ecke klappt an die Diagonale
		var m := f3
		var q0 := Vector2(c.x, c.y)
		var q1 := Vector2(c.x + hw, c.y)
		var q2 := Vector2(c.x + hw, c.y + hh)
		var q3 := Vector2(c.x, c.y + hh)
		var mid := (q1 + q3) * 0.5
		var p0 := q0.lerp(mid, m * 0.97)
		var xs := PackedVector2Array([p0, q1, q2, q3])
		var uv := PackedVector2Array([Vector2(0.5, 0.5), Vector2(1, 0.5), Vector2(1, 1), Vector2(0.5, 1)])
		var shade := 0.86 - 0.12 * m
		var cc := c + Vector2(hw * 0.25, hh * 0.25)
		for k in 4:
			xs[k] = cc + (xs[k] - cc) * sc
		_safe_tex(xs, uv, Color(shade, shade, shade, a))
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _safe_tex(pts: PackedVector2Array, uv: PackedVector2Array, col: Color) -> void:
	if Geometry2D.triangulate_polygon(pts).is_empty():
		return
	_poly(pts, uv, col)

## 4: Zerfließen: Streifen sinken auf den Boden, werden flach und breit und gehen in eine Pfütze über.
func _melt() -> void:
	var n := 16
	var floor_y := rect.end.y
	var water := Color(0.59, 0.67, 0.82)
	var wf := _world(Vector2(0.0, floor_y))
	# Pfütze am Boden
	var grow := ease_io(t / 0.75)
	var fade := 1.0 - ease_io((t - 0.85) / 0.15)
	var pw := cs * (0.15 + 0.78 * grow)
	_ellipse(Vector2(wf.x, wf.y - cs * 0.02), pw, cs * 0.105 * (0.3 + grow), Color(water, 0.9 * fade))
	_ellipse(Vector2(wf.x, wf.y - cs * 0.03), pw * 0.75, cs * 0.07 * (0.3 + grow), Color(0.85, 0.9, 0.97, 0.7 * fade))
	for j in n:
		var jf := float(j) / float(n - 1)
		var sh := rect.size.y / float(n)
		var y0 := rect.position.y + sh * float(j)
		var q := ease_io((t - (1.0 - jf) * 0.22) / 0.62)
		var yc := lerpf(y0, floor_y - sh * 0.15, q)
		var hgt := sh * lerpf(1.0, 0.14, q) + 1.0
		var w := rect.size.x * (1.0 + 0.45 * q)
		var xo := sin(float(j) * 0.9 + t * 14.0) * 1.8 * q
		var col := Color(1, 1, 1, 1.0).lerp(Color(0.62, 0.74, 0.95, 1.0), q * 0.8)
		col.a = 1.0 - ease_io((t - 0.8) / 0.2)
		_part(Rect2(-w * 0.5 + xo, yc, w, hgt), Rect2(0, jf * (1.0 - 1.0 / n), 1, 1.0 / n), col)

func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * float(i) / 20.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	_safe_poly(pts, col)

## 5: Pinselstrich: Inky wird flach und dunkel, aus ihm zieht sich ein kräftiger Strich (`pinselstrich`/`_ende` des
## Raums) in die Türmitte, wird dabei kürzer und verschwindet.
func _brush() -> void:
	var sq := ease_io(t / 0.3)
	if t < 0.34:
		var h := rect.size.y * lerpf(1.0, 0.12, sq)
		var w := rect.size.x * lerpf(1.0, 1.25, sq)
		var col := Color(1, 1, 1).lerp(Color(0.16, 0.2, 0.2), sq)
		col *= base_mod
		col.a *= 1.0 - ease_io((t - 0.22) / 0.12)
		_part(Rect2(-w * 0.5, rect.end.y - h, w, h), Rect2(0, 0, 1, 1), col)
	var mid_tex := N7Stil.element_tex(5, "pinselstrich")
	var end_tex := N7Stil.element_tex(5, "pinselstrich_ende")
	if mid_tex == null or end_tex == null:
		return
	var side := 1.0 if xf.get_scale().x >= 0.0 else -1.0
	var p0 := _world(Vector2(-side * rect.size.x * 0.3, rect.end.y - 6.0))
	var p2 := _world(Vector2(0.0, rect.position.y + rect.size.y * 0.35))
	var p1 := p0 + Vector2(side * cs * 0.55, -cs * 0.12)
	var head := ease_io((t - 0.16) / 0.6)
	var tail := minf(ease_io((t - 0.5) / 0.5), 1.0) * head
	if head <= 0.01 or head - tail < 0.02:
		return
	var steps := 7
	var a := 1.0 - ease_io((t - 0.9) / 0.1)
	for i in steps:
		var u0 := lerpf(tail, head, float(i) / float(steps))
		var u1 := lerpf(tail, head, float(i + 1) / float(steps))
		var q0 := p0.lerp(p1, u0).lerp(p1.lerp(p2, u0), u0)
		var q1 := p0.lerp(p1, u1).lerp(p1.lerp(p2, u1), u1)
		var d := q1 - q0
		var ln := d.length()
		if ln < 0.5:
			continue
		var th := cs * 0.55 * lerpf(1.0, 0.6, float(i) / float(steps)) * (1.0 - 0.45 * ease_io((t - 0.6) / 0.4))
		draw_set_transform((q0 + q1) * 0.5, d.angle(), Vector2.ONE)
		var tx := end_tex if i == steps - 1 else mid_tex
		draw_texture_rect(tx, Rect2(-ln * 0.7, -th * 0.5, ln * 1.4, th), false, Color(1, 1, 1, a))
	draw_set_transform_matrix(Transform2D.IDENTITY)

## Zeichnet nur, was sich zerlegen lässt (entartete Vielecke am Anfang der Animation lassen sonst Fehler im Log).
func _safe_poly(pts: PackedVector2Array, col: Color) -> void:
	if pts.size() < 3 or Geometry2D.triangulate_polygon(pts).is_empty():
		return
	draw_colored_polygon(pts, col)

## Wird der Effekt mitten drin abgebrochen (`LevelAnimator.cancel()` räumt die Effekte weg), steht Inky wieder da.
func _exit_tree() -> void:
	if t < 1.0 and _player != null and is_instance_valid(_player):
		_player.show()
