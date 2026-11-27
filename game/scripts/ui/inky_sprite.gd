class_name InkySprite
extends RefCounted

## Baut Inky als AnimatedSprite2D für Menüs (Karte, Skin-Auswahl) aus den
## Strips des gewählten Skins — in dessen Farbe. Die Level-Szene hat ihren
## eigenen Aufbau (dort hängt die Idle-Rückkehr an der Szene).

## `height`: Höhe der FIGUR in Pixeln. `skin_id` leer = gewählter Skin.
static func build(height: float, skin_id: String = "") -> AnimatedSprite2D:
	var spr := AnimatedSprite2D.new()
	var skin: Dictionary = Skins.current() if skin_id == "" else Skins.get_skin(skin_id)
	var dir := str(skin.get("anim_dir", Skins.DEFAULT_ANIM_DIR))
	var frame_h := 0.0
	var char_h := 0.0
	var meta_file := FileAccess.open(dir + "/meta.json", FileAccess.READ)
	if meta_file != null:
		var meta: Variant = JSON.parse_string(meta_file.get_as_text())
		if typeof(meta) == TYPE_DICTIONARY:
			var fw := int(meta["frame_w"])
			var fh := int(meta["frame_h"])
			frame_h = float(fh)
			char_h = float(meta.get("char_h", fh))
			var sf := SpriteFrames.new()
			for anim_name: String in (meta["anims"] as Dictionary):
				var info: Dictionary = meta["anims"][anim_name]
				var tex := load("%s/%s.png" % [dir, anim_name]) as Texture2D
				if tex == null:
					continue
				sf.add_animation(anim_name)
				sf.set_animation_speed(anim_name, float(info["fps"]))
				sf.set_animation_loop(anim_name, bool(info["loop"]))
				for i in int(info["frames"]):
					var at := AtlasTexture.new()
					at.atlas = tex
					at.region = Rect2(i * fw, 0, fw, fh)
					sf.add_frame(anim_name, at)
			spr.sprite_frames = sf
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
	spr.material = Skins.material_for(str(skin["id"]))
	spr.play("idle")
	return spr

## Die Quellgrafik schaut nach LINKS — Blick nach rechts heißt spiegeln.
static func face(spr: AnimatedSprite2D, dir: int) -> void:
	if dir != 0:
		spr.scale.x = absf(spr.scale.x) * -float(dir)

static func play(spr: AnimatedSprite2D, anim: String) -> void:
	if spr.sprite_frames.has_animation(anim) and spr.animation != anim:
		spr.play(anim)
