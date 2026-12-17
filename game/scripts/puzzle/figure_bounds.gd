class_name FigureBounds
extends RefCounted

## Lauf S2, B3: Wo eine Figur WIRKLICH zu sehen ist. Gemessen wird nicht die
## Zelle, sondern der Teil des gerade gezeigten Bildes, der nicht durchsichtig
## ist (Pose, Skin, Spiegelung, Effekte wie die Wolke des Regen-Skins oder der
## Froschkopf). Die Schildchen über nassen Echos (MarkPlace) weichen daran aus.
## Reine Darstellung, rechnet nichts am Spiel.

## Ab dieser Deckkraft zählt ein Pixel als sichtbar.
const ALPHA := 0.12

## Sichtbarer Ausschnitt je Bild: "<Textur-ID>|<Region>" -> Rect2 in Pixeln des Bildes.
static var _used: Dictionary = {}
static var _images: Dictionary = {}

## Der Teil von `tex` (ein ganzes Bild oder ein AtlasTexture-Ausschnitt), der
## sichtbar ist, in Pixeln dieses Bildes. Leeres Bild: Rect2() mit Größe 0.
static func used_rect(tex: Texture2D) -> Rect2:
	if tex == null:
		return Rect2()
	var atlas: Texture2D = tex
	var region := Rect2(Vector2.ZERO, tex.get_size())
	if tex is AtlasTexture:
		atlas = (tex as AtlasTexture).atlas
		region = (tex as AtlasTexture).region
	if atlas == null:
		return Rect2()
	var key := "%d|%s" % [atlas.get_instance_id(), region]
	if _used.has(key):
		return _used[key]
	var out := _measure(atlas, region)
	_used[key] = out
	return out

static func _image_of(atlas: Texture2D) -> Image:
	var id := atlas.get_instance_id()
	if _images.has(id):
		return _images[id]
	var img := atlas.get_image()
	if img == null or img.is_empty() or img.get_size() != Vector2i(atlas.get_size()):
		img = null
		if atlas.resource_path != "" and FileAccess.file_exists(atlas.resource_path):
			img = Image.load_from_file(ProjectSettings.globalize_path(atlas.resource_path))
	if img != null and img.is_compressed():
		img.decompress()
	_images[id] = img
	return img

static func _measure(atlas: Texture2D, region: Rect2) -> Rect2:
	var img := _image_of(atlas)
	if img == null:
		return region.grow(-region.size.x * 0.2)   # kein Bild lesbar: die Mitte des Bildes
	var r := Rect2i(region).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var x0 := r.end.x
	var y0 := r.end.y
	var x1 := r.position.x - 1
	var y1 := r.position.y - 1
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if img.get_pixel(x, y).a >= ALPHA:
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
				y0 = mini(y0, y)
				y1 = maxi(y1, y)
	if x1 < x0:
		return Rect2()
	return Rect2(float(x0) - region.position.x, float(y0) - region.position.y,
		float(x1 - x0 + 1), float(y1 - y0 + 1))

## Rechteck um die vier Ecken von `r` unter `xf`.
static func bbox(xf: Transform2D, r: Rect2) -> Rect2:
	var a := xf * r.position
	var b := xf * Vector2(r.end.x, r.position.y)
	var c := xf * r.end
	var d := xf * Vector2(r.position.x, r.end.y)
	var lo := Vector2(minf(minf(a.x, b.x), minf(c.x, d.x)), minf(minf(a.y, b.y), minf(c.y, d.y)))
	var hi := Vector2(maxf(maxf(a.x, b.x), maxf(c.x, d.x)), maxf(maxf(a.y, b.y), maxf(c.y, d.y)))
	return Rect2(lo, hi - lo)

## Sichtbarer Teil eines Sprites im eigenen Raum des Sprites (Rect2() = nichts).
static func sprite_local(n: Node) -> Rect2:
	var tex: Texture2D = null
	var centered := true
	var off := Vector2.ZERO
	if n is AnimatedSprite2D:
		var a := n as AnimatedSprite2D
		if a.sprite_frames == null or not a.sprite_frames.has_animation(a.animation):
			return Rect2()
		tex = a.sprite_frames.get_frame_texture(a.animation, a.frame)
		centered = a.centered
		off = a.offset
	elif n is Sprite2D:
		var s := n as Sprite2D
		tex = s.texture
		centered = s.centered
		off = s.offset
		if s.region_enabled:
			return Rect2()   # nicht genutzt; lieber ungemessen als falsch
	if tex == null:
		return Rect2()
	var u := used_rect(tex)
	if u.size == Vector2.ZERO:
		return Rect2()
	var origin := off - (tex.get_size() * 0.5 if centered else Vector2.ZERO)
	return Rect2(origin + u.position, u.size)

