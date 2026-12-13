extends SceneTree

## Lauf S1, Strang 1: Skins Bleistift, Radiert, Erste Skizze (Strichskins).
## Prüft, was headless prüfbar ist: Shader-Quelltext (Rezept, Umriss bleibt bei Blässe),
## gebundene Muster, Aufbau in jedem Skin, der Krümel-Effekt von Radiert (nur im Stand,
## folgt den Füßen, „Bewegung reduzieren“), Level in jeder Welt. Wie die Shader aussehen,
## zeigt nur ein Lauf mit Fenster: tools/dev/s1_strang1_shot.gd (Bilder je Welt, Blässe, Bewegung).
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"   (immer davor)
##   godot --headless --path game --script res://../tools/dev/strich_skins_view_test.gd

const SAVE := "res://../build/s1/strich_view_test.save"
const IDS := ["bleistift", "radiert", "erste_skizze"]
## Muster je Skin (Name der Uniform = Dateiname der Regie).
const PATTERNS := {
	"bleistift": ["schraffur_eng", "schraffur_kreuz"],
	"radiert": ["radier_streifen"],
	"erste_skizze": ["skizze_hilfslinien", "papier_korn"],
}

var failures := 0
var gs: Node
var skins: GDScript
var inky: GDScript
var fx_cls: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func _f(v: Variant) -> float:
	return 0.0 if v == null else float(v)

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = SAVE
	gs.progress = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	skins = load("res://scripts/universally/skins.gd")
	skins.set("all_free", true)
	inky = load("res://scripts/ui/inky_sprite.gd")
	fx_cls = load("res://scripts/ui/skin_fx.gd")
	root.size = Vector2i(720, 1280)
	create_timer(120).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	_source()
	_materials()
	await _build()
	await _crumbs()
	await _level()
	skins.set("all_free", false)
	gs.settings["skin"] = "schwarz"
	gs.wipe()
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- Shader-Quelltext

func _code(id: String) -> String:
	return FileAccess.get_file_as_string("res://shaders/skins/%s.gdshader" % id)

func _source() -> void:
	print("== Shader: Rezept im Quelltext ==")
	var all_keep := true
	var all_mod := true
	var all_base := true
	for id: String in IDS:
		var code := _code(id)
		all_base = all_base and code.contains('#include "res://shaders/skins/skin_base.gdshaderinc"')
		all_mod = all_mod and code.contains("sk_mod = COLOR")
		# Der Umriss bleibt bei Blässe voll: sk_out mit keep = 1 (letzter Parameter).
		var i := code.find("COLOR = sk_out(")
		var tail := code.substr(i, code.find(";", i) - i) if i >= 0 else ""
		all_keep = all_keep and tail.ends_with(", 1.0)")
	check(all_base and all_mod, "alle drei: Basis eingebunden, Blässe über sk_mod")
	check(all_keep, "alle drei: sk_out mit keep = 1 (Umriss bleibt trotz Blässe voll)")
	var b := _code("bleistift")
	check(b.contains("vec2(2.0, 2.0)") and b.contains("0.5 * l2") and b.contains("0.75"),
		"Bleistift: zweite Linie 2 px versetzt, halbe Deckkraft, Schraffur 0,75")
	check(b.contains("0.275, 0.267, 0.298"), "Bleistift: Umriss #46444c")
	check(b.contains("smoothstep(0.46, 0.54, c.fig.y)"), "Bleistift: eng oben, Kreuz ab der Mitte")
	check(b.contains("uniform vec3 eye") and _code("erste_skizze").contains("uniform vec3 eye"), "Bleistift, Erste Skizze: Augenlage als Uniform eye")
	check(b.contains("dFdx(c.fp)"), "Bleistift: in Spielgröße geht die Schraffur in ihren Mittelwert über (kein Flimmern)")
	var r := _code("radiert")
	check(r.contains("0.047, 0.047, 0.063") and r.contains("0.157, 0.157, 0.188") and r.contains("0.863, 0.863, 0.878"),
		"Radiert: Töne #0c0c10 / #282830 / #dcdce0")
	check(r.contains("0.588, 0.580, 0.612") and r.contains("sin(c.fig.y"), "Radiert: Grau #96949c, Kante mit Welle")
	check(r.contains("* cut"), "Radiert: Umriss nur auf der radierten Seite")
	var e := _code("erste_skizze")
	check(e.contains("0.980, 0.973, 0.949") and e.contains("0.173, 0.165, 0.204") and e.contains("0.157, 0.157, 0.227"),
		"Erste Skizze: Papier #faf8f2, Umriss #2c2a34, Auge #28283a")
	check(e.contains("sk_noise(") and e.contains("skizze_hilfslinien"), "Erste Skizze: Umriss wechselnder Breite, Hilfslinien")
	check(not e.contains("repeat_enable;\nuniform sampler2D papier") or e.contains("skizze_hilfslinien : filter_linear_mipmap, repeat_disable"),
		"Erste Skizze: Hilfslinien liegen einmal über der Figur (nicht gekachelt)")

