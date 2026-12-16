extends SceneTree
## Lauf T1, T1.2 und Lauf T2 (Auftrag 4): die Darstellung von Welt 4 „Regen“.
## Lauf T3, Teil A: die nasse Gestalt (`echo_nass_form` in Skin-Farbe mit
## `echo_nass_auflage`), die Stufen des Dunkels (`dunkel_stufe` bei dark 2, 3,
## 4, 6), der Pfeil am nassen Echo, der Tipp oben in der Mitte, die Tode in
## Skin-Farbe, die Karte `nass_schieben`.
## T2: Zähler nach dem Wurf n (2.2), Haken leer/belastet mit 6 px, Auflage
## `echo_nass`, Regenschleier je Spalte, Stopper, Dunkel mit Rand, Ansage und
## Fressen, die Tode aus `tod_regen` und `tod_dunkel`, `end: dark` mit Stille,
## die Hintergrundebene je Level, das Löschblatt-Zeichen der Kopfzeile, der
## Regenvorhang, Ton-Slots, Erklärkarten, leere Plätze der Geschichte. Für jede Mechanik: Nach
## einer Aktion steht gezeichnet, was der Zustand nennt, auch nach Undo und
## Neustart. Regenspalten wie PuzzleRules.in_rain, Wolke in ihrer Spalte,
## Zähler als Tropfen über nassen Echos und Inky, das verlaufende Echo,
## Weichpapier, Löschblatt, Dunkelheit mit Ansage, Vorschau nass/trocken,
## „Bewegung reduzieren“, die Tode "rain" und "dark".
##   godot --headless --path game --script res://../tools/dev/rain_view_test.gd

const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")
const DIR := "res://../build/rain_view_rooms/"
const FIX := "res://../tools/dev/fixtures_t1/"
const FIX2 := "res://../tools/dev/fixtures_t2/"
const FIX3 := "res://../tools/dev/fixtures_t3/"
const CS := 72.0

const PLAIN := "##########\n#........#\n#S......E#\n##########"
const TALL := "#........#\n#........#\n#........#\n#........#\n#........#\n#........#\n#........#\n#........#\n#........#\n#........#\n#S......E#\n##########"
const STACK := "#........#\n#........#\n#S......E#\n##########"

var failures := 0
var scene: Node
var cls: GDScript
var gs: Node
var hud_cls: GDScript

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

## Ziehen von Inky nach `cell`; ohne `release` bleibt der Finger liegen.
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

func key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	await process_frame

func idle() -> void:
	for i in 2000:
		await process_frame
		if not scene._busy:
			return
	check(false, "Aktion endet")

## Aktion zu Ende und alles Sichtbare ausgelaufen.
func settle() -> void:
	await idle()
	await create_timer(0.75).timeout

func step(dx: int) -> void:
	scene.act_walk([["m", dx]])
	await settle()

func throw_at(cell: Vector2i) -> void:
	scene.act_throw(cell)
	await settle()

func open_path(path: String, world := 1) -> void:
	cls.theme_override_world = world
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()

func fixture(name: String, world := 1) -> void:
	await open_path(FIX + name + ".txt", world)

func fixture2(name: String, world := 1) -> void:
	await open_path(FIX2 + name + ".txt", world)

func fixture3(name: String, world := 4) -> void:
	await open_path(FIX3 + name + ".txt", world)

## Skin wählen, als wäre er frei, ohne Sterne (Skins.all_free, nur für Tests).
func wear(id: String) -> void:
	(load("res://scripts/universally/skins.gd") as GDScript).set("all_free", true)
	gs.settings["skin"] = id

func suck_at(cell: Vector2i) -> void:
	scene.act_suck(cell)
	await settle()

func load_room(name: String, text: String, extra := "", ink := 2, world := 1) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := DIR + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 0\n# ink: %d\n%s%s\n" % [name, ink, extra, text])
	f.close()
	await open_path(path, world)

func room() -> Node:
	return scene.current_room()

## Inky an eine andere Stelle setzen (nur für den Aufbau eines Falls).
func put_inky(cell: Vector2i) -> void:
	scene.state.player = cell
	scene._place_player()
	scene.sync_board()
	await process_frame

## Die gezeichneten Regenzellen sind genau die freien Zellen, die laut
## PuzzleRules.in_rain im Regen liegen.
func rain_ok() -> bool:
	var d = scene.data
	var st = scene.state
	var want: Array = []
	for r in d.rows:
		for c in d.cols:
			var cell := Vector2i(c, r)
			if Rules.in_rain(d, st, cell) and not Rules.is_solid(d, st, cell):
				want.append(cell)
	want.sort()
	return room().rain_layer.rain_cells() == want and not want.is_empty()

func mark() -> Node:
	return scene.player_node.get_node_or_null("RainMark")

func mark_shown() -> bool:
	return mark() != null and mark().visible

func echo(cell: Vector2i) -> Node:
	return room().echo_node(cell)

## Echo-Nodes, die noch im Raum stehen.
func echo_count() -> int:
	return room().echo_sprites().size()

# ---------------------------------------------------------------- Regen

func _rain() -> void:
	print("Regen und Zähler")
	await fixture("regen_dach")
	var rl: Node = room().rain_layer
	check(rl != null and room().dark_layer == null, "Regenraum: RainLayer da, keine Dunkelheit")
	check(rain_ok(), "Anfang: Regenzellen wie in_rain (%d)" % rl.rain_cells().size())
	check(not rl.has_rain(v(4, 3)) and not rl.has_rain(v(5, 1)) and rl.has_rain(v(1, 3)) and rl.has_rain(v(8, 0)),
		"unter dem Dach regnet es nicht, daneben ja")
	check(rl.hit_cells().has(v(1, 3)) and not rl.hit_cells().has(v(1, 2)) and not rl.hit_cells().has(v(4, 3)),
		"Aufprall nur dort, wo der Regen auf Festes trifft")
	check(mark_shown() and mark().count == 3 and mark().total == 3,
		"Inky steht im Regen: Zähler 3 von 3 über ihm")
	check(mark().position.y < -CS * 0.25, "der Zähler sitzt über Inkys Kopf")
	await throw_at(v(3, 3))
	var e: Node = echo(v(3, 3))
	check(scene.state.wet.get(v(3, 3), -1) == 3 and e != null and e.wet and e.phase == "wet",
		"Wurf in den Regen: Das Echo ist nass, Zähler 3 (T2, 2.2: der Wurf zählt nicht mit)")
	check(e != null and e.drops.visible and e.drops.rain == 3 and e.drops.count == 3,
		"über dem nassen Echo: 3 von 3 Tropfen")
	check(e != null and e.gloss != null and e.gloss.visible and e.gloss.strip == "echo_nass_auflage"
		and e.gloss.get_parent() == e, "Auflage `echo_nass_auflage` liegt über dem nassen Echo")
	check(e.wet_form != null and e.wet_form.visible and e.wet_form.strip == "echo_nass_form"
		and not e.fig.visible and e.wet_form.get_index() < e.gloss.get_index(),
		"die nasse Gestalt `echo_nass_form` ersetzt das Echo-Bild, die Auflage liegt darüber")
	check(not ResourceLoader.exists("res://textures/objects/echo_nass.png")
		and load("res://scripts/puzzle/object_art.gd").info("echo_nass").is_empty(),
		"die alte Auflage `echo_nass` gibt es nicht mehr (Datei und Eintrag)")
	var gloss_frames := {}
	var until := Time.get_ticks_msec() + 700
	while Time.get_ticks_msec() < until:
		await process_frame
		gloss_frames[e.gloss.frame] = true
	check(gloss_frames.size() >= 3, "die Auflage läuft als Schleife (%d Bilder)" % gloss_frames.size())
	check(e.gloss.material == null and e.gloss.modulate == Color.WHITE, "sie folgt nicht dem Skin (kein Material, kein Farbton)")
	check(rl.veil_frame(v(1, 3)) == 1 and rl.veil_frame(v(8, 0)) == 1 and rl.VEIL_STRIP == "regenschleier",
		"Regen überall: Schleier nur aus dem mittleren Bild")
	check(load("res://scripts/puzzle/rain_art.gd").counter_frame(3, 3) == 0
		and load("res://scripts/puzzle/rain_art.gd").counter_frame(2, 3) == 1
		and load("res://scripts/puzzle/rain_art.gd").counter_frame(1, 3) == 2
		and load("res://scripts/puzzle/rain_art.gd").counter_frame(2, 5) == -1,
		"Bild der Anzeige: 3 Tropfen Bild 1, 2 Bild 2, 1 Bild 3; rain 5 ohne Bild (gezeichnet)")
	check(rain_ok() and not rl.has_rain(v(3, 3)) and rl.hit_cells().has(v(3, 2)),
		"das Echo ist ein Dach: Der Regen endet auf ihm")
	check(mark_shown() and mark().count == 2, "Inky nach einer Aktion im Regen: Zähler 2")
	await step(1)
	check(scene.state.wet.get(v(3, 3), -1) == 2 and echo(v(3, 3)).drops.count == 2
		and mark().count == 1 and scene.state.rain_inky == 1, "nächste Aktion: Echo 2, Inky 1")
	await key(KEY_Z)
	check(scene.state.wet.get(v(3, 3), -1) == 3 and echo(v(3, 3)) != null and echo(v(3, 3)).drops.count == 3
		and mark_shown() and mark().count == 2 and rain_ok(), "Undo: Echo 3, Inky 2, Regen stimmt")
	await key(KEY_R)
	check(echo_count() == 0 and mark_shown() and mark().count == 3 and rain_ok(),
		"Neustart: kein Echo, Inky 3, Regen wie am Anfang")
	# Kopfzeile: kein Regen darüber
	var head: float = hud_cls.card_top(scene.get_viewport_rect().size)
	var above := 0
	for r: Rect2 in rl.drawn_screen_rects():
		if r.position.y < head:
			above += 1
	check(above == 0 and rl.drawn_screen_rects().size() == rl.rain_cells().size(),
		"kein Regen in der Kopfzeile")

	# unter das Dach: Zähler wieder voll und weg
	await step(1)
	await step(1)
	check(mark_shown() and mark().count == 1, "zwei Schritte im Regen: Zähler 1")
	await step(1)
	check(scene.state.player == v(4, 3) and scene.state.rain_inky == 3 and not mark_shown(),
		"unter dem Dach: Zähler wieder voll, Anzeige weg")
	await throw_at(v(5, 3))
	check(scene.state.statues.has(v(5, 3)) and echo(v(5, 3)) != null and not echo(v(5, 3)).wet
		and not echo(v(5, 3)).drops.visible and not echo(v(5, 3)).gloss.visible,
		"Echo unter dem Dach: trocken, keine Tropfen, keine Auflage")
	await throw_at(v(3, 3))
	check(scene.state.wet.has(v(3, 3)) and echo(v(3, 3)).drops.visible and echo(v(3, 3)).gloss.visible,
		"Echo daneben im Regen: nass mit Tropfen und Auflage")

	# Echo auf Echo: Das obere ist das Dach des unteren
	await load_room("stapel", STACK, "# rain: 3\n", 3)
	await throw_at(v(3, 2))
	await throw_at(v(3, 1))
	check(scene.state.statues.has(v(3, 2)) and scene.state.wet.has(v(3, 1))
		and not echo(v(3, 2)).wet and not echo(v(3, 2)).drops.visible
		and echo(v(3, 1)).wet and echo(v(3, 1)).drops.visible and rain_ok()
		and echo(v(3, 1)).gloss.visible and not echo(v(3, 2)).gloss.visible,
		"Echo über Echo: oben nass mit Tropfen und Auflage, unten trocken")

	# andere Welt, anderer Wert von rain
	await fixture("regen_5", 3)
	check(rain_ok() and mark_shown() and mark().total == 5 and mark().count == 5, "rain 5 in Welt 3: Inky 5 von 5")
	await throw_at(v(3, 2))
	check(echo(v(3, 2)).drops.rain == 5 and echo(v(3, 2)).drops.count == 5, "rain 5: Echo 5 von 5")

	# Karte: kein Regen darunter
	await load_room("hoch", TALL, "# rain: 3\n")
	rl = room().rain_layer
	var free: int = rl.drawn_screen_rects().size()
	scene.hud.show_notes(PackedStringArray(["letztes"]))
	await create_timer(0.5).timeout
	var card: Rect2 = scene.hud.card_box.get_global_rect()
	var under := 0
	for r: Rect2 in rl.drawn_screen_rects():
		if r.grow(-2.0).intersects(card):
			under += 1
	check(scene.hud.notes_visible() and under == 0, "liegt eine Erklärkarte, regnet es nicht unter ihr")
	check(rl.drawn_screen_rects().size() < free or not card.intersects(
		room().get_global_transform_with_canvas() * room().grid.cell_rect(v(4, 0)).merge(room().grid.cell_rect(v(4, 9)))),
		"die Karte nimmt Regenzellen weg, wenn sie über dem Feld liegt (%d statt %d)" % [rl.drawn_screen_rects().size(), free])
	scene.hud.hide_notes()

	# Raum ohne Regen
	await load_room("ohne", PLAIN)
	check(room().rain_layer == null and room().dark_layer == null and not mark_shown(),
		"Raum ohne rain: kein Regen, kein Zähler über Inky")
	await throw_at(v(3, 2))
	check(echo(v(3, 2)) != null and echo(v(3, 2)).drops.rain == 0 and not echo(v(3, 2)).drops.visible
		and not echo(v(3, 2)).gloss.visible, "Raum ohne rain: das Echo trägt keine Regentropfen, keine Auflage")

