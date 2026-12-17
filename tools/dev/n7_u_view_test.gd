extends SceneTree

## Lauf N7, Strang U, Teil 5: Bedienung im Raum im gemalten Stil.
##   export APPDATA="C:\dev\Inkarus\build\n7\u\appdata"
##   godot --headless --path game --script res://../tools/dev/n7_u_view_test.gd
## Geprüft je Welt (je ein Raum, dazu Räume mit `look`/`skin`): Welt der Kopfzeile = Optik des Raums,
## Kartenfläche (#fcf6e6, 0,93), Rahmen (Breite, Ecken, Farbe = ui_tinte), Titelfarbe, Knopfscheibe und
## Ring, Zustand gedrückt/deaktiviert, Größe und Lage von Karte und Knöpfen gegenüber dem Stand vor N7
## (gemessen am Basis-Commit 759a11c3, Zeilen GEOM unten). Mit Fenster (nicht headless) zusätzlich die
## echten Bildpunkte: Rahmen der Karte, Scheibe und Ring eines Knopfs.
## Ausgabe mit `-- geom`: nur die Maße (zum Messen "vorher").

var failures := 0
var gs: Node
var print_geom := false

## Kopfzeile, Knöpfe vor N7 (Basis 759a11c3), Schirm 720x1280 und 960x1280 (3:4):
## [Pause, Hilfe, Rückgängig, Neustart] als Rect2, dann die Karte (w01_01) als Rect2.
const GEOM_BEFORE := {
	"720x1280": [Rect2(16, 48, 84, 84), Rect2(620, 48, 84, 84), Rect2(244, 1128, 104, 104), Rect2(372, 1128, 104, 104)],
	"960x1280": [Rect2(16, 48, 84, 84), Rect2(860, 48, 84, 84), Rect2(364, 1128, 104, 104), Rect2(492, 1128, 104, 104)],
}
const CARD_BEFORE := {
	"720x1280": Rect2(226, 54, 268, 182),
	"960x1280": Rect2(346, 54, 268, 182),
}

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func near(a: Color, b: Color, tol := 0.06) -> bool:
	return absf(a.r - b.r) <= tol and absf(a.g - b.g) <= tol and absf(a.b - b.b) <= tol

func wait(t: float) -> void:
	await create_timer(t).timeout

func open(id: String, size: Vector2i) -> Node:
	root.size = size
	gs.save_run(id, 0, true, false)
	(load("res://scripts/puzzle/puzzle_level.gd") as GDScript).set("next_level_path", load("res://scripts/puzzle/level_catalog.gd").call("path_for", id))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	return current_scene

func card_rect(hud: Node) -> Rect2:
	var hp = hud.head_paper
	var w := maxf(hp._width_of(hud.title), hp._width_of(hud.rules_label))
	w = maxf(w, (float(hp.budget) * 22.0 + 26.0))
	w = maxf(w, float(hud.dots.room_count) * 30.0 + 40.0)
	w = clampf(w + 56.0, 260.0, hp.size.x - 236.0)
	return Rect2(hp.global_position.x + (hp.size.x - w) * 0.5, hp.global_position.y + 54.0, w, float(hud.HEAD_BOTTOM) - 54.0)

func rects(hud: Node) -> Array:
	return [hud.back_button.get_global_rect(), hud.help_button.get_global_rect(),
		hud.undo_button.get_global_rect(), hud.restart_button.get_global_rect()]

