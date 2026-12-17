extends SceneTree

## Lauf N8, Strang E: die restlichen Elemente als gemalte Bilder.
##   export APPDATA="C:\dev\Inkarus\build\n8\e\appdata" INKARUS_LANG=de
##   godot --headless --path game --script res://../tools/dev/n8_e_view_test.gd
## Geprüft: je Zeichen und Welt das richtige Bild (auch bei `look`/`skin`, Welt 3 behält Tür und Leiter),
## Tür offen 25 %, Pinselpunkt w gespiegelt und n um -90 Grad, Bambus (oberstes Stück = Spitze), Rift dreht
## (und steht bei reduzierter Bewegung), Brocken dreht beim Rollen, Tintenfresser gespiegelt, Wolke drei Zellen
## breit mittig, Seidenpapier gerissen, Schere offen/zu, Warnschein unter der Schere (pulsiert 0,45 bis 1,0,
## keine Schraffur), Kontur an Sperrzone und Klebestreifen, Rückfall auf die alten Bilder.

const DIR := "res://../build/n8/e/raeume/"
const CS := 72.0

var failures := 0
var checks := 0
var scene: Node
var cls: GDScript
var N7: GDScript
var PA: GDScript
var PR: GDScript
var PS: GDScript
var EA: GDScript

# Je Welt ein Raum mit allen neuen Zeichen der Welt.
const W1 := "##########\n#S.i.N..E#\n#.D.F.H..#\n#.R....R.#\n#..k.x..o#\n##########"
const W2 := "##########\n#S.D.F.HE#\n#.g.a..O.#\n#...%....#\n##########"
const W3 := "##########\n#S.p.pp.E#\n#.L..D.F.#\n#.H......#\n##########"
const W4 := "##########\n#K.I.u.vE#\n#S.D.F.H.#\n##########"
const W5 := "##########\n#S.l.z..E#\n#.e.w.n..#\n#Y.D.F.H.#\n##########"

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

func sprite_at(cell: Vector2i, name: String):
	var best = null
	var d := 1e9
	for s in with_n7(name):
		var dist: float = (s.get_global_position() - room().get_global_transform() * room().grid.cell_center(cell)).length()
		if dist < d:
			d = dist
			best = s
	return best

func _all_worlds() -> void:
	print("== Je Welt das richtige Bild je Zeichen ==")
	var rooms := {1: W1, 2: W2, 4: W4, 5: W5}
	var names := {
		1: {"x": "radiergummi", "o": "platzierungspunkt", "i": "tintenfass", "R": "rift", "N": "sticky_note",
			"H": "leiter"},
		2: {"a": "sand", "H": "leiter"},
		4: {"I": "stopper", "H": "leiter"},
		5: {"l": "lampe", "z": "presse", "H": "leiter"},
	}
	for w in [1, 2, 4, 5]:
		await load_room("n8_w%d" % w, rooms[w], w, "# rain: 1\n" if w == 4 else "")
		var rv: Node = room()
		check(rv.n7_welt == w, "Welt %d: Raum zeigt die Bilder von Welt %d" % [w, w])
		var tex_ok := true
		for ch: String in names[w]:
			var nm: String = names[w][ch]
			var found := with_n7(nm)
			var good := found.size() >= 1 and path_of(found[0]) == want(w, nm)
			tex_ok = tex_ok and good
			check(good, "Welt %d: %s = %s.png (%d Stück)" % [w, ch, nm, found.size()])
		# Türen: D = tuer, F = tuer2
		var dcell := _find(rv, "D")
		var fcell := _find(rv, "F")
		var door = rv.door_at(dcell)
		var door2 = rv.door_at(fcell)
		check(door != null and door._art.n7 == "tuer" and path_of(door._art) == want(w, "tuer"), "Welt %d: Tür D = tuer.png (Raute)" % w)
		check(door2 != null and door2._art.n7 == "tuer2" and path_of(door2._art) == want(w, "tuer2"), "Welt %d: Tür F = tuer2.png (Ring)" % w)
		check(is_equal_approx(door._art.modulate.a, 1.0) and door._art.scale.x == 1.0, "Welt %d: Tür zu: volle Deckkraft, nicht gestaucht" % w)
		door.set_solid(false, true)
		door2.set_solid(false, true)
		check(is_equal_approx(door._art.modulate.a, 0.25) and is_equal_approx(door2._art.modulate.a, 0.25) and door._art.scale.x == 1.0,
			"Welt %d: Tür offen: dasselbe Bild mit 25 %% Deckkraft (%.2f)" % [w, door._art.modulate.a])
		door.set_solid(true, true)
		check(is_equal_approx(door._art.modulate.a, 1.0), "Welt %d: Tür wieder zu: 100 %%" % w)
		# Leiter kachelt senkrecht: eine Zelle = ein Bild
		var lad := with_n7("leiter")
		check(lad.size() == 1 and path_of(lad[0]) == want(w, "leiter"), "Welt %d: Leiter H = leiter.png (kachelt, eine Zelle = ein Bild)" % w)

