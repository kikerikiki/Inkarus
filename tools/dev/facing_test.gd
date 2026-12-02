extends SceneTree

## Blickrichtung (Runde 6, Phase 5a): Inky schaut, wohin er geht.
##   godot --headless --path game --script res://../tools/dev/facing_test.gd
## Geprüft wird die SICHTBARE Richtung (PuzzleLevelScene.facing(), abgelesen
## an der Spiegelung des Sprites) gegen die Bewegungsrichtung — während der
## ganzen Animation und danach — über echte Touch-Ereignisse:
##   Schritt, Stufe hinauf, Fall, Leiter, Block und Brocken schieben, das
##   Strecken an der zu hohen Wand, Wurf (schaut zum Ziel), Zurückholen
##   (schaut zum Echo), jeweils nach links und nach rechts; dazu Umdrehen
##   direkt nach dem Zurückholen, Undo und Neustart.
## Und die Grundlage: In welche Richtung die Quellgrafik zeigt, wird an den
## Pixeln der Strips nachgemessen (das Auge sitzt auf der Blickseite) und
## muss zu InkySprite.ART_FACING passen — für jeden Skin und für Karte/Menü.
## Exit-Code 0 = alles grün.

const ROOM_DIR := "res://../build/death_rooms/"

var failures := 0
var scene: Node

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.index = 0
	Input.parse_input_event(e)
	await process_frame

func tap(cell: Vector2i) -> void:
	var at: Vector2 = scene.cell_screen(cell)
	await touch(at, true)
	await touch(at, false)

func drag(from: Vector2i, to: Vector2i) -> void:
	var a: Vector2 = scene.cell_screen(from)
	var b: Vector2 = scene.cell_screen(to)
	await touch(a, true)
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * b
	e.index = 0
	Input.parse_input_event(e)
	await process_frame
	await touch(b, false)

## Wartet, bis die Aktion fertig ist, und zählt die Frames, in denen Inky
## NICHT in Richtung `dir` schaut (0 = während der ganzen Bewegung richtig).
func watch(dir: int) -> int:
	var wrong := 0
	for i in 600:
		if scene.facing() != dir:
			wrong += 1
		if not scene._busy:
			break
		await process_frame
	# Nachlauf (Stauchen, Breiten-Tween der Tinte) darf nichts zurückdrehen.
	for i in 20:
		await process_frame
		if scene.facing() != dir:
			wrong += 1
	return wrong

func load_room(name: String, grid: String, header := "") -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOM_DIR))
	var path := ROOM_DIR + "blick_%s.txt" % name
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: Blick\n# par: 1\n# ink: 2\n" + header + grid)
	f.close()
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	check(scene.state != null, "Raum %s lädt" % name)

## Tippt auf `cell`, erwartet danach den Player auf `end` und die ganze Zeit
## den Blick nach `dir`.
func walk(cell: Vector2i, end: Vector2i, dir: int, what: String) -> void:
	await tap(cell)
	var wrong := await watch(dir)
	check(scene.state.player == end, "%s: Inky steht auf %s (ist %s)" % [what, end, scene.state.player])
	check(wrong == 0, "%s: schaut nach %s (%d Frames falsch)" % [what, "rechts" if dir > 0 else "links", wrong])

func _run() -> void:
	await process_frame
	root.get_node("GameState").save_path = "res://../build/facing-progress.save"
	create_timer(120).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	root.size = Vector2i(360, 800)
	print("== Blickrichtung ==")
	_check_art()
	await _check_walk_throw()
	await _check_step_fall()
	await _check_ladder()
	await _check_push("B", "Block")
	await _check_push("O", "Brocken")
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

## Die Quellgrafik: Das helle Auge sitzt auf der Seite, in die Inky schaut.
## Schwerpunkt der hellen Pixel gegen den Schwerpunkt der Figur, über alle
## Frames von idle, run und fall — das Vorzeichen ist die Blickrichtung.
func _check_art() -> void:
	var skins: GDScript = load("res://scripts/universally/skins.gd")
	var inky: GDScript = load("res://scripts/ui/inky_sprite.gd")
	var dirs := {}
	for skin: Dictionary in skins.all():
		dirs[str(skin.get("anim_dir", skins.DEFAULT_ANIM_DIR))] = true
	check(skins.all().size() >= 6, "sechs Farben geladen (%d)" % skins.all().size())
	for dir: String in dirs:
		if dir != skins.DEFAULT_ANIM_DIR:
			_check_style_art(dir, skins.DEFAULT_ANIM_DIR)
			continue
		for anim_name: String in ["idle", "run", "fall"]:
			var tex := load("%s/%s.png" % [dir, anim_name]) as Texture2D
			if tex == null:
				check(false, "Strip %s/%s fehlt" % [dir, anim_name])
				continue
			var img := tex.get_image()
			if img.is_compressed():
				img.decompress()
			var sum_all := 0.0
			var n_all := 0
			var sum_light := 0.0
			var n_light := 0
			var fw := 96
			for y in range(0, img.get_height(), 2):
				for x in range(0, img.get_width(), 2):
					var c := img.get_pixel(x, y)
					if c.a < 0.5:
						continue
					var lx := float(x % fw)
					sum_all += lx
					n_all += 1
					if c.get_luminance() > 0.45:
						sum_light += lx
						n_light += 1
			var off := sum_light / maxf(1.0, float(n_light)) - sum_all / maxf(1.0, float(n_all))
			check(n_light > 20 and absf(off) > 1.0 and signi(int(signf(off))) == inky.ART_FACING,
				"Quellgrafik %s schaut nach %s wie ART_FACING (Auge %+.1f px neben der Mitte)" % [
				anim_name, "rechts" if inky.ART_FACING > 0 else "links", off])
	# Karte, Weltkarte und Farbauswahl bauen Inky über InkySprite — jede Farbe.
	for skin: Dictionary in skins.all():
		var spr: AnimatedSprite2D = inky.build(80.0, str(skin["id"]))
		var ok: bool = inky.facing_of(spr) == 1
		inky.face(spr, -1)
		ok = ok and inky.facing_of(spr) == -1 and signf(spr.scale.x) == float(-inky.ART_FACING)
		inky.face(spr, 1)
		ok = ok and inky.facing_of(spr) == 1 and signf(spr.scale.x) == float(inky.ART_FACING)
		check(ok, "InkySprite.face dreht Farbe %s richtig herum" % skin["id"])
		spr.free()

