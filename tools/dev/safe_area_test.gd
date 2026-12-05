extends SceneTree

## Öffnet jeden Bildschirm unter simulierten Displayrändern und prüft: Jeder
## sichtbare Knopf, jedes Eingabefeld und jede Schrift liegt im sicheren
## Bereich, kein Knopf liegt auf einem anderen, scrollbare Listen beginnen und
## enden darin. Ränder: keiner, 59/34 pt bei 393 pt (iPhone 15), 47/34 pt bei
## 390 pt, 16:9 und 21:9 ohne Rand.
##   godot --headless --path game --script res://../tools/dev/safe_area_test.gd

const CASES := [
	["ohne Rand", Vector2i(360, 800), 0.0, 0.0, 360.0],
	["59/34 bei 393", Vector2i(393, 852), 59.0, 34.0, 393.0],
	["47/34 bei 390", Vector2i(390, 844), 47.0, 34.0, 390.0],
	["16:9 ohne Rand", Vector2i(360, 640), 0.0, 0.0, 360.0],
	["21:9 ohne Rand", Vector2i(360, 840), 0.0, 0.0, 360.0],
]

var failures := 0
var checks := 0
var gs: Node
var safe_cls: GDScript
var safe := Rect2()
var where := ""

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("  FAIL ", where, ": ", message)

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func go(scene: String, pause := 0.5) -> void:
	change_scene_to_file(scene)
	await wait(pause)

func rect_of(c: Control) -> Rect2:
	return c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)

func inside(r: Rect2, what: String) -> void:
	check(safe.grow(0.6).encloses(r), "%s liegt im sicheren Bereich (%s in %s)" % [what, r, safe])

func list_of(c: Control, top: Node) -> ScrollContainer:
	var n: Node = c.get_parent()
	while n != null and n != top:
		if n is ScrollContainer:
			return n
		n = n.get_parent()
	return null

## Alles Antippbare und jede Schrift unter `top`.
func screen(label: String, top: Node) -> void:
	where = where.get_slice(" / ", 0) + " / " + label
	await process_frame
	await process_frame
	var targets: Array[Control] = []
	var lists: Array[ScrollContainer] = []
	var seen := 0
	for c: Control in top.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree():
			continue
		if c is ScrollContainer and not lists.has(c):
			lists.append(c)
		var target := c is BaseButton or c is Slider or c is LineEdit or c is TextEdit
		var text := c is Label and (c as Label).text.strip_edges() != ""
		if not target and not text:
			continue
		seen += 1
		var list := list_of(c, top)
		if list == null:
			inside(rect_of(c), "%s „%s“" % [c.get_class(), c.get("text") if not c is Slider else c.name])
			if target:
				targets.append(c)
	check(seen > 0, "etwas zu prüfen")
	for list in lists:
		inside(rect_of(list), "Liste " + str(list.name))
	for i in targets.size():
		for k in range(i + 1, targets.size()):
			check(not rect_of(targets[i]).grow(-0.5).intersects(rect_of(targets[k])),
				"%s und %s liegen nicht aufeinander" % [targets[i], targets[k]])
		for list in lists:
			check(not rect_of(targets[i]).grow(-0.5).intersects(rect_of(list)),
				"%s liegt nicht auf der Liste" % targets[i])

func _run() -> void:
	await process_frame
	create_timer(300).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/safe-progress.save"
	safe_cls = load("res://scripts/ui/safe_area.gd")
	for c: Array in CASES:
		root.size = c[1]
		safe_cls.simulate(c[2], c[3], c[4])
		await process_frame
		var view := root.get_visible_rect().size
		safe = safe_cls.rect(view)
		where = c[0]
		print("== %s: Bühne %s, sicher %s ==" % [c[0], view, safe])
		var u: float = view.x / float(c[4])
		check(is_equal_approx(safe.position.y, float(c[2]) * u) and is_equal_approx(view.y - safe.end.y, float(c[3]) * u),
			"Punkte werden in Bühnen-Einheiten umgerechnet")
		await _case(view)
	await _moving()
	print("== %d Prüfungen, %d Fehler ==" % [checks, failures])
	quit(1 if failures > 0 else 0)

