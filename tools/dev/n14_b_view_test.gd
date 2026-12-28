extends SceneTree

## Lauf N14, Strang B: Skins.
##   B1  Bambus ist weg (Liste, Freischaltung, Texte, Shader, Effekt); ein Stand mit gewähltem Bambus fällt auf Inky zurück,
##       ein Stand mit freigeschaltetem (gezeigtem, behaltenem) Bambus lädt ohne Fehler; der Welt-5-Stern zählt, schaltet nichts frei
##   B2  Gefaltete Hoffnung (origami): fertige Bilder statt Shader. Größe und Fußlinie gegen Inky gemessen (Streifen und im Spiel),
##       Falt-Knick beim Gehen (jeder zweite Schritt, 0,3 s, halbe Deckkraft) und beim Werfen (volle Deckkraft), Inky klappt
##       zusammen (100 -> 78 -> 100 % in 0,18 s), das Echo entfaltet sich beim Landen (60 -> 100 % in 0,2 s), „Bewegung
##       reduzieren“ lässt alles weg; Echos zeigen die Origami-Figur
##   B3  Am Levelende „Wechseln“ / „Behalten“ (englisch „Switch“ / „Keep“), beide Wege, mehrere Skins nacheinander,
##       „Weiter“ erst nach der letzten Antwort
##   export APPDATA="C:\dev\Inkarus\build\n14\b\appdata"
##   godot --headless --fixed-fps 60 --path game --script res://../tools/dev/n14_b_view_test.gd
## Exit-Code 0 = alles grün.

const ORI := "res://textures/player/skins/origami"
const ANIM := "res://textures/player/anim"
const SAVE := "user://n14_b_view_test.save"
const ROOM_FILE := "C:/dev/Inkarus/build/n14/b/raum_test.txt"
const ROOM := "# name: N14B\n# par: 1\n# ink: 3\n##########\n#........#\n#........#\n#........#\n#S......E#\n##########\n"
const SIX := ["idle", "run", "jump", "fall", "land", "death"]

var failures := 0
var gs: Node
var SK: GDScript
var ISP: GDScript
var ES: GDScript
var SR: GDScript
var cls: GDScript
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
	gs.save_path = SAVE
	gs.wipe()
	gs.settings["reduce_motion"] = false
	SK = load("res://scripts/universally/skins.gd")
	ISP = load("res://scripts/ui/inky_sprite.gd")
	ES = load("res://scripts/puzzle/echo_sprite.gd")
	SR = load("res://scripts/ui/skin_reveal.gd")
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	create_timer(300).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	_b1_daten()
	await _b1_staende()
	_b2_streifen()
	await _b2_sprite()
	await _b2_raum()
	await _b2_falten()
	await _b2_echo()
	await _b3()
	gs.wipe()
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

func _meta(dir: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(dir + "/meta.json"))

# ---------------------------------------------------------------- B1

func _b1_daten() -> void:
	print("== B1: Bambus ist weg ==")
	var ids: PackedStringArray = SK.ids()
	check(not ids.has("bambus") and ids.size() == 12, "Skin-Liste: kein Bambus, zwölf Einträge (%d)" % ids.size())
	check(SK.get_skin("bambus")["id"] == "schwarz" and not gs.skin_free("bambus") and gs.skin_def("bambus").is_empty(), "unbekannte Kennung: kein Eintrag, nie frei")
	check(not ResourceLoader.exists("res://shaders/skins/bambus.gdshader") and not ResourceLoader.exists("res://scripts/ui/skins/bambus_fx.gd"),
		"Shader und Effekt des Bambus-Skins sind aus dem Spiel")
	var csv := FileAccess.get_file_as_string("res://i18n/texte.csv")
	check(not csv.contains("SKIN_BAMBUS") and csv.contains("SKIN_ORIGAMI,Gefaltete Hoffnung,Folded Hope"), "Texte: SKIN_BAMBUS weg, Name der Gefalteten Hoffnung bleibt")
	var json := FileAccess.get_file_as_string("res://data/skins.json")
	check(not json.contains("\"id\": \"bambus\""), "skins.json: kein Bambus-Eintrag")
	# der Welt-5-Stern zählt, schaltet aber keinen Skin frei
	gs.wipe()
	var before: int = gs.total_stars()
	gs.progress["w05_01"] = {"done": true, "thrifty": false, "drop": true}
	check(gs.total_stars() > before and SK.newly_unlocked().is_empty(), "Stern in Welt 5 (Tropfen): zählt (%d -> %d), schaltet keinen Skin frei" % [before, gs.total_stars()])
	gs.wipe()
	# Freischaltungen wie in N12
	gs.progress["w01_01"] = {"done": true, "drop": true}
	gs.progress["w02_01"] = {"done": true, "drop": true}
	gs.progress["w04_01"] = {"done": true, "drop": true}
	check(gs.skin_free("katze") and gs.skin_free("asche") and gs.skin_free("regen") and not gs.skin_free("frosch") and not gs.skin_free("morgenlicht"),
		"Tropfen-Sterne in Welt 1, 2 und 4 schalten Neun Leben, Nachglut und Wolke frei, wie in N12")
	gs.wipe()

