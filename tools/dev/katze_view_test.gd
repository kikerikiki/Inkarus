extends SceneTree

## Lauf N6, Strang K, Teil 1: Skin „Neun Leben“ (Katze, eigene Streifen statt Shader).
##   1.2  Deckung: je Bild jeder genutzten Animation die untere Bildhälfte (Alpha-Maske) gegen das Original, Toleranz 2 px;
##        Figur im Spiel an derselben Stelle und in derselben Größe wie Inky (Raum, Karte, Menü)
##   1.3  Animationen ohne Katzenblatt (Wurf, Einsaugen) zeigen IDLE Bild 1, in Länge und Tempo des Originals
##   1.4  Die Streifen werden nur gelesen, wenn der Skin gebaut wird
##   1.5  keine Träne, Verblassen bei wenig Tinte wie Inky, Papierrand folgt der Silhouette
##   1.6  Echo: IDLE Bild 1 als Figur, frisch (nass, Lache, wächst) und eingetrocknet
##   1.7  Pfotenspur beim Laufen im Raum, unter den Objekten, 40 %, 1,2 s; bei „Bewegung reduzieren“ keine
##   1.8  Name (DE/EN), Freischaltung (erster Tropfen-Stern in Welt 1), Karte zeigen, nicht anlegen, Migration
##   export APPDATA="C:\dev\Inkarus\build\n6\k\appdata"
##   godot --headless --fixed-fps 60 --path game --script res://../tools/dev/katze_view_test.gd
## Exit-Code 0 = alles grün.

const KATZE := "res://textures/player/skins/katze"
const ORIG := "res://textures/player/anim"
const ROOM_FILE := "C:/dev/Inkarus/build/n6/k/raum_test.txt"
const ROOM := "# name: N6K\n# par: 1\n# ink: 3\n##########\n#........#\n#........#\n#........#\n#S......E#\n##########\n"
const SAVE := "user://katze_view_test.save"
const SIX := ["idle", "run", "jump", "fall", "land", "death"]
const PAD := 12

var failures := 0
var gs: Node
var SK: GDScript
var ISP: GDScript
var ES: GDScript
var IT: GDScript
var SFX: GDScript
var cls: GDScript
var ink: Node
var scene: Node

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	ink = root.get_node("Ink")
	gs.save_path = SAVE
	gs.wipe()
	gs.settings["reduce_motion"] = false
	SK = load("res://scripts/universally/skins.gd")
	ISP = load("res://scripts/ui/inky_sprite.gd")
	ES = load("res://scripts/puzzle/echo_sprite.gd")
	IT = load("res://scripts/ui/inky_traits.gd")
	SFX = load("res://scripts/ui/skin_fx.gd")
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	SK.set("all_free", true)    # bis zur Freischaltung (1.8): alle Skins gelten als frei, nur Bilder je Skin
	create_timer(240).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	_daten()
	_deckung()
	await _sprite()
	await _raum()
	await _echo()
	await _pfoten()
	await _freischaltung()
	gs.wipe()
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- Daten

func _meta(dir: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(dir + "/meta.json"))

