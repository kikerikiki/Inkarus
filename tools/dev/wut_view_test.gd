extends SceneTree
## Lauf T3, Teil B: die Darstellung von Welt 2 „Wüste“ als Wut.
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"   (immer davor)
##   godot --headless --fixed-fps 60 --path game --script res://../tools/dev/wut_view_test.gd
## Geprüft:
##   - Streifen glut_* und verbrannt mit den Werten der meta.json
##   - Glut ruhig/lodert folgt dem Takt (ember_eats_next), die Warnung an den
##     Zellen, die sie als Nächstes nimmt; `ember` zeichnet Fressen und
##     Ausgebranntes und räumt auf; ausgebrannte Wandzellen zeichnet der
##     WallPainter nicht mehr als Wand; Block fällt in die Lücke
##   - `quench`: geworfen und vom Boden aus, das Echo ist weg, die Zelle bleibt
##     verkohlt (als Wand gezeichnet), auch nach weiteren Aktionen
##   - `crack`: rollend, fallend, zwei hintereinander; Undo und Neustart
##   - Gezeichnet steht nach Undo und Neustart genau, was der Zustand nennt
##   - Vorschau: Wurf auf die Glut „Dieses Echo geht verloren“
##   - Tod "ember" (DEATH_OWN), in Welt 2 zerplatzt Inky bei jedem Tod
##   - Gefühl nur in Welt 2: Wurf 20 % schneller (Sekunden und Frames),
##     Spritzfleck an der Wand, Wackeln und Fleck nach dem Fall, Presse
##     doppelt, Neustart brennt weg; nicht in Welt 1 und nicht bei `look: 1`
##   - `look: 1`: Thema, Hintergrund und Wände von Welt 1
##   - „Bewegung reduzieren“: kein Wackeln, keine Flecken, keine Bruch-Animation,
##     Glut ohne Fress-Animation, Neustart nur Ausblenden
##   - Ton-Slots ember/crack stumm, Karten, leere Plätze der Geschichte
## Exit-Code 0 = alles grün.

const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")
const FIX := "res://../tools/dev/fixtures_t3/"
const DIR := "res://../build/wut_view_rooms/"
const META := "res://../docs/auftraege/trauer/lauf_t3/Inkarus_Lauf_T3/grafik_welt2/objekte/meta.json"