## Stil-Strips: Farbe und Auge sehen in jedem Stil anders aus, der Umriss
## nicht. Er muss Bild für Bild auf dem des Standard-Strips (dessen Richtung
## oben an den Pixeln gemessen ist) besser sitzen als gespiegelt.
func _check_style_art(dir: String, base: String) -> void:
	for anim_name: String in ["idle", "run", "jump", "fall", "land", "death"]:
		var a := _alpha_image("%s/%s.png" % [base, anim_name])
		var b := _alpha_image("%s/%s.png" % [dir, anim_name])
		if a == null or b == null or a.get_size() != b.get_size():
			check(false, "Stil-Strip %s/%s fehlt oder hat andere Maße" % [dir, anim_name])
			continue
		var same := 0
		var mirrored := 0
		for y in range(0, a.get_height(), 2):
			for x in range(0, a.get_width(), 2):
				if a.get_pixel(x, y).a < 0.5:
					continue
				var fx := x - x % 96
				same += int(b.get_pixel(x, y).a >= 0.5)
				mirrored += int(b.get_pixel(fx + 95 - x % 96, y).a >= 0.5)
		check(same > mirrored, "Stil-Strip %s/%s schaut wie der Standard-Strip (Deckung %d, gespiegelt %d)"
			% [dir.get_file(), anim_name, same, mirrored])

func _alpha_image(path: String) -> Image:
	var tex := load(path) as Texture2D
	if tex == null:
		return null
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	return img

func _check_walk_throw() -> void:
	await load_room("gehen", "##########\n#........E\n#........#\n#...S....#\n##########\n")
	check(scene.facing() == 1, "am Spawn schaut Inky nach rechts")
	await walk(Vector2i(3, 3), Vector2i(3, 3), -1, "Schritt nach links")
	await walk(Vector2i(4, 3), Vector2i(4, 3), 1, "Schritt nach rechts")
	# Wurf nach links: schaut zum Ziel
	await drag(Vector2i(4, 3), Vector2i(2, 3))
	var wrong := await watch(-1)
	check(scene.state.statues.has(Vector2i(2, 3)), "Wurf nach links: Echo steht auf 2,3")
	check(wrong == 0, "Wurf nach links: schaut zum Ziel (%d Frames falsch)" % wrong)
	await walk(Vector2i(5, 3), Vector2i(5, 3), 1, "Schritt nach rechts nach dem Wurf")
	# Zurückholen von links: schaut zum Echo
	await drag(Vector2i(2, 3), Vector2i(5, 3))
	wrong = await watch(-1)
	check(scene.state.statues.is_empty(), "Zurückholen von links: Echo ist weg")
	check(wrong == 0, "Zurückholen von links: schaut zum Echo (%d Frames falsch)" % wrong)
	# Wurf nach rechts, weggehen, von rechts zurückholen
	await drag(Vector2i(5, 3), Vector2i(7, 3))
	wrong = await watch(1)
	check(scene.state.statues.has(Vector2i(7, 3)), "Wurf nach rechts: Echo steht auf 7,3")
	check(wrong == 0, "Wurf nach rechts: schaut zum Ziel (%d Frames falsch)" % wrong)
	await walk(Vector2i(4, 3), Vector2i(4, 3), -1, "Schritt nach links nach dem Wurf")
	await drag(Vector2i(7, 3), Vector2i(4, 3))
	wrong = await watch(1)
	check(scene.state.statues.is_empty(), "Zurückholen von rechts: Echo ist weg")
	check(wrong == 0, "Zurückholen von rechts: schaut zum Echo (%d Frames falsch)" % wrong)
	# Umdrehen direkt nach dem Zurückholen: die vorgemerkte Eingabe läuft los,
	# während der Breiten-Tween der Tinte noch läuft.
	await drag(Vector2i(4, 3), Vector2i(6, 3))
	await watch(1)
	await drag(Vector2i(6, 3), Vector2i(4, 3))
	await tap(Vector2i(2, 3))
	wrong = 0
	for i in 600:
		await process_frame
		if scene.state.player.x < 4 and scene.facing() != -1:
			wrong += 1
		if not scene._busy:
			break
	for i in 20:
		await process_frame
		if scene.facing() != -1:
			wrong += 1
	check(scene.state.player == Vector2i(2, 3) and wrong == 0,
		"nach rechts zurückholen, sofort nach links laufen: schaut nach links (%d Frames falsch)" % wrong)
	# Undo und Neustart lassen die Figur nicht verkehrt herum stehen
	scene.undo()
	await process_frame
	check(scene.facing() == scene._facing, "nach Undo stimmen Sprite und gemerkte Richtung überein")
	await walk(Vector2i(3, 3), Vector2i(3, 3), -1, "Schritt nach links nach Undo")
	scene.restart_level()
	await process_frame
	check(scene.facing() == 1, "nach Neustart schaut Inky nach rechts")
	# Strecken an der zu hohen Wand, links und rechts
	await walk(Vector2i(1, 3), Vector2i(1, 3), -1, "zur linken Wand")
	await drag(Vector2i(1, 3), Vector2i(3, 3))
	await watch(1)
	await tap(Vector2i(0, 3))
	wrong = await watch(-1)
	check(wrong == 0, "Strecken an der linken Wand: schaut nach links (%d Frames falsch)" % wrong)
	await drag(Vector2i(3, 3), Vector2i(1, 3))
	await watch(1)
	await walk(Vector2i(8, 3), Vector2i(8, 3), 1, "zur rechten Wand")
	await drag(Vector2i(8, 3), Vector2i(6, 3))
	await watch(-1)
	await tap(Vector2i(9, 3))
	wrong = await watch(1)
	check(wrong == 0, "Strecken an der rechten Wand: schaut nach rechts (%d Frames falsch)" % wrong)

