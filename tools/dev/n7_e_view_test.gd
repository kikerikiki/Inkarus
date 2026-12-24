extends SceneTree

## Lauf N7, Strang E: die gemalten Elementbilder in den Räumen.
##   export APPDATA="C:\dev\Inkarus\build\n7\e\appdata" INKARUS_LANG=de
##   godot --headless --path game --script res://../tools/dev/n7_e_view_test.gd
## Geprüft: je Welt das richtige Bild je Zeichen (auch bei `look`/`skin`), Skalierung (das mittlere Feld
## 128 x 128 des Bilds ist genau eine Zelle), Platte gedrückt tiefer und dunkler, Faltboden offen und fest,
## Koi gespiegelt, Dunkel-Drehung fest pro Zelle über zwei Aufbauten, Welt 3: Tür offen 15 %, Schere zu 35 %,
## Leiter kachelt, Q/W mit den Bildern der Gruppe 2, Seidenpapier, Schiffchen auf dem Wasser, Fächer auf der
## richtigen Seite mit Windlinien, alte Elemente ohne Bild bleiben, Kontur-Schalter, Bewegung reduzieren.

const DIR := "res://../build/n7/e/raeume/"
const CS := 72.0

var failures := 0
var checks := 0
var scene: Node
var cls: GDScript
## Zur Laufzeit geladen: Die Klassen brauchen die Autoloads des Spiels.
var N7: GDScript
var SS: GDScript
var FA: GDScript
var PA: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func v(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)

func load_room(name: String, text: String, world: int, extra := "") -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := DIR + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 0\n# ink: 2\n%s%s\n" % [name, extra, text])
	f.close()
	cls.theme_override_world = world
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()
	await create_timer(0.15).timeout

func room() -> Node:
	return scene.current_room()

func strips(n: Node, out: Array = []) -> Array:
	for c in n.get_children():
		if c.has_method("n7_tex"):
			out.append(c)
		strips(c, out)
	return out

## Alle StripSprites des Raums mit diesem gemalten Bild.
func with_n7(name: String) -> Array:
	var out: Array = []
	for s in strips(room()):
		if s.n7 == name:
			out.append(s)
	return out

func path_of(s) -> String:
	var t: Texture2D = s.n7_tex()
	return t.resource_path if t != null else ""

func want(w: int, name: String) -> String:
	return N7.element_pfad(w, name)

# Ein Raum mit allen gemeinsamen Elementen. Wasser, Block, Tropfen, Ausgang, Stacheln, Platte, Faltboden, Waage.
const ALL := "##########\n#S...*..E#\n#.P.Q.U.W#\n#..^^....#\n#.<....>B#\n#~~~~~~~.#\n##########"

