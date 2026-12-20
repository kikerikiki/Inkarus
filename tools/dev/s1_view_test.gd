extends SceneTree

## Lauf S1, Gerüst der Skins: Daten, Dateien der Regie, Shader und Texturen, Freischaltung,
## Aufbau von Inky in jedem Skin, Effekt-Schnittstelle (SkinFx), Auswahl mit elf echten Inkys.
## Shader-Fehler zeigt dieser Test nicht (headless übersetzt nichts): die Bilder tun es
## (tools/dev/s1_shot.gd, mit Fenster).
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"   (immer davor)
##   godot --headless --path game --script res://../tools/dev/s1_view_test.gd

const SAVE := "res://../build/s1/view_test.save"
## Skins mit eigenem Shader. Lauf N14: Bambus ist entfernt, Gefaltete Hoffnung (origami) hat fertige Bilder statt Shader (ORDER).
const NEW := ["bleistift", "radiert", "asche", "brief", "regen", "frosch", "tusche", "morgenlicht", "erste_skizze"]
## Alle Skins hinter Inky in der Reihenfolge der Regie (Katze zuletzt)
const ORDER := ["bleistift", "radiert", "asche", "origami", "brief", "regen", "frosch", "tusche", "morgenlicht", "erste_skizze", "katze"]
const OLD := ["nachtblau", "rot", "gruen", "violett", "petrol", "kuli", "aquarell", "pixel", "tippex", "stempel", "leuchtstift"]
const WITH_FX := ["bleistift", "radiert", "asche", "origami", "brief", "regen", "frosch", "tusche", "morgenlicht", "erste_skizze"]
## Dateien der Regie (nach Skin geordnet) mit ihren Maßen.
const FILES := {
	"bleistift/schraffur_eng": [256, 256], "bleistift/schraffur_kreuz": [256, 256],
	"radiert/radier_streifen": [256, 256], "radiert/radiert_kruemel": [240, 30],
	"asche/glut_hitze": [256, 256], "asche/glut_risse": [256, 256], "asche/asche_rauch": [1280, 320],
	"brief/brief_schrift": [256, 256], "brief/brief_marke": [140, 150],
	"regen/regen_wolke": [1920, 400], "regen/regen_pfuetze": [1920, 40], "regen/regen_tropfen": [96, 48],
	"frosch/frosch_kopf": [1024, 200],
	"tusche/tusche_bahnen": [256, 256], "tusche/tusche_borsten": [256, 256],
	"morgenlicht/morgen_verlauf": [256, 512], "erste_skizze/skizze_hilfslinien": [512, 512],
	"gemeinsam/papier_korn": [256, 256], "wechsel/bleistift": [60, 220], "wechsel/radiergummi": [80, 140],
}

var failures := 0
var gs: Node
var skins: GDScript
var scene: Node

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
	skins = load("res://scripts/universally/skins.gd")
	skins.set("all_free", false)
	fx_cls = load("res://scripts/ui/skin_fx.gd")
	test_fx_cls = GDScript.new()
	test_fx_cls.source_code = TEST_FX
	test_fx_cls.reload()
	root.size = Vector2i(720, 1280)
	create_timer(240).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	_data()
	_files()
	_shaders()
	_unlock()
	await _build()
	await _fx_hooks()
	await _fx_level()
	await _select()
	_tools()
	gs.wipe()
	skins.set("all_free", false)
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- Daten