func _daten() -> void:
	print("== 1.8: Name, Daten, Streifen ==")
	var def: Dictionary = SK.get_skin("katze")
	check(str(def.get("id", "")) == "katze" and str(def["name"]) == "Neun Leben", "skins.json: katze, Name „Neun Leben“")
	check(not SK.uses_shader("katze") and SK.has_own_strips("katze") and SK.strips_dir("katze") == KATZE,
		"kein Shader, eigene Streifen in " + KATZE)
	check(not SK.has_own_strips("schwarz") and not SK.has_own_strips("frosch") and not SK.has_own_strips("tusche"), "alle anderen Skins ohne eigene Streifen")
	TranslationServer.set_locale("en")
	var en: String = SK.display_name("katze")
	TranslationServer.set_locale("de")
	var de: String = SK.display_name("katze")
	check(de == "Neun Leben" and en == "Nine Lives", "Name DE/EN: %s / %s" % [de, en])
	check(SK.stars_needed("katze") == -1 and not bool(def.get("anlegen", true)) and not SK.wear_on_unlock("katze") and SK.wear_on_unlock("frosch"),
		"keine Sternschwelle, wird nicht von selbst angelegt (alle anderen schon)")
	TranslationServer.set_locale("en")
	var cond_en: String = SK.condition_text("katze")
	TranslationServer.set_locale("de")
	check(SK.condition_text("katze") == "Tropfen-Stern in Welt 1" and cond_en == "Drop star in World 1", "Bedingung DE/EN: %s / %s" % [SK.condition_text("katze"), cond_en])
	check(gs.SAVE_VERSION == 9, "Spielstandversion bleibt 9 (die Freischaltung wird aus dem Fortschritt gelesen)")
	var km := _meta(KATZE)
	var om := _meta(ORIG)
	check(int(km["frame_w"]) == int(om["frame_w"]) and int(km["frame_h"]) == int(om["frame_h"]) and int(km["char_h"]) == int(om["char_h"]),
		"logisches Bild, Fußlinie, Figurhöhe wie Inky (%d x %d, %d)" % [int(km["frame_w"]), int(km["frame_h"]), int(km["char_h"])])
	check(int(km["cell_w"]) == 96 + 2 * PAD and int(km["cell_h"]) == 96 + 2 * PAD and int(km["pad"]) == PAD, "Bild im Streifen: 120 x 120, Rand 12")
	var counts := true
	for a: String in SIX:
		var kd: Dictionary = km["anims"][a]
		var od: Dictionary = om["anims"][a]
		counts = counts and int(kd["frames"]) == int(od["frames"]) and float(kd["fps"]) == float(od["fps"]) and bool(kd["loop"]) == bool(od["loop"])
		var img := Image.load_from_file(ProjectSettings.globalize_path("%s/%s.png" % [KATZE, a]))
		counts = counts and img != null and img.get_width() == 120 * int(kd["frames"]) and img.get_height() == 120
	check(counts, "sechs Animationen (idle, run, jump, fall, land, death): Bildzahl, Tempo, Schleife wie das Original, Streifen so breit wie Bilder * 120")
	# Lauf N18b: Wurf und Einsaugen sind gezeichnet (n18b_wurf_anim.py), vorher zeigten sie IDLE Bild 1.
	var own := true
	for a: String in ["throw", "suck"]:
		var od: Dictionary = om["anims"][a]
		var kd: Dictionary = km["anims"].get(a, {})
		own = own and int(kd.get("frames", 0)) == int(od["frames"]) and float(kd.get("fps", 0)) == float(od["fps"]) and bool(kd.get("loop", true)) == bool(od["loop"])
		var img := Image.load_from_file(ProjectSettings.globalize_path("%s/%s.png" % [KATZE, a]))
		own = own and img != null and img.get_width() == 120 * int(od["frames"]) and img.get_height() == 120
	check(own, "Wurf und Einsaugen: eigene Katzenblätter, Bildzahl, Tempo und Schleife wie das Original")

func _same(a: Texture2D, b: Texture2D) -> bool:
	return a.get_image().get_data() == b.get_image().get_data()

# ---------------------------------------------------------------- 1.2 Deckung

func _mask(img: Image, x0: int, y0: int, w: int, h: int) -> PackedByteArray:
	var m := PackedByteArray()
	m.resize(w * h)
	for y in h:
		for x in w:
			m[y * w + x] = 1 if img.get_pixel(x0 + x, y0 + y).a > 0.5 else 0
	return m