# ---------------------------------------------------------------- Material

func _materials() -> void:
	print("== Materialien: Muster gebunden, Uniforms ==")
	for id: String in IDS:
		var m: ShaderMaterial = skins.body_material(id)
		var ok := m != null and m.shader.resource_path.ends_with("shaders/skins/%s.gdshader" % id)
		for name: String in PATTERNS[id]:
			ok = ok and m.get_shader_parameter(name) is Texture2D
		check(ok, "%s: Shader und Muster %s gebunden" % [id, str(PATTERNS[id])])
		var soft: ShaderMaterial = skins.body_material(id, true)
		check(_f(soft.get_shader_parameter("soft")) == 1.5 and _f(m.get_shader_parameter("soft")) == 0.0,
			"%s: Welt 5 weicher Rand als Uniform (1,5), sonst 0" % id)
	var line_fx := true
	for id: String in IDS:
		line_fx = line_fx and ResourceLoader.exists("res://scripts/ui/skins/%s_fx.gd" % id)
	check(line_fx, "alle drei haben eine Effekt-Datei (Radiert: Krümel; die anderen: Augenlage)")

# ---------------------------------------------------------------- Aufbau

func _build() -> void:
	print("== Inky in den drei Skins ==")
	for id: String in IDS:
		var spr: AnimatedSprite2D = inky.build(120.0, id)
		root.add_child(spr)
		await process_frame
		var fx: Node = spr.get_node_or_null("Effekt")
		check(fx != null, "%s: Effekt hängt am Sprite" % id)
		check(spr.get_node_or_null("Merkmale") != null, "%s: Merkmale liegen über dem Skin" % id)
		var anims_ok := true
		for an: String in ["idle", "run", "jump", "fall", "land", "death", "throw", "suck", "ink_shot"]:
			anims_ok = anims_ok and spr.sprite_frames.has_animation(an)
		check(anims_ok, "%s: alle Animationen laufen mit dem Shader (idle bis ink_shot)" % id)
		# Spiegelung ändert das Material nicht (Shader rechnet in Textur-Koordinaten).
		var mat_before := spr.material
		inky.face(spr, -1)
		check(spr.material == mat_before and spr.scale.x < 0.0, "%s: gespiegelt, gleiches Material" % id)
		spr.queue_free()

# ---------------------------------------------------------------- Radiert: Krümel

