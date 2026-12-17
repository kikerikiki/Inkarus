extends SceneTree

## Lauf N3, Strang D: Sprache (Deutsch / Englisch).
##   export APPDATA="C:\dev\Inkarus\build\n3\d\appdata"
##   godot --headless --path game --script res://../tools/dev/i18n_view_test.gd
## Mit `-- shots` (nur mit Fenster, nicht headless) legt er zusätzlich Bilder der englischen
## Oberflächen auf 9:16 und 3:4 nach docs/screenshots/n3/d/.
## Geprüft:
##   - Systemsprache: "de..." gibt Deutsch, alles andere Englisch; die gespeicherte Wahl gewinnt;
##     ein alter Stand ohne Feld folgt der Systemsprache; die Wahl steht im Spielstand
##   - Tabelle: jeder Schlüssel in beiden Sprachen so übersetzt, wie die CSV es sagt;
##     Daten (Levelnamen, Karten, Skins, Fetzen) in beiden Sprachen
##   - Umschalten in den Einstellungen wirkt sofort, ohne Neustart
##   - Überlauf in Englisch auf 9:16 (1080x1920) und 3:4 (1536x2048): Einstellungen, Skins,
##     Weltkarte (Levelkarte, Übersicht, Abspann), Pause, Erklärkarten, Hinweise, Levelnamen
##   - Abschluss-Bildschirm und Notizen-Reiter: ihre Texte als Tabelle gegen die Spaltenbreiten
##     (die Oberflächen selbst ziehen im zweiten Durchgang um)

const SIZES := [["9:16", Vector2i(1080, 1920)], ["3:4", Vector2i(1536, 2048)]]
const MIN_BUTTON_FONT := 18
const OUT_DIR := "res://../docs/screenshots/n3/d/"

var failures := 0
var checks := 0
var gs: Node
var LC: GDScript
var LangC: GDScript
var NotesC: GDScript
var SkinsC: GDScript
var WorldInfoC: GDScript
var NoteCardC: GDScript
var WM: GDScript
var shots := false
var probe: Label

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func csv_rows() -> Array:
	var f := FileAccess.open("res://i18n/texte.csv", FileAccess.READ)
	var rows: Array = []
	f.get_csv_line()                       # Kopf
	while not f.eof_reached():
		var r := f.get_csv_line()
		if r.size() >= 3:
			rows.append(r)
	return rows

func set_lang(code: String) -> void:
	LangC.set_language(code)

func is_scene(script_file: String) -> bool:
	if current_scene == null:
		return false
	var s: Script = current_scene.get_script()
	return s != null and s.resource_path.ends_with(script_file)

func find_button(node: Node, text: String) -> Button:
	for b: Button in node.find_children("*", "Button", true, false):
		if b.text == text:
			return b
	return null

# ---------------------------------------------------------------- Überlauf

var overflow := PackedStringArray()
var worst_button_font := 99

func text_size(font: Font, text: String, fs: int, wrap: float) -> Vector2:
	return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wrap, fs)

func box_free_of_scroll(c: Control) -> bool:
	var n := c.get_parent()
	while n != null:
		if n is ScrollContainer:
			return false
		n = n.get_parent()
	return true

## Das Blatt (Panel, PaperCard) oder der Bildschirm, in dem ein Text liegen muss.
func container_rect(c: Control, view: Rect2) -> Rect2:
	var n := c.get_parent()
	while n != null:
		if n is PanelContainer or n is Panel or n.get_class() == "PaperCard" or (n is Control and (n as Control).name == "EndCard"):
			return (n as Control).get_global_rect()
		if n is ScrollContainer:
			var r := (n as Control).get_global_rect()
			return Rect2(r.position.x, view.position.y - 100000.0, r.size.x, 200000.0)    # nur waagrecht prüfen
		n = n.get_parent()
	return view

