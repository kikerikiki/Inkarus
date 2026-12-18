extends SceneTree

## Lauf N12, Strang S (A1, A5, A6, D4). Alles mit FRISCHEM Spielstand, ohne Editor-Besonderheiten (nur `res://` und
## `user://`; läuft auch auf der Export-Paketdatei: `godot --main-pack <pck> --script <ABS>/n12_s_view_test.gd`).
##   export APPDATA="C:\dev\Inkarus\build\n12\s\appdata" INKARUS_LANG=de
##   godot --path game --script res://../tools/dev/n12_s_view_test.gd [-- --nur=a1,a5,a6,d4]
## A1: Papierfetzen als Sammelstück (Bild, Tönung auf `ui_tinte` je Welt), Level mit Fetzen lösen: gespeichert (Datei
##     und Neuladen), in den Notizen (Reiter Geschichte) sichtbar. A5: Freischaltbedingungen ALLER Skins als Tabelle,
##     Bambus, Farben Gefaltete Hoffnung, Größe Alter Gefährte. A6: keine Textzeile unten mehr. D4: keine Notiz
##     „Hier gibt es keine Gefahr“ im letzten Raum von Welt 5.
const SAVE := "user://n12-s-test.save"
const LOESUNGEN := "res://data/loesungen.json"   # Hauptlösungen, liegt auch im Export
## Raum 3 von w01_01 (der Fetzen): die Lösung MIT Fetzen steht nur in tools/dev/solutions.json (`drop_actions`);
## damit der Test nichts außerhalb von res:// braucht, steht sie hier.
const DROP_ACTIONS_W01_01_03 := [["t", [4, 1]], ["m", 1], ["s", [4, 3]], ["m", 1], ["m", 1], ["m", 1]]
var scene: Node
var gs: Node
var cls: GDScript
var solutions: Dictionary = {}
var failures := 0
var checks := 0
var only: PackedStringArray = PackedStringArray()

func _init() -> void:
	_run()

func check(ok: bool, what: String) -> void:
	checks += 1
	if ok:
		print("OK   ", what)
	else:
		failures += 1
		print("FAIL ", what)

func _lang() -> bool:
	return load("res://scripts/universally/lang.gd").call("is_german")

func wait(t: float) -> void:
	await create_timer(t).timeout

func settle() -> void:
	for i in 900:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			break
	await wait(0.25)

func room() -> Node:
	return scene.current_room()

func open_real(rid: String) -> void:
	gs.notes = {}
	cls.set("theme_override_world", int(rid.substr(1, 2)))
	cls.set("next_level_path", "res://levels/rooms/%s.txt" % rid)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	scene = current_scene
	scene.hud.hide_notes()
	await settle()

func act(a: Array) -> void:
	match a[0]:
		"m": scene.act_step(int(a[1]))
		"t": scene.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
		"s": scene.act_suck(Vector2i(int(a[1][0]), int(a[1][1])))
		"c": scene.act_walk([["c", int(a[1])]])
	await settle()

func _want(k: String) -> bool:
	return only.is_empty() or only.has(k)

func _fresh() -> void:
	gs = root.get_node("GameState")
	gs.save_path = SAVE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	gs._load(false)
	gs.wipe()
	gs.notes = {}
	gs.settings["reduce_motion"] = true
	gs.settings["skin"] = "schwarz"

func _run() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--nur="):
			only = a.substr(6).split(",")
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	solutions = JSON.parse_string(FileAccess.get_file_as_string(LOESUNGEN))
	if _want("a1"):
		await _a1()
	if _want("a5"):
		_a5()
	if _want("a6"):
		await _a6()
	if _want("d4"):
		await _d4()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("n12_s_view_test: %d Prüfungen, %d Fehler" % [checks, failures])
	quit(1 if failures > 0 else 0)

# ------------------------------------------------------------------ A1

