extends SceneTree

## Lauf N15, Strang u. A9: „Wechseln / Behalten“ auch nach der Bildfolge (welt3, welt4). A10: Lizenzblatt
## (Reihenfolge, Texte byte-gleich, Bibliotheken, Öffnungszeit, Scrollen). C: „Lösung zeigen“ im Tempo des Spiels
## mit Ruhe, Pausen, Ring vor Wurf und Einsaugen, sofortiger Abbruch.
##   export APPDATA="C:\dev\Inkarus\build\n15\u\appdata" INKARUS_LANG=de
##   godot --headless --fixed-fps 60 --path game --script res://../tools/dev/n15_u_view_test.gd
## (auch mit `--main-pack <export.pck> --script <absoluter Pfad>`). Exit-Code 0 = alles grün.

var failures := 0
var gs: Node

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func frames(n: int) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "user://n15_u.save"
	gs.wipe()
	gs.settings["reduce_motion"] = false
	await _skins()
	await _licenses()
	await _demo()
	print("N15 u: %d Fehler" % failures)
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- A9

func _open_card(seq: String) -> Node:
	load("res://scripts/ui/skin_reveal.gd").show_pending(root, seq)
	await process_frame
	return root.get_node_or_null("SkinReveal")

func _wait_question(rv: Node) -> void:
	var n := 0
	while not rv.choice_row.visible and n < 1500:
		await process_frame
		if rv._waiting:
			rv._tapped.emit()
		n += 1

func _skins() -> void:
	print("== A9: Frage nach der Bildfolge ==")
	var skins: GDScript = load("res://scripts/universally/skins.gd")
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	skins.set("all_free", false)
	for entry: Array in [["welt3", 3, "frosch"], ["welt4", 4, "morgenlicht"]]:
		var seq: String = entry[0]
		var id: String = entry[2]
		for answer: String in ["keep", "switch", "app_zu"]:
			gs.wipe()
			gs.settings["skin"] = "schwarz"
			gs.progress[str(catalog.boss_of(entry[1]))] = {"done": true}
			gs.mark_note("seq:" + seq)
			var card := await _open_card(seq)
			if card == null:
				check(false, "%s: Karte da" % seq)
				continue
			var rv: Node = card.find_child("Hero", true, false).get_parent()
			var next: Button = card.find_child("Continue", true, false)
			check(str(gs.setting("skin")) == "schwarz" and not next.visible, "%s/%s: nichts angezogen, „Weiter“ noch nicht da" % [seq, answer])
			await _wait_question(rv)
			check(rv.choice_row.visible and rv.switch_button.text == "Wechseln" and rv.keep_button.text == "Behalten",
				"%s/%s: Frage „Wechseln / Behalten“" % [seq, answer])
			if answer == "app_zu":
				gs._load()
				check(str(gs.setting("skin")) == "schwarz" and skins.is_unlocked(id) and gs.skin_shown(id),
					"%s: App bei offener Frage zu: alter Skin, %s bleibt frei" % [seq, id])
				card.free()
				continue
			(rv.keep_button if answer == "keep" else rv.switch_button).pressed.emit()
			await frames(3)
			check(next.visible and not rv.choice_row.visible, "%s/%s: danach „Weiter“" % [seq, answer])
			next.pressed.emit()
			await frames(3)
			gs._load()
			var want := "schwarz" if answer == "keep" else id
			check(root.get_node_or_null("SkinReveal") == null and str(gs.setting("skin")) == want and skins.is_unlocked(id),
				"%s/%s: getragen %s, %s frei" % [seq, answer, str(gs.setting("skin")), id])

# ---------------------------------------------------------------- A10

func _licenses() -> void:
	print("== A10: Lizenzblatt ==")
	var cls: GDScript = load("res://scripts/ui/license_sheet.gd")
	var src := "C:/dev/Inkarus/build/n15/auftrag/lizenzen/"
	for f: String in ["Godot_LICENSE.txt", "OFL_Reenie_Beanie.txt"]:
		var mine := FileAccess.get_file_as_bytes("res://fonts/" + f)
		var theirs := FileAccess.get_file_as_bytes(src + f)
		check(not mine.is_empty() and (theirs.is_empty() or mine == theirs), "%s liegt in der App, byte-gleich (%d Byte)" % [f, mine.size()])
	cls.set("_text", "")
	var t0 := Time.get_ticks_usec()
	var sheet: Control = cls.new()
	root.add_child(sheet)
	var built := Time.get_ticks_usec() - t0
	await process_frame
	var first := Time.get_ticks_usec() - t0
	var n := 1
	while not sheet.complete() and n < 2000:
		await process_frame
		n += 1
	var all := Time.get_ticks_usec() - t0
	print("  Öffnen: Aufbau %.0f ms, erstes Bild %.0f ms, ganzer Text nach %d Bildern (%.0f ms)" % [built / 1000.0, first / 1000.0, n, all / 1000.0])
	check(built < 500000, "Blatt geht schnell auf (%.0f ms)" % (built / 1000.0))
	var text: String = cls.read_text()
	var a := text.find("Godot Engine")
	var b := text.find("Caveat Brush")
	var c := text.find("Reenie Beanie")
	var d := text.find("FreeType")
	check(a == 0 and a < b and b < c and c < d, "Reihenfolge Godot, Caveat Brush, Reenie Beanie, Bibliotheken (%d %d %d %d)" % [a, b, c, d])
	for f: String in ["Godot_LICENSE.txt", "OFL_Caveat_Brush.txt", "OFL_Reenie_Beanie.txt"]:
		check(FileAccess.get_file_as_string("res://fonts/" + f).replace("\r\n", "\n").strip_edges() in text, "%s steht wörtlich darin" % f)
	var libs := 0
	for info: Dictionary in Engine.get_copyright_info():
		if str(info["name"]) in text:
			libs += 1
	check(libs == Engine.get_copyright_info().size(), "alle %d Bibliotheken genannt" % libs)
	var lic := 0
	for key: String in Engine.get_license_info():
		if str(Engine.get_license_info()[key]).strip_edges() in text:
			lic += 1
	check(lic == Engine.get_license_info().size(), "alle %d Lizenztexte darin" % lic)
	var joined := PackedStringArray()
	for l: Label in sheet.body.get_children():
		joined.append(l.text)
	check("\n".join(joined) == str(cls.flow(text)), "die Stücke ergeben den ganzen Text (%d Zeichen, %d Stücke)" % [text.length(), joined.size()])
	await frames(5)
	var bar: VScrollBar = sheet.scroll.get_v_scroll_bar()
	print("  Höhe des Texts: %.0f px (Fenster %.0f)" % [bar.max_value, sheet.scroll.size.y])
	var worst := 0
	var sum := 0
	for i in 60:
		var t := Time.get_ticks_usec()
		sheet.scroll.scroll_vertical = int(bar.max_value * float(i) / 59.0)
		await process_frame
		var dt := Time.get_ticks_usec() - t
		worst = maxi(worst, dt)
		sum += dt
	print("  Scrollen: im Mittel %.1f ms je Bild, schlechtestes %.1f ms" % [sum / 60000.0, worst / 1000.0])
	check(sheet.scroll.scroll_vertical >= bar.max_value - sheet.scroll.size.y - 2, "bis ans Ende gescrollt")
	sheet.free()

