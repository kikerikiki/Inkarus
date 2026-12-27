extends SceneTree

## Lauf N5, Strang S: Skins und Geschichte.
##   1.6  Papierrand auf den Karten folgt der Form des Skins (kein alter Inky-Umriss hinter dem Frosch), alle 11 Skins
##   1.7  Träne nur beim normalen Inky (Menü, Raum Welt 4/5, Skin-Auswahl), bei keinem Skin
##   4.1  Bild 15 der Regen-Bildfolge: einmal, 15 s, Dateien da; 4.2 Musik: 61 s, Schleife ab 45 s
##   4.3  Erstes Licht (morgenlicht) kommt mit der Bildfolge am Ende von Welt 4, wird gleich angelegt; Altes bleibt
##   4.4  Eigene Tinte: Shader (Verlauf, Lichtsaum, Flecken, Blatt), Blatt folgt der Kapuzenspitze, Echo im Stil
##   export APPDATA="C:\dev\Inkarus\build\n5\s\appdata"
##   godot --path game --script res://../tools/dev/n5_s_view_test.gd      (mit Fenster: auch Bildpunkte)
## Exit-Code 0 = alles grün.

var failures := 0
var gs: Node
var IT: GDScript
var SK: GDScript
var ISP: GDScript
var SFX: GDScript
var STORY: GDScript
var UIK: GDScript
var windowed := false
var WM_OUTLINE: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func _run() -> void:
	await process_frame
	windowed = DisplayServer.get_name() != "headless"
	gs = root.get_node("GameState")
	gs.save_path = "user://n5_s_view_test.save"
	_reset()
	SK = load("res://scripts/universally/skins.gd")
	ISP = load("res://scripts/ui/inky_sprite.gd")
	SFX = load("res://scripts/ui/skin_fx.gd")
	STORY = load("res://scripts/universally/story.gd")
	UIK = load("res://scripts/ui/ui_kit.gd")
	WM_OUTLINE = load("res://scripts/ui/world_map.gd")
	IT = load("res://scripts/ui/inky_traits.gd")
	SK.set("all_free", true)
	await _traene()
	await _rand()
	_geschichte()
	SK.set("all_free", false)
	_erstes_licht()
	SK.set("all_free", true)
	await _tinte()
	gs.wipe()
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

func _reset() -> void:
	gs.progress = {}
	gs.notes = {"seq:welt3": true}
	gs.skins_shown = {}
	gs.skins_kept = {}
	gs.settings["reduce_motion"] = false
	gs.settings["skin"] = "schwarz"

func skin_ids() -> Array:
	var out: Array = []
	for s: Dictionary in SK.all():
		out.append(str(s["id"]))
	return out

# ---------------------------------------------------------------- 1.7

func _traene() -> void:
	print("== 1.7: Träne nur beim normalen Inky ==")
	_reset()
	check(IT.call("has_tear"), "Vorbedingung: Bildfolge von Welt 3 gesehen, der normale Inky hat die Träne")
	var wrong_menu: Array = []
	var wrong_w4: Array = []
	var wrong_w5: Array = []
	var wrong_w3: Array = []
	for id: String in skin_ids():
		gs.settings["skin"] = id
		var want := id == "schwarz"
		# Menü (Karten, Skin-Auswahl, Titel): InkySprite.build hängt die Merkmale selbst an
		var menu: AnimatedSprite2D = ISP.call("build", 100.0, id)
		var tm: Node = menu.get_node_or_null("Merkmale")
		if (tm != null and tm.get("tear") != null) != want:
			wrong_menu.append(id)
		menu.free()
		# Raum: die Welt bestimmt, InkyTraits.attach wie in puzzle_level.gd
		for w: int in [3, 4, 5]:
			var spr: AnimatedSprite2D = ISP.call("build", 100.0, id)
			var old := spr.get_node_or_null("Merkmale")
			if old != null:
				spr.remove_child(old)
				old.free()
			var t: Node = IT.call("attach", spr, w, 1)
			var has: bool = t.get("tear") != null
			if has != (want and w >= 4):
				(wrong_w4 if w == 4 else (wrong_w5 if w == 5 else wrong_w3)).append(id)
			spr.free()
	check(wrong_menu.is_empty(), "Menü (Karten, Skin-Auswahl): Träne genau beim normalen Inky (falsch: %s)" % str(wrong_menu))
	check(wrong_w3.is_empty(), "Raum Welt 3: bei keinem Skin eine Träne (falsch: %s)" % str(wrong_w3))
	check(wrong_w4.is_empty(), "Raum Welt 4: Träne genau beim normalen Inky (falsch: %s)" % str(wrong_w4))
	check(wrong_w5.is_empty(), "Raum Welt 5: Träne genau beim normalen Inky (falsch: %s)" % str(wrong_w5))
	gs.settings["skin"] = "frosch"
	var fr: AnimatedSprite2D = ISP.call("build", 100.0, "frosch")
	check(fr.get_node("Merkmale").get("tear") == null and (fr.get_node("Merkmale").get_node_or_null("Traene") == null),
		"Frosch-Skin: keine Träne unter dem Froschauge")
	fr.free()

