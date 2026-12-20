extends "res://../tools/dev/n9_e_base.gd"

## Lauf N9, Strang E: die fehlenden Zustände der Elemente als gemalte Bilder, im echten Ablauf.
##   export APPDATA="C:\dev\Inkarus\build\n9\e\appdata" INKARUS_LANG=de
##   godot --headless --path game --script res://../tools/dev/n9_e_view_test.gd
## Geprüft in echten Räumen (Lösung vorgespielt): Sand mit Tinte (`sand_fest`), gelöschte Glut, Tintenfass
## leer, Weichpapier gerissen, Presse oben/unten (bleibt in der Zelle), Löschblatt vollgesogen 30 % dunkler;
## jeweils danach Rückgängig; dazu Rückfall auf die alten Bilder bei anderer Optik (`skin`).

const DIR := "res://../build/n9/e/raeume/"

var failures := 0
var checks := 0
var N7: GDScript
var PS: GDScript
var MC: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func path_of(s) -> String:
	var t: Texture2D = s.n7_tex()
	return t.resource_path if t != null else ""

func want(w: int, name: String) -> String:
	return N7.element_pfad(w, name)

## Raum aus Text (nur für den Rückfall bei anderer Optik).
func open_text(name: String, text: String, world: int, extra := "") -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := DIR + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 0\n# ink: 2\n%s%s\n" % [name, extra, text])
	f.close()
	gs.notes = {}
	cls.set("theme_override_world", world)
	cls.set("next_level_path", path)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(0.8)
	scene = current_scene
	scene.hud.hide_notes()
	await settle()

func run_of(kind: String, cell: Vector2i):
	for r in room()._runs:
		if r.kind == kind and r.cells.has(cell):
			return r
	return null

## Deckt die Bildteile eines Sandstücks die Zelle von oben bis zur Unterkante, ohne darüber hinaus?
func parts_cover_to_bottom(spr) -> bool:
	var cs := CS
	var lo := 1e9
	var hi := -1e9
	var ps: Array = spr.n7_parts if not spr.n7_parts.is_empty() else [[spr.n7_rect(), null]]
	for p: Array in ps:
		var r: Rect2 = p[0]
		lo = minf(lo, r.position.y)
		hi = maxf(hi, r.position.y + r.size.y)
	return absf(hi - cs * 0.5) < 0.5 and lo <= -cs * 0.5 + 0.5

func _sand() -> void:
	print("== Sand mit Tinte (w02_11_01) ==")
	var rid := "w02_11_01"
	await open_real(rid)
	var rv := room()
	check(rv.n7_welt == 2, "Raum zeigt Welt 2")
	var sand_cells := find_all("a")
	check(sand_cells.size() == 3, "drei Sandzellen")
	for c: Vector2i in sand_cells:
		var sp = run_of("a", c)._spr[c]
		check(sp.n7 == "sand" and sp.n7_name_jetzt() == "sand" and not sp.n7_unter, "vor dem Wurf: Sand %s lose, gemalt" % c)
	var n: int = await play_until(rid, func(s): return not s.filled.is_empty())
	check(n > 0, "Lösung füllt Sand nach %d Aktionen" % n)
	var fest: Array = []
	for c: Vector2i in sand_cells:
		if scene.state.filled.has(c):
			fest.append(c)
	check(not fest.is_empty(), "Sand fest: %d Zelle(n)" % fest.size())
	for c: Vector2i in sand_cells:
		var sp = run_of("a", c)._spr[c]
		if fest.has(c):
			var painted_top: bool = rv.data.at(c + Vector2i.UP) != "a"
			check(sp.n7 == "sand_fest" and sp.n7_name_jetzt() == "sand_fest" and path_of(sp) == want(2, "sand_fest"),
				"fest %s: sand_fest.png" % c)
			check(not sp.n7_unter and sp.strip == "sand_fest", "fest %s: nichts vom alten Bild darüber" % c)
			check(parts_cover_to_bottom(sp), "fest %s: Bild reicht ohne Lücke bis zur Zellunterkante (Teile %d, oben frei: %s)" % [c, sp.n7_parts.size(), painted_top])
		else:
			check(sp.n7 == "sand" and not sp.n7_unter, "Nachbar %s bleibt loser Sand" % c)
	await undo_steps(n)
	for c: Vector2i in sand_cells:
		var sp = run_of("a", c)._spr[c]
		check(sp.n7 == "sand" and sp.n7_name_jetzt() == "sand" and not sp.n7_unter and sp.strip == "sand",
			"nach Rückgängig: Sand %s wieder lose" % c)
	# Neustart nach dem Füllen
	n = await play_until(rid, func(s): return not s.filled.is_empty())
	scene.restart_level()
	await settle()
	var sp0 = run_of("a", sand_cells[0])._spr[sand_cells[0]]
	check(sp0.n7 == "sand" and not sp0.n7_unter, "nach Neustart: Sand lose")

