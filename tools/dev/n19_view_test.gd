extends SceneTree

## Lauf N19: Bildfolgen laufen von selbst durch, Tippen macht nichts kaputt, der Bildtakt ist gleichmäßig.
##   godot --path game --resolution 450x800 --script res://../tools/dev/n19_view_test.gd     (mit Fenster, echtes Tempo, rund 60 s)
var fails := 0
var SEQ: GDScript
var gs: Node

func check(ok: bool, text: String) -> void:
	print("  OK   " if ok else "  FAIL ", text)
	if not ok:
		fails += 1

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	SEQ = load("res://scripts/ui/story_sequence.gd")
	gs = root.get_node("GameState")
	gs.save_path = "user://n19_view_test.save"
	gs.wipe()
	_takt()
	# Die Abläufe hängen nicht zusammen: nebeneinander, jeder in eigener Folge. Musik gehört immer der letzten.
	var fertig := [0]
	for f: Callable in [_von_selbst, _viel_tippen, _sprung, _galerie, _ueberspringen, _standbilder]:
		(func() -> void:
			await f.call()
			fertig[0] += 1).call()
	while fertig[0] < 6:
		await process_frame
	print("n19_view_test: ", "alles OK" if fails == 0 else "%d FAIL" % fails)
	quit(1 if fails > 0 else 0)

func bis(f: Callable, sek: float) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < sek * 1000.0:
		if f.call():
			return true
		await process_frame
	return f.call()

func halter() -> Control:
	var h := Control.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(h)
	return h

## Der Takt allein, mit zitternden Bildabständen: jedes Filmbild steht gleich lang.
func _takt() -> void:
	print("== Bildtakt ==")
	var T: GDScript = load("res://scripts/ui/film_takt.gd")
	seed(19)
	for fall: Array in [[60.0, 30.0, [2]], [59.94, 30.0, [2]], [120.0, 30.0, [4]], [60.0, 24.0, [2, 3]], [120.0, 24.0, [5]], [144.0, 30.0, [4, 5]]]:
		var t: RefCounted = T.new(fall[1], fall[0])
		var d: float = 1.0 / float(fall[0])
		var rest := 0.0
		var bild := -1
		var steht := 0
		var zahl := {}
		for i in int(20.0 * float(fall[0])):
			var z := randf_range(-0.35, 0.35) * d
			t.weiter(d + z - rest)
			rest = z
			var b := int(floor((float(t.zeit) + 0.25 * float(t.bild)) * float(fall[1])))
			if b != bild:
				if bild > 0:
					zahl[steht] = int(zahl.get(steht, 0)) + 1
				bild = b
				steht = 0
			steht += 1
		var gut := true
		for k: int in zahl:
			gut = gut and k in fall[2]
		check(gut and absf(float(t.zeit) - 20.0) < 0.06, "%.2f Hz, %d Bilder/s: jedes Bild steht %s Bilder der Anzeige (%s), nach 20 s bei %.2f s" % [fall[0], fall[1], fall[2], zahl, t.zeit])

func _von_selbst() -> void:
	var h := halter()
	var s: Control = SEQ.play(h, "welt2")
	var ende := [false]
	s.finished.connect(func() -> void: ende[0] = true)
	var weg: Array = []
	var fehlt := 0
	var mehr := 0
	while not ende[0] and weg.size() < 5000:
		await process_frame
		if ende[0] or not is_instance_valid(s) or s._cur == null:
			continue
		if weg.is_empty() or weg[-1] != s.index:
			weg.append(s.index)
		if not s._cur.has_video() and not s._finishing:
			fehlt += 1
		mehr = maxi(mehr, s.find_children("*", "VideoStreamPlayer", true, false).size())
	check(weg == [0, 1, 2], "Ohne Tipp: alle drei Filme nacheinander, jeder einmal (%s)" % [weg])
	check(ende[0] and gs.note_seen("seq:welt2"), "Ohne Tipp: die Folge schließt sich und gilt als gesehen")
	check(fehlt == 0, "In keinem Bild fehlt der Film")
	check(mehr <= 2, "Höchstens zwei Player (%d)" % mehr)
	h.queue_free()

