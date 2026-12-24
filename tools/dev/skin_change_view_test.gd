extends SceneTree

## Lauf S1, Strang 4: Skin-Wechsel. Dauer der Schritte, Überspringen, reduzierte
## Bewegung, schnelles Umwählen, Kontur (auch ohne Annahme über die Form), Siegbildschirm
## mit null, einem, zwei neuen Skins, Frosch (Bildfolge, Froschkopf), Fallback ohne Fenster.
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"
##   godot --headless --path game --script res://../tools/dev/skin_change_view_test.gd

const SAVE := "user://skin_change_view_test.save"
const TEST_FX := "extends SkinFx\nvar head: Node2D\nvar other: Node2D\nfunc _setup() -> void:\n\tother = Node2D.new()\n\tadd_child(other)\n\thead = Node2D.new()\n\tadd_child(head)\nfunc still_part() -> Node:\n\treturn head\n"

var failures := 0
var gs: Node
var skins: GDScript
var SC: GDScript
var SR: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func _fig(extra_blob := false, speck := false) -> Image:
	var img := Image.create(640, 576, false, Image.FORMAT_RGBA8)
	var c := Vector2(320, 531 - 140)
	for y in 576:
		for x in 640:
			var p := Vector2(x, y) - c
			if (p.x / 90.0) * (p.x / 90.0) + (p.y / 140.0) * (p.y / 140.0) < 1.0:
				img.set_pixel(x, y, Color(0.1, 0.1, 0.1, 1.0))
	if extra_blob:   # getrennter Kopf: eigene Fläche
		for y in range(100, 180):
			for x in range(280, 360):
				img.set_pixel(x, y, Color(0.1, 0.3, 0.1, 1.0))
	if speck:
		for y in range(60, 63):
			for x in range(60, 63):
				img.set_pixel(x, y, Color(0, 0, 0, 1))
	return img

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = SAVE
	gs.progress = {}
	gs.notes = {}
	gs.skins_shown = {}
	gs.settings["reduce_motion"] = false
	skins = load("res://scripts/universally/skins.gd")
	skins.set("all_free", true)
	SC = load("res://scripts/ui/skin_change.gd")
	SR = load("res://scripts/ui/skin_reveal.gd")
	root.size = Vector2i(720, 1280)
	create_timer(120).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	await _timeline()
	await _skip_reduced_rapid()
	await _contour()
	await _fallback()
	await _select()
	await _reveal()
	await _still_part()
	await _tools()
	gs.wipe()
	skins.set("all_free", false)
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

func _make(from := "schwarz") -> Node2D:
	var c: Node2D = SC.new()
	c.height = 120.0
	c.manual = true
	c.test_images = {"schwarz": _fig(), "asche": _fig(), "regen": _fig(), "origami": _fig()}
	root.add_child(c)
	c.hold(from)
	return c

func _wait_running(c: Node2D) -> void:
	var n := 0
	while not c.running and c.preparing and n < 600:
		await process_frame
		n += 1

