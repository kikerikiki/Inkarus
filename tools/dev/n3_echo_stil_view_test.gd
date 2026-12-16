extends SceneTree

## Lauf N3, Strang C: Echos im Stil des Skins (Teil 5) und Verblassen bei wenig Tinte (Teil 6), für alle Skins.
##   export APPDATA="C:\dev\Inkarus\build\n3\c\appdata"
##   godot --path game --script res://../tools/dev/n3_echo_stil_view_test.gd          (mit Fenster: auch die Bildpunkte)
##   godot --headless --path game --script res://../tools/dev/n3_echo_stil_view_test.gd   (nur der Aufbau)
## Aufbau (auch ohne Fenster): Mit jedem Skin außer dem Standard-Inky tragen frisch geworfenes (nass), eingetrocknetes,
## wachsendes, trocknendes, zerfließendes und das alte Echo, die Regenform und das Geschoss gebackene Bilder DIESES Skins
## (EchoSkin), ohne Material, mit unveränderter Größe; der Standard-Inky behält die Vorlagen mit seinem Material.
## Bildpunkte (nur mit Fenster): Das gebackene Echo unterscheidet sich vom Standard-Echo und von Inky im selben Skin,
## trocken und nass sind verschieden, und das Verblassen folgt bei jedem Skin derselben Kurve wie beim Standard-Inky:
## die Deckkraft des ganzen Bildes (Summe des Alphas) ist bei Blässe p genau p mal die bei voller Tinte.

const SAVE := "res://../build/n3/c_stil_view_test.save"
const PALLORS := [1.0, 0.7, 0.55, 0.4, 0.6]
## erlaubte Abweichung der gemessenen Deckkraft von der Soll-Kurve (Anteil)
const TOL := 0.04

var failures := 0
var gs: Node
var ES: GDScript
var SK: GDScript
var windowed := false

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = SAVE
	gs.progress = {}
	gs.notes = {}
	SK = load("res://scripts/universally/skins.gd")
	SK.set("all_free", true)
	ES = load("res://scripts/puzzle/echo_sprite.gd")
	windowed = DisplayServer.get_name() != "headless"
	create_timer(240).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	var ids: Array = []
	for s: Dictionary in SK.all():
		ids.append(str(s["id"]))
	check(ids.size() == 11, "11 Skins (%d)" % ids.size())
	for id: String in ids:
		await _structure(id)
	if windowed:
		await _pixels(ids)
	else:
		print("SKIP Bildpunkte (kein Fenster)")
	gs.wipe()
	SK.set("all_free", false)
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

func _echo(state: String) -> Node2D:
	var e: Node2D = ES.make(1)
	root.add_child(e)
	match state:
		"wet":
			e.settle(true)
		"dry":
			e.settle(false)
		"spawn":
			e.spawn(false)
		"drying":
			e.settle(true)
			e.set_wet(false, true)
		"dissolve":
			e.spawn(true)
			e.dissolve()
	return e

# ---------------------------------------------------------------- Aufbau

func _structure(id: String) -> void:
	gs.set_setting("skin", id)
	var styled: bool = id != "schwarz"
	print("== Aufbau %s ==" % id)
	var EK: GDScript = load("res://scripts/puzzle/echo_skin.gd")
	check(EK.active() == styled, "%s: Stil %s" % [id, "an" if styled else "aus (Standard-Inky)"])
	var src_size: Vector2 = ES.frames().get_frame_texture(ES.A_DRY, 0).get_size()
	for state: String in ["wet", "dry", "spawn", "drying", "dissolve"]:
		var e := _echo(state)
		var tex: Texture2D = e.fig.sprite_frames.get_frame_texture(e.fig.animation, e.fig.frame)
		if styled:
			check(EK.is_baked(tex, id) and e.fig.material == null,
				"%s %s: gebackenes Bild des Skins, kein Material" % [id, state])
		else:
			check(not EK.is_baked(tex, id) and (tex as AtlasTexture).atlas.resource_path.begins_with(SK.DEFAULT_ANIM_DIR),
				"%s %s: Vorlage des Standard-Inky" % [id, state])
		check(tex.get_size() == src_size, "%s %s: Bildgröße unverändert (%s)" % [id, state, tex.get_size()])
		check(is_equal_approx(absf(e.fig.scale.y), ES.art_scale()), "%s %s: Maßstab unverändert" % [id, state])
		e.queue_free()
	# jede Animation: alle Bilder gebacken (wachsen, steht nass, trocknet, trocken, zerfließt)
	var e2 := _echo("dry")
	if styled:
		var all_baked := true
		var count := 0
		for an: StringName in [ES.A_SPAWN, ES.A_WET, ES.A_DRYING, ES.A_DRY, ES.A_DISSOLVE, ES.A_SHOT]:
			var sf: SpriteFrames = e2.fig.sprite_frames
			for i in sf.get_frame_count(an):
				all_baked = all_baked and EK.is_baked(sf.get_frame_texture(an, i), id)
				count += 1
		check(all_baked and count == 7 + 1 + 5 + 1 + 8 + 6, "%s: alle %d Bilder aller Animationen gebacken" % [id, count])
		# altes Echo und Regenform
		check(str(e2.old_art.strip).ends_with("@" + id) and str(e2.wet_form.strip).ends_with("@" + id),
			"%s: altes Echo und Regenform im Stil (%s, %s)" % [id, e2.old_art.strip, e2.wet_form.strip])
		check(load("res://scripts/puzzle/object_art.gd").tex(e2.old_art.strip) != null
			and load("res://scripts/puzzle/object_art.gd").tex(e2.wet_form.strip) != null,
			"%s: Texturen für altes Echo und Regenform da" % id)
		check(e2.wet_form.modulate == Color.WHITE, "%s: Regenform nicht noch einmal eingefärbt" % id)
		# Geschoss
		var shot: Node = load("res://scripts/puzzle/level_animator.gd").ShotFx.new()
		shot.set_process(false)   # läuft ohne Animator nicht
		root.add_child(shot)
		check(shot.spr.material == null and EK.is_baked(shot.spr.sprite_frames.get_frame_texture(ES.A_SHOT, 0), id),
			"%s: Geschoss im Flug im Stil des Skins" % id)
		shot.queue_free()
	else:
		check(str(e2.old_art.strip) == "altes_echo" and str(e2.wet_form.strip) == "echo_nass_form",
			"schwarz: altes Echo und Regenform wie bisher")
	e2.queue_free()
	# Vorlagen bleiben für Masken und Maße (nie gebacken)
	var src: Texture2D = ES.frames().get_frame_texture(ES.A_SHOT, 0)
	check(not EK.is_baked(src, id), "%s: frames() liefert weiter die Vorlagen (Masken)" % id)