func _data() -> void:
	print("== Daten ==")
	var all: Array = skins.all()
	check(all.size() == 12 and all[0]["id"] == "schwarz" and all[0]["name"] == "Inky", "schwarz plus elf Skins (mit Katze N6, ohne Bambus: N14), Standard heißt „Inky“")
	var ids := PackedStringArray()
	for s: Dictionary in all:
		ids.append(str(s["id"]))
	check(Array(ids).slice(1, 12) == ORDER, "Reihenfolge der Regie (Katze steht zuletzt)")
	var complete := true
	for s: Dictionary in all:
		complete = complete and s.has("name") and s.has("color") and (s.has("stars") or s.has("bildfolge") or s.has("tropfen_welt"))
		if s["id"] != "schwarz":
			complete = complete and str(s.get("phase", "")) != ""
	check(complete, "jeder Skin hat id, Name, Farbe für „schwarz“, Schwelle (Sterne oder Bildfolge) und Phase")
	check(skins.get_skin("frosch").has("bildfolge") and not skins.get_skin("frosch").has("stars") and skins.stars_needed("frosch") == -1,
		"Der Frosch hat keine Sternschwelle, sondern die Bildfolge welt3")
	check(skins.stars_needed("erste_skizze") == 194, "Erste Skizze verlangt alle 194 Sterne (Lauf S2: kein Stern sparsam im offenen Blatt)")
	var gone := true
	for old: String in OLD:
		gone = gone and skins.get_skin(old)["id"] == "schwarz" and not DirAccess.dir_exists_absolute(
			ProjectSettings.globalize_path("res://textures/player/skins/" + old))
	check(gone, "Die alten Skins (Daten und Ordner) sind weg")
	check(not FileAccess.file_exists("res://textures/player/skins/bleistift/idle.png") and not FileAccess.file_exists("res://data/inky_eye_preview.json"),
		"keine eigenen Strips und keine Vorschau-Tabelle mehr")
	var m := skins.get_script_method_list().map(func(d: Dictionary) -> String: return str(d["name"]))
	check(not m.has("is_style") and not m.has("anim_dir") and not m.has("body_filter") and not m.has("fade"),
		"die Zweige für Stil-Skins sind aus Skins entfernt")
	# Farbe für „schwarz“ ist dunkel genug für Echos (die genaue Messung: tools/dev/skin_check.gd)
	var dark := true
	for s: Dictionary in all:
		dark = dark and Color.html(str(s["color"])).get_luminance() < 0.35
	check(dark, "die Farbe für „schwarz“ ist bei jedem Skin dunkel (Luminanz < 0,35)")

func _files() -> void:
	print("== Dateien der Regie ==")
	var ok := true
	var bad := ""
	for key: String in FILES:
		var path := "res://textures/player/skins/%s.png" % key
		var tex := load(path) as Texture2D
		if tex == null or tex.get_width() != FILES[key][0] or tex.get_height() != FILES[key][1]:
			ok = false
			bad += " " + key
	check(ok, "alle 23 Texturen, Effekt-Streifen und Wechsel-Bilder da, richtige Maße%s" % bad)

# ---------------------------------------------------------------- Shader

func _shaders() -> void:
	print("== Shader ==")
	check(FileAccess.file_exists("res://shaders/skins/skin_base.gdshaderinc"), "skin_base.gdshaderinc")
	var all_ok := true
	var names_ok := true
	for id: String in NEW:
		var path := "res://shaders/skins/%s.gdshader" % id
		var sh := load(path) as Shader
		all_ok = all_ok and sh != null and sh.code.contains("skin_base.gdshaderinc")
		var m: ShaderMaterial = skins.body_material(id)
		var names := PackedStringArray()
		for u: Dictionary in m.shader.get_shader_uniform_list():
			names.append(str(u["name"]))
		for need: String in ["reduced", "soft", "rim", "rim_px"]:
			names_ok = names_ok and names.has(need)
	check(all_ok, "jeder der neun Shader-Skins hat einen eigenen Shader, der die Basis einbindet (origami: fertige Bilder seit N14)")
	check(names_ok, "jeder Skin-Shader hat die Uniforms reduced, soft, rim, rim_px")
	check(skins.body_material("bleistift").get_shader_parameter("schraffur_eng") is Texture2D
		and skins.body_material("asche").get_shader_parameter("glut_hitze") is Texture2D
		and skins.body_material("erste_skizze").get_shader_parameter("papier_korn") is Texture2D
		and skins.body_material("morgenlicht").get_shader_parameter("morgen_verlauf") is Texture2D,
		"Muster-Uniforms sind mit der Textur gleichen Namens belegt (Skin-Ordner oder gemeinsam)")
	var sh_b: Shader = skins.body_material("bleistift").shader
	check(sh_b.code.contains("repeat_enable"), "Muster-Texturen wiederholen im Shader (repeat_enable)")
	check(skins.body_material("regen") == skins.body_material("regen") and skins.body_material("regen") != skins.body_material("regen", true),
		"ein festes Material je Skin und Ausführung")
	check(_f(skins.body_material("regen", true).get_shader_parameter("soft")) == 1.5
		and _f(skins.body_material("regen").get_shader_parameter("soft")) == 0.0,
		"weicher Rand (Welt 5) ist die Uniform soft = 1,5")
	check(skins.body_material("schwarz") == skins.material_for("schwarz")
		and skins.body_material("schwarz", true).shader.resource_path.ends_with("inky_soft.gdshader"),
		"Standard-Inky: ink_tint, in Welt 5 inky_soft")
	var rim: ShaderMaterial = skins.rim_material("regen", Color.WHITE, 2.0)
	check(rim != skins.body_material("regen") and _f(rim.get_shader_parameter("rim_px")) == 2.0
		and _f(skins.body_material("regen").get_shader_parameter("rim_px")) == 0.0,
		"Titelbild: eigene Kopie mit Papierrand, das gemeinsame Material bleibt")
	# „Bewegung reduzieren“ als Uniform, folgt den Einstellungen
	gs.set_setting("reduce_motion", true)
	var on := _f(skins.body_material("asche").get_shader_parameter("reduced")) == 1.0
	gs.set_setting("reduce_motion", false)
	var off := _f(skins.body_material("asche").get_shader_parameter("reduced")) == 0.0
	check(on and off, "„Bewegung reduzieren“ steht als Uniform reduced in jedem Skin-Material")
	# Die Basis: Tonaufteilung, Inky-lokale Koordinaten, Umriss, Blässe, Rand
	var inc := FileAccess.get_file_as_string("res://shaders/skins/skin_base.gdshaderinc")
	for token: String in ["0.045, 0.075", "0.50, 0.60", "REGION|region", "sk_outline", "sk_edge_dist", "keep", "uniform float soft", "uniform float reduced", "SK_FIG_POS"]:
		var any := false
		for alt: String in token.split("|"):
			any = any or inc.contains(alt)
		check(any, "Basis: %s" % token)

