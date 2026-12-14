class_name ArcMask
extends RefCounted

## Lauf T8, B2/B3 (Runde 2): Masken der SICHTBAREN Pixel für die Ausweichbahnen (ShotArc).
## Eine Maske ist ein Dictionary {x0, n, top, bot}: n Spalten à STEP Pixel ab x0
## (relativ zum Ankerpunkt), je Spalte der oberste und der unterste sichtbare Pixel.
## Gemessen wird am echten Bild (Alpha >= FigureBounds.ALPHA), im Maßstab und in der
## Drehung, in der es gezeichnet wird. Reine Darstellung.

## Breite einer Spalte in Pixeln des Spiels.
const STEP := 3.0
## Schrittweite beim Einlesen der Bildpixel (2 = jeder zweite Pixel; bei Maßstab ~0,5 dicht genug).
const PIXEL_STRIDE := 2

static var _img: Dictionary = {}
static var _pts: Dictionary = {}
static var _cache: Dictionary = {}

static func new_mask(x0: float, n: int) -> Dictionary:
	var top := PackedFloat32Array()
	top.resize(n)
	top.fill(INF)
	var bot := PackedFloat32Array()
	bot.resize(n)
	bot.fill(-INF)
	return {"x0": x0, "n": n, "top": top, "bot": bot}

## Eine Spalte voll: Kasten oder ganze Zelle.
static func box(x0: float, x1: float, y0: float, y1: float) -> Dictionary:
	var n := int(ceil((x1 - x0) / STEP))
	var top := PackedFloat32Array()
	top.resize(n)
	top.fill(y0)
	var bot := PackedFloat32Array()
	bot.resize(n)
	bot.fill(y1)
	return {"x0": x0, "n": n, "top": top, "bot": bot}

static func is_empty(m: Dictionary) -> bool:
	for v in (m["top"] as PackedFloat32Array):
		if v != INF:
			return false
	return true

## Zeilen und Spalten sichtbarer Pixel von `tex` (ein Bild oder ein Atlas-Ausschnitt), in Pixeln ab
## der linken oberen Ecke des Bildes, Mitte des Pixels. Einmal je Bild.
static func visible_points(tex: Texture2D) -> PackedVector2Array:
	var atlas: Texture2D = tex
	var region := Rect2i(Vector2i.ZERO, Vector2i(tex.get_size()))
	if tex is AtlasTexture:
		atlas = (tex as AtlasTexture).atlas
		region = Rect2i((tex as AtlasTexture).region)
	var key := "%d|%s" % [atlas.get_instance_id(), region]
	if _pts.has(key):
		return _pts[key]
	var out := PackedVector2Array()
	var d := _data(atlas)
	if not d.is_empty():
		var w: int = d[0]
		var h: int = d[1]
		var bytes: PackedByteArray = d[2]
		var lim := int(FigureBounds.ALPHA * 255.0)
		var r := region.intersection(Rect2i(0, 0, w, h))
		var y := r.position.y
		while y < r.end.y:
			var x := r.position.x
			while x < r.end.x:
				if bytes[(y * w + x) * 4 + 3] >= lim:
					out.append(Vector2(float(x - region.position.x) + 0.5, float(y - region.position.y) + 0.5))
				x += PIXEL_STRIDE
			y += PIXEL_STRIDE
	_pts[key] = out
	return out

static func _data(atlas: Texture2D) -> Array:
	var id := atlas.get_instance_id()
	if _img.has(id):
		return _img[id]
	var out: Array = []
	var img: Image = FigureBounds._image_of(atlas)
	if img != null and not img.is_empty():
		var c := img.duplicate() as Image
		if c.is_compressed():
			c.decompress()
		if c.get_format() != Image.FORMAT_RGBA8:
			c.convert(Image.FORMAT_RGBA8)
		out = [c.get_width(), c.get_height(), c.get_data()]
	_img[id] = out
	return out

## Die Punkte `pts` unter `xf` in die Maske einzeichnen. `half`: halbe Pixelgröße im Spiel.
static func add_points(m: Dictionary, pts: PackedVector2Array, xf: Transform2D, half: float) -> void:
	var x0: float = m["x0"]
	var n: int = m["n"]
	var top: PackedFloat32Array = m["top"]
	var bot: PackedFloat32Array = m["bot"]
	for p in pts:
		var w := xf * p
		var k := int(floor((w.x - x0) / STEP))
		if k < 0 or k >= n:
			continue
		if w.y - half < top[k]:
			top[k] = w.y - half
		if w.y + half > bot[k]:
			bot[k] = w.y + half
	m["top"] = top
	m["bot"] = bot