func _find(rv: Node, ch: String) -> Vector2i:
	for r in rv.data.rows:
		for c in rv.data.cols:
			if rv.data.at(v(c, r)) == ch:
				return v(c, r)
	return v(-1, -1)

func _world1() -> void:
	print("== Welt 1: Tintenfass, Rift, Haftnotiz, Tintenfresser, Radiergummi, Platzierungspunkt ==")
	await load_room("n8_w1b", W1, 1)
	var rv: Node = room()
	var fass = rv.mech_at(_find(rv, "i"))._art
	check(fass.n7_name_jetzt() == "tintenfass", "Tintenfass i: Bild tintenfass")
	fass.still(1)
	check(fass.n7_name_jetzt() == "tintenfass_leer", "Tintenfass eingesammelt (Bild 2): seit N9 das gemalte leere Glas")
	# Rift: beide Zellen dasselbe Bild, dreht, in die Gegenrichtung
	var rifts := with_n7("rift")
	check(rifts.size() == 2, "Rift R: beide Zellen mit dem Bild (%d)" % rifts.size())
	check(is_equal_approx(rifts[0].n7_spin, TAU / 6.0), "Rift dreht eine Umdrehung in 6 s (%.3f rad/s)" % rifts[0].n7_spin)
	await create_timer(0.5).timeout
	var a0: float = rifts[0].rotation
	var a1: float = rifts[1].rotation
	check(absf(a0) > 0.1 and absf(a1) > 0.1, "Rift dreht sich (%.2f, %.2f rad)" % [a0, a1])
	check(signf(sin(a0)) != signf(sin(a1)) or is_equal_approx(a0, TAU - a1) or absf(a0 + a1 - TAU) < 0.05,
		"die beiden Rifts drehen gegenläufig (%.2f / %.2f)" % [a0, a1])
	var gs := root.get_node("GameState")
	gs.settings["reduce_motion"] = true
	await create_timer(0.3).timeout
	check(rifts[0].rotation == 0.0 and rifts[1].rotation == 0.0, "Bewegung reduzieren: der Rift steht")
	gs.settings["reduce_motion"] = false
	# Haftnotiz
	var note = rv.mech_at(_find(rv, "N"))._art
	check(note.n7_name_jetzt() == "sticky_note" and note.n7_alpha.has(2) and note.n7_alpha.has(3), "Haftnotiz N: Bild, fällt mit Ausblenden")
	# Radiergummi, Platzierungspunkt
	check(with_n7("radiergummi").size() == 1 and with_n7("platzierungspunkt").size() == 1, "Radiergummi x und Platzierungspunkt o: gemalt")
	# Tintenfresser, gespiegelt nach Laufrichtung
	await create_timer(0.2).timeout
	var eaters: Array = rv._eater_nodes
	check(eaters.size() == 1, "ein Tintenfresser k im Raum")
	var er: Node2D = eaters[0]
	check(er.get_child(0).has_method("n7_tex") and er.get_child(0).n7 == "tintenfresser" and path_of(er.get_child(0)) == want(1, "tintenfresser"),
		"Tintenfresser: gemaltes Bild (nicht der große im Hintergrund)")
	var st = scene.state
	var dir0: int = int(st.eaters[0][1])
	check(signf(er.scale.x) == float(dir0), "Tintenfresser schaut in Laufrichtung (%d)" % dir0)
	st.eaters[0][1] = -dir0
	rv.sync_objects(st, false)
	check(signf(er.scale.x) == float(-dir0), "Laufrichtung gedreht: Bild gespiegelt")
	st.eaters[0][1] = dir0
	rv.sync_objects(st, false)

