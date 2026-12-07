extends SceneTree
## Lauf T1, T1.2: die Darstellung von Welt 4 „Regen“. Für jede Mechanik: Nach
## einer Aktion steht gezeichnet, was der Zustand nennt, auch nach Undo und
## Neustart. Regenspalten wie PuzzleRules.in_rain, Wolke in ihrer Spalte,
## Zähler als Tropfen über nassen Echos und Inky, das verlaufende Echo,
## Weichpapier, Löschblatt, Dunkelheit mit Ansage, Vorschau nass/trocken,
## „Bewegung reduzieren“, die Tode "rain" und "dark".
##   godot --headless --path game --script res://../tools/dev/rain_view_test.gd

const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")
const DIR := "res://../build/rain_view_rooms/"
const FIX := "res://../tools/dev/fixtures_t1/"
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
	check(scene.state.wet.get(v(3, 3), -1) == 2 and e != null and e.wet and e.phase == "wet",
		"Wurf in den Regen: Das Echo ist nass (Zähler 2)")
	check(e != null and e.drops.visible and e.drops.rain == 3 and e.drops.count == 2,
		"über dem nassen Echo: 2 von 3 Tropfen")
	check(load("res://scripts/puzzle/rain_art.gd").counter_frame(3, 3) == 0
		and load("res://scripts/puzzle/rain_art.gd").counter_frame(2, 3) == 1
		and load("res://scripts/puzzle/rain_art.gd").counter_frame(1, 3) == 2
		and load("res://scripts/puzzle/rain_art.gd").counter_frame(2, 5) == -1,
		"Bild der Anzeige: 3 Tropfen Bild 1, 2 Bild 2, 1 Bild 3; rain 5 ohne Bild (gezeichnet)")
	check(rain_ok() and not rl.has_rain(v(3, 3)) and rl.hit_cells().has(v(3, 2)),
		"das Echo ist ein Dach: Der Regen endet auf ihm")
	check(mark_shown() and mark().count == 2, "Inky nach einer Aktion im Regen: Zähler 2")
	await step(1)
	check(scene.state.wet.get(v(3, 3), -1) == 1 and echo(v(3, 3)).drops.count == 1
		and mark().count == 1 and scene.state.rain_inky == 1, "nächste Aktion: Echo 1, Inky 1")
	await key(KEY_Z)
	check(scene.state.wet.get(v(3, 3), -1) == 2 and echo(v(3, 3)) != null and echo(v(3, 3)).drops.count == 2
		and mark_shown() and mark().count == 2 and rain_ok(), "Undo: Echo 2, Inky 2, Regen stimmt")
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
		and not echo(v(5, 3)).drops.visible, "Echo unter dem Dach: trocken, keine Tropfen")
	await throw_at(v(3, 3))
	check(scene.state.wet.has(v(3, 3)) and echo(v(3, 3)).drops.visible, "Echo daneben im Regen: nass mit Tropfen")

	# Echo auf Echo: Das obere ist das Dach des unteren
	await load_room("stapel", STACK, "# rain: 3\n", 3)
	await throw_at(v(3, 2))
	await throw_at(v(3, 1))
	check(scene.state.statues.has(v(3, 2)) and scene.state.wet.has(v(3, 1))
		and not echo(v(3, 2)).wet and not echo(v(3, 2)).drops.visible
		and echo(v(3, 1)).wet and echo(v(3, 1)).drops.visible and rain_ok(),
		"Echo über Echo: oben nass mit Tropfen, unten trocken")

	# andere Welt, anderer Wert von rain
	await fixture("regen_5", 3)
	check(rain_ok() and mark_shown() and mark().total == 5 and mark().count == 5, "rain 5 in Welt 3: Inky 5 von 5")
	await throw_at(v(3, 2))
	check(echo(v(3, 2)).drops.rain == 5 and echo(v(3, 2)).drops.count == 4, "rain 5: Echo 4 von 5")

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
	check(echo(v(3, 2)) != null and echo(v(3, 2)).drops.rain == 0 and not echo(v(3, 2)).drops.visible,
		"Raum ohne rain: das Echo trägt keine Regentropfen")