# ---------------------------------------------------------------- Verlaufen

func _washed() -> void:
	print("Echo verläuft")
	await fixture("regen_verlaeuft")
	check(not mark_shown(), "Inky unter dem Dach: keine Anzeige")
	await throw_at(v(4, 2))
	check(scene.state.wet.get(v(4, 2), -1) == 3, "nach dem Wurf: Zähler 3")
	await step(1)
	await step(-1)
	check(scene.state.wet.get(v(4, 2), -1) == 1 and scene.hud.ink_row.drops._spent == 1,
		"zwei Züge später: Echo bei 1, eine Tinte unterwegs")
	scene.act_walk([["m", 1]])
	var seen := false
	var frames := {}
	var tone := Color.BLACK
	for i in 600:
		await process_frame
		var fx: Node = room()._objects.get_node_or_null("Verlaeuft")
		if fx != null:
			seen = true
			frames[fx.frame] = true
			tone = fx.modulate
		elif seen:
			break
	check(seen and frames.size() >= 3, "dritter Zug nach dem Wurf, washed: `echo_verlaeuft` läuft an der Zelle (%d Bilder gesehen)" % frames.size())
	var ra0: GDScript = load("res://scripts/puzzle/rain_art.gd")
	var skins: GDScript = load("res://scripts/universally/skins.gd")
	var ink: Color = skins.color()
	check(tone.is_equal_approx(ra0.wash_tone()) and absf((tone.r - tone.b) - (ink.r - ink.b) * (1.0 - ra0.WASH_LIFT)) < 0.01,
		"das verlaufende Echo trägt die Farbe des Skins (%s aus %s)" % [tone.to_html(false), ink.to_html(false)])
	await settle()
	check(scene.state.wet.is_empty() and scene.state.spent == 0, "Regeln: Echo weg, Tinte zurück")
	check(echo(v(4, 2)) == null and echo_count() == 0 and room()._objects.get_node_or_null("Verlaeuft") == null,
		"der Echo-Node ist weg, nichts bleibt stehen")
	check(scene.hud.ink_row.drops._spent == 0, "die Kopfzeile zeigt die Tinte wieder bei Inky")
	check(int(room().get_meta("w4_washed", 0)) == 1, "genau einmal verlaufen")
	await key(KEY_Z)
	check(scene.state.wet.get(v(4, 2), -1) == 1 and echo(v(4, 2)) != null and echo(v(4, 2)).drops.count == 1
		and scene.hud.ink_row.drops._spent == 1, "Undo: Das Echo steht wieder da, Zähler 1")
	# Undo mitten im Verlaufen: nichts bleibt hängen
	scene.act_walk([["m", 1]])
	for i in 600:
		await process_frame
		if room()._objects.get_node_or_null("Verlaeuft") != null:
			break
	await key(KEY_Z)
	await create_timer(0.2).timeout
	check(echo(v(4, 2)) != null and echo_count() == 1 and room()._objects.get_node_or_null("Verlaeuft") == null,
		"Undo mitten im Verlaufen: ein Echo, kein Rest")

	# rain 1: verläuft noch im selben Zug
	await fixture("regen_1")
	await throw_at(v(4, 2))
	check(scene.state.wet.get(v(4, 2), -1) == 1 and echo(v(4, 2)) != null and echo(v(4, 2)).drops.count == 1
		and int(room().get_meta("w4_washed", 0)) == 0, "rain 1: Nach dem Wurf steht das Echo mit Zähler 1")
	await step(1)
	check(scene.state.wet.is_empty() and scene.state.statues.is_empty() and scene.state.spent == 0
		and echo_count() == 0 and int(room().get_meta("w4_washed", 0)) == 1,
		"rain 1: Es verläuft im Zug danach, die Tinte ist zurück")

# ---------------------------------------------------------------- Wolke

func _cloud() -> void:
	print("Wolke")
	await fixture("wolke")
	var rl: Node = room().rain_layer
	check(rl.cloud != null and rl.cloud_col() == 3 and absf(rl.cloud_drawn_col() - 3.0) < 0.01,
		"die Wolke steht in ihrer Spalte")
	check(is_equal_approx((rl.cloud.parts[0][0] as Rect2).size.x, 3.0 * CS)
		and absf(rl.cloud.position.y - room().grid.cell_center(v(3, 0)).y) < 0.5,
		"sie ist drei Zellen breit und sitzt in ihrer Reihe")
	check(rain_ok() and rl.has_rain(v(2, 1)) and rl.has_rain(v(4, 2)) and not rl.has_rain(v(5, 1))
		and not rl.has_rain(v(3, 0)), "Regen nur in den drei Spalten unter ihr")
	check(not mark_shown(), "Inky neben der Wolke: keine Anzeige")
	check(rl.veil_frame(v(2, 1)) == 0 and rl.veil_frame(v(3, 2)) == 1 and rl.veil_frame(v(4, 1)) == 2,
		"Regenschleier: linke Spalte Bild 1, Mitte Bild 2, rechte Spalte Bild 3")
	scene.act_walk([["m", 1]])
	var mid := false
	for i in 600:
		await process_frame
		var c: float = rl.cloud_drawn_col()
		if c < 2.95 and c > 2.05:
			mid = true
		if not scene._busy and i > 40:
			break
	await settle()
	check(scene.state.cloud_x == 2 and rl.cloud_col() == 2 and absf(rl.cloud_drawn_col() - 2.0) < 0.01 and mid,
		"nach dem Zug: eine Spalte weiter, sie ist geglitten")
	check(rain_ok() and mark_shown() and mark().count == 2, "der Regen zieht mit, Inky ist jetzt nass")
	check(rl.veil_frame(v(1, 1)) == 0 and rl.veil_frame(v(2, 1)) == 1 and rl.veil_frame(v(3, 1)) == 2,
		"der Schleier zieht mit der Wolke")
	await key(KEY_Z)
	check(scene.state.cloud_x == 3 and absf(rl.cloud_drawn_col() - 3.0) < 0.01 and rain_ok() and not mark_shown(),
		"Undo: Wolke und Regen zurück")
	# gehalten am Stopper
	await put_inky(v(6, 3))
	await step(-1)
	await step(1)
	check(scene.state.cloud_x == 5 and absf(rl.cloud_drawn_col() - 5.0) < 0.01, "sie folgt Inky nach rechts")
	var before: int = rl.nudges
	scene.act_walk([["m", 1]])
	var off := 0.0
	for i in 600:
		await process_frame
		off = maxf(off, rl.cloud_drawn_col() - 5.0)
		if not scene._busy and i > 40:
			break
	await settle()
	check(scene.state.cloud_x == 5 and rl.nudges == before + 1 and off > 0.05 and off < 0.3
		and absf(rl.cloud_drawn_col() - 5.0) < 0.01,
		"am Stopper gehalten: Sie ruckt kurz an (%.2f Zellen) und bleibt" % off)
	var stop: Node = room().paper_at(v(7, 0))
	check(stop != null and stop.art != null and stop.art.strip == "wolken_stopper" and stop.art.frame == 0,
		"der Stopper ist die Reißzwecke `wolken_stopper` in seiner Zelle")
	check(rain_ok(), "Regen stimmt nach dem Halten")
	await key(KEY_R)
	check(rl.cloud_col() == 3 and absf(rl.cloud_drawn_col() - 3.0) < 0.01 and rain_ok(), "Neustart: Wolke am Anfang")