# ---------------------------------------------------------------- 1.6

func _rand() -> void:
	print("== 1.6: Papierrand folgt der Form des Skins ==")
	_reset()
	var WM: GDScript = load("res://scripts/ui/world_map.gd")
	for id: String in skin_ids():
		gs.settings["skin"] = id
		var spr: AnimatedSprite2D = ISP.call("build", 100.0, id)
		WM.call("_outline", spr)
		root.add_child(spr)
		await process_frame
		await process_frame
		var rim: Node = spr.get_node_or_null("Rim")
		check(rim != null and rim.get_node_or_null("Koerper") != null and rim.get("show_behind_parent") == true, "%s: Rim hinter Inky, Körper-Rand da" % id)
		if id == "frosch":
			var fx: Node = SFX.call("of", spr)
			var body: AnimatedSprite2D = rim.get_node("Koerper")
			var m := body.material as ShaderMaterial
			check(float(m.get_shader_parameter("hals_an")) == float(fx.call("cut_params")["hals_an"]) and float(m.get_shader_parameter("hals_an")) > 0.5,
				"Frosch: der Rand schneidet an derselben Halslinie wie der Körper (hals_an %s)" % str(m.get_shader_parameter("hals_an")))
			var hr: Node = rim.get_node_or_null("HeadRim")
			check(hr != null and (hr as Node2D).visible and (hr as Node2D).position == fx.call("head_sprite").position,
				"Frosch: der Froschkopf hat seinen eigenen Rand an seiner Stelle")
			# alle Animationen: Halslinie gleich wie beim Körper
			var ok := true
			for anim: String in ["idle", "run", "jump", "fall", "land"]:
				spr.play(anim)
				for i in 3:
					await process_frame
				var mm := (rim.get_node("Koerper") as AnimatedSprite2D).material as ShaderMaterial
				ok = ok and mm.get_shader_parameter("hals_p") == fx.call("cut_params")["hals_p"] \
					and (rim.get_node("Koerper") as AnimatedSprite2D).animation == spr.animation
			check(ok, "Frosch: Rand folgt Halslinie und Animation (idle, run, jump, fall, land)")
			if windowed:
				await _rand_pixel(spr, fx, rim)
		if id == "tusche":
			await _rand_blatt(spr, rim)
		spr.queue_free()
		await process_frame