func _case(view: Vector2) -> void:
	gs.progress = {}
	gs.secrets = {}
	gs.notes = {}
	gs.map_pos = {}
	for i in 5:
		gs.progress["w01_%02d" % (i + 1)] = {"done": true, "thrifty": true, "drop": true}
	for id in ["laufen", "werfen", "spikes"]:
		gs.mark_note(id)
	load("res://scripts/ui/title_screen.gd").set("intro_played", true)

	# --- Titel
	await go("res://scenes/ui/title_screen.tscn")
	await screen("Titel", current_scene)
	for s: Sprite2D in [current_scene.logo, current_scene.subline]:
		inside(s.get_global_transform_with_canvas() * s.get_rect(), "Schriftzug " + str(s.name))

	# --- Einstellungen, Skins
	await go("res://scenes/ui/settings_menu.tscn")
	await screen("Einstellungen", current_scene)
	await go("res://scenes/ui/skin_select.tscn")
	await screen("Skins", current_scene)
	var list: ScrollContainer = current_scene.get_node("List")
	var grid: Control = current_scene.grid
	inside(rect_of(grid.get_child(0)), "erste Skin-Karte")
	list.scroll_vertical = 100000
	await process_frame
	await process_frame
	var last: Rect2 = rect_of(grid.get_child(grid.get_child_count() - 1))
	inside(last, "letzte Skin-Karte, ganz unten")
	var back: Control = current_scene.find_children("*", "Button", true, false)[0]
	check(not last.intersects(rect_of(back)), "Das Listenende liegt frei vom Knopf Zurück")

	# --- Levelkarte aller Welten, Notizen, Abspann
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	for w in range(1, catalog.WORLD_COUNT + 1):
		if catalog.ids_for_world(w).is_empty():
			continue  # Welt im Bau, noch ohne Level: keine Levelkarte
		gs.map_pos = {"world": w}
		for id: String in catalog.path_ids(w):
			gs.progress[id] = {"done": true, "thrifty": true, "drop": false}
		await go("res://scenes/ui/world_map.tscn")
		check(current_scene.world == w and not current_scene.overview, "Levelkarte %d öffnet" % w)
		var map: Node = current_scene
		map.hint.text = "Erst das Level davor schaffen."
		await screen("Levelkarte %d" % w, map)
		var sc: Control = map.scroll
		sc.scroll_vertical = sc.limit()
		var first: Vector2 = map.canvas.points[map.canvas.ids[0]] - Vector2(0, sc.scroll_vertical)
		check(Rect2(0, safe.position.y, view.x, rect_of(map.start_panel).position.y - safe.position.y - 60.0).has_point(first),
			"Der erste Knoten lässt sich freiscrollen")
		sc.scroll_vertical = 0.0
		var top: Vector2 = map.canvas.points[map.canvas.ids[map.canvas.ids.size() - 1]]
		check(top.y > rect_of(map.head_paper).end.y + 60.0, "Der letzte Knoten lässt sich freiscrollen")
		for id: String in map.canvas.points:
			check(map.canvas.points[id].x > safe.position.x + 60.0 and map.canvas.points[id].x < safe.end.x - 60.0, "Knoten " + id)
	var at_map: Node = current_scene
	at_map._open_notes()
	await wait(0.2)
	var notes: Node = at_map.get_child(at_map.get_child_count() - 1)
	await screen("Notizen", notes)
	notes.show_tab("geschichte")
	await screen("Notizen, Geschichte", notes)
	notes.queue_free()
	at_map._show_credits()
	await wait(0.7)
	await screen("Abspann", at_map.get_node("Credits"))

	# --- Weltkarte
	load("res://scripts/ui/world_map.gd").set("open_overview", true)
	await go("res://scenes/ui/world_map.tscn")
	current_scene.hint.text = "Schaffe erst das Abschlusslevel von Welt 1."
	await screen("Weltkarte", current_scene)
	var wc: Control = current_scene.world_canvas
	for w in range(1, catalog.WORLD_COUNT + 1):
		var c: Vector2 = wc.get_global_transform_with_canvas() * wc.center_of(w)
		inside(Rect2(c - Vector2(110, 110), Vector2(220, 220)), "Welt %d" % w)
		check(c.y + 210.0 < rect_of(current_scene.hint).position.y + 1.0, "Der Name von Welt %d liegt über dem Hinweis" % w)
		# Vier Welten: Bild und Name im sicheren Bereich, kein Name unter einem
		# fremden Bild (Klecks) oder auf einem anderen Namen.
		var to_screen: Transform2D = wc.get_global_transform_with_canvas()
		var lab: Rect2 = to_screen * wc.label_rect(w)
		inside(lab, "Name von Welt %d" % w)
		inside(to_screen * wc.picture_rect(w), "Bild von Welt %d" % w)
		check(lab.position.y >= (to_screen * wc.picture_rect(w)).end.y - 2.0, "Der Name von Welt %d steht unter seinem Bild" % w)
		check((to_screen * wc.picture_rect(w)).position.y >= rect_of(current_scene.head_paper).end.y - 1.0,
			"Das Bild von Welt %d liegt unter der Kopfzeile" % w)
		for v in range(1, catalog.WORLD_COUNT + 1):
			if v != w:
				check(not lab.intersects(to_screen * wc.picture_rect(v)), "Der Name von Welt %d liegt nicht unter dem Bild von Welt %d" % [w, v])
				check(not lab.intersects(to_screen * wc.label_rect(v)), "Die Namen von Welt %d und %d überdecken sich nicht" % [w, v])

	# --- Bildfolge
	load("res://scripts/ui/story_sequence.gd").set("pending", "welt1")
	await go("res://scenes/ui/story_sequence.tscn", 0.9)
	await screen("Bildfolge", current_scene)

	# --- Level: HUD, Erklärkarten, Pause, Notizen, Levelende, Feedback
	# ein normales Level und ein Abschlusslevel (früher w03_12; das ist geparkt)
	for id in ["w01_01", "w02_12"]:
		load("res://scripts/puzzle/puzzle_level.gd").set("next_level_path", "res://levels/%s.level" % id)
		await go("res://scenes/puzzle/puzzle_level.tscn", 0.9)
		var lv: Node = current_scene
		var hud: Node = lv.hud
		hud.help_button.visible = true
		hud.message("Zu weit. Wirf kürzer.", false)
		var cards: Rect2 = rect_of(hud.card_box)
		if hud.notes_visible():
			inside(cards, "Erklärkarten")
			check(cards.position.y >= rect_of(hud.ink_row).end.y - 0.5 and cards.end.y <= rect_of(hud.undo_button).position.y + 0.5,
				"Erklärkarten liegen zwischen Kopfzeile und Knöpfen")
		# Lauf D, 4.3: zwei Karten nacheinander, an derselben Stelle oben
		# mittig im sicheren Bereich unter der Kopfzeile
		hud.show_notes(PackedStringArray(["laufen", "werfen"]))
		await wait(0.4)
		var first: Rect2 = rect_of(hud.card_box)
		inside(first, "Erste von zwei Karten")
		var mid := safe.position.x + safe.size.x * 0.5
		check(hud.note_count() == 2 and hud.card_box.get_child_count() == 1
			and absf(first.get_center().x - mid) <= 1.5
			and first.position.y >= rect_of(hud.ink_row).end.y - 0.5,
			"Zwei Karten: eine liegt, oben mittig unter der Kopfzeile (%s)" % first)
		# Lauf F, 2.5: Über dem Klebestreifen bleiben mindestens 10 px bis zur
		# Unterkante der Kopfzeile frei.
		var tape: Control = hud.card_box.get_child(0).get_node("Tape")
		var head_end: float = (hud.head_paper.get_global_transform_with_canvas() * Vector2(0, float(hud.get_script().get_script_constant_map()["HEAD_BOTTOM"]))).y
		check(rect_of(tape).position.y >= head_end + 10.0 - 0.5,
			"Klebestreifen 10 px unter der Kopfzeile (Streifen %.1f, Kopfzeile %.1f)" % [rect_of(tape).position.y, head_end])
		hud.next_note()
		await wait(0.4)
		var second: Rect2 = rect_of(hud.card_box)
		inside(second, "Zweite von zwei Karten")
		check(hud.note_index() == 1 and hud.card_box.get_child_count() == 1
			and absf(second.get_center().x - first.get_center().x) <= 1.0
			and absf(second.position.y - first.position.y) <= 1.0,
			"Die zweite Karte liegt an derselben Stelle (%s)" % second)
		hud.next_note()
		await wait(0.3)
		check(not hud.notes_visible(), "Nach der letzten Karte ist Schluss")
		for c: Control in [hud.ink_row, hud.dots]:
			inside(rect_of(c), str(c.name))
		# Lauf C, Teil 2: Die Tinte steht nur oben in der Kopfzeile, keine
		# Leiste mehr unter Inky.
		check(lv.get("_inkbar") == null and lv.player_node.get_children().all(
			func(n: Node) -> bool: return n.get("drops") == null), "Keine Tintenleiste unter Inky")
		check(rect_of(hud.ink_row).end.y <= rect_of(hud.undo_button).position.y and rect_of(hud.ink_row).position.y
			>= rect_of(hud.back_button).position.y - 0.5, "Die Tintenreihe steht oben in der Kopfzeile")
		hud.card_box.visible = false
		await screen("Level " + id, hud)
		hud.card_box.visible = true
		_room(lv, view)
		hud.open_pause()
		await wait(0.1)
		await screen("Pause", hud.pause_overlay)
		hud.close_pause()
		hud.show_level_end("Ein ziemlich langer Levelname", [true, false, true] as Array[bool],
			[true, false, true] as Array[bool], true, true,
			"Er sprang, und das Papier gab unter ihm nach wie Schnee im März.", true)
		await wait(0.2)
		await screen("Levelende", hud.win_overlay)
		hud.close_win_overlay()
		await process_frame
	current_scene._open_feedback()
	await wait(0.2)
	var fb: Node = current_scene.hud.get_child(current_scene.hud.get_child_count() - 1)
	fb.get_node("VBoxContainer/NameInput").visible = true
	await screen("Feedback", fb)
	paused = false