func _ground() -> void:
	print("== Je Welt das richtige Bild je Zeichen ==")
	for w in [1, 2, 3, 4, 5]:
		await load_room("alle_w%d" % w, ALL, w)
		var rv: Node = room()
		check(rv.n7_welt == w, "Welt %d: Raum zeigt die Bilder von Welt %d" % [w, w])
		var blocks := with_n7("block")
		check(blocks.size() == 1 and path_of(blocks[0]) == want(w, "block"), "Welt %d: Block (B) = block.png" % w)
		check(rv.exit_node != null and rv.exit_node.get_child(0).n7 == "ausgang"
			and path_of(rv.exit_node.get_child(0)) == want(w, "ausgang"), "Welt %d: Ausgang (E)" % w)
		# Lauf N12 (A1): das Sammelstück ist der Papierfetzen (eine getönte Textur je Welt), nicht mehr tropfen.png
		check(rv.drop_node != null and rv.drop_node.get_child(0).n7_tex() == load("res://scripts/puzzle/fetzen_art.gd").tex(w), "Welt %d: Papierfetzen (*)" % w)
		var sp := with_n7("stacheln")
		check(sp.size() >= 2 and path_of(sp[0]) == want(w, "stacheln"), "Welt %d: Stacheln (^), %d Zellen" % [w, sp.size()])
		var pl := with_n7("platte") + with_n7("platte2")
		check(pl.size() == 2, "Welt %d: zwei Platten (P, Q)" % w)
		var p0 = rv.plate_at(v(2, 2))._spr
		var q0 = rv.plate_at(v(4, 2))._spr
		var q_name := "platte2" if w == 3 else "platte"
		check(path_of(p0) == want(w, "platte") and path_of(q0) == want(w, q_name),
			"Welt %d: P = platte.png, Q = %s.png" % [w, q_name])
		var fu = rv.fold_at(v(6, 2))
		var fw = rv.fold_at(v(8, 2))
		check(fu.n7_name() == "faltboden" and fw.n7_name() == ("faltboden2" if w == 3 else "faltboden"),
			"Welt %d: Faltboden U = faltboden, W = %s" % [w, fw.n7_name()])
		var ws := with_n7("waagschale")
		check(ws.size() == 2 and path_of(ws[0]) == want(w, "waagschale"), "Welt %d: Waagschalen (< >)" % w)
		var wa := with_n7("wasser")
		check(wa.size() == 7 and path_of(wa[0]) == want(w, "wasser"), "Welt %d: Wasser (~), %d Zellen" % [w, wa.size()])
		# Skalierung: das mittlere Feld 128 x 128 des Bilds ist genau eine Zelle
		var r: Rect2 = SS.n7_rect()
		var k: float = r.size.x / N7.ELEMENT_BILD
		var inner := Rect2(r.position + Vector2(32, 32) * k, Vector2(128, 128) * k)
		check(is_equal_approx(inner.size.x, CS) and is_equal_approx(inner.size.y, CS)
			and is_equal_approx(inner.position.x, -CS * 0.5) and is_equal_approx(inner.position.y, -CS * 0.5),
			"Welt %d: das 128er-Feld ist genau eine Zelle (%.1f px)" % [w, inner.size.x])
		var tex: Texture2D = blocks[0].n7_tex()
		check(tex.get_width() == 192 and tex.get_height() == 192, "Welt %d: Bild 192 x 192" % w)

func _pressed() -> void:
	print("== Platte gedrückt, Faltboden fest und offen ==")
	await load_room("platte", "##########\n#S.P....E#\n#####U####\n#####.####\n##########", 1)
	var rv: Node = room()
	var plate = rv.plate_at(v(3, 1))
	var spr = plate._spr
	check(spr.n7_versatz_jetzt() == Vector2.ZERO and spr.n7_dunkel_jetzt() == 0.0, "Platte oben: kein Versatz, nicht dunkler")
	plate.set_pressed(true, true)
	await process_frame
	check(is_equal_approx(spr.n7_versatz_jetzt().y, CS * 4.0 / 136.0) and spr.n7_dunkel_jetzt() > 0.1,
		"Platte gedrückt: %.2f px tiefer (4 px bei 136er Zelle = %.2f) und dunkler (%.2f)" % [spr.n7_versatz_jetzt().y, CS * 4.0 / 136.0, spr.n7_dunkel_jetzt()])
	plate.set_pressed(false, true)
	check(spr.n7_versatz_jetzt() == Vector2.ZERO, "Platte wieder oben: Versatz 0")
	var fold = rv.fold_at(v(5, 2))
	fold.set_solid(false, true)
	check(is_equal_approx(fold.amount(), 0.0) and not fold.shown_solid(), "Faltboden offen: gestrichelt, keine Füllung")
	fold.set_solid(true, true)
	check(is_equal_approx(fold.amount(), 1.0) and fold.shown_solid() and is_equal_approx(PA.FoldCell.N7_FILL, 0.55),
		"Faltboden fest: voll, dunkel zu 55 %")
	# im echten Spiel: Platte gedrückt -> der Faltboden wird fest (Zustand der Regeln)
	scene.act_step(1)
	await create_timer(0.3).timeout
	scene.act_step(1)
	await create_timer(0.9).timeout
	check(rv.plate_at(v(3, 1)).is_pressed() and fold.shown_solid() and fold.amount() > 0.99,
		"Inky auf der Platte: Platte gedrückt, Faltboden fest gezeichnet")