# ---------------------------------------------------------------- Freischaltung

func _set_stars(n: int) -> void:
	gs.progress = {}
	for i in n:
		var k := "x%03d" % (i / 3)
		if not gs.progress.has(k):
			gs.progress[k] = {"done": false, "thrifty": false, "drop": false}
		gs.progress[k][["done", "thrifty", "drop"][i % 3]] = true

func _unlock() -> void:
	print("== Freischaltung ==")
	gs.progress = {}
	gs.notes = {}
	var free_ids: Array = []
	for s: Dictionary in skins.all():
		if skins.is_unlocked(str(s["id"])):
			free_ids.append(str(s["id"]))
	check(free_ids == ["schwarz"], "ohne Sterne ist nur der Standard-Inky frei (%s)" % str(free_ids))
	var plan := [["bleistift", 15], ["radiert", 30], ["origami", 70], ["brief", 90],
		["tusche", 135], ["erste_skizze", 194]]
	var ok := true
	for step: Array in plan:
		var id: String = step[0]
		_set_stars(int(step[1]) - 1)
		var before: bool = skins.is_unlocked(id)
		_set_stars(int(step[1]))
		ok = ok and not before and skins.is_unlocked(id) and gs.total_stars() == int(step[1])
	check(ok, "jede Sternschwelle: frei genau ab dem Wert (15, 30, 70, 90, 135, 194; Nachglut, Wolke, Bambus: Lauf N12, Tropfen-Stern; Erstes Licht: Lauf N5, Bildfolge Welt 4)")
	gs.progress = {}
	check(skins.stars_missing("tusche") == 135 and skins.missing_text("tusche") == "Noch 135 Sterne" and skins.condition_text("tusche") == "135 Sterne",
		"Anzeige „was fehlt“: Noch 135 Sterne / Bedingung 135 Sterne")
	check(skins.missing_text("frosch") == "Ende von Welt 3" and skins.condition_text("frosch") == "Ende von Welt 3" and skins.stars_missing("frosch") == 0,
		"Anzeige für den Frosch: Ende von Welt 3")
	check(not skins.select("regen") and gs.setting("skin") == "schwarz", "gesperrt lässt sich nicht wählen")
	gs.notes["seq:welt3"] = true
	check(skins.is_unlocked("frosch") and skins.select("frosch") and skins.current()["id"] == "frosch" and skins.newly_unlocked() == ["frosch"],
		"Frosch mit der Bildfolge welt3: frei, wählbar, noch zu zeigen")
	gs.mark_skin_shown("frosch")
	check(skins.newly_unlocked().is_empty(), "gezeigt: nicht mehr in newly_unlocked")
	gs.notes = {}
	check(skins.current()["id"] == "schwarz", "Skins.current: nicht mehr frei -> Standard-Inky")
	gs.settings["skin"] = "schwarz"