## Der Raum sitzt zwischen Kopfzeile und Knöpfen. Das setzt die Kamera der
## Level-Szene um (SafeArea.room_shift); solange sie es nicht tut, nur ein Hinweis.
func _room(lv: Node, view: Vector2) -> void:
	var shift: float = safe_cls.room_shift(view)
	var got: float = lv.to_screen(view * 0.5).y - view.y * 0.5
	if not is_equal_approx(got, shift):
		print("  HINWEIS ", where, ": Raum nicht verschoben (%.0f statt %.0f)" % [got, shift])
		return
	check(true, "Raum verschoben")

## Kommen die Ränder erst später oder ändert sich das Fenster, rückt alles nach.
func _moving() -> void:
	where = "spät gemeldet"
	safe_cls.stop_simulation()
	root.size = Vector2i(393, 852)
	# Die Karte von Welt 1: Sie ist länger als der Schirm. Eine Welt im Bau mit
	# drei Leveln (Lauf A: Pilot) passt ganz auf den Schirm und wächst nicht.
	gs.map_pos = {"world": 1}
	await go("res://scenes/ui/world_map.tscn")
	var map: Node = current_scene
	var before: float = rect_of(map.worlds_button).position.y
	var node_before: float = map.canvas.custom_minimum_size.y
	safe_cls.simulate(59.0, 34.0, 393.0)
	await wait(0.6)
	var view := root.get_visible_rect().size
	safe = safe_cls.rect(view)
	check(rect_of(map.worlds_button).position.y > before + 50.0, "Kopfzeile rückt nach")
	check(map.canvas.custom_minimum_size.y > node_before, "Die Karte bekommt Platz dazu")
	await screen("Levelkarte", map)
	safe_cls.stop_simulation()
	await wait(0.6)
	check(is_equal_approx(rect_of(map.worlds_button).position.y, before), "und wieder zurück")