func _check_step_fall() -> void:
	await load_room("stufe", "#####E####\n#........#\n#........#\n#.#.S.#..#\n##########\n")
	await walk(Vector2i(6, 2), Vector2i(6, 2), 1, "Stufe hinauf nach rechts")
	await walk(Vector2i(7, 3), Vector2i(7, 3), 1, "Fall und Landung nach rechts")
	await walk(Vector2i(6, 2), Vector2i(6, 2), -1, "Stufe hinauf nach links")
	await walk(Vector2i(5, 3), Vector2i(5, 3), -1, "Fall und Landung nach links")
	await walk(Vector2i(2, 2), Vector2i(2, 2), -1, "Stufe hinauf nach links (zweite)")
	await walk(Vector2i(1, 3), Vector2i(1, 3), -1, "Fall nach links (zweiter)")
	await walk(Vector2i(2, 2), Vector2i(2, 2), 1, "Stufe hinauf nach rechts (zweite)")
	await walk(Vector2i(3, 3), Vector2i(3, 3), 1, "Fall nach rechts (zweiter)")

func _check_ladder() -> void:
	await load_room("leiter", "#####E####\n#........#\n#..H..H..#\n#..H.SH..#\n##########\n")
	await walk(Vector2i(6, 2), Vector2i(6, 2), 1, "von links auf die Leiter und hinauf")
	await walk(Vector2i(6, 3), Vector2i(6, 3), 1, "Leiter hinab (von links gekommen)")
	await walk(Vector2i(3, 2), Vector2i(3, 2), -1, "von rechts auf die Leiter und hinauf")
	await walk(Vector2i(3, 3), Vector2i(3, 3), -1, "Leiter hinab (von rechts gekommen)")

func _check_push(ch: String, label: String) -> void:
	await load_room("schieben_" + ch, "#####E####\n#........#\n#.%s.S.%s..#\n##########\n" % [ch, ch])
	var objs := func() -> Dictionary:
		return scene.state.blocks if ch == "B" else scene.state.boulders
	await tap(Vector2i(6, 2))
	var wrong := await watch(1)
	check(scene.state.player == Vector2i(6, 2) and not objs.call().has(Vector2i(6, 2)),
		"%s nach rechts geschoben" % label)
	check(wrong == 0, "%s nach rechts schieben: schaut nach rechts (%d Frames falsch)" % [label, wrong])
	await tap(Vector2i(2, 2))
	wrong = 0
	for i in 600:
		await process_frame
		if scene.state.player.x < 6 and scene.facing() != -1:
			wrong += 1
		if not scene._busy:
			break
	check(scene.state.player == Vector2i(2, 2) and not objs.call().has(Vector2i(2, 2)),
		"%s nach links geschoben" % label)
	check(wrong == 0 and scene.facing() == -1,
		"%s nach links schieben: schaut nach links (%d Frames falsch)" % [label, wrong])
