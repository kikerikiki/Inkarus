extends SceneTree
## Lauf T1, T1.2 und Lauf T2 (Auftrag 4): die Darstellung von Welt 4 „Regen“.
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
	check(e != null and e.gloss != null and e.gloss.visible and e.gloss.strip == "echo_nass"
		and e.gloss.get_parent() == e, "Auflage `echo_nass` liegt über dem nassen Echo")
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
	check(not dl.warns() and dl.next_cells().is_empty() and dl.warn_frame() == -1, "zwei Aktionen vor dem Schritt: keine Ansage")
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
	var six := ["regen", "haken", "weichpapier", "loeschblatt", "wolke", "dunkel"]
	var at := ids.find("regen")
	check(at >= 0 and ids.slice(at, at + 6) == six and ids[at + 6] == "pinsel", "sechs Karten der Welt 4 vor `pinsel`: %s" % str(ids.slice(at, at + 6)))
	for id: String in six:
		var words: int = notes.text(id).split(" ", false).size()
		check(notes.has(id) and words >= 3 and words <= notes.MAX_WORDS, "Karte %s: „%s“ (%d Wörter)" % [id, notes.text(id), words])
		check(ResourceLoader.exists("res://textures/notes/%s.png" % id), "Karte %s hat ein Bild (Platzhalter)" % id)
	var story: GDScript = load("res://scripts/universally/story.gd")
	var places: Array = []
	var empty := true
	for l in range(1, 14):
		var id := "w04_%02d" % l
		if story.scrap_number(id) > 0:
			places.append(l)
		empty = empty and story.scrap_text(id) == "" and not story.has_scrap(id)
	check(places == [1, 3, 5, 7, 9, 12], "Plätze für sechs Fetzen in Level %s" % str(places))
	check(empty, "alle Plätze leer: kein Text, nichts wird gezeigt oder gezählt")
	check(story.SEQUENCES.has("welt4") and story.frames("welt4").is_empty() and story.sequence_after("w04_12") == "",
		"Bildfolge welt4: Platz da, leer, nach dem Abschlusslevel spielt nichts")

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
	cls.theme_override_world = 0
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
