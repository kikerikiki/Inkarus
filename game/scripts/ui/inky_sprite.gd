class_name InkySprite
extends RefCounted

## Baut Inky als AnimatedSprite2D für Menüs (Karte, Skin-Auswahl) aus den
## Strips des gewählten Skins — in dessen Farbe. Die Level-Szene hat ihren
## eigenen Aufbau (dort hängt die Idle-Rückkehr an der Szene).

## Beschädigte Bilder der Vorlage, die übersprungen werden. land 0 zeigt nur
## ein Fragment am oberen Rand (docs/ART_INVENTORY.md, „Fehlt“).
const SKIP_FRAMES := {"land": [0]}

## `height`: Höhe der FIGUR in Pixeln. `skin_id` leer = gewählter Skin.
## `large_dir`: Ordner mit denselben Strips in höherer Auflösung (Titelscreen);
## gilt nur, solange der Skin keine eigene Form (`anim_dir`) mitbringt.
static func build(height: float, skin_id: String = "", large_dir: String = "") -> AnimatedSprite2D:
	var spr := AnimatedSprite2D.new()
	var skin: Dictionary = Skins.current() if skin_id == "" else Skins.get_skin(skin_id)
	var dir := str(skin.get("anim_dir", Skins.DEFAULT_ANIM_DIR))
	if large_dir != "" and not skin.has("anim_dir"):
		dir = large_dir
	var meta := read_meta(dir)
	var frame_h := float(meta.get("frame_h", 0))
	var char_h := float(meta.get("char_h", frame_h))
	if frame_h > 0.0:
		spr.sprite_frames = SpriteFrames.new()
		add_strips(spr.sprite_frames, dir, meta)
	if frame_h == 0.0 or not spr.sprite_frames.has_animation("idle"):
		var sf2 := SpriteFrames.new()
		sf2.add_animation("idle")
		var ptex := load("res://textures/player/inky_idle.png") as Texture2D
		sf2.add_frame("idle", ptex)
		spr.sprite_frames = sf2
		frame_h = float(ptex.get_height()) if ptex != null else height
	if char_h <= 0.0:
		char_h = frame_h
	var sc := height / char_h
	spr.scale = Vector2(sc, sc)
	# Füße stehen auf dem Ursprung des Sprites
	spr.offset = Vector2(0, -frame_h * 0.5)
	dress(spr, str(skin["id"]))
	spr.play("idle")
	return spr

static func read_meta(dir: String) -> Dictionary:
	var f := FileAccess.open(dir + "/meta.json", FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}

## Fügt alle Strips aus `dir` (Maße: `meta`) als Animationen hinzu, die `sf`
## noch nicht hat. Rückgabe: ihre Namen.
static func add_strips(sf: SpriteFrames, dir: String, meta: Dictionary) -> Array[StringName]:
	var added: Array[StringName] = []
	var fw := int(meta["frame_w"])
	var fh := int(meta["frame_h"])
	for anim_name: String in (meta["anims"] as Dictionary):
		if sf.has_animation(anim_name):
			continue
		var info: Dictionary = meta["anims"][anim_name]
		var tex := load("%s/%s.png" % [dir, anim_name]) as Texture2D
		if tex == null:
			continue
		added.append(StringName(anim_name))
		sf.add_animation(anim_name)
		sf.set_animation_speed(anim_name, float(info["fps"]))
		sf.set_animation_loop(anim_name, bool(info["loop"]))
		for i in int(info["frames"]):
			if SKIP_FRAMES.get(anim_name, []).has(i):
				continue
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * fw, 0, fw, fh)
			sf.add_frame(anim_name, at)
	return added

## Material und Filter des Skins. `ink_anims`: Animationen, die der Skin nicht
## selbst mitbringt (Wurf, Einsaugen); sie kommen aus den Standard-Strips und
## tragen das Tintenmaterial, alle anderen das des Skins. Hängt am Wechsel der
## Animation, damit kein Abbruch ein falsches Material stehen lässt.
static func dress(spr: AnimatedSprite2D, skin_id: String, ink_anims: Array[StringName] = []) -> void:
	_apply_look(spr, skin_id, ink_anims)
	if not ink_anims.is_empty():
		spr.animation_changed.connect(_apply_look.bind(spr, skin_id, ink_anims))

static func _apply_look(spr: AnimatedSprite2D, skin_id: String, ink_anims: Array[StringName]) -> void:
	var ink := ink_anims.has(spr.animation)
	spr.material = Skins.material_for(skin_id) if ink else Skins.body_material(skin_id)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE if ink else Skins.body_filter(skin_id)

## Blickrichtung der Quellgrafik: Alle Strips (idle, run, jump, fall, land,
## death) zeigen Inky nach RECHTS — Auge, Kapuzenspitze und Füße weisen nach
## rechts. Die EINE Stelle, an der das steht: Level, Karte und Menüs rechnen
## nur über `face`/`facing_of`. (Bis Runde 6 stand hier „schaut nach links“,
## und Inky lief rückwärts.) tools/dev/facing_test.gd misst die Richtung an den Pixeln
## des Strips nach.
const ART_FACING := 1

## Vorzeichen für scale.x, damit die Figur in Richtung `dir` (+1 rechts,
## -1 links) schaut.
static func scale_sign(dir: int) -> float:
	return float(dir * ART_FACING)

static func face(spr: AnimatedSprite2D, dir: int) -> void:
	if dir != 0:
		spr.scale.x = absf(spr.scale.x) * scale_sign(dir)

## Wohin die Figur gerade sichtbar schaut (+1 rechts, -1 links), abgelesen
## an der tatsächlichen Spiegelung des Sprites.
static func facing_of(spr: AnimatedSprite2D) -> int:
	var sx := -1 if spr.scale.x < 0.0 else 1
	if spr.flip_h:
		sx = -sx
	return sx * ART_FACING

static func play(spr: AnimatedSprite2D, anim: String) -> void:
	if spr.sprite_frames.has_animation(anim) and spr.animation != anim:
		spr.play(anim)