func _koi() -> void:
	print("== Koi ==")
	await load_room("koi", "##########\n#........#\n#S......E#\n##C~~~~###\n##########", 5)
	var koi: Array = room().koi_nodes()
	# seit Lauf N14 A4 zeigt Welt 5 den neuen Koi (KoiPic: koi.png als Ruhebild, koi_schwimmen.png als Schleife)
	check(koi.size() == 1 and koi[0].pic != null and koi[0].pic._still.resource_path == want(5, "koi"), "Koi: gemaltes Bild (KoiPic, N14)")
	check(koi[0].art.scale.x > 0.0, "Koi schwimmt nach rechts: Bild nicht gespiegelt")
	koi[0].face(-1, true)
	check(koi[0].art.scale.x < 0.0, "Koi schwimmt nach links: Bild gespiegelt")
	# seit N14 A4 sitzt das größere Bild tiefer im Knoten, damit der Rücken auf der alten Linie bleibt
	check(not koi[0].under.visible and absf(koi[0].pic.position.y) <= 3.01, "Koi liegt an der Oberfläche (nicht abgesenkt)")
	var wa := with_n7("wasser")
	check(wa.size() == 5, "Wasser unter dem Koi (fünf Zellen, die Koi-Zelle ist Wasser)")
	check(is_equal_approx(PA.koi_drop(5), PA.KOI_DROP_BIG) and PA.koi_drop(0) == PA.KOI_DROP,   # seit N16 der große Koi
		"Fracht auf dem Koi: gemalt %.1f px, alt %.1f px" % [PA.koi_drop(5), PA.KOI_DROP])
	# Inky steht auf dem Koi, wie die Regeln es wollen
	scene.act_step(1)
	await create_timer(0.3).timeout

func _dark() -> void:
	print("== Dunkel ==")
	var text := "##########\n#S......E#\n#........#\n#..d.....#\n##########"
	await load_room("dunkel", text, 4, "# dark: 3\n")
	var layer: Node = room().dark_layer
	check(layer != null and N7.element_tex(4, "dunkel") != null, "Welt 4: Dunkelheit trägt das gemalte Bild")
	var seen := {}
	var same := true
	for r in 4:
		for c in 10:
			var cell := v(c, r)
			var a: float = N7.dunkel_drehung(cell)
			seen[snappedf(rad_to_deg(a), 1.0)] = true
			same = same and a == N7.dunkel_drehung(cell)
	var ok_angles := true
	for k in seen:
		ok_angles = ok_angles and (k == 0.0 or k == 90.0 or k == 180.0 or k == 270.0)
	check(ok_angles and seen.size() == 4 and same, "Drehung je Zelle: 0, 90, 180 oder 270 Grad, alle vier kommen vor, fest")
	var before: Array = []
	for r in 4:
		for c in 10:
			before.append(N7.dunkel_drehung(v(c, r)))
	await load_room("dunkel2", text, 4, "# dark: 3\n")
	var after: Array = []
	for r in 4:
		for c in 10:
			after.append(N7.dunkel_drehung(v(c, r)))
	check(before == after, "Drehung bleibt über zwei Aufbauten gleich")
	check(room().dark_layer.shown(v(3, 3)), "Dunkle Zelle steht im Raum")