var failures := 0
var scene: Node
var cls: GDScript
var gs: Node
var Ember: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func v(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.index = 0
	Input.parse_input_event(e)
	await process_frame

func drag(cell: Vector2i, release := true) -> void:
	var to: Vector2 = scene.cell_screen(cell)
	await touch(scene.cell_screen(scene.state.player), true)
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * to
	e.index = 0
	Input.parse_input_event(e)
	await process_frame
	if release:
		await touch(to, false)

func idle() -> void:
	for i in 3000:
		await process_frame
		if not scene._busy:
			return
	check(false, "Aktion endet")

func settle() -> void:
	await idle()
	await create_timer(0.8).timeout

func step(dx: int) -> void:
	scene.act_walk([["m", dx]])
	await settle()

func throw_at(cell: Vector2i) -> void:
	scene.act_throw(cell)
	await settle()

func suck_at(cell: Vector2i) -> void:
	scene.act_suck(cell)
	await settle()

func open_path(path: String, world := 2) -> void:
	cls.theme_override_world = world
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")

func fixture(name: String, world := 2) -> void:
	await open_path(FIX + name + ".txt", world)

func load_room(name: String, text: String, world := 2) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := DIR + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 0\n# ink: 2\n%s\n" % [name, text])
	f.close()
	await open_path(path, world)

func room() -> Node:
	return scene.current_room()

func layer() -> Node:
	return room().ember_layer

func shakes() -> int:
	return int(scene.get_meta("shakes", 0))

## Gezeichnet = Zustand: jede Zelle aus `#`, `g`, `%`, und der WallPainter.
func drawn_matches_state(what: String) -> void:
	var l := layer()
	var d = scene.data
	var bad := []
	for c: Vector2i in l._cells:
		var want: int = Ember.EmberLayer.state_of(d, scene.state, c)
		if l.shown(c) != want:
			bad.append("%s zeigt %d statt %d" % [c, l.shown(c), want])
		# Lauf T4: ein Brocken in der zerschlagenen Wand ist fest, aber keine Wand
		var wall := Rules.is_solid(d, scene.state, c) and not Rules.ember_at(d, scene.state, c) 				and Rules.obj_at(scene.state, c) == ""
		if room().wall_painter.is_wall_drawn(c) != wall:
			bad.append("%s Wand %s statt %s" % [c, room().wall_painter.is_wall_drawn(c), wall])
	check(bad.is_empty(), "%s: gezeichnet steht, was der Zustand nennt %s" % [what, bad])

# ---------------------------------------------------------------- Abschnitte

func _strips() -> void:
	print("Streifen")
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(META))
	var oa: GDScript = load("res://scripts/puzzle/object_art.gd")
	for id: String in ["glut_ruhig", "glut_lodert", "glut_frisst", "verbrannt", "glut_geloescht"]:
		var m: Dictionary = meta["anims"][id]
		var tex: Texture2D = oa.tex(id)
		check(tex != null and oa.frames(id) == int(m["frames"]) and is_equal_approx(oa.fps(id), float(m["fps"]))
			and bool(oa.info(id).get("loop", false)) == bool(m["loop"])
			and tex.get_width() == 144 * int(m["frames"]) and tex.get_height() == 144,
			"%s: %d Bilder, %s fps, Schleife %s wie meta.json" % [id, int(m["frames"]), m["fps"], m["loop"]])
	# Lauf T4, A4: die Bilder der rissigen Wand (meta.json des Pakets welt2)
	for id: String in ["risswand", "risswand_bricht"]:
		var t4: Texture2D = oa.tex(id)
		var n: int = 1 if id == "risswand" else 6
		var f: float = 1.0 if id == "risswand" else 14.0
		check(t4 != null and oa.frames(id) == n and is_equal_approx(oa.fps(id), f)
			and not bool(oa.info(id).get("loop", true))
			and t4.get_width() == 144 * n and t4.get_height() == 144,
			"%s: %d Bilder, %s fps, keine Schleife, 144 px" % [id, n, f])