## Maske um `r` Pixel (Chebyshev) gedehnt.
func _grow(m: PackedByteArray, w: int, h: int, r: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(w * h)
	for y in h:
		for x in w:
			if m[y * w + x] == 0:
				continue
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var xx := x + dx
					var yy := y + dy
					if xx >= 0 and xx < w and yy >= 0 and yy < h:
						out[yy * w + xx] = 1
	return out

## Die Bilder, bei denen die Katzenblätter Teile des Originals nicht mitbringen (Inky ist dort ein Klumpen ohne Katzenteile, so geliefert,
## katze.json: bilder_ohne_katzenteile): Das Original darf dort zu 35 % herausragen.
const KNOWN_PARTIAL := {"death": [4, 5, 6]}

func _deckung() -> void:
	print("== 1.2: Deckung mit dem Original (untere Bildhälfte, Toleranz 2 px) ==")
	var km := _meta(KATZE)
	var worst_in := 1.0
	var worst_out := 1.0
	var bad: Array = []
	var frames_total := 0
	for a: String in SIX:
		var k := Image.load_from_file(ProjectSettings.globalize_path("%s/%s.png" % [KATZE, a]))
		var o := Image.load_from_file(ProjectSettings.globalize_path("%s/%s.png" % [ORIG, a]))
		k.convert(Image.FORMAT_RGBA8)
		o.convert(Image.FORMAT_RGBA8)
		for i in int(km["anims"][a]["frames"]):
			frames_total += 1
			var km_ := _mask(k, i * 120 + PAD, PAD + 48, 96, 48)
			var om_ := _mask(o, i * 96, 48, 96, 48)
			var kd := _grow(km_, 96, 48, 2)
			var od := _grow(om_, 96, 48, 2)
			var ks := 0
			var os_ := 0
			var k_in := 0
			var o_in := 0
			for p in 96 * 48:
				if km_[p] == 1:
					ks += 1
					k_in += od[p]
				if om_[p] == 1:
					os_ += 1
					o_in += kd[p]
			if ks == 0 and os_ == 0:
				continue    # land 0: nur ein Fragment, wird übersprungen
			var share_k := float(k_in) / float(maxi(ks, 1))    # Anteil der Katze, der im Original liegt (Ohren, Schwanz, Schnurrhaare sind mehr)
			var share_o := float(o_in) / float(maxi(os_, 1))   # Anteil des Originals, der von der Katze gedeckt wird
			var partial: bool = (KNOWN_PARTIAL.get(a, []) as Array).has(i)
			var need_o := 0.65 if partial else 0.90
			if not partial:
				worst_in = minf(worst_in, share_k)
				worst_out = minf(worst_out, share_o)
			if share_k < 0.92 or share_o < need_o:
				bad.append("%s %d (%.2f / %.2f)" % [a, i, share_k, share_o])
	check(bad.is_empty(), "%d Bilder: Katze liegt zu >= 92 %% im Original (schlechtester Wert %.3f), Original zu >= 90 %% in der Katze (%.3f), bekannte Teilbilder >= 65 %% (Ausreißer: %s)" % [frames_total, worst_in, worst_out, str(bad)])

# ---------------------------------------------------------------- 1.3 / 1.4 Sprite

func _sprite() -> void:
	print("== 1.3/1.4: Sprite, nur beim Bauen geladen ==")
	gs.notes["seq:welt3"] = true
	gs.settings["skin"] = "katze"
	check(not ResourceLoader.has_cached(KATZE + "/idle.png"), "die Streifen sind nicht geladen, bevor der Skin gebaut wird")
	var plain: AnimatedSprite2D = ISP.call("build", 100.0, "schwarz")
	var frosch: AnimatedSprite2D = ISP.call("build", 100.0, "frosch")
	check(not ResourceLoader.has_cached(KATZE + "/idle.png") and not ResourceLoader.has_cached(KATZE + "/run.png"), "Inky und die anderen Skins laden sie nie")
	var cat: AnimatedSprite2D = ISP.call("build", 100.0, "katze")
	check(ResourceLoader.has_cached(KATZE + "/idle.png"), "gebaut: die Streifen sind da")
	check(cat.scale == plain.scale and cat.offset == plain.offset, "gleicher Maßstab (%s) und gleiche Fußlinie (%s) wie Inky" % [str(cat.scale), str(cat.offset)])
	var base := ISP.call("read_meta", ORIG) as Dictionary
	var ok := true
	for a: String in base["anims"]:
		var want := a in SIX or a in ["throw", "suck"]
		if cat.sprite_frames.has_animation(a) != want:
			ok = false
			continue
		if want:
			ok = ok and cat.sprite_frames.get_frame_count(a) == plain.sprite_frames.get_frame_count(a) \
				and is_equal_approx(cat.sprite_frames.get_animation_speed(a), plain.sprite_frames.get_animation_speed(a)) \
				and cat.sprite_frames.get_animation_loop(a) == plain.sprite_frames.get_animation_loop(a)
	check(ok, "Animationen wie Inky in Bildzahl, Tempo und Schleife (idle ... death, Wurf und Einsaugen); nichts Fremdes dabei")
	var t0 := cat.sprite_frames.get_frame_texture("throw", 0)
	var t9 := cat.sprite_frames.get_frame_texture("throw", 9)
	var s0 := cat.sprite_frames.get_frame_texture("suck", 3)
	var i0 := cat.sprite_frames.get_frame_texture("idle", 0)
	check(t0 != i0 and s0 != i0, "Wurf und Einsaugen sind eigene Bilder, nicht IDLE Bild 1")
	check(_same(t0, i0) and _same(t9, i0) and _same(cat.sprite_frames.get_frame_texture("suck", 7), i0), "ihr erstes und letztes Bild gleicht IDLE Bild 1 Pixel für Pixel (kein Sprung)")
	check(not _same(cat.sprite_frames.get_frame_texture("throw", 4), i0) and not _same(s0, i0), "dazwischen bewegt sich die Katze")
	check(int(cat.get_meta("pad", 0)) == PAD and int(plain.get_meta("pad", 0)) == 0, "Rand (pad) am Sprite gesetzt, bei Inky 0")
	check(cat.material is ShaderMaterial and (cat.material as ShaderMaterial).shader.resource_path.ends_with("ink_tint.gdshader"),
		"gezeichnet mit dem Tinten-Shader in der Skin-Farbe (kein Skin-Shader)")
	# Träne: nur beim normalen Inky, in der Karte (Bildfolge von Welt 3 gesehen) und im Raum von Welt 4 und 5
	var tm: Node = cat.get_node_or_null("Merkmale")
	check(tm != null and tm.get("tear") == null, "Menü: keine Träne bei Neun Leben")
	var pm: Node = plain.get_node_or_null("Merkmale")
	check(pm != null and pm.get("tear") != null, "Gegenprobe: der normale Inky hat sie (Menü)")
	for w: int in [4, 5]:
		var spr: AnimatedSprite2D = ISP.call("build", 100.0, "katze")
		var old := spr.get_node_or_null("Merkmale")
		spr.remove_child(old)
		old.free()
		var t: Node = IT.call("attach", spr, w, 1)
		check(t.get("tear") == null, "Raum Welt %d: keine Träne" % w)
		spr.free()
	# Einheiten der Effekte und Merkmale: das 96er Bild, nicht die Zelle mit Rand
	root.add_child(cat)
	await process_frame
	var fx: Node = SFX.call("of", cat)
	check(fx != null and (fx.get("_frame_size") as Vector2) == Vector2(96, 96), "Effekt rechnet im 96er Bild (nicht in der Zelle mit Rand): %s" % str(fx.get("_frame_size")))
	check(is_equal_approx(float(cat.get_node("Merkmale").get("_frame_w")), 96.0), "Merkmale rechnen im 96er Bild")
	# Papierrand
	var WM: GDScript = load("res://scripts/ui/world_map.gd")
	WM.call("_outline", cat)
	await process_frame
	await process_frame
	var rim := cat.get_node_or_null("Rim")
	var body: AnimatedSprite2D = rim.get_node_or_null("Koerper") if rim != null else null
	check(body != null and body.sprite_frames == cat.sprite_frames and rim.get("show_behind_parent") == true,
		"Papierrand hinter Inky, zeichnet die Katzenbilder (Ohren, Schwanz, Schnurrhaare mit)")
	check(not cat.has_node("Rim/HeadRim"), "kein eigener Kopf-Rand (Katze: eine Form)")
	if DisplayServer.get_name() != "headless":
		await _rim_pixel(cat)
	cat.queue_free()
	plain.free()
	frosch.free()

## Mit Fenster: Jeder dunkle Punkt der Katze (Ohren, Schwanz, Schnurrhaare) hat Papierrand ringsum.
func _rim_pixel(cat: AnimatedSprite2D) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 320)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	root.remove_child(cat)
	vp.add_child(cat)
	cat.position = Vector2(160, 270)
	cat.play("idle")
	cat.pause()
	cat.frame = 0
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var dark := 0
	var bare := 0
	var tail := 0
	for y in range(3, img.get_height() - 3):
		for x in range(3, img.get_width() - 3):
			var c := img.get_pixel(x, y)
			if c.a < 0.9 or c.v > 0.35:
				continue
			dark += 1
			var open := false
			for d: Vector2i in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3), Vector2i(2, 2), Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2)]:
				if img.get_pixel(x + d.x, y + d.y).a < 0.5:
					open = true
					break
			if open:
				bare += 1
			if x < 120:
				tail += 1
	check(dark > 3000 and bare <= 20, "Bild: der Papierrand umschließt die ganze Katze (%d dunkle Punkte, %d ohne Rand ringsum, davon links %d Schwanzpunkte)" % [dark, bare, tail])
	root.remove_child(vp)
	vp.queue_free()