## Alle sichtbaren Texte eines Baums: Label, Button. Liegen sie im Bild und im Blatt?
func scan(scene: Node, tag: String) -> int:
	var view := root.get_visible_rect()
	var n_texts := 0
	for ctl: Control in scene.find_children("*", "Control", true, false):
		if not ctl.is_visible_in_tree():
			continue
		if ctl.modulate.a < 0.05 or ctl.get_global_rect().size == Vector2.ZERO:
			continue
		var text := ""
		var font: Font = ctl.get_theme_font("font")
		var fs := ctl.get_theme_font_size("font_size")
		var wrap := -1.0
		var align := HORIZONTAL_ALIGNMENT_LEFT
		if ctl is Label:
			var l := ctl as Label
			text = l.text
			align = l.horizontal_alignment
			if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
				wrap = l.size.x
		elif ctl is Button:
			text = (ctl as Button).text
			align = HORIZONTAL_ALIGNMENT_CENTER
		if text.strip_edges() == "":
			continue
		n_texts += 1
		var sz := text_size(font, text, fs, wrap)
		var g := ctl.get_global_rect()
		var x0 := g.position.x
		if align == HORIZONTAL_ALIGNMENT_CENTER:
			x0 = g.position.x + (g.size.x - sz.x) * 0.5
		elif align == HORIZONTAL_ALIGNMENT_RIGHT:
			x0 = g.end.x - sz.x
		var y0 := g.position.y
		if ctl is Label and (ctl as Label).vertical_alignment == VERTICAL_ALIGNMENT_CENTER:
			y0 = g.position.y + (g.size.y - sz.y) * 0.5
		var r := Rect2(x0, y0, sz.x, sz.y)
		var shown := text.replace("\n", " / ")
		var slack := 1.5
		if r.position.x < view.position.x - slack or r.end.x > view.end.x + slack:
			overflow.append("%s: „%s“ ragt aus dem Bild (%.0f bis %.0f von %.0f)" % [tag, shown, r.position.x, r.end.x, view.end.x])
		if box_free_of_scroll(ctl) and (r.end.y > view.end.y + slack or r.position.y < view.position.y - slack):
			overflow.append("%s: „%s“ liegt unten oder oben außerhalb des Bildes (%.0f bis %.0f von %.0f)" % [tag, shown, r.position.y, r.end.y, view.end.y])
		var box := container_rect(ctl, view)
		if box != view and (r.position.x < box.position.x - slack or r.end.x > box.end.x + slack):
			overflow.append("%s: „%s“ ragt aus dem Blatt (%.0f bis %.0f, Blatt %.0f bis %.0f)" % [tag, shown, r.position.x, r.end.x, box.position.x, box.end.x])
		if ctl is Button:
			if fs < worst_button_font:
				worst_button_font = fs
			if fs < MIN_BUTTON_FONT:
				overflow.append("%s: Knopf „%s“ schrumpft auf Schrift %d (unter %d)" % [tag, shown, fs, MIN_BUTTON_FONT])
			# Tippfläche: Der Text liegt in der Knopffläche.
			if sz.x > g.size.x + slack:
				overflow.append("%s: Knopf „%s“: Text %.0f breit, Knopf %.0f" % [tag, shown, sz.x, g.size.x])
	return n_texts

func shot(name: String) -> void:
	if not shots:
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT_DIR) + name + ".png")

func open_scene(path: String, wait_s := 0.7) -> Node:
	change_scene_to_file(path)
	await create_timer(wait_s).timeout
	return current_scene