func _beat() -> void:
	print("Glut: ruhig/lodert, Fressen, Ausgebranntes, Block in der Lücke")
	await fixture("glut_block")
	var l := layer()
	check(l != null, "Raum mit Glut hat die Glut-Ebene")
	check(l.shown(v(4, 4)) == Ember.BURN and l.fire_strip(v(4, 4)) == "glut_ruhig" and not l.blazing()
		and l.warn_cells().is_empty(), "Anfang (Takt 0): Glut ruhig, keine Warnung")
	check(not room().wall_painter.is_wall_drawn(v(4, 4)) and room().wall_painter.is_wall_drawn(v(3, 4)),
		"die Glutzelle ist keine Wandkachel, der Boden daneben schon")
	drawn_matches_state("Anfang")
	await throw_at(v(2, 2))
	check(l.blazing() and l.fire_strip(v(4, 4)) == "glut_lodert", "Takt 1: Glut lodert (sie frisst am Ende der nächsten Aktion)")
	var warn: Array = l.warn_cells()
	warn.sort()
	check(warn == [v(3, 4), v(5, 4)], "Warnung genau an den Zellen, die sie nimmt (%s)" % [warn])
	var eats0: int = l.eats
	scene.act_suck(v(2, 2))
	var saw_eat := false
	for i in 120:
		await process_frame
		if l.eating() > 0:
			saw_eat = true
			break
	check(saw_eat, "Ereignis ember: glut_frisst läuft")
	check(room().wall_painter.is_wall_drawn(v(3, 4)), "während glut_frisst bleibt die Wand darunter")
	var frisst := l.get_node_or_null("Frisst_5_4") as Node2D
	var frisst_l := l.get_node_or_null("Frisst_3_4") as Node2D
	check(frisst != null and frisst.scale.x > 0.0 and frisst_l != null and frisst_l.scale.x < 0.0,
		"glut_frisst von der Herkunft her: nach rechts wie gezeichnet, nach links gespiegelt")
	await settle()
	check(l.eats == eats0 + 1 and l.eating() == 0, "Fressen ist durchgelaufen und aufgeräumt")
	check(l.shown(v(4, 4)) == Ember.BURNT and l.shown(v(3, 4)) == Ember.BURN and l.shown(v(5, 4)) == Ember.BURN,
		"Takt 2: alte Glut ausgebrannt, die Nachbarn brennen")
	check(not l.blazing() and l.fire_strip(v(3, 4)) == "glut_ruhig", "Takt 2: wieder ruhig")
	check(not room().wall_painter.is_wall_drawn(v(3, 4)) and not room().wall_painter.is_wall_drawn(v(5, 4)),
		"brennende Wandzellen sind keine Wandkachel mehr")
	drawn_matches_state("nach dem Fressen")
	var fires := 0
	for n: Node in l.get_children():
		if str(n.name).begins_with("Glut_") and not n.is_queued_for_deletion():
			fires += 1
	check(fires == 2, "genau zwei Glut-Bilder stehen (%d)" % fires)
	for i in 2:
		if i == 0:
			await throw_at(v(2, 2))
		else:
			await suck_at(v(2, 2))
		check(l.blazing() == Rules.ember_eats_next(scene.state), "Takt %d: lodert = %s" % [scene.state.tick, l.blazing()])
	check(scene.state.blocks.has(v(5, 4)) and room().object_kind_at(v(5, 4)) == "b",
		"Block in der Lücke: im Zustand und gezeichnet auf (5, 4)")
	check(l.shown(v(5, 4)) == Ember.BURNT and not room().wall_painter.is_wall_drawn(v(5, 4))
		and not room().wall_painter.is_wall_drawn(v(3, 4)),
		"ausgebrannte Wandzellen (3, 4), (5, 4) zeichnet der WallPainter nicht mehr als Wand")
	drawn_matches_state("Takt 4")
	scene.undo()
	await settle()
	drawn_matches_state("nach Undo")
	check(l.shown(v(5, 4)) == Ember.BURN, "Undo: (5, 4) brennt wieder")
	scene.restart_level()
	await settle()
	drawn_matches_state("nach Neustart")
	check(l.shown(v(4, 4)) == Ember.BURN and l.shown(v(3, 4)) == Ember.NONE, "Neustart: Glut wie am Anfang")

func _quench() -> void:
	print("Löschen: geworfen und vom Boden aus")
	await fixture("glut_loeschen")
	var l := layer()
	var oc: Dictionary = Ember.throw_preview(scene.data, scene.state, v(3, 3))
	check(Rules.throw_outcome(scene.data, scene.state, v(3, 3)).get("kind", "") == "rest" and oc.get("kind", "") == "lost",
		"Regeln sagen rest, die Vorschau weiß: auf der Glut geht das Echo verloren")
	await drag(v(3, 3), false)
	check(scene.feedback.text == "Dieses Echo geht verloren", "Vorschau-Hinweis: '%s'" % scene.feedback.text)
	var pv: Dictionary = room().board.preview()
	check(pv.get("outcome", {}).get("kind", "") == "lost", "Vorschau-Ring: verloren (Kreuz)")
	await touch(scene.cell_screen(v(3, 3)), false)
	await settle()
	check(l.quenches == 1 and l.shown(v(3, 4)) == Ember.CHARRED, "quench: die Zelle ist verkohlt")
	check(room().wall_painter.is_wall_drawn(v(3, 4)), "verkohlter Boden ist eine (dunkle) Wandkachel")
	check(room().echo_node(v(3, 3)) == null and room().echo_sprites().is_empty() and scene.state.statues.is_empty(),
		"das Echo ist weg, kein Echo-Bild bleibt")
	await create_timer(0.5).timeout
	check(l.get_node_or_null("Geloescht_3_4") == null, "glut_geloescht ist ausgelaufen und weg")
	await step(1)
	await step(1)
	check(l.shown(v(3, 4)) == Ember.CHARRED, "die verkohlte Zelle bleibt nach weiteren Aktionen")
	drawn_matches_state("Löschen")
	# vom Boden aus: Das Echo steht, der Boden darunter fängt Feuer
	await fixture("glut_block")
	l = layer()
	await throw_at(v(3, 2))
	check(scene.state.statues.has(v(3, 3)) and room().echo_node(v(3, 3)) != null, "Echo fällt auf (3, 3) und steht")
	await throw_at(v(2, 2))
	check(l.shown(v(3, 4)) == Ember.CHARRED and room().echo_node(v(3, 3)) == null
		and not scene.state.statues.has(v(3, 3)), "Boden fängt unter dem Echo Feuer: gelöscht, Echo weg")
	drawn_matches_state("Löschen vom Boden aus")