# ---------------------------------------------------------------- Aufbau von Inky

func _build() -> void:
	print("== Inky in jedem Skin ==")
	skins.set("all_free", true)
	var inky: GDScript = load("res://scripts/ui/inky_sprite.gd")
	var shader_ok := true
	var strips_ok := true
	var fx_ok := true
	var traits_ok := true
	var tex_ok := true
	for id: String in ["schwarz"] + ORDER:
		if id == "katze":
			continue
		var spr: AnimatedSprite2D = inky.build(120.0, id)
		root.add_child(spr)
		await process_frame
		var tex: AtlasTexture = spr.sprite_frames.get_frame_texture("idle", 0)
		strips_ok = strips_ok and tex.atlas.resource_path.begins_with((skins.strips_dir(id) if id == "origami" else skins.DEFAULT_ANIM_DIR) + "/")
		if id == "schwarz":
			shader_ok = shader_ok and spr.material == skins.material_for("schwarz")
		elif id == "origami":
			shader_ok = shader_ok and spr.material == null   # N14: fertige Bilder, kein Material
		else:
			shader_ok = shader_ok and spr.material is ShaderMaterial \
				and (spr.material as ShaderMaterial).shader.resource_path.ends_with("shaders/skins/%s.gdshader" % id)
		var fx: Node = spr.get_node_or_null("Effekt")
		fx_ok = fx_ok and (fx != null) == WITH_FX.has(id) and (fx == null or (fx.skin_id == id and fx.mode == 0 and fx.get_script().resource_path.ends_with("%s_fx.gd" % id)))
		traits_ok = traits_ok and spr.get_node_or_null("Merkmale") != null
		for an: String in ["idle", "run", "jump", "fall", "land", "death", "throw", "suck"]:
			tex_ok = tex_ok and spr.sprite_frames.has_animation(an)
		spr.queue_free()
	check(shader_ok, "Inky trägt in jedem Skin dessen Shader (Standard: ink_tint)")
	check(strips_ok and tex_ok, "alle Skins zeichnen dieselben Strips (idle, run, jump, fall, land, death, throw, suck)")
	check(fx_ok, "Effektklassen hängen nur an radiert, asche, origami (N14: Falt-Knick), brief, regen, frosch, tusche (Lauf N5: das Blatt), morgenlicht (Datei <id>_fx.gd)")
	check(traits_ok, "Merkmale (InkyTraits) liegen über jedem Skin")
	var big: AnimatedSprite2D = inky.build(120.0, "regen", "res://textures/title/inky")
	check(big.get_node_or_null("Effekt") == null and big.get_node_or_null("Merkmale") == null,
		"großer Inky des Titelbilds: keine Effekte, keine Merkmale")
	big.free()
	# Spiegelung: facing_of und das Vorzeichen der Skalierung
	var m: AnimatedSprite2D = inky.build(120.0, "origami")
	inky.face(m, -1)
	check(inky.facing_of(m) == -1 and m.scale.x < 0.0, "Spiegelung (scale.x < 0) wie bisher über InkySprite.face")
	m.free()
	skins.set("all_free", false)

# ---------------------------------------------------------------- SkinFx

## Ein Test-Effekt, der alle Haken mitschreibt. Als Quelltext, weil die Klasse erst nach
## den Autoloads übersetzt werden darf (der Test selbst kennt SkinFx beim Laden noch nicht).
const TEST_FX := """extends "res://scripts/ui/skin_fx.gd"
var standing_log: Array = []
var frames_log := 0
var facing_log: Array = []
var reduced_log: Array = []
var ticks := 0
var setup_done := false

func _setup() -> void:
	setup_done = true
	behind = true
	mirror = false

func _on_standing(s: bool) -> void:
	standing_log.append(s)

func _on_frame(_a: StringName, _f: int) -> void:
	frames_log += 1

func _on_facing(d: int) -> void:
	facing_log.append(d)

func _on_reduced(r: bool) -> void:
	reduced_log.append(r)

func _tick(_d: float) -> void:
	ticks += 1
"""