# ---------------------------------------------------------------- Raum

func _open(world := 1) -> void:
	var f := FileAccess.open(ROOM_FILE, FileAccess.WRITE)
	f.store_string(ROOM)
	f.close()
	cls.set("theme_override_world", world)
	cls.set("next_level_path", ROOM_FILE)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	await create_timer(0.3).timeout

func _settle() -> void:
	for i in 1500:
		await process_frame
		if not scene._busy:
			break
	await create_timer(0.2).timeout

func _raum() -> void:
	print("== 1.2/1.5: im Raum an derselben Stelle wie Inky, Verblassen ==")
	gs.settings["skin"] = "schwarz"
	await _open(1)
	var p_pos: Vector2 = scene.player_sprite.position
	var p_scale: Vector2 = scene.player_sprite.scale
	var p_off: Vector2 = scene.player_sprite.offset
	var p_global: Vector2 = scene.player_sprite.global_position
	var p_art: Vector2 = scene.player_art_point(Vector2(60, 40))
	gs.settings["skin"] = "katze"
	await _open(1)
	var spr: AnimatedSprite2D = scene.player_sprite
	check(spr.position == p_pos and spr.scale == p_scale and spr.offset == p_off and spr.global_position == p_global,
		"Raum: Lage %s, Maßstab %s, Fußlinie %s wie Inky" % [str(spr.position), str(spr.scale), str(spr.offset)])
	check(scene.player_art_point(Vector2(60, 40)).is_equal_approx(p_art), "Punkte im 96er Bild (Abwurf, Auffangen) liegen an derselben Stelle")
	check(str(spr.get_meta("skin_id")) == "katze" and spr.sprite_frames.has_animation("throw"), "Skin angezogen, Wurf spielt (geliehenes Bild)")
	check(spr.get_node_or_null("Effekt") != null and spr.get_node_or_null("Merkmale") != null, "Effekt (Pfoten) und Merkmale hängen am Sprite")
	# Verblassen wie Inky
	ink.budget = 4
	ink.report(0)
	await create_timer(0.4).timeout
	var a0: float = spr.modulate.a
	ink.report(2)
	await create_timer(0.4).timeout
	var a2: float = spr.modulate.a
	ink.report(4)
	await create_timer(0.4).timeout
	var a4: float = spr.modulate.a
	check(absf(a0 - 1.0) < 0.01 and a2 < a0 and a4 < a2 and absf(a4 - 0.4) < 0.01, "Verblassen bei wenig Tinte: 1,0 -> %.2f -> %.2f (Ziel 0,40 wie Inky)" % [a2, a4])
	ink.report(0)
	# Skin-Wechsel im Raum (Siegbildschirm): Streifen kommen und gehen
	gs.settings["skin"] = "schwarz"
	scene.sync_player_skin()
	check(not spr.sprite_frames.get_frame_texture("idle", 0).get_size().is_equal_approx(Vector2(120, 120)) and int(spr.get_meta("pad", 0)) == 0,
		"Wechsel zu Inky: normale Streifen, Rand 0")
	gs.settings["skin"] = "katze"
	scene.sync_player_skin()
	check(spr.sprite_frames.get_frame_texture("idle", 0).get_size().is_equal_approx(Vector2(120, 120)) and int(spr.get_meta("pad", 0)) == PAD and spr.position == p_pos and is_equal_approx(spr.scale.y, p_scale.y) and scene.player_scale == p_scale,
		"Wechsel zu Neun Leben: Streifen mit Rand, gleiche Lage und Größe")