func _crack() -> void:
	print("Rissige Wand")
	await fixture("riss_rollen")
	var l := layer()
	check(l != null and l.shown(v(6, 2)) == Ember.CRACK and room().wall_painter.is_wall_drawn(v(6, 2)),
		"heil: Wandkachel mit Riss")
	var sh := shakes()
	await step(1)
	scene.act_walk([["m", 1]])
	var broke := 0
	var last_frame := -1
	for i in 90:
		await process_frame
		var an: Node = l.get_node_or_null("Bricht_6_2")
		if an != null and not an.is_queued_for_deletion():
			broke += 1
			last_frame = an.frame
			if broke == 1:
				check(an.strip == "risswand_bricht", "Bruch spielt risswand_bricht")
	check(broke > 0 and last_frame >= 3, "Animation startet beim Bruch und läuft (%d Bilder gesehen, zuletzt %d)" % [broke, last_frame])
	await settle()
	check(l.breaking() == 0 and l.get_node_or_null("Bricht_6_2") == null, "Animation ist einmal gelaufen und weg, die Zelle leer")
	check(l.cracks == 1 and l.shown(v(6, 2)) == Ember.OPEN and not room().wall_painter.is_wall_drawn(v(6, 2)),
		"rollender Brocken: die Wand ist Luft")
	check(scene.state.boulders.has(v(8, 2)) and room().object_kind_at(v(8, 2)) == "o",
		"T4: der Brocken rollt durch die Lücke weiter")
	check(shakes() > sh, "Wackeln beim Bruch")
	var stray := 0
	for n: Node in scene.effects.get_children():
		if not n.is_queued_for_deletion():
			stray += 1
	check(stray == 0, "Trümmer sind ausgelaufen (%d)" % stray)
	scene.undo()
	await settle()
	check(l.shown(v(6, 2)) == Ember.CRACK and room().wall_painter.is_wall_drawn(v(6, 2)), "Undo: die Wand ist wieder heil")
	await fixture("riss_fallen")
	l = layer()
	await step(1)
	await step(1)
	check(l.cracks == 1 and l.shown(v(4, 3)) == Ember.OPEN and scene.state.boulders.has(v(4, 4))
		and room().object_kind_at(v(4, 4)) == "o", "T7: fallender Brocken: Wand bricht, er fällt weiter und liegt auf dem Boden")
	drawn_matches_state("fallend")
	# Lauf T7, B4 (gone): Der Brocken zerschlägt die Wand und fällt weiter in Dornen,
	# in Wasser oder unter den Rand: Er fällt sichtbar durch die Lücke, dann ist er weg.
	var gone_rooms := {
		"dornen": "##########\n#S.O.....#\n####.#####\n####%#####\n####^#####\n#..E.....#\n##########",
		"wasser": "##########\n#S.O.....#\n####.#####\n####%#####\n####~#####\n#..E.....#\n##########",
		"rand": "##########\n#S.O....E#\n####.#####\n####%#####",
	}
	for gname: String in gone_rooms:
		await load_room("riss_gone_" + gname, gone_rooms[gname])
		l = layer()
		var node_y0 := -1.0
		var start_y := -1.0
		var crack_y := -1.0
		var last_y := -1.0
		var gap_seen := false
		scene.act_walk([["m", 1]])
		scene.act_walk([["m", 1]])
		for i in 600:
			await process_frame
			var onode: Node2D = null
			for key: String in room()._obj_nodes:
				if key.begins_with("o:"):
					onode = room()._obj_nodes[key]
			if onode != null and is_instance_valid(onode):
				if start_y < 0.0:
					start_y = onode.position.y
				last_y = onode.position.y
				if l.cracks == 1 and crack_y < 0.0:
					crack_y = onode.position.y
			if i > 20 and not scene._busy:
				break
		await settle()
		check(l.cracks == 1 and l.shown(v(4, 3)) == Ember.OPEN, "T7 gone/%s: die Wand bricht" % gname)
		check(scene.state.boulders.is_empty(), "T7 gone/%s: der Brocken ist weg" % gname)
		var left := 0
		for key: String in room()._obj_nodes:
			if key.begins_with("o:"):
				left += 1
		check(left == 0, "T7 gone/%s: kein Brocken-Bild bleibt stehen (%d)" % [gname, left])
		var cell_h: float = scene.cell_pos(v(0, 1)).y - scene.cell_pos(v(0, 0)).y
		check(crack_y > start_y + cell_h * 0.9, "T7 gone/%s: der Brocken ist beim Bruch schon bis zur Wand gefallen (%.0f -> %.0f px, Zelle %.0f)" % [gname, start_y, crack_y, cell_h])
		check(not scene._busy, "T7 gone/%s: die Aktion ist zu Ende (kein Hängen)" % gname)
	await fixture("riss_zwei")
	l = layer()
	await step(1)
	await step(1)
	check(l.shown(v(5, 2)) == Ember.OPEN and l.shown(v(6, 2)) == Ember.CRACK, "zwei hintereinander: der erste Stoß bricht eine")
	check(l.cracks == 1 and scene.state.boulders.has(v(5, 2)), "T4: er rollt in die Lücke und liegt vor der zweiten")
	drawn_matches_state("zwei Wände")
	scene.restart_level()
	await settle()
	drawn_matches_state("Neustart")