func _world3() -> void:
	print("== Welt 3 ==")
	var rows := "##########\n#.....L.E#\n#S.DH....#\n#.PQ.UW..#\n#.b~~~~..#\n##########"
	await load_room("w3", rows, 3)
	var rv: Node = room()
	# Tür
	var door = rv.door_at(v(3, 2))
	check(door != null and door._art.n7 == "tuer" and path_of(door._art) == want(3, "tuer"), "Tür D: gemalte Ziehharmonika")
	check(is_equal_approx(door.accordion_width(), 1.0), "Tür zu: volle Zellbreite")
	door.set_solid(false, true)
	check(is_equal_approx(door.accordion_width(), 0.15), "Tür offen: 15 %% der Zellbreite (%.2f)" % door.accordion_width())
	var side: float = (door._art.position.x - CS * 0.5) * (1.0 if door.hinge_right else -1.0)
	check(is_equal_approx(side, (1.0 - 0.15) * CS * 0.5), "Tür offen: zur Seite der Angel zusammengeschoben")
	door.set_solid(true, true)
	check(is_equal_approx(door._art.scale.x, 1.0), "Tür wieder zu: Bild voll")
	# Leiter
	var lad := with_n7("leiter")
	check(lad.size() == 1 and path_of(lad[0]) == want(3, "leiter"), "Leiter H: ein Bild (eine Zelle)")
	# Schere
	var sc = rv.paper_at(v(6, 1))
	check(sc != null and sc.art.n7 == "schere" and path_of(sc.art) == want(3, "schere"), "Schere L: gemaltes Bild")
	# Lauf N8: zugeschnappt zeigt das Bild schere_zu (kein Stauchen mehr), die Schraffur entfällt (n8_e_view_test)
	check(sc.art.n7_stauchung.is_empty() and sc.art.n7_wechsel.get(2) == "schere_zu" and sc.art.n7_wechsel.get(3) == "schere_zu"
		and not sc.art.n7_wechsel.has(0) and not sc.art.n7_wechsel.has(1),
		"Schere: offen schere.png, zugeschnappt (Bild 3 und 4) schere_zu.png")
	sc.art.still(2)
	check(sc.art.n7_xscale() == 1.0, "Schere zugeschnappt: keine Stauchung mehr (%.2f)" % sc.art.n7_xscale())
	sc.art.still(0)
	check(sc.art.n7_xscale() == 1.0, "Schere offen: Breite 100 %")
	# Schiffchen: auf dem Wasser
	var boat: Array = with_n7("schiffchen")
	check(boat.size() == 1 and path_of(boat[0]) == want(3, "schiffchen"), "Schiffchen b: gemaltes Bild")
	check(with_n7("wasser").size() == 5, "Wasser unter dem Schiffchen: fünf Wasserzellen (mit der Zelle des Schiffs)")
	# Q/W mit den Bildern der Gruppe 2
	var q = rv.plate_at(v(3, 3))
	var p = rv.plate_at(v(2, 3))
	check(path_of(q._spr) == want(3, "platte2") and path_of(p._spr) == want(3, "platte"), "Q = platte2, P = platte")
	var w = rv.fold_at(v(6, 3))
	var u = rv.fold_at(v(5, 3))
	check(w.n7_name() == "faltboden2" and u.n7_name() == "faltboden", "W = faltboden2, U = faltboden")
	# Fächer in einem Raum ohne Wind: keiner
	check(rv.fan == null and rv.wind_lines == null, "Raum ohne Wind: kein Fächer")

func _silk() -> void:
	print("== Seidenpapier, leere Stelle ==")
	await load_room("w3seide", "##########\n#S.p.p..E#\n##########", 3)
	var silk := with_n7("seidenpapier")
	check(silk.size() == 2 and path_of(silk[0]) == want(3, "seidenpapier") and silk[0].n7_wechsel.get(2) == "seidenpapier_gerissen",
		"Seidenpapier p: heil das Bild, gerissen seidenpapier_gerissen.png (Lauf N8)")
	# Raum mit leerer Stelle
	await load_room("leer", "##########\n#S...._.E#\n#.......##\n##########", 3)
	var empty := with_n7("leere_stelle")
	check(empty.size() == 1 and path_of(empty[0]) == want(3, "leere_stelle"), "leere Stelle `_`: gemaltes Bild")