func _world2() -> void:
	print("== Welt 2: Sand, Brocken, rissige Wand, Glut ==")
	await load_room("n8_w2b", W2, 2)
	var rv: Node = room()
	var run = null
	for r in rv._runs:
		if r.kind == "a":
			run = r
	check(run != null and run._spr.values()[0].n7 == "sand" and path_of(run._spr.values()[0]) == want(2, "sand"), "Sand a: gemaltes Bild")
	var spr = run._spr.values()[0]
	check(not spr.n7_unter, "Sand leer: nur das Bild")
	var s = PR.initial_state(rv.data)
	s.filled[_find(rv, "a")] = true
	run.refresh(s, true)
	check(not spr.n7_unter and spr.n7 == "sand_fest" and spr.strip == "sand_fest" and path_of(spr) == want(2, "sand_fest"),
		"Sand fest (Tinte): seit N9 das gemalte sand_fest.png, nichts darüber")
	run.refresh(PR.initial_state(rv.data), true)
	check(not spr.n7_unter and spr.n7 == "sand" and spr.strip == "sand", "Sand wieder leer")
	# Brocken: Bild, Drehung beim Rollen
	var rock: Node2D = rv._make_object_node("o")
	rv.add_child(rock)
	var rs = rock.get_child(0)
	check(rs.n7 == "brocken" and path_of(rs) == want(2, "brocken"), "Brocken O: gemaltes Bild")
	rv._roll(rock, 2, 4)
	await create_timer(0.45).timeout
	var want_rot := 2.0 * TAU / 2.7
	check(absf(rs.rotation - want_rot) < 0.01, "Brocken rollt 2 Zellen nach rechts: dreht um %.2f rad (%.2f)" % [want_rot, rs.rotation])
	var r0: float = rs.rotation
	rv._roll(rock, 4, 3)
	await create_timer(0.45).timeout
	check(absf(rs.rotation - (r0 - TAU / 2.7)) < 0.01, "Brocken rollt eine Zelle nach links: dreht zurück")
	rock.queue_free()
	# rissige Wand
	var cell := _find(rv, "%")
	check(rv.ember_layer != null and rv.ember_layer.shown(cell) == EA.CRACK and N7.element_tex(2, "rissige_wand") != null,
		"Rissige Wand %: steht als heile Wand, Bild rissige_wand.png vorhanden")
	# Glut
	var glut := with_n7("glut")
	check(glut.size() == 1 and path_of(glut[0]) == want(2, "glut"), "Glut g: gemaltes Bild")
	check(glut[0].strip == "glut_ruhig" or glut[0].strip == "glut_lodert", "Glut: Streifen läuft weiter (%s)" % glut[0].strip)
	rv.ember_layer.eat([], [[v(5, 2), v(4, 2)]], null)
	var eating = rv.ember_layer._eating.get(v(5, 2))
	check(eating != null and eating.n7_wisch and eating.n7 == "glut", "Glut frisst: das Bild wächst von der Seite in die Zelle")
	check(is_equal_approx(eating.scale.x, 1.0), "Glut frisst von links: nicht gespiegelt")
	await create_timer(0.7).timeout