# ---------------------------------------------------------------- Verlaufen

func _washed() -> void:
	print("Echo verläuft")
	await fixture("regen_verlaeuft")
	check(not mark_shown(), "Inky unter dem Dach: keine Anzeige")
	await throw_at(v(4, 2))
	await step(1)
	check(scene.state.wet.get(v(4, 2), -1) == 1 and scene.hud.ink_row.drops._spent == 1, "Echo bei 1, eine Tinte unterwegs")
	scene.act_walk([["m", -1]])
	var seen := false
	var frames := {}
	for i in 600:
		await process_frame
		var fx: Node = room()._objects.get_node_or_null("Verlaeuft")
		if fx != null:
			seen = true
			frames[fx.frame] = true
		elif seen:
			break
	check(seen and frames.size() >= 3, "washed: `echo_verlaeuft` läuft an der Zelle (%d Bilder gesehen)" % frames.size())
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
	scene.act_walk([["m", -1]])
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
	check(scene.state.wet.is_empty() and scene.state.statues.is_empty() and scene.state.spent == 0
		and echo_count() == 0 and int(room().get_meta("w4_washed", 0)) == 1,
		"rain 1: Das Echo verläuft im Zug des Wurfs, die Tinte ist zurück")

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
	check(room().paper_at(v(7, 0)) != null, "der Stopper steht als Zelle da (Platzhalter)")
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
	check(not dl.warns() and dl.next_cells().is_empty(), "zwei Aktionen vor dem Schritt: keine Ansage")
	await step(1)
	check(Rules.dark_steps_left(scene.data, scene.state) == 1 and dl.warns() and dl.next_cells() == [v(7, 1)]
		and dl.warn_alpha() > 0.1, "eine Aktion davor: Ansage in der Zelle, nach der sie greift")
	var lo := 1.0
	var hi := 0.0
	for i in 90:
		await process_frame
		lo = minf(lo, dl.warn_alpha())
		hi = maxf(hi, dl.warn_alpha())
	check(hi - lo > 0.1, "die Ansage pulsiert (%.2f bis %.2f)" % [lo, hi])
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
		and faded, "der Schritt: Die neue Zelle blendet ein")
	check(not dl.warns(), "nach dem Schritt: keine Ansage")
	await step(-1)
	check(dl.warns() and dl.next_cells() == [v(6, 1)] and echo(v(6, 1)) != null, "Ansage auf der Zelle mit dem Echo")
	await step(-1)
	check(not scene.state.dark.has(v(6, 1)) and scene.state.statues.is_empty() and scene.state.spent == 1,
		"Regeln: Das Echo ist gefressen, die Zelle nicht genommen, die Tinte fehlt")
	check(echo(v(6, 1)) == null and echo_count() == 0 and dl.dark_cells() == [v(7, 1), v(8, 1)],
		"das Echo ist verschwunden, die Dunkelheit steht noch")
	check(scene.hud.ink_row.drops._spent == 1 and scene.bound_ink() == 0, "Kopfzeile: eine Tinte verloren")
	await key(KEY_Z)
	check(echo(v(6, 1)) != null and dl.warns() and dl.dark_cells() == [v(7, 1), v(8, 1)], "Undo: Echo wieder da, Ansage wieder an")
	await key(KEY_R)
	check(dl.dark_cells() == [v(8, 1)] and not dl.warns() and echo_count() == 0, "Neustart: nur die Anfangszelle ist dunkel")

# ---------------------------------------------------------------- Vorschau

