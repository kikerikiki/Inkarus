class_name InkyTraits
extends Node2D

## Lauf T6, B2: Inkys Merkmale je Welt, eine Ebene über dem Skin. Hängt als Kind
## an Inkys AnimatedSprite2D (Level, Karte, Skin-Auswahl) und erbt damit Lage,
## Spiegelung, Blässe und Ausblenden. Bilder: textures/player/traits/, Maße und
## Anker: data/inky_traits.json (meta.json der Regie).
##
##   Welt 1  starke Blässe beim Werfen (puzzle_level.gd, Lauf T6 A3; hier nichts)
##   Welt 2  angesengter Umhang (Shader inky_trait, mode 1, eine zweite
##           Inky-Ebene), `w2_spritzer` bei jedem Schritt (LevelFx.on_step)
##   Welt 3  `w3_klebestreifen`: Bild 0 ab Level 1, Bild 1 ab Level 7
##   Welt 4  `traene_inky`, nasser Umhang (Shader inky_trait, mode 2),
##           `w4_tropfen` alle 1 bis 2 s vom Saum
##   Welt 5  `traene_inky`, weicher Rand von 1,5 px (Shader inky_soft auf Inky)
##
## Die Träne erscheint mit der Bildfolge am Ende von Welt 3 (`has_tear`) und
## bleibt danach in jedem Menü (Karte, Skin-Auswahl, Levelauswahl): Dort trägt
## Inky nur sie. Im Spiel trägt er sie ab Welt 4 (der Rest von Welt 3 ist vor
## der Bildfolge). Alle Merkmale folgen der Skin-Farbe, außer Träne und
## Klebestreifen. „Bewegung reduzieren“: keine Schleife (Träne steht auf Bild 1),
## keine Spritzer, keine Tropfen.
##
## Lage der Träne: `data/inky_eye.json` (tools/dev/make_inky_eye.py) nennt für
## jedes Bild jeder Animation die Mitte des Auges in Bildpixeln. Die Spitze der
## Träne sitzt direkt unter dem Augenrand; die Ebene folgt dem Auge in jedem
## Bild (Laufen, Springen, Fallen ...) und spiegelt mit Inky. Wo das Auge nicht
## zu sehen ist (am Boden liegend im Tod, Bruchstück beim Landen), ist sie weg.

const EYE_FILE := "res://data/inky_eye.json"
const META_FILE := "res://data/inky_traits.json"
const TEX := "res://textures/player/traits/%s.png"
const SHADER := "res://shaders/inky_trait.gdshader"
const SOFT_SHADER := "res://shaders/inky_soft.gdshader"
## Höhe der Figur in den Bildern der 144-px-Streifen (0,8 Zelle).
const ART_HEIGHT := 115.2
const TEAR_WORLD := 4
const TAPE_FROM_LEVEL := 7
## Der Klebestreifen sitzt etwa auf 55 % der Bildhöhe, leicht hinter der Mitte.
const TAPE_AT := Vector2(0.45, 0.58)
## Saum des Umhangs (Bildanteile), von dem die Tropfen fallen.
const HEM_Y := 0.86
const HEM_X := Vector2(0.40, 0.62)
const DROP_EVERY := Vector2(1.0, 2.0)

static var _eye: Dictionary = {}
static var _meta: Dictionary = {}
static var _mats: Dictionary = {}

var spr: AnimatedSprite2D
var world := 0
var level := 0
var tear: AnimatedSprite2D
var tape: Sprite2D
var overlay: AnimatedSprite2D
var _frame_w := 96.0
var _frame_h := 96.0
var _next_drop := 1.0
var _src_anim := ""
var _src_frame := -1
var _rng := RandomNumberGenerator.new()

# ---------------------------------------------------------------- Daten

static func meta(name: String) -> Dictionary:
	if _meta.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(META_FILE))
		if parsed is Dictionary:
			_meta = parsed
	return _meta.get(name, {})