func _glut() -> void:
	print("== Gelöschte Glut (w02_12_04) ==")
	var rid := "w02_12_04"
	await open_real(rid)
	var rv := room()
	var gs_cells := find_all("g")
	check(gs_cells.size() == 2, "zwei Gluten")
	var layer = rv.ember_layer
	check(layer.charred_image() == "glut_geloescht", "Welt 2: gelöschte Glut mit dem gemalten Bild")
	var n: int = await play_until(rid, func(s): return has_used(s, "gc"))
	check(n > 0, "Lösung löscht eine Glut nach %d Aktionen" % n)
	var charred: Array = []
	for c: Vector2i in gs_cells:
		if layer.shown(c) == 3:
			charred.append(c)
	check(charred.size() == 1, "eine Zelle zeigt verkohlten Boden (CHARRED), %d" % charred.size())
	check(N7.element_tex(2, "glut_geloescht") != null and N7.element_tex(2, "glut_geloescht").get_width() == 192, "glut_geloescht.png 192 x 192 geladen")
	await undo_steps(n)
	var still_charred := false
	for c: Vector2i in gs_cells:
		still_charred = still_charred or layer.shown(c) == 3
	check(not still_charred and layer.shown(gs_cells[0]) == 1, "nach Rückgängig: wieder Glut (BURN), nicht gelöscht")

func _fass() -> void:
	print("== Tintenfass leer (w01_11_01) ==")
	var rid := "w01_11_01"
	await open_real(rid)
	var cell: Vector2i = find_all("i")[0]
	var art = room().mech_at(cell)._art
	check(art.n7_name_jetzt() == "tintenfass" and path_of(art) == want(1, "tintenfass"), "voll: tintenfass.png")
	var n: int = await play_until(rid, func(s): return has_used(s, "i"))
	check(n > 0, "Lösung sammelt das Tintenfass nach %d Aktionen ein" % n)
	check(art.n7_name_jetzt() == "tintenfass_leer" and art.n7_tex() != null, "eingesammelt: tintenfass_leer.png (Bild %d)" % art.frame)
	check(art.get_parent().visible and is_equal_approx(art.modulate.a, 1.0), "das leere Glas bleibt sichtbar")
	await undo_steps(n)
	check(art.n7_name_jetzt() == "tintenfass", "nach Rückgängig: wieder voll")

func _weich() -> void:
	print("== Weichpapier gerissen (w04_05_01) ==")
	var rid := "w04_05_01"
	await open_real(rid)
	var cells := find_all("u")
	check(cells.size() == 2, "zwei Weichpapier-Zellen")
	var soft = room().paper_at(cells[0])
	check(soft.art.n7_name_jetzt() == "weichpapier" and path_of(soft.art) == want(4, "weichpapier"), "heil: weichpapier.png")
	var torn_cell := Vector2i(-1, -1)
	var n: int = await play_until(rid, func(s): return has_used(s, "ug"))
	check(n > 0, "Lösung reißt Weichpapier nach %d Aktionen" % n)
	for c: Vector2i in cells:
		if scene.state.used.has(PS.used_key(c, "ug")):
			torn_cell = c
	check(torn_cell.x >= 0, "gerissene Zelle %s" % torn_cell)
	var t = room().paper_at(torn_cell)
	await wait(0.6)
	check(not t.tearing(), "Reißen ist abgespielt")
	check(t.look() == 2 and t.art.n7_name_jetzt() == "weichpapier_gerissen" and N7.element_tex(4, "weichpapier_gerissen") != null,
		"gerissen: weichpapier_gerissen.png (Bild %d)" % t.art.frame)
	check(is_equal_approx(t.art.modulate.a, 1.0), "gerissen: volle Deckkraft (%.2f)" % t.art.modulate.a)
	# bleibt für den Rest des Raums: weiterspielen
	var rest: Array = solutions[rid]["actions"].slice(n, solutions[rid]["actions"].size() - 1)
	for a: Array in rest:
		await act(a)
	check(not scene.state.won and t.art.n7_name_jetzt() == "weichpapier_gerissen" and t.look() == 2,
		"bleibt gerissen bis kurz vor dem Raumende (%d weitere Aktionen)" % rest.size())
	await undo_steps(played.size())
	await wait(0.6)
	check(t.look() == 0 and t.art.n7_name_jetzt() == "weichpapier" and is_equal_approx(t.art.modulate.a, 1.0),
		"ganz zurück: wieder heil (look %d, %s, a %.2f, Bild %d)" % [t.look(), t.art.n7_name_jetzt(), t.art.modulate.a, t.art.frame])