var fx_cls: GDScript
var test_fx_cls: GDScript

func _attach_test_fx(spr: AnimatedSprite2D, level: Node = null) -> Node:
	var fx: Node = test_fx_cls.new()
	fx.spr = spr
	fx.skin_id = "regen"
	fx.scene = level
	fx.mode = fx_cls.Mode.LEVEL if level != null else fx_cls.Mode.MENU
	spr.add_child(fx)
	spr.set_meta("skin_fx", fx)
	return fx

func _fx_hooks() -> void:
	print("== SkinFx: Haken ==")
	var inky: GDScript = load("res://scripts/ui/inky_sprite.gd")
	var spr: AnimatedSprite2D = inky.build(100.0, "schwarz")
	root.add_child(spr)
	var fx: Node = _attach_test_fx(spr)
	for i in 3:
		await process_frame
	check(fx.setup_done and fx.behind and fx.show_behind_parent and not fx.mirror, "_setup, behind (hinter Inky) und mirror")
	check(fx.standing_log == [true], "Stand erkannt: Inky steht (idle)")
	spr.play("run")
	await process_frame
	await process_frame
	check(fx.standing_log == [true, false], "Bewegung erkannt: run")
	check(fx.frames_log >= 2 and fx.animation() == &"run", "aktuelles Bild und Animation: Haken _on_frame, animation()")
	inky.face(spr, -1)
	await process_frame
	check(fx.facing_log.has(-1) and fx.facing() == -1, "Spiegelung erkannt: facing() = -1")
	check(fx.scale.x == -1.0, "mirror = false hebt die Spiegelung von Inky auf (Effekt nicht gespiegelt)")
	inky.face(spr, 1)
	await process_frame
	check(fx.scale.x == 1.0, "ohne Spiegelung bleibt der Effekt, wie er ist")
	spr.play("idle")
	await process_frame
	await process_frame
	var foot: Vector2 = fx.foot_point()
	var tip: Vector2 = fx.hood_tip()
	check(foot.y > tip.y and absf((foot.y - tip.y) - 79.0) < 8.0 and absf(foot.y - spr.offset.y - 48.0) < 4.0,
		"Fußpunkt %s und Kapuzenspitze %s (Sprite-Einheiten, Fuß ~ Unterkante, Höhe ~ 80)" % [foot, tip])
	check(fx.at96(Vector2(48, 48)).is_equal_approx(spr.offset) and absf(fx.art_scale() - absf(spr.scale.y)) < 0.0001
		and absf(fx.art_k() - (96.0 * 81.0 / 96.0 / 115.2)) < 0.001, "at96, art_scale, art_k")
	check(fx.is_standing() and not fx.is_level() and not fx.is_reduced(), "Menü: nicht im Level, nicht reduziert")
	var t0: int = fx.ticks
	for i in 5:
		await process_frame
	check(fx.ticks - t0 >= 4, "_tick läuft")
	gs.set_setting("reduce_motion", true)
	t0 = fx.ticks
	for i in 5:
		await process_frame
	check(fx.reduced_log == [false, true] and fx.is_reduced() and fx.ticks == t0,
		"reduzierte Bewegung: _on_reduced(true), kein _tick mehr (%s)" % str(fx.reduced_log))
	gs.set_setting("reduce_motion", false)
	await process_frame
	check(fx.reduced_log == [false, true, false], "und wieder aus")
	check(fx.tear_point(&"idle", 0) == null and fx_cls.of(spr) == fx, "tear_point Standard (null = am Auge), SkinFx.of")
	# eigenes Material
	var shared: ShaderMaterial = skins.body_material("regen")
	spr.material = shared
	var own: ShaderMaterial = fx.own_material()
	check(own != shared and spr.material == own and own.shader == shared.shader and fx.own_material() == own
		and skins.body_material("regen") == shared,
		"own_material: Kopie nur für diesen Sprite, das gemeinsame Material bleibt")
	gs.set_setting("reduce_motion", true)
	check(_f(own.get_shader_parameter("reduced")) == 1.0, "die Kopie folgt „Bewegung reduzieren“")
	gs.set_setting("reduce_motion", false)
	check(fx_cls.strip("res://textures/player/skins/frosch/frosch_kopf.png", 4, 6.0, true).get_frame_count("a") == 4,
		"strip(): SpriteFrames aus einem Streifen")
	# blass: ein Effekt bleibt voll, solange Inky blass ist; mit pallor = true folgt er
	spr.modulate.a = 0.4
	await process_frame
	await process_frame
	check(absf(fx.modulate.a * spr.modulate.a - 1.0) < 0.01, "Blässe von Inky greift nicht auf den Effekt (pallor = false)")
	fx.pallor = true
	await process_frame
	check(absf(fx.modulate.a - 1.0) < 0.01, "pallor = true: der Effekt folgt Inky")
	spr.modulate.a = 0.1
	fx.pallor = false
	await process_frame
	check(fx.modulate.a * spr.modulate.a < 0.5, "Ausblenden (unter 0,4) nimmt den Effekt mit")
	spr.free()
	# Aufbau über SkinFx.attach
	var s2: AnimatedSprite2D = inky.build(100.0, "regen")
	check(fx_cls.of(s2) != null and fx_cls.attach(s2, "schwarz", null) == null and fx_cls.attach(s2, "gibt_es_nicht", null) == null,
		"SkinFx.attach: nur wo es eine Datei <id>_fx.gd gibt")
	s2.free()