func _crumbs() -> void:
	print("== Augenlage je Bild (Bleistift, Erste Skizze) ==")
	for id: String in ["bleistift", "erste_skizze"]:
		var sp: AnimatedSprite2D = inky.build(120.0, id)
		root.add_child(sp)
		await process_frame
		await process_frame
		var m := sp.material as ShaderMaterial
		var e: Vector3 = m.get_shader_parameter("eye")
		check(e.z > 1.0 and e.x > 0.0, "%s: eigenes Material trägt die Augenlage im Stand (%s)" % [id, str(e)])
		sp.play("death")
		sp.set_frame_and_progress(7, 0.0)
		await process_frame
		await process_frame
		var e2: Vector3 = (sp.material as ShaderMaterial).get_shader_parameter("eye")
		var fxn: Node = sp.get_node("Effekt")
		check(e2 == fxn.eye_of("death", fxn.source_frame()), "%s: Augenlage folgt dem Bild (Tod, Bild 7: %s)" % [id, str(e2)])
		sp.queue_free()
	print("== Radiert: Krümel nur im Stand ==")
	var spr: AnimatedSprite2D = inky.build(120.0, "radiert")
	root.add_child(spr)
	spr.position = Vector2(300, 600)
	await create_timer(0.5).timeout
	var fx: Node = spr.get_node("Effekt")
	var crumbs: Sprite2D = null
	for ch: Node in fx.get_children():
		if ch is Sprite2D:
			crumbs = ch
	check(crumbs != null and crumbs.texture != null and crumbs.texture.get_width() == 240,
		"Krümel: Sprite mit radiert_kruemel.png (240 x 30)")
	check(fx.behind and fx.reach.size == Vector2.ZERO and not fx.animates,
		"Krümel: hinter Inky, ragen nicht hinaus (kein reach), keine Bewegung")
	check(crumbs.visible and absf(crumbs.modulate.a - 1.0) < 0.01, "im Stand sichtbar (Alpha %.2f)" % crumbs.modulate.a)
	var foot: Vector2 = fx.foot_point()
	check(absf(crumbs.position.y - foot.y) < 8.0 and absf(crumbs.position.x - foot.x) < 20.0,
		"Krümel liegen an den Füßen (Abstand %.1f, %.1f)" % [crumbs.position.x - foot.x, crumbs.position.y - foot.y])
	spr.play("run")
	await create_timer(0.3).timeout
	check(not crumbs.visible, "beim Laufen weg")
	spr.play("idle")
	await create_timer(0.1).timeout
	check(crumbs.visible, "wieder im Stand: da")
	await create_timer(0.5).timeout
	check(absf(crumbs.modulate.a - 1.0) < 0.01, "und voll eingeblendet")
	# Bewegung reduzieren: sofort voll, kein Einblenden
	gs.settings["reduce_motion"] = true
	gs.changed.emit()
	spr.play("jump")
	await create_timer(0.2).timeout
	spr.play("idle")
	await create_timer(0.1).timeout
	check(crumbs.visible and absf(crumbs.modulate.a - 1.0) < 0.01, "Bewegung reduzieren: sofort voll, ohne Einblenden")
	gs.settings["reduce_motion"] = false
	gs.changed.emit()
	# Blässe: Effekte bleiben voll (Basis gleicht aus), Ausblenden nimmt sie mit
	spr.modulate.a = 0.4
	await create_timer(0.1).timeout
	check(absf(fx.modulate.a - 2.5) < 0.01, "Blässe 0,4: der Effekt gleicht aus und bleibt voll sichtbar")
	spr.modulate.a = 0.1
	await create_timer(0.1).timeout
	check(absf(fx.modulate.a * spr.modulate.a - 0.1 / 0.4) < 0.02, "Ausblenden (0,1): die Krümel gehen mit")
	spr.queue_free()
	await process_frame

# ---------------------------------------------------------------- Level in jeder Welt

func _level() -> void:
	print("== Level: jede Welt, jeder der drei Skins ==")
	var path := ProjectSettings.globalize_path("res://../build/s1/strich_room.txt")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: S1\n# par: 1\n# ink: 3\n#######\n#.....#\n#S....E\n#######\n")
	f.close()
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var ok := true
	var soft_ok := true
	for id: String in IDS:
		gs.settings["skin"] = id
		for world in range(1, 6):
			cls.set("theme_override_world", world)
			cls.set("next_level_path", path)
			change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
			await process_frame
			await process_frame
			var spr: AnimatedSprite2D = current_scene.player_sprite
			var m := spr.material as ShaderMaterial
			ok = ok and m != null and m.shader.resource_path.ends_with("%s.gdshader" % id)
			soft_ok = soft_ok and (_f(m.get_shader_parameter("soft")) == 1.5) == (world == 5)
			if id == "radiert":
				ok = ok and spr.get_node_or_null("Effekt") != null
	check(ok, "5 Welten x 3 Skins: Inky trägt den Shader des Skins (Radiert mit Effekt)")
	check(soft_ok, "weicher Rand nur in Welt 5")
	# Im Level: Krümel hängen im Stand an den Füßen und sind weg, wenn Inky läuft
	gs.settings["skin"] = "radiert"
	cls.set("theme_override_world", 1)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(0.6).timeout
	var spr2: AnimatedSprite2D = current_scene.player_sprite
	var fx: Node = spr2.get_node("Effekt")
	var cr: Sprite2D = null
	for ch: Node in fx.get_children():
		if ch is Sprite2D:
			cr = ch
	check(cr != null and cr.visible, "Level: Krümel im Stand sichtbar")
	current_scene.play_anim("run")
	await create_timer(0.2).timeout
	check(not cr.visible, "Level: beim Laufen weg")
	cls.set("theme_override_world", 0)
	gs.settings["skin"] = "schwarz"