# ---------------------------------------------------------------- Echo

func _echo() -> void:
	print("== 1.6: Echo (IDLE Bild 1, frisch und eingetrocknet) ==")
	gs.settings["skin"] = "katze"
	var km := _meta(KATZE)
	var e: Node = ES.call("make", 1)
	scene.current_room()._objects.add_child(e)
	var fr: SpriteFrames = e.fig.sprite_frames
	check(fr.get_frame_count(ES.A_SPAWN) == 7 and fr.get_frame_count(ES.A_DRYING) == 5 and fr.get_frame_count(ES.A_DRY) == 1 and fr.get_frame_count(ES.A_DISSOLVE) == 8,
		"Bilder je Zustand wie beim Inky-Echo (Entstehen 7, Trocknen 5, trocken 1, Zerfließen 8)")
	var spawn_tex := fr.get_frame_texture(ES.A_SPAWN, 4) as AtlasTexture
	var dry_tex := fr.get_frame_texture(ES.A_DRY, 0) as AtlasTexture
	check(spawn_tex != null and spawn_tex.atlas.resource_path.contains("/skins/katze/") and dry_tex.atlas.resource_path.contains("/skins/katze/"),
		"Bilder aus den Echo-Streifen der Katze (%s)" % (dry_tex.atlas.resource_path if dry_tex != null else "-"))
	# die Figur im trockenen Echo ist IDLE Bild 1
	var idle0 := Image.load_from_file(ProjectSettings.globalize_path(KATZE + "/idle.png")).get_region(Rect2i(0, 0, 120, 120))
	var dry := Image.load_from_file(ProjectSettings.globalize_path(KATZE + "/echo_dry.png"))
	var same := true
	for y in 120:
		for x in 120:
			if absf(idle0.get_pixel(x, y).a - dry.get_pixel(x, y).a) > 0.01:
				same = false
	check(same, "echo_dry = IDLE Bild 1 der Katze (Alphakanal gleich)")
	# Lage wie beim Inky-Echo
	gs.settings["skin"] = "schwarz"
	var e0: Node = ES.call("make", 1)
	check(e.fig.position == e0.fig.position and e.fig.scale == e0.fig.scale, "Lage und Maßstab des Echos wie beim Inky-Echo")
	e0.free()
	gs.settings["skin"] = "katze"
	e.settle(true)
	check(e.fig.animation == ES.A_WET and e.fig.material is ShaderMaterial, "frisch (nass): Bild in der Tinte der Skin-Farbe")
	var wet_mat: ShaderMaterial = e.fig.material
	e.settle(false)
	check(e.fig.animation == ES.A_DRY and e.fig.material is ShaderMaterial and e.fig.material != wet_mat, "eingetrocknet: gedeckter Ton (anderes Material als frisch)")
	var mid: ShaderMaterial = SK.echo_material("katze", 0.4)
	check(mid != null and float(mid.get_shader_parameter("wetness")) == 0.4, "Zwischenstufen beim Trocknen: Wetness-Stufen")
	e.spawn(false)
	check(e.fig.animation == ES.A_SPAWN and e.phase == "spawn", "Entstehen spielt")
	e.dissolve()
	check(e.phase == "dissolve", "Zerfließen spielt")
	check(km["echo"].has("echo_spawn") and km["echo"].has("echo_dry") and km["echo"].has("echo_dissolve"), "meta.json nennt die drei Echo-Streifen")
	e.queue_free()