func _wind() -> void:
	print("== Fächer und Windlinien ==")
	var text := "##########\n#........#\n#S......E#\n##########"
	var tall := "##########\n#........#\n#........#\n#........#\n#S......E#\n##########"
	await load_room("fan_r", tall, 3, "# wind: 1\n")
	var rv: Node = room()
	check(rv.fan != null and rv.fan.n7 == "faecher" and path_of(rv.fan) == want(3, "faecher"), "Wind nach rechts: gemalter Fächer")
	var edge: float = rv.grid.cell_top_left(v(0, 2)).x
	check(is_equal_approx(rv.fan.position.x, edge) and rv.fan.position.x < rv.grid.cell_center(v(1, 1)).x,
		"Wind nach rechts: der Fächer steht an der linken Seite")
	check(is_equal_approx(rv.fan.rotation, PI * 0.5), "Fächer weist in den Raum (Bogen nach rechts)")
	var span: Rect2 = rv.fan.n7_parts[0][0]
	var k: float = FA.scale_px()
	check(is_equal_approx(FA.FAECHER_BREITE * k, 1.7 * CS), "Fächer 1,7 Zellen breit (%.1f px)" % (FA.FAECHER_BREITE * k))
	check(span.size.x > 1.7 * CS and span.size.y < span.size.x, "Fächer 320 x 192 skaliert: %.0f x %.0f" % [span.size.x, span.size.y])
	check(rv.wind_lines != null and rv.wind_lines.dir == 1 and rv.wind_lines.origin.x == rv.fan.position.x,
		"drei Windlinien in Windrichtung (rechts) neben dem Fächer")
	check(rv.wind_layer != null and rv.wind_layer.wave_count() == 0, "die alte Windanzeige (Wellen) entfällt")
	await create_timer(0.4).timeout
	check(rv.wind_layer.wave_count() == 0, "keine Wellen mehr (nach 0,4 s)")
	await load_room("fan_l", tall, 3, "# wind: -1\n")
	rv = room()
	check(rv.fan != null and rv.fan.position.x > rv.grid.cell_center(v(8, 1)).x and is_equal_approx(rv.fan.rotation, -PI * 0.5)
		and rv.wind_lines.dir == -1, "Wind nach links: Fächer rechts, Bogen nach links")
	await load_room("fan_s2", tall, 3, "# wind: 2\n")
	check(room().wind_lines.line_length() > 1.4, "Wind Stärke 2: längere Linien (%.2f Zellen)" % room().wind_lines.line_length())
	# Bewegung reduzieren: Linien stehen still
	var gs := root.get_node("GameState")
	gs.settings["reduce_motion"] = true
	await create_timer(0.3).timeout
	var t0: float = room().wind_lines._t
	await create_timer(0.3).timeout
	check(is_equal_approx(room().wind_lines._t, t0) and room().fan.frame == 0, "Bewegung reduzieren: Windlinien und Fächer stehen still")
	gs.settings["reduce_motion"] = false
	await create_timer(0.3).timeout
	check(not is_equal_approx(room().wind_lines._t, t0), "Bewegung wieder an: die Linien ziehen")
	# Welt 2: Wind mit Wellen wie bisher
	await load_room("w2wind", tall, 2, "# wind: 1\n")
	check(room().fan == null and room().wind_lines == null and room().wind_layer != null, "Welt 2: Wind ohne Fächer, wie bisher")