func _timeline() -> void:
	print("== Ablauf ==")
	check(is_equal_approx(SC.T_ERASE + SC.T_EMPTY + SC.T_OUTLINE + SC.T_FILL + SC.T_DONE, 3.0), "Schritte 0,8 + 0,2 + 0,8 + 0,7 + 0,5 = 3,0 s")
	var c := _make()
	var slots: Array[String] = []
	c.sound.connect(func(s: String) -> void: slots.append(s))
	var done := []
	c.finished.connect(func(id: String) -> void: done.append(id))
	c.change_to("asche")
	await _wait_running(c)
	check(c.running and c.held == "schwarz", "läuft, der alte Skin gilt bis zum Ende")
	var phases := {}
	for t: float in [0.0, 0.79, 0.81, 0.99, 1.01, 1.79, 1.81, 2.49, 2.51, 2.99]:
		c.seek(t)
		phases[t] = c._phase(t)
	check(phases[0.79] == 1 and phases[0.81] == 2 and phases[1.01] == 3 and phases[1.81] == 4 and phases[2.51] == 5, "Phasen wechseln bei 0,8 / 1,0 / 1.8 / 2,5 s")
	check(slots == ["erase", "draw", "draw"], "Töne: erase, draw (Umriss), draw (Füllen): %s" % str(slots))
	check(c._over.eraser_on == false and c._new_spr.visible, "Füllen: Figur des neuen Skins sichtbar")
	c.seek(0.4)
	check(c._over.eraser_on and not c._new_spr.visible, "Radieren: Gummi da, neuer Skin noch nicht")
	c.seek(1.4)
	check(c._over.pencil_on and c._over.line_alpha > 0.9, "Umriss: Stift zieht die Linie")
	check(done.is_empty(), "noch nicht fertig bei 1,4 s")
	c.advance(5.0)
	check(not c.running and c.held == "asche" and done == ["asche"], "Ende: Endzustand asche, finished einmal")
	check(c._live != null and c._live.modulate.a == 1.0 and c._old_spr == null, "Ende: nur der echte Inky bleibt")
	# Uhr über delta
	c.change_to("regen")
	await _wait_running(c)
	var t0: float = c.time
	for i in 10:
		c.advance(0.1)
	check(absf(c.time - 1.0) < 0.001 or not c.running, "Uhr läuft über delta (10 x 0,1 s = 1,0 s)")
	c.queue_free()

func _skip_reduced_rapid() -> void:
	print("== Überspringen, Bewegung reduzieren, schnelles Umwählen ==")
	var c := _make()
	var n := [0]
	c.finished.connect(func(_id: String) -> void: n[0] += 1)
	c.change_to("asche")
	await _wait_running(c)
	c.seek(0.5)
	c.skip()
	check(not c.running and c.held == "asche" and n[0] == 1, "Tipp: sofort der Endzustand")
	c.skip()
	check(n[0] == 1, "zweiter Tipp ohne Wechsel tut nichts")
	# Überspringen schon in der Vorbereitung
	c.change_to("regen")
	c.skip()
	check(not c.running and not c.preparing and c.held == "regen", "Tipp während der Vorbereitung: Endzustand")
	# schnelles Umwählen: zuletzt gewählt gilt
	c.change_to("origami")
	await _wait_running(c)
	c.seek(1.0)
	c.change_to("schwarz")      # überholt origami mitten im Lauf
	check(c.held == "origami", "überholter Wechsel springt zu seinem Ende")
	await _wait_running(c)
	c.change_to("asche")
	c.change_to("regen")
	c.change_to("origami")
	for i in 120:
		await process_frame
		if c.running:
			break
	check(c.target == "origami", "drei Wahlen in Folge: zuletzt gewählt gilt (%s)" % c.target)
	c.skip()
	check(not c.running and not c.preparing and c.held == "origami", "danach nichts verklemmt, Endzustand origami")
	# kein Doppelaufbau
	check(c.get_child_count() <= 2, "nach dem Ende bleiben höchstens Inky und Effektknoten (%d Kinder)" % c.get_child_count())
	# reduzierte Bewegung
	gs.settings["reduce_motion"] = true
	c.change_to("asche")
	check(c.running and c.total == SC.T_FADE and c._old_spr == null, "reduziert: nur Überblenden (0,3 s), keine Bilder")
	c.advance(0.15)
	check(c._live.modulate.a < 1.0 and c._live_new.modulate.a > 0.0, "reduziert: halb übergeblendet bei 0,15 s")
	c.advance(0.2)
	check(not c.running and c.held == "asche", "reduziert: fertig nach 0,3 s")
	gs.settings["reduce_motion"] = false
	c.queue_free()