func _write(data: Dictionary) -> void:
	var f := FileAccess.open(gs.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f = null

func _b1_staende() -> void:
	print("== B1: Spielstände mit Bambus ==")
	var levels := {}
	for n in range(1, 6):
		levels["w05_%02d" % n] = {"done": true, "thrifty": true, "drop": true, "room": 0, "run_thrifty": true, "run_drop": false}
	# 1. gewählter Bambus-Skin (damals frei durch den Stern in Welt 5)
	_write({"version": gs.SAVE_VERSION, "levels": levels, "secrets": {}, "notes": {}, "settings": {"skin": "bambus"},
		"skins_shown": {"bambus": true}, "skins_kept": {}})
	gs._load(false)
	check(str(gs.settings["skin"]) == "schwarz" and SK.current_id() == "schwarz", "gewählter Bambus: Inky (%s)" % SK.current_id())
	# das Zurückfallen ist gespeichert: ein zweites Laden bleibt dabei
	gs._load(false)
	check(SK.current_id() == "schwarz", "und bleibt dabei")
	# 2. freigeschalteter Bambus (gezeigt, behalten), anderer Skin gewählt: lädt, der andere bleibt
	_write({"version": gs.SAVE_VERSION, "levels": levels, "secrets": {}, "notes": {}, "settings": {"skin": "origami"},
		"skins_shown": {"bambus": true, "bleistift": true}, "skins_kept": {"bambus": true, "origami": true}})
	gs._load(false)
	check(SK.current_id() == "origami" and gs.skin_shown("bambus") and not SK.ids().has("bambus"),
		"freigeschalteter Bambus in skins_shown/skins_kept: lädt ohne Fehler, Gefaltete Hoffnung bleibt gewählt (%s)" % SK.current_id())
	check(not SK.newly_unlocked().has("bambus") and SK.newly_unlocked().size() <= 3, "Bambus taucht nirgends als neuer Skin auf (%s)" % str(SK.newly_unlocked()))
	# 3. Skin-Auswahl baut ohne Bambus
	gs.settings["skin"] = "schwarz"
	var sel: Control = load("res://scripts/ui/skin_select.gd").new()
	root.add_child(sel)
	await process_frame
	await process_frame
	var ids_seen: Array[String] = []
	for c: Node in sel.grid.get_children():
		ids_seen.append(str(c.skin_id))
	check(ids_seen.size() == 12 and not ids_seen.has("bambus") and ids_seen.has("origami"), "Skin-Auswahl: zwölf Karten, kein Bambus (%s)" % str(ids_seen))
	sel.queue_free()
	await process_frame
	gs.wipe()
	SK.set("all_free", false)

# ---------------------------------------------------------------- B2: Streifen

func _alpha_box(img: Image, x0: int, w: int) -> Rect2i:
	var x_min := w
	var x_max := -1
	var y_min := img.get_height()
	var y_max := -1
	for y in img.get_height():
		for x in w:
			if img.get_pixel(x0 + x, y).a > 0.5:
				x_min = mini(x_min, x)
				x_max = maxi(x_max, x)
				y_min = mini(y_min, y)
				y_max = maxi(y_max, y)
	if x_max < 0:
		return Rect2i()
	return Rect2i(x_min, y_min, x_max - x_min + 1, y_max - y_min + 1)

func _b2_streifen() -> void:
	print("== B2: Streifen gegen Inky (Größe, Fußlinie) ==")
	var om := _meta(ORI)
	var bm := _meta(ANIM)
	check(int(om["frame_w"]) == 96 and int(om["frame_h"]) == 96 and int(om["char_h"]) == int(bm["char_h"]) and not om.has("pad") and not om.has("cell_w"),
		"logisches Bild 96 x 96, Figurhöhe %d wie Inky, kein Rand" % int(om["char_h"]))
	var counts := true
	for a: String in SIX:
		var od: Dictionary = om["anims"][a]
		var bd: Dictionary = bm["anims"][a]
		counts = counts and int(od["frames"]) == int(bd["frames"]) and float(od["fps"]) == float(bd["fps"]) and bool(od["loop"]) == bool(bd["loop"])
		var img := Image.load_from_file(ProjectSettings.globalize_path("%s/%s.png" % [ORI, a]))
		counts = counts and img != null and img.get_width() == 96 * int(od["frames"]) and img.get_height() == 96
	check(counts, "sechs Animationen (idle, run, jump, fall, land, death): Bildzahl, Tempo, Schleife wie Inky, Streifen so breit wie Bilder * 96")
	check(not om["anims"].has("jump2") and not om["anims"].has("flip"), "JUMP2 und FLIP sind nicht im Spiel (das Spiel benutzt sie nicht)")
	# je Bild: Unterkante (Fußlinie), Oberkante, Mitte gegen Inky
	var worst_foot := 0
	var worst_top := 0
	var worst_h := 0
	var worst_mid := 0.0
	var frames_total := 0
	var worst_name := ""
	for a: String in SIX:
		var o := Image.load_from_file(ProjectSettings.globalize_path("%s/%s.png" % [ORI, a]))
		var b := Image.load_from_file(ProjectSettings.globalize_path("%s/%s.png" % [ANIM, a]))
		o.convert(Image.FORMAT_RGBA8)
		b.convert(Image.FORMAT_RGBA8)
		for i in int(om["anims"][a]["frames"]):
			var ro := _alpha_box(o, i * 96, 96)
			var rb := _alpha_box(b, i * 96, 96)
			if ro.size == Vector2i.ZERO or rb.size == Vector2i.ZERO:
				continue    # land 0: Fragment, wird übersprungen
			frames_total += 1
			var d_foot := absi(ro.end.y - rb.end.y)
			var d_top := absi(ro.position.y - rb.position.y)
			var d_mid := absf((ro.position.x + ro.end.x) * 0.5 - (rb.position.x + rb.end.x) * 0.5)
			if d_foot > worst_foot:
				worst_name = "%s %d" % [a, i]
			worst_foot = maxi(worst_foot, d_foot)
			worst_top = maxi(worst_top, d_top)
			worst_h = maxi(worst_h, absi(ro.size.y - rb.size.y))
			worst_mid = maxf(worst_mid, d_mid)
	print("     %d Bilder: Unterkante höchstens %d px daneben (%s), Oberkante %d, Höhe %d, Mitte %.1f" % [frames_total, worst_foot, worst_name, worst_top, worst_h, worst_mid])
	check(worst_foot <= 2 and worst_top <= 2 and worst_h <= 3 and worst_mid <= 2.5,
		"Fußlinie, Oberkante, Höhe und Mitte jedes Bildes liegen bei Inky (Unterkante <= 2 px, Oberkante <= 2 px, Höhe <= 3 px, Mitte <= 2,5 px)")
	var idle0_o := Image.load_from_file(ProjectSettings.globalize_path(ORI + "/idle.png"))
	var idle0_b := Image.load_from_file(ProjectSettings.globalize_path(ANIM + "/idle.png"))
	idle0_o.convert(Image.FORMAT_RGBA8)
	idle0_b.convert(Image.FORMAT_RGBA8)
	var r0 := _alpha_box(idle0_o, 0, 96)
	var rb0 := _alpha_box(idle0_b, 0, 96)
	check(r0.size.y >= 78 and r0.size.y <= 84 and rb0.size.y >= 78 and rb0.size.y <= 84, "Figurhöhe im Stand: Origami %d, Inky %d (Soll 81)" % [r0.size.y, rb0.size.y])
	var bytes := 0
	var d := DirAccess.open(ORI)
	for f: String in d.get_files():
		if f.ends_with(".png") or f.ends_with(".json"):
			bytes += FileAccess.get_file_as_bytes(ORI + "/" + f).size()
	print("     Skin-Dateien (png + json): %d Bytes" % bytes)
	check(bytes < 700000, "der Skin ist klein: %d Bytes" % bytes)
	var knick := Image.load_from_file(ProjectSettings.globalize_path(ORI + "/falt_knick.png"))
	check(knick != null and knick.get_width() == 576 and knick.get_height() == 96, "falt_knick.png: 6 Bilder zu 96 x 96 (unverändert von der Regie)")
	var echo: Dictionary = om["echo"]
	check(echo["echo_spawn"]["frames"] == 12 and echo["echo_dry"]["frames"] == 1 and echo["echo_dissolve"]["frames"] == 8, "Echo-Streifen: 12 / 1 / 8 Bilder wie bei Neun Leben")

# ---------------------------------------------------------------- B2: Sprite

func _b2_sprite() -> void:
	print("== B2: Sprite im Menü ==")
	var def: Dictionary = SK.get_skin("origami")
	check(str(def["name"]) == "Gefaltete Hoffnung" and int(def["stars"]) == 70 and SK.stars_needed("origami") == 70, "Name und Freischaltung (70 Sterne) bleiben")
	check(not SK.uses_shader("origami") and SK.has_own_strips("origami") and SK.is_plain("origami") and SK.folds("origami"),
		"kein Shader, eigene Streifen, farbig, faltet")
	check(not SK.is_plain("katze") and not SK.folds("katze") and not SK.folds("schwarz"), "nur Gefaltete Hoffnung ist farbig und faltet")
	check(not ResourceLoader.exists("res://shaders/skins/origami.gdshader"), "der alte Shader (Farbtausch) ist weg")
	check(not ResourceLoader.has_cached(ORI + "/idle.png"), "die Streifen sind nicht geladen, bevor der Skin gebaut wird")
	var plain: AnimatedSprite2D = ISP.call("build", 100.0, "schwarz")
	check(not ResourceLoader.has_cached(ORI + "/idle.png"), "Inky lädt sie nie")
	var ori: AnimatedSprite2D = ISP.call("build", 100.0, "origami")
	check(ResourceLoader.has_cached(ORI + "/idle.png"), "gebaut: die Streifen sind da")
	check(ori.scale == plain.scale and ori.offset == plain.offset, "gleicher Maßstab (%s) und gleiche Fußlinie (%s) wie Inky" % [str(ori.scale), str(ori.offset)])
	check(ori.material == null, "gezeichnet ohne Material (fertige Farben, kein Farbtausch)")
	check(SK.body_material("origami") == null and SK.body_material("origami", true) == null and SK.echo_material("origami", 0.0) == null and SK.echo_material("origami", 1.0) == null,
		"auch in Welt 5 (weicher Rand) und bei Echos kein Material")
	var ok := true
	for a: String in ["idle", "run", "jump", "fall", "land", "death", "throw", "suck"]:
		ok = ok and ori.sprite_frames.has_animation(a) and ori.sprite_frames.get_frame_count(a) == plain.sprite_frames.get_frame_count(a) \
			and is_equal_approx(ori.sprite_frames.get_animation_speed(a), plain.sprite_frames.get_animation_speed(a))
	check(ok, "Animationen wie Inky in Bildzahl und Tempo (auch Wurf und Einsaugen)")
	# Lauf N18b: Wurf und Einsaugen sind gezeichnet (n18b_wurf_anim.py), vorher zeigten sie IDLE Bild 1.
	var ruhe: PackedByteArray = ori.sprite_frames.get_frame_texture("idle", 0).get_image().get_data()
	var bild := func(a: String, i: int) -> PackedByteArray: return ori.sprite_frames.get_frame_texture(a, i).get_image().get_data()
	check(bild.call("throw", 0) == ruhe and bild.call("throw", 9) == ruhe and bild.call("suck", 0) == ruhe and bild.call("suck", 7) == ruhe,
		"Wurf und Einsaugen beginnen und enden in IDLE Bild 1 der Origami-Figur")
	check(bild.call("throw", 3) != ruhe and bild.call("suck", 3) != ruhe, "dazwischen bewegt sich die Figur")
	check(int(ori.get_meta("pad", 0)) == 0, "kein Rand (pad 0)")
	var fx: Node = load("res://scripts/ui/skin_fx.gd").call("of", ori)
	check(fx != null and fx.get_script().resource_path.ends_with("origami_fx.gd"), "Effekt: origami_fx.gd (Falt-Knick)")
	plain.free()
	ori.free()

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

func _b2_raum() -> void:
	print("== B2: im Raum an derselben Stelle wie Inky ==")
	SK.set("all_free", true)
	gs.settings["skin"] = "schwarz"
	await _open(1)
	var p_pos: Vector2 = scene.player_sprite.position
	var p_scale: Vector2 = scene.player_sprite.scale
	var p_off: Vector2 = scene.player_sprite.offset
	var p_art: Vector2 = scene.player_art_point(Vector2(60, 40))
	gs.settings["skin"] = "origami"
	await _open(1)
	var spr: AnimatedSprite2D = scene.player_sprite
	check(spr.position == p_pos and spr.scale == p_scale and spr.offset == p_off, "Raum: Lage %s, Maßstab %s, Fußlinie %s wie Inky" % [str(spr.position), str(spr.scale), str(spr.offset)])
	check(scene.player_art_point(Vector2(60, 40)).is_equal_approx(p_art), "Punkte im 96er Bild (Abwurf, Auffangen) liegen an derselben Stelle")
	check(str(spr.get_meta("skin_id")) == "origami" and spr.material == null and spr.get_node_or_null("Effekt") != null, "Skin angezogen: kein Material, Effekt hängt am Sprite")
	# Skin-Wechsel im Raum: Streifen kommen und gehen
	gs.settings["skin"] = "schwarz"
	scene.sync_player_skin()
	check(not (spr.sprite_frames.get_frame_texture("idle", 0) as AtlasTexture).atlas.resource_path.contains("/origami/") and spr.material != null, "Wechsel zu Inky: normale Streifen, Tintenmaterial")
	gs.settings["skin"] = "origami"
	scene.sync_player_skin()
	check((spr.sprite_frames.get_frame_texture("idle", 0) as AtlasTexture).atlas.resource_path.contains("/origami/") and spr.material == null and spr.position == p_pos,
		"Wechsel zu Gefaltete Hoffnung: Origami-Streifen, kein Material, gleiche Lage")
	# Welt 5: weicher Rand ist beim Origami-Skin aus (fertige Bilder)
	await _open(5)
	check(scene.player_sprite.material == null, "Welt 5: Origami ohne Material (kein weicher Rand über den Bildern)")

# ---------------------------------------------------------------- B2: Falten

func _knicks(spr: Node) -> Array:
	var out: Array = []
	for c: Node in spr.get_children():
		if c.name.begins_with("Knick") or c.name.begins_with("@Knick"):
			out.append(c)
	return out

func _set_run(spr: AnimatedSprite2D, frame: int) -> void:
	spr.play("run")
	spr.pause()
	spr.set_frame_and_progress(frame, 0.0)

func _b2_falten() -> void:
	print("== B2: Falt-Animation ==")
	gs.settings["skin"] = "origami"
	gs.settings["reduce_motion"] = false
	gs.changed.emit()
	await _open(1)
	var spr: AnimatedSprite2D = scene.player_sprite
	var fx: Node = spr.get_node("Effekt")
	# (a) Gehen: der Lauf hat zehn Bilder, Schritte bei Bild 0 und 5; jeder zweite Schritt gibt einen Knick
	spr.play("idle")
	await process_frame
	await process_frame
	check(_knicks(spr).is_empty(), "im Stand kein Knick")
	# der Lauf spielt wirklich (14 Bilder/s, zehn Bilder = zwei Schritte): 1,5 s = 21 Bilder = rund vier Schritte
	var ids_seen := {}
	var alpha_ok := true
	var under_ok := true
	var life := 0.0
	var foot_ok := true
	# Im Raum folgen die Füße dem Weg (speed_scale 0), also wirklich gehen: sechs Felder nach rechts
	scene.act_walk([["m", 1], ["m", 1], ["m", 1], ["m", 1], ["m", 1], ["m", 1]])
	var steps := 0
	var quiet := 0
	for i in 600:
		await process_frame
		steps = maxi(steps, int(fx.get("_steps")))
		for k: AnimatedSprite2D in _knicks(spr):
			if not ids_seen.has(k.get_instance_id()):
				ids_seen[k.get_instance_id()] = true
				alpha_ok = alpha_ok and is_equal_approx(k.modulate.a, 0.5)
				under_ok = under_ok and k.show_behind_parent
				life = float(k.sprite_frames.get_frame_count("a")) / k.sprite_frames.get_animation_speed("a")
				foot_ok = foot_ok and k.position.distance_to(fx.foot_point()) < 30.0
		quiet = quiet + 1 if (i > 20 and not scene._busy) else 0
		if quiet > 8:
			break
	print("     Schritte gezählt: %d, Knicke: %d" % [steps, ids_seen.size()])
	check(steps >= 4 and ids_seen.size() >= 2 and ids_seen.size() <= steps / 2, "sechs Felder gehen (höchstens %d Schritte in Folge): ein Knick bei jedem zweiten Schritt, nicht bei jedem (%d)" % [steps, ids_seen.size()])
	check(alpha_ok and under_ok, "Fuß-Knick: halbe Deckkraft, hinter Inky")
	check(foot_ok, "Fuß-Knick sitzt an den Füßen")
	check(is_equal_approx(life, 0.3), "Knick dauert 0,3 s (6 Bilder, %.2f s)" % life)
	spr.play("idle")
	await create_timer(0.5).timeout
	check(_knicks(spr).is_empty(), "nach 0,3 s sind die Knicke weg")
	await process_frame
	# (b) Werfen im Spiel: Knick an der Hand, volle Deckkraft; Inky klappt zusammen
	await _settle()
	spr.play("idle")
	var base_x := absf(spr.scale.x)
	scene.act_throw(Vector2i(4, 4))
	var min_ratio := 1.0
	var t := 0.0
	var hand_ok := false
	var full_ok := false
	var front_ok := false
	var back_at := -1.0
	var min_at := 0.0
	var landing_scale := 1.0
	var echo_seen := false
	for i in 120:
		await process_frame
		t += 1.0 / 60.0
		var ratio := absf(spr.scale.x) / base_x
		if ratio < min_ratio:
			min_ratio = ratio
			min_at = t
		if t > 0.05 and back_at < 0.0 and ratio >= 0.99 and min_ratio < 0.9:
			back_at = t
		for k: AnimatedSprite2D in _knicks(spr):
			full_ok = is_equal_approx(k.modulate.a, 1.0)
			front_ok = not k.show_behind_parent
			var hand: Vector2 = fx.at96(Vector2(86, 36))
			hand_ok = k.position.distance_to(hand) < 0.5
		for c: Node in scene.effects.get_children():
			if c.get_script() == ES and not echo_seen:
				echo_seen = true
	check(hand_ok and full_ok and front_ok, "Wurf: Knick an Inkys Hand (Punkt 86/36), volle Deckkraft, vor Inky")
	check(min_ratio > 0.76 and min_ratio < 0.8, "Inky klappt zusammen: Breite bis %.0f %% (Soll 78)" % (min_ratio * 100.0))
	check(back_at > 0.0 and back_at - 0.0 < 0.5 and absf(absf(spr.scale.x) - base_x) < 0.01, "und ist wieder 100 %% breit (nach %.2f s, Rest %.4f)" % [back_at, absf(spr.scale.x) / base_x])
	# die Dauer misst ein eigener Lauf mit festem Zeitschritt
	var fx2: Node = fx
	spr.play("idle")
	await process_frame
	await process_frame
	var base2 := spr.scale.x
	fx2.call("fold_shut")
	var samples: Array[float] = []
	for i in 14:
		await process_frame
		samples.append(spr.scale.x / base2)
	var low_i := samples.find(samples.min())
	var back_i := -1
	for i in range(low_i, samples.size()):
		if samples[i] > 0.999:
			back_i = i
			break
	check(back_i >= 9 and back_i <= 13, "Zusammenklappen dauert 0,18 s (zurück nach %d Bildern bei 60/s, Soll 11)" % back_i)
	await _settle()
	# Spiegelung: nach links geworfen bleibt das Zeichen der Skalierung
	spr.scale.x = -absf(spr.scale.x)
	var neg := spr.scale.x
	fx2.call("fold_shut")
	for i in 20:
		await process_frame
	check(is_equal_approx(spr.scale.x, neg), "nach links gewandt: Breite kehrt mit gleichem Vorzeichen zurück")
	spr.scale.x = absf(spr.scale.x)
	# Bewegung reduzieren: nichts. Das Spiel staucht Inky beim Wurf selbst ein wenig; Maßstab ist Inkys Wert.
	gs.settings["reduce_motion"] = true
	gs.changed.emit()
	var mins := {}
	var knicks_reduced := 0
	for skin_id: String in ["schwarz", "origami"]:
		gs.settings["skin"] = skin_id
		await _open(1)
		spr = scene.player_sprite
		var rx := spr.scale.x
		for fr in [0, 5, 0, 5]:
			_set_run(spr, fr)
			await process_frame
			await process_frame
		spr.play("run")
		for i in 60:
			await process_frame
			knicks_reduced = maxi(knicks_reduced, _knicks(spr).size())
		spr.play("idle")
		scene.act_throw(Vector2i(4, 4))
		var mn := 1.0
		for i in 40:
			await process_frame
			knicks_reduced = maxi(knicks_reduced, _knicks(spr).size())
			mn = minf(mn, spr.scale.x / rx)
		mins[skin_id] = mn
	check(knicks_reduced == 0 and absf(float(mins["origami"]) - float(mins["schwarz"])) < 0.002,
		"„Bewegung reduzieren“: kein Knick (%d), kein Zusammenklappen (Origami %.3f, Inky %.3f)" % [knicks_reduced, mins["origami"], mins["schwarz"]])
	gs.settings["reduce_motion"] = false
	gs.changed.emit()
	# Inky und andere Skins: nichts davon
	gs.settings["skin"] = "schwarz"
	await _open(1)
	spr = scene.player_sprite
	for fr in [0, 5, 0, 5]:
		_set_run(spr, fr)
		await process_frame
		await process_frame
	check(_knicks(spr).is_empty() and spr.get_node_or_null("Effekt") == null, "Inky: kein Knick")

# ---------------------------------------------------------------- B2: Echo

func _b2_echo() -> void:
	print("== B2: Echo ==")
	gs.settings["skin"] = "origami"
	gs.settings["reduce_motion"] = false
	gs.changed.emit()
	await _open(1)
	var om := _meta(ORI)
	var room: Node = scene.current_room()
	var e: Node = ES.call("make", 1)
	room._objects.add_child(e)
	var fr: SpriteFrames = e.fig.sprite_frames
	check(fr.get_frame_count(ES.A_SPAWN) == 7 and fr.get_frame_count(ES.A_DRYING) == 5 and fr.get_frame_count(ES.A_DRY) == 1 and fr.get_frame_count(ES.A_DISSOLVE) == 8,
		"Bilder je Zustand wie beim Inky-Echo (Entstehen 7, Trocknen 5, trocken 1, Zerfließen 8)")
	var spawn_tex := fr.get_frame_texture(ES.A_SPAWN, 4) as AtlasTexture
	var dry_tex := fr.get_frame_texture(ES.A_DRY, 0) as AtlasTexture
	check(spawn_tex != null and spawn_tex.atlas.resource_path.contains("/skins/origami/") and dry_tex.atlas.resource_path.contains("/skins/origami/"),
		"Bilder aus den Echo-Streifen des Skins (%s)" % (dry_tex.atlas.resource_path if dry_tex != null else "-"))
	# nass: volle Farben (die Figur von IDLE 1), trocken: entsättigt; beide ohne Material
	var idle := Image.load_from_file(ProjectSettings.globalize_path(ORI + "/idle.png")).get_region(Rect2i(0, 0, 96, 96))
	var wet := Image.load_from_file(ProjectSettings.globalize_path(ORI + "/echo_spawn.png")).get_region(Rect2i(5 * 96, 0, 96, 96))
	var dry := Image.load_from_file(ProjectSettings.globalize_path(ORI + "/echo_dry.png"))
	var same := true
	for y in 96:
		for x in 96:
			if absf(idle.get_pixel(x, y).a - dry.get_pixel(x, y).a) > 0.01 or absf(idle.get_pixel(x, y).r - wet.get_pixel(x, y).r) > 0.01:
				same = false
	check(same, "nasses Echo = IDLE Bild 1 in vollen Farben, trockenes Echo hat dieselbe Form")
	check(_sat(wet) > 0.12 and absf(_sat(dry) / _sat(wet) - 0.7) < 0.05, "nass bunt (Sättigung %.2f), trocken blasser, 70 %% davon (%.2f, Lauf N15)" % [_sat(wet), _sat(dry)])
	e.settle(true)
	check(e.fig.animation == ES.A_WET and e.fig.material == null, "frisch (nass): ohne Material, Figur in Farbe")
	e.settle(false)
	check(e.fig.animation == ES.A_DRY and e.fig.material == null, "eingetrocknet: ohne Material")
	e.queue_free()
	# entfaltet sich beim Landen: Breite 60 -> 100 % in 0,2 s
	var e2: Node = ES.call("make", 1)
	room._objects.add_child(e2)
	e2.settle(false)
	var full := absf(e2.fig.scale.x)
	e2.spawn(false)
	var low := 1.0
	var at_full := -1.0
	var t := 0.0
	var started := -1.0
	for i in 60:
		await process_frame
		t += 1.0 / 60.0
		var r := absf(e2.fig.scale.x) / full
		if r < 0.999 and started < 0.0:
			started = t
		low = minf(low, r)
		if started > 0.0 and r > 0.999 and at_full < 0.0:
			at_full = t
	check(low > 0.58 and low < 0.7, "Echo startet beim Landen mit %.0f %% Breite (Soll 60)" % (low * 100.0))
	check(started > 0.0 and at_full > 0.0 and absf((at_full - started) - 0.2) < 0.06, "und ist nach 0,2 s voll entfaltet (%.2f s)" % (at_full - started))
	e2.queue_free()
	# links gewandt: Vorzeichen bleibt
	var e3: Node = ES.call("make", -1)
	room._objects.add_child(e3)
	e3.spawn(false)
	for i in 40:
		await process_frame
	check(e3.fig.scale.x < 0.0 and is_equal_approx(absf(e3.fig.scale.x), absf(e2.fig.scale.x) if is_instance_valid(e2) else absf(e3.fig.scale.x)), "nach links gewandt: Breite und Vorzeichen stimmen")
	e3.queue_free()
	# ganz im Spiel: Wurf, das Echo landet
	scene.act_throw(Vector2i(4, 4))
	var echo: Node = null
	var echo_low := 1.0
	for i in 150:
		await process_frame
		if echo == null:
			for c: Node in room._objects.get_children():
				if c.get_script() == ES:
					echo = c
		if echo != null and is_instance_valid(echo):
			echo_low = minf(echo_low, absf(echo.fig.scale.x) / ES.art_scale())
	check(echo != null and echo_low < 0.7 and echo_low > 0.55, "im Wurf: das gelandete Echo faltet sich auf (kleinste Breite %.0f %%)" % (echo_low * 100.0))
	await _settle()
	# „Bewegung reduzieren“: kein Entfalten
	gs.settings["reduce_motion"] = true
	gs.changed.emit()
	var e4: Node = ES.call("make", 1)
	room._objects.add_child(e4)
	var w4 := absf(e4.fig.scale.x)
	e4.spawn(false)
	var low4 := 1.0
	for i in 30:
		await process_frame
		low4 = minf(low4, absf(e4.fig.scale.x) / w4)
	check(low4 > 0.999, "„Bewegung reduzieren“: Echo entfaltet sich nicht")
	e4.queue_free()
	gs.settings["reduce_motion"] = false
	gs.changed.emit()
	# Inky-Echo bleibt, wie es war
	gs.settings["skin"] = "schwarz"
	var e5: Node = ES.call("make", 1)
	room._objects.add_child(e5)
	var w5 := absf(e5.fig.scale.x)
	e5.spawn(false)
	var low5 := 1.0
	for i in 20:
		await process_frame
		low5 = minf(low5, absf(e5.fig.scale.x) / w5)
	check(low5 > 0.999 and (e5.fig.sprite_frames.get_frame_texture(ES.A_DRY, 0) as AtlasTexture).atlas.resource_path.contains("/player/anim/"), "Inky: Echo ohne Entfalten, Bilder von Inky")
	e5.queue_free()
	if om.is_empty():
		failures += 1

## Mittlere Sättigung der deckenden Pixel.
func _sat(img: Image) -> float:
	var sum := 0.0
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.9:
				sum += c.s
				n += 1
	return sum / float(maxi(n, 1))

# ---------------------------------------------------------------- B3

func _fresh_win(stars: int) -> Node:
	gs.progress = {}
	gs.skins_shown = {"asche": true} if stars >= 50 else {}   # Nachglut hängt auch an der alten Schwelle (50), hier nicht gefragt
	gs.skins_kept = {}
	gs.settings["skin"] = "schwarz"
	for i in stars / 3:
		gs.progress["x%02d" % i] = {"done": true, "thrifty": true, "drop": true}
	var hud: Node = load("res://scripts/puzzle/level_hud.gd").new()
	root.add_child(hud)
	var fl: Array[bool] = [true, false, true]
	hud.show_level_end("Test", fl, fl, false, false)
	await process_frame
	return hud

func _wait_question(rv: Node) -> bool:
	var n := 0
	while not rv.choice_row.visible and n < 2500 and is_instance_valid(rv):
		await process_frame
		if rv._waiting:
			rv._tapped.emit()
		n += 1
	return rv.choice_row.visible

func _b3() -> void:
	print("== B3: Wechseln / Behalten ==")
	SK.set("all_free", false)
	gs.settings["reduce_motion"] = false
	# 1. ein neuer Skin, Wechseln
	var hud: Node = await _fresh_win(15)
	var rv: Node = hud.win_overlay.find_child("SkinReveal", true, false)
	var cont: Control = hud.win_overlay.find_child("Continue", true, false)
	check(rv != null and rv.ask and gs.skin_shown("bleistift") and str(gs.setting("skin")) == "schwarz", "neuer Skin (Erinnerung): gezeigt gemerkt, aber nicht angezogen")
	check(not rv.choice_row.visible and not cont.is_visible_in_tree(), "vor der Zeichnung: keine Knöpfe, „Weiter“ noch nicht da")
	check(await _wait_question(rv), "nach der Zeichnung erscheinen die zwei Knöpfe darunter")
	check(rv.switch_button.text == "Wechseln" and rv.keep_button.text == "Behalten", "deutsch: Wechseln / Behalten")
	check(rv.switch_button.get_index() < rv.keep_button.get_index() and rv.switch_button.get_parent() == rv.choice_row and rv.choice_row.get_index() > rv.hero_box.get_index(),
		"Reihenfolge: Wechseln links, Behalten rechts, beide unter der Zeichnung")
	var cont_pill: Node = cont.get_node_or_null("Pill")
	check(cont_pill != null and rv.switch_button.get_node_or_null("Pill") != null and rv.keep_button.get_node_or_null("Pill") != null,
		"Knöpfe im Stil der anderen (Tintenpille wie „Weiter“)")
	check(not cont.is_visible_in_tree(), "solange die Frage offen ist, geht es nicht weiter")
	var worn_ids: Array[String] = []
	rv.worn.connect(func(id: String) -> void: worn_ids.append(id))
	rv.switch_button.emit_signal("pressed")
	await process_frame
	check(str(gs.setting("skin")) == "bleistift" and worn_ids == ["bleistift"] and rv.answers == {"bleistift": "switch"}, "Wechseln: der neue Skin ist sofort angelegt")
	check(cont.is_visible_in_tree() and not rv.choice_row.visible, "danach geht es weiter („Weiter“ da, Knöpfe weg)")
	hud.queue_free()
	await process_frame
	gs._load()
	check(str(gs.setting("skin")) == "bleistift" and SR.pending_for_win().is_empty(), "gespeichert: nach dem Neuladen trägt Inky den Skin, keine zweite Frage")
	# 2. Behalten
	hud = await _fresh_win(15)
	rv = hud.win_overlay.find_child("SkinReveal", true, false)
	cont = hud.win_overlay.find_child("Continue", true, false)
	await _wait_question(rv)
	rv.keep_button.emit_signal("pressed")
	await process_frame
	check(str(gs.setting("skin")) == "schwarz" and rv.answers == {"bleistift": "keep"} and cont.is_visible_in_tree(), "Behalten: der bisherige Skin bleibt, es geht weiter")
	check(SK.is_unlocked("bleistift") and SK.select("bleistift") and SK.select("schwarz"), "der neue Skin bleibt frei und ist in der Skin-Auswahl wählbar")
	hud.queue_free()
	await process_frame
	# 3. mehrere Skins auf einmal: für jeden nacheinander (Erinnerung: Wechseln, Verblasst: Behalten, Gefaltete Hoffnung: Wechseln)
	hud = await _fresh_win(72)
	rv = hud.win_overlay.find_child("SkinReveal", true, false)
	cont = hud.win_overlay.find_child("Continue", true, false)
	var want_ids: Array[String] = ["bleistift", "radiert", "origami"]
	check(rv.ids == want_ids, "70 Sterne auf einmal: drei neue Skins in Reihenfolge (%s)" % str(rv.ids))
	check(await _wait_question(rv), "erste Frage (Erinnerung)")
	var shown_first: String = rv.name_label.text
	rv.switch_button.emit_signal("pressed")
	await process_frame
	check(not cont.is_visible_in_tree() and str(gs.setting("skin")) == "bleistift", "nach der ersten Antwort: noch kein „Weiter“, erster Skin angelegt")
	check(await _wait_question(rv), "zweite Frage (Verblasst) kommt nach dem Zeichnen")
	check(rv.name_label.text != shown_first and rv.name_label.text.contains("Verblasst"), "mit dem Namen des zweiten Skins (%s)" % rv.name_label.text.replace("\n", " "))
	rv.keep_button.emit_signal("pressed")
	await process_frame
	check(not cont.is_visible_in_tree() and str(gs.setting("skin")) == "bleistift", "Behalten: der bisherige (Erinnerung) bleibt")
	check(await _wait_question(rv), "dritte Frage (Gefaltete Hoffnung)")
	check(rv.name_label.text.contains("Gefaltete Hoffnung"), "mit dem Namen des dritten Skins (%s)" % rv.name_label.text.replace("\n", " "))
	rv.switch_button.emit_signal("pressed")
	await process_frame
	check(str(gs.setting("skin")) == "origami" and rv.answers == {"bleistift": "switch", "radiert": "keep", "origami": "switch"}, "Antworten: %s, Inky trägt Gefaltete Hoffnung" % str(rv.answers))
	check(cont.is_visible_in_tree(), "erst nach der letzten Antwort geht es weiter")
	hud.queue_free()
	await process_frame
	# 4. Fenster zu ohne Antwort: bisheriger Skin, alles gezeigt
	hud = await _fresh_win(72)
	rv = hud.win_overlay.find_child("SkinReveal", true, false)
	hud.close_win_overlay()
	await process_frame
	check(str(gs.setting("skin")) == "schwarz" and SR.pending_for_win().is_empty() and gs.skin_shown("origami"), "ohne Antwort (Fenster zu, App zu): bisheriger Skin, alle gelten als gezeigt")
	hud.queue_free()
	await process_frame
	# 5. Englisch
	TranslationServer.set_locale("en")
	hud = await _fresh_win(15)
	rv = hud.win_overlay.find_child("SkinReveal", true, false)
	await _wait_question(rv)
	check(rv.switch_button.text == "Switch" and rv.keep_button.text == "Keep", "englisch: Switch / Keep (%s / %s)" % [rv.switch_button.text, rv.keep_button.text])
	hud.queue_free()
	await process_frame
	TranslationServer.set_locale("de")
	# 6. der Skin ist in der Siegbildschirm-Zeichnung die Origami-Figur
	var fig: AnimatedSprite2D = ISP.call("build", 120.0, "origami")
	check(fig.sprite_frames.get_frame_texture("idle", 0).get_size() == Vector2(96, 96) and (fig.sprite_frames.get_frame_texture("idle", 0) as AtlasTexture).atlas.resource_path.contains("/origami/"),
		"die Zeichnung am Levelende (SkinChange, InkySprite.build) zeigt die Origami-Figur")
	fig.free()
	# 7. claim mit und ohne Anlegen
	var typed: Array[String] = ["frosch"]
	gs.skins_shown = {}
	gs.settings["skin"] = "schwarz"
	SK.set("all_free", true)
	var from: String = SR.call("claim", typed)
	check(from == "schwarz" and str(gs.setting("skin")) == "frosch", "claim mit Anlegen: der Frosch wird angelegt (die Karte nutzt seit N15 claim ohne Anlegen)")
	gs.settings["skin"] = "schwarz"
	var from2: String = SR.call("claim", typed, false)
	check(from2 == "schwarz" and str(gs.setting("skin")) == "schwarz", "claim ohne Anlegen: nichts wird angezogen")
	SK.set("all_free", false)