func _preview() -> void:
	print("Vorschau")
	var ra: GDScript = load("res://scripts/puzzle/rain_art.gd")
	await fixture("regen_dach")
	await step(1)
	for case: Array in [[v(3, 3), 2, "im Regen"], [v(4, 3), -1, "unter dem Dach"]]:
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
	check(ra.throw_wet(scene.data, scene.state, v(4, 3)) == -1 and ra.throw_wet(scene.data, scene.state, v(3, 3)) == 2,
		"throw_wet: trocken -1, nass der Zähler nach dem Wurf")
	await fixture("regen_1")
	check(ra.throw_wet(scene.data, scene.state, v(4, 2)) == 0, "rain 1: Vorschau sagt 0 (verläuft sofort)")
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
	check(rain_ok() and echo(v(3, 3)).drops.count == 2 and mark().count == 2, "Zähler und Spalten gehen weiter richtig")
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
	var lo := 1.0
	var hi := 0.0
	for i in 40:
		await process_frame
		lo = minf(lo, dl.warn_alpha())
		hi = maxf(hi, dl.warn_alpha())
	check(dl.warns() and is_equal_approx(lo, hi) and lo > 0.1, "die Ansage der Dunkelheit steht still (%.2f)" % lo)
	await throw_at(v(6, 1))
	check(dl.alpha_of(v(7, 1)) == 1.0, "die neue dunkle Zelle steht sofort")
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
	for i in 900:
		await process_frame
		melt = melt or room()._objects.get_node_or_null("Zerfliesst") != null
		hidden = hidden or (scene.state.dead and not mark_shown())
		if not scene._busy and not scene.state.dead:
			break
	await settle()
	check(scene.anim.last_death == "rain" and melt, "Zähler null: Inky zerfließt (eigene Animation)")
	check(hidden, "beim Tod ist die Anzeige weg")
	check(not scene.state.dead and scene.state.player == v(1, 3) and scene.player_node.visible
		and scene.player_sprite.modulate.a > 0.2
		and is_equal_approx(absf(scene.player_sprite.scale.y), absf(scene.player_scale.y))
		and room()._objects.get_node_or_null("Zerfliesst") == null,
		"danach beginnt der Raum neu, Inky steht ganz da")
	check(mark_shown() and mark().count == 3 and rain_ok(), "Zähler wieder 3")
	await key(KEY_Z)
	check(scene.state.key() == before, "Undo stellt den Zustand vor dem Tod wieder her")

	await fixture("dunkel")
	await put_inky(v(6, 1))
	await step(1)
	before = scene.state.key()
	scene.anim.last_death = ""
	await throw_at(v(5, 1))
	check(scene.anim.last_death == "dark", "die Dunkelheit nimmt Inkys Zelle: eigene Animation")
	check(not scene.state.dead and scene.player_node.visible and scene.player_sprite.modulate.a > 0.2
		and scene.player_sprite.modulate.r > 0.9
		and is_equal_approx(absf(scene.player_sprite.scale.y), absf(scene.player_scale.y))
		and room().dark_layer.dark_cells() == [v(8, 1)], "danach beginnt der Raum neu")
	await key(KEY_Z)
	check(scene.state.key() == before, "Undo stellt den Zustand vor dem Tod wieder her")

	# beides zusammen in einer anderen Welt: läuft ohne Fehler durch
	await fixture("dunkel_regen", 2)
	check(room().rain_layer != null and room().dark_layer != null and rain_ok(), "Regen und Dunkelheit in einem Raum (Welt 2)")
	await step(1)
	await step(1)
	check(room().dark_layer.warns() and rain_ok() and room().paper_at(v(3, 2)).look() == 1, "Ansage, Regen, Weichpapier zugleich")
	await step(1)
	await settle()
	check(rain_ok(), "nach dem Schritt der Dunkelheit stimmt der Regen (sie ist ein Dach)")

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/rain-view-progress.save"
	create_timer(420).timeout.connect(func() -> void: quit(1))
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
	cls.theme_override_world = 0
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