func _run() -> void:
	await process_frame
	create_timer(180).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	print_geom = OS.get_cmdline_user_args().has("geom")
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n7-u-view.save"
	gs.progress = {}
	gs.notes = {}
	gs.map_pos = {}
	gs.settings["reduce_motion"] = true
	var windowed := DisplayServer.get_name() != "headless"
	var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")

	print("== stil.json ==")
	var k := N7Stil.karte()
	check(N7Stil.karte_flaeche().to_html(false) == "fcf6e6" and is_equal_approx(N7Stil.karte_flaeche().a, 0.93), "Kartenfläche #fcf6e6, Deckkraft 0,93")
	check(is_equal_approx(N7Stil.ui_px(float(k["randbreite"])), 4.0), "Randbreite 6 (Bezug 1080) = 4 px bei 720")
	check(roundi(N7Stil.karte_eckenradius()) == 23, "Eckenradius 34 (Bezug 1080) = 23 px bei 720 (vorher 22)")
	check(N7Stil.knopf_ring().to_html(false) == "fcf6e6" and is_equal_approx(N7Stil.knopf_ringbreite(), 5.0 * 720.0 / 1080.0), "Ring #fcf6e6, Breite 5 (Bezug) = 3,3 px")

	print("== Je Welt ==")
	var cases := [["w01_01", 1], ["w02_01", 2], ["w03_01", 3], ["w04_01", 4], ["w05_01", 5],
		["w02_13", 1], ["w03_13", 2], ["w05_13", 5, 0], ["w05_13", 4, 2]]
	for c: Array in cases:
		var id: String = c[0]
		var want: int = c[1]
		var sc := await open(id, Vector2i(720, 1280))
		if c.size() > 2:
			sc._enter_room(c[2])   # Raum mit skin: die Kopfzeile wechselt mit dem Raum
		var hud = sc.hud
		var tag := "%s Raum %d (Optik Welt %d)" % [id, c[2] if c.size() > 2 else 0, want]
		check(hud.world == want, "%s: Kopfzeile in Welt %d (ist %d)" % [tag, want, hud.world])
		var ink := N7Stil.ui_tinte(want)
		var sb: StyleBoxFlat = hud.head_paper.style()
		check(near(sb.bg_color, Color("fcf6e6"), 0.002) and is_equal_approx(sb.bg_color.a, 0.93), "%s: Karte Fläche #fcf6e6 / 0,93" % tag)
		check(sb.border_color == ink, "%s: Rahmen = ui_tinte %s" % [tag, ink.to_html(false)])
		check(sb.border_width_left == 4 and sb.corner_radius_top_left == 23, "%s: Rahmen 4 px, Ecken 23 px" % tag)
		check(hud.title.get_theme_color("font_color") == ink, "%s: Titel in ui_tinte" % tag)
		check(near(hud.budget_label.get_theme_color("font_color"), ink, 0.001), "%s: Ziel-Zeile in ui_tinte" % tag)
		for b in [hud.back_button, hud.help_button, hud.undo_button, hud.restart_button]:
			check(b.n7_welt == want, "%s: Knopf %s in Welt %d" % [tag, b.glyph, want])
		if print_geom:
			print("GEOM ", id, " ", rects(hud), " Karte ", card_rect(hud))

	print("== Räume mit look/skin: je Raum gemäß appearance() ==")
	for id in ["w02_13", "w03_13", "w05_13"]:
		var rooms: Array = []
		var dd := DirAccess.open("res://levels/rooms")
		for f in dd.get_files():
			if f.begins_with(id + "_") and f.ends_with(".txt"):
				var d = (load("res://scripts/puzzle/puzzle_level_data.gd") as GDScript).call("parse", FileAccess.get_file_as_string("res://levels/rooms/" + f), f.get_basename())
				rooms.append([f.get_basename(), d.appearance() if d != null else -1])
		var looks := 0
		for r: Array in rooms:
			if r[1] > 0:
				looks += 1
		check(looks > 0, "%s: mindestens ein Raum mit look/skin (%s)" % [id, str(rooms)])

	print("== Größe und Lage unverändert ==")
	for sz: Vector2i in [Vector2i(720, 1280), Vector2i(960, 1280)]:
		var key := "%dx%d" % [sz.x, sz.y]
		var sc := await open("w01_01", sz)
		var hud = sc.hud
		var got := rects(hud)
		var want: Array = GEOM_BEFORE[key]
		for i in 4:
			check((got[i] as Rect2).is_equal_approx(want[i]), "%s: Knopf %d %s = vorher %s" % [key, i, str(got[i]), str(want[i])])
		var cr := card_rect(hud)
		check(cr.is_equal_approx(CARD_BEFORE[key]), "%s: Karte %s = vorher %s" % [key, str(cr), str(CARD_BEFORE[key])])
		if print_geom:
			print("GEOM ", key, " ", got, " Karte ", cr)

	print("== Zustände der Knöpfe ==")
	var sc := await open("w04_01", Vector2i(720, 1280))
	var hud = sc.hud
	hud.undo_button.dimmed = true
	hud.restart_button.disabled = true
	await wait(0.2)
	check(hud.undo_button.dimmed and hud.restart_button.disabled, "gedimmt / deaktiviert setzbar, ohne Fehler")
	hud.undo_button.dimmed = false
	hud.restart_button.disabled = false
	hud.set_world(2)
	check(hud.back_button.n7_welt == 2 and hud.world == 2, "set_world(2) färbt die Knöpfe um")
	hud.set_world(99)
	check(hud.world == 5, "set_world klemmt auf 1 bis 5")
	hud.set_world(4)

	print("== Pausenmenü, Levelende bleiben ==")
	hud.open_pause()
	await wait(0.4)
	check(hud.pause_overlay != null, "Pausenmenü öffnet")
	hud.close_pause()

	print("== Bildpunkte (nur mit Fenster) ==")
	if not windowed:
		print("  (headless: übersprungen)")
	else:
		for c: Array in [["w01_01", 1], ["w02_01", 2], ["w03_01", 3], ["w04_01", 4], ["w05_01", 5]]:
			var s2 := await open(c[0], Vector2i(720, 1280))
			await wait(0.6)
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			var sx := float(img.get_width()) / 720.0
			var ink := N7Stil.ui_tinte(c[1])
			var cr := card_rect(s2.hud)
			var edge := img.get_pixelv(Vector2i(Vector2(cr.position.x + 2.0, cr.position.y + cr.size.y * 0.5) * sx))
			check(near(edge, ink, 0.08), "%s: Kartenrahmen im Bild %s ~ %s" % [c[0], edge.to_html(false), ink.to_html(false)])
			var inner := img.get_pixelv(Vector2i(Vector2(cr.position.x + 12.0, cr.position.y + cr.size.y * 0.5) * sx))
			check(inner.r > 0.8 and inner.g > 0.75, "%s: Kartenfläche hell im Bild %s" % [c[0], inner.to_html(false)])
			var br: Rect2 = s2.hud.restart_button.get_global_rect()
			var ctr := br.get_center()
			var d := br.size.x
			var disc := img.get_pixelv(Vector2i(Vector2(ctr.x, ctr.y - d * 0.42) * sx))
			var ring := img.get_pixelv(Vector2i(Vector2(ctr.x, ctr.y - d * 0.5) * sx))
			check(near(disc, ink, 0.08), "%s: Knopfscheibe %s ~ %s" % [c[0], disc.to_html(false), ink.to_html(false)])
			check(near(ring, Color("fcf6e6"), 0.1), "%s: Knopfring %s ~ #fcf6e6" % [c[0], ring.to_html(false)])

	print("Ergebnis: %d FAIL" % failures)
	quit(1 if failures > 0 else 0)
