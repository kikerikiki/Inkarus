extends SceneTree

## Der Weg durchs Spiel über echte Touch-Ereignisse, bei 16:9, 20:9 und 21:9:
## Titel (Animation läuft durch, wird übersprungen, zweiter Besuch) -> Weltkarte -> Levelkarte -> Inky läuft zum Level -> Erklärkarte
## erscheint, verschwindet, lässt sich wieder aufrufen -> Level-Ende ->
## Rückkehr zur Karte mit Sternen -> Farbe wechseln -> Notizen -> Einstellungen.
## Dazu: Buttons halten Abstand zu den Displayrändern, Neustart bricht
## laufende Aktionen ab.
##   godot --headless --path game --script res://../tools/dev/flow_test.gd
## Mit Fenster entstehen die Screenshots unter build/shots/.

const SHOTS := "res://../build/shots/%s.png"

var failures := 0
var gs: Node
var shots := false

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	if ok:
		print("  OK   ", message)
	else:
		failures += 1
		print("  FAIL ", message)

func is_scene(script_file: String) -> bool:
	if current_scene == null:
		return false
	var s: Script = current_scene.get_script()
	return s != null and s.resource_path.ends_with(script_file)

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.index = 0
	Input.parse_input_event(e)
	await process_frame

func tap_at(at: Vector2) -> void:
	await touch(at, true)
	await touch(at, false)

## Tippt auf ein Control und prüft dabei, dass es die Randzonen frei lässt.
func press(control: Control, label: String) -> void:
	if control == null:
		check(false, label + ": Control fehlt")
		return
	await process_frame
	await process_frame
	var rect := control.get_global_rect()
	var view := root.get_visible_rect().size
	check(rect.position.y >= 48.0 and rect.end.y <= view.y - 48.0,
		"%s hält Abstand zu den Displayrändern (%s in %s)" % [label, rect, view])
	await tap_at(control.get_global_transform_with_canvas() * (control.size * 0.5))

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout
	# Lauf T7, B5: Die Tinten-Blende des Szenenwechsels frisst Eingaben, bis sie fertig ist.
	var fade := root.get_node_or_null("SceneFade")
	for i in 300:
		if fade == null or not fade.is_busy():
			break
		await process_frame

func button(text: String) -> Button:
	for b: Button in current_scene.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree():
			return b
	return null