func run_surfaces(size_name: String, win: Vector2i) -> void:
	root.size = win
	await process_frame
	await process_frame
	var tag := "en " + size_name
	var seen := 0
	# --- Einstellungen
	var st := await open_scene("res://scenes/ui/settings_menu.tscn")
	seen += scan(st, tag + " Einstellungen")
	await shot("einstellungen_en_" + size_name.replace(":", "x"))
	# --- Skins
	var sk := await open_scene("res://scenes/ui/skin_select.tscn", 1.0)
	seen += scan(sk, tag + " Skins")
	await shot("skins_en_" + size_name.replace(":", "x"))
	# Skin-Karten: Name und Bedingung passen in die Karte
	var cards := 0
	for c: Control in sk.find_children("*", "Control", true, false):
		if c.has_method("name_fits"):
			cards += 1
			if not bool(c.call("name_fits", 26)):
				overflow.append("%s Skins: Name „%s“ passt nicht in die Karte" % [tag, SkinsC.display_name(str(c.get("skin_id")))])
			var cost: String = SkinsC.condition_text(str(c.get("skin_id")))
			var cf: Font = load("res://addons/coldrock-theme/assets/fonts/clean-bold.ttf")
			if cf.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x > c.custom_minimum_size.x - 12.0 - 38.0:
				overflow.append("%s Skins: Bedingung „%s“ passt nicht in die Karte" % [tag, cost])
	check(cards == 12, "%s: zwölf Skin-Karten (mit Katze, N6) geprüft (%d)" % [tag, cards])
	# --- Weltkarte: Levelkarte und Übersicht
	gs.progress = {}
	for w in range(1, 4):
		for id: String in LC.ids_for_world(w):
			gs.progress[id] = {"done": true, "thrifty": true, "drop": true}
	gs.unlocks_seen = {"1": true, "2": true, "3": true, "4": true}
	gs.set_map_pos(4, "w04_02")
	var map := await open_scene("res://scenes/ui/world_map.tscn", 1.2)
	seen += scan(map, tag + " Levelkarte")
	await shot("levelkarte_en_" + size_name.replace(":", "x"))
	for id in ["w04_09", "w04_12", "w04_13"]:
		if map.has_method("walk_to"):
			pass
	WM.set("open_overview", true)
	map = await open_scene("res://scenes/ui/world_map.tscn", 1.2)
	seen += scan(map, tag + " Weltkarte")
	await shot("weltkarte_en_" + size_name.replace(":", "x"))
	var oc: Node = map.get("world_canvas")
	if oc != null:
		for w in range(1, LC.WORLD_COUNT + 1):
			var rr: Rect2 = oc.call("label_rect", w)
			var vw := root.get_visible_rect()
			if rr.position.x < -1.0 or rr.end.x > vw.size.x + 1.0:
				overflow.append("%s Übersicht: Welt %d, Name und Zeile ragen aus dem Bild (%.0f bis %.0f)" % [tag, w, rr.position.x, rr.end.x])
	# --- Abspann
	map.call("_show_credits")
	await create_timer(1.2).timeout
	seen += scan(map.get_node("Credits"), tag + " Abspann")
	await shot("abspann_en_" + size_name.replace(":", "x"))
	# --- Level: Pause, Karten, Hinweise, Regeln
	gs.progress = {}
	gs.notes = {}
	var level_cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	level_cls.set("next_level_path", LC.path_for("w01_03"))
	var fade := root.get_node("SceneFade")
	fade.change_scene("res://scenes/puzzle/puzzle_level.tscn")
	for i in 600:
		await process_frame
		if not fade.is_busy():
			break
	await create_timer(1.0).timeout
	var lv: Node = current_scene
	if lv != null and lv.get("hud") != null:
		var hud: Node = lv.hud
		# Hinweise: jeder Text im Bild und im Feld
		var view := root.get_visible_rect()
		var msgs := 0
		for r: Array in csv_rows():
			if (r[0] as String).begins_with("MSG_") or r[0] == "HUD_STUCK":
				msgs += 1
				hud.message(LangC.t(r[0]), false)
				hud.stuck_label.text = LangC.t(r[0])
				var f: Font = hud.feedback.get_theme_font("font")
				var w: float = f.get_string_size(hud.feedback.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
				if w > view.size.x - 40.0:
					overflow.append("%s Hinweis: „%s“ ist %.0f breit (Bild %.0f)" % [tag, hud.feedback.text, w, view.size.x])
				var sf: Font = hud.stuck_label.get_theme_font("font")
				if sf.get_string_size(LangC.t(r[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x > view.size.x - 40.0 and r[0] == "HUD_STUCK":
					overflow.append("%s Hinweis (kein Zug mehr): zu breit" % tag)
		check(msgs >= 5, "%s: %d Hinweistexte gegen die Bildbreite geprüft" % [tag, msgs])
		hud.message("", false)
		hud.open_pause()
		await create_timer(0.8).timeout
		seen += scan(hud.pause_overlay, tag + " Pause")
		await shot("pause_en_" + size_name.replace(":", "x"))
		hud.close_pause()
		# Erklärkarten: alle, mit englischem Titel und Text
		var notes_ids: PackedStringArray = NotesC.ids()
		var tall := 0
		for id in notes_ids:
			LangC.set_language("de")
			var cd: Control = NoteCardC.new(id, false, true, 300.0)
			root.add_child(cd)
			await process_frame
			var h_de := cd.size.y
			cd.queue_free()
			LangC.set_language("en")
			var card: Control = NoteCardC.new(id, false, true, 300.0)
			root.add_child(card)
			await process_frame
			seen += scan(card, tag + " Karte " + id)
			if card.size.y > h_de + 26.0:
				overflow.append("%s Karte %s: englisch %.0f hoch, deutsch %.0f (mehr als eine Zeile länger)" % [tag, id, card.size.y, h_de])
			tall += 1
			card.queue_free()
		check(tall == notes_ids.size(), "%s: %d Erklärkarten geprüft" % [tag, tall])
		# Abschluss-Bildschirm (echt): drei Stände, alle Unterzeilen und der Geheimweg-Text
		var ends := 0
		for variant: Array in [[[true, false, false], [false, false, false], false, false],
				[[true, true, false], [true, false, false], false, true], [[true, true, true], [true, true, false], true, true]]:
			var fl: Array[bool] = [variant[0][0], variant[0][1], variant[0][2]]
			var kp: Array[bool] = [variant[1][0], variant[1][1], variant[1][2]]
			hud.show_level_end(LC.name_of("w01_03"), fl, kp, variant[2], variant[3],
				"He jumped, and the paper gave way beneath him like snow in March.", true)
			await create_timer(0.5).timeout
			seen += scan(hud.win_overlay, tag + " Abschluss")
			if ends == 1:
				await shot("abschluss_en_" + size_name.replace(":", "x"))
			hud.close_win_overlay()
			await process_frame
			ends += 1
		check(ends == 3, "%s: Abschluss-Bildschirm in drei Ständen geprüft" % tag)
		# Notizen (echt): drei Reiter
		gs.notes = {}
		for id in NotesC.ids():
			gs.notes[id] = true
		for id: String in LC.ids_for_world(1):
			gs.pages[id] = true
		var sc := 0
		for w in range(1, 6):
			for id: String in LC.ids_for_world(w):
				sc += 1
				if sc % 3 != 0:   # jeder dritte Fetzen fehlt: Lücken sichtbar
					gs.progress[id] = {"done": true, "thrifty": true, "drop": true}
		await open_scene("res://scenes/ui/settings_menu.tscn", 0.5)   # leerer Grund: kein Level-HUD hinter den Notizen
		var panel: Control = load("res://scripts/ui/notes_panel.gd").new()
		root.add_child(panel)
		await create_timer(0.4).timeout
		for tb in ["karten", "geschichte", "heftseiten"]:
			panel.call("show_tab", tb)
			await create_timer(0.4).timeout
			seen += scan(panel, tag + " Notizen " + tb)
			await shot("notizen_%s_en_%s" % [tb, size_name.replace(":", "x")])
		panel.queue_free()
		await process_frame
	else:
		overflow.append(tag + ": Level w01_03 ließ sich nicht öffnen")
	check(seen > 60, "%s: %d Texte der Oberflächen geprüft" % [tag, seen])

## Texte, die keine eigene Oberfläche haben (Kopfzeile des Levels, Abschluss-Bildschirm, Notizen-Reiter).
func static_widths() -> void:
	var probe_font: Font = load("res://addons/coldrock-theme/assets/fonts/clean.ttf")
	var bold: Font = load("res://addons/coldrock-theme/assets/fonts/clean-bold.ttf")
	var view_w := 720.0
	# Kopfzeile: Titel (34) muss zwischen die runden Knöpfe passen (Zettel höchstens Bildbreite - 236)
	var worst := 0.0
	var worst_id := ""
	var names := 0
	for w in range(1, LC.WORLD_COUNT + 1):
		for id: String in LC.ids_for_world(w):
			names += 1
			var x := probe_font.get_string_size(LC.name_of(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
			if x > worst:
				worst = x
				worst_id = id
	check(names == 65, "alle 65 Levelnamen geprüft (%d)" % names)
	check(worst + 56.0 <= view_w - 236.0, "längster Levelname „%s“ (%s): %.0f breit, Platz %.0f" % [LC.name_of(worst_id), worst_id, worst, view_w - 236.0 - 56.0])
	# Startkarte der Weltkarte: „Finale: <Name>“ in 26 px Knopfschrift auf der Platte (Breite 560)
	var wide := 0.0
	for w in range(1, LC.WORLD_COUNT + 1):
		for id: String in LC.ids_for_world(w):
			var s := "%d  %s" % [LC.number_of(id), LC.name_of(id)]
			if LC.type_of(id) == "boss":
				s = LangC.t("MAP_FINALE") % LC.name_of(id)
			elif LC.type_of(id) == "bonus":
				s = LangC.t("MAP_BONUS") % LC.name_of(id)
			wide = maxf(wide, bold.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x)
	check(wide <= 560.0 - 40.0, "längster Titel der Startkarte: %.0f breit (Platz 520)" % wide)
	# Abschluss-Bildschirm: Sterne-Beschriftung 24 px, Spalte 162; Unterzeile 18 px; Zusatz nur
	var col := 162.0
	for key in ["END_STAR_DONE", "END_STAR_THRIFTY", "END_STAR_DROP"]:
		var x := bold.get_string_size(LangC.t(key), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		check(x <= col, "Abschluss %s: „%s“ %.0f breit (Spalte %.0f)" % [key, LangC.t(key), x, col])
	for key in ["END_NONE_HERE", "END_ALREADY", "END_FEWER_ECHOES"]:
		var x := 0.0
		for line in LangC.t(key).split("\n"):
			x = maxf(x, probe_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x)
		check(x <= col, "Abschluss %s: %.0f breit (Spalte %.0f)" % [key, x, col])
	var sec := probe_font.get_string_size(LangC.t("END_SECRET"), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	check(sec <= 600.0, "Abschluss „%s“: %.0f breit (Blatt 630)" % [LangC.t("END_SECRET"), sec])
	# Notizen-Reiter: Tabs 200 x 78; die Pille schrumpft die Schrift, Raum für den Text ca. 160 bei Schrift 18
	for key in ["TAB_CARDS", "TAB_STORY", "TAB_PAGES"]:
		var x := bold.get_string_size(LangC.t(key), HORIZONTAL_ALIGNMENT_LEFT, -1, MIN_BUTTON_FONT).x
		check(x <= 160.0, "Reiter %s: „%s“ %.0f breit bei Schrift 18 (Platz 160)" % [key, LangC.t(key), x])
	var hint := probe_font.get_string_size(LangC.t("TITLE_HINT"), HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x
	check(hint <= 720.0, "Titeltext: %.0f breit bei Schrift 50 (sicherer Bereich 720)" % hint)

# ---------------------------------------------------------------- Lauf

func _run() -> void:
	await process_frame
	create_timer(280.0).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		print("Sprachtest: Zeitlimit")
		quit(1))
	var t0 := Time.get_ticks_msec()
	shots = "shots" in OS.get_cmdline_user_args()
	gs = root.get_node("GameState")
	LC = load("res://scripts/puzzle/level_catalog.gd")
	LangC = load("res://scripts/universally/lang.gd")
	NotesC = load("res://scripts/universally/notes.gd")
	SkinsC = load("res://scripts/universally/skins.gd")
	WorldInfoC = load("res://scripts/ui/world_info.gd")
	NoteCardC = load("res://scripts/ui/note_card.gd")
	WM = load("res://scripts/ui/world_map.gd")
	gs.save_path = "user://i18n_test.save"
	gs.progress = {}
	gs.notes = {}
	gs.map_pos = {}
	gs.settings["reduce_motion"] = false
	gs.settings["language"] = ""

	# --- 1. Systemsprache
	print("== Systemsprache ==")
	for c: Array in [["de", "de"], ["de_DE", "de"], ["de_AT", "de"], ["DE", "de"], ["en_US", "en"],
			["en", "en"], ["fr_FR", "en"], ["es", "en"], ["ja", "en"], ["nl", "en"]]:
		LangC.set("system_override", c[0])
		gs.settings["language"] = ""
		check(LangC.current() == c[1], "Systemsprache „%s“ -> %s (war %s)" % [c[0], c[1], LangC.current()])
	LangC.set("system_override", "fr_FR")
	gs.settings["language"] = "de"
	check(LangC.current() == "de", "gespeicherte Wahl de gewinnt gegen die Systemsprache fr")
	LangC.set("system_override", "de_DE")
	gs.settings["language"] = "en"
	check(LangC.current() == "en", "gespeicherte Wahl en gewinnt gegen die Systemsprache de")
	gs.settings["language"] = "xx"
	check(LangC.current() == "de", "ungültige Wahl fällt auf die Systemsprache zurück")

	# Alter Stand ohne Feld
	LangC.set("system_override", "en_GB")
	gs.save_path = "user://i18n_old.save"
	var f := FileAccess.open(gs.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 9, "levels": {}, "secrets": {}, "settings": {"haptics": true,
		"volume": 0.5, "music_volume": 0.6, "skin": "schwarz", "reduce_motion": false}, "notes": {}, "map": {}}))
	f.close()
	gs._load(false)
	check(str(gs.settings["language"]) == "" and LangC.current() == "en", "alter Stand ohne Feld: Systemsprache (en)")
	check(is_equal_approx(float(gs.settings["volume"]), 0.5), "alter Stand: übrige Einstellungen bleiben")
	LangC.set("system_override", "de_DE")
	check(LangC.current() == "de", "alter Stand folgt der Systemsprache auch danach (de)")
	# Wahl wird gespeichert
	set_lang("en")
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(gs.save_path))
	check(typeof(saved) == TYPE_DICTIONARY and str((saved["settings"] as Dictionary).get("language", "")) == "en",
		"die Wahl steht im Spielstand (settings.language = en)")
	check(TranslationServer.get_locale() == "en", "Godot-Sprache ist en")
	gs.settings["language"] = ""
	gs._load(false)
	check(LangC.current() == "en", "nach dem Neuladen gilt die gespeicherte Wahl")
	check(int((saved as Dictionary)["version"]) == 9, "Spielstandversion unverändert (9)")
	gs.save_path = "user://i18n_test.save"
	gs.settings["language"] = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://i18n_old.save"))

	# --- 2. Tabelle
	print("== Tabelle ==")
	var rows := csv_rows()
	check(rows.size() > 300, "%d Schlüssel in der Tabelle" % rows.size())
	var bad := 0
	for lang in ["de", "en"]:
		set_lang(lang)
		var col := 1 if lang == "de" else 2
		for r: Array in rows:
			var got: String = LangC.t(r[0])
			if got != str(r[col]).replace("\\n", "\n") or got == r[0] or got.strip_edges() == "":
				bad += 1
				print("       falsch in %s: %s -> „%s“" % [lang, r[0], got])
	check(bad == 0, "jeder Schlüssel liefert in beiden Sprachen seinen Text (%d falsch)" % bad)
	set_lang("de")
	check(LangC.t("BTN_BACK") == "Zurück" and LangC.t("HUD_PAUSE") == "Pause", "Deutsch: Zurück, Pause")
	set_lang("en")
	check(LangC.t("BTN_BACK") == "Back" and LangC.t("HUD_PAUSE") == "Paused", "Englisch: Back, Paused")
	check(LangC.n("STARS_COUNT", 1) == "1 star" and LangC.n("STARS_COUNT", 5) == "5 stars", "Einzahl und Mehrzahl (en)")
	set_lang("de")
	check(LangC.n("STARS_COUNT", 1) == "1 Stern" and LangC.n("STARS_COUNT", 5) == "5 Sterne", "Einzahl und Mehrzahl (de)")

	# --- 3. Daten
	print("== Daten ==")
	var story: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/story.json"))
	var fe: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/fetzen_en.json"))
	var ids_all: Array[String] = []
	for w in range(1, LC.WORLD_COUNT + 1):
		for id: String in LC.ids_for_world(w):
			ids_all.append(id)
	var data_bad := 0
	for lang in ["de", "en"]:
		set_lang(lang)
		var Story_cls: GDScript = load("res://scripts/universally/story.gd")
		for id in ids_all:
			var nm: String = LC.name_of(id)
			if nm == "" or nm.begins_with("LEVEL_"):
				data_bad += 1
				print("       Levelname fehlt: ", id, " ", lang)
			var k := int(Story_cls.call("scrap_number", id))
			if k > 0:
				var wd := str(LC.world_of(id))
				var want: String = str((story["fetzen"][wd] as Array)[k - 1]) if lang == "de" else str((fe[wd] as Array)[k - 1])
				if str(Story_cls.call("scrap_text", id)) != want:
					data_bad += 1
					print("       Fetzen falsch: ", id, " ", lang)
		for id: String in NotesC.ids():
			if NotesC.title(id) == "" or NotesC.text(id) == "" or NotesC.title(id).begins_with("NOTE_"):
				data_bad += 1
				print("       Karte unvollständig: ", id, " ", lang)
		for s: Dictionary in SkinsC.all():
			if SkinsC.display_name(str(s["id"])).begins_with("SKIN_"):
				data_bad += 1
		for w in range(1, 6):
			if WorldInfoC.name_of(w).begins_with("WORLD_"):
				data_bad += 1
	check(data_bad == 0, "Levelnamen, Fetzen, Karten, Skins, Welten in beiden Sprachen (%d Fehler)" % data_bad)
	set_lang("de")
	check(LC.name_of("w01_12") == "Die letzte Seite" and WorldInfoC.name_of(1) == "Notizbuch", "Deutsch: Die letzte Seite, Notizbuch")
	check(SkinsC.display_name("origami") == "Gefaltete Hoffnung", "Deutsch: Skin Gefaltete Hoffnung")
	set_lang("en")
	check(LC.name_of("w01_12") == "The Last Page" and WorldInfoC.name_of(1) == "Notebook" and WorldInfoC.name_of(5) == "Ink Painting",
		"Englisch: The Last Page, Notebook, Ink Painting")
	check(SkinsC.display_name("origami") == "Folded Hope" and SkinsC.display_name("erste_skizze") == "New Beginning",
		"Englisch: Skins laut Glossar")
	check(LC.name_of("w1") == LC.name_of("w1") and NotesC.title("steigen") == "Echo", "Englisch: Karte „Echo“")
	check(NotesC.title("papier") == "Thin Paper", "Englisch: Karte „Thin Paper“")
	NotesC.set("world", 3)
	check(NotesC.title("papier") == "Tissue Paper" and NotesC.title("wind") == "Fan", "Englisch: Welt-3-Titel Tissue Paper, Fan")
	NotesC.set("world", 5)
	check(NotesC.title("nass") == "Fresh Ink" and NotesC.title("presse") == "Seal", "Englisch: Welt-5-Titel Fresh Ink, Seal")
	NotesC.set("world", 0)
	set_lang("de")
	NotesC.set("world", 3)
	check(NotesC.title("papier") == "Seidenpapier" and NotesC.title("wind") == "Fächer", "Deutsch: Seidenpapier, Fächer")
	NotesC.set("world", 0)

	# --- 4. Umschalten in den Einstellungen, sofort
	print("== Umschalten ==")
	root.size = Vector2i(1080, 1920)
	set_lang("de")
	var menu := await open_scene("res://scenes/ui/settings_menu.tscn")
	check(is_scene("settings_menu.gd"), "Einstellungen offen")
	check(menu.title_label.text == "Einstellungen" and menu.back_btn.text == "Zurück", "Deutsch: Einstellungen / Zurück")
	var b_en := menu.get_node("%LanguageRow/Lang_en") if false else find_button(menu, "EN")
	var b_de := find_button(menu, "DE")
	check(b_en != null and b_de != null, "Knöpfe DE und EN da")
	check(menu.lang_btns["de"].get_node("Pill").filled and not menu.lang_btns["en"].get_node("Pill").filled, "Deutsch ist die gefüllte Pille")
	b_en.pressed.emit()
	await process_frame
	check(LangC.current() == "en" and TranslationServer.get_locale() == "en", "EN gedrückt: Sprache en")
	check(menu.title_label.text == "Settings" and menu.back_btn.text == "Back" and menu.effects_label.text == "Effects"
		and menu.music_label.text == "Music" and menu.language_label.text == "Language", "sofort Englisch, ohne Neustart (Titel, Zurück, Regler)")
	check(menu.haptics_btn.text == "Vibration: on" and menu.wipe_btn.text == "Delete progress"
		and menu.stars_label.text.begins_with("Stars collected:"), "Knöpfe und Sterne sofort Englisch")
	check(menu.lang_btns["en"].get_node("Pill").filled and not menu.lang_btns["de"].get_node("Pill").filled, "Englisch ist jetzt die gefüllte Pille")
	check(str(gs.settings["language"]) == "en", "im Spielstand gespeichert")
	menu.wipe_btn.pressed.emit()
	check(menu.wipe_btn.text == "Really? Tap again", "Löschen-Bestätigung englisch")
	b_de.pressed.emit()
	await process_frame
	check(menu.title_label.text == "Einstellungen" and menu.back_btn.text == "Zurück" and menu.wipe_btn.text == "Wirklich? Nochmal tippen",
		"DE gedrückt: sofort wieder Deutsch, auch die offene Rückfrage")
	b_en.pressed.emit()
	await process_frame
	menu.back_btn.pressed.emit()
	await create_timer(1.5).timeout
	check(not is_scene("settings_menu.gd") and LangC.current() == "en", "nach Zurück bleibt die Sprache Englisch")

	# --- 4b. Heftseiten nach Sprache (Seite 6 und 12), auch beim Umschalten ohne Neustart
	print("== Heftseiten nach Sprache ==")
	var MPc: GDScript = load("res://scripts/ui/map_pages.gd")
	var SDc: GDScript = load("res://scripts/puzzle/sheet_drawing.gd")
	var pnl: Control = load("res://scripts/ui/notes_panel.gd").new()
	gs.pages["w01_06"] = true
	gs.pages["w01_03"] = true
	set_lang("de")
	root.add_child(pnl)
	await process_frame
	pnl.call("show_tab", "heftseiten")
	await process_frame
	var slot6: Control = pnl.find_child("Page_06", true, false)
	var slot3: Control = pnl.find_child("Page_03", true, false)
	check(slot6 != null and not (slot6.get("_tex") as Texture2D).resource_path.contains("/en/"), "Notizen, Deutsch: Seite 6 deutsch")
	check(SDc.call("texture", "w01_06").resource_path.ends_with("zeichnung_06.webp"), "Raum, Deutsch: Zeichnung 6 deutsch")
	set_lang("en")
	await process_frame
	check((slot6.get("_tex") as Texture2D).resource_path.contains("/en/"), "Notizen: Seite 6 wird beim Umschalten englisch (ohne Neustart)")
	check((slot3.get("_tex") as Texture2D).resource_path == (MPc.call("tex_path", 2, "klein") as String), "Notizen: Seite 3 bleibt dieselbe Datei")
	check(SDc.call("texture", "w01_06").resource_path.ends_with("zeichnung_06_en.webp")
		and SDc.call("texture", "w01_12").resource_path.ends_with("zeichnung_12_en.webp"), "Raum, Englisch: Zeichnung 6 und 12 englisch")
	set_lang("de")
	await process_frame
	check(not (slot6.get("_tex") as Texture2D).resource_path.contains("/en/"), "Notizen: zurück auf Deutsch, Seite 6 deutsch")
	pnl.queue_free()
	await process_frame
	set_lang("en")

	# --- 5. Überlauf in Englisch
	print("== Überlauf (Englisch) ==")
	set_lang("en")
	await static_widths_wrapper()
	for sz: Array in SIZES:
		await run_surfaces(sz[0], sz[1])
	for o in overflow:
		print("  FAIL ", o)
	failures += overflow.size()
	check(overflow.is_empty(), "kein Text läuft über oder wird abgeschnitten (%d Funde), kleinste Knopfschrift %d" % [overflow.size(), worst_button_font])

	set_lang("de")
	gs.settings["language"] = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://i18n_test.save"))
	print("Sprachtest: %d Fehler (%d Prüfungen, %.1f s)" % [failures, checks, float(Time.get_ticks_msec() - t0) / 1000.0])
	quit(1 if failures > 0 else 0)

func static_widths_wrapper() -> void:
	static_widths()