func _world3() -> void:
	print("== Welt 3: Seidenpapier, Schere, Tür und Leiter bleiben ==")
	await load_room("n8_w3", W3, 3)
	var rv: Node = room()
	# Tür und Leiter bleiben wie in N7
	var door = rv.door_at(_find(rv, "D"))
	var door2 = rv.door_at(_find(rv, "F"))
	check(door._art.n7 == "tuer" and path_of(door._art) == want(3, "tuer") and door2._art.n7 == "tuer" and not door._n8 and not door2._n8,
		"Welt 3: Tür D und F bleiben die Ziehharmonika")
	door.set_solid(false, true)
	check(is_equal_approx(door.accordion_width(), 0.15) and is_equal_approx(door._art.modulate.a, 1.0), "Welt 3: Tür offen = 15 % Breite, volle Deckkraft")
	var lad := with_n7("leiter")
	check(lad.size() == 1 and path_of(lad[0]) == want(3, "leiter"), "Welt 3: Leiter bleibt die von Welt 3")
	# Seidenpapier
	var silk := with_n7("seidenpapier")
	check(silk.size() == 3, "Seidenpapier p: drei Zellen mit dem Bild")
	var cell := v(5, 1)
	var run = null
	for r in rv._runs:
		if r.kind == "p" and r.cells.has(cell):
			run = r
	check(run != null and silk[0].n7_name_jetzt() == "seidenpapier" and path_of(silk[0]) == want(3, "seidenpapier"), "Seidenpapier heil: seidenpapier.png")
	var s = PR.initial_state(rv.data)
	s.used[PS.used_key(cell, "p")] = true
	run.refresh(s, true)
	var spr = run._spr[cell]
	check(spr.n7_name_jetzt() == "seidenpapier_gerissen" and path_of(spr) != "", "Seidenpapier gerissen: seidenpapier_gerissen.png statt Rest")
	check(run._spr[run.cells[1]].n7_name_jetzt() == "seidenpapier", "Die Nachbarzelle bleibt heil")
	run.refresh(PR.initial_state(rv.data), true)
	check(spr.n7_name_jetzt() == "seidenpapier", "Zurückgesetzt: wieder heil")
	# das Reißen im Spiel: der Ablauf bleibt (3 Bilder zu 12/s), am Ende das gerissene Bild
	run.refresh(s, false)
	check(spr.is_playing_once() and spr.n7_name_jetzt() == "seidenpapier_gerissen", "Reißen spielt wie bisher (Streifen), gezeigt wird das gerissene Bild")
	await create_timer(0.5).timeout
	check(not spr.is_playing_once() and spr.n7_name_jetzt() == "seidenpapier_gerissen", "Nach dem Reißen bleibt das gerissene Bild stehen")
	# Schere
	var sc = rv.paper_at(_find(rv, "L"))
	check(sc != null and sc.art.n7_name_jetzt() == "schere" and path_of(sc.art) == want(3, "schere"), "Schere offen: schere.png")
	sc.art.still(2)
	check(sc.art.n7_name_jetzt() == "schere_zu", "Schere zugeschnappt (Bild 3): schere_zu.png")
	sc.art.still(3)
	check(sc.art.n7_name_jetzt() == "schere_zu", "Schere zugeschnappt (Bild 4): schere_zu.png")
	check(sc.art.n7_stauchung.is_empty() and sc.art.n7_xscale() == 1.0, "Schere: keine Stauchung mehr")
	sc.art.still(0)
	check(sc.art.n7_name_jetzt() == "schere", "Schere wieder offen")
	var glow: Sprite2D = sc.glow_node()
	check(glow != null and glow.texture.resource_path == want(3, "schere_warnung"), "Warnschein: schere_warnung.png")
	check(glow.get_parent() == sc.art and glow.show_behind_parent, "Warnschein liegt unter der Schere")
	sc._set_warn(false, true)
	check(not glow.visible and sc.glow_alpha() == 0.0, "Ohne Warnung: kein Schein")
	sc._set_warn(true, true)
	check(glow.visible and sc.warns(), "Warnung: Schein da")
	# Pulsieren: eine Periode lang abtasten
	var lo := 9.0
	var hi := -9.0
	var t0 := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) < 1900.0:
		await process_frame
		var a: float = sc.glow_alpha()
		lo = minf(lo, a)
		hi = maxf(hi, a)
	check(lo >= 0.45 - 0.01 and hi <= 1.0 + 0.01, "Schein pulsiert nur im Bereich 0,45 bis 1,0 (%.2f bis %.2f)" % [lo, hi])
	check(lo < 0.6 and hi > 0.85, "Schein pulsiert wirklich (%.2f bis %.2f in 1,9 s)" % [lo, hi])
	check(is_equal_approx(sc.GLOW_PERIOD, 0.8), "Periode 0,8 s")
	# keine Schraffur mehr
	check(sc._glow != null, "Schere in Welt 3: gemalter Warnschein statt roter Schraffur (keine strike_zone)")
	# Bewegung reduzieren: still, fester Wert
	var gs := root.get_node("GameState")
	gs.settings["reduce_motion"] = true
	await create_timer(0.2).timeout
	var f0: float = sc.glow_alpha()
	await create_timer(0.3).timeout
	check(is_equal_approx(sc.glow_alpha(), f0) and is_equal_approx(f0, 0.8), "Bewegung reduzieren: Schein still, fest %.2f" % f0)
	gs.settings["reduce_motion"] = false