## Alle 40 ms ein Tipp: nie zwei Filme auf einmal, nie rückwärts, Ende genau einmal.
func _viel_tippen() -> void:
	var h := halter()
	var s: Control = SEQ.play(h, "intro")
	var ende := [0]
	s.finished.connect(func() -> void: ende[0] += 1)
	var weg: Array = []
	var zeiten: Array = []
	var t := Time.get_ticks_msec()
	var tipp := 0
	while is_instance_valid(s) and not s.is_queued_for_deletion() and Time.get_ticks_msec() - t < 40000:
		if s._cur != null and (weg.is_empty() or weg[-1] != s._cur.seq_index):
			weg.append(s._cur.seq_index)
			zeiten.append(Time.get_ticks_msec())
		if Time.get_ticks_msec() - tipp > 40:
			tipp = Time.get_ticks_msec()
			s.tap_screen()
		await process_frame
	var kurz := 99999
	for i in range(1, zeiten.size()):
		kurz = mini(kurz, int(zeiten[i]) - int(zeiten[i - 1]))
	check(weg == [0, 1, 2, 3], "Dauertippen: jeder Film kommt dran, keiner doppelt (%s)" % [weg])
	check(kurz >= 950, "Dauertippen: jeder Film steht mindestens eine Sekunde (kürzester %d ms)" % kurz)
	check(ende[0] == 1, "Dauertippen: die Folge endet genau einmal")
	h.queue_free()

func _sprung() -> void:
	var h := halter()
	var s: Control = SEQ.play(h, "intro")
	await bis(func() -> bool: return s._cur != null and not s._busy and s._clock - s._shown_at > 1.1, 8.0)
	var a: Control = s._cur
	s.tap_screen()
	check(a.jumping, "Tipp im Einmal-Film: Sprung ans Ende")
	var t := Time.get_ticks_msec()
	await bis(func() -> bool: return s.index == 1, 4.0)
	var ms := Time.get_ticks_msec() - t
	check(s.index == 1 and ms > 800 and ms < 1300, "danach geht es von selbst weiter (nach %d ms, Soll 1000)" % ms)
	# kurz vor dem natürlichen Ende getippt: genau ein Wechsel
	await bis(func() -> bool: return s._cur.seq_index == 1 and s._cur.rest() < 0.05, 14.0)
	s.tap_screen()
	await create_timer(0.8).timeout
	check(s.index == 2, "Tipp genau am Filmende: ein Wechsel, nicht zwei (Bild %d)" % (s.index + 1))
	# App im Hintergrund: die Filmzeit steht
	s._suspend(true)
	var z: float = s._cur.takt.gesamt()
	await create_timer(0.5).timeout
	check(is_equal_approx(s._cur.takt.gesamt(), z) and s._cur._player.paused, "App im Hintergrund: der Film steht")
	s._suspend(false)
	await create_timer(0.5).timeout
	check(s._cur.takt.gesamt() > z + 0.3 and s._cur._player.stream_position > z + 0.3, "zurück: er läuft weiter")
	h.queue_free()

func _galerie() -> void:
	var h := halter()
	var s: Control = SEQ.play_frame(h, "welt1", 1)
	var ende := [false]
	s.finished.connect(func() -> void: ende[0] = true)
	await bis(func() -> bool: return s._cur != null and s._cur.takt.runden >= 1, 12.0)
	await create_timer(1.0).timeout
	check(not ende[0] and s._cur.takt.runden == 1 and s._cur._player.stream_position > 0.8, "Galerie: ein einzelnes Bild läuft als Schleife, bis man tippt")
	s.tap_screen()
	await bis(func() -> bool: return ende[0], 2.0)
	check(ende[0] and not gs.note_seen("seq:welt1"), "Galerie: der Tipp schließt, die Folge zählt nicht als gesehen")
	h.queue_free()

func _ueberspringen() -> void:
	var h := halter()
	var s: Control = SEQ.play(h, "welt4")
	var ende := [0]
	s.finished.connect(func() -> void: ende[0] += 1)
	await bis(func() -> bool: return s.index == 1 and s._busy, 14.0)
	(s.find_child("Skip", true, false) as Button).pressed.emit()   # mitten in der Blende
	s.tap_screen()
	(s.find_child("Skip", true, false) as Button).pressed.emit()
	await create_timer(1.2).timeout
	check(ende[0] == 1 and gs.note_seen("seq:welt4") and not is_instance_valid(s), "Überspringen mitten in der Blende: ein Ende, Folge gesehen")
	h.queue_free()

func _standbilder() -> void:
	gs.settings["reduce_motion"] = true
	var h := halter()
	var s: Control = SEQ.play(h, "welt3")
	gs.settings["reduce_motion"] = false
	await bis(func() -> bool: return s.index == 1, 12.0)
	check(s.index == 1 and s.find_children("*", "VideoStreamPlayer", true, false).is_empty(), "Bewegung reduzieren: Standbilder wechseln nach ihrer Dauer von selbst")
	h.queue_free()