func _death() -> void:
	print("Tod")
	var anim_cls: GDScript = load("res://scripts/puzzle/level_animator.gd")
	check(anim_cls.DEATH_OWN.has("ember"), "DEATH_OWN kennt 'ember'")
	await fixture("glut_tod")
	var sh := shakes()
	scene.act_walk([["m", 1]])
	await settle()
	check(scene.anim.last_death == "ember", "Welt 2: Tod auf der Glut, Ursache ember")
	check(shakes() > sh, "Welt 2: Inky zerplatzt (mit Ruck)")
	check(scene.state.player == v(1, 2) and not scene.state.dead, "danach beginnt der Raum neu")
	await fixture("glut_tod", 1)
	sh = shakes()
	scene.act_walk([["m", 1]])
	await settle()
	check(scene.anim.last_death == "ember" and shakes() == sh, "Welt 1: eigene Animation, kein Zerplatzen")
	# jeder Tod zerplatzt in Welt 2: Abgrund
	await load_room("abgrund", "##########\n#........#\n#S.......E\n##.#######")
	sh = shakes()
	scene.act_walk([["m", 1]])
	await settle()
	check(scene.anim.last_death == "abyss" and shakes() > sh, "Welt 2: auch der Abgrund lässt Inky zerplatzen")

func _feel() -> void:
	print("Gefühl nur in Welt 2")
	var frames := {}
	var flight := {}
	for world: int in [1, 2]:
		await fixture("wut_fall", world)
		var sh := shakes()
		await step(1)
		await step(1)
		check(scene.state.player == v(3, 4), "Welt %d: gefallen" % world)
		check((shakes() > sh) == (world == 2), "Welt %d: Wackeln nach dem Fall: %s" % [world, shakes() > sh])
		check((room().floor_stains.get_child_count() == 1) == (world == 2),
			"Welt %d: Tintenfleck unter Inky: %d" % [world, room().floor_stains.get_child_count()])
		# Wurf: Frames vom Abwurf bis zur Ankunft
		scene.act_throw(v(6, 4))
		var n := 0
		var seen := false
		var ft := 0.0
		for i in 600:
			await process_frame
			var list: Array = scene.anim.shots()
			if not list.is_empty():
				seen = true
				if list[0].phase >= 1:
					n += 1
					ft = list[0].flight_time
			elif seen:
				break
		flight[world] = ft
		frames[world] = n
		await settle()
		check((room().wall_stains.get_child_count() == 1) == (world == 2),
			"Welt %d: Spritzfleck an der Wand hinter dem Echo: %d" % [world, room().wall_stains.get_child_count()])
		# Neustart
		var bw: int = scene.burn_wipes
		scene.restart_level()
		await process_frame
		check((scene.burn_wipes > bw) == (world == 2) and (scene.get_node_or_null("BurnWipe") != null) == (world == 2),
			"Welt %d: Neustart brennt weg: %s" % [world, scene.burn_wipes > bw])
		await create_timer(0.8).timeout
		check(scene.get_node_or_null("BurnWipe") == null, "Welt %d: danach ist nichts mehr davon da" % world)
		check(room().floor_stains.get_child_count() == 0 and room().wall_stains.get_child_count() == 0,
			"Welt %d: Neustart nimmt die Flecken weg" % world)
	check(is_equal_approx(float(flight[1]) / float(flight[2]), 1.2),
		"Flugdauer Welt 1 / Welt 2 = 1,2 (%.3f s / %.3f s)" % [flight[1], flight[2]])
	check(int(frames[1]) >= int(frames[2]) + 2 and float(frames[1]) / maxf(float(frames[2]), 1.0) > 1.1,
		"in Frames (--fixed-fps 60): Welt 1 %d, Welt 2 %d" % [frames[1], frames[2]])
	# Presse
	for world: int in [1, 2]:
		await load_room("presse_%d" % world, "##########\n#...z....#\n#S.......E\n##########", world)
		var press: Node = room()._mechs.get(v(4, 1))
		check(press != null and is_equal_approx(press.jolt, 2.0 if world == 2 else 1.0)
			and is_equal_approx(press._art.shake, 1.2 * (2.0 if world == 2 else 1.0)),
			"Welt %d: die hängende Presse zittert %.1f px" % [world, press._art.shake if press != null else -1.0])