# ---------------------------------------------------------------- C

func _open_room(level: String, room: int) -> Node:
	gs.wipe()
	gs.notes = {}
	gs.save_run(level, room, true, false)
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.set("theme_override_world", 0)
	cls.set("next_level_path", catalog.path_for(level))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await frames(2)
	var sc := current_scene
	sc.hud.hide_notes()
	await frames(60)
	return sc

func _demo() -> void:
	print("== C: „Lösung zeigen“ ==")
	var player: GDScript = load("res://scripts/puzzle/solution_player.gd")
	for entry: Array in [["w01_01", 1], ["w05_12", 4], ["w05_12", 1]]:
		var sc := await _open_room(entry[0], entry[1])
		var acts: Array = player.actions(sc.data.id)
		sc.show_solution()
		var f := 0
		var changes: Array[int] = []          # Bild, in dem sich der Zustand ändert
		var rings: Array = []                 # [erstes Bild, letztes Bild, Lage]
		var ring_id := 0
		var key: String = sc.state.key()
		var speed_ok := true
		var won := false
		while sc.demo_active and f < 60 * 200:
			await process_frame
			f += 1
			if not sc.demo_active:
				break
			speed_ok = speed_ok and sc.anim.base_speed == 1.0
			won = won or sc.state.won
			if sc.state.key() != key:
				key = sc.state.key()
				changes.append(f)
			var ring: Node = sc.effects.get_node_or_null("DemoRing")
			if ring != null:
				if ring.get_instance_id() != ring_id:
					ring_id = ring.get_instance_id()
					rings.append([f, f, ring.position])
				rings[rings.size() - 1][1] = f
		var casts: Array = acts.filter(func(a: Array) -> bool: return str(a[0]) == "t" or str(a[0]) == "s")
		print("  %s: %d Züge (%d Würfe/Einsaugen), %.2f s" % [sc.data.id, acts.size(), casts.size(), f / 60.0])
		check(won and speed_ok, "%s: gelöst, Tempo 1,0" % sc.data.id)
		check(not changes.is_empty() and changes[0] >= 59, "%s: 1 s Ruhe vor dem ersten Zug (%.2f s)" % [sc.data.id, changes[0] / 60.0])
		var gap := 9999
		for i in range(1, changes.size()):
			gap = mini(gap, changes[i] - changes[i - 1])
		check(changes.size() == acts.size() and gap >= 36, "%s: jeder Zug einzeln, mindestens 0,6 s Abstand (%.2f s)" % [sc.data.id, gap / 60.0])
		var at_ok := rings.size() == casts.size()
		var long_ok := true
		for i in mini(rings.size(), casts.size()):
			var cell := Vector2i(int(casts[i][1][0]), int(casts[i][1][1]))
			at_ok = at_ok and (rings[i][2] as Vector2).is_equal_approx(sc.current_room().cell_center(cell))
			long_ok = long_ok and absi(int(rings[i][1]) - int(rings[i][0]) + 1 - 24) <= 2
		check(at_ok and long_ok, "%s: vor jedem Wurf/Einsaugen ein Ring auf dem Ziel, 0,4 s (%d von %d)" % [sc.data.id, rings.size(), casts.size()])
	# Abbrechen: in der Ruhe, mitten im Ring
	var sc2 := await _open_room("w01_01", 1)
	var start: String = sc2.state.key()
	for when: int in [20, -1]:
		sc2.show_solution()
		var f2 := 0
		while f2 < 1200 and (f2 < when or (when < 0 and sc2.effects.get_node_or_null("DemoRing") == null)):
			await process_frame
			f2 += 1
		sc2.hud.demo_tapped.emit()
		check(not sc2.demo_active and sc2.state.key() == start and not sc2.is_busy(), "Tippen bricht sofort ab (%s)" % ("in der Ruhe" if when > 0 else "beim Ring"))
		await frames(150)
		check(sc2.state.key() == start and sc2.effects.get_node_or_null("DemoRing") == null, "danach passiert nichts mehr")