func snap(label: String) -> void:
	if not shots:
		return
	await wait(0.3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(SHOTS % label)

## Tippt auf einen Level-Knoten der Karte (Kartenkoordinaten -> Bildschirm).
func tap_node(id: String) -> void:
	var map: Node = current_scene
	map._center_on(id, false)
	await process_frame
	await tap_at(map.canvas.get_global_transform_with_canvas() * map.canvas.points[id])

func drag_to(from: Vector2, to: Vector2, steps: int, seconds: float) -> void:
	var last := from
	for i in range(1, steps + 1):
		if seconds > 0.0:
			await wait(seconds / float(steps))
		var at := from.lerp(to, float(i) / float(steps))
		var e := InputEventScreenDrag.new()
		e.position = root.get_final_transform() * at
		e.relative = root.get_final_transform().basis_xform(at - last)
		e.index = 0
		Input.parse_input_event(e)
		last = at
		await process_frame

## Wartet, bis die Karte ruht.
func map_rest(map: Node) -> void:
	for i in 2000:
		if not map.scroll.is_moving():
			return
		await process_frame
	check(false, "Die Karte kommt zur Ruhe")

## Freies Scrollen der Levelkarte (Korrektur C3): Ziehen wählt nichts, Nachlauf,
## weicher Anschlag an beiden Enden, der Finger unterbricht die Fahrt.
func _map_scrolling(map: Node) -> void:
	var sc: Control = map.scroll
	var view := root.get_visible_rect().size
	await map_rest(map)
	var limit: float = sc.limit()
	var node_y: float = map.canvas.points[map.current_id].y - sc.scroll_vertical
	check(limit > 200.0 and node_y > 150.0 and node_y < view.y - 300.0,
		"Die Karte öffnet beim aktuellen Level (y %.0f von %.0f)" % [node_y, view.y])
	# Ziehen auf einem Knoten: folgt dem Finger, wählt nichts
	var start: float = sc.scroll_vertical
	var at: Vector2 = map.canvas.get_global_transform_with_canvas() * map.canvas.points["w01_01"]
	var was: String = map.current_id
	await touch(at, true)
	await drag_to(at, at + Vector2(0, 240), 12, 0.2)
	check(absf(sc.scroll_vertical - (start - 220.0)) < 22.0, "Die Karte folgt dem Finger (%.0f -> %.0f)" % [start, sc.scroll_vertical])
	await wait(0.2)                # der Finger hält still: kein Nachlauf
	await touch(at + Vector2(0, 240), false)
	var held: float = sc.scroll_vertical
	await wait(0.2)
	check(absf(sc.scroll_vertical - held) < 2.0, "Nach stillem Halten gibt es keinen Nachlauf")
	check(map.current_id == was and not map.is_walking() and is_scene("world_map.gd"), "Ziehen wählt kein Level")
	# Schwung: läuft nach und wird langsamer
	sc.scroll_vertical = limit * 0.8
	var p := Vector2(view.x * 0.5, view.y * 0.3)
	await touch(p, true)
	await drag_to(p, p + Vector2(0, 160), 8, 0.06)
	await touch(p + Vector2(0, 160), false)
	var let_go: float = sc.scroll_vertical
	check(sc.is_moving() and sc.velocity < 0.0, "Nach dem Loslassen läuft die Karte nach (%.0f/s)" % sc.velocity)
	await map_rest(map)
	check(sc.scroll_vertical < let_go - 30.0 and sc.scroll_vertical >= 0.0,
		"Der Nachlauf trägt weiter und endet im Bereich (%.0f -> %.0f)" % [let_go, sc.scroll_vertical])
	check(map.current_id == was, "Schwung wählt kein Level")
	# Weicher Anschlag, oben und unten
	for end: float in [0.0, limit]:
		sc.scroll_vertical = end
		var dir := 1.0 if end == 0.0 else -1.0
		var q := Vector2(view.x * 0.5, view.y * 0.5)
		await touch(q, true)
		await drag_to(q, q + Vector2(0, 400.0 * dir), 10, 0.1)
		var over: float = absf(sc.scroll_vertical - end)
		check(over > 40.0 and over < 200.0 and signf(end - sc.scroll_vertical) == dir,
			"Am Ende %.0f gibt die Karte weich nach (%.0f von 400)" % [end, over])
		await touch(q + Vector2(0, 400.0 * dir), false)
		await map_rest(map)
		check(absf(sc.scroll_vertical - end) < 0.5, "und federt genau zurück")
	# Anfang und Ende des Pfads liegen frei zwischen Kopf und Startfeld
	var top_id: String = map.canvas.ids[map.canvas.ids.size() - 1]
	sc.scroll_vertical = 0.0
	check(map.canvas.points[top_id].y > map.head_paper.get_global_rect().end.y + 60.0, "Oben lässt sich der letzte Knoten freiscrollen")
	sc.scroll_vertical = limit
	check(map.canvas.points["w01_01"].y - limit < map.start_panel.get_global_rect().position.y - 60.0,
		"Unten lässt sich der erste Knoten freiscrollen")
	# Das Weltbild liegt im Inhalt und deckt auch den Überhang
	check(map.canvas.ground.get_parent() == map.canvas and map.canvas.ground.extent == map.canvas.custom_minimum_size,
		"Der Hintergrund scrollt mit den Knoten")
	# Der Finger unterbricht eine Fahrt
	map._center_on(top_id, true)
	await wait(0.08)
	await touch(p, true)
	var caught: float = sc.scroll_vertical
	await wait(0.5)
	check(absf(sc.scroll_vertical - caught) < 1.0 and caught > 1.0, "Der Finger hält die Fahrt der Karte an (%.0f)" % caught)
	await touch(p, false)
	await map_rest(map)
	map._center_on(map.current_id, false)

func level_idle(scene: Node) -> void:
	for i in 900:
		await process_frame
		if not scene._busy and not scene._transitioning:
			return
	check(false, "Level kommt zur Ruhe")

func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/shots"))
	create_timer(420).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/flow-progress.save"
	root.size = Vector2i(360, 800)
	print("== Titel: Animation ==")
	await _title_animation()
	for height in [640, 800, 840]:
		root.size = Vector2i(360, height)
		shots = height == 800 and DisplayServer.get_name() != "headless"
		print("== Höhe %d ==" % height)
		await _pass()
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

const TITLE := "res://scenes/ui/title_screen.tscn"

func open_title(fresh: bool) -> Node:
	var cls: GDScript = load("res://scripts/ui/title_screen.gd")
	cls.set("intro_played", not fresh)
	change_scene_to_file(TITLE)
	await process_frame
	await process_frame
	return current_scene

func param(mat: ShaderMaterial, key: String) -> float:
	return float(mat.get_shader_parameter(key))

## Der animierte Titel: läuft durch, lässt sich überspringen, zeigt beim
## zweiten Besuch sofort den Endzustand, und die Knöpfe gehen in jedem Fall.
func _title_animation() -> void:
	gs.progress = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = false

	# --- 1. Die Animation läuft von selbst durch
	var title: Node = await open_title(true)
	check(is_scene("title_screen.gd") and not title.finished and title.t < 1.0,
		"Erster Besuch: die Animation beginnt bei null")
	check(button("Spielen") != null and button("Einstellungen") != null, "Beide Knöpfe sind im Baum")
	check(not title.tappable(title.play_btn) and not title.tappable(title.settings_btn),
		"Vor ihrer Schrift nehmen die Knöpfe keine Taps an")
	check(not title.inky.visible and not title.logo.visible and not title.puddle.visible,
		"Am Anfang nur Papier: kein Inky, kein Schriftzug, keine Lache")
	check(param(title.sheet_mat, "burst") == 0.0 and param(title.sheet_mat, "flow_r") == 0.0,
		"Am Anfang steht keine Tinte")
	while title.t < 1.5:
		await process_frame
	check(param(title.sheet_mat, "burst") > 1.06, "Nach 1,5 s ist der Klecks aufgeplatzt")
	check(not title.inky.visible, "Inky ist vor seinem Sprung nicht zu sehen")
	while title.t < 2.55:
		await process_frame
	var head: float = title.inky.position.y - 820.0 * absf(title.inky.scale.y) / title._inky_base
	check(title.inky.visible and head > 600.0,
		"Im Sprung bleibt Inkys Kopf unter der Unterzeile (Kopf bei y %.0f)" % head)
	check(title.logo.visible and is_equal_approx(title.logo.scale.x, 1.0), "Der Schriftzug steht")
	while title.t < 3.9:
		await process_frame
	check(not title.finished and title.tappable(title.play_btn) == (title.t >= 3.95),
		"Spielen wird erst mit seiner Schrift antippbar")
	check(not title.tappable(title.settings_btn), "Einstellungen ist bei 3,9 s noch nicht antippbar")
	for i in 600:
		if title.finished:
			break
		await process_frame
	check(title.finished and not title.skipped, "Die Animation läuft durch (t = %.2f s)" % title.t)
	await process_frame
	check(title.tappable(title.play_btn) and title.tappable(title.settings_btn),
		"Am Ende sind beide Knöpfe antippbar")
	check(title.inky.animation == &"idle" and title.inky.is_playing(), "Inky steht in seiner Idle-Animation")
	check(title.inky.position.is_equal_approx(title._feet) and load("res://scripts/ui/inky_sprite.gd").facing_of(title.inky) == 1,
		"Inky steht auf seinem Platz und schaut nach rechts")
	check(absf(title.play_btn.scale.x - 1.0) < 0.02 and absf(title.settings_btn.scale.x - 1.0) < 0.02,
		"Die Knöpfe haben ihre volle Größe")
	var flow_end := param(title.sheet_mat, "flow_r")
	await wait(1.5)
	check(param(title.sheet_mat, "flow_r") > flow_end + 3.0,
		"Die Tinte fließt nach dem Ende weiter (%.1f -> %.1f)" % [flow_end, param(title.sheet_mat, "flow_r")])
	check(is_scene("title_screen.gd"), "Der Titel bleibt stehen, bis jemand tippt")
	await press(button("Spielen"), "Spielen (nach durchgelaufener Animation)")
	await wait(0.6)
	check(is_scene("story_sequence.gd"), "Spielen geht nach der durchgelaufenen Animation")

	# --- 2. Zweiter Besuch: sofort der Endzustand
	change_scene_to_file(TITLE)
	await process_frame
	await process_frame
	title = current_scene
	check(title.finished and title.inky.visible and title.logo.visible and title.puddle.visible,
		"Zweiter Besuch: sofort der Endzustand")
	check(title.tappable(title.play_btn) and title.tappable(title.settings_btn),
		"Zweiter Besuch: die Knöpfe gehen sofort")
	check(param(title.sheet_mat, "flow_r") > 119.0, "Zweiter Besuch: die Tinte ist ausgeflossen")
	await press(button("Einstellungen"), "Einstellungen (zweiter Besuch)")
	await wait(0.6)
	check(is_scene("settings_menu.gd"), "Einstellungen gehen beim zweiten Besuch")
	await press(button("Bewegung reduzieren: aus"), "Bewegung reduzieren")
	check(gs.setting("reduce_motion") == true and button("Bewegung reduzieren: an") != null,
		"Die Einstellung Bewegung reduzieren lässt sich einschalten")
	await press(button("Zurück"), "Einstellungen zurück")
	await wait(0.6)
	title = current_scene
	check(is_scene("title_screen.gd") and title.finished, "Zurück vom Menü: wieder der Endzustand")
	check(title.reduce_motion and is_equal_approx(param(title.glow_mat, "breath"), 0.5)
		and title.sheet_mat.get_shader_parameter("world_shift") == Vector2.ZERO,
		"Bewegung reduzieren: das Leuchten steht auf mittlerer Stärke, keine Parallaxe")
	gs.set_setting("reduce_motion", false)

	# --- 3. Ein Tap überspringt die Animation
	title = await open_title(true)
	await wait(0.5)
	check(not title.finished, "Neuer Start: die Animation läuft wieder")
	var b := button("Spielen")
	await tap_at(b.get_global_transform_with_canvas() * (b.size * 0.5))
	check(title.finished and title.skipped, "Ein Tap überspringt die Animation")
	check(is_scene("title_screen.gd"), "Der überspringende Tap drückt keinen Knopf")
	check(title.inky.visible and title.logo.visible and param(title.sheet_mat, "burst") > 1.06
		and absf(title.play_btn.scale.x - 1.0) < 0.02,
		"Nach dem Überspringen steht der Endzustand")
	await wait(0.4)
	check(is_scene("title_screen.gd") and title.tappable(title.play_btn), "Danach ist Spielen antippbar")
	await press(button("Einstellungen"), "Einstellungen (nach dem Überspringen)")
	await wait(0.6)
	check(is_scene("settings_menu.gd"), "Einstellungen gehen nach dem Überspringen")
	await press(button("Zurück"), "Einstellungen zurück")
	await wait(0.6)
	await press(button("Spielen"), "Spielen (nach dem Überspringen)")
	await wait(0.6)
	check(is_scene("story_sequence.gd"), "Spielen geht nach dem Überspringen")

## Schriftzug und Knöpfe liegen im Bild und sind frei von Tinte: geprüft an
## den Karten, aus denen der Shader die Tinte zeichnet.
func _title_layout_checks(title: Node) -> void:
	var view := root.get_visible_rect().size
	var s: float = title.stage.scale.x
	var top: float = title.stage.position.y
	var logo_top := top + 230.0 * s
	var sub_bottom := top + 580.0 * s
	check(logo_top >= 24.0 and sub_bottom < view.y * 0.5,
		"Der Schriftzug liegt im Bild (oben %.0f, unten %.0f von %.0f)" % [logo_top, sub_bottom, view.y])
	var masks: Image = (load("res://textures/title/titel_masken.png") as Texture2D).get_image()
	var flow: Image = (load("res://textures/title/titel_fluss.png") as Texture2D).get_image()
	var ink_floor := param(title.sheet_mat, "ink_floor")
	var flow_floor := param(title.sheet_mat, "flow_floor")
	var zones := {"Schriftzug": Rect2(85, 230, 1120, 261), "Unterzeile": Rect2(345, 497, 600, 83)}
	for b: Button in [title.play_btn, title.settings_btn]:
		var k: float = title.lower.scale.x
		zones[b.text] = Rect2(title.lower.position + b.position * k, b.size * k)
	for zone: String in zones:
		var r: Rect2 = zones[zone]
		var inked := 0
		for y in range(int(r.position.y), int(r.end.y), 5):
			for x in range(int(r.position.x), int(r.end.x), 5):
				if y >= 2796:
					continue
				var based := masks.get_pixel(x, y).r > 0.5 and float(y) < ink_floor - 80.0
				var f := flow.get_pixel(x / 2, y / 2)
				var flows := f.b > 0.004 and f.r * 255.0 < 180.0 and float(y) < flow_floor - 140.0
				if based or flows:
					inked += 1
		check(inked == 0, "%s ist frei von Tinte (%d Messpunkte mit Tinte)" % [zone, inked])

func _pass() -> void:
	gs.progress = {}
	gs.secrets = {}
	gs.notes = {}
	gs.map_pos = {}
	gs.settings["skin"] = "schwarz"
	await process_frame

	# --- Titel
	change_scene_to_file("res://scenes/ui/title_screen.tscn")
	await wait(0.2)
	check(is_scene("title_screen.gd"), "Titel lädt")
	check(current_scene.finished, "Der Titel zeigt den Endzustand (die Animation lief schon)")
	await _title_layout_checks(current_scene)
	await snap("title")
	await press(button("Spielen"), "Spielen")
	await wait(0.6)
	check(is_scene("story_sequence.gd") and current_scene.sequence == "intro",
		"Beim ersten Start kommt die Bildfolge intro")
	# Vier Bilder: Tipps zählen erst nach einer Sekunde, in Einmal-Videos springt der
	# erste Tipp ans Ende. Darum tippen, bis die Folge vorbei ist (höchstens 16 Mal).
	var taps := 0
	while is_scene("story_sequence.gd") and taps < 16:
		await wait(1.1)
		await tap_at(Vector2(360, 400))
		taps += 1
	await wait(1.2)
	check(is_scene("world_map.gd"), "Spielen öffnet die Karte (nach %d Tipps)" % taps)

	# --- Levelkarte
	var map: Node = current_scene
	check(not map.overview and map.canvas != null, "Die Karte zeigt die Levelkarte von Welt 1")
	check(map.canvas.ids.size() == 12, "12 Knoten auf dem Hauptpfad (ist %d)" % map.canvas.ids.size())
	check(not map.canvas.bonus_visible(), "Bonus-Abzweig ist ohne geheimen Ausgang nicht da")
	check(map.current_id == "w01_01" and map.start_panel.visible, "Inky steht auf Level 1, Start ist sichtbar")
	check(map.canvas.custom_minimum_size.y > root.get_visible_rect().size.y, "Die Karte ist höher als der Bildschirm und scrollt")
	await snap("map_level")
	await _map_scrolling(map)
	check(map.current_id == "w01_01" and is_scene("world_map.gd"), "Nach allem Scrollen steht Inky noch auf Level 1")

	# --- Weltkarte
	await press(map.worlds_button, "Welten")
	await wait(0.2)
	check(map.overview and map.world_canvas != null, "Welten öffnet die Weltkarte")
	await snap("map_worlds")
	var wc: Control = map.world_canvas
	await tap_at(wc.get_global_transform_with_canvas() * wc.center_of(2))
	check(map.overview and map.hint.text != "", "Gesperrte Welt nennt ihre Bedingung: " + map.hint.text)
	await tap_at(wc.get_global_transform_with_canvas() * wc.center_of(1))
	await wait(0.5)
	check(not map.overview and map.canvas != null, "Tipp auf Welt 1 fährt in ihre Levelkarte")

	# --- gesperrtes Level
	await tap_node("w01_03")
	check(map.current_id == "w01_01" and map.hint.text != "", "Gesperrtes Level bleibt zu und sagt warum")

	# --- Level 1 starten: zweiter Tap auf denselben Knoten
	await tap_node("w01_01")
	await wait(0.6)
	check(is_scene("puzzle_level.gd"), "Zweiter Tap auf den Knoten startet das Level")
	var level: Node = current_scene
	check(level.manifest.id == "w01_01" and level.rooms.size() == 3, "Level 1 mit 3 Räumen geladen")

	# --- Erklärkarte
	await wait(0.4)
	check(level.hud.notes_visible(), "Erklärkarte erscheint beim ersten Betreten")
	check(gs.note_seen("laufen"), "Gesehene Karte ist gemerkt")
	check(level.hud.help_button.visible, "Fragezeichen-Knopf ist da")
	# Lauf D, 4.3: oben mittig unter der Kopfzeile, eine Karte zur Zeit
	var vw: Vector2 = level.get_viewport_rect().size
	var cb: Control = level.hud.card_box
	check(absf(cb.position.x + cb.size.x * 0.5 - vw.x * 0.5) <= 1.0
		and absf(cb.position.y - level.hud.card_top(vw)) <= 1.0 and cb.get_child_count() == 1,
		"Erklärkarte liegt oben mittig unter der Kopfzeile (%s)" % cb.position)
	await snap("note_card")
	await tap_at(level.cell_screen(level.data.exit_cell))
	await wait(0.4)
	check(not level.hud.notes_visible(), "Karte verschwindet mit der ersten Aktion")
	await level_idle(level)
	check(level.room_index == 1, "Raum 1 geschafft")
	check(level.hud.notes_visible(), "Raum 2 zeigt seine eigene Karte")
	# Lauf R1, A2: Die Stufe ist zu hoch, erst ein Echo macht sie steigbar.
	level.act_throw(Vector2i(3, 2))
	await level_idle(level)
	await tap_at(level.cell_screen(level.data.exit_cell))
	await level_idle(level)
	check(level.room_index == 2, "Raum 2 geschafft")
	# Karte wegtippen und über das Fragezeichen zurückholen, ohne Spielzug
	await press(level.hud.help_button, "Fragezeichen")
	await wait(0.3)
	check(not level.hud.notes_visible(), "Fragezeichen blendet die Karte aus")
	await press(level.hud.help_button, "Fragezeichen")
	await wait(0.3)
	check(level.hud.notes_visible() and level.state.player == level.data.spawn,
		"Fragezeichen holt die Karte zurück, ohne zu spielen")

	# --- Pausemenü und Notizen
	var menu: Button = null
	for b: Button in level.find_children("*", "Button", true, false):
		if b.get("glyph") == "menu":
			menu = b
	await press(menu, "Menü")
	check(level.hud.pause_open(), "Menü öffnet die Pause")
	await press(button("Notizen"), "Notizen (Pause)")
	await wait(0.2)
	var panel: Control = null
	for n in level.hud.get_children():
		var ns: Script = n.get_script()
		if ns != null and ns.resource_path.ends_with("notes_panel.gd"):
			panel = n
	check(panel != null and panel.get_node("Scroll/Cards").get_child_count() >= 3,
		"Notizen sammeln die gesehenen Karten")
	await snap("notes")
	if panel != null:
		await press(button("Zurück"), "Notizen zurück")
		await wait(0.2)
	await press(button("Weiter"), "Pause weiter")
	check(not level.hud.pause_open() and level.room_index == 2, "Weiter schließt die Pause, der Raum steht noch")

	# --- Neustart bricht einen laufenden Laufweg ab
	await tap_at(level.cell_screen(level.data.exit_cell))
	await wait(0.04)
	level.restart_level()
	await wait(0.6)
	check(level.state.player == level.data.spawn and not level._busy and not level.level_done,
		"Neustart bricht den Laufweg ab")

	# --- Level-Ende und Rückkehr zur Karte
	await tap_at(level.cell_screen(level.data.exit_cell))
	await level_idle(level)
	await wait(0.8)
	check(level.level_done and level.win_overlay != null, "Level geschafft: Level-Ende sichtbar")
	check(gs.star_flags("w01_01") == [true, true, false], "Sterne gespeichert: geschafft und sparsam")
	await snap("level_end")
	await press(button("Weiter"), "Level-Ende weiter")
	await wait(0.5)
	check(is_scene("world_map.gd"), "Weiter führt zurück auf die Karte")
	map = current_scene
	await wait(2.4)
	check(map.current_id == "w01_02", "Inky geht von selbst zum nächsten Level")
	check(map.canvas.star_override.is_empty() and map.star_label.text.begins_with("2 "),
		"Die neuen Sterne sind angekommen: " + map.star_label.text)
	await snap("map_after_level")

	# --- Inky läuft wirklich, ein zweiter Tap überspringt
	await tap_node("w01_01")
	await process_frame
	check(map.is_walking(), "Tipp auf ein anderes Level: Inky läuft")
	var mid: Vector2 = map.inky.position
	# Auf der Karte schaut Inky, wohin er läuft (Runde 6, Phase 5a).
	await process_frame
	await process_frame
	var walk_dx: float = map.canvas.stand_point("w01_01").x - mid.x
	if absf(walk_dx) > 1.0:
		var inky_cls: GDScript = load("res://scripts/ui/inky_sprite.gd")
		check(inky_cls.facing_of(map.inky) == signi(int(walk_dx)),
			"Auf der Karte schaut Inky in Laufrichtung (dx %.0f)" % walk_dx)
	await wait(0.6)
	check(map.current_id == "w01_01" and not map.is_walking() and map.inky.position != mid,
		"Inky ist angekommen")
	await tap_node("w01_02")
	await process_frame
	await tap_at(map.canvas.get_global_transform_with_canvas() * map.canvas.points["w01_02"])
	check(map.current_id == "w01_02" and not map.is_walking(), "Ein zweiter Tap überspringt die Bewegung")
	check(is_scene("world_map.gd"), "Überspringen startet das Level nicht")

	# --- Farben
	await press(button("Skins"), "Skins")
	await wait(0.5)
	check(is_scene("skin_select.gd"), "Skins öffnet die Auswahl")
	var grid: Control = current_scene.grid
	check(grid.get_child_count() == 11, "Elf Skins in der Auswahl")
	await tap_at(grid.get_child(1).get_global_transform_with_canvas() * (grid.get_child(1).size * 0.5))
	check(gs.setting("skin") == "schwarz" and current_scene.info.text.contains("Noch"),
		"Gesperrte Farbe nennt die Schwelle: " + current_scene.info.text)
	# genug Sterne für den zweiten Skin (Bleistift, Schwelle 15)
	for i in 8:
		gs.progress["x%d" % i] = {"done": true, "thrifty": true, "drop": false}
	change_scene_to_file("res://scenes/ui/skin_select.tscn")
	await wait(0.2)
	grid = current_scene.grid
	await tap_at(grid.get_child(1).get_global_transform_with_canvas() * (grid.get_child(1).size * 0.5))
	check(gs.setting("skin") == "bleistift", "Freigeschalteter Skin lässt sich wählen")
	await snap("skins")
	await press(button("Zurück"), "Skins zurück")
	await wait(0.5)
	check(is_scene("world_map.gd"), "Zurück führt auf die Karte")
	map = current_scene
	var skins: GDScript = load("res://scripts/universally/skins.gd")
	# Bleistift hat je Figur ein eigenes Material (Augenlage): verglichen wird der Shader.
	check(map.inky.material is ShaderMaterial and map.inky.material.shader == skins.body_material("bleistift").shader,
		"Inky trägt den Skin auf der Karte")

	# --- Notizen und Einstellungen von der Karte
	await press(button("Notizen"), "Notizen (Karte)")
	await wait(0.2)
	check(button("Zurück") != null, "Notizen öffnen von der Karte")
	await press(button("Zurück"), "Notizen zurück")
	await wait(0.2)
	await press(button("Einstellungen"), "Einstellungen")
	await wait(0.5)
	check(is_scene("settings_menu.gd"), "Einstellungen öffnen von der Karte")
	await press(button("Zurück"), "Einstellungen zurück")
	await wait(0.5)
	check(is_scene("world_map.gd"), "Einstellungen führen zurück auf die Karte")

	# --- Die Farbe geht mit ins Level
	map = current_scene
	await press(map.start_button, "Start")
	await wait(0.6)
	check(is_scene("puzzle_level.gd") and current_scene.manifest.id == "w01_02", "Start öffnet Level 2")
	var worn: Material = current_scene.player_sprite.material
	check(worn is ShaderMaterial and worn.shader == skins.body_material("bleistift").shader,
		"Inky trägt den Skin im Level")
	await snap("level_skin")
	gs.settings["skin"] = "schwarz"

	# --- Abschlussmoment und Weltwechsel
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var map_script: GDScript = load("res://scripts/ui/world_map.gd")
	var boss: String = catalog.boss_of(1)
	for id: String in catalog.path_ids(1):
		if id != boss:
			gs.complete_level(id, false, false)
	var before: Array = gs.star_flags(boss)
	gs.complete_level(boss, false, false)
	map_script.pending_result = {"id": boss, "before": before}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(3.2)
	map = current_scene
	var done: Node = map.get_node_or_null("WorldDone")
	check(done != null and done.sequence == "welt1", "Nach dem Abschlusslevel startet die Bildfolge welt1")
	await wait(0.6)
	if done != null:
		check(not done.is_placeholder() and done.current_slot() != null, "Die Bildfolge zeigt ihr Bild (Video oder Standbild)")
		await snap("story_sequence")
		await press(done.find_child("Skip", true, false), "Bildfolge überspringen")
		await wait(0.6)
		check(map.overview, "Der Abschlussmoment führt auf die Weltkarte")
		var wc2: Control = map.world_canvas
		await tap_at(wc2.get_global_transform_with_canvas() * wc2.center_of(2))
		await wait(1.6)
		if map.overview:
			await tap_at(wc2.get_global_transform_with_canvas() * wc2.center_of(2))
			await wait(1.0)
		check(not map.overview and map.world == 2, "Welt 2 ist offen und lässt sich betreten")
		check(map.current_id == "w02_01", "Inky steht auf dem ersten Level von Welt 2")
		await snap("map_world2")
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(0.4)
	check(current_scene.get_node_or_null("WorldDone") == null, "Der Abschlussmoment erscheint nur einmal")

	# --- Runde 5: Fetzentext am Level-Ende (seit T6: Fetzen in Level 1, 3, 5, 7, 9, 12)
	gs.complete_level("w01_03", false, true)
	var lvl_script: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var story_cls: GDScript = load("res://scripts/universally/story.gd")
	lvl_script.next_level_path = catalog.path_for("w01_03")
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(0.8)
	var lv: Node = current_scene
	lv.hud.show_level_end("Fetzen", [true, false, true] as Array[bool], [true, false, true] as Array[bool],
		true, false, story_cls.scrap_text("w01_03"), false)
	await wait(0.9)
	var scrap_label: Node = lv.hud.win_overlay.find_child("ScrapText", true, false)
	check(scrap_label != null and scrap_label.text.contains(story_cls.scrap_text("w01_03")),
		"Das Level-Ende zeigt den Text des Fetzens in der Zeile des dritten Sterns")
	await snap("level_end_scrap")

	# --- Reiter „Geschichte“
	gs.set_map_pos(1, "w01_03")
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(0.4)
	await press(button("Notizen"), "Notizen (Geschichte)")
	await wait(0.2)
	var tab_btn: Control = current_scene.find_child("Tab_geschichte", true, false)
	await press(tab_btn, "Reiter Geschichte")
	await wait(0.3)
	check(current_scene.find_child("Scrap_w01_03", true, false) != null
		and current_scene.find_child("Gap_w01_05", true, false) != null,
		"Der Reiter zeigt gefundene Fetzen und Lücken")
	check(current_scene.find_child("Seq_intro", true, false) != null, "Gesehene Bildfolgen stehen im Reiter")
	await snap("story_tab")
	await press(button("Zurück"), "Geschichte zurück")
	await wait(0.2)

	# --- Geheimer Ausgang: der Abzweig zeichnet sich nach
	map = current_scene
	var secret_level: String = map.canvas.bonus_from
	check(secret_level != "", "Welt 1 hat ein Level mit geheimem Ausgang")
	check(not map.canvas.bonus_visible(), "Vor dem Fund ist der Abzweig nicht da")
	check(map.canvas.secret_hint_visible(), "Nach dem Abschlusslevel trägt der Knoten eine Risskante")
	await snap("map_secret_hint")
	gs.mark_secret(1)
	map_script.pending_result = {"id": secret_level, "before": gs.star_flags(secret_level), "secret_new": true}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(0.9)
	map = current_scene
	check(map.canvas.bonus_visible() and map.canvas.bonus_progress < 1.0, "Der Abzweig zeichnet sich mit Tinte nach")
	await wait(2.2)
	check(map.canvas.bonus_progress >= 1.0 and not map.canvas.secret_hint_visible(),
		"Danach steht der Bonusknoten da, die Risskante ist weg")
	await snap("map_bonus")

	# --- Ende von Welt 2: Bildfolge welt2, danach die Weltkarte, KEIN Abspann
	# (das Finale ist das Abschlusslevel der letzten Welt)
	for id2: String in catalog.path_ids(2):
		if id2 != catalog.boss_of(2):
			gs.complete_level(id2, false, false)
	var boss2: String = catalog.boss_of(2)
	var before2: Array = gs.star_flags(boss2)
	gs.complete_level(boss2, false, false)
	map_script.pending_result = {"id": boss2, "before": before2}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(3.4)
	map = current_scene
	var w2done: Node = map.get_node_or_null("WorldDone")
	check(w2done != null and w2done.sequence == "welt2", "Nach dem Abschlusslevel von Welt 2 startet die Bildfolge welt2")
	if w2done != null:
		await press(w2done.find_child("Skip", true, false), "welt2 überspringen")
		await wait(1.2)
		check(map.get_node_or_null("Credits") == null and map.overview,
			"Danach kommt die Weltkarte, kein Abspann")

	# --- Finale: Bildfolge, dann Abspann. Solange die letzte Welt noch kein
	# Abschlusslevel hat (Lauf A), spielt nichts; der Abspann wird dann direkt
	# geöffnet, damit er geprüft bleibt.
	var last_world: int = catalog.WORLD_COUNT
	var last_boss: String = catalog.boss_of(last_world)
	if last_boss != "":
		for wld in range(3, last_world + 1):
			for id2: String in catalog.path_ids(wld):
				if id2 != last_boss:
					gs.complete_level(id2, false, false)
		var before3: Array = gs.star_flags(last_boss)
		gs.complete_level(last_boss, false, false)
		map_script.pending_result = {"id": last_boss, "before": before3}
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await wait(3.4)
		map = current_scene
		var fin: Node = map.get_node_or_null("WorldDone")
		check(fin != null and fin.sequence == "finale", "Nach dem Finale startet die Bildfolge finale")
		if fin != null:
			await wait(0.5)
			await snap("story_finale")
			await press(fin.find_child("Skip", true, false), "Finale überspringen")
			await wait(1.2)
	else:
		check(not story_cls.seen("finale"), "Ohne Abschlusslevel der letzten Welt (%d) spielt kein Finale" % last_world)
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await wait(0.5)
		map = current_scene
		map._show_credits()
		await wait(0.9)
	check(map.get_node_or_null("Credits") != null, "Danach kommt der Abspann")
	await snap("credits")
	var okb: Control = map.find_child("CreditsOk", true, false)
	if okb != null:
		await press(okb, "Abspann schließen")
		await wait(0.3)