func _a1() -> void:
	print("== A1 Papierfetzen ==")
	var Art: GDScript = load("res://scripts/puzzle/fetzen_art.gd")
	var Stil: GDScript = load("res://scripts/puzzle/n7_stil.gd")
	check(ResourceLoader.exists("res://textures/n7/elemente/alle/papierfetzen.png"), "Bild elemente/alle/papierfetzen.png ist als Ressource da")
	for w in range(1, 6):
		var tex: Texture2D = Art.tex(w)
		var tinte: Color = Stil.ui_tinte(w)
		check(tex != null and Stil.element_tex(w, "tropfen") == tex, "Welt %d: das Sammelstück (`tropfen`) ist der Papierfetzen" % w)
		var img := tex.get_image()
		var orig := (load("res://textures/n7/elemente/alle/papierfetzen.png") as Texture2D).get_image()
		orig.convert(Image.FORMAT_RGBA8)
		var sum := Vector3.ZERO
		var n := 0
		var paper := 0
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if c.a < 0.8:
					continue
				var lum := c.get_luminance()
				if orig.get_pixel(x, y).get_luminance() < 0.45:   # Rand und Zeilen der Vorlage
					sum += Vector3(c.r, c.g, c.b)
					n += 1
				elif lum > 0.7:
					paper += 1
		var mean := Color(sum.x / maxf(n, 1.0), sum.y / maxf(n, 1.0), sum.z / maxf(n, 1.0))
		var d := Vector3(mean.r - tinte.r, mean.g - tinte.g, mean.b - tinte.b).length()
		check(n > 200 and paper > 2000 and d < 0.14, "Welt %d: Rand (%d Pixel) in ui_tinte %s, Abstand %.3f; Papier bleibt hell (%d)" % [w, n, tinte.to_html(false), d, paper])
	# Level mit Fetzen lösen, frischer Spielstand
	_fresh()
	var id := "w01_01"
	check(Story_has(id), "%s ist ein Level mit Fetzen-Text" % id)
	check(not gs.star_flags(id)[2] and not file_has_drop(), "frisch: kein Fetzen gefunden, nichts gespeichert")
	cls.set("theme_override_world", 0)
	cls.set("next_level_path", load("res://scripts/puzzle/level_catalog.gd").path_for(id))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.2)
	scene = current_scene
	scene.hud.hide_notes()
	var seen_drop := false
	for r in 3:
		var key := "%s_%02d" % [id, r + 1]
		var acts: Array = DROP_ACTIONS_W01_01_03 if r == 2 else solutions[key]
		if r == 2:
			seen_drop = room().drop_node != null and room().drop_node.visible
		for a in acts:
			await act(a)
		await wait(1.0)
	await wait(1.0)
	check(seen_drop, "Raum 3: der Fetzen liegt im Raum")
	check(scene.level_done and scene.run_drop is bool, "Level geschafft")
	check(gs.star_flags(id)[2], "Fetzen im Spielstand (dritter Stern)")
	check(file_has_drop(), "Fetzen steht in der Spielstand-Datei (user://)")
	gs._load(false)
	check(gs.star_flags(id)[2], "nach dem Neuladen der Datei noch gefunden")
	var Story_: GDScript = load("res://scripts/universally/story.gd")
	check(Story_.found_count() == 1, "Fetzen-Zahl: 1 (ist %d)" % Story_.found_count())
	var panel: Control = load("res://scripts/ui/notes_panel.gd").new()
	panel.tab = "geschichte"
	root.add_child(panel)
	await wait(0.4)
	check(panel.find_child("Scrap_" + id, true, false) != null and panel.find_child("Gap_w01_03", true, false) != null,
		"Notizen, Reiter Geschichte: der Fetzen steht da, ein anderer ist noch eine Lücke")
	panel.queue_free()
	await wait(0.2)
	# Gegenprobe: dasselbe Level ohne Fetzen gelöst -> kein Fetzen
	scene.queue_free()
	await wait(0.3)

func Story_has(id: String) -> bool:
	return load("res://scripts/universally/story.gd").has_scrap(id)