# ---------------------------------------------------------------- Weichpapier, Löschblatt

func _soft() -> void:
	print("Weichpapier")
	await fixture("weichpapier")
	var a: Node = room().paper_at(v(3, 2))
	var b: Node = room().paper_at(v(4, 2))
	check(a != null and b != null and a.look() == 0 and b.look() == 0 and a.art.frame == 0,
		"heil: Bild 1")
	await step(1)
	await step(1)
	check(scene.state.player == v(3, 1) and a.look() == 1 and a.art.frame == 1 and b.look() == 0,
		"Inky steht darauf: Bild 2 (hängt durch)")
	scene.act_walk([["m", 1]])
	var tore := false
	for i in 600:
		await process_frame
		tore = tore or a.tearing()
		if not scene._busy:
			break
	await settle()
	check(tore and a.look() == 2 and a.tears == 1 and a.art.frame == 3 and b.look() == 1,
		"Inky geht weiter: Es reißt (Bild 3, dann 4), das nächste hängt durch")
	check(not Rules.is_solid(scene.data, scene.state, v(3, 2)), "Regeln: die Zelle ist Luft")
	check(rain_ok() and room().rain_layer.has_rain(v(3, 2)) and room().rain_layer.has_rain(v(3, 3)),
		"durch das gerissene Papier regnet es")
	await key(KEY_Z)
	check(a.look() == 1 and a.art.frame == 1 and b.look() == 0 and rain_ok(), "Undo: wieder belastet und heil")
	await key(KEY_R)
	check(a.look() == 0 and b.look() == 0 and a.art.frame == 0, "Neustart: beide heil")
	await throw_at(v(3, 1))
	check(scene.state.wet.has(v(3, 1)) and a.look() == 1, "ein Echo als Last: hängt durch")

func _blot() -> void:
	print("Löschblatt")
	await fixture("loeschblatt")
	var p: Node = room().paper_at(v(3, 2))
	check(p != null and not p.bound() and p.art.frame == 0, "leer: Bild 1")
	await throw_at(v(4, 2))
	await throw_at(v(3, 2))
	check(scene.state.statues.has(v(3, 2)) and p.bound() and p.art.frame == 2, "Echo darauf: gebunden, Bild 3")
	check(echo(v(3, 2)) != null and not echo(v(3, 2)).wet and not echo(v(3, 2)).drops.visible
		and echo(v(4, 2)).wet, "das Echo auf dem Löschblatt ist trocken, das daneben nass")
	check(scene.bound_ink() == 1 and scene.state.spent == 2,
		"Kopfzeile: Die Tinte auf dem Löschblatt gilt nicht als zurückholbar")
	check(room().paper_at(v(5, 2)) != null and not room().paper_at(v(5, 2)).bound(), "das zweite Löschblatt ist leer")
	await key(KEY_Z)
	check(not p.bound() and p.art.frame == 0, "Undo: wieder leer")

# ---------------------------------------------------------------- Dunkelheit

func _dark() -> void:
	print("Dunkelheit")
	await fixture("dunkel")
	var dl: Node = room().dark_layer
	check(dl != null and room().rain_layer == null and dl.dark_cells() == [v(8, 1)] and dl.alpha_of(v(8, 1)) == 1.0,
		"die dunkle Zelle steht dunkel da")
	check(not dl.warns() and dl.warn_frame() == -1, "zwei Aktionen vor dem Schritt: keine Ansage")
	check(dl.stage_frame() == 2 and dl.next_cells() == [v(7, 1)],
		"dark 2, zwei Aktionen davor: `dunkel_stufe` Bild 3 auf der Zelle, nach der sie greift")
	check(dl.fill != null and dl.fill.z_index == 5 and dl.z_index == 0, "Kachel `dunkel` über allem, Rand und Ansage unter Echos und Inky")
	check(dl.edge_cells() == [v(7, 1)] and dl.edge_sides(v(7, 1)) == [2],
		"`dunkel_rand` in der freien Zelle daneben, dunkle Kante nach rechts gedreht (nicht in der Wand)")
	await step(1)
	check(Rules.dark_steps_left(scene.data, scene.state) == 1 and dl.warns() and dl.next_cells() == [v(7, 1)]
		and dl.warn_frame() >= 0, "eine Aktion davor: `dunkel_ansage` auf der Zelle, nach der sie greift")
	var wf := {}
	var ef := {}
	var until := Time.get_ticks_msec() + 1200
	while Time.get_ticks_msec() < until:
		await process_frame
		wf[dl.warn_frame()] = true
		ef[dl.edge_frame()] = true
	check(wf.size() >= 3 and ef.size() >= 3, "Ansage und Rand laufen als Schleife (%d und %d Bilder)" % [wf.size(), ef.size()])
	scene.act_throw(v(6, 1))
	var faded := false
	for i in 600:
		await process_frame
		var al: float = dl.alpha_of(v(7, 1))
		faded = faded or (al > 0.05 and al < 0.95)
		if not scene._busy:
			break
	await settle()
	check(scene.state.dark.has(v(7, 1)) and dl.dark_cells() == [v(7, 1), v(8, 1)] and dl.alpha_of(v(7, 1)) == 1.0
		and faded and dl.eats == 1 and not dl.eating(v(7, 1)), "der Schritt: `dunkel_frisst` läuft einmal auf der neuen Zelle")
	check(dl.edge_cells() == [v(6, 1)] and echo(v(6, 1)) != null, "der Rand ist mitgewandert (jetzt in der Zelle mit dem Echo)")
	check(not dl.warns(), "nach dem Schritt: keine Ansage")
	await step(-1)
	check(dl.warns() and dl.next_cells() == [v(6, 1)] and echo(v(6, 1)) != null, "Ansage auf der Zelle mit dem Echo")
	await step(-1)
	check(not scene.state.dark.has(v(6, 1)) and scene.state.statues.is_empty() and scene.state.spent == 1,
		"Regeln: Das Echo ist gefressen, die Zelle nicht genommen, die Tinte fehlt")
	check(echo(v(6, 1)) == null and echo_count() == 0 and dl.dark_cells() == [v(7, 1), v(8, 1)],
		"das Echo ist verschwunden, die Dunkelheit steht noch")
	check(dl.snaps == 1 and dl.eats == 1 and int(room().get_meta("w4_eaten_count", 0)) == 1 and dl.alpha_of(v(6, 1)) == 0.0,
		"`dunkel_frisst` hat nach dem Echo geschnappt, die Zelle ist hell geblieben")
	check(scene.hud.ink_row.drops._spent == 1 and scene.bound_ink() == 0, "Kopfzeile: eine Tinte verloren")
	await key(KEY_Z)
	check(echo(v(6, 1)) != null and dl.warns() and dl.dark_cells() == [v(7, 1), v(8, 1)], "Undo: Echo wieder da, Ansage wieder an")
	await key(KEY_R)
	check(dl.dark_cells() == [v(8, 1)] and not dl.warns() and echo_count() == 0, "Neustart: nur die Anfangszelle ist dunkel")
	var ra1: GDScript = load("res://scripts/puzzle/rain_art.gd")
	await fixture2("dunkel_rand")
	dl = room().dark_layer
	check(dl.edge_sides(v(4, 1)) == [2] and dl.edge_sides(v(6, 1)) == [0] and dl.edge_sides(v(5, 2)) == [1]
		and dl.edge_cells().size() == 3, "Rand links, rechts und unter dem Dunkel, nicht in der Wand darüber")
	check(is_equal_approx(ra1.DarkLayer.edge_angle(0), 0.0) and is_equal_approx(ra1.DarkLayer.edge_angle(1), PI * 0.5)
		and is_equal_approx(ra1.DarkLayer.edge_angle(2), PI) and is_equal_approx(ra1.DarkLayer.edge_angle(3), PI * 1.5),
		"Drehung des Rands: Dunkel links 0°, oben 90°, rechts 180°, unten 270°")

# ---------------------------------------------------------------- Vorschau

func _preview() -> void:
	print("Vorschau")
	var ra: GDScript = load("res://scripts/puzzle/rain_art.gd")
	await fixture("regen_dach")
	await step(1)
	for case: Array in [[v(3, 3), 3, "im Regen"], [v(4, 3), -1, "unter dem Dach"]]:
		var target: Vector2i = case[0]
		var probe = scene.state.clone()
		Rules.apply_throw(scene.data, probe, target)
		var truth: int = int(probe.wet.get(target, -1))
		var before: String = scene.state.key()
		await drag(target, false)
		var shown: Dictionary = room().board.preview()
		check(shown.get("valid", false) and int(shown.get("rain", -9)) == int(case[1]) and truth == int(case[1]),
			"Ziel %s: Vorschau sagt %d (Regeln nach dem Wurf: %d)" % [case[2], int(shown.get("rain", -9)), truth])
		check(scene.state.key() == before, "die Vorschau ändert den Zustand nicht")
		await touch(scene.cell_screen(target), false)
		await settle()
		check((scene.state.wet.has(target)) == (int(case[1]) >= 0), "nach dem Wurf steht es so da")
		await key(KEY_Z)
	check(ra.throw_wet(scene.data, scene.state, v(4, 3)) == -1 and ra.throw_wet(scene.data, scene.state, v(3, 3)) == 3,
		"throw_wet: trocken -1, nass der Zähler nach dem Wurf (T2, 2.2: n, nicht n-1)")
	await fixture("regen_1")
	check(ra.throw_wet(scene.data, scene.state, v(4, 2)) == 1, "rain 1: Vorschau sagt 1 (ein voller Zug nach dem Wurf)")
	# Haken: Die Vorschau zeigt, wo das Echo hängen bleibt
	await fixture2("haken")
	for aim: Vector2i in [v(3, 1), v(3, 0)]:
		await drag(aim, false)
		var hp: Dictionary = room().board.preview()
		var oc: Dictionary = hp.get("outcome", {})
		check(hp.get("valid", false) and oc.get("kind", "") == "rest" and oc.get("cell", v(-1, -1)) == v(3, 1)
			and int(hp.get("rain", -9)) == 3,
			"Wurf nach %s: Ring und Zähler 3 an der Hakenzelle (3, 1)" % aim)
		await touch(scene.cell_screen(aim), false)
		await settle()
		check(scene.state.wet.get(v(3, 1), -1) == 3, "nach dem Wurf hängt es dort mit Zähler 3")
		await key(KEY_Z)
	await fixture("wolke")
	# die Wolke zieht mit dem Wurf: gemessen wird, wo es NACH der Aktion regnet
	var p2 = scene.state.clone()
	Rules.apply_throw(scene.data, p2, v(4, 2))
	check(ra.throw_wet(scene.data, scene.state, v(4, 2)) == int(p2.wet.get(v(4, 2), -1)),
		"Wolke: die Vorschau rechnet den Zug der Wolke mit (%d)" % int(p2.wet.get(v(4, 2), -1)))
	await load_room("ohne2", PLAIN)
	await drag(v(3, 2), false)
	check(int(room().board.preview().get("rain", -1)) == -1, "Raum ohne rain: keine Regen-Vorschau")
	await touch(scene.cell_screen(v(3, 2)), false)
	await settle()