## Vereinigung (Spalte für Spalte) zweier Masken mit gleichem x0 und n.
static func union(a: Dictionary, b: Dictionary) -> Dictionary:
	var m := new_mask(a["x0"], a["n"])
	var ta: PackedFloat32Array = a["top"]
	var tb: PackedFloat32Array = b["top"]
	var ba: PackedFloat32Array = a["bot"]
	var bb: PackedFloat32Array = b["bot"]
	var t: PackedFloat32Array = m["top"]
	var bo: PackedFloat32Array = m["bot"]
	for k in int(a["n"]):
		t[k] = minf(ta[k], tb[k])
		bo[k] = maxf(ba[k], bb[k])
	m["top"] = t
	m["bot"] = bo
	return m

## Maske einer Bildfolge (Frames `tex`) mit der Abbildung `xf` (Pixel im Bild -> Ankerraum).
static func of_textures(texs: Array, x0: float, n: int, xf: Transform2D, half: float) -> Dictionary:
	var m := new_mask(x0, n)
	for t: Texture2D in texs:
		add_points(m, visible_points(t), xf, half)
	return m

## Streifen der Objekte (144 px je Bild, Zelle 72 px): Vereinigung aller Bilder, in der Zelle
## ab der linken oberen Ecke, um die Zellmitte um `angle` gedreht (Stacheln an Decke und Wand).
static func strip_in_cell(strips: Array, angle: float) -> Dictionary:
	var key := "strip|%s|%.3f" % [strips, angle]
	if _cache.has(key):
		return _cache[key]
	var cs := PuzzleGrid.CELL_SIZE
	var m := new_mask(0.0, int(ceil(cs / STEP)))
	for strip: String in strips:
		var tex := ObjectArt.tex(strip)
		if tex == null:
			continue
		var fn := ObjectArt.frames(strip)
		var fw := float(tex.get_width()) / float(fn)
		var k := cs / fw
		var xf := Transform2D(angle, Vector2(cs, cs) * 0.5) * Transform2D(Vector2(k, 0), Vector2(0, k), Vector2(-cs, -cs) * 0.5)
		for f in fn:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(fw * float(f), 0.0, fw, float(tex.get_height()))
			add_points(m, visible_points(at), xf, 0.5 * k * float(PIXEL_STRIDE))
	if is_empty(m):
		m = box(0.0, cs, 0.0, cs)
	_cache[key] = m
	return m

static func full_cell() -> Dictionary:
	if not _cache.has("full"):
		var cs := PuzzleGrid.CELL_SIZE
		_cache["full"] = box(0.0, cs, 0.0, cs)
	return _cache["full"]

## Bilder einer Figur-Animation, je Bild eine Maske um die Position des Nodes. Gespiegelt
## wird, wenn `scale.x` negativ ist. Ergebnis: Array von Masken, [] ohne die Animation.
static func figure_frames(spr: AnimatedSprite2D, anim: StringName, mirrored: bool,
		pos: Vector2 = Vector2(INF, INF)) -> Array:
	var sf := spr.sprite_frames
	if sf == null or not sf.has_animation(anim):
		return []
	var at_pos := spr.position if pos.x == INF else pos
	var key := "fig|%d|%s|%s|%s|%s|%s" % [sf.get_instance_id(), anim, mirrored, spr.scale, spr.offset, at_pos]
	if _cache.has(key):
		return _cache[key]
	var out: Array = []
	var sx := absf(spr.scale.x) * (-1.0 if mirrored else 1.0)
	var sy := absf(spr.scale.y)
	for i in sf.get_frame_count(anim):
		var tex := sf.get_frame_texture(anim, i)
		var c := tex.get_size() * 0.5
		var org := at_pos + Vector2(sx, sy) * (spr.offset - c)
		var xf := Transform2D(Vector2(sx, 0), Vector2(0, sy), org)
		out.append(of_textures([tex], -64.0, int(128.0 / STEP), xf, 0.5 * sy * float(PIXEL_STRIDE)))
	_cache[key] = out
	return out

## Das Geschoss (ink_shot, alle Bilder vereinigt) in Richtung `dir`, nach EchoSprite/ShotFx
## gezeichnet: Maßstab art_scale * SHOT_SCALE, gedreht in Flugrichtung, bei Richtung nach links
## vertikal gespiegelt. Auf 15-Grad-Stufen gerundet (`angle_bin`).
static func shot(dir: Vector2) -> Dictionary:
	return shot_in(shot_table(), dir)

## Die Tabelle der Geschoss-Masken des Skins (eine Suche je Plan statt je Probe).
static func shot_table() -> Dictionary:
	var id := str(Skins.current()["id"])
	if not _shots.has(id):
		_shots[id] = {}
	return _shots[id]

static func shot_in(tbl: Dictionary, dir: Vector2) -> Dictionary:
	var bin := roundi(dir.angle() / (PI / 12.0))
	var flip := dir.x < 0.0
	var key := bin * 2 + (1 if flip else 0)
	if tbl.has(key):
		return tbl[key]
	var m := _build_shot(bin, flip)
	tbl[key] = m
	return m