func _look() -> void:
	print("look: 1")
	await fixture("rueckfall")
	var t: Resource = room().theme_res
	check(t.resource_path.ends_with("world_1.tres") and not t.wut, "Raum mit look: 1 hat das Thema von Welt 1")
	check(room().wall_painter.theme_res == t, "Wände von Welt 1")
	check(scene.look_backdrops.has(1) and scene.look_backdrops[1].visible and not scene.backdrop.visible
		and scene.look_backdrops[1].theme_res == t, "Hintergrund von Welt 1, der von Welt 2 ist aus")
	check(scene.theme_res.wut, "das Level bleibt in Welt 2 (Thema der Szene)")
	var sh := shakes()
	await step(1)
	await step(1)
	check(shakes() == sh and room().floor_stains.get_child_count() == 0, "kein Wackeln, kein Fleck")
	var bw: int = scene.burn_wipes
	scene.restart_level()
	await settle()
	check(scene.burn_wipes == bw, "Neustart wie in Welt 1 (kein Brand)")
	await fixture("wut_fall")
	check(scene.look_backdrops.is_empty() and scene.backdrop.visible, "ohne look: nur der Hintergrund der Welt")

func _reduced() -> void:
	print("Bewegung reduzieren")
	gs.settings["reduce_motion"] = true
	await fixture("wut_fall")
	var sh := shakes()
	await step(1)
	await step(1)
	check(shakes() == sh and room().floor_stains.get_child_count() == 0, "kein Wackeln, kein Fleck nach dem Fall")
	await throw_at(v(6, 4))
	check(room().wall_stains.get_child_count() == 0, "kein Spritzfleck")
	scene.restart_level()
	await process_frame
	var w: Node = scene.get_node_or_null("BurnWipe")
	check(w != null and w.rect.material == null, "Neustart: nur kurzes Ausblenden, kein Brand")
	await create_timer(0.4).timeout
	await fixture("glut_block")
	await throw_at(v(2, 2))
	scene.act_suck(v(2, 2))
	var eating := 0
	for i in 60:
		await process_frame
		eating = maxi(eating, layer().eating())
	await settle()
	check(eating == 0 and layer().shown(v(3, 4)) == Ember.BURN and layer().fire_strip(v(3, 4)) != "",
		"Glut frisst ohne Animation, steht sofort")
	await fixture("riss_rollen")
	sh = shakes()
	await step(1)
	scene.act_walk([["m", 1]])
	var playing := 0
	for i in 60:
		await process_frame
		playing = maxi(playing, layer().breaking())
	await settle()
	check(playing == 0 and shakes() == sh and layer().shown(v(6, 2)) == Ember.OPEN and layer().cracks == 1,
		"Riss bricht ohne Animation und Wackeln, die Zelle ist sofort leer")
	gs.settings["reduce_motion"] = false