func _world4() -> void:
	print("== Welt 4: Wolke, Stopper, Weichpapier, Löschblatt ==")
	await load_room("n8_w4b", W4, 4, "# rain: 1\n")
	var rv: Node = room()
	var cloud = rv.rain_layer.cloud if rv.rain_layer != null else null
	if cloud == null:
		for s in strips(rv):
			if s.strip == "wolke":
				cloud = s
	check(cloud != null and cloud.n7 == "wolke" and path_of(cloud) == want(4, "wolke"), "Wolke K: gemaltes Bild")
	var tex: Texture2D = cloud.n7_tex()
	check(tex.get_width() == 448 and tex.get_height() == 192, "Wolkenbild 448 x 192")
	var r: Rect2 = cloud.n7_parts[0][0]
	check(is_equal_approx(r.size.x, 3.5 * CS) and is_equal_approx(r.size.y, 1.5 * CS), "Wolke drei Zellen plus je 32 px Rand breit (%.1f px)" % r.size.x)
	check(is_equal_approx(r.position.x + r.size.x * 0.5, 0.0) and is_equal_approx(r.position.y + r.size.y * 0.5, 0.0),
		"Wolke: Mitte des Bildes über der Wolkenzelle")
	check(is_equal_approx(r.size.x - 3.0 * CS, 2.0 * 32.0 * CS / 128.0), "Rand je Seite 32 px (bei 128er Zelle)")
	var st = with_n7("stopper")
	check(st.size() == 1 and path_of(st[0]) == want(4, "stopper"), "Stopper I: gemaltes Bild")
	var soft = rv.paper_at(_find(rv, "u"))
	check(soft.art.n7_name_jetzt() == "weichpapier" and path_of(soft.art) == want(4, "weichpapier"), "Weichpapier u heil: gemalt")
	soft.art.still(1)
	check(soft.art.n7_name_jetzt() == "weichpapier", "Weichpapier belastet: gemalt")
	soft.art.still(3)
	check(soft.art.n7_name_jetzt() == "weichpapier_gerissen", "Weichpapier gerissen: seit N9 das gemalte Bild")
	soft.art.still(0)
	var blot = rv.paper_at(_find(rv, "v"))
	check(blot.art.n7_name_jetzt() == "loeschblatt" and path_of(blot.art) == want(4, "loeschblatt"), "Löschblatt v: gemalt")
	blot.art.still(0)
	var d0: float = blot.art.n7_dunkel_jetzt()
	blot.art.still(2)
	check(d0 == 0.0 and blot.art.n7_dunkel_jetzt() > 0.1, "Löschblatt vollgesogen: dunkler (%.2f)" % blot.art.n7_dunkel_jetzt())
	blot.art.still(0)