# ---------------------------------------------------------------- Bewegung reduzieren

func _reduced() -> void:
	print("Bewegung reduzieren")
	await fixture("regen_dach")
	var rl: Node = room().rain_layer
	var moving := {}
	for i in 40:
		await process_frame
		moving[rl.rain_frame()] = true
	check(moving.size() > 1, "sonst fällt der Regen (%d Bilder)" % moving.size())
	gs.settings["reduce_motion"] = true
	await process_frame
	var still := {}
	for i in 40:
		await process_frame
		still[rl.rain_frame()] = true
	check(still.size() == 1 and still.has(0) and rain_ok(), "Bewegung reduzieren: Der Regen steht auf Bild 1, die Spalten stimmen")
	await throw_at(v(3, 3))
	check(rain_ok() and echo(v(3, 3)).drops.count == 3 and mark().count == 2, "Zähler und Spalten gehen weiter richtig")
	var still_gloss := {}
	for i in 40:
		await process_frame
		still_gloss[echo(v(3, 3)).gloss.frame] = true
	check(echo(v(3, 3)).gloss.visible and still_gloss.size() == 1 and still_gloss.has(0), "die Auflage steht auf Bild 1")
	await fixture("wolke")
	rl = room().rain_layer
	scene.act_walk([["m", 1]])
	var mid := false
	for i in 600:
		await process_frame
		var c: float = rl.cloud_drawn_col()
		mid = mid or (c < 2.95 and c > 2.05)
		if not scene._busy and i > 40:
			break
	await settle()
	check(not mid and absf(rl.cloud_drawn_col() - 2.0) < 0.01 and rl.cloud.frame == 0,
		"die Wolke springt und steht auf Bild 1")
	await fixture("dunkel")
	await step(1)
	var dl: Node = room().dark_layer
	var wf := {}
	for i in 40:
		await process_frame
		wf[[dl.warn_frame(), dl.edge_frame()]] = true
	check(dl.warns() and wf.size() == 1 and wf.has([0, 0]), "Ansage und Rand der Dunkelheit stehen auf Bild 1")
	scene.act_throw(v(6, 1))
	var part := false
	for i in 600:
		await process_frame
		part = part or dl.eating(v(7, 1))
		if not scene._busy:
			break
	await settle()
	check(dl.alpha_of(v(7, 1)) == 1.0 and not part and dl.eats == 0, "die neue dunkle Zelle steht sofort (kein `dunkel_frisst`)")
	gs.settings["reduce_motion"] = false

# ---------------------------------------------------------------- Tod

func _deaths() -> void:
	print("Tod im Regen, Tod im Dunkeln")
	var own: Array = load("res://scripts/puzzle/level_animator.gd").DEATH_OWN
	check(own.has("rain") and own.has("dark"), "DEATH_OWN nennt rain und dark")
	await fixture("regen_dach")
	await step(1)
	await step(1)
	var before: String = scene.state.key()
	scene.anim.last_death = ""
	scene.act_walk([["m", -1]])
	var melt := false
	var hidden := false
	var gone := false
	var melt_frames := {}
	for i in 900:
		await process_frame
		var fx: Node = room()._objects.get_node_or_null("TodRegen")
		if fx != null and not fx.is_queued_for_deletion():
			melt = melt or fx.strip == "tod_regen"
			melt_frames[fx.frame] = true
			gone = gone or scene.player_sprite.modulate.a < 0.01
		hidden = hidden or (scene.state.dead and not mark_shown())
		if not scene._busy and not scene.state.dead:
			break
	await settle()
	check(scene.anim.last_death == "rain" and melt and melt_frames.size() >= 4 and gone,
		"Zähler null: `tod_regen` läuft an Inkys Stelle (%d Bilder), er selbst ist weg" % melt_frames.size())
	check(hidden, "beim Tod ist die Anzeige weg")
	check(not scene.state.dead and scene.state.player == v(1, 3) and scene.player_node.visible
		and scene.player_sprite.modulate.a > 0.2
		and is_equal_approx(absf(scene.player_sprite.scale.y), absf(scene.player_scale.y))
		and room()._objects.get_node_or_null("TodRegen") == null,
		"danach beginnt der Raum neu, Inky steht ganz da")
	check(mark_shown() and mark().count == 3 and rain_ok(), "Zähler wieder 3")
	await key(KEY_Z)
	check(scene.state.key() == before, "Undo stellt den Zustand vor dem Tod wieder her")

	await fixture("dunkel")
	await put_inky(v(6, 1))
	await step(1)
	before = scene.state.key()
	scene.anim.last_death = ""
	var dl: Node = room().dark_layer
	scene.act_throw(v(5, 1))
	var closing := false
	var first := -1
	var bright := false
	var dark_frames := {}
	for i in 900:
		await process_frame
		var fx: Node = room()._objects.get_node_or_null("TodDunkel")
		if fx != null and not fx.is_queued_for_deletion():
			closing = closing or (fx.strip == "tod_dunkel" and fx.z_index > dl.fill.z_index
				and fx.position.is_equal_approx(room().grid.cell_center(v(7, 1))))
			if first < 0:
				first = fx.frame
			dark_frames[fx.frame] = true
			bright = bright or (dl.covered_cell() == v(7, 1) and not dl.shown(v(7, 1)) and scene.player_sprite.modulate.a < 0.01)
		if not scene._busy and not scene.state.dead:
			break
	await settle()
	check(scene.anim.last_death == "dark" and closing and first == 0 and dark_frames.size() >= 4 and bright,
		"die Dunkelheit nimmt Inkys Zelle: `tod_dunkel` schließt sich über ihr (%d Bilder), die Kachel wartet darunter" % dark_frames.size())
	check(room()._objects.get_node_or_null("TodDunkel") == null and dl.covered_cell() == v(-1, -1),
		"nach dem Neubeginn ist das Bild weg")
	check(not scene.state.dead and scene.player_node.visible and scene.player_sprite.modulate.a > 0.2
		and scene.player_sprite.modulate.r > 0.9
		and is_equal_approx(absf(scene.player_sprite.scale.y), absf(scene.player_scale.y))
		and room().dark_layer.dark_cells() == [v(8, 1)], "danach beginnt der Raum neu")
	await key(KEY_Z)
	check(scene.state.key() == before, "Undo stellt den Zustand vor dem Tod wieder her")

	# Inky geht selbst ins Dunkel (T2, 2.4): dasselbe Bild, ab dem dritten
	await fixture("dunkel")
	dl = room().dark_layer
	await step(1)
	await step(1)
	await step(1)
	check(scene.state.player == v(6, 1) and scene.state.dark.has(v(7, 1)) and not scene.state.dead, "Inky steht vor dem Dunkel")
	scene.anim.last_death = ""
	scene.act_walk([["m", 1]])
	first = -1
	for i in 900:
		await process_frame
		var fx: Node = room()._objects.get_node_or_null("TodDunkel")
		if fx != null and first < 0 and not fx.is_queued_for_deletion():
			first = fx.frame
		if not scene._busy and not scene.state.dead:
			break
	await settle()
	check(scene.anim.last_death == "dark" and first == 2, "Inky geht ins Dunkel: Tod dark, `tod_dunkel` ab Bild 3 (das Dunkel umschließt ihn schon)")
	check(not scene.state.dead and scene.state.player == v(3, 1) and scene.player_node.visible
		and scene.player_sprite.modulate.a > 0.2 and dl.dark_cells() == [v(8, 1)], "danach beginnt der Raum neu")

	# beides zusammen in einer anderen Welt: läuft ohne Fehler durch
	await fixture("dunkel_regen", 2)
	check(room().rain_layer != null and room().dark_layer != null and rain_ok(), "Regen und Dunkelheit in einem Raum (Welt 2)")
	await step(1)
	await step(1)
	check(room().dark_layer.warns() and rain_ok() and room().paper_at(v(3, 2)).look() == 1, "Ansage, Regen, Weichpapier zugleich")
	await step(1)
	await settle()
	check(rain_ok(), "nach dem Schritt der Dunkelheit stimmt der Regen (sie ist ein Dach)")

# ---------------------------------------------------------------- Lauf T2: Haken