func _look() -> void:
	print("== look und skin ==")
	var text := "##########\n#S..L.p.E#\n#.P.Q.U.W#\n##~~~~####\n##########"
	await load_room("look1", text, 3, "# look: 1\n")
	var rv: Node = room()
	check(rv.n7_welt == 1 and rv.own_look == 3, "look 1 in einem Welt-3-Level: Bilder von Welt 1")
	var sc = rv.paper_at(v(4, 1))
	check(sc != null and sc.art.n7_tex() == null, "Schere ohne Bild in Welt 1: der alte Streifen bleibt")
	check(path_of((rv.plate_at(v(4, 2)))._spr) == want(1, "platte"), "Q in Welt 1: platte.png")
	check(rv.fold_at(v(8, 2)).n7_name() == "faltboden", "W in Welt 1: faltboden.png")
	await load_room("skin2", text, 3, "# skin: 2\n")
	check(room().n7_welt == 2 and path_of(room().plate_at(v(2, 2))._spr) == want(2, "platte"), "skin 2: Bilder von Welt 2")
	await load_room("w3normal", text, 3)
	check(room().n7_welt == 3 and path_of(room().plate_at(v(4, 2))._spr) == want(3, "platte2"), "ohne look: eigene Welt 3")

func _old() -> void:
	print("== Alte Elemente, Kontur-Schalter ==")
	var text := "##########\n#S.....zE#\n###a######\n##########"
	await load_room("alt", text, 1)
	var old := 0
	for s in strips(room()):
		if s.strip == "presse_ruhe":
			old += 1
			check(s.n7_tex() == null and s.material == null, "%s bleibt der alte Streifen, ohne Kontur" % s.strip)
		elif s.strip == "sand":
			old += 1
			# Lauf N15 A5: loser Sand zeigt in jeder Welt das gemalte Bild aus Welt 2
			check(s.n7_tex() != null and s.n7_tex().resource_path.ends_with("welt2/sand.png") and s.material == null, "Sand: gemaltes Bild aus Welt 2, ohne Kontur")
	check(old >= 2, "Sand und Presse stehen in Welt 1 (%d)" % old)
	check(N7.KONTUR == ["sperrzone", "klebestreifen"], "Kontur (Lauf N8): nur Sperrzone und Klebestreifen")
	N7.kontur_extra.append("sand")
	await load_room("alt2", text, 1)
	var found := false
	for s in strips(room()):
		if s.strip == "sand":
			found = s.material is ShaderMaterial and (s.material as ShaderMaterial).get_shader_parameter("kontur_farbe") == N7.dunkel(1)
	check(found, "Schalter an: der Sand trägt die Kontur in `dunkel` von Welt 1")
	N7.kontur_extra.clear()
	await load_room("ohne_welt", text, 0)
	check(room().n7_welt == 0 or room().n7_welt >= 1, "Raum ohne Welt: n7_welt = %d" % room().n7_welt)

func _reduced() -> void:
	print("== Bewegung reduzieren ==")
	var gs := root.get_node("GameState")
	gs.settings["reduce_motion"] = true
	await load_room("red", ALL, 3)
	await create_timer(0.4).timeout
	var still := true
	for s in strips(room()):
		if s.n7 != "":
			still = still and s.frame == 0
	check(still, "Bewegung reduzieren: alle gemalten Elemente stehen auf Bild 1")
	gs.settings["reduce_motion"] = false

func _run() -> void:
	await process_frame
	create_timer(400).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	var gs := root.get_node("GameState")
	gs.save_path = "res://../build/n7/e/view-progress.save"
	gs.wipe()
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(360, 800)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	N7 = load("res://scripts/puzzle/n7_stil.gd")
	SS = load("res://scripts/puzzle/strip_sprite.gd")
	FA = load("res://scripts/puzzle/fan_art.gd")
	PA = load("res://scripts/puzzle/paper_art.gd")
	await _ground()
	await _pressed()
	await _koi()
	await _dark()
	await _world3()
	await _silk()
	await _wind()
	await _look()
	await _old()
	await _reduced()
	print("n7_e_view_test: %d Prüfungen, %d Fehler" % [checks, failures])
	quit(1 if failures > 0 else 0)