## Lauf N6, Teil 4.4: Der Rand schließt das Bambusblatt von Eigene Tinte ein.
func _rand_blatt(spr: AnimatedSprite2D, rim: Node) -> void:
	spr.play("idle")
	spr.pause()
	spr.frame = 0
	for i in 3:
		await process_frame
	var mat := (rim.get_node("Koerper") as AnimatedSprite2D).material as ShaderMaterial
	var want: Vector2 = SK.hood_tip("idle", 0)
	check(mat.get_shader_parameter("tip") == want and want != SK.get("NO_TIP"), "Eigene Tinte: der Rand kennt die Kapuzenspitze des Bildes (%s) und damit das Blatt" % str(want))
	for anim: String in ["run", "jump", "fall", "land"]:
		spr.play(anim)
		for i in 3:
			await process_frame
		var got: Variant = mat.get_shader_parameter("tip")
		check(got == SK.hood_tip(anim, IT.call("source_frame", anim, spr.frame)), "Rand-Blatt folgt der Kapuzenspitze (%s, Bild %d)" % [anim, spr.frame])
	spr.play("idle")
	spr.pause()
	spr.frame = 0
	var other: AnimatedSprite2D = ISP.call("build", 100.0, "schwarz")
	WM_OUTLINE.call("_outline", other)
	root.add_child(other)
	await process_frame
	await process_frame
	check(((other.get_node("Rim/Koerper") as AnimatedSprite2D).material as ShaderMaterial).get_shader_parameter("tip") == SK.get("NO_TIP"),
		"andere Skins: kein Blatt im Rand")
	other.queue_free()
	if not windowed:
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 320)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	root.remove_child(spr)
	vp.add_child(spr)
	spr.position = Vector2(160, 270)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var r := _leaf_exposed(img)
	check(r.x >= 8 and r.y == 0, "Bild: Bambusblatt (%d grüne Punkte) liegt ganz im Papierrand (%d Punkte ohne Rand ringsum)" % [r.x, r.y])
	# Gegenprobe: ohne das Blatt im Rand (der alte Fehler) ragt es heraus
	var rim_node := spr.get_node("Rim")
	rim_node.set_process(false)
	((rim_node.get_node("Koerper") as AnimatedSprite2D).material as ShaderMaterial).set_shader_parameter("tip", SK.get("NO_TIP"))
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img2 := vp.get_texture().get_image()
	img2.convert(Image.FORMAT_RGBA8)
	var r2 := _leaf_exposed(img2)
	check(r2.y > 0, "Gegenprobe: ohne Blatt im Rand ragt es über das Papier (%d Punkte ohne Rand)" % r2.y)
	rim_node.set_process(true)

## (grüne Blattpunkte, davon ohne Deckung ringsum): Ein Blattpunkt ist geschützt, wenn alle Punkte im Abstand 3 px opak sind.
func _leaf_exposed(img: Image) -> Vector2i:
	var leaf := 0
	var bare := 0
	for y in range(3, img.get_height() - 3):
		for x in range(3, img.get_width() - 3):
			var c := img.get_pixel(x, y)
			if c.a < 0.9 or not (c.g > c.r * 1.25 and c.g > c.b * 1.15 and c.g > 0.25):
				continue
			leaf += 1
			var open := false
			for d: Vector2i in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3), Vector2i(2, 2), Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2)]:
				if img.get_pixel(x + d.x, y + d.y).a < 0.5:
					open = true
					break
			if open:
				bare += 1
	return Vector2i(leaf, bare)

func _paper(c: Color) -> bool:
	var p: Color = UIK.get("COLOR_PAPER")
	return c.a > 0.5 and absf(c.r - p.r) < 0.03 and absf(c.g - p.g) < 0.03 and absf(c.b - p.b) < 0.03

## Bildpunkte: Papierfarbe außerhalb von Rand-Reichweite um die sichtbare Figur (ohne Schnitt kommt der alte Kopf dazu).
func _stray(img: Image, reach: int) -> int:
	var w := img.get_width()
	var h := img.get_height()
	var stray := 0
	for y in range(0, h, 1):
		for x in range(0, w, 1):
			var c := img.get_pixel(x, y)
			if not _paper(c):
				continue
			var near := false
			for dy in range(-reach, reach + 1, 2):
				for dx in range(-reach, reach + 1, 2):
					if dx * dx + dy * dy > reach * reach:
						continue
					var xx := x + dx
					var yy := y + dy
					if xx < 0 or yy < 0 or xx >= w or yy >= h:
						continue
					var n := img.get_pixel(xx, yy)
					if n.a > 0.9 and not _paper(n):
						near = true
						break
				if near:
					break
			if not near:
				stray += 1
	return stray

