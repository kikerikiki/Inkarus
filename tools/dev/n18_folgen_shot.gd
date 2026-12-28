extends SceneTree
## Lauf N18: nimmt je Bild einer Bildfolge (oder für Abspann und Titel) die ersten 10 Bilder ab dem Moment auf, in dem
## es sichtbar wird, die letzten 10 Bilder vor dem Ende des Films und 10 Bilder danach. Läuft auch auf einem Paket:
##   godot --path <leer> --main-pack <pck> --fixed-fps 30 --script <abs>/n18_folgen_shot.gd -- <folge> <zielordner>
## <folge>: intro, welt1 bis welt4, finale, abspann, titel. Der Ablauf ist der echte (StorySequence, AbspannFilm, TitleScreen).
const N := 10
var ziel := ""
var folge := ""

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	folge = a[0]
	ziel = a[1]
	await process_frame
	# Drittes Argument: Fenstergröße, sonst 9:16. Erst nach dem Start setzen, sonst gilt die Vorgabe des Projekts.
	var m := (a[2] if a.size() > 2 else "450x800").split("x")
	for i in 5:
		root.size = Vector2i(int(m[0]), int(m[1]))
		await process_frame
	print("FENSTER ", root.get_texture().get_size())
	root.get_node("GameState").save_path = "user://n18_folgen.save"
	root.get_node("GameState").wipe()
	match folge:
		"abspann": await _abspann()
		"titel": await _titel()
		_: await _folge()
	print("FERTIG ", folge)
	quit()

func bild() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func sichern(img: Image, name: String) -> void:
	img.save_png("%s/%s_%s.png" % [ziel, folge, name])

func _erste(name: String) -> void:
	for i in N:
		sichern(await bild(), "%s_a%02d" % [name, i])
		await process_frame

## Ringspeicher der letzten N Bilder, bis `ende` wahr ist, danach N Bilder nach dem Ende.
func _letzte(name: String, nah: Callable, ende: Callable) -> void:
	var ring: Array[Image] = []
	var wache := 0
	while not ende.call() and wache < 4000:
		wache += 1
		if nah.call():
			ring.append(await bild())
			if ring.size() > N:
				ring.pop_front()
		await process_frame
	if wache >= 4000:
		print("ABBRUCH ", folge, " ", name)
	for i in ring.size():
		sichern(ring[i], "%s_y%02d" % [name, i])
	for i in N:
		sichern(await bild(), "%s_z%02d" % [name, i])
		await process_frame

func _folge() -> void:
	var skript: GDScript = load("res://scripts/ui/story_sequence.gd")
	var seq: Control = skript.play(root, folge)
	var zahl: int = load("res://scripts/universally/story.gd").frame_count(folge)
	for k in zahl:
		while seq._cur == null or seq.index != k or seq._cur.seq_index != k:
			await process_frame
		await _erste("%02d" % (k + 1))
		var s: Control = seq._cur
		var art := "einmal" if s.is_einmal() else "schleife"
		var dauer := float(s.frame.get("dauer", 8.0))
		print("BILD %s %02d %s dauer=%.2f video=%s endbild=%s" % [folge, k + 1, art, dauer, s.has_video(),
			ResourceLoader.exists(str(s.frame.get("end", "-")))])
		if s.is_einmal():
			await _letzte("%02d" % (k + 1), func() -> bool: return s.video_position() > dauer - 3.0,
				func() -> bool: return s.held)
		else:
			# Schleife: das Ende ist der Sprung zurück auf den Anfang.
			var m := {"vor": 0.0}
			await _letzte("%02d" % (k + 1), func() -> bool: return s.video_position() > 0.5, func() -> bool:
				var p: float = s.video_position()
				var um: bool = p < m.vor - 1.0
				m.vor = p
				return um)
		seq._clock += 2.0   # nur die Schonfrist gegen Tippen, sonst nichts
		if k + 1 < zahl:
			seq.advance()

func _abspann() -> void:
	var film: CanvasLayer = load("res://scripts/ui/abspann_film.gd").play(root, Vector2(root.get_visible_rect().size))
	await _erste("01")
	while not film.video_ok:
		await process_frame
	film.jump_to(84.0)
	var m := {"los": false}
	await _letzte("01", func() -> bool: return true, func() -> bool:
		if film.player != null and film.player.is_playing():
			m.los = true
		return m.los and (film.done or film._end_at >= 0.0))

func _titel() -> void:
	var t: Control = load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(t)
	await _erste("01_vorspann")
	await _letzte("01_vorspann", func() -> bool: return t.intro_player != null and t.intro_player.stream_position > 25.0,
		func() -> bool: return t.state == 1)
	var m := {"vor": 0.0}
	await _letzte("02_schleife", func() -> bool: return t.loop_player.stream_position > 6.5, func() -> bool:
		var p: float = t.loop_player.stream_position
		var um: bool = p < m.vor - 1.0
		m.vor = p
		return um)
	t.queue_free()
	await process_frame
	# Rückkehr zum Titel in derselben Sitzung: gleich die Schleife
	t = load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(t)
	await _erste("03_rueckkehr")