func _contour() -> void:
	print("== Kontur ==")
	var c := _make()
	var conts: Array = await c._find_contours(_fig(), c._serial)
	check(conts.size() == 1, "Ellipse: eine Kontur")
	var pts: PackedVector2Array = conts[0]
	check(pts.size() > 60 and pts[0].distance_to(pts[pts.size() - 1]) < 0.1, "geschlossen, %d Punkte" % pts.size())
	var topmost := true
	for p in pts:
		if p.y < pts[0].y - 3.0:
			topmost = false
	check(topmost and absf(pts[0].x) < 30.0, "beginnt an der obersten Stelle (Kapuzenspitze)")
	check(pts[pts.size() / 8].x < pts[0].x, "läuft zuerst an der linken Seite hinunter")
	var ok := true
	for p in pts:     # Punkte liegen auf dem Rand der Ellipse (Mitte 0,-140 um den Fuß)
		var q := p - Vector2(0, -140)
		var r := (q.x / 90.0) * (q.x / 90.0) + (q.y / 140.0) * (q.y / 140.0)
		if r < 0.88 or r > 1.12:
			ok = false
	check(ok, "Kontur sitzt auf dem Rand der Form (±12 %)")
	var two: Array = await c._find_contours(_fig(true, true), c._serial)
	check(two.size() == 2, "getrennter Kopf (zweite Fläche) bekommt eigene Kontur, Staubkorn nicht (%d)" % two.size())
	var empty: Array = await c._find_contours(Image.create(640, 576, false, Image.FORMAT_RGBA8), c._serial)
	check(empty.is_empty(), "leeres Bild: keine Kontur, kein Absturz")
	check(c.stat_slice_max_usec < 8000, "größte Rechenscheibe %.1f ms (< 8 ms)" % (c.stat_slice_max_usec / 1000.0))
	print("INFO Kontur Ellipse: %d Punkte, Rechnen %.1f ms, Zeit insgesamt %.1f ms" % [pts.size(), c.stat_compute_usec / 1000.0, c.stat_wall_usec / 1000.0])
	c.queue_free()

func _fallback() -> void:
	print("== Fallback ohne Fenster ==")
	var c: Node2D = SC.new()
	c.height = 120.0
	c.manual = true
	root.add_child(c)
	c.hold("schwarz")
	var got := []
	c.finished.connect(func(id: String) -> void: got.append(id))
	await c.change_to("regen")
	check(c.held == "regen" and got == ["regen"] and not c.running, "headless: kein Bild, Endzustand sofort, kein Absturz")
	await c.change_to("regen")
	check(got.size() == 1, "gleicher Skin nochmal: nichts")
	c.queue_free()

func _select() -> void:
	print("== Skin-Auswahl ==")
	skins.set("all_free", false)
	gs.progress = {}
	for i in 40:
		gs.progress["x%02d" % i] = {"done": true, "thrifty": true, "drop": true}
	gs.progress["w02_01"] = {"done": true, "thrifty": false, "drop": true}   # N12: Nachglut und Wolke hängen am Tropfen-Stern
	gs.progress["w04_01"] = {"done": true, "thrifty": false, "drop": true}
	gs.settings["skin"] = "schwarz"
	var scene: Control = load("res://scripts/ui/skin_select.gd").new()
	root.add_child(scene)
	await process_frame
	await process_frame
	check(scene.hero != null and scene.hero.held == "schwarz", "oben steht der getragene Inky")
	scene._on_chosen("asche")
	check(str(gs.setting("skin")) == "asche", "Wahl gilt und ist sofort gespeichert (vor der Animation)")
	scene._on_chosen("regen")
	scene._on_chosen("origami")
	check(str(gs.setting("skin")) == "origami" and scene.hero.target == "origami", "schnell hintereinander: zuletzt gewählter gilt")
	scene._on_chosen("frosch")
	check(str(gs.setting("skin")) == "origami", "gesperrter Frosch ändert nichts")
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	scene._input(ev)
	check(not scene.hero.is_running() and scene.hero.held == "origami", "ein Tipp irgendwo: Endzustand origami")
	var hb: Control = scene.hero_box
	check(not hb.clip_contents and hb.get_index() < scene.info.get_index() and hb.offset_top >= 200.0 and hb.offset_bottom <= scene.list.offset_top + scene.HEAD, "Hero: Wolke und Rauch nicht beschnitten, hinter der Überschrift, über der Liste")
	scene.size = Vector2(720.0, 1280.0)
	await _fade_checks(scene)
	scene.queue_free()
	await process_frame
	skins.set("all_free", true)