## Sichtbarer Teil eines StripSprite (Streifen der Objekte, 144-px-Bilder).
static func strip_local(s: StripSprite) -> Rect2:
	# Lauf N7 E: Elemente mit gemaltem Bild messen am gemalten Bild (die alten Streifen liegen nicht mehr im Spiel)
	var nt := s.n7_tex()
	if nt != null:
		var u7 := used_rect(nt)
		if u7.size == Vector2.ZERO:
			return Rect2()
		var part: Array = s.n7_parts[0] if not s.n7_parts.is_empty() else [StripSprite.n7_rect(), ObjectArt.FULL]
		var tr: Rect2 = part[0]
		var src: Rect2 = part[1]
		var tw := float(nt.get_width())
		var th := float(nt.get_height())
		var k7 := Vector2(tr.size.x / (tw * src.size.x), tr.size.y / (th * src.size.y))
		return Rect2(tr.position + (u7.position - Vector2(tw * src.position.x, th * src.position.y)) * k7, u7.size * k7)
	var tex := ObjectArt.tex(s.strip)
	if tex == null or s.parts.is_empty():
		return Rect2()
	var fw := float(tex.get_width()) / float(ObjectArt.frames(s.strip))
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(fw * float(s.frame), 0.0, fw, float(tex.get_height()))
	var u := used_rect(at)
	if u.size == Vector2.ZERO:
		return Rect2()
	var target: Rect2 = s.parts[0][0]
	var k := Vector2(target.size.x / fw, target.size.y / float(tex.get_height()))
	return Rect2(target.position + u.position * k, u.size * k)

## Alle Rechtecke der SICHTBAREN Bilder unter `root` (es selbst und alle Kinder), jedes
## im Raum `to` (global -> Zielraum). Ein unsichtbarer Zweig zählt nicht.
static func collect(root: Node, to: Transform2D, out: Array[Rect2]) -> void:
	if root is CanvasItem and not (root as CanvasItem).visible:
		return
	if root is CanvasItem and (root as CanvasItem).modulate.a * (root as CanvasItem).self_modulate.a < 0.1:
		return
	if root is Node2D:
		var r := Rect2()
		if root is StripSprite:
			r = strip_local(root as StripSprite)
		else:
			r = sprite_local(root)
		if r.size != Vector2.ZERO:
			out.append(bbox(to * (root as Node2D).get_global_transform(), r))
	for c in root.get_children():
		collect(c, to, out)

## Inkys sichtbare Figur samt Effekten seines Skins im Raum `to`. Kleine, flüchtige
## Teile (fallende Tropfen vom Umhang, Funken) zählen nicht: Sie sind kein Hindernis
## und ließen das Schildchen sonst hin und her springen.
const MIN_FX_AREA := 900.0

static func inky(spr: AnimatedSprite2D, to: Transform2D) -> Rect2:
	var body: Array[Rect2] = []
	var r := sprite_local(spr)
	if r.size != Vector2.ZERO:
		body.append(bbox(to * spr.get_global_transform(), r))
	var fx: Array[Rect2] = []
	for c in spr.get_children():
		collect(c, to, fx)
	for f in fx:
		if f.get_area() >= MIN_FX_AREA:
			body.append(f)
	return _union(body)

static func _union(rs: Array[Rect2]) -> Rect2:
	if rs.is_empty():
		return Rect2()
	var u := rs[0]
	for i in range(1, rs.size()):
		u = u.merge(rs[i])
	return u

## Sichtbare Figur eines Echos (altes Echo, nasse Gestalt oder Skin-Bild) im Raum
## `to`; ohne Auflage und Schildchen.
static func echo(e: EchoSprite, to: Transform2D) -> Rect2:
	var rs: Array[Rect2] = []
	for n: Node in [e.old_art, e.wet_form, e.fig]:
		if n != null and (n as CanvasItem).visible:
			collect(n, to, rs)
			break
	return _union(rs)