func _fx_level() -> void:
	print("== SkinFx im Level: halb durchsichtig über Wand und Objekt ==")
	skins.set("all_free", true)
	gs.settings["skin"] = "regen"
	var path := ProjectSettings.globalize_path("res://../build/s1/room.txt")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: S1\n# par: 1\n# ink: 3\n#######\n#.....#\n#S...OE\n#######\n")
	f.close()
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.set("theme_override_world", 1)
	cls.set("next_level_path", path)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	var spr: AnimatedSprite2D = scene.player_sprite
	var stub: Node = fx_cls.of(spr)
	check(stub != null and stub.is_level() and stub.scene == scene, "Level: der Effekt des Skins hängt an Inkys Sprite, kennt die Szene")
	check(spr.get_meta("skin_fx") == stub and stub.get_index() >= 0, "Effekt ist Kind von Inkys Sprite")
	var fx: Node = _attach_test_fx(spr, scene)
	await process_frame
	# Inky steht bei (1,2); die Zelle über ihm (1,1) ist frei, darüber (1,0) Wand.
	fx.reach = Rect2(fx.at96(Vector2(20.0, 0.0)), Vector2(30.0, 30.0))      # Bildmitte bis Füße: nur Inkys Zelle und frei
	await create_timer(0.5).timeout
	check(absf(fx.modulate.a - 1.0) < 0.01, "über freien Zellen: voll sichtbar (%.2f)" % fx.modulate.a)
	fx.reach = Rect2(fx.at96(Vector2(20.0, -120.0)), Vector2(30.0, 80.0))   # weit oben: Wand
	await create_timer(0.5).timeout
	check(absf(fx.modulate.a - fx_cls.SEE_THROUGH) < 0.02, "über der Wand: halb durchsichtig (%.2f)" % fx.modulate.a)
	# Objekt: der Brocken O rechts von Inky (Zelle 5,2)
	var cell: Vector2 = scene.cell_pos(Vector2i(5, 2))
	var local: Vector2 = spr.to_local(scene.current_room().to_global(cell))
	fx.reach = Rect2(local - Vector2(10, 10), Vector2(20, 20))
	await create_timer(0.5).timeout
	check(absf(fx.modulate.a - fx_cls.SEE_THROUGH) < 0.02, "über einem Objekt: halb durchsichtig (%.2f)" % fx.modulate.a)
	fx.reach = Rect2(fx.at96(Vector2(20.0, 0.0)), Vector2(30.0, 30.0))
	await create_timer(0.5).timeout
	check(absf(fx.modulate.a - 1.0) < 0.01, "und wieder voll, wenn er weg ist")
	fx.reach = Rect2()
	check(fx.get_parent() == spr and spr.get_child_count() >= 3, "Merkmale und Effekte sind Kinder desselben Sprites")
	# Im Level: Merkmal-Ebene liegt über dem Skin (Welt 2: Ebene als Kind von Merkmale)
	cls.set("theme_override_world", 2)
	cls.set("next_level_path", path)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	check(scene.player_sprite.get_node("Merkmale").get_node_or_null("Ebene") != null and scene.player_sprite.get_node_or_null("Effekt") != null,
		"Welt 2: angesengter Umhang (Merkmal) und Skin-Effekt liegen beide über dem Skin")
	# Welt 5: weicher Rand als Uniform
	cls.set("theme_override_world", 5)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	var pm := scene.player_sprite.material as ShaderMaterial
	check(pm != null and _f(pm.get_shader_parameter("soft")) == 1.5 and pm.shader.resource_path.ends_with("regen.gdshader"),
		"Welt 5: weicher Rand 1,5 px als Uniform des Skin-Shaders (statt inky_soft)")
	cls.set("theme_override_world", 0)
	skins.set("all_free", false)
	gs.settings["skin"] = "schwarz"