## Lauf S2, A6: keine halben Namen am Listenrand, in jeder Scroll-Stellung, auf kurzen
## und langen Schirmen; in der Ruhelage nur ganze Karten.
func _fade_checks(scene: Control) -> void:
	print("== Skin-Auswahl: Listenrand ==")
	scene.snap = false
	for h: int in [1000, 1280, 1600, 2000]:
		scene.size = Vector2(720.0, float(h))     # der Test hängt die Szene ohne Layout an
		for i in 4:
			await process_frame
		var list: ScrollContainer = scene.list
		var vbar := list.get_v_scroll_bar()
		var maxv := roundi(vbar.max_value - vbar.page)      # die Listenhöhe hat Bruchteile: ±1 px
		var fit: int = scene.rows_fit()
		var cut := 0
		var half_rest := 0
		var bad_mode := 0
		var origin_ok := true
		var pos := 0
		while pos <= maxv + 5:
			list.scroll_vertical = mini(pos, maxv)
			await process_frame
			scene.update_fades()
			var visible_cards := 0
			for card: Control in scene.grid.get_children():
				var top: float = card.global_position.y - (list.global_position.y + scene.HEAD)
				var a: float = card.modulate.a
				if a > 0.0:
					visible_cards += 1
					# alles, was zu lesen ist (Figur bis Name/Bedingung/Haken), liegt im Sichtbereich
					if top + scene.CONTENT_TOP < -0.5 or top + scene.CONTENT_BOTTOM > scene.view_height() + 0.5:
						cut += 1
				if (a > 0.0) != (card.process_mode == Node.PROCESS_MODE_INHERIT):
					bad_mode += 1
			if list.scroll_vertical % int(scene.PITCH) == 0 and list.scroll_vertical <= maxv:
				for card: Control in scene.grid.get_children():
					var a: float = card.modulate.a
					if a > 0.001 and a < 0.999:
						half_rest += 1
			pos += 5
		check(cut == 0, "%d px hoch: in keiner Scroll-Stellung (0..%d) ragt ein sichtbarer Name oder eine Figur über den Rand" % [h, maxv])
		check(half_rest == 0, "%d px hoch: in jeder Ruhelage (Vielfache einer Reihe) nur ganz sichtbare oder ganz ausgeblendete Karten" % h)
		check(bad_mode == 0, "%d px hoch: ausgeblendete Karten laufen nicht (process_mode), sichtbare schon" % h)
		check(maxv % int(scene.PITCH) == 0, "%d px hoch: größter Scrollwert %d ist eine ganze Reihenstellung (Ruhelage unten: ganze Karten)" % [h, maxv])
		list.scroll_vertical = 0
		await process_frame
		scene.update_fades()
		var full := 0
		for card: Control in scene.grid.get_children():
			if card.modulate.a > 0.999:
				full += 1
		check(full == mini(fit * 2, scene.grid.get_child_count()) and fit >= 1,
			"%d px hoch: Ruhelage oben zeigt %d ganze Reihen (%d Karten)" % [h, fit, full])
	scene.size = Vector2(720.0, 1280.0)
	scene.snap = true
	# Einrasten: nach dem Scrollen auf die nächste Reihe
	await process_frame
	await process_frame
	scene.list.scroll_vertical = 100
	var t := 0.0
	while t < 1.5:
		await process_frame
		t += 1.0 / 60.0 if Engine.max_fps == 0 else 1.0 / float(Engine.max_fps)
		if scene.list.scroll_vertical == 0:
			break
	await create_timer(0.8).timeout
	check(scene.list.scroll_vertical % int(scene.PITCH) == 0, "die Liste rastet auf eine ganze Reihe ein (%d)" % scene.list.scroll_vertical)