func _hook() -> void:
	print("Haken")
	var ra: GDScript = load("res://scripts/puzzle/rain_art.gd")
	var es: GDScript = load("res://scripts/puzzle/echo_sprite.gd")
	await fixture2("haken")
	var a: Node = room().paper_at(v(3, 1))
	var b: Node = room().paper_at(v(4, 1))
	check(room().has_hook and a != null and b != null and a.art.strip == "haken" and not a.loaded() and a.art.frame == 0
		and b.art.frame == 0, "leer: Bild 1 von `haken`")
	check(is_equal_approx(ra.HOOK_DROP, CS * 6.0 / 144.0), "ein Echo am Haken hängt 6 px von 144 tiefer (%.1f px in der Zelle)" % ra.HOOK_DROP)
	check(mark_shown() and room().rain_layer.has_rain(v(3, 2)), "vorher regnet es unter dem Haken, Inky ist nass")
	await throw_at(v(3, 1))
	var e: Node = echo(v(3, 1))
	check(scene.state.wet.get(v(3, 1), -1) == 3 and e != null and e.wet and e.gloss.visible and e.drops.count == 3,
		"Echo am Haken im Regen: nass, Zähler 3, Auflage")
	check(a.loaded() and a.art.frame == 1 and not b.loaded() and b.art.frame == 0, "belastet: Bild 2")
	check(e != null and is_equal_approx(float(e.get_meta("sink", 0.0)), ra.HOOK_DROP)
		and is_equal_approx(e.fig.position.y, es.art_offset().y + ra.HOOK_DROP)
		and is_equal_approx(e.gloss.position.y, ra.HOOK_DROP)
		and e.position.is_equal_approx(room().grid.cell_center(v(3, 1))),
		"das hängende Echo ist 6 px (von 144) tiefer gezeichnet, Auflage mit ihm")
	check(rain_ok() and not room().rain_layer.has_rain(v(3, 2)) and not room().rain_layer.has_rain(v(3, 3))
		and not mark_shown() and scene.state.rain_inky == 3, "darunter bleibt es trocken, auch für Inky")
	check(is_equal_approx(scene.cargo_drop(v(3, 1)), ra.HOOK_DROP) and is_equal_approx(scene.cargo_drop(v(3, 0)), 0.0)
		and is_equal_approx(scene.support_drop(v(3, 1)), es.head_drop() + ra.HOOK_DROP),
		"wer auf dem hängenden Echo steht, steht mit ihm tiefer")
	await throw_at(v(4, 1))
	var e2: Node = echo(v(4, 1))
	check(scene.state.statues.has(v(4, 1)) and e2 != null and not e2.wet and not e2.gloss.visible
		and b.loaded() and b.art.frame == 1 and is_equal_approx(float(e2.get_meta("sink", 0.0)), ra.HOOK_DROP),
		"Echo am Haken unter dem Dach: trocken, hängt, 6 px tiefer")
	await key(KEY_Z)
	await key(KEY_Z)
	check(not a.loaded() and a.art.frame == 0 and not b.loaded() and echo_count() == 0 and mark_shown(),
		"Undo: beide Haken leer, es regnet wieder auf Inky")
	await throw_at(v(3, 0))
	check(scene.state.wet.has(v(3, 1)) and echo(v(3, 1)) != null and a.loaded()
		and is_equal_approx(float(echo(v(3, 1)).get_meta("sink", 0.0)), ra.HOOK_DROP),
		"von oben hineingefallen: bleibt hängen")
	await suck_at(v(3, 1))
	check(not a.loaded() and a.art.frame == 0 and echo(v(3, 1)) == null, "zurückgeholt: Haken wieder leer")
	await key(KEY_R)
	check(not a.loaded() and not b.loaded(), "Neustart: leer")

# ---------------------------------------------------------------- Lauf T2: end: dark

func _end_dark() -> void:
	print("end: dark")
	var bank: Node = root.get_node("SoundBank")
	bank.log_enabled = true
	bank.played.clear()
	bank.asked.clear()
	bank.hushed.clear()
	await fixture2("end_dunkel")
	var dl: Node = room().dark_layer
	check(scene.data.end_dark and bank.hush, "Raum mit end: dark: Stille ist an")
	await step(1)
	await step(1)
	check(scene.state.dark.has(v(6, 1)) and scene.state.player == v(5, 1) and not scene.state.won, "das Dunkel steht neben Inky")
	scene.act_walk([["m", 1]])
	var seen := false
	var hidden := false
	var first := -1
	var alone := false
	for i in 1200:
		await process_frame
		var fx: Node = room()._objects.get_node_or_null("TodDunkel")
		if fx != null and not fx.is_queued_for_deletion():
			seen = seen or fx.strip == "tod_dunkel"
			if first < 0:
				first = fx.frame
			hidden = hidden or not scene.player_node.visible
			# die Träne steht allein: letztes Bild, der Raum gilt noch nicht als geschafft
			alone = alone or (fx.frame == 5 and not fx.is_playing_once() and not scene.level_done)
		if scene.level_done:
			break
	await settle()
	var tear: Node = room()._objects.get_node_or_null("TodDunkel")
	check(scene.state.won and not scene.state.dead and scene.anim.dark_ends == 1 and scene.anim.last_death == "",
		"Inky geht ins Dunkel: Ereignis dark_end, gewonnen, kein Tod")
	check(seen and hidden and first == 2, "`tod_dunkel` läuft als Schlussbild, Inky selbst ist weg")
	check(alone, "danach steht die Träne allein, bevor der Raum als geschafft gilt")
	check(tear != null and tear.frame == 5 and dl.covered_cell() == v(6, 1) and not scene.player_node.visible,
		"die Träne bleibt stehen")
	check(scene.level_done and scene.hud.win_overlay != null, "danach der gewohnte Ablauf: Raum und Level geschafft")
	check(bank.played.is_empty() and bank.hushed.has("step") and bank.hushed.has("level_clear"),
		"im Abschlussraum klingt nichts (%d Töne unterdrückt)" % bank.hushed.size())
	scene.replay_level()
	await settle()
	check(not scene.state.won and scene.player_node.visible and scene.player_sprite.modulate.a > 0.2
		and room()._objects.get_node_or_null("TodDunkel") == null and dl.covered_cell() == v(-1, -1)
		and dl.dark_cells() == [v(7, 1)] and dl.shown(v(7, 1)), "noch einmal spielen: Der Raum steht wieder wie am Anfang")

	# das Dunkel erreicht Inky
	await fixture2("end_dunkel")
	dl = room().dark_layer
	await put_inky(v(6, 1))
	await throw_at(v(5, 1))
	scene.act_suck(v(5, 1))
	first = -1
	var waited := false
	for i in 1200:
		await process_frame
		var fx: Node = room()._objects.get_node_or_null("TodDunkel")
		if fx != null and first < 0 and not fx.is_queued_for_deletion():
			first = fx.frame
			waited = not dl.shown(v(6, 1)) and not dl.eating(v(6, 1))
		if scene.level_done:
			break
	await settle()
	check(scene.state.won and scene.state.dark.has(v(6, 1)) and first == 0 and waited and scene.anim.dark_ends == 1,
		"das Dunkel erreicht Inky: dark_end, `tod_dunkel` von Bild 1 an über seiner Zelle")
	check(dl.shown(v(8, 1)) and dl.covered_cell() == v(6, 1), "die anderen neuen Zellen sind dunkel geworden")
	await fixture("regen_dach")
	check(not bank.hush, "im nächsten Raum ist die Stille aus")
	bank.log_enabled = false

# ---------------------------------------------------------------- Lauf T2: Hintergrund, Kopfzeile, Vorhang, Ton, Karten, Geschichte

func _backdrop() -> void:
	print("Dunkel als Bild (5.3)")
	var bd: GDScript = load("res://scripts/puzzle/level_backdrop.gd")
	var steps: Array = []
	var even := true
	for l in range(1, 14):
		steps.append(snappedf(bd.dark_alpha(l), 0.001))
		even = even and is_equal_approx(bd.dark_alpha(l), minf(float(l - 1) * 0.1, 1.0))
	check(even, "Deckkraft Level 1 bis 13 in elf gleichen Stufen: %s" % str(steps))
	check(bd.dark_level("w04_05") == 5 and bd.dark_level("w04_12") == 12 and bd.dark_level("regen_dach") == 0,
		"die Nummer kommt aus der Level-ID")
	await fixture("regen_dach", 4)
	check(scene.backdrop.dark != null and not scene.backdrop.dark.visible, "Thema Welt 4 ohne Levelnummer: Ebene da, unsichtbar")
	for l: int in [1, 6, 11, 13]:
		bd.dark_level_override = l
		await fixture("regen_dach", 4)
		var layer: Node = scene.backdrop.dark
		check(layer != null and is_equal_approx(layer.modulate.a, bd.dark_alpha(l)) and layer.visible == (l > 1),
			"Level %d: Deckkraft %.1f" % [l, layer.modulate.a])
		if l == 11:
			check(scene.backdrop.layer == -1 and layer.get_index() == scene.backdrop.get_child_count() - 1
				and layer.material != null and layer.tex.resource_path.ends_with("w4_dunkel_rand_hintergrund.png"),
				"die Ebene liegt über allen Hintergrund-Ebenen und hinter dem Spielfeld, im Feld ausgeblendet")
			check(is_equal_approx(float(layer.material.get_shader_parameter("inside")), bd.FIELD_DARK) and bd.FIELD_DARK <= 0.2,
				"im Spielfeld bleibt höchstens %.0f %% davon" % (bd.FIELD_DARK * 100.0))
	bd.dark_level_override = 0
	if FileAccess.file_exists("res://levels/w04_05.level"):
		cls.theme_override_world = 0
		cls.next_level_path = "res://levels/w04_05.level"
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await process_frame
		await process_frame
		scene = current_scene
		scene.hud.hide_notes()
		check(scene.backdrop.dark != null and is_equal_approx(scene.backdrop.dark.modulate.a, 0.4),
			"Level w04_05 im Spiel: Deckkraft 0,4")
	await fixture("regen_dach", 1)
	check(scene.backdrop.dark == null, "andere Welt: keine Ebene")

func _hud_blot() -> void:
	print("Kopfzeile: Tinte auf dem Löschblatt")
	await fixture("loeschblatt")
	var drops = scene.hud.ink_row.drops
	check(drops.blotted() == 0 and scene.blot_ink() == 0, "am Anfang: kein Blatt-Zeichen")
	await throw_at(v(4, 2))
	check(drops.blotted() == 0 and drops._bound == 1, "Echo neben dem Löschblatt: zurückholbar, kein Blatt-Zeichen")
	await throw_at(v(3, 2))
	check(scene.blot_ink() == 1 and drops.blotted() == 1 and drops._bound == 1 and drops._spent == 2,
		"Echo auf dem Löschblatt: ein Tropfen mit Blatt, einer zurückholbar")
	await key(KEY_Z)
	check(drops.blotted() == 0, "Undo: Zeichen weg")
	# verlorene Tinte bleibt der Klecks: Dunkelheit frisst ein Echo
	await fixture("dunkel")
	await step(1)
	await throw_at(v(6, 1))
	await step(-1)
	await step(-1)
	drops = scene.hud.ink_row.drops
	check(scene.state.spent == 1 and drops._spent == 1 and drops._bound == 0 and drops.blotted() == 0,
		"verlorene Tinte: weder zurückholbar noch Blatt, also durchgestrichen")