func _world5() -> void:
	print("== Welt 5: Lampe, Presse, Pinselpunkte, Bambus ==")
	await load_room("n8_w5b", W5, 5)
	var rv: Node = room()
	var e = rv.paper_at(_find(rv, "e")).art
	var w = rv.paper_at(_find(rv, "w")).art
	var n = rv.paper_at(_find(rv, "n")).art
	check(e.n7 == "pinselpunkt" and w.n7 == "pinselpunkt" and n.n7 == "pinselpunkt" and path_of(e) == want(5, "pinselpunkt"), "Pinselpunkte e, w, n: ein Bild")
	check(e.scale.x == 1.0 and e.rotation == 0.0, "e: Bild nach rechts, unverändert")
	check(w.scale.x == -1.0 and w.rotation == 0.0, "w: waagrecht gespiegelt")
	check(is_equal_approx(n.rotation, -PI * 0.5) and n.scale.x == 1.0, "n: um -90 Grad gedreht (%.1f Grad)" % rad_to_deg(n.rotation))
	var dim = rv.paper_at(_find(rv, "e"))
	var s = PR.initial_state(rv.data)
	s.statues[_find(rv, "e")] = true
	dim.refresh(s, true)
	check(is_equal_approx(dim.art.modulate.a, 0.4), "Pinselpunkt blass, solange ein Echo darauf steht")
	var seal = rv.paper_at(_find(rv, "z"))
	check(seal.art.n7 == "presse" and path_of(seal.art) == want(5, "presse") and seal.art.n7_name_jetzt() in ["presse", "presse_oben"],
		"Presse z (Siegel): gemalt (seit N9 oben = presse_oben)")
	seal.art.swap("siegel_ruhe")
	seal.art.still(0)
	check(seal.art.n7_name_jetzt() == "presse_oben" and seal.art.n7_dy.get("siegel_ruhe:0", 0.0) == 0.0,
		"Presse oben: das Bild presse_oben, nicht mehr angehoben")
	seal.art.swap("siegel_schlag")
	seal.art.still(4)
	check(seal.art.n7_name_jetzt() == "presse", "Presse beim Aufschlag unten: presse.png")
	var lamp = rv.mech_at(_find(rv, "l"))
	check(lamp._art.n7_name_jetzt() == "lampe" and path_of(lamp._art) == want(5, "lampe"), "Lampe l: gemalt")
	check(lamp._extra != null and lamp._extra.strip == "lichtkegel", "Lichtkegel der Lampe bleibt")
	# Bambus
	var bam = rv.paper_at(_find(rv, "Y"))
	check(bam.n8_pieces() == PackedStringArray(["bambus_spitze"]), "Bambus Höhe 0: nur die Spitze")
	bam._set_shown(2.0)
	check(bam.n8_pieces() == PackedStringArray(["bambus_stamm", "bambus_stamm", "bambus_spitze"]), "Bambus Höhe 2: zwei Stämme, zuoberst die Spitze")
	bam._set_shown(0.0)
	check(N7.element_tex(5, "bambus_stamm") != null and N7.element_tex(5, "bambus_spitze") != null, "Bambusbilder geladen")
	# Leiter
	check(with_n7("leiter").size() == 1, "Welt 5: Leiter H gemalt")