# ---------------------------------------------------------------- Bildpunkte

## Zeichnet `node` (2D) in einen SubViewport mit durchsichtigem Grund und liefert das Bild.
func _render(node: Node2D, size: Vector2i) -> Image:
	var vp := SubViewport.new()
	vp.size = size
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.add_child(node)
	root.add_child(vp)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	img.convert(Image.FORMAT_RGBA8)
	return img

func _inky(id: String, alpha: float, frame := 3) -> AnimatedSprite2D:
	var spr := AnimatedSprite2D.new()
	var meta: Dictionary = InkySpriteRef().read_meta(SK.DEFAULT_ANIM_DIR)
	spr.sprite_frames = SpriteFrames.new()
	InkySpriteRef().add_strips(spr.sprite_frames, SK.DEFAULT_ANIM_DIR, meta)
	InkySpriteRef().dress(spr, id)
	spr.animation = &"idle"
	spr.frame = frame
	spr.stop()
	spr.centered = false
	spr.modulate = Color(1, 1, 1, alpha)
	return spr

func InkySpriteRef() -> GDScript:
	return load("res://scripts/ui/inky_sprite.gd")

func _alpha_sum(img: Image) -> float:
	var s := 0.0
	for y in img.get_height():
		for x in img.get_width():
			s += img.get_pixel(x, y).a
	return s

func _diff(a: Image, b: Image) -> float:
	var d := 0.0
	var n := 0
	for y in a.get_height():
		for x in a.get_width():
			var pa := a.get_pixel(x, y)
			var pb := b.get_pixel(x, y)
			if pa.a > 0.2 or pb.a > 0.2:
				d += absf(pa.r - pb.r) + absf(pa.g - pb.g) + absf(pa.b - pb.b)
				n += 1
	return d / float(maxi(n, 1)) / 3.0

func _echo_image(id: String, state: String) -> Image:
	gs.set_setting("skin", id)
	var e: Node2D = ES.make(1)
	e.position = Vector2(48, 96 - 1)   # Zellmitte so, dass der 96er-Rahmen gefüllt ist
	e.fig.position = Vector2.ZERO
	e.fig.offset = Vector2.ZERO
	e.fig.centered = false
	e.fig.scale = Vector2.ONE
	e.position = Vector2.ZERO
	e.drops.visible = false
	if state == "wet":
		e.settle(true)
	else:
		e.settle(false)
	e.drops.visible = false
	return await _render(e, Vector2i(96, 96))

func _pixels(ids: Array) -> void:
	print("== Bildpunkte ==")
	await process_frame
	var base_dry := await _echo_image("schwarz", "dry")
	var base_wet := await _echo_image("schwarz", "wet")
	var curve_ok := true
	for id: String in ids:
		var dry := await _echo_image(id, "dry")
		var wet := await _echo_image(id, "wet")
		var asum := _alpha_sum(dry)
		check(asum > 800.0, "%s: trockenes Echo hat Körper (%.0f)" % [id, asum])
		check(_alpha_sum(wet) > 800.0, "%s: nasses Echo hat Körper" % id)
		if id != "schwarz":
			var ds := _diff(dry, base_dry)
			var ws := _diff(wet, base_wet)
			check(ds > 0.02 and ws > 0.02, "%s: Echo sieht anders aus als das des Standard-Inky (trocken %.3f, nass %.3f)" % [id, ds, ws])
		check(_diff(dry, wet) > 0.04, "%s: eingetrocknet und frisch unterscheiden sich (%.3f)" % [id, _diff(dry, wet)])
		# Echo ist als Echo erkennbar: nicht Inky im selben Skin
		var inky := await _render(_inky(id, 1.0), Vector2i(96, 96))
		check(_diff(dry, inky) > 0.04, "%s: trockenes Echo ist nicht Inky (%.3f)" % [id, _diff(dry, inky)])
		# Verblassen: Deckkraft des ganzen Bildes ~ Blässe
		var full := _alpha_sum(await _render(_inky(id, 1.0), Vector2i(96, 96)))
		var line := ""
		var ok := true
		for p: float in PALLORS:
			var a := _alpha_sum(await _render(_inky(id, p), Vector2i(96, 96)))
			var ratio := a / full
			line += " %.2f->%.3f" % [p, ratio]
			ok = ok and absf(ratio - p) <= TOL * p + 0.01
		check(ok, "%s: Verblassen folgt der Kurve (Blässe->Deckkraft:%s)" % [id, line])
		curve_ok = curve_ok and ok
	gs.set_setting("skin", "schwarz")