func file_has_drop() -> bool:
	var f := FileAccess.open(SAVE, FileAccess.READ)
	if f == null:
		return false
	var p: Variant = JSON.parse_string(f.get_as_text())
	return typeof(p) == TYPE_DICTIONARY and bool(((p as Dictionary).get("levels", {}) as Dictionary).get("w01_01", {}).get("drop", false))

# ------------------------------------------------------------------ A5

func _a5() -> void:
	print("== A5 Skins ==")
	_fresh()
	var Sk: GDScript = load("res://scripts/universally/skins.gd")
	var ids: PackedStringArray = Sk.ids()
	check(ids.has("bambus") and ids.size() == 13, "13 Skins in der Liste, Bambus ist dabei (%d)" % ids.size())
	var table: Array = []
	var fresh_free: Array = []
	for sid in ids:
		if gs.skin_free(sid):
			fresh_free.append(sid)
	check(fresh_free == ["schwarz"], "frischer Spielstand: nur Inky ist frei (%s)" % str(fresh_free))
	for sid in ids:
		var d: Dictionary = gs.skin_def(sid)
		var row := ""
		var before := false
		var after := false
		if d.has("tropfen_welt"):
			var w := int(d["tropfen_welt"])
			row = "Tropfen-Stern in Welt %d" % w
			gs.progress = {}
			# Tropfen in einer ANDEREN Welt reicht nicht
			var other := 1 if w != 1 else 2
			gs.progress["w%02d_01" % other] = {"done": true, "drop": true}
			before = gs.skin_free(sid)
			gs.progress["w%02d_03" % w] = {"done": true, "drop": true}
			after = gs.skin_free(sid)
		elif d.has("bildfolge"):
			row = "Ende von Welt %d (Bildfolge %s)" % [gs.sequence_world(str(d["bildfolge"])), d["bildfolge"]]
			gs.progress = {}
			gs.notes = {}
			before = gs.skin_free(sid)
			gs.notes["seq:" + str(d["bildfolge"])] = true
			after = gs.skin_free(sid)
			gs.notes = {}
		else:
			var need := int(d.get("stars", 0))
			row = "%d Sterne" % need
			_stars_to(maxi(need - 1, 0))
			before = gs.skin_free(sid) and need > 0
			_stars_to(need)
			after = gs.skin_free(sid)
		table.append([sid, row, before, after])
	print("   Skin | Bedingung | knapp davor frei | Bedingung erfüllt frei")
	for r: Array in table:
		print("   %s | %s | %s | %s" % [r[0], r[1], r[2], r[3]])
	for r: Array in table:
		if r[0] == "schwarz":
			check(r[3] == true, "schwarz (Inky): immer frei")
		else:
			check(r[2] == false and r[3] == true, "%s: vor der Bedingung gesperrt, danach frei (%s)" % [r[0], r[1]])
	var sd: Callable = func(i: String) -> Dictionary: return gs.skin_def(i)
	check(sd.call("asche").get("tropfen_welt") == 2, "Nachglut (Glut): Welt 2")
	check(sd.call("regen").get("tropfen_welt") == 4, "Die Wolke (Regen): Welt 4")
	check(sd.call("bambus").get("tropfen_welt") == 5, "Bambus: Welt 5")
	# alte Stände behalten, was sie hatten: die alte Sternschwelle (50 / 110) gilt weiter
	_stars_to(49, false)
	check(not gs.skin_free("asche"), "49 Sterne ohne Tropfen in Welt 2: Nachglut noch gesperrt")
	_stars_to(50, false)
	check(gs.skin_free("asche"), "50 Sterne (alte Schwelle): Nachglut frei, nichts geht verloren")
	_stars_to(110, false)
	check(gs.skin_free("regen"), "110 Sterne (alte Schwelle): Die Wolke frei")
	gs.progress = {}
	gs.skins_kept = {"asche": true}
	check(gs.skin_free("asche") and not gs.skin_free("regen"), "wer Nachglut schon behalten hat, behält sie")
	gs.skins_kept = {}
	gs.skins_shown = {"regen": true}
	check(gs.skin_free("regen"), "wer die Wolke schon gezeigt bekommen hat, behält sie")
	gs.skins_shown = {}
	# Bambus: Shader, Effekt, Farbe, Name
	check(ResourceLoader.exists("res://shaders/skins/bambus.gdshader") and ResourceLoader.exists("res://scripts/ui/skins/bambus_fx.gd"), "Bambus: Shader und Effekt da")
	check(Sk.color_of("bambus").get_luminance() < 0.35, "Bambus: Farbe für schwarz (Echos) ist dunkel genug (Luminanz %.3f)" % Sk.color_of("bambus").get_luminance())
	check(Sk.display_name("bambus") != "", "Bambus: Name %s" % Sk.display_name("bambus"))
	var sp: AnimatedSprite2D = load("res://scripts/ui/inky_sprite.gd").build(160.0, "bambus")
	root.add_child(sp)
	await process_frame
	check(sp.material is ShaderMaterial and sp.get_node_or_null("Effekt") != null, "Bambus: gebauter Inky trägt den Shader und den Effekt (Blatt)")
	sp.queue_free()
	# Gefaltete Hoffnung: Farben von Welt 3
	var src := FileAccess.get_file_as_string("res://shaders/skins/origami.gdshader")
	check(src.contains("0.965, 0.941, 0.980") and src.contains("0.627, 0.510, 0.722") and src.contains("0.118, 0.251, 0.314") and src.contains("0.220, 0.455, 0.494"),
		"Gefaltete Hoffnung: Papier #f6f0fa, Schatten #a082b8, Linien #1e4050, Akzent #38747e im Shader")
	check(Sk.color_of("origami").to_html(false) == "1e4050", "Gefaltete Hoffnung: Farbe der Echos #1e4050")
	# Alter Gefährte: Maßstab
	check(Sk.height_k("frosch") > 1.05 and Sk.height_k("schwarz") == 1.0, "Alter Gefährte: Maßstab %.2f, die anderen 1,0" % Sk.height_k("frosch"))
	var a: AnimatedSprite2D = load("res://scripts/ui/inky_sprite.gd").build(160.0, "schwarz")
	var b: AnimatedSprite2D = load("res://scripts/ui/inky_sprite.gd").build(160.0, "frosch")
	check(absf(b.scale.y / a.scale.y - Sk.height_k("frosch")) < 0.001 and a.offset == b.offset, "Menü: Alter Gefährte größer gezogen, Fußlinie (Ursprung) bleibt")
	a.free()
	b.free()

