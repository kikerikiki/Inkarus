class_name InkySprite
extends RefCounted

## Baut Inky als AnimatedSprite2D für Menüs (Karte, Skin-Auswahl, Titel) aus den
## Strips (textures/player/anim), im Skin (Shader shaders/skins/<id>.gdshader).
## Die Level-Szene hat ihren eigenen Aufbau (dort hängt die Idle-Rückkehr an der
## Szene), benutzt aber dress() und SkinFx.attach genauso.

## Beschädigte Bilder der Vorlage, die übersprungen werden. land 0 zeigt nur
## ein Fragment am oberen Rand (docs/ART_INVENTORY.md, „Fehlt“).
const SKIP_FRAMES := {"land": [0]}

## `height`: Höhe der FIGUR in Pixeln. `skin_id` leer = gewählter Skin.
## Lauf N6: Skins mit eigenen Streifen (Neun Leben) laden sie hier, und nur hier (Skins.strips_dir).
## `large_dir`: Ordner mit denselben Strips in höherer Auflösung (Titelscreen);
## der große Inky hat weder Träne noch Effekte (der Skin-Shader arbeitet in
## Pixeln des 96er-Bilds und passt sich der Auflösung an).
## Den Standbild-Inky samt Effekten in beliebigem Skin liefert InkyStill.
static func build(height: float, skin_id: String = "", large_dir: String = "") -> AnimatedSprite2D:
	var spr := AnimatedSprite2D.new()
	var skin: Dictionary = Skins.current() if skin_id == "" else Skins.get_skin(skin_id)
	var meta: Dictionary
	if large_dir != "":
		meta = read_meta(large_dir)
		if float(meta.get("frame_h", 0)) > 0.0:
			spr.sprite_frames = SpriteFrames.new()
			add_strips(spr.sprite_frames, large_dir, meta)
	else:
		spr.sprite_frames = SpriteFrames.new()
		meta = fill_frames(spr.sprite_frames, str(skin["id"]))
	spr.set_meta("pad", int(meta.get("pad", 0)))
	var frame_h := float(meta.get("frame_h", 0))
	var char_h := float(meta.get("char_h", frame_h))
	if frame_h == 0.0 or spr.sprite_frames == null or not spr.sprite_frames.has_animation("idle"):
		var sf2 := SpriteFrames.new()
		sf2.add_animation("idle")
		var ptex := load("res://textures/player/inky_idle.png") as Texture2D
		sf2.add_frame("idle", ptex)
		spr.sprite_frames = sf2
		frame_h = float(ptex.get_height()) if ptex != null else height
	if char_h <= 0.0:
		char_h = frame_h
	var sc := height / char_h
	if large_dir == "":
		sc *= Skins.height_k(str(skin["id"]))   # Lauf N12 (A5): Alter Gefährte ist kleiner gezeichnet
	spr.scale = Vector2(sc, sc)
	# Füße stehen auf dem Ursprung des Sprites
	spr.offset = Vector2(0, -frame_h * 0.5)
	dress(spr, str(skin["id"]))
	spr.play("idle")
	# Lauf T6, B2: die Träne (ab der Bildfolge am Ende von Welt 3) in jedem Menü.
	# Der große Inky des Titelbilds (large_dir) bleibt, wie er ist.
	if large_dir == "":
		InkyTraits.attach_menu(spr, str(skin["id"]))
		SkinFx.attach(spr, str(skin["id"]), null)
	return spr

static func read_meta(dir: String) -> Dictionary:
	var f := FileAccess.open(dir + "/meta.json", FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}

## Lauf N6: Alle Animationen für den Skin `skin_id` in `sf`; gibt das meta.json zurück, nach dem Figur,
## Fußlinie und Maßstab gelten (`frame_w`, `frame_h`, `char_h` sind das 96er Bild von Inky, bei eigenen Streifen
## dazu `cell_w`, `cell_h` und `pad`: siehe add_strips). Neun Leben hat eigene Streifen (Skins.strips_dir);
## was dort fehlt (Wurf, Einsaugen), zeigt das erste Bild von `idle` in der Länge und Geschwindigkeit des
## Originals, damit Zeiten und Abwurfpunkte stimmen.
static func fill_frames(sf: SpriteFrames, skin_id: String) -> Dictionary:
	var base_meta := read_meta(Skins.DEFAULT_ANIM_DIR)
	var own := Skins.strips_dir(skin_id)
	if own == "":
		add_strips(sf, Skins.DEFAULT_ANIM_DIR, base_meta)
		return base_meta
	var meta := read_meta(own)
	add_strips(sf, own, meta)
	for anim_name: String in BORROWED:
		if sf.has_animation(anim_name) or not (base_meta.get("anims", {}) as Dictionary).has(anim_name):
			continue
		var info: Dictionary = base_meta["anims"][anim_name]
		sf.add_animation(anim_name)
		sf.set_animation_speed(anim_name, float(info["fps"]))
		sf.set_animation_loop(anim_name, bool(info["loop"]))
		for i in int(info["frames"]):
			sf.add_frame(anim_name, sf.get_frame_texture("idle", 0))
	return meta

## Animationen, die ein Skin mit eigenen Streifen nicht mitbringt und die das Spiel trotzdem abspielt.
const BORROWED := ["throw", "suck"]

## Fügt alle Strips aus `dir` (Maße: `meta`) als Animationen hinzu, die `sf`
## noch nicht hat. Eigene Streifen (Lauf N6) haben Bilder mit Rand: `cell_w`/`cell_h` ist das Bild im Streifen,
## darin liegt das 96er Bild von Inky mittig (`pad` Pixel Rand ringsum, Platz für Ohren und Schwanz).
static func add_strips(sf: SpriteFrames, dir: String, meta: Dictionary) -> void:
	var fw := int(meta.get("cell_w", meta["frame_w"]))
	var fh := int(meta.get("cell_h", meta["frame_h"]))
	for anim_name: String in (meta["anims"] as Dictionary):
		if sf.has_animation(anim_name):
			continue
		var info: Dictionary = meta["anims"][anim_name]
		var tex := load("%s/%s.png" % [dir, anim_name]) as Texture2D
		if tex == null:
			continue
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

## Material des Skins; gilt für alle Strips. `soft`: weicher Rand (Welt 5).
static func dress(spr: AnimatedSprite2D, skin_id: String, soft := false) -> void:
	spr.material = Skins.body_material(skin_id, soft)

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