func _look_and_fallback() -> void:
	print("== look, skin, Rückfall ==")
	# Welt-3-Level mit Optik Welt 1: Tür neu, Schere alt
	await load_room("n8_look1", W3, 3, "# look: 1\n")
	var rv: Node = room()
	check(rv.n7_welt == 1, "look 1: Bilder von Welt 1")
	var door = rv.door_at(_find(rv, "D"))
	check(door._n8 and door._art.n7 == "tuer" and path_of(door._art) == want(1, "tuer"), "look 1: Tür D = tuer.png von Welt 1 (keine Ziehharmonika)")
	var door2 = rv.door_at(_find(rv, "F"))
	check(door2._art.n7 == "tuer2" and path_of(door2._art) == want(1, "tuer2"), "look 1: Tür F = tuer2.png von Welt 1")
	var sc = rv.paper_at(_find(rv, "L"))
	check(sc.art.n7_tex() == null and sc.glow_node() == null, "look 1: Schere ohne Bild in Welt 1 bleibt der alte Streifen mit Schraffur")
	check(with_n7("seidenpapier").is_empty() or with_n7("seidenpapier")[0].n7_tex() == null, "look 1: Seidenpapier ohne Bild in Welt 1: alt")
	# Welt-1-Level mit Optik Welt 3: Tür bleibt Ziehharmonika, Leiter von Welt 3, Rift hat kein Bild
	await load_room("n8_skin3", W1, 1, "# skin: 3\n")
	rv = room()
	check(rv.n7_welt == 3, "skin 3: Bilder von Welt 3")
	var d3 = rv.door_at(_find(rv, "D"))
	check(not d3._n8 and d3._art.n7 == "tuer" and path_of(d3._art) == want(3, "tuer"), "skin 3: Tür D bleibt die Ziehharmonika")
	check(with_n7("leiter").size() == 1 and path_of(with_n7("leiter")[0]) == want(3, "leiter"), "skin 3: Leiter von Welt 3")
	var rifts: Array = []
	for s in strips(rv):
		if s.strip == "rift":
			rifts.append(s)
	check(rifts.size() == 2 and rifts[0].n7_tex() == null, "skin 3: Rift ohne Bild in Welt 3: alter Streifen")
	check(rv.mech_at(_find(rv, "i"))._art.n7_tex() == null, "skin 3: Tintenfass ohne Bild in Welt 3: alt")
	# Welt-2-Optik für einen Raum mit Tür: Welt 2
	await load_room("n8_skin2", W1, 1, "# skin: 2\n")
	check(room().n7_welt == 2 and path_of(room().door_at(_find(room(), "D"))._art) == want(2, "tuer"), "skin 2: Tür von Welt 2")

func _kontur() -> void:
	print("== Kontur Sperrzone und Klebestreifen ==")
	await load_room("n8_kontur", "##########\n#S.f.t..E#\n##########", 1)
	var rv: Node = room()
	await create_timer(0.2).timeout
	var f = rv.mech_at(_find(rv, "f"))
	var t = rv.mech_at(_find(rv, "t"))
	check(N7.kontur_an("sperrzone") and N7.kontur_an("klebestreifen") and not N7.kontur_an("sand"), "KONTUR: Sperrzone und Klebestreifen")
	check(f.kontur_gezeichnet and t.kontur_gezeichnet, "Sperrzone f und Klebestreifen t zeichnen die 2-px-Kontur")
	check(is_equal_approx(N7.px(N7.KONTUR_PX), 2.0 * CS / 136.0), "Kontur 2 px bei 136er Zelle = %.2f px im Spiel" % N7.px(N7.KONTUR_PX))
	await load_room("n8_nokontur", "##########\n#S.f.t..E#\n##########", 0)
	check(not room().mech_at(_find(room(), "f")).kontur_gezeichnet, "Raum ohne Welt: keine Kontur")

func _reduced() -> void:
	print("== Bewegung reduzieren ==")
	var gs := root.get_node("GameState")
	gs.settings["reduce_motion"] = true
	await load_room("n8_red", W1, 1)
	await create_timer(0.4).timeout
	var still := true
	for s in strips(room()):
		if s.n7 != "":
			still = still and s.frame == 0 and s.rotation == 0.0
	check(still, "Bewegung reduzieren: alle gemalten Elemente stehen (Bild 1, nicht gedreht)")
	gs.settings["reduce_motion"] = false

func _run() -> void:
	await process_frame
	create_timer(500).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	var gs := root.get_node("GameState")
	gs.save_path = "res://../build/n8/e/view-progress.save"
	gs.wipe()
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(360, 800)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	N7 = load("res://scripts/puzzle/n7_stil.gd")
	PA = load("res://scripts/puzzle/paper_art.gd")
	PR = load("res://scripts/puzzle/puzzle_rules.gd")
	PS = load("res://scripts/puzzle/puzzle_state.gd")
	EA = load("res://scripts/puzzle/ember_art.gd")
	await _all_worlds()
	await _world1()
	await _world2()
	await _world3()
	await _world4()
	await _world5()
	await _look_and_fallback()
	await _kontur()
	await _reduced()
	print("n8_e_view_test: %d Prüfungen, %d Fehler" % [checks, failures])
	quit(1 if failures > 0 else 0)