func _sound_notes_story() -> void:
	print("Ton, Karten, Geschichte")
	var bank: Node = root.get_node("SoundBank")
	for slot: String in ["ember", "crack"]:
		check(bank.SLOTS.has(slot) and bank.path_for(slot, 2) == "" and bank.path_for(slot, 0) == "" and bank.tier_of(slot) == 1,
			"Slot %s: angelegt, ohne Datei (stumm), Stufe Mechanik" % slot)
	check(bank.EVENT_SLOTS.get("ember") == "ember" and bank.EVENT_SLOTS.get("crack") == "crack"
		and bank.EVENT_SLOTS.get("quench") == "echo_lost", "Ereignisse ember, crack, quench rufen ihre Slots")
	var notes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/notes.json"))
	var ids: Array = []
	var by_id := {}
	for n: Dictionary in notes["notes"]:
		ids.append(n["id"])
		by_id[n["id"]] = n
	var w := ids.find("waage")
	check(w >= 0 and ids.slice(w + 1, w + 4) == ["glut", "glut_loeschen", "risswand"], "Karten nach waage einsortiert")
	var titles := {"glut": "Glut", "glut_loeschen": "Löschen", "risswand": "Rissige Wand"}
	for id: String in titles:
		var n: Dictionary = by_id.get(id, {})
		var words := str(n.get("text", "")).split(" ", false).size()
		check(n.get("title", "") == titles[id] and words >= 1 and words <= 12, "Karte %s: '%s', %d Wörter" % [id, n.get("text", ""), words])
		check(ResourceLoader.exists("res://textures/notes/%s.png" % id), "Kartenbild %s" % id)
	var story: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story.json"))
	var old: Array = story["scraps"]["2"]
	var full := 0
	for t: String in old:
		if t != "":
			full += 1
	check(old.size() == 13 and full == 13, "die Texte von Welt 2 sind unverändert da (13)")
	var wut: Array = story["scraps"].get("2_wut", [])
	check(wut.size() == 6 and wut.all(func(t: String) -> bool: return t == ""), "sechs leere Plätze 2_wut")
	var order: Array = []
	for k: Variant in story["order"].get("2_wut", []):
		order.append(int(k))
	check(order == [1, 0, 2, 0, 3, 0, 4, 0, 5, 0, 0, 6, 0], "auf Level 1, 3, 5, 7, 9, 12")
	check(story["sequences"].has("welt2_wut") and (story["sequences"]["welt2_wut"]["frames"] as Array).is_empty()
		and not (story["sequences"]["welt2"]["frames"] as Array).is_empty(), "Bildfolge welt2_wut leer, welt2 unverändert")

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/wut-view-progress.save"
	create_timer(900).timeout.connect(func() -> void: quit(1))
	gs.wipe()
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(360, 800)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	Ember = load("res://scripts/puzzle/ember_art.gd")
	await process_frame
	await _strips()
	await _beat()
	await _quench()
	await _crack()
	await _death()
	await _feel()
	await _look()
	await _reduced()
	await _sound_notes_story()
	cls.theme_override_world = 0
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