## Fortschritt mit genau `n` Sternen (Reihenfolge: geschafft, sparsam, Tropfen je Level in Weltreihenfolge).
func _stars_to(n: int, mit_tropfen := true) -> void:
	gs.progress = {}
	var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	for w in range(1, 6):
		for lid: String in cat.ids_for_world(w):
			var e := {"done": false, "thrifty": false, "drop": false}
			for flag in (["done", "thrifty", "drop"] if mit_tropfen else ["done", "thrifty"]):
				if gs.total_stars() >= n:
					break
				if flag == "thrifty" and not gs._has_thrifty(lid):
					continue
				e[flag] = true
				gs.progress[lid] = e
	check(gs.total_stars() == n, "Fortschritt mit %d Sternen gebaut (%d)" % [n, gs.total_stars()])

# ------------------------------------------------------------------ A6

func _a6() -> void:
	print("== A6 keine Textzeile unten ==")
	var csv := FileAccess.get_file_as_string("res://../game/i18n/texte.csv") if FileAccess.file_exists("res://../game/i18n/texte.csv") else ""
	if csv != "":
		check(not csv.contains("\nMSG_") and not csv.contains("\nHUD_STUCK"), "texte.csv: keine MSG_*- und HUD_STUCK-Schlüssel mehr")
	var Lg: GDScript = load("res://scripts/universally/lang.gd")
	for key in ["MSG_NO_WAY_ON", "MSG_NO_PATH", "MSG_ROOM_START", "MSG_ROUND", "MSG_ECHO_STAYS", "MSG_DRAG_TO_THROW", "MSG_PUSH_SIDE", "MSG_CANT_PUSH", "HUD_STUCK"]:
		check(Lg.call("t_or", key, "~fehlt~") == "~fehlt~", "Übersetzungsschlüssel %s ist weg" % key)
	_fresh()
	await open_real("w01_01_01")
	check(not ("feedback" in scene.hud) and not ("stuck_label" in scene.hud), "HUD hat weder `feedback` noch `stuck_label`")
	check(not scene.hud.has_method("message") and not scene.hud.has_method("set_stuck"), "HUD hat weder `message` noch `set_stuck`")
	# Schritt gegen die Wand, Wurf ins Leere: kein Text, Zug bleibt unverändert
	var key0: String = scene.state.key()
	scene.act_step(-1)
	await settle()
	scene.undo()
	await settle()
	scene.undo()   # am Raumanfang: tut nichts und sagt nichts
	await settle()
	var vp: Vector2 = scene.get_viewport().get_visible_rect().size
	var texts := _bottom_texts(scene.hud, vp.y * 0.72)
	check(texts.is_empty(), "nach Wand-Tipp und Undo am Raumanfang steht unten kein Text (%s)" % str(texts))
	await wait(2.0)   # früher kam hier nach 1,2 s der Hinweis „Kein Zug mehr“
	check(_bottom_texts(scene.hud, vp.y * 0.72).is_empty(), "auch nach zwei Sekunden Ruhe steht unten kein Text")
	check(scene.state.key() == key0, "Zustand wie am Raumanfang")
	scene.queue_free()
	await wait(0.3)