func _bbox_in_cell(tex: Texture2D, dy_cells: float) -> Rect2:
	var img := tex.get_image()
	var bb := Rect2i()
	var minx := 999
	var maxx := -1
	var miny := 999
	var maxy := -1
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.16:
				minx = mini(minx, x)
				maxx = maxi(maxx, x)
				miny = mini(miny, y)
				maxy = maxi(maxy, y)
	var dy: float = dy_cells * N7.ELEMENT_ZELLE
	return Rect2(minx, miny + dy, maxx - minx, maxy - miny)

func _presse() -> void:
	print("== Presse oben und unten (w05_09_01) ==")
	var rid := "w05_09_01"
	await open_real(rid)
	var cell: Vector2i = find_all("z")[0]
	var seal = room().paper_at(cell)
	var art = seal.art
	check(art.n7_name_jetzt() == "presse_oben" and N7.element_tex(5, "presse_oben") != null and art.n7_tex() != null, "oben (Takt gerade): presse_oben.png (Bild %d)" % art.frame)
	check(art.n7_dy.get("siegel_ruhe:0", 0.0) == 0.0 and art.n7_versatz_jetzt() == Vector2.ZERO, "oben: kein Anheben mehr, kein Versatz")
	var oben_tex: Texture2D = N7.element_tex(5, "presse_oben")
	var bb := _bbox_in_cell(oben_tex, 0.0)
	print("  presse_oben Inhalt (Bildpunkte in 192er Bild): ", bb, " Zelle y 32..160")
	check(bb.position.y >= 32.0 - 8.0 and bb.end.y <= 160.0, "oben: Inhalt liegt in der Zelle (Oberkante %.0f, Unterkante %.0f; Zelle 32..160)" % [bb.position.y, bb.end.y])
	var bb_mid := _bbox_in_cell(oben_tex, MC.PRESSE_WEG)
	check(bb_mid.end.y <= 160.0, "unterwegs (um %.1f Zellen abgesenkt): bleibt in der Zelle (Unterkante %.0f)" % [MC.PRESSE_WEG, bb_mid.end.y])
	var bb_unten := _bbox_in_cell(N7.element_tex(5, "presse"), 0.0)
	check(bb_unten.position.y >= 24.0 and bb_unten.end.y <= 164.0, "unten: Inhalt in der Zelle (%.0f bis %.0f)" % [bb_unten.position.y, bb_unten.end.y])
	# alle Zustände der Streifen: kein Bild ragt über die Zelle nach oben hinaus
	var worst_up := 999.0
	for key: String in ["siegel_ruhe", "siegel_schlag"]:
		for i in (4 if key.ends_with("ruhe") else 6):
			art.swap(key)
			art.still(i)
			var nm: String = art.n7_name_jetzt()
			var t: Texture2D = N7.element_tex(5, nm)
			var dy: float = float(art.n7_dy.get("%s:%d" % [key, i], 0.0))
			var b := _bbox_in_cell(t, dy)
			worst_up = minf(worst_up, b.position.y)
			check(b.position.y >= 24.0 and b.end.y <= 164.0, "%s Bild %d (%s, dy %.2f): %.0f bis %.0f" % [key, i, nm, dy, b.position.y, b.end.y])
	check(worst_up >= 24.0, "höchster Punkt aller Bilder: %.0f (Zelle ab 32)" % worst_up)
	art.swap("siegel_ruhe")
	art.still(0)
	var n: int = await play_until(rid, func(s): return s.tick % 2 == 1)
	check(n > 0 and scene.state.tick % 2 == 1, "nach %d Aktion(en): Takt ungerade" % n)
	check(art.n7_name_jetzt() == "presse" and path_of(art) == want(5, "presse"), "unten (Aufschlag, Takt ungerade): presse.png (Bild %d)" % art.frame)
	check(art.n7_dy.get("siegel_schlag:4", 0.0) == 0.0, "unten: ohne Versatz")
	await undo_steps(n)
	check(art.n7_name_jetzt() == "presse_oben", "nach Rückgängig: wieder oben")

