extends SceneTree

## Fünf Welten, eine davon im Bau (Regen, Welt 4; Masterplan „Trauer“, T1.0).
##   - Katalog: fünf Welten mit Namen; eine Welt darf Lücken in den
##     Levelnummern haben, kein Abschlusslevel oder gar kein Level
##   - Freischaltung: Welt 4 öffnet nach dem Abschlusslevel von Welt 3. Solange
##     Welt 4 kein Abschlusslevel hat, hält sie Welt 5 nicht auf (Welt 5 öffnet
##     wie bisher nach Welt 3); mit Abschlusslevel gilt die Kette
##   - Summen zählen, was es gibt (Sterne, Fetzen)
##   - Weltkarte: fünf Welten passen auf 16:9, 20:9 und 21:9, kein Name liegt
##     unter einem Bild oder auf einem anderen Namen, das Licht liegt über der
##     letzten Welt
##   - Skin-Schwellen, Welt-Themen, Raumwechsel je Welt
## Solange Welt 4 keine eigenen Level hat, stellt der Test ihr die drei
## Pilot-Level in den Katalog (nur im Speicher, keine Datei). Hat sie kein
## Abschlusslevel, bekommt sie für den Kettentest ein erfundenes.
##   godot --headless --path game --script res://../tools/dev/worlds_test.gd
## Mit Fenster und `-- shots`: Bilder nach build/worlds/.

const OUT := "res://../build/worlds/"
const SIZES := [["16:9", Vector2i(360, 640)], ["20:9", Vector2i(360, 800)], ["21:9", Vector2i(360, 840)]]
## Die Pilot-Level aus dem Masterplan (Lauf T1), falls es noch keine gibt.
const FAKE := {4: [1, 5, 9]}
const WORLDS := 5

var failures := 0
var gs: Node
var catalog: GDScript
var shots := false
var real_ids := PackedStringArray()
var faked := {}       # Welt -> true, wenn ihre Level erfunden sind

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	if ok:
		print("  OK   ", message)
	else:
		failures += 1
		print("  FAIL ", message)

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func snap(name: String) -> void:
	if not shots:
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")

## Stellt den Katalog: die echten Level, dazu für jede Welt in `worlds`, die
## keine eigenen hat, die erfundenen.
func set_catalog(worlds: Array) -> void:
	var ids := PackedStringArray(real_ids)
	faked = {}
	for w: int in worlds:
		var has_own := false
		for id in real_ids:
			if catalog.world_of(id) == w:
				has_own = true
		if has_own:
			continue
		faked[w] = true
		for n: int in FAKE[w]:
			var id := "w%02d_%02d" % [w, n]
			ids.append(id)
			catalog._meta[id] = {"name": "Erfunden %d" % n, "type": "normal"}
	ids.sort()
	catalog._cache = ids

## Gibt Welt `w` ein erfundenes Abschlusslevel, wenn sie keines hat.
func add_boss(w: int) -> String:
	if catalog.boss_of(w) != "":
		return catalog.boss_of(w)
	var id := "w%02d_%02d" % [w, catalog.BOSS_NUMBER]
	var ids := PackedStringArray(catalog._cache)
	ids.append(id)
	ids.sort()
	catalog._meta[id] = {"name": "Erfundener Abschluss", "type": "boss"}
	catalog._cache = ids
	return id

func solve_world(w: int) -> void:
	for id: String in catalog.ids_for_world(w):
		gs.progress[id] = {"done": true, "thrifty": true, "drop": true}

func open_map(overview: bool) -> Node:
	load("res://scripts/ui/world_map.gd").set("open_overview", overview)
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(0.5)
	return current_scene