# ---------------------------------------------------------------- Pfoten

func _paws() -> int:
	var n := 0
	for c in scene.current_room().floor_stains.get_children():
		if c.has_method("_ellipse"):
			n += 1
	return n

func _pfoten() -> void:
	print("== 1.7: Pfotenspur ==")
	gs.settings["skin"] = "katze"
	gs.settings["reduce_motion"] = false
	await _open(1)
	var room: Node = scene.current_room()
	check(room.get_children().find(room.floor_stains) < room.get_children().find(room._objects) and room.get_children().find(room.floor_stains) < room.get_children().find(room.board) + 1,
		"die Spur liegt auf dem Boden des Raums, unter Objekten und Echos")
	scene.act_step(1)
	var seen := 0
	var alpha_max := 0.0
	for i in 90:
		await process_frame
		seen = maxi(seen, _paws())
		for c in room.floor_stains.get_children():
			alpha_max = maxf(alpha_max, (c as CanvasItem).modulate.a)
		if not scene._busy and i > 20:
			break
	check(seen >= 1, "beim Laufen entstehen Abdrücke (höchstens gleichzeitig %d)" % seen)
	check(alpha_max <= 0.4001 and alpha_max > 0.2, "Deckkraft höchstens 40 %% (%.2f)" % alpha_max)
	await _settle()
	await create_timer(1.4).timeout
	check(_paws() == 0, "nach 1,2 s sind sie verblasst und weg (übrig: %d)" % _paws())
	# Bewegung reduzieren: keine Spur
	gs.settings["reduce_motion"] = true
	gs.changed.emit()
	await _open(1)
	scene.act_step(1)
	var reduced_seen := 0
	for i in 90:
		await process_frame
		reduced_seen = maxi(reduced_seen, _paws())
	check(reduced_seen == 0, "„Bewegung reduzieren“: keine Pfoten")
	gs.settings["reduce_motion"] = false
	gs.changed.emit()
	# anderer Skin: keine Spur
	gs.settings["skin"] = "schwarz"
	await _open(1)
	scene.act_step(1)
	var plain_seen := 0
	for i in 90:
		await process_frame
		plain_seen = maxi(plain_seen, _paws())
	check(plain_seen == 0, "Inky: keine Pfoten")
	gs.settings["skin"] = "katze"