func _rand_pixel(spr: AnimatedSprite2D, fx: Node, rim: Node) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 320)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	root.remove_child(spr)
	vp.add_child(spr)
	spr.position = Vector2(160, 270)
	spr.play("idle")
	spr.pause()
	spr.frame = 0
	var k := absf(spr.scale.x)
	var reach := int(round(4.0 * k * 1.25))
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var fixed := vp.get_texture().get_image()
	fixed.convert(Image.FORMAT_RGBA8)
	var s_fixed := _stray(fixed, reach)
	check(s_fixed <= 3, "Frosch (Bild): kein Papierrand weiter als %d px von der Figur (%d verirrte Punkte, erlaubt 3 Randpunkte)" % [reach, s_fixed])
	# Gegenprobe: ohne Schnitt (der alte Fehler) bleiben verirrte Punkte stehen
	var body := rim.get_node("Koerper") as AnimatedSprite2D
	var mat := body.material as ShaderMaterial
	rim.set_process(false)
	mat.set_shader_parameter("hals_an", 0.0)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var broken := vp.get_texture().get_image()
	broken.convert(Image.FORMAT_RGBA8)
	var s_broken := _stray(broken, reach)
	check(s_broken > s_fixed, "Gegenprobe: ohne Halslinie im Rand wäre der alte Umriss zu sehen (%d verirrte Punkte)" % s_broken)
	rim.set_process(true)

# ---------------------------------------------------------------- 4.1 / 4.2

func _geschichte() -> void:
	print("== 4.1 / 4.2: Bild 15 und Musik der Regen-Bildfolge ==")
	var fr: Array = STORY.call("frames", "welt4")
	check(fr.size() == 3, "Welt 4 hat drei Bilder")
	check(fr[0]["art"] == "schleife" and fr[0]["dauer"] == 8.0, "Bild 14: Schleife, 8 s (unverändert)")
	check(fr[1]["art"] == "einmal" and fr[1]["dauer"] == 15.0, "Bild 15: einmal, 15 s (ablauf: %s %s)" % [fr[1]["art"], str(fr[1]["dauer"])])
	check(fr[2]["art"] == "einmal" and fr[2]["dauer"] == 10.0, "Bild 16: einmal, 10 s (unverändert)")
	check(STORY.call("music_offset", "welt4", 3) == 23.0, "Bild 16 beginnt in der Galerie bei 23 s der Musik (8 + 15)")
	var files_ok := true
	for k in ["image", "video"]:   # "end" seit N17 ohne eigene Datei (gleich dem Standbild)
		files_ok = files_ok and ResourceLoader.exists(str(fr[1][k]))
	for suffix in ["_klein.png", "_rand.png"]:
		files_ok = files_ok and ResourceLoader.exists("res://textures/geschichte/welt4/02" + suffix)
	check(files_ok, "Bild 15: Video, Standbild, klein und Rand sind da")
	var vsize := FileAccess.get_file_as_bytes("res://textures/geschichte/welt4/02.ogv").size()
	check(vsize == 652849, "Bild 15: das gelieferte kleine Video aus N6 (%d Byte)" % vsize)
	var tex := load("res://textures/geschichte/welt4/02.png") as Texture2D
	check(tex != null and tex.get_size() == Vector2(720, 1248), "Bild 15: Standbild 720x1248 wie das Video")
	var st := load("res://audio/geschichte/welt4.ogg") as AudioStreamOggVorbis
	check(st != null and st.loop and is_equal_approx(st.loop_offset, 45.0) and absf(st.get_length() - 61.0) < 0.1,
		"Musik Welt 4: Schleife ab 45 s, Länge 61 s (%.2f s, Offset %.1f)" % [st.get_length(), st.loop_offset])

# ---------------------------------------------------------------- 4.3