func _run() -> void:
	await process_frame
	create_timer(240).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	shots = "shots" in OS.get_cmdline_user_args()
	if shots:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/worlds-progress.save"
	gs.progress = {}
	gs.secrets = {}
	gs.notes = {}
	gs.map_pos = {}
	root.size = Vector2i(360, 800)
	catalog = load("res://scripts/puzzle/level_catalog.gd")
	var story: GDScript = load("res://scripts/universally/story.gd")
	var info: GDScript = load("res://scripts/ui/world_info.gd")
	real_ids = PackedStringArray(catalog.all_ids())

	print("== Katalog ==")
	check(catalog.WORLD_COUNT == WORLDS, "Das Spiel hat fünf Welten")
	check(info.name_of(1) == "Notizbuch" and info.name_of(2) == "Wüste" and info.name_of(3) == "Origami"
		and info.name_of(4) == "Regen" and info.name_of(5) == "Tuschebild",
		"Die Welten heißen Notizbuch, Wüste, Origami, Regen, Tuschebild")
	check(catalog.ids_for_world(1).size() == 13 and catalog.ids_for_world(2).size() == 13
		and catalog.ids_for_world(3).size() == 13 and catalog.ids_for_world(5).size() == 13,
		"Welt 1, 2, 3 und 5 haben je 13 Level")
	check(catalog.boss_of(5) == "w05_12" and catalog.is_finale("w05_12") and not catalog.is_finale("w03_12"),
		"Das Finale ist das Abschlusslevel von Welt 5")
	var real_levels := real_ids.size()
	var real_stars := 0
	for w in range(1, WORLDS + 1):
		real_stars += int(info.stars_of(w).y)
		print("       Welt %d: %d Level" % [w, catalog.ids_for_world(w).size()])
	check(real_stars == real_levels * 3 - 1, "Mögliche Sterne zählen, was es gibt (das offene Blatt hat nur zwei): %d Level, %d Sterne" % [real_levels, real_stars])
	# Lauf T6, B6: sechs Fetzen je Welt (Level 1, 3, 5, 7, 9, 12), zusammen 30.
	check(story.total_count() <= real_levels and story.total_count() == 30,
		"Fetzen: sechs je Welt, zusammen %d" % story.total_count())
	check(story.levels_in_text_order(4).size() == 6 and story.levels_in_text_order(5).size() == 6,
		"Welt 4 und Welt 5 haben je 6 Fetzen im Reiter Geschichte")

	print("== Freischaltung: Welt 4 im Bau ==")
	set_catalog([4])
	var w3: PackedStringArray = catalog.path_ids(3)
	var w4: PackedStringArray = catalog.path_ids(4)
	var w5: PackedStringArray = catalog.path_ids(5)
	var real_boss4: bool = catalog.boss_of(4) != ""
	gs.progress = {}
	check(not catalog.world_unlocked(2) and not catalog.world_unlocked(3) and not catalog.world_unlocked(4)
		and not catalog.world_unlocked(5), "Am Anfang sind Welt 2 bis 5 zu")
	check(catalog.blocking_world(5) == 1, "Welt 5 nennt als Sperre die erste offene Welt davor (1)")
	solve_world(1)
	check(catalog.world_unlocked(2) and not catalog.world_unlocked(3), "Nach dem Abschlusslevel von Welt 1 öffnet nur Welt 2")
	solve_world(2)
	for id: String in w3:
		if id != catalog.boss_of(3):
			gs.progress[id] = {"done": true}
	check(not catalog.world_unlocked(4) and not catalog.is_unlocked(w4[0]) and catalog.blocking_world(4) == 3,
		"Ohne das Abschlusslevel von Welt 3 bleibt Welt 4 zu")
	check(not catalog.world_unlocked(5) and catalog.blocking_world(5) == 3, "Welt 5 wartet auf Welt 3")
	gs.progress[catalog.boss_of(3)] = {"done": true}
	check(catalog.world_unlocked(4) and catalog.is_unlocked(w4[0]),
		"Nach dem Abschlusslevel von Welt 3 ist das erste vorhandene Level von Welt 4 offen (%s)" % w4[0])
	if not real_boss4:
		check(catalog.world_unlocked(5) and catalog.is_unlocked(w5[0]) and catalog.blocking_world(5) == 0
			and not catalog.world_done(4),
			"Welt 4 ohne Abschlusslevel hält Welt 5 nicht auf: Welt 5 ist nach Welt 3 offen, auch wenn in Welt 4 nichts geschafft ist")
	var in_order := true
	for i in w4.size():
		in_order = in_order and catalog.is_unlocked(w4[i]) and catalog.frontier(4) == w4[i]
		if i + 1 < w4.size() and catalog.type_of(w4[i + 1]) != "boss":
			in_order = in_order and not catalog.is_unlocked(w4[i + 1]) and catalog.next_id(w4[i]) == w4[i + 1]
		gs.progress[w4[i]] = {"done": true}
	check(in_order, "Die Level von Welt 4 öffnen der Reihe nach, auch über Lücken in den Nummern: %s" % ", ".join(w4))
	if not real_boss4:
		check(catalog.world_done(4) and story.sequence_after(w4[w4.size() - 1]) == "",
			"Ohne Abschlusslevel ist Welt 4 durch, wenn alle ihre Level geschafft sind; es spielt keine Bildfolge")
		check(catalog.bonus_of(4) == "" or catalog.is_unlocked(catalog.bonus_of(4)) == gs.has_secret(4),
			"Welt 4 ohne Bonuslevel: nichts zu öffnen")
	if faked.has(4):
		check(info.stars_of(4) == Vector2i(3, 9) and story.total_count() == 52,
			"Eine Welt im Bau zählt ihre Sterne (9 mögliche bei 3 Leveln), aber keine Fetzen ohne Text")
	# Sobald Welt 4 ein Abschlusslevel hat, gilt die Kette: Welt 5 wartet darauf.
	var boss4 := add_boss(4)
	gs.progress = {}
	solve_world(1)
	solve_world(2)
	solve_world(3)
	check(catalog.world_unlocked(4) and not catalog.world_unlocked(5) and catalog.blocking_world(5) == 4,
		"Mit Abschlusslevel in Welt 4 (%s): Welt 5 wartet auf Welt 4" % boss4)
	# Lauf T3, A1.1: Eine Welt, in der schon ein Level geschafft ist, bleibt
	# offen; die Kette gilt nur für Welten ohne geschafftes Level.
	gs.progress[w5[0]] = {"done": true}
	check(catalog.world_started(5) and catalog.world_unlocked(5) and catalog.is_unlocked(w5[0])
		and catalog.is_unlocked(w5[1]) and not catalog.is_unlocked(w5[2]) and catalog.frontier(5) == w5[1],
		"Ein geschafftes Level in Welt 5 (alter Spielstand): Welt 5 ist offen, ihre Level öffnen der Reihe nach")
	check(catalog.world_unlocked(4) and not catalog.world_started(4) and catalog.is_unlocked(catalog.path_ids(4)[0]),
		"Welt 4 ist dabei offen wie bisher nach Welt 3")
	gs.progress.erase(catalog.boss_of(3))
	check(catalog.world_unlocked(5) and not catalog.world_unlocked(4) and catalog.blocking_world(4) == 3,
		"Fehlt das Abschlusslevel von Welt 3: Welt 5 bleibt offen (dort ist etwas geschafft), Welt 4 ist zu")
	gs.progress = {w5[0]: {"done": true}}
	check(catalog.world_unlocked(5) and not catalog.world_unlocked(2) and not catalog.world_unlocked(3)
		and not catalog.world_unlocked(4), "Nur das eine Level in Welt 5: Welt 5 offen, Welt 2 bis 4 folgen der Kette")
	gs.progress = {}
	solve_world(1)
	solve_world(2)
	solve_world(3)
	check(not catalog.world_started(5) and not catalog.world_unlocked(5) and catalog.blocking_world(5) == 4,
		"Frischer Stand ohne Level in Welt 5: Kette wie bisher, Welt 5 wartet auf Welt 4")
	for id: String in catalog.path_ids(4):
		if id != boss4:
			gs.progress[id] = {"done": true}
	check(not catalog.world_unlocked(5), "Alle Level von Welt 4 außer dem Abschlusslevel: Welt 5 bleibt zu")
	gs.progress[boss4] = {"done": true}
	check(catalog.world_unlocked(5) and catalog.is_unlocked(w5[0]) and story.sequence_after(boss4) == "welt4",
		"Nach dem Abschlusslevel von Welt 4 öffnet Welt 5 und die Bildfolge welt4 spielt (T6)")
	check(not catalog.is_finale(boss4), "Das Abschlusslevel von Welt 4 ist nicht das Finale")
	# Welt 4 ganz ohne Level hält Welt 5 nicht auf und ist selbst zu
	set_catalog([])
	if catalog.ids_for_world(4).is_empty():
		gs.progress = {}
		solve_world(1)
		solve_world(2)
		check(not catalog.world_unlocked(5), "Welt 4 leer: Welt 5 bleibt zu, bis Welt 3 geschafft ist")
		solve_world(3)
		check(not catalog.world_unlocked(4) and catalog.world_unlocked(5),
			"Welt 4 leer: Sie selbst ist zu (nicht gebaut), Welt 5 öffnet nach Welt 3")
		check(catalog.frontier(4) == "" and catalog.path_ids(4).is_empty() and info.stars_of(4) == Vector2i(0, 0),
			"Welt 4 leer: kein Level, keine Sterne, kein Absturz")

	print("== Skins, Themen, Raumwechsel ==")
	var skins: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/skins.json"))["skins"]
	var thresholds: Array = []
	var ids: Array = []
	var by_scene: Array = []
	for s: Dictionary in skins:
		ids.append(str(s["id"]))
		if s.has("bildfolge"):
			by_scene.append(str(s["id"]))
		else:
			thresholds.append(int(s.get("stars", 0)))
	check(ids == ["schwarz", "bleistift", "radiert", "asche", "origami", "brief", "regen", "frosch", "tusche", "bambus", "morgenlicht", "erste_skizze", "katze"],
		"Lauf N12: Standard-Inky und zwölf Skins in der Reihenfolge der Regie (%s)" % str(ids))
	check(thresholds == [0, 15, 30, 0, 70, 90, 0, 135, 0, 194, 0], "Skin-Schwellen: %s" % str(thresholds))
	check(by_scene == ["frosch", "morgenlicht"], "Nur Frosch (Welt 3) und Erstes Licht (Welt 4, Lauf N5) kommen mit einer Bildfolge, nicht über Sterne")
	check(thresholds.max() <= catalog.max_stars_total() and catalog.max_stars_total() == 194, "Jeder Skin ist mit allen 194 Sternen (65 Level) erreichbar")
	for w in range(1, WORLDS + 1):
		var path := "res://themes/world_%d.tres" % w
		var theme := load(path) as WorldTheme if ResourceLoader.exists(path) else null
		check(theme != null, "Welt %d hat ein Thema" % w)
		if theme != null:
			check(theme.scroll_wipe == (w == 2), "Welt %d: Raumwechsel %s" % [w, "Schriftrolle" if w == 2 else "Tintenwisch"])
			if w == 1:
				# Lauf W1: Welt 1 hat ein einziges Raum-Hintergrundbild (keine Ebenen), einen Karten-Untergrund und Seiten.
				# Lauf N7 R: Raum-Hintergrund und Wandfüllung stehen nicht mehr im Thema (N7Stil), nur noch Karte und Seiten.
				check(theme.room_background == null and theme.map_ground != null and theme.map_pages
					and theme.layer_middle == null and theme.layer_front == null
					and theme.wall_fill_texture == null, "Welt 1: Karten-Untergrund und Seiten (Raumgrund und Wandfüllung aus N7Stil)")
			else:
				check(theme.background != null and theme.layer_middle != null and theme.layer_front == null
					and theme.wall_fill_texture == null, "Welt %d: Hintergrund und Mittelebene für die Karte (Vorderebene und Wandfüllung entfallen, N7)" % w)
			# Lauf N1: Die Weltkarte zeigt Bildfolge (frei) und Skizze (gesperrt) statt eines Weltbilds.
			check(ResourceLoader.exists("res://textures/map/icons/gesperrt/welt%d_skizze.webp" % w)
				and ResourceLoader.exists(WorldIcon.frame_path(w, int(WorldIcon.files_of(w)[0])))
				and ResourceLoader.exists("res://textures/map/weltkarte/weltkarte_%d.webp" % w), "Welt %d hat Icon, Skizze und Weltkarten-Hintergrund" % w)
	check(WorldTheme.for_level("w04_01") == load("res://themes/world_4.tres")
		and WorldTheme.for_level("w05_12") == load("res://themes/world_5.tres"), "Level von Welt 4 und 5 bekommen ihr eigenes Thema")
	check((load("res://themes/world_4.tres") as WorldTheme).look == 0 and (load("res://themes/world_5.tres") as WorldTheme).look == 4
		and (load("res://themes/world_4.tres") as WorldTheme).background.resource_path.ends_with("w4_1_hinten.jpg")
		and (load("res://themes/world_5.tres") as WorldTheme).boss_layer.ends_with("boss_w5_lampe.png"),
		"Welt 4 ist der Regen (ohne Einkleidung), Welt 5 das Tuschebild (Einkleidung 4, Lampe)")
	var map_cls: GDScript = load("res://scripts/ui/world_map.gd")
	check(map_cls.special_form(5) == 5 and map_cls.special_form(4) == 1 and map_cls.special_form(3) == 3,
		"Knotenbilder: Welt 5 hat ihre eigenen, Welt 4 nimmt vorerst die von Welt 1")

	print("== Weltkarte ==")
	for state: String in ["leer", "zu", "offen"]:
		# leer: Welt 4 so, wie sie ist; zu/offen: mit Leveln, vor und nach Welt 3
		set_catalog([] if state == "leer" else [4])
		gs.progress = {}
		gs.map_pos = {}
		for k in range(1, WORLDS + 1):
			gs.unlocks_seen[str(k)] = true      # Lauf N1: keine Überblendung beim Freischalten
		solve_world(1)
		if state == "offen":
			solve_world(2)
			solve_world(3)
		for entry: Array in SIZES:
			root.size = entry[1]
			var map: Node = await open_map(true)
			var wc: Control = map.world_canvas
			var view := root.get_visible_rect().size
			var what := "%s, %s" % [state, entry[0]]
			var ok_pic := true
			var ok_label := true
			var ok_gap := true
			var rect_of_canvas := Rect2(Vector2.ZERO, wc.size)
			for w in range(1, WORLDS + 1):
				# Lauf N1: Bildkoordinaten; Tippkreis und Name liegen im Inhalt (bei 16:9 bis 21:9 im Bild)
				var pic: Rect2 = wc.picture_rect(w)
				var lab: Rect2 = wc.label_rect(w)
				ok_pic = ok_pic and rect_of_canvas.encloses(pic)
				ok_label = ok_label and rect_of_canvas.encloses(lab) and lab.position.x >= 14.0 and lab.end.x <= view.x - 14.0
				for v in range(1, WORLDS + 1):
					if v != w:
						ok_gap = ok_gap and not lab.intersects(wc.label_rect(v)) and not lab.intersects(wc.picture_rect(v))
			check(ok_pic, "%s: alle fünf Tippkreise liegen im Inhalt" % what)
			check(ok_label, "%s: jeder Name liegt im Schirm" % what)
			check(ok_gap, "%s: kein Name liegt auf einem anderen Namen oder Tippkreis" % what)
			for w in [4, 5]:
				var built: bool = not catalog.ids_for_world(w).is_empty()
				var want := "noch nicht gebaut"
				if built and catalog.world_unlocked(w):
					want = "Sternen"
				elif built:
					want = "nach Abschluss von Welt"
				check(str(wc.sub_of(w)).contains(want), "%s: Welt %d zeigt „%s“ (%s)" % [what, w, want, wc.sub_of(w)])
			await snap("weltkarte_%s_%s" % [state, str(entry[0]).replace(":", "zu")])
	# Tippen: nicht gebaut, gesperrt, offen
	root.size = Vector2i(360, 800)
	set_catalog([4])
	gs.progress = {}
	gs.map_pos = {}
	solve_world(1)
	solve_world(2)
	var m2: Node = await open_map(true)
	m2._on_world_tapped(5)
	check(m2.overview and m2.hint.text.contains("Welt 3"), "Tipp auf die gesperrte Welt 5 nennt Welt 3: " + m2.hint.text)
	m2._on_world_tapped(4)
	check(m2.overview and m2.hint.text.contains("Abschlusslevel von Welt 3"), "Tipp auf die gesperrte Welt 4 nennt Welt 3: " + m2.hint.text)
	solve_world(3)
	m2._on_world_tapped(4)
	await wait(2.2)
	check(not m2.overview and m2.world == 4 and m2.canvas != null and m2.canvas.ids.size() == catalog.path_ids(4).size(),
		"Welt 4 lässt sich betreten; ihre Levelkarte zeigt die vorhandenen Level (%d)" % catalog.path_ids(4).size())
	check(m2.current_id == catalog.path_ids(4)[0], "Inky steht auf dem ersten vorhandenen Level von Welt 4")
	check(m2.header.text == "Welt 4 — Regen", "Die Kopfzeile nennt die Welt: " + m2.header.text)
	check(m2.canvas.bonus_id == catalog.bonus_of(4) and (catalog.bonus_of(4) != "" or not m2.canvas.bonus_visible()),
		"Levelkarte Welt 4: ohne Bonuslevel kein Abzweig")
	await snap("levelkarte_welt4")
	gs.map_pos = {"world": 5}
	var m3: Node = await open_map(false)
	# Lauf T2: Welt 4 hat ihr Abschlusslevel, es gilt die Kette 3 -> 4 -> 5.
	if catalog.blocking_world(5) == 4:
		check(not catalog.world_unlocked(5) and not (not m3.overview and m3.world == 5),
			"Welt 5 bleibt zu, bis das Abschlusslevel von Welt 4 geschafft ist: " + m3.header.text)
	else:
		check(not m3.overview and m3.world == 5 and m3.header.text == "Welt 5 — Tuschebild",
			"Welt 5 öffnet nach Welt 3, solange Welt 4 kein Abschlusslevel hat: " + m3.header.text)
	await snap("levelkarte_welt5")
	set_catalog([])
	if catalog.ids_for_world(4).is_empty():
		gs.map_pos = {}
		var m4: Node = await open_map(true)
		m4._on_world_tapped(4)
		check(m4.overview and m4.hint.text.contains("noch nicht gebaut"), "Tipp auf eine Welt ohne Level: " + m4.hint.text)
		gs.map_pos = {"world": 4}
		var m5: Node = await open_map(false)
		check(not m5.overview and m5.world == 1, "Gemerkter Platz in einer Welt ohne Level: Die Karte öffnet Welt 1")
		gs.map_pos = {}

	if shots:
		# Die Levelkarten von Welt 1 bis 3 (die von 4 und 5 stehen oben)
		root.size = Vector2i(360, 800)
		gs.progress = {}
		solve_world(1)
		solve_world(2)
		for w in [1, 2, 3]:
			gs.map_pos = {"world": w}
			await open_map(false)
			await snap("levelkarte_welt%d" % w)
		# Ein Raum in jedem Welt-Thema (dieselbe Datei, nur anders eingekleidet)
		var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
		root.size = Vector2i(540, 1200)
		for w in range(1, WORLDS + 1):
			cls.theme_override_world = w
			cls.next_level_path = "res://levels/test_elements.level"
			change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
			await wait(1.0)
			current_scene.hud.hide_notes()
			await wait(0.3)
			await snap("raum_thema_welt%d" % w)
		cls.theme_override_world = 0
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