# ---------------------------------------------------------------- Auswahl

func _select() -> void:
	print("== Skin-Auswahl ==")
	gs.progress = {}
	gs.notes = {}
	for i in 40:    # 120 Sterne: bis Regen frei
		gs.progress["x%02d" % i] = {"done": true, "thrifty": true, "drop": true}
	gs.settings["skin"] = "schwarz"
	change_scene_to_file("res://scenes/ui/skin_select.tscn")
	await process_frame
	await process_frame
	var sel: Node = current_scene
	var cards: Array = sel.grid.get_children()
	check(cards.size() == 12, "zwölf Karten")
	var real := true
	var dim_ok := true
	for c: Node in cards:
		var id: String = c.skin_id
		real = real and c.inky is AnimatedSprite2D and c.inky.animation == &"idle" \
			and (id == "schwarz" or id == "katze" or id == "origami" or (c.inky.material is ShaderMaterial and (c.inky.material as ShaderMaterial).shader.resource_path.ends_with("%s.gdshader" % id)))
		dim_ok = dim_ok and (c.inky.modulate.a < 1.0) == not skins.is_unlocked(id)
	check(real, "jede Karte zeigt einen echten Inky im Stand (InkySprite.build), keine Vorschaubilder")
	check(dim_ok, "gesperrte Karten: Inky blass; freie: voll")
	var fx_cards := 0
	for c: Node in cards:
		if fx_cls.of(c.inky) != null:
			fx_cards += 1
	check(fx_cards == WITH_FX.size() + 1, "Effekte laufen auf den Karten (%d Skins mit Effekt, dazu Neun Leben)" % WITH_FX.size())
	sel._on_chosen("tusche")
	check(sel.info.text.contains("Noch 15 Sterne bis Eigene Tinte"), "gesperrt: nennt die Sterne (%s)" % sel.info.text)
	sel._on_chosen("frosch")
	check(sel.info.text.contains("Ende von Welt 3"), "Frosch gesperrt: nennt „Ende von Welt 3“ (%s)" % sel.info.text)
	sel._on_chosen("bleistift")
	check(gs.setting("skin") == "bleistift" and sel.info.text.contains("gewählt"), "freier Skin lässt sich wählen")
	# Zeit je Bild mit elf echten Inkys (CPU; die GPU zeigt s1_shot im Fenster)
	var t0 := Time.get_ticks_usec()
	for i in 60:
		await process_frame
	var ms := float(Time.get_ticks_usec() - t0) / 60000.0
	print("     Auswahl: %.2f ms je Bild (Skripte, headless)" % ms)
	check(ms < 12.0, "elf Inkys mit Effekten: unter 12 ms je Bild (%.2f)" % ms)
	gs.settings["skin"] = "schwarz"

func _tools() -> void:
	print("== Werkzeuge ==")
	check(FileAccess.file_exists("res://../tools/dev/s1_shot.gd") and FileAccess.file_exists("res://../tools/dev/make_inky_anchor.py")
		and FileAccess.file_exists("res://data/inky_anker.json"), "s1_shot.gd, make_inky_anchor.py und inky_anker.json liegen da")