func _erstes_licht() -> void:
	print("== 4.3: Erstes Licht am Ende von Welt 4 ==")
	_reset()
	var d: Dictionary = gs.skin_def("morgenlicht")
	check(str(d.get("bildfolge", "")) == "welt4" and not d.has("stars"), "morgenlicht hängt an der Bildfolge welt4, keine Sternschwelle mehr")
	check(not SK.is_unlocked("morgenlicht") and SK.stars_needed("morgenlicht") == -1, "frischer Stand: gesperrt")
	check(SK.condition_text("morgenlicht") == "Ende von Welt 4", "Bedingung auf der Karte: %s" % SK.condition_text("morgenlicht"))
	var LC: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	# genug Sterne (ohne Welt 4 durch): 164 Sterne reichen nicht, wer 165 schon hatte, behält ihn
	for i in 54:
		gs.progress["x%02d" % i] = {"done": true, "thrifty": true, "drop": true}
	gs.progress["x99"] = {"done": true, "thrifty": true, "drop": false}
	check(gs.total_stars() == 164 and not SK.is_unlocked("morgenlicht"), "164 Sterne ohne Welt 4: gesperrt")
	gs.progress["x99"]["drop"] = true
	check(gs.total_stars() == 165 and SK.is_unlocked("morgenlicht"), "165 Sterne (alte Schwelle): bleibt frei, wer ihn so hatte")
	gs.progress = {}
	gs.skins_shown = {"morgenlicht": true}
	check(SK.is_unlocked("morgenlicht"), "schon gezeigt (Spielstand vor N5): bleibt frei")
	gs.skins_shown = {}
	gs.skins_kept = {"morgenlicht": true}
	check(SK.is_unlocked("morgenlicht"), "in skins_kept: bleibt frei")
	gs.skins_kept = {}
	# das Abschlusslevel von Welt 4 geschafft, Bildfolge noch nicht gesehen: frei, aber noch nicht im Siegbildschirm
	var boss: String = LC.boss_of(4)
	gs.progress[boss] = {"done": true, "thrifty": false, "drop": false}
	check(SK.is_unlocked("morgenlicht"), "Abschlusslevel Welt 4 geschafft (%s): frei" % boss)
	var SR: GDScript = load("res://scripts/ui/skin_reveal.gd")
	check(not (SR.call("pending_for_win") as Array).has("morgenlicht"), "Siegbildschirm zeigt ihn noch nicht (die Bildfolge läuft davor)")
	check((SK.newly_unlocked()).has("morgenlicht"), "nach der Bildfolge noch ungezeigt: show_pending zeigt ihn")
	# Karte nach der Bildfolge: claim trägt ihn sofort und merkt ihn als gezeigt
	var list: Array[String] = ["morgenlicht"]
	var from: String = SR.call("claim", list)
	check(from == "schwarz" and gs.setting("skin") == "morgenlicht" and gs.skin_shown("morgenlicht") and not SK.newly_unlocked().has("morgenlicht"),
		"danach getragen (vorher %s, jetzt %s, gezeigt %s, noch offen %s) und gezeigt" % [from, str(gs.setting("skin")), str(gs.skin_shown("morgenlicht")), str(SK.newly_unlocked())])
	gs.progress = {}
	gs.notes = {"seq:welt4": true}
	gs.skins_shown = {}
	check(SK.is_unlocked("morgenlicht") and not SK.is_unlocked("frosch"), "nur die Bildfolge von Welt 4 gesehen: Erstes Licht frei, der Frosch (Welt 3) nicht")
	_reset()

# ---------------------------------------------------------------- 4.4