func _wipe() -> void:
	print("Raumwechsel: Regenvorhang")
	await fixture("regen_dach", 4)
	var w: Node = scene.wipe
	check(w.get_script().resource_path.ends_with("rain_wipe.gd") and scene.theme_res.rain_wipe and not scene.theme_res.scroll_wipe,
		"Thema Welt 4: Regenvorhang")
	check(not w.is_running() and w.covered() == 0.0, "in Ruhe: nichts verdeckt")
	var tw: Tween = scene.create_tween()
	w.cover(tw)
	var part := false
	for i in 600:
		await process_frame
		part = part or (w.covered() > 0.1 and w.covered() < 0.9)
		if not tw.is_running():
			break
	check(part and is_equal_approx(w.covered(), 1.0) and w.is_running(), "er fällt von oben, bis alles verdeckt ist")
	check(is_equal_approx(w._edge(1.0, 0.0, 800.0), 800.0) and w._edge(1.0, 1.0, 800.0) > 800.0
		and w._edge(0.0, 0.0, 800.0) < 0.0 and is_equal_approx(w._edge(0.0, 1.0, 800.0), 0.0),
		"zu: jede Strähne reicht bis unten; offen: keine ist im Bild")
	w.reveal()
	part = false
	for i in 600:
		await process_frame
		part = part or (w.covered() > 0.1 and w.covered() < 0.9)
		if not w.is_running():
			break
	check(part and not w.is_running() and w.covered() == 0.0, "danach fällt er unten hinaus und ist weg")
	gs.settings["reduce_motion"] = true
	tw = scene.create_tween()
	tw.tween_interval(0.01)
	w.cover(tw)
	await create_timer(0.1).timeout
	check(w.covered() == 0.0, "Bewegung reduzieren: kein Vorhang (Papier blendet aus wie beim Tintenwisch)")
	w.reveal()
	await create_timer(0.4).timeout
	check(not w.is_running(), "und das Ausblenden endet")
	gs.settings["reduce_motion"] = false
	await fixture("regen_dach", 1)
	check(scene.wipe.get_script().resource_path.ends_with("ink_wipe.gd"), "Welt 1: weiter der Tintenwisch")
	if FileAccess.file_exists("res://levels/w04_01.level"):
		# ein echter Raumwechsel in Welt 4 läuft durch
		cls.theme_override_world = 0
		cls.next_level_path = "res://levels/w04_01.level"
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await process_frame
		await process_frame
		scene = current_scene
		scene.hud.hide_notes()
		if scene.rooms.size() > 1:
			check(scene.wipe.get_script().resource_path.ends_with("rain_wipe.gd"), "Level w04_01: Regenvorhang")
			scene._room_won({})
			var ran := false
			for i in 1200:
				await process_frame
				ran = ran or scene.wipe.covered() > 0.5
				if scene.room_index == 1 and not scene.wipe.is_running() and not scene._transitioning:
					break
			check(ran and scene.room_index == 1 and not scene.wipe.is_running(), "Raumwechsel in w04_01: Vorhang zu, neuer Raum, Vorhang weg")

func _sound() -> void:
	print("Ton-Slots (stumm)")
	var bank: Node = root.get_node("SoundBank")
	for slot: String in ["wash_out", "soft_tear", "blot", "dark_step"]:
		check(bank.SLOTS.has(slot) and bank.path_for(slot, 4) == "" and bank.path_for(slot, 0) == "" and bank.tier_of(slot) == 1,
			"Slot %s: angelegt, ohne Datei (stumm), Stufe Mechanik" % slot)
	check(bank.EVENT_SLOTS.get("washed") == "wash_out" and bank.EVENT_SLOTS.get("soft_tear") == "soft_tear"
		and bank.EVENT_SLOTS.get("dark") == "dark_step", "Regelereignisse washed, soft_tear, dark rufen ihre Slots")
	bank.log_enabled = true
	bank.asked.clear()
	bank.played.clear()
	await fixture("regen_1")
	await throw_at(v(4, 2))
	await step(1)
	check(bank.asked.has("wash_out"), "Echo verläuft: wash_out gerufen")
	await fixture("weichpapier")
	await step(1)
	await step(1)
	await step(1)
	check(bank.asked.has("soft_tear"), "Weichpapier reißt: soft_tear gerufen")
	await fixture("loeschblatt")
	await throw_at(v(3, 2))
	check(bank.asked.has("blot"), "Echo auf dem Löschblatt: blot gerufen")
	await fixture("dunkel")
	await step(1)
	await step(1)
	check(bank.asked.has("dark_step"), "Schritt der Dunkelheit: dark_step gerufen")
	var silent := true
	for p: Dictionary in bank.played:
		silent = silent and not ["wash_out", "soft_tear", "blot", "dark_step"].has(p["slot"])
	check(silent, "keiner der vier hat einen Klang gespielt")
	var music: Node = root.get_node("Music")
	check(not music.has_world(4), "Welt 4 bleibt ohne Musik")
	bank.log_enabled = false

func _notes_story() -> void:
	print("Erklärkarten und Geschichte")
	var notes: GDScript = load("res://scripts/universally/notes.gd")
	var ids: Array = Array(notes.ids())
	var six := ["regen", "nass_schieben", "haken", "weichpapier", "loeschblatt", "wolke", "dunkel"]
	var at := ids.find("regen")
	check(at >= 0 and ids.slice(at, at + 7) == six and ids[at + 7] == "pinsel",
		"sieben Karten der Welt 4 vor `pinsel`, `nass_schieben` vor `haken`: %s" % str(ids.slice(at, at + 7)))
	check(notes.title("nass_schieben") == "Nass schieben", "Karte nass_schieben heißt „Nass schieben“")
	for id: String in six:
		var words: int = notes.text(id).split(" ", false).size()
		check(notes.has(id) and words >= 3 and words <= notes.MAX_WORDS, "Karte %s: „%s“ (%d Wörter)" % [id, notes.text(id), words])
		check(ResourceLoader.exists("res://textures/notes/%s.png" % id), "Karte %s hat ein Bild (Platzhalter)" % id)
	var story: GDScript = load("res://scripts/universally/story.gd")
	var places: Array = []
	var filled := true
	for l in range(1, 14):
		var id := "w04_%02d" % l
		if story.scrap_number(id) > 0:
			places.append(l)
		# Lauf T7, A2: jeder Platz trägt Kikis Text, kein Platzhalter mehr
		var k: int = story.scrap_number(id)
		var text: String = story.scrap_text(id)
		filled = filled and (text != "" and not text.begins_with("[Fetzen") if k > 0 else text == "")
	check(places == [1, 3, 5, 7, 9, 12], "Plätze für sechs Fetzen in Level %s" % str(places))
	check(filled, "alle Plätze tragen einen Text, keiner den Platzhalter")
	check(story.SEQUENCES.has("welt4") and story.frames("welt4").size() == 3 and story.sequence_after("w04_12") == "welt4",
		"Bildfolge welt4: 3 Bilder, spielt nach dem Abschlusslevel")

# ---------------------------------------------------------------- Lauf T3: nasse Gestalt

func _t3_wet_form() -> void:
	print("T3: nasses Echo als eigene Gestalt in Skin-Farbe")
	var skins: GDScript = load("res://scripts/universally/skins.gd")
	var es: GDScript = load("res://scripts/puzzle/echo_sprite.gd")
	for id: String in ["schwarz", "regen", "bleistift"]:
		wear(id)
		check(skins.current()["id"] == id, "Skin %s ist gewählt" % id)
		await fixture3("nass_trocken")
		# erst das trockene unter dem Dach, dann das nasse daneben im Regen
		await step(1)
		await throw_at(v(4, 3))
		await throw_at(v(3, 3))
		var wet_e: Node = echo(v(3, 3))
		var dry_e: Node = echo(v(4, 3))
		var ink: Color = skins.color_of(id)
		check(scene.state.wet.has(v(3, 3)) and scene.state.statues.has(v(4, 3)) and wet_e != null and dry_e != null,
			"%s: nasses Echo im Regen, trockenes unter dem Dach" % id)
		if wet_e == null or dry_e == null:
			continue
		check(wet_e.rain_wet() and wet_e.wet_form.visible and not wet_e.fig.visible and wet_e.gloss.visible,
			"%s: das nasse zeigt `echo_nass_form` und die Auflage, nicht das Echo-Bild" % id)
		# Lauf N3: mit Skin ist die Form im Stil des Skins gebacken (Farbe steckt im Bild), Modulate Weiß
		var tone := Color.WHITE if id != "schwarz" else Color(ink.r, ink.g, ink.b, 1.0)
		check(wet_e.wet_form.modulate.is_equal_approx(tone)
			and wet_e.wet_form.modulate.is_equal_approx(es.wet_tone()) and wet_e.wet_form.material == null,
			"%s: die Form trägt die Skin-Farbe (%s)" % [id, wet_e.wet_form.modulate.to_html(false)])
		check(wet_e.gloss.modulate == Color.WHITE and wet_e.gloss.material == null,
			"%s: die Auflage ist nicht eingefärbt" % id)
		check(not dry_e.rain_wet() and dry_e.fig.visible and not dry_e.wet_form.visible and not dry_e.gloss.visible,
			"%s: das trockene zeigt das Echo-Bild, keine nasse Gestalt" % id)
		var seen := {}
		var until := Time.get_ticks_msec() + 800
		while Time.get_ticks_msec() < until:
			await process_frame
			seen[wet_e.wet_form.frame] = true
		check(seen.size() >= 3, "%s: die Form läuft als Schleife (%d Bilder): der Umriss schwimmt" % [id, seen.size()])
	# solange es wächst, gilt das Echo-Bild; steht es, die nasse Gestalt
	wear("rot")
	await fixture3("nass_trocken")
	scene.act_throw(v(3, 3))
	var grew := false
	for i in 900:
		await process_frame
		var e: Node = echo(v(3, 3))
		if e != null and e.phase == "spawn":
			grew = grew or (e.fig.visible and not e.wet_form.visible and not e.gloss.visible)
		if not scene._busy and e != null and e.phase == "wet":
			break
	await settle()
	check(grew and echo(v(3, 3)).wet_form.visible and not echo(v(3, 3)).fig.visible,
		"beim Wachsen aus der Lache das Echo-Bild, danach die nasse Gestalt")
	await key(KEY_Z)
	check(echo(v(3, 3)) == null, "Undo: das nasse Echo ist weg")
	# Welt 5 und jeder Raum ohne Regen: `wet: on` zeigt das Echo-Bild wie bisher
	await fixture3("nass_ohne_regen", 5)
	await throw_at(v(3, 1))
	var w5: Node = echo(v(3, 1))
	check(scene.state.wet.has(v(3, 1)) and w5 != null and w5.wet and w5.fig.visible and not w5.wet_form.visible
		and not w5.gloss.visible and w5.drops.visible and w5.drops.rain == 0,
		"Welt 5, `wet: on` ohne Regen: unverändert das nasse Echo-Bild des Skins mit `nass_anzeige`")
	wear("schwarz")