## Lauf N14, B3: wartet, bis der Block die Frage „Wechseln / Behalten“ zeigt (ein Tipp blättert die Pause weiter).
func _wait_question(rv: Node) -> void:
	var n := 0
	while not rv.choice_row.visible and n < 1500:
		await process_frame
		if rv._waiting:
			rv._tapped.emit()
		n += 1

func _reveal() -> void:
	print("== Siegbildschirm: neue Skins ==")
	skins.set("all_free", false)
	gs.settings["skin"] = "schwarz"
	var counts := {0: 0, 15: 1, 30: 2}
	for stars: int in counts:
		gs.progress = {}
		gs.skins_shown = {}
		for i in stars / 3:
			gs.progress["x%02d" % i] = {"done": true, "thrifty": true, "drop": true}
		var pend: Array = SR.pending_for_win()
		check(pend.size() == counts[stars], "%d Sterne: %d neue Skins" % [stars, pend.size()])
	# zwei nacheinander: schon beim Aufbau angezogen, gezeigt gemerkt und gespeichert
	var typed: Array[String] = []
	typed.assign(SR.pending_for_win())
	var last: String = typed[typed.size() - 1]
	gs.settings["skin"] = "schwarz"
	var from: String = SR.claim(typed)
	check(from == "schwarz" and str(gs.setting("skin")) == last and last == "radiert" and typed.size() == 2,
		"zwei neue Skins: claim trägt den letzten (%s) sofort, gibt den bisherigen zurück" % last)
	check(gs.skin_shown("bleistift") and gs.skin_shown("radiert") and SR.pending_for_win().is_empty(),
		"beide gelten sofort als gezeigt (nichts bleibt zum Vorführen übrig)")
	gs._load()
	check(str(gs.setting("skin")) == last and gs.skin_shown("bleistift") and gs.skin_shown("radiert") and SR.pending_for_win().is_empty(),
		"Speicherstand nach dem Neuladen: letzter Skin getragen, beide gezeigt")
	var box: Control = SR.new()
	box.hero_height = 100.0
	box.setup(typed, from)
	root.add_child(box)
	await process_frame
	check(box.change.held == "schwarz" and box.find_child("Wear", true, false) == null,
		"die Vorführung beginnt beim bisherigen Skin, es gibt keinen Knopf „Anziehen“")
	var fin := [false]
	var worn_seen: Array[String] = []
	box.finished.connect(func() -> void: fin[0] = true)
	box.worn.connect(func(id: String) -> void: worn_seen.append(id))
	box.run(0.0)
	var n := 0
	while not fin[0] and n < 400:
		await process_frame
		if box._waiting:
			box._tapped.emit()
		n += 1
	check(fin[0] and worn_seen == typed, "zwei Skins laufen nacheinander durch (Tipp blättert weiter): %s" % str(worn_seen))
	check(str(gs.setting("skin")) == last and box.change.held == last, "am Ende trägt Inky den zuletzt gezeigten")
	box.queue_free()
	# Weiter, Nochmal, Karte, Zurück, App zu: Der Skin gilt, egal was der Spieler tut.
	var fl: Array[bool] = [true, false, true]
	for variant: String in ["Weiter", "sofort weg", "Tipp", "Tipp mit zwei"]:
		gs.progress = {}
		gs.skins_shown = {}
		gs.settings["skin"] = "schwarz"
		# Lauf N14, B3: Am Siegbildschirm wird nichts von selbst angezogen; „Wechseln“ legt an, „Behalten“ nicht.
		var want := "schwarz"
		var final := "radiert" if variant == "Tipp mit zwei" else ("bleistift" if variant == "Tipp" else "schwarz")
		for i in 10 if variant == "Tipp mit zwei" else 5:
			gs.progress["x%02d" % i] = {"done": true, "thrifty": true, "drop": true}
		var hud: Node = load("res://scripts/puzzle/level_hud.gd").new()
		root.add_child(hud)
		var pressed := [0]
		hud.continue_pressed.connect(func() -> void: pressed[0] += 1)
		hud.show_level_end("Test", fl, fl, false, false)
		await process_frame
		var rv: Node = hud.win_overlay.find_child("SkinReveal", true, false)
		check(rv != null, "%s: Siegbildschirm zeigt den Block „Neuer Skin“" % variant)
		check(str(gs.setting("skin")) == want and gs.skin_shown("bleistift") and (variant != "Tipp mit zwei" or gs.skin_shown("radiert")),
			"%s: nichts angezogen (%s), aber als gezeigt gemerkt, noch vor jeder Eingabe" % [variant, want])
		var cont: Control = hud.win_overlay.find_child("Continue", true, false)
		check(not cont.is_visible_in_tree(), "%s: „Weiter“ ist erst nach der Antwort da" % variant)
		match variant:
			"Weiter":
				await _wait_question(rv)
				check(rv.switch_button.text == "Wechseln" and rv.keep_button.text == "Behalten", "Knöpfe heißen Wechseln und Behalten")
				rv.keep_button.emit_signal("pressed")
				await process_frame
				check(cont.is_visible_in_tree() and not rv.choice_row.visible, "Behalten: die Knöpfe des Siegbildschirms sind da")
				cont.emit_signal("pressed")
				check(pressed[0] == 1, "Weiter gilt")
			"sofort weg":
				hud.close_win_overlay()          # wie Nochmal (replay_level) oder Karte: ohne Antwort
				await process_frame
			_:
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = true
				rv._input(ev)                    # ein Tipp überspringt den Wechsel
				check(not rv.change.is_running(), "%s: ein Tipp überspringt den laufenden Wechsel" % variant)
				if variant == "Tipp mit zwei":
					await _wait_question(rv)
					rv.keep_button.emit_signal("pressed")
				await _wait_question(rv)
				rv.switch_button.emit_signal("pressed")
				await process_frame
				check(cont.is_visible_in_tree(), "%s: nach der letzten Antwort sind die Knöpfe da" % variant)
		hud.queue_free()
		await process_frame
		check(str(gs.setting("skin")) == final, "%s: nach den Antworten trägt Inky %s (%s)" % [variant, final, str(gs.setting("skin"))])
		gs._load()
		check(str(gs.setting("skin")) == final and SR.pending_for_win().is_empty(),
			"%s: nach Neuladen (App war zu) trägt Inky %s, nichts wird noch einmal vorgeführt" % [variant, final])
		# der nächste Sieg: kein Block mehr
		var hud3: Node = load("res://scripts/puzzle/level_hud.gd").new()
		root.add_child(hud3)
		hud3.show_level_end("Test", fl, fl, false, false)
		await process_frame
		check(hud3.win_overlay.find_child("SkinReveal", true, false) == null, "%s: beim nächsten Sieg kein zweites Mal" % variant)
		hud3.queue_free()
	await _level_follows()
	# ohne neuen Skin: kein Block
	gs.progress = {}
	var hud2: Node = load("res://scripts/puzzle/level_hud.gd").new()
	root.add_child(hud2)
	hud2.show_level_end("Test", [true, false, true] as Array[bool], [true, false, true] as Array[bool], false, false)
	await process_frame
	check(hud2.win_overlay.find_child("SkinReveal", true, false) == null, "kein neuer Skin: Siegbildschirm unverändert")
	hud2.queue_free()
	skins.set("all_free", true)
	print("== Frosch ==")
	skins.set("all_free", false)
	gs.progress = {}
	gs.skins_shown = {}
	gs.notes = {}
	var boss: String = str(load("res://scripts/puzzle/level_catalog.gd").call("boss_of", 3))
	gs.progress[boss] = {"done": true}
	check(gs.skin_free("frosch") and "frosch" in skins.newly_unlocked(), "Abschlusslevel von Welt 3 geschafft: Frosch frei (und ungezeigt)")
	check(not ("frosch" in SR.pending_for_win()), "der Siegbildschirm zeigt ihn noch nicht (Bildfolge kommt danach)")
	gs.mark_note("seq:welt3")
	check("frosch" in SR.pending_for_win(), "nach der Bildfolge zeigt ihn jeder Block (Karte: show_pending)")
	await SR.show_pending(root, "welt1")
	check(root.get_node_or_null("SkinReveal") == null, "Karte nach einer anderen Bildfolge: nichts")
	SR.show_pending(root, "welt3")
	await process_frame
	var card: Node = root.get_node_or_null("SkinReveal")
	check(card != null and card.find_child("Hero", true, false) != null, "Karte nach der Bildfolge welt3 zeigt den Frosch")
	check(card.find_child("Wear", true, false) == null, "Frosch-Karte: kein Knopf „Anziehen“")
	# Lauf N15, A9: dieselbe Frage wie am Levelende; bis zur Antwort bleibt der bisherige Skin.
	var rvc: Node = card.find_child("Hero", true, false).get_parent()
	check(str(gs.setting("skin")) != "frosch" and gs.skin_shown("frosch") and skins.is_unlocked("frosch"),
		"beim Öffnen der Karte: Frosch frei und gemerkt, noch nicht angezogen (auch wenn die App jetzt schließt)")
	check(not card.find_child("Continue", true, false).visible, "„Weiter“ ist erst nach der Antwort da")
	await _wait_question(rvc)
	check(rvc.switch_button.text == "Wechseln" and rvc.keep_button.text == "Behalten", "Karte fragt Wechseln / Behalten")
	rvc.switch_button.emit_signal("pressed")
	await process_frame
	gs._load()
	check(str(gs.setting("skin")) == "frosch" and gs.skin_shown("frosch") and SR.pending_for_win().is_empty(),
		"Frosch-Karte, Wechseln: nach Neuladen trägt Inky den Frosch")
	card.find_child("Continue", true, false).emit_signal("pressed")
	await process_frame
	check(gs.skin_shown("frosch") and root.get_node_or_null("SkinReveal") == null and str(gs.setting("skin")) == "frosch",
		"Weiter schließt die Karte, Inky trägt den Frosch")
	# App zwischen Bildfolge und Frosch-Karte zu: Bildfolge gesehen, Frosch noch ungezeigt -> nichts verloren
	gs.settings["skin"] = "schwarz"
	gs.skins_shown = {}
	gs._save()
	gs._load()
	check("frosch" in skins.newly_unlocked() and "frosch" in SR.pending_for_win(),
		"App zwischen Bildfolge und Karte geschlossen: der Frosch wartet noch (beim nächsten Sieg oder an der Karte)")
	gs.notes = {}
	gs.skins_shown = {}
	gs.progress = {}
	skins.set("all_free", true)