static func eye_table() -> Dictionary:
	if _eye.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(EYE_FILE))
		if parsed is Dictionary:
			_eye = parsed
	return _eye

## Das Auge im Bild `frame` der Animation `anim` des Sprites (Bildpixel), oder
## Vector3.INF, wenn es dort nicht zu sehen ist. z = Radius.
static func eye_at(anim: String, frame: int) -> Vector3:
	var arr: Array = eye_table().get(anim, [])
	if frame < 0 or frame >= arr.size() or arr[frame] == null:
		return Vector3.INF
	var e: Array = arr[frame]
	return Vector3(float(e[0]), float(e[1]), float(e[2]))

## Index im Quellstreifen (SpriteFrames überspringt beschädigte Bilder).
static func source_frame(anim: String, frame: int) -> int:
	var src := frame
	var skip: Array = InkySprite.SKIP_FRAMES.get(anim, [])
	for s: int in skip:
		if src >= s:
			src += 1
	return src

## Hat Inky die Träne? Mit der Bildfolge am Ende von Welt 3 (oder wenn Welt 3
## schon durch ist, etwa in einem Spielstand aus der Zeit davor).
static func has_tear() -> bool:
	return Story.seen("welt3") or LevelCatalog.boss_of(3) != "" and GameState.is_solved(LevelCatalog.boss_of(3))

## Trägt Inky in dieser Welt die Träne (im Spiel)? Welt 4 und 5.
static func tear_in_world(w: int) -> bool:
	return w >= TEAR_WORLD

static func tape_frame(level_number: int) -> int:
	return 1 if level_number >= TAPE_FROM_LEVEL else 0

static func _strip(name: String) -> SpriteFrames:
	var info := meta(name)
	var tex := load(TEX % name) as Texture2D
	var n := int(info.get("frames", 1))
	var fw := tex.get_width() / n
	var sf := SpriteFrames.new()
	sf.add_animation("a")
	sf.set_animation_speed("a", float(info.get("fps", 5)))
	sf.set_animation_loop("a", bool(info.get("loop", false)))
	for i in n:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * fw, 0, fw, tex.get_height())
		sf.add_frame("a", at)
	return sf

## Weicher Rand (Welt 5): Material für Inky selbst, eines je Skin.
static func soft_material(skin_id: String) -> ShaderMaterial:
	if not _mats.has(skin_id):
		var m := ShaderMaterial.new()
		m.shader = load(SOFT_SHADER)
		m.set_shader_parameter("ink", Skins.color_of(skin_id))
		m.set_shader_parameter("tint", 0.0 if Skins.is_style(skin_id) else 1.0)
		m.set_shader_parameter("soft", 1.5)
		_mats[skin_id] = m
	return _mats[skin_id]

# ---------------------------------------------------------------- Anbau

## Im Level: Merkmale der Welt `p_world`, Level Nummer `p_level`.
static func attach(p_spr: AnimatedSprite2D, p_world: int, p_level: int) -> InkyTraits:
	return _attach(p_spr, p_world, p_level, false)

## In Menüs (Karte, Skin-Auswahl, Levelauswahl): nur die Träne, sobald sie da ist.
static func attach_menu(p_spr: AnimatedSprite2D) -> InkyTraits:
	return _attach(p_spr, 0, 0, true)

static func _attach(p_spr: AnimatedSprite2D, p_world: int, p_level: int, menu: bool) -> InkyTraits:
	var t := InkyTraits.new()
	t.name = "Merkmale"
	t.spr = p_spr
	t.world = p_world
	t.level = p_level
	t.setup(menu)
	p_spr.add_child(t)
	return t

