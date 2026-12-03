extends SceneTree

## Vier Welten, zwei davon im Bau (Origami und Tuschebild, Lauf A, A1).
##   - Katalog: vier Welten mit Namen; eine Welt darf Lücken in den
##     Levelnummern haben, kein Abschlusslevel oder gar kein Level
##   - Freischaltung über die Lücke: nach dem Abschlusslevel von Welt 2 kommen
##     die vorhandenen Level der nächsten Welt in ihrer Reihenfolge, danach die
##     der übernächsten
##   - Summen zählen, was es gibt (Sterne, Fetzen)
##   - Weltkarte: vier Welten passen auf 16:9, 20:9 und 21:9, kein Name liegt
##     unter einem Bild oder auf einem anderen Namen, das Licht liegt über der
##     letzten Welt
##   - Skin-Schwellen, Welt-Themen, Raumwechsel je Welt
## Solange Welt 3 und 4 keine eigenen Level haben, stellt der Test ihnen
## erfundene in den Katalog (nur im Speicher, keine Datei).
##   godot --headless --path game --script res://../tools/dev/worlds_test.gd
## Mit Fenster und `-- shots`: Bilder nach build/worlds/.

const OUT := "res://../build/worlds/"
const SIZES := [["16:9", Vector2i(360, 640)], ["20:9", Vector2i(360, 800)], ["21:9", Vector2i(360, 840)]]
## Die Pilot-Level aus dem Plan (Teil 6, A4), falls es noch keine gibt.
const FAKE := {3: [1, 5, 10], 4: [1, 6, 10]}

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
	check(catalog.WORLD_COUNT == 4, "Das Spiel hat vier Welten")
	check(info.name_of(1) == "Notizbuch" and info.name_of(2) == "Wüste"
		and info.name_of(3) == "Origami" and info.name_of(4) == "Tuschebild", "Die Welten heißen Notizbuch, Wüste, Origami, Tuschebild")
	check(catalog.ids_for_world(1).size() == 13 and catalog.ids_for_world(2).size() == 13,
		"Welt 1 und 2 haben je 13 Level")
	var real_levels := real_ids.size()
	var real_stars := 0
	for w in range(1, 5):
		real_stars += int(info.stars_of(w).y)
		print("       Welt %d: %d Level" % [w, catalog.ids_for_world(w).size()])
	check(real_stars == real_levels * 3, "Mögliche Sterne zählen, was es gibt: %d Level, %d Sterne" % [real_levels, real_stars])
	check(story.total_count() <= real_levels and story.total_count() >= 26,
		"Fetzen zählen nur Level mit Text: %d" % story.total_count())

	print("== Freischaltung über eine Welt im Bau ==")
	set_catalog([3, 4])
	var w3: PackedStringArray = catalog.path_ids(3)
	var w4: PackedStringArray = catalog.path_ids(4)
	gs.progress = {}
	check(not catalog.world_unlocked(2) and not catalog.world_unlocked(3) and not catalog.world_unlocked(4),
		"Am Anfang sind Welt 2, 3 und 4 zu")
	check(catalog.blocking_world(4) == 1, "Welt 4 nennt als Sperre die erste offene Welt davor (1)")
	solve_world(1)
	check(catalog.world_unlocked(2) and not catalog.world_unlocked(3), "Nach dem Abschlusslevel von Welt 1 öffnet nur Welt 2")
	for id: String in catalog.path_ids(2):
		if id != catalog.boss_of(2):
			gs.progress[id] = {"done": true}
	check(not catalog.world_unlocked(3) and not catalog.is_unlocked(w3[0]),
		"Ohne das Abschlusslevel von Welt 2 bleibt Welt 3 zu")
	gs.progress[catalog.boss_of(2)] = {"done": true}
	check(catalog.world_unlocked(3) and catalog.is_unlocked(w3[0]),
		"Nach dem Abschlusslevel von Welt 2 ist das erste vorhandene Level von Welt 3 offen (%s)" % w3[0])
	check(not catalog.world_unlocked(4) and catalog.blocking_world(4) == 3, "Welt 4 wartet auf Welt 3")
	var in_order := true
	for i in w3.size():
		in_order = in_order and catalog.is_unlocked(w3[i]) and catalog.frontier(3) == w3[i]
		if i + 1 < w3.size():
			in_order = in_order and not catalog.is_unlocked(w3[i + 1]) and catalog.next_id(w3[i]) == w3[i + 1]
		gs.progress[w3[i]] = {"done": true}
	check(in_order, "Die Level von Welt 3 öffnen der Reihe nach, auch über Lücken in den Nummern: %s" % ", ".join(w3))
	if catalog.boss_of(3) == "":
		check(catalog.world_done(3) and story.sequence_after(w3[w3.size() - 1]) == "",
			"Ohne Abschlusslevel ist Welt 3 durch, wenn alle ihre Level geschafft sind; es spielt keine Bildfolge")
	check(catalog.world_unlocked(4) and catalog.is_unlocked(w4[0]) and (w4.size() < 2 or not catalog.is_unlocked(w4[1])),
		"Danach ist das erste vorhandene Level von Welt 4 offen (%s)" % w4[0])
	if faked.has(3) and faked.has(4):
		check(info.stars_of(3) == Vector2i(3, 9) and info.stars_of(4) == Vector2i(0, 9) and story.total_count() == 26,
			"Eine Welt im Bau zählt ihre Sterne (9 mögliche bei 3 Leveln), aber keine Fetzen ohne Text")
	# Welt 3 ganz ohne Level hält Welt 4 nicht auf
	if faked.has(3):
		set_catalog([4])
		gs.progress = {}
		solve_world(1)
		check(not catalog.world_unlocked(4), "Welt 3 leer: Welt 4 bleibt zu, bis Welt 2 geschafft ist")
		solve_world(2)
		check(not catalog.world_unlocked(3) and catalog.world_unlocked(4),
			"Welt 3 leer: Sie selbst ist zu (nicht gebaut), Welt 4 öffnet nach Welt 2")

	print("== Skins, Themen, Raumwechsel ==")
	var skins: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/skins.json"))["skins"]
	var colours: Array = []
	var styles: Array = []
	for s: Dictionary in skins:
		if s.has("anim_dir"):
			styles.append(int(s["stars"]))
		else:
			colours.append(int(s["stars"]))
	check(colours == [0, 12, 25, 45, 70, 100], "Farb-Skins: 0, 12, 25, 45, 70, 100 Sterne (%s)" % str(colours))
	check(styles == [20, 35, 55, 80, 105, 130, 150], "Stil-Skins: 20, 35, 55, 80, 105, 130, 150 Sterne (%s)" % str(styles))
	check(styles.max() <= 156, "Jeder Skin ist mit 156 Sternen (52 Level) erreichbar")
	for w in range(1, 5):
		var path := "res://themes/world_%d.tres" % w
		var theme := load(path) as WorldTheme if ResourceLoader.exists(path) else null
		check(theme != null, "Welt %d hat ein Thema" % w)
		if theme != null:
			check(theme.scroll_wipe == (w == 2), "Welt %d: Raumwechsel %s" % [w, "Schriftrolle" if w == 2 else "Tintenwisch"])
	check(WorldTheme.for_level("w03_01") == load("res://themes/world_3.tres")
		and WorldTheme.for_level("w04_12") == load("res://themes/world_4.tres"), "Level von Welt 3 und 4 bekommen ihr eigenes Thema")

	print("== Weltkarte ==")
	for state: String in ["leer", "zu", "offen"]:
		# leer: Welt 3 und 4 so, wie sie sind; zu/offen: mit Leveln, vor und nach Welt 2
		set_catalog([] if state == "leer" else [3, 4])
		gs.progress = {}
		gs.map_pos = {}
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
			for w in range(1, 5):
				var pic: Rect2 = wc.get_global_transform_with_canvas() * wc.picture_rect(w)
				var lab: Rect2 = wc.get_global_transform_with_canvas() * wc.label_rect(w)
				ok_pic = (ok_pic and pic.position.x >= 0.0 and pic.end.x <= view.x
					and pic.position.y >= map.head_paper.get_global_rect().end.y - 1.0)
				ok_label = (ok_label and lab.position.x >= 14.0 and lab.end.x <= view.x - 14.0
					and lab.end.y <= map.hint.get_global_rect().position.y + 1.0
					and lab.position.y >= pic.end.y - 2.0)
				for v in range(1, 5):
					if v == w:
						continue
					var other_pic: Rect2 = wc.get_global_transform_with_canvas() * wc.picture_rect(v)
					var other_lab: Rect2 = wc.get_global_transform_with_canvas() * wc.label_rect(v)
					ok_gap = ok_gap and not lab.intersects(other_pic) and not lab.intersects(other_lab)
			check(ok_pic, "%s: alle vier Weltbilder liegen zwischen Kopfzeile und Rand" % what)
			check(ok_label, "%s: jeder Name steht unter seinem Bild, im Schirm und über dem Hinweis" % what)
			check(ok_gap, "%s: kein Name liegt unter einem fremden Bild oder auf einem anderen Namen" % what)
			check(wc._glow != null and wc._glow.at.distance_to(wc.center_of(4)) < 160.0
				and wc._glow.at.y < wc.center_of(4).y, "%s: das Licht liegt über Welt 4" % what)
			for w in [3, 4]:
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
	set_catalog([3, 4])
	gs.progress = {}
	gs.map_pos = {}
	solve_world(1)
	solve_world(2)
	var m2: Node = await open_map(true)
	m2._on_world_tapped(4)
	check(m2.overview and m2.hint.text.contains("Welt 3"), "Tipp auf die gesperrte Welt 4 nennt Welt 3: " + m2.hint.text)
	m2._on_world_tapped(3)
	await wait(2.2)
	check(not m2.overview and m2.world == 3 and m2.canvas != null and m2.canvas.ids.size() == catalog.path_ids(3).size(),
		"Welt 3 lässt sich betreten; ihre Levelkarte zeigt die vorhandenen Level (%d)" % catalog.path_ids(3).size())
	check(m2.current_id == catalog.path_ids(3)[0], "Inky steht auf dem ersten vorhandenen Level von Welt 3")
	check(m2.header.text == "Welt 3 — Origami", "Die Kopfzeile nennt die Welt: " + m2.header.text)
	await snap("levelkarte_welt3")
	solve_world(3)
	gs.map_pos = {"world": 4}
	var m3: Node = await open_map(false)
	check(not m3.overview and m3.world == 4 and m3.header.text == "Welt 4 — Tuschebild",
		"Welt 4 öffnet nach Welt 3: " + m3.header.text)
	await snap("levelkarte_welt4")
	set_catalog([])
	if catalog.ids_for_world(3).is_empty():
		gs.map_pos = {}
		var m4: Node = await open_map(true)
		m4._on_world_tapped(3)
		check(m4.overview and m4.hint.text.contains("noch nicht gebaut"), "Tipp auf eine Welt ohne Level: " + m4.hint.text)

	if shots:
		# Die Levelkarten von Welt 1 und 2 (die von 3 und 4 stehen oben)
		root.size = Vector2i(360, 800)
		gs.progress = {}
		solve_world(1)
		for w in [1, 2]:
			gs.map_pos = {"world": w}
			await open_map(false)
			await snap("levelkarte_welt%d" % w)
		# Ein Raum in jedem Welt-Thema (dieselbe Datei, nur anders eingekleidet)
		var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
		root.size = Vector2i(540, 1200)
		for w in range(1, 5):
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