func _still_part() -> void:
	print("== Standbild ohne Effekte, Froschkopf ==")
	var cls := GDScript.new()
	cls.source_code = TEST_FX
	cls.reload()
	var vp := SubViewport.new()
	root.add_child(vp)
	var spr: Node2D = load("res://scripts/ui/inky_sprite.gd").build(80.0, "schwarz")
	vp.add_child(spr)
	var fx: Node = cls.new()
	fx.spr = spr
	fx.skin_id = "regen"
	spr.add_child(fx)
	spr.set_meta("skin_fx", fx)
	var traits: Node = spr.get_node_or_null("Merkmale")
	load("res://scripts/ui/inky_still.gd").strip_effects(spr)
	check(fx.visible and fx.head.visible and not fx.other.visible, "Effekt mit still_part: nur der Kopf bleibt")
	if traits != null:
		check(not (traits as CanvasItem).visible, "Merkmale (Träne) weg")
	fx.free()
	var plain: Node = load("res://scripts/ui/skin_fx.gd").new()
	plain.spr = spr
	spr.add_child(plain)
	spr.set_meta("skin_fx", plain)
	load("res://scripts/ui/inky_still.gd").strip_effects(spr)
	check(not plain.visible, "Effekt ohne still_part: ganz weg")
	vp.queue_free()