func setup(menu: bool) -> void:
	var skin_id := str(Skins.current()["id"])
	var sf := spr.sprite_frames
	var tex0 := sf.get_frame_texture("idle", 0) if sf != null and sf.has_animation("idle") else null
	if tex0 is AtlasTexture:
		_frame_w = (tex0 as AtlasTexture).region.size.x
		_frame_h = (tex0 as AtlasTexture).region.size.y
	elif tex0 != null:
		_frame_w = float(tex0.get_width())
		_frame_h = float(tex0.get_height())
	# Das Merkmal ist 144-px-Grafik: in die Bilder der Figur umgerechnet.
	var char_h := _frame_h * (81.0 / 96.0)
	var k := char_h / ART_HEIGHT
	if not menu and world == 5:
		spr.material = soft_material(skin_id)
	if not menu and (world == 2 or world == 4):
		overlay = AnimatedSprite2D.new()
		overlay.name = "Ebene"
		overlay.sprite_frames = spr.sprite_frames
		overlay.texture_filter = spr.texture_filter
		var m := ShaderMaterial.new()
		m.shader = load(SHADER)
		m.set_shader_parameter("mode", 1 if world == 2 else 2)
		m.set_shader_parameter("ink", Skins.color_of(skin_id))
		m.set_shader_parameter("frame_h", _frame_h)
		m.set_shader_parameter("y_top", spr.offset.y - _frame_h * 0.5)
		m.set_shader_parameter("fig_top", 1.0 - 81.0 / 96.0 * _frame_h / _frame_h)
		overlay.material = m
		add_child(overlay)
	if not menu and world == 3:
		tape = Sprite2D.new()
		tape.name = "Klebestreifen"
		var tt := load(TEX % "w3_klebestreifen") as Texture2D
		var n := int(meta("w3_klebestreifen").get("frames", 2))
		var at := AtlasTexture.new()
		at.atlas = tt
		var fw := tt.get_width() / n
		at.region = Rect2(tape_frame(level) * fw, 0, fw, tt.get_height())
		tape.texture = at
		tape.scale = Vector2(k, k)
		tape.position = spr.offset + (TAPE_AT - Vector2(0.5, 0.5)) * Vector2(_frame_w, _frame_h)
		add_child(tape)
	if (menu and has_tear()) or (not menu and tear_in_world(world)):
		tear = AnimatedSprite2D.new()
		tear.name = "Traene"
		tear.sprite_frames = _strip("traene_inky")
		tear.animation = "a"
		tear.centered = false
		# Das Bild ist 48 x 64; die Spitze der Träne liegt bei (23,5 | 26).
		tear.offset = -Vector2(23.5, 26.0)
		tear.scale = Vector2(k, k)
		tear.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		tear.z_index = 1
		add_child(tear)
		tear.play("a")
	_rng.randomize()
	_next_drop = _rng.randf_range(DROP_EVERY.x, DROP_EVERY.y)
	set_process(true)

func _process(delta: float) -> void:
	if spr == null or spr.sprite_frames == null:
		return
	var reduced := ObjectArt.reduced()
	if overlay != null:
		if overlay.animation != spr.animation:
			overlay.animation = spr.animation
		if overlay.frame != spr.frame:
			overlay.frame = spr.frame
		overlay.offset = spr.offset
		overlay.centered = spr.centered
	if tear != null:
		var src := source_frame(str(spr.animation), spr.frame)
		var e := eye_at(str(spr.animation), src)
		tear.visible = e != Vector3.INF
		if tear.visible:
			var eye := Vector2(e.x, e.y) - Vector2(_frame_w, _frame_h) * 0.5 + spr.offset
			tear.position = eye + Vector2(0.0, e.z + 1.0)
		if reduced:
			tear.stop()
			tear.frame = 0
		elif not tear.is_playing():
			tear.play("a")
	if world == 4 and not reduced and spr.visible and spr.modulate.a > 0.05:
		_next_drop -= delta
		if _next_drop <= 0.0:
			_next_drop = _rng.randf_range(DROP_EVERY.x, DROP_EVERY.y)
			_drop()