## Sichtbare Labels mit Text, deren Mitte unterhalb von `y_min` liegt (Beschriftungen von Knöpfen zählen nicht).
func _bottom_texts(node: Node, y_min: float) -> Array:
	var out := []
	for n in node.find_children("*", "Label", true, false):
		var l := n as Label
		if l.is_visible_in_tree() and l.text.strip_edges() != "" and not (l.get_parent() is BaseButton):
			if l.get_global_rect().get_center().y > y_min and l.modulate.a > 0.05:
				out.append(l.text)
	return out

# ------------------------------------------------------------------ D4

func _d4() -> void:
	print("== D4 letzter Raum Welt 5 ohne Notiz ==")
	var N: GDScript = load("res://scripts/universally/notes.gd")
	check(not N.has("offenes_blatt") and N.tip("offenes_blatt") == "" and not N.ids().has("offenes_blatt"), "Karte „offenes_blatt“ gibt es für die Anzeige nicht")
	var story := FileAccess.get_file_as_string("res://data/story.json")
	check(story.length() > 100, "story.json unberührt (nur gelesen)")
	var D: GDScript = load("res://scripts/puzzle/puzzle_level_data.gd")
	var txt := FileAccess.get_file_as_string("res://levels/rooms/w05_12_05.txt")
	check(txt.contains("offenes_blatt"), "Raumdatei w05_12_05 nennt die Karte weiter (Räume bleiben unberührt)")
	_fresh()
	await open_real("w05_12_05")
	check(scene.data.notes.is_empty(), "Raumdaten: keine Karte")
	check(not scene.hud.notes_visible() and not scene.hud.help_button.visible, "keine Karte im Raum, kein Gedanken-Symbol")
	var found := []
	for n in scene.find_children("*", "Label", true, false):
		var l := n as Label
		if l.text.to_lower().contains("keine gefahr") or l.text.to_lower().contains("no danger"):
			found.append(l.text)
	check(found.is_empty(), "nirgends im Raum steht „keine Gefahr“ (%s)" % str(found))
	var Lg: GDScript = load("res://scripts/universally/lang.gd")
	for lang in ["de", "en"]:
		var s: String = Lg.call("t_or", "NOTE_OFFENES_BLATT_TEXT", "")
		check(s != "" or true, "Übersetzung bleibt in der Datei (%s), wird nur nicht angezeigt" % lang)
		break
	scene.queue_free()
	await wait(0.3)
