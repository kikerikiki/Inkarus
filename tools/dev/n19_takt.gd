extends SceneTree

## Lauf N19: Echtzeit-Messung der Filme (kein Movie Maker, V-Sync an). Läuft auf einem Paket, vor und nach dem Umbau:
##   godot --path <leer> --main-pack <pck> --screen 1 --resolution 498x1080 --script <ABS>/n19_takt.gd -- <folge> <ziel.csv> [hz]
## <folge>: intro, welt1 bis welt4, finale (jeweils über der echten Szene darunter), titel, abspann.
## Je Bild der Anzeige eine Zeile: Zeit, Abstand, Prozesszeit, laufender Film, ob er ein neues Bild geliefert hat.
## Ein neues Filmbild erkennt das Skript am Signal der Filmtextur (ImageTexture.update meldet property_list_changed).
## Vor dem Umbau (keine Automatik) schaltet das Skript ohne Verzug weiter, sobald ein Film am Ende ist.
## Eigenes APPDATA je Instanz.

var folge := ""
var ziel := ""
var zeilen := PackedStringArray()
var letzte := 0
var neu := {}          # Name des Films -> neue Bilder seit der letzten Zeile
var filme := {}        # Instanz -> Name
var ereignis := ""
var laeuft := false

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	folge = a[0]
	ziel = a[1]
	if a.size() > 2:
		Engine.max_fps = int(a[2])
	var gs := root.get_node("GameState")
	gs.save_path = "user://n19_takt.save"
	gs.wipe()
	gs.set("dev_unlock", true)
	zeilen.append("t_ms,abstand_ms,prozess_ms,film,neues_bild,position,ereignis")
	print("SCHIRM ", DisplayServer.window_get_current_screen(), " ", DisplayServer.screen_get_refresh_rate(DisplayServer.window_get_current_screen()), " Hz, V-Sync ",
		DisplayServer.window_get_vsync_mode(), ", max_fps ", Engine.max_fps, ", Fenster ", root.size)
	match folge:
		"titel": await _titel()
		"abspann": await _abspann()
		_: await _folge()
	var f := FileAccess.open(ziel, FileAccess.WRITE)
	f.store_string("\n".join(zeilen) + "\n")
	f.close()
	print("FERTIG ", folge, " ", zeilen.size())
	quit()

func _szene(pfad: String) -> void:
	change_scene_to_file(pfad)
	for i in 90:
		await process_frame

func _merken(p: VideoStreamPlayer, name: String) -> void:
	if p == null or filme.has(p.get_instance_id()):
		return
	filme[p.get_instance_id()] = name
	var tex := p.get_video_texture()
	if tex != null:
		neu[name] = int(neu.get(name, 0)) + 1
		tex.property_list_changed.connect(func() -> void: neu[name] = int(neu.get(name, 0)) + 1)

## Eine Zeile je Bild der Anzeige.
func _zeile(name: String, p: VideoStreamPlayer) -> void:
	var t := Time.get_ticks_usec()
	var pos := p.stream_position if p != null and is_instance_valid(p) else -1.0
	var n := 0
	for k: String in neu:
		if k == name:
			n = int(neu[k])
		neu[k] = 0
	if letzte > 0:
		zeilen.append("%.3f,%.3f,%.3f,%s,%d,%.4f,%s" % [t / 1000.0, (t - letzte) / 1000.0,
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, name, n, pos, ereignis])
	ereignis = ""
	letzte = t

func _players(n: Node, out: Array) -> void:
	for c: Node in n.get_children():
		if c is VideoStreamPlayer:
			out.append(c)
		_players(c, out)

func _folge() -> void:
	var skript: GDScript = load("res://scripts/ui/story_sequence.gd")
	var seq: Control
	if folge == "intro":
		skript.set("pending", "intro")
		change_scene_to_file("res://scenes/ui/story_sequence.tscn")
		await process_frame
		await process_frame
		seq = current_scene
	elif folge == "finale":
		load("res://scripts/puzzle/puzzle_level.gd").set("next_level_path", load("res://scripts/puzzle/level_catalog.gd").path_for("w05_12"))
		await _szene("res://scenes/puzzle/puzzle_level.tscn")
		seq = skript.play(current_scene.hud, "finale")
	else:
		gs_welt(int(folge.right(1)))
		await _szene("res://scenes/ui/world_map.tscn")
		seq = skript.play(current_scene, folge)
	var auto: bool = skript.get_script_constant_map().has("AUTO")
	var ende := {"da": false}
	seq.finished.connect(func() -> void: ende.da = true)
	var vor := -1.0
	var film := -1
	var schutz := 0
	while not ende.da and is_instance_valid(seq) and schutz < 40000:
		schutz += 1
		await process_frame
		if ende.da or not is_instance_valid(seq):
			break
		var s: Control = seq._cur
		for x: Control in [seq._cur, seq._next]:
			if x != null and is_instance_valid(x) and x._player != null:
				_merken(x._player, "%02d" % (x.seq_index + 1))
		if s == null:
			continue
		if s.seq_index != film:
			film = s.seq_index
			ereignis = "film%d" % (film + 1)
			vor = -1.0
		_zeile("%02d" % (film + 1), s._player)
		if auto:
			continue
		var p: float = s.video_position()
		var am_ende: bool = s.held if s.is_einmal() else p < vor - 1.0
		vor = p
		if am_ende and not seq._busy and not seq._finishing:
			ereignis = "weiter"
			seq.advance()

func gs_welt(w: int) -> void:
	root.get_node("GameState").set_map_pos(w, "w%02d_12" % w)

func _titel() -> void:
	current_scene.queue_free() if current_scene != null else null
	change_scene_to_file("res://scenes/ui/title_screen.tscn")
	await process_frame
	await process_frame
	var t: Control = current_scene
	var schleife := -1.0
	while true:
		await process_frame
		for p: VideoStreamPlayer in [t.intro_player, t.loop_player]:
			if p != null:
				_merken(p, str(p.name))
		var p: VideoStreamPlayer = t.intro_player if t.state == 0 else t.loop_player
		if p == null:
			continue
		if t.state == 1 and schleife < 0.0:
			schleife = Time.get_ticks_msec()
			ereignis = "schleife"
		_zeile(str(p.name), p)
		if schleife > 0.0 and Time.get_ticks_msec() - schleife > 12000.0:
			break
	print("NACHGEFUEHRT ", t.reseeks, " groesste Abweichung ", t.max_drift)

func _abspann() -> void:
	load("res://scripts/puzzle/puzzle_level.gd").set("next_level_path", load("res://scripts/puzzle/level_catalog.gd").path_for("w05_12"))
	await _szene("res://scenes/puzzle/puzzle_level.tscn")
	var film: CanvasLayer = load("res://scripts/ui/abspann_film.gd").play(current_scene, root.get_visible_rect().size)
	while not film.done:
		await process_frame
		if film.player != null:
			_merken(film.player, "abspann")
			_zeile("abspann", film.player)
	print("NACHGEFUEHRT ", film.reseeks, " groesste Abweichung ", film.max_drift)