## Ein Tropfen löst sich vom Saum des Umhangs (`w4_tropfen`, einmal, 4 Bilder).
func _drop() -> void:
	var d := AnimatedSprite2D.new()
	d.name = "Tropfen"
	d.sprite_frames = _strip("w4_tropfen")
	d.animation = "a"
	d.centered = false
	d.offset = -Vector2(12.0, 0.0)
	var k := (_frame_h * (81.0 / 96.0)) / ART_HEIGHT
	d.scale = Vector2(k, k)
	d.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var fx := _rng.randf_range(HEM_X.x, HEM_X.y)
	d.position = spr.offset + (Vector2(fx, HEM_Y) - Vector2(0.5, 0.5)) * Vector2(_frame_w, _frame_h)
	d.animation_finished.connect(d.queue_free)
	add_child(d)
	d.play("a")

# ---------------------------------------------------------------- Vorschaubilder

static var _preview_eye: Dictionary = {}
static var _tear_tex: Texture2D

## Auge im Vorschaubild eines Skins (320 x 320): [x, y, Radius, Vorschaupixel je
## Bildpixel]; data/inky_eye_preview.json.
static func preview_eye(skin_id: String) -> Array:
	if _preview_eye.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/inky_eye_preview.json"))
		if parsed is Dictionary:
			_preview_eye = parsed
	return _preview_eye.get(skin_id, [])

## Die Träne auf dem Vorschaubild `skin_id`, das in `rect` gezeichnet ist
## (Skin-Auswahl). Die Spitze sitzt unter dem Augenrand wie im Spiel; die
## Schleife läuft mit der Uhr (bei „Bewegung reduzieren“ steht Bild 1).
static func draw_on_preview(ci: CanvasItem, skin_id: String, rect: Rect2) -> void:
	var e := preview_eye(skin_id)
	if e.is_empty():
		return
	var k := rect.size.x / 320.0
	var per_frame_px := float(e[3]) * k                 # Bildschirmpixel je Bildpixel der Figur
	var art := per_frame_px * (81.0 / ART_HEIGHT)       # je Pixel der 144-px-Grafik
	var tip := rect.position + Vector2(float(e[0]), float(e[1]) + float(e[2]) + 1.0 * float(e[3])) * k
	if _tear_tex == null:
		_tear_tex = load(TEX % "traene_inky") as Texture2D   # draw hält keine Referenz
	var tex := _tear_tex
	var info := meta("traene_inky")
	var n := int(info.get("frames", 4))
	var i := 0 if ObjectArt.reduced() else int(Time.get_ticks_msec() / 1000.0 * float(info.get("fps", 5))) % n
	var fw := float(tex.get_width()) / float(n)
	ci.draw_texture_rect_region(tex, Rect2(tip - Vector2(23.5, 26.0) * art, Vector2(fw, tex.get_height()) * art),
		Rect2(fw * float(i), 0.0, fw, tex.get_height()))

# ---------------------------------------------------------------- Spritzer (Welt 2)

## `w2_spritzer` am Fußpunkt von `foot` (Weltpunkt), einmal. Der Streifen ist
## ein 144-px-Bild (fünf Bilder, 20 fps), Anker unten Mitte; in der Farbe des
## Skins.
static func splash(parent: Node2D, foot: Vector2) -> Node2D:
	var s := Splash.new()
	s.name = "W2Spritzer"
	s.texture = load(TEX % "w2_spritzer") as Texture2D
	var info := meta("w2_spritzer")
	s.hframes = int(info.get("frames", 5))
	s.fps = float(info.get("fps", 20))
	s.centered = false
	s.offset = -Vector2(72.0, 143.0)
	s.scale = Vector2(0.5, 0.5)
	s.position = foot
	s.material = Skins.ink_material()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(s)
	return s

class Splash:
	extends Sprite2D
	var fps := 20.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta * fps
		if int(_t) >= hframes:
			set_process(false)
			queue_free()
		else:
			frame = int(_t)