func _tools() -> void:
	print("== Auffindbarkeit ==")
	var sh := FileAccess.get_file_as_string("res://../tools/dev/run_all_tests.sh")
	check(sh.contains("*_view_test.gd"), "run_all_tests.sh nimmt jede *_view_test.gd mit")
	var SoundBank: Node = root.get_node("SoundBank")
	check(SoundBank.SLOTS.has("erase") and SoundBank.SLOTS.has("draw"), "Ton-Slots erase und draw angelegt")
	check(SoundBank.stream_for("erase") == null and SoundBank.stream_for("draw") == null, "erase und draw: stumm (keine Datei)")

## Inky im Raum folgt dem neuen Skin (Material, Merkmale, Effekt), und zwar beim Wechsel auf
## dem Siegbildschirm und spätestens bei „Nochmal“.
func _level_follows() -> void:
	print("== Inky im Raum folgt dem Skin ==")
	skins.set("all_free", false)
	gs.settings["skin"] = "schwarz"
	gs.skins_shown = {}
	gs.progress = {}
	var path := ProjectSettings.globalize_path("res://../build/s2/room_a.txt")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: S2\n# par: 1\n# ink: 3\n#######\n#.....#\n#S...OE\n#######\n")
	f.close()
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.set("theme_override_world", 1)
	cls.set("next_level_path", path)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	var scene: Node = current_scene
	var spr: AnimatedSprite2D = scene.player_sprite
	check(spr.get_node_or_null("Effekt") == null and str(spr.get_meta("skin_id")) == "schwarz", "Start im Standard-Inky")
	for i in 10:
		gs.progress["x%02d" % i] = {"done": true, "thrifty": true, "drop": true}
	var fl: Array[bool] = [true, false, true]
	scene.hud.show_level_end("Test", fl, fl, false, false)
	await process_frame
	var rv2: Node = scene.hud.win_overlay.find_child("SkinReveal", true, false)
	check(str(spr.get_meta("skin_id")) == "schwarz", "solange die Vorführung noch nicht fertig ist, bleibt Inky im Raum wie er war")
	var done2 := [false]
	rv2.finished.connect(func() -> void: done2[0] = true)
	await _wait_question(rv2)
	check(str(spr.get_meta("skin_id")) == "schwarz", "Frage offen: Inky im Raum wie er war")
	rv2.keep_button.emit_signal("pressed")      # bleistift: behalten
	await _wait_question(rv2)
	rv2.switch_button.emit_signal("pressed")    # radiert: wechseln
	var waited := 0
	while not done2[0] and waited < 1200:
		await process_frame
		waited += 1
	await process_frame
	check(str(gs.setting("skin")) == "radiert" and str(spr.get_meta("skin_id")) == "radiert"
		and (spr.material as ShaderMaterial).shader.resource_path.ends_with("radiert.gdshader"),
		"Wechsel auf dem Siegbildschirm fertig: Inky im Raum hat Material von radiert")
	check(spr.get_node_or_null("Effekt") != null and spr.has_meta("skin_fx"), "und den Effekt des Skins")
	check(spr.get_child_count() == 2 or spr.get_child_count() == 3, "alte Merkmale und Effekte sind weg (%d Kinder)" % spr.get_child_count())
	gs.settings["skin"] = "bleistift"
	scene.replay_level()
	await process_frame
	check(str(spr.get_meta("skin_id")) == "bleistift", "Nochmal: Inky im Raum trägt den gewählten Skin (auch ohne fertige Vorführung)")
	gs.settings["skin"] = "schwarz"
	cls.set("theme_override_world", 0)
	gs.skins_shown = {}
	gs.progress = {}