# ---------------------------------------------------------------- Lauf T3: Stufen des Dunkels

func _t3_stages() -> void:
	print("T3: Stufen des Dunkels")
	var ra: GDScript = load("res://scripts/puzzle/rain_art.gd")
	var dlc: GDScript = ra.DarkLayer
	check(load("res://scripts/puzzle/object_art.gd").frames("dunkel_stufe") == 4, "`dunkel_stufe` hat vier Bilder")
	check(dlc.stage_for(1) == 3 and dlc.stage_for(2) == 2 and dlc.stage_for(3) == 1 and dlc.stage_for(4) == 0
		and dlc.stage_for(5) == -1 and dlc.stage_for(0) == -1 and dlc.stage_for(-1) == -1,
		"Bild 4 = der nächste Zug frisst, Bild 3 = noch zwei, Bild 2 = noch drei, Bild 1 = noch vier, davor nichts")
	# [Raum, k, erwartete Bilder vor jeder Aktion bis zum Schritt]
	for spec: Array in [["dunkel", 2, [2, 3]], ["dunkel_rand", 3, [1, 2, 3]], ["dunkel_4", 4, [0, 1, 2, 3]],
			["dunkel_6", 6, [-1, -1, 0, 1, 2, 3]]]:
		var k: int = spec[1]
		if str(spec[0]) == "dunkel":
			await fixture("dunkel")
		elif str(spec[0]) == "dunkel_rand":
			await fixture2("dunkel_rand")
		else:
			await fixture3(str(spec[0]))
		var dl: Node = room().dark_layer
		var want: Array = spec[2]
		var got: Array = []
		var warn_ok := true
		var cells_ok := true
		var dir := 1
		for i in k:
			got.append(dl.stage_frame())
			warn_ok = warn_ok and dl.warns() == (i == k - 1)
			cells_ok = cells_ok and (dl.next_cells().is_empty() == (int(want[i]) < 0))
			if i < k - 1:
				# hin und her gehen, weit weg vom Dunkel
				var before: Vector2i = scene.state.player
				await step(dir)
				if scene.state.player == before:
					dir = -dir
					await step(dir)
				dir = -dir
		check(got == want, "dark %d: Bilder von `dunkel_stufe` vor jeder Aktion %s (erwartet %s)" % [k, str(got), str(want)])
		check(warn_ok, "dark %d: `dunkel_ansage` pulsiert nur in der letzten Stufe" % k)
		check(cells_ok and Rules.dark_steps_left(scene.data, scene.state) == 1,
			"dark %d: Stufe genau auf den Zellen, nach denen das Dunkel greift" % k)
		var grow: Array = dl.next_cells()
		await step(dir)
		await settle()
		var took := true
		for c: Vector2i in grow:
			took = took and scene.state.dark.has(c)
		check(took and not grow.is_empty() and dl.stage_frame() == dlc.stage_for(k) and not dl.warns(),
			"dark %d: nach dem Schritt sind diese Zellen dunkel, die Stufe beginnt neu (Bild %d)" % [k, dlc.stage_for(k) + 1])
		await key(KEY_Z)
		check(dl.stage_frame() == 3 and dl.warns() and dl.next_cells() == grow, "dark %d: Undo stellt die letzte Stufe wieder her" % k)
		await key(KEY_R)
		check(dl.stage_frame() == int(want[0]) and dl.warns() == (k == 1), "dark %d: Neustart, Stufe wie am Anfang" % k)
	# Bewegung reduzieren: Stufe steht, wie sie ist
	gs.settings["reduce_motion"] = true
	await fixture3("dunkel_4")
	await step(-1)
	check(room().dark_layer.stage_frame() == 1, "Bewegung reduzieren: die Stufe zeigt dasselbe Bild")
	gs.settings["reduce_motion"] = false

# ---------------------------------------------------------------- Lauf T3: Pfeil am nassen Echo

func push_hint() -> Node:
	return room().get_node_or_null("PushHint")

func arrow_on(cell: Vector2i, dir: int) -> bool:
	var h := push_hint()
	return h != null and h.shown() and h.visible and h.cell == cell and h.dir == dir

func no_arrow() -> bool:
	var h := push_hint()
	return h == null or (not h.shown() and not h.visible)

func _t3_push() -> void:
	print("T3: Pfeil am nassen Echo")
	var ra: GDScript = load("res://scripts/puzzle/rain_art.gd")
	await fixture3("nass_schieben")
	check(no_arrow(), "ohne Echo kein Pfeil")
	await throw_at(v(4, 2))
	check(scene.state.wet.has(v(4, 2)) and no_arrow(), "nasses Echo zwei Zellen weiter: kein Pfeil")
	await step(1)
	check(no_arrow() and scene.state.player == v(2, 2), "noch eine Zelle Abstand: kein Pfeil")
	await step(1)
	await process_frame
	check(scene.state.player == v(3, 2) and ra.push_dir(scene.data, scene.state, v(4, 2)) == 1 and arrow_on(v(4, 2), 1),
		"Inky direkt links neben dem nassen Echo: Pfeil nach rechts am Echo")
	var h := push_hint()
	var c: Vector2 = room().grid.cell_center(v(4, 2))
	check(h != null and h.position.x > c.x + CS * 0.2 and h.position.x < c.x + CS * 0.6
		and absf(h.position.y - c.y) < CS * 0.4 and h.z_index == 4,
		"er sitzt an der Seite, zu der das Echo rutscht, auf Höhe der Gestalt")
	var xs := {}
	var until := Time.get_ticks_msec() + 900
	while Time.get_ticks_msec() < until:
		await process_frame
		xs[snappedf(h.position.x, 0.5)] = true
	check(xs.size() >= 3, "er wippt in Schubrichtung (%d Lagen)" % xs.size())
	# während der Aktion ist er weg
	scene.act_walk([["m", 1]])
	await process_frame
	var hidden_busy: bool = scene._busy and not h.shown() and not h.visible
	await settle()
	check(hidden_busy, "solange die Aktion läuft, ist der Pfeil weg")
	check(scene.state.wet.has(v(5, 2)) and scene.state.player == v(4, 2) and arrow_on(v(5, 2), 1),
		"nach dem Schub: Das Echo steht eine Zelle weiter, der Pfeil sitzt wieder an ihm")
	await step(1)
	check(scene.state.wet.has(v(6, 2)) and scene.state.player == v(5, 2)
		and ra.push_dir(scene.data, scene.state, v(6, 2)) == 0 and no_arrow(),
		"das Echo steht vor der Wand: Ein Schritt schiebt es nicht, kein Pfeil")
	await key(KEY_Z)
	await process_frame
	check(arrow_on(v(5, 2), 1), "Undo: der Pfeil ist wieder da")
	# von rechts: Pfeil nach links
	await put_inky(v(6, 2))
	await process_frame
	check(ra.push_dir(scene.data, scene.state, v(5, 2)) == -1 and arrow_on(v(5, 2), -1),
		"Inky rechts neben dem nassen Echo: Pfeil nach links")
	check(push_hint().position.x < room().grid.cell_center(v(5, 2)).x - CS * 0.2, "er sitzt dann links am Echo")
	await key(KEY_R)
	await process_frame
	check(no_arrow(), "Neustart: kein Pfeil")
	# trockenes Echo: kein Pfeil
	await throw_at(v(3, 2))
	await step(1)
	check(scene.state.statues.has(v(3, 2)) and scene.state.player == v(2, 2) and no_arrow(),
		"neben einem trockenen Echo: kein Pfeil")
	# Bewegung reduzieren: Pfeil steht
	gs.settings["reduce_motion"] = true
	await fixture3("nass_schieben")
	await throw_at(v(4, 2))
	await step(1)
	await step(1)
	await process_frame
	h = push_hint()
	xs = {}
	until = Time.get_ticks_msec() + 500
	while Time.get_ticks_msec() < until:
		await process_frame
		xs[snappedf(h.position.x, 0.5)] = true
	check(arrow_on(v(4, 2), 1) and xs.size() == 1, "Bewegung reduzieren: der Pfeil steht still")
	gs.settings["reduce_motion"] = false
	# andere Welt, nass ohne Regen (`wet: on`)
	await fixture3("nass_ohne_regen", 5)
	await throw_at(v(3, 1))
	await step(1)
	await process_frame
	check(scene.state.wet.has(v(3, 1)) and scene.state.player == v(2, 1) and arrow_on(v(3, 1), 1),
		"Welt 5, `wet: on`: derselbe Pfeil am nassen Echo")
	await step(-1)
	await step(1)
	await process_frame
	check(not scene.state.wet.has(v(3, 1)) and no_arrow(), "ist es getrocknet, ist der Pfeil weg")

# ---------------------------------------------------------------- Lauf T3: Tipp

func open_keep_notes(path: String, world := 4) -> void:
	cls.theme_override_world = world
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene

func _t3_tip() -> void:
	print("T3: Tipp oben in der Mitte")
	var notes: GDScript = load("res://scripts/universally/notes.gd")
	var tip: String = notes.tip("nass_schieben")
	var words: int = tip.split(" ", false).size()
	check(tip != "" and words <= notes.MAX_WORDS and notes.tip_done("nass_schieben") == "push_wet",
		"Karte nass_schieben hat einen Tipp: „%s“ (%d Wörter)" % [tip, words])
	check(notes.tip("regen") == "" and notes.tip("gibtesnicht") == "", "Karten ohne Feld `tip` haben keinen")
	gs.notes = {}
	await open_keep_notes(FIX3 + "nass_schieben.txt")
	var hud: Node = scene.hud
	check(scene.tip_id() == "nass_schieben" and hud.tip_text() == tip and gs.note_seen("_tipp_nass_schieben"),
		"erstes Betreten: Der Tipp gehört zum Raum und ist im Spielstand vermerkt")
	check(hud.notes_visible() and not hud.tip_visible(), "solange die Erklärkarte liegt, steht der Tipp nicht darunter")
	await throw_at(v(4, 2))
	await create_timer(0.4).timeout
	var view: Vector2 = scene.get_viewport_rect().size
	var r: Rect2 = hud.tip_slip.get_global_rect()
	check(not hud.notes_visible() and hud.tip_visible() and hud.tip_slip.modulate.a > 0.95 and hud.tip_slip.label.text == tip,
		"nach der ersten Aktion ist die Karte weg und der Tipp steht da")
	check(absf(r.get_center().x - view.x * 0.5) < 2.0 and r.position.y >= hud_cls.card_top(view)
		and r.end.y < hud_cls.card_top(view) + 110.0 and r.position.x >= 0.0 and r.end.x <= view.x,
		"oben in der Mitte, direkt unter der Kopfzeile, ganz im Bild (%s)" % str(r))
	hud.message("Raumanfang")
	await process_frame
	check(hud.tip_visible() and hud.tip_text() == tip and hud.feedback.text == "Raumanfang",
		"eine Meldung (unten) nimmt den Tipp nicht weg")
	scene._toggle_notes()
	await create_timer(0.3).timeout
	check(hud.notes_visible() and not hud.tip_visible() and hud.tip_slip.modulate.a < 0.05, "Karte über das Fragezeichen: Der Tipp weicht ihr")
	scene._toggle_notes()
	await create_timer(0.3).timeout
	check(hud.tip_visible() and hud.tip_slip.modulate.a > 0.95, "Karte weg: Der Tipp steht wieder")
	await step(1)
	await step(1)
	check(scene.tip_id() == "nass_schieben" and hud.tip_visible(), "bis zum Echo gegangen: Der Tipp steht noch")
	await step(1)
	await create_timer(0.3).timeout
	check(scene.state.wet.has(v(5, 2)) and scene.tip_id() == "" and hud.tip_text() == "" and not hud.tip_visible()
		and hud.tip_slip.modulate.a < 0.05, "das nasse Echo geschoben: Der Tipp ist weg")
	await key(KEY_Z)
	check(scene.tip_id() == "" and not hud.tip_visible(), "Undo holt ihn nicht zurück")
	# Neustart des Raums vor dem Schub: Der Tipp bleibt
	gs.notes = {}
	await open_keep_notes(FIX3 + "nass_schieben.txt")
	scene.hud.hide_notes()
	await throw_at(v(4, 2))
	scene.restart_level()
	await settle()
	check(scene.tip_id() == "nass_schieben" and scene.hud.tip_text() == tip,
		"Neustart des Raums, bevor geschoben ist: Der Tipp bleibt")
	# zweites Betreten (derselbe Spielstand): kein Tipp mehr
	await open_keep_notes(FIX3 + "nass_schieben.txt")
	check(scene.tip_id() == "" and scene.hud.tip_text() == "" and not scene.hud.tip_visible(),
		"zweites Betreten mit demselben Spielstand: kein Tipp")
	# Raum verlassen: Der Tipp geht nicht mit in den nächsten Raum
	gs.notes = {}
	var man := "res://../build/rain_view_rooms/t3_tipp.level"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var f := FileAccess.open(man, FileAccess.WRITE)
	f.store_string("# name: T3 Tipp\n# type: normal\n../../../tools/dev/fixtures_t3/tipp_zwei_a\n../../../tools/dev/fixtures_t3/tipp_zwei_b\n")
	f.close()
	await open_keep_notes(man)
	if scene.rooms.size() == 2:
		scene.hud.hide_notes()
		check(scene.tip_id() == "nass_schieben" and scene.room_index == 0, "Level mit zwei Räumen: Tipp in Raum 1")
		scene.act_walk([["m", 1], ["m", 1], ["m", 1], ["m", 1], ["m", 1], ["m", 1], ["m", 1]])
		for i in 2000:
			await process_frame
			if scene.room_index == 1 and not scene._busy and not scene._transitioning:
				break
		await create_timer(0.4).timeout
		check(scene.room_index == 1 and scene.tip_id() == "" and scene.hud.tip_text() == "" and not scene.hud.tip_visible(),
			"Raum verlassen, ohne zu schieben: Im nächsten Raum steht kein Tipp")
	else:
		check(false, "Level mit zwei Räumen lädt (%d Räume)" % scene.rooms.size())
	check(not Array(notes.ids()).has("_tipp_nass_schieben"), "der Merker zählt nicht als Erklärkarte")
	gs.notes = {}

# ---------------------------------------------------------------- Lauf T3: Tod in Skin-Farbe

func _t3_deaths() -> void:
	print("T3: Tod im Regen und im Dunkel in Skin-Farbe")
	var skins: GDScript = load("res://scripts/universally/skins.gd")
	var ra: GDScript = load("res://scripts/puzzle/rain_art.gd")
	for id: String in ["regen", "schwarz", "bleistift"]:
		wear(id)
		var ink: Color = skins.color()
		await fixture("regen_dach")
		await step(1)
		await step(1)
		scene.act_walk([["m", -1]])
		var mat: Material = null
		var seen := false
		for i in 900:
			await process_frame
			var fx: Node = room()._objects.get_node_or_null("TodRegen")
			if fx != null and not fx.is_queued_for_deletion():
				seen = true
				mat = fx.material
			if not scene._busy and not scene.state.dead:
				break
		await settle()
		check(seen and mat != null and mat == skins.material(),
			"%s: `tod_regen` trägt das Tinten-Material des Skins (Farbe für „schwarz“)" % id)
		check(mat is ShaderMaterial and (mat as ShaderMaterial).get_shader_parameter("ink").is_equal_approx(ink),
			"%s: Farbe des Materials = Farbe des Skins (%s)" % [id, ink.to_html(false)])
		await fixture("dunkel")
		await put_inky(v(6, 1))
		await step(1)
		scene.act_throw(v(5, 1))
		mat = null
		seen = false
		for i in 900:
			await process_frame
			var fx: Node = room()._objects.get_node_or_null("TodDunkel")
			if fx != null and not fx.is_queued_for_deletion():
				seen = true
				mat = fx.material
			if not scene._busy and not scene.state.dead:
				break
		await settle()
		check(seen and mat is ShaderMaterial and mat == ra.dark_death_material()
			and (mat as ShaderMaterial).shader.resource_path == ra.DARK_DEATH_SHADER
			and (mat as ShaderMaterial).get_shader_parameter("ink").is_equal_approx(ink)
			and is_equal_approx(float((mat as ShaderMaterial).get_shader_parameter("frames")), 6.0),
			"%s: `tod_dunkel` färbt Inky in Skin-Farbe, Dunkel und Träne bleiben (eigener Shader)" % id)
	wear("schwarz")

# ---------------------------------------------------------------- Lauf T3: Schleier und Haken

func _t3_veil_hook() -> void:
	print("T3: neuer Regenschleier, neuer Haken")
	var art: GDScript = load("res://scripts/puzzle/object_art.gd")
	for name: String in ["haken", "regenschleier", "echo_nass_form", "echo_nass_auflage", "dunkel_stufe"]:
		var src := FileAccess.get_file_as_bytes(
			"res://../docs/auftraege/trauer/lauf_t3/Inkarus_Lauf_T3/grafik_welt4/objekte/%s.png" % name)
		var used := FileAccess.get_file_as_bytes("res://textures/objects/%s.png" % name)
		var tex: Texture2D = art.tex(name)
		var same := not src.is_empty() and src == used and tex != null
		check(same and tex.get_width() == 144 * art.frames(name) and tex.get_height() == 144,
			"`%s`: die Datei im Spiel ist die gelieferte, %d Bilder" % [name, art.frames(name)])
	# der neue Schleier deckt deutlich stärker als der alte (höchstens rund 12 %)
	var veil: Image = art.tex("regenschleier").get_image()
	veil.convert(Image.FORMAT_RGBA8)
	var sum := 0.0
	for y in range(0, 144, 4):
		for x in range(144, 288, 4):
			sum += veil.get_pixel(x, y).a
	var cover := sum / (36.0 * 36.0)
	check(cover > 0.18, "der Schleier deckt in der Mitte im Mittel %.0f %% (alt rund 11 %%)" % (cover * 100.0))
	await fixture2("haken")
	check(room().paper_at(v(3, 1)).art.strip == "haken" and room().paper_at(v(3, 1)).art.frame == 0, "Haken leer: Bild 1")
	await throw_at(v(3, 1))
	check(room().paper_at(v(3, 1)).art.frame == 1 and echo(v(3, 1)).rain_wet()
		and is_equal_approx(echo(v(3, 1)).wet_form.position.y, load("res://scripts/puzzle/rain_art.gd").HOOK_DROP),
		"Haken belastet: Bild 2, die nasse Gestalt hängt 6 px tiefer")

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/rain-view-progress.save"
	create_timer(900).timeout.connect(func() -> void: quit(1))
	gs.wipe()
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(360, 800)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	hud_cls = load("res://scripts/puzzle/level_hud.gd")
	await process_frame
	await _rain()
	await _washed()
	await _cloud()
	await _soft()
	await _blot()
	await _dark()
	await _preview()
	await _reduced()
	await _deaths()
	await _hook()
	await _end_dark()
	await _backdrop()
	await _hud_blot()
	await _wipe()
	await _sound()
	await _notes_story()
	await _t3_wet_form()
	await _t3_stages()
	await _t3_push()
	await _t3_tip()
	await _t3_deaths()
	await _t3_veil_hook()
	cls.theme_override_world = 0
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