func _blatt() -> void:
	print("== Löschblatt (w04_08_03) ==")
	var rid := "w04_08_03"
	await open_real(rid)
	var cell: Vector2i = find_all("v")[0]
	var blot = room().paper_at(cell)
	check(blot.art.n7_name_jetzt() == "loeschblatt" and path_of(blot.art) == want(4, "loeschblatt"), "leer: das neue loeschblatt.png")
	check(is_equal_approx(blot.art.n7_dunkel_jetzt(), 0.0), "leer: unverändert hell")
	var n: int = await play_until(rid, func(s): return s.statues.has(cell) or s.wet.has(cell))
	check(n > 0 and blot.bound(), "Lösung saugt voll nach %d Aktionen" % n)
	check(blot.art.n7_name_jetzt() == "loeschblatt" and is_equal_approx(blot.art.n7_dunkel_jetzt(), 0.3), "vollgesogen: dasselbe Bild, 30 %% dunkler (%.2f)" % blot.art.n7_dunkel_jetzt())
	var c := Color.WHITE.darkened(blot.art.n7_dunkel_jetzt())
	check(is_equal_approx(c.r, 0.7), "gezeichnet mit Farbfaktor %.2f" % c.r)
	await undo_steps(n)
	check(is_equal_approx(blot.art.n7_dunkel_jetzt(), 0.0) and not blot.bound(), "nach Rückgängig: wieder hell")

func _rueckfall() -> void:
	print("== Rückfall bei anderer Optik ==")
	# Sand fest in Welt 1 und 3 (dort gibt es kein sand_fest.png): alte Kachel
	for look in [1, 3]:
		await open_text("n9_sand_skin%d" % look, "##########\n#S..a...E#\n##########", 2, "# skin: %d\n" % look)
		var rv := room()
		var cell: Vector2i = find_all("a")[0]
		var run = run_of("a", cell)
		var s = PR.initial_state(rv.data)
		s.filled[cell] = true
		run.refresh(s, true)
		var sp = run._spr[cell]
		check(rv.n7_welt == look and sp.n7_name_jetzt() == "sand_fest" and sp.n7_tex() != null and not sp.n7_unter,
			"skin %d: Sand fest zeigt seit N14 das gemalte sand_fest der Welt 2" % look)
	# Welt 2 selbst in einem Raum mit Optik Welt 1 (z. B. Glut gelöscht): altes Bild
	await open_text("n9_glut_skin1", "##########\n#S..g...E#\n##########", 2, "# skin: 1\n")
	if room().ember_layer != null:
		check(room().ember_layer.charred_image() == "", "skin 1: Glut gelöscht bleibt das alte Bild")
	# Tintenfass außerhalb Welt 1
	await open_text("n9_fass_skin3", "##########\n#S.i....E#\n##########", 1, "# skin: 3\n")
	var fa = room().mech_at(find_all("i")[0])._art
	fa.still(1)
	check(fa.n7_tex() == null and fa.n7_name_jetzt() == "", "skin 3: Tintenfass leer bleibt der alte Streifen")
	# Weichpapier gerissen in Welt 4 selbst mit anderer Optik: kein Bild -> alt (blass)
	await open_text("n9_weich_skin1", "##########\n#S.u....E#\n##########", 4, "# rain: 1\n# skin: 1\n")
	var wa = room().paper_at(find_all("u")[0])
	wa.art.still(3)
	check(wa.art.n7_tex() == null, "skin 1: Weichpapier bleibt der alte Streifen")
	# Presse in Welt 5-Raum mit Optik Welt 1: kein presse.png -> alter Streifen
	await open_text("n9_presse_skin1", "##########\n#S.z....E#\n##########", 5, "# skin: 1\n")
	var pa = room().paper_at(find_all("z")[0])
	check(pa.art.n7_tex() == null, "skin 1: Presse bleibt der alte Streifen")

func _run() -> void:
	await process_frame
	create_timer(600).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	prepare("view")
	N7 = load("res://scripts/puzzle/n7_stil.gd")
	PS = load("res://scripts/puzzle/puzzle_state.gd")
	MC = load("res://scripts/puzzle/mech_cell.gd")
	root.size = Vector2i(360, 800)
	await _sand()
	await _glut()
	await _fass()
	await _weich()
	await _presse()
	await _blatt()
	await _rueckfall()
	print("n9_e_view_test: %d Prüfungen, %d Fehler" % [checks, failures])
	quit(1 if failures > 0 else 0)