# ---------------------------------------------------------------- Freischaltung

func _write(data: Dictionary) -> void:
	var f := FileAccess.open(gs.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f = null

func _freischaltung() -> void:
	print("== 1.8: Freischaltung mit dem ersten Tropfen-Stern in Welt 1, Karte zeigen, nicht anlegen, Migration ==")
	var SR: GDScript = load("res://scripts/ui/skin_reveal.gd")
	SK.set("all_free", false)
	gs.wipe()
	gs.settings["skin"] = "schwarz"
	check(not SK.is_unlocked("katze") and not gs.skin_free("katze"), "ohne Tropfen-Stern gesperrt")
	gs.progress["w02_03"] = {"done": true, "thrifty": true, "drop": true}
	gs.progress["w01_04"] = {"done": true, "thrifty": true, "drop": false}
	check(not SK.is_unlocked("katze"), "Tropfen-Stern in Welt 2 und kein Stern in Welt 1 zählen nicht")
	check(SK.missing_text("katze") == "Tropfen-Stern in Welt 1", "gesperrt: „%s“" % SK.missing_text("katze"))
	gs.progress["w01_07"] = {"done": true, "thrifty": false, "drop": true}
	check(SK.is_unlocked("katze"), "ein Tropfen-Stern in Welt 1 (irgendein Level) schaltet ihn frei")
	check(SK.newly_unlocked().has("katze") and SR.call("pending_for_win").has("katze"), "die Karte kommt (Siegbildschirm: neuer Skin)")
	var from: String = SR.call("claim", ["katze"] as Array[String])
	check(from == "schwarz" and gs.skin_shown("katze") and str(gs.setting("skin")) == "schwarz" and SK.current_id() == "schwarz",
		"Karte gezeigt, gemerkt, aber NICHT angelegt (getragen: %s)" % SK.current_id())
	check(not SK.newly_unlocked().has("katze"), "die Karte kommt nur einmal")
	check(SK.select("katze") and SK.current_id() == "katze", "in der Skin-Auswahl wählbar")
	# mehrere neue Skins: der andere wird angelegt, die Katze nicht
	gs.settings["skin"] = "schwarz"
	var both := ["katze", "bleistift"] as Array[String]
	gs.skins_shown = {}
	gs.skins_kept["bleistift"] = true
	SR.call("claim", both)
	check(SK.current_id() == "bleistift", "zusammen mit einem anderen neuen Skin: der andere wird angelegt (%s)" % SK.current_id())
	# Migration: ein vorhandener Spielstand (Version 9) mit einem Tropfen-Stern in Welt 1, ohne Katze zu kennen
	gs.settings["skin"] = "schwarz"
	var levels := {}
	for n in range(1, 6):
		levels["w01_%02d" % n] = {"done": true, "thrifty": true, "drop": n == 3, "room": 0, "run_thrifty": true, "run_drop": false}
	_write({"version": gs.SAVE_VERSION, "levels": levels, "secrets": {}, "notes": {"seq:welt1": true},
		"settings": {"skin": "schwarz"}, "skins_shown": {"bleistift": true}, "skins_kept": {}})
	gs._load(false)
	check(SK.is_unlocked("katze") and SK.newly_unlocked().has("katze") and not gs.skin_shown("katze"), "Spielstand mit Stern: frei, Karte steht noch aus")
	check(SK.current_id() == "schwarz" and str(gs.settings["skin"]) == "schwarz", "und wird nicht angelegt")
	var none := {}
	for n in range(1, 6):
		none["w01_%02d" % n] = {"done": true, "thrifty": true, "drop": false, "room": 0, "run_thrifty": true, "run_drop": false}
	_write({"version": gs.SAVE_VERSION, "levels": none, "secrets": {}, "notes": {}, "settings": {"skin": "katze"}, "skins_shown": {}, "skins_kept": {}})
	gs._load(false)
	check(not SK.is_unlocked("katze") and SK.current_id() == "schwarz", "Spielstand ohne Tropfen-Stern: gesperrt; ein dort gewählter Skin fällt auf Inky zurück")
	SK.set("all_free", false)