static var _shots: Dictionary = {}

static func _build_shot(bin: int, flip: bool) -> Dictionary:
	var sf := EchoSprite.frames()
	var sc := EchoSprite.art_scale() * LevelAnimator.SHOT_SCALE
	var m := new_mask(-24.0, int(48.0 / STEP))
	var fy := -sc if flip else sc
	var xf := Transform2D(float(bin) * (PI / 12.0), Vector2.ZERO) * Transform2D(Vector2(sc, 0), Vector2(0, fy), Vector2.ZERO)
	for i in sf.get_frame_count(EchoSprite.A_SHOT):
		var tex := sf.get_frame_texture(EchoSprite.A_SHOT, i)
		var c := tex.get_size() * 0.5
		var shifted := Transform2D(Vector2(1, 0), Vector2(0, 1), -c)
		add_points(m, visible_points(tex), xf * shifted, 0.5 * sc * float(PIXEL_STRIDE))
	return m

# ---------------------------------------------------------------- Pixel (Diagnose)

## Sichtbare Pixel der Figur im Bild `i` der Animation, im Raum des Nodes (für Zählungen, nicht fürs Planen).
static func figure_pixels(spr: AnimatedSprite2D, anim: StringName, mirrored: bool, i: int,
		pos: Vector2) -> PackedVector2Array:
	var sf := spr.sprite_frames
	var tex := sf.get_frame_texture(anim, i)
	var sx := absf(spr.scale.x) * (-1.0 if mirrored else 1.0)
	var sy := absf(spr.scale.y)
	var org := pos + Vector2(sx, sy) * (spr.offset - tex.get_size() * 0.5)
	var xf := Transform2D(Vector2(sx, 0), Vector2(0, sy), org)
	var out := PackedVector2Array()
	for p in visible_points(tex):
		out.append(xf * p)
	return out

## Fläche, die ein Punkt von `figure_pixels` / `shot_pixels` vertritt (px²).
static func figure_cell_area(spr: AnimatedSprite2D) -> float:
	var s := absf(spr.scale.x) * float(PIXEL_STRIDE)
	return s * absf(spr.scale.y) * float(PIXEL_STRIDE)

## Die Pixel des Geschosses in Richtung `dir` (alle Bilder vereinigt, ein Punkt je sichtbarem Pixel).
static func shot_pixels(dir: Vector2) -> PackedVector2Array:
	var bin := roundi(dir.angle() / (PI / 12.0))
	var flip := dir.x < 0.0
	var sf := EchoSprite.frames()
	var sc := EchoSprite.art_scale() * LevelAnimator.SHOT_SCALE
	var fy := -sc if flip else sc
	var xf := Transform2D(float(bin) * (PI / 12.0), Vector2.ZERO) * Transform2D(Vector2(sc, 0), Vector2(0, fy), Vector2.ZERO)
	var seen: Dictionary = {}
	var out := PackedVector2Array()
	for i in sf.get_frame_count(EchoSprite.A_SHOT):
		var tex := sf.get_frame_texture(EchoSprite.A_SHOT, i)
		var c := tex.get_size() * 0.5
		for p in visible_points(tex):
			var w := xf * (p - c)
			var key := Vector2i(roundi(w.x), roundi(w.y))
			if not seen.has(key):
				seen[key] = true
				out.append(w)
	return out

static func shot_cell_area() -> float:
	var sc := EchoSprite.art_scale() * LevelAnimator.SHOT_SCALE
	return sc * sc * float(PIXEL_STRIDE * PIXEL_STRIDE)

## Die sichtbaren Pixel der Gefahr in ihrer Zelle als {Vector2i: true} (ein Pixel des Spiels je Eintrag).
static func strip_pixels(strips: Array, angle: float) -> Dictionary:
	var key := "pix|%s|%.3f" % [strips, angle]
	if _cache.has(key):
		return _cache[key]
	var cs := PuzzleGrid.CELL_SIZE
	var out: Dictionary = {}
	for strip: String in strips:
		var tex := ObjectArt.tex(strip)
		if tex == null:
			continue
		var fn := ObjectArt.frames(strip)
		var fw := float(tex.get_width()) / float(fn)
		var k := cs / fw
		var xf := Transform2D(angle, Vector2(cs, cs) * 0.5) * Transform2D(Vector2(k, 0), Vector2(0, k), Vector2(-cs, -cs) * 0.5)
		for f in fn:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(fw * float(f), 0.0, fw, float(tex.get_height()))
			for p in visible_points(at):
				var w := xf * p
				out[Vector2i(floori(w.x), floori(w.y))] = true
	_cache[key] = out
	return out