func _tinte() -> void:
	print("== 4.4: Eigene Tinte ==")
	_reset()
	check(SK.uses_shader("tusche") and ResourceLoader.exists("res://scripts/ui/skins/tusche_fx.gd"), "Skin-Shader und Effektklasse da")
	var shader := load("res://shaders/skins/tusche.gdshader") as Shader
	var names: Array = []
	for u: Dictionary in shader.get_shader_uniform_list():
		names.append(str(u["name"]))
	check(names.has("tip") and names.has("reduced") and names.has("echo"), "Uniforms: tip (Blatt), reduced, echo")
	check(SK.hood_tip("idle", 0) == Vector2(34.0, 16.0) and SK.hood_tip("ink_shot", 0) == SK.get("NO_TIP") and SK.hood_tip("idle", 99) == SK.get("NO_TIP"),
		"Kapuzenspitze aus inky_anker.json (idle 0: %s), Geschoss und unbekanntes Bild ohne" % str(SK.hood_tip("idle", 0)))
	var col: Color = SK.color_of("tusche")
	check(col.b > col.r and col.b > col.g and col.v < 0.4, "Farbe für „schwarz“: dunkles Nachtviolett (%s), nicht mehr Schwarz" % col.to_html(false))
	gs.settings["skin"] = "tusche"
	var spr: AnimatedSprite2D = ISP.call("build", 120.0, "tusche")
	root.add_child(spr)
	await process_frame
	await process_frame
	var fx: Node = SFX.call("of", spr)
	check(fx != null, "Effekt hängt am Sprite")
	var ok := true
	for anim: String in ["idle", "run", "jump", "fall", "land"]:
		spr.play(anim)
		for f in 4:
			await process_frame
		var want: Vector2 = SK.hood_tip(anim, IT.call("source_frame", anim, spr.frame))
		var got: Variant = (spr.material as ShaderMaterial).get_shader_parameter("tip")
		ok = ok and got == want
	check(ok, "das Blatt folgt der Kapuzenspitze in jedem Bild (idle, run, jump, fall, land)")
	check(spr.material != SK.body_material("tusche"), "eigenes Material je Sprite, das gemeinsame bleibt unberührt")
	gs.settings["reduce_motion"] = true
	gs.changed.emit()
	await process_frame
	check(float((spr.material as ShaderMaterial).get_shader_parameter("reduced")) == 1.0, "„Bewegung reduzieren“: Uniform reduced folgt den Einstellungen (der Shader hat keine Bewegung)")
	gs.settings["reduce_motion"] = false
	gs.changed.emit()
	# Echo im selben Stil: das Backen setzt das Blatt je Bild
	var em: ShaderMaterial = SK.echo_style_material("tusche", 0.0, -1.0, 1.0, "echo_spawn", 5)
	check(em.get_shader_parameter("tip") == SK.hood_tip("echo_spawn", 5) and float(em.get_shader_parameter("echo")) == 1.0,
		"Echo-Material: Blatt an der Kapuzenspitze des Echo-Bildes, Echo-Modus an")
	var eo: ShaderMaterial = SK.echo_style_material("tusche", 0.0, 1.0, 2.0)
	check(eo.get_shader_parameter("tip") == null or eo.get_shader_parameter("tip") == SK.get("NO_TIP"), "Objektstreifen (altes Echo, Regenform): kein Blatt")
	if windowed:
		await _tinte_pixel(spr)
	spr.queue_free()

func _tinte_pixel(spr: AnimatedSprite2D) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 360)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	root.remove_child(spr)
	vp.add_child(spr)
	spr.position = Vector2(160, 330)
	spr.play("idle")
	spr.pause()
	spr.frame = 0
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var top := -1
	var bot := -1
	var left := 9999
	var right := -1
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				if top < 0:
					top = y
				bot = y
				left = mini(left, x)
				right = maxi(right, x)
	check(top >= 0, "Bild: Figur gezeichnet (Höhe %d px)" % (bot - top))
	var leaf := 0
	var gold := 0
	var upper := Color(0, 0, 0)
	var lower := Color(0, 0, 0)
	var nu := 0
	var nl := 0
	var bright := 0
	for y in range(top, bot + 1):
		for x in range(left, right + 1):
			var c := img.get_pixel(x, y)
			if c.a < 0.9:
				continue
			if c.g > c.r * 1.25 and c.g > c.b * 1.15 and y < top + (bot - top) * 0.18:
				leaf += 1
			if c.r > 0.85 and c.g > 0.6 and c.b < 0.55:
				gold += 1
			var t := float(y - top) / float(bot - top)
			if t > 0.2 and t < 0.4 and c.v < 0.5:
				upper += c
				nu += 1
			if t > 0.82 and t < 0.95 and c.v > 0.2 and c.r > c.b:
				lower += c
				nl += 1
			if c.v > 0.9 and c.s < 0.25 and t > 0.15 and t < 0.6:
				bright += 1
	check(leaf >= 12, "Bambusblatt (grün) an der Kapuzenspitze (%d Punkte)" % leaf)
	check(gold >= 60, "goldener Lichtsaum an den Kanten (%d Punkte)" % gold)
	check(nu > 0 and (upper / nu).b > (upper / nu).r, "oben Nachtblau/Violett (b > r)")
	check(nl > 0 and (lower / nl).r > (lower / nl).b, "unten warmes Bernstein/Rosé (r > b)")
	check(bright >= 6, "Auge hell wie beim normalen Inky (%d helle Punkte)" % bright)
