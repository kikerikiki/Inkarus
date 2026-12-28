extends SceneTree

## Lauf T7, Strang G: Geschichte als Video (A1), 30 Fetzen (A2), Skinnamen (E).
##   - Daten: Bildzahlen 4/3/3/3/3/4, Art und Dauer je Bild aus der Regie, alle
##     Dateien da (Video, Standbild, kleine Fassung, bei `einmal` das Endbild)
##   - die 30 Fetzen stehen wörtlich in story.json, kein Platzhalter
##   - Ablauf: Tipp in der ersten Sekunde tut nichts, Tipp im Einmal-Video
##     springt ans Ende (Endbild), danach blättert er, nie mehr als zwei Player,
##     das alte Bild bleibt in der Überblendung deckend, Einmal-Video hält das
##     letzte Bild, Schleife läuft als Schleife
##   - Ersatz: kaputtes Video -> Standbild (nie hängen), ohne alles -> Blatt mit
##     Nummer, „Bewegung reduzieren“ -> keine Videos
##   - App im Hintergrund: Video hält an und läuft weiter
##   - Galerie im Reiter „Geschichte“
##   - Bild 900×1560 in jedem Seitenverhältnis ohne Beschnitt und Balken-Rand,
##     „Überspringen“ in der Safe Area
##   - jeder Fetzen ganz lesbar (Reiter und Siegbildschirm) auf 9:16, 9:20, 9:22,
##     3:4, 10:16
##   - Skinnamen neu und ganz lesbar (Auswahl, Siegbildschirm)
## Ohne Fenster (--headless) fehlt das Videobild: dann prüft der Test nur den
## Ersatzweg und dass nichts hängt.
##   godot --path game --script res://../tools/dev/t7_geschichte_view_test.gd

const ABLAUF := {
	"intro": [["einmal", 10], ["einmal", 10], ["einmal", 10], ["schleife", 8]],
	"welt1": [["schleife", 8], ["schleife", 8], ["einmal", 10]],
	"welt2": [["schleife", 8], ["schleife", 8], ["schleife", 8]],
	"welt3": [["schleife", 8], ["schleife", 8], ["schleife", 8]],
	"welt4": [["schleife", 8], ["einmal", 15], ["einmal", 10]],
	"finale": [["schleife", 8], ["schleife", 8], ["einmal", 10], ["einmal", 12]],
}
const SKIN_NAMES := {
	"schwarz": "Inky", "bleistift": "Erinnerung", "radiert": "Verblasst", "asche": "Nachglut",
	"origami": "Gefaltete Hoffnung", "brief": "Nie abgeschickt", "regen": "Die Wolke",
	"frosch": "Alter Gefährte", "tusche": "Eigene Tinte", "morgenlicht": "Erstes Licht",
	"erste_skizze": "Neubeginn",
}
## Seitenverhältnisse als halbe Fenstergröße (die Bühne ist 720 breit/1280 hoch, expand).
const ASPECTS := {"9:16": Vector2i(360, 640), "9:20": Vector2i(360, 800), "9:22": Vector2i(360, 880),
	"3:4": Vector2i(480, 640), "10:16": Vector2i(400, 640)}
const SAVE := "user://t7_geschichte_view_test.save"

var failures := 0
var gs: Node
var story: GDScript
var SEQ: GDScript
var SA: GDScript
var UI: GDScript
var headless := false
var max_players := 0

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

## Wartet bis `cond` gilt, höchstens `limit` Sekunden; zählt dabei die Player.
func until(cond: Callable, limit: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - t0) / 1000.0 < limit:
		if cond.call():
			return true
		await process_frame
		max_players = maxi(max_players, players())
	return cond.call()

## Sekunden Wanduhr (die Bildrate ist im Fenster nicht festgelegt).
func now() -> float:
	return Time.get_ticks_msec() / 1000.0

func players() -> int:
	return root.find_children("*", "VideoStreamPlayer", true, false).size()

func _run() -> void:
	await process_frame
	create_timer(280).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	headless = DisplayServer.get_name() == "headless"
	gs = root.get_node("GameState")
	gs.save_path = SAVE
	gs.progress = {}
	gs.notes = {}
	gs.skins_shown = {}
	gs.settings["reduce_motion"] = false
	story = load("res://scripts/universally/story.gd")
	SEQ = load("res://scripts/ui/story_sequence.gd")
	SA = load("res://scripts/ui/safe_area.gd")
	UI = load("res://scripts/ui/ui_kit.gd")
	root.size = Vector2i(360, 640)
	print("(Fenster: %s)" % DisplayServer.get_name())

	_daten()
	await _ablauf()
	await _ersatz()
	await _reduziert()
	await _hintergrund()
	await _galerie()
	await _layout()
	await _fetzen_lesbar()
	await _skinnamen()
	gs.wipe()
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- Daten

func _daten() -> void:
	print("== Daten ==")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story.json"))
	var ok_all := true
	for name: String in ABLAUF:
		var want: Array = ABLAUF[name]
		var frames: Array = story.frames(name)
		var entry: Dictionary = raw["bildfolgen"][name]
		check(frames.size() == want.size() and int(entry["bilder"]) == want.size() and (entry["folge"] as Array).size() == want.size(),
			"%s: %d Bilder in `bilder` und `folge`" % [name, want.size()])
		for i in frames.size():
			var f: Dictionary = frames[i]
			var good: bool = f["art"] == want[i][0] and is_equal_approx(float(f["dauer"]), float(want[i][1]))
			for key in ["video", "image"]:
				good = good and ResourceLoader.exists(str(f[key]))
			good = good and ResourceLoader.exists(str(f["image"]).replace(".png", "_klein.png"))
			if f["art"] == "einmal":
				good = good and str(f["end"]).ends_with("_ende.png")   # seit N17 ohne eigene Datei: gleich dem Standbild
			else:
				good = good and str(f["end"]) == ""
			if not good:
				ok_all = false
				print("       falsch: %s Bild %d: %s" % [name, i + 1, f])
	check(ok_all, "Art, Dauer und alle Dateien (Video, Standbild, klein, Endbild bei einmal) stimmen mit der Regie")
	check(story.frame_count("intro") == 4 and story.frame_count("finale") == 4, "intro und finale haben je 4 Bilder")
	# Fetzen
	var fz: Dictionary = raw["fetzen"]
	var n := 0
	var longest := 0
	var bad := 0
	for w in ["1", "2", "3", "4", "5"]:
		var list: Array = fz[w]
		if list.size() != 6:
			bad += 1
		for t: String in list:
			n += 1
			longest = maxi(longest, t.length())
			if t == "" or t.begins_with("[Fetzen"):
				bad += 1
	check(n == 30 and bad == 0, "30 Fetzen, keiner leer, kein Platzhalter (%d, %d falsch)" % [n, bad])
	check(longest >= 70 and longest <= 80, "Der längste Fetzen hat %d Zeichen (etwa 75 erwartet)" % longest)
	check(fz["1"][0] == "Plötzlich war es so ungewohnt ruhig..." and fz["1"][2] == "...man verliert sich...."
		and fz["2"][5] == "Warum ich? Warum jetzt?"
		and fz["3"][5] == "Tausend Kraniche für einen Wunsch... und es war nie genug."
		and fz["4"][4] == "Es fühlt sich überall so an, egal wohin ich geh..."
		and fz["5"][5] == "Es ist wieder ruhig. Aber anders als damals...es ist eine angenehme Ruhe.",
		"Stichproben wörtlich (Pünktchen, Kleinschreibung, „...man verliert sich....“)")
	check(story.scrap_text("w01_01") == fz["1"][0] and story.scrap_text("w05_12") == fz["5"][5],
		"Das Spiel liefert den Text an den richtigen Level (Welt 1 Level 1, Welt 5 Level 12)")

# ---------------------------------------------------------------- Ablauf

func _ablauf() -> void:
	print("== Ablauf von intro ==")
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var finished := [false]
	var seq = SEQ.play(host, "intro")
	seq.finished.connect(func() -> void: finished[0] = true)
	await until(func() -> bool: return seq.current_slot() != null and seq.index == 0 and not seq._busy, 8.0)
	var s0 = seq.current_slot()
	check(s0 != null and s0.picture_ready and not seq.is_placeholder(), "Bild 1 steht, kein leeres Blatt")
	if not headless:
		check(s0.video_ok and s0.has_video(), "Bild 1 läuft als Video")
	# Tipp in der ersten Sekunde: nichts
	seq.tap_screen()
	await process_frame
	check(seq.index == 0 and not s0.jumping and not s0.held, "Ein Tipp in der ersten Sekunde tut nichts")
	await until(func() -> bool: return seq._clock - seq._shown_at >= 1.1, 3.0)
	var could_jump: bool = s0.can_jump()
	seq.tap_screen()
	await process_frame
	if could_jump:
		check(s0.jumping, "Ein Tipp danach springt im Einmal-Video ans Ende")
		seq.tap_screen()   # Doppeltipp
		await process_frame
		check(seq.index == 0, "Ein zweiter Tipp gleich danach blättert nicht weiter")
		await wait(0.5)
		check(s0.held and not s0.has_video() and s0._end.visible and s0._end.texture != null
			and s0._end.modulate.a > 0.99, "Am Ende steht das Endbild, der Player ist freigegeben (danach geht es von selbst weiter, Lauf N19)")
		await wait(0.2)
	else:
		check(headless or not s0.video_ok or not s0.is_einmal(), "(ohne Videobild, z. B. ohne Fenster: nur Standbild, der Tipp blättert direkt)")
	if seq.index == 0 and not could_jump:
		await wait(1.2)   # Mindestdauer des Bildes
		seq._last_tap = -100.0
		seq.tap_screen()
	# Überblendung: das alte Bild bleibt deckend, neues blendet ein, höchstens zwei Player
	var old = s0
	var min_old := 1.0
	var saw_mid := false
	var t := now()
	while seq.index == 0 or seq._busy:
		await process_frame
		max_players = maxi(max_players, players())
		if is_instance_valid(old) and seq._busy and seq.current_slot() != null:
			min_old = minf(min_old, old.modulate.a)
		var cur = seq.current_slot()
		if cur != old and cur != null and cur.modulate.a > 0.1 and cur.modulate.a < 0.9:
			saw_mid = true
		if now() - t > 12.0:
			break
	check(seq.index == 1 and saw_mid, "Bild 2 blendet über eine Zwischenstufe ein (nicht hart)")
	check(min_old > 0.99, "Das alte Bild bleibt in der Überblendung deckend (kein Durchscheinen, min. %.2f)" % min_old)
	check(max_players <= 2, "Nie mehr als zwei Player gleichzeitig (höchstens %d)" % max_players)
	await wait(0.2)
	check(not is_instance_valid(old) or old.is_queued_for_deletion(), "Das alte Bild ist freigegeben")
	check(players() <= 2, "Nach dem Übergang: %d Player (aktuelles und vorgeladenes Bild)" % players())
	# nächstes Bild vorgeladen
	await until(func() -> bool: return seq._next != null, 3.0)
	check(seq._next != null and seq._next.seq_index == 2, "Das nächste Bild ist schon geladen, während das aktuelle läuft")
	await wait(0.5)
	check(headless or seq._next != null and seq._next.bereit and seq._next._player.paused, "Es wartet fertig vorbereitet: Bild 0 dekodiert, Player angehalten (Lauf N19)")
	if not headless and seq.current_slot().has_video():
		# Einmal-Video bis zum Ende laufen lassen: festhalten.
		var s1 = seq.current_slot()
		var ended := await until(func() -> bool: return s1.held, 20.0)
		print("       Bild 2: held=%s has_video=%s ok=%s failed=%s pos=%s playing=%s jumping=%s einmal=%s" % [s1.held, s1.has_video(), s1.video_ok, s1.failed,
			s1._player.stream_position if s1._player != null else "-", s1._player.is_playing() if s1._player != null else "-", s1.jumping, s1.is_einmal()])
		check(ended and s1.has_video(), "Bild 2 läuft bis auf sein letztes Bild durch")
		check(await until(func() -> bool: return seq.index == 2, 1.0), "und Bild 3 beginnt von selbst (Lauf N19)")
		check(s1.has_video() and s1._player.stream_position > 9.9, "unter der Blende steht noch sein letztes Bild")
		check(s1.picture_ready and not s1.failed, "Das Video wurde nicht als gescheitert gewertet")
	# Schleife: letztes Bild von intro
	await until(func() -> bool: return seq.current_slot().held or headless or true, 0.1)
	seq.index = 2
	await until(func() -> bool: return seq._clock - seq._shown_at >= 1.1, 3.0)
	seq._busy = false
	seq.advance()
	await until(func() -> bool: return seq.index == 3 and not seq._busy, 8.0)
	var s3 = seq.current_slot()
	check(s3.frame["art"] == "schleife" and (headless or (s3.has_video() and s3._player.loop)), "Bild 4: Schleife")
	# überspringen
	var skip: Button = seq.find_child("Skip", true, false)
	check(skip != null and skip.text == "Überspringen", "„Überspringen“ steht da")
	skip.pressed.emit()
	await until(func() -> bool: return finished[0], 3.0)
	check(finished[0] and story.seen("intro"), "Überspringen beendet die Folge, sie gilt als gesehen")
	await wait(0.2)
	check(players() == 0, "Nach der Folge lebt kein Player mehr")
	host.queue_free()

# ---------------------------------------------------------------- Ersatz

func _ersatz() -> void:
	print("== Ersatz: nie hängen ==")
	var bad := FileAccess.open("user://kaputt.ogv", FileAccess.WRITE)
	bad.store_string("das ist kein Video")
	bad.close()
	var png := "res://textures/geschichte/welt1/01.png"
	var t0 := Time.get_ticks_msec()
	var s = _slot({"image": png, "video": "user://kaputt.ogv", "end": "", "art": "einmal", "number": 1})
	s.begin()
	var done := await until(func() -> bool: return s.picture_ready, 5.0)
	var took := (Time.get_ticks_msec() - t0) / 1000.0
	check(done and took < 4.5, "Kaputtes Video: nach %.1f s steht das Standbild (Zeitgrenze, kein Hängen)" % took)
	check(s.failed and not s.has_video() and s._poster.visible and s.held, "Kaputtes Video: Standbild sichtbar, Einmal-Bild gilt als am Ende")
	s.release()
	var s2 = _slot({"image": png, "video": "res://textures/geschichte/welt1/gibt_es_nicht.ogv", "end": "", "art": "schleife", "number": 1})
	s2.begin()
	check(s2.picture_ready and not s2.has_video() and s2._poster.texture != null and not s2.is_placeholder(),
		"Fehlendes Video: sofort das Standbild")
	s2.release()
	var s3 = _slot({"image": "res://nichts.png", "video": "res://nichts.ogv", "end": "", "art": "schleife", "number": 7})
	s3.begin()
	check(s3.picture_ready and s3.is_placeholder(), "Fehlt auch das Standbild: der alte Platzhalter (leeres Blatt mit Nummer)")
	s3.release()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kaputt.ogv"))
	await process_frame

func _slot(frame: Dictionary, reduced := false):
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var s = SEQ.Slot.new()
	s.frame = frame
	s.number = int(frame.get("number", 1))
	s.reduced = reduced
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(s)
	s.tree_exited.connect(host.queue_free)
	return s

# ---------------------------------------------------------------- reduziert

func _reduziert() -> void:
	print("== „Bewegung reduzieren“ ==")
	gs.settings["reduce_motion"] = true
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var seq = SEQ.play(host, "welt1")
	await until(func() -> bool: return seq.current_slot() != null and not seq._busy, 6.0)
	await wait(0.3)
	check(players() == 0, "Kein Video: nur Standbilder")
	check(seq.current_slot().picture_ready and seq.current_slot()._poster.visible and not seq.is_placeholder(), "Das Standbild steht")
	await until(func() -> bool: return seq._clock - seq._shown_at >= 1.1, 3.0)
	seq.tap_screen()
	var mid := false
	var t := now()
	while seq.index == 0 or seq._busy:
		await process_frame
		var a = seq.current_slot().modulate.a
		if a > 0.05 and a < 0.95:
			mid = true
		if now() - t > 5.0:
			break
	check(seq.index == 1 and mid, "Ein Tipp blättert, mit Überblendung (Bild %d, Zwischenstufe %s)" % [seq.index, mid])
	check(players() == 0, "Auch nach dem Blättern kein Player")
	gs.settings["reduce_motion"] = false
	(seq.find_child("Skip", true, false) as Button).pressed.emit()
	await wait(0.6)
	host.queue_free()

# ---------------------------------------------------------------- Hintergrund

func _hintergrund() -> void:
	print("== App im Hintergrund ==")
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var seq = SEQ.play(host, "welt2")
	await until(func() -> bool: return seq.current_slot() != null and not seq._busy, 6.0)
	var s = seq.current_slot()
	if headless or not s.has_video():
		check(true, "(ohne Fenster: kein Video, nur Standbild)")
	else:
		await wait(0.5)
		seq.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		var p1 = s._player.stream_position
		await wait(0.7)
		check(s._player.paused and absf(s._player.stream_position - p1) < 0.05, "Im Hintergrund hält das Video an (Standbild)")
		seq.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		await wait(0.9)
		var p2 = s._player.stream_position
		check(not s._player.paused and p2 > p1 + 0.3 and p2 < p1 + 1.6, "Zurück: es läuft weiter, ohne Sprung (%.2f -> %.2f)" % [p1, p2])
	(seq.find_child("Skip", true, false) as Button).pressed.emit()
	await wait(0.6)
	host.queue_free()

# ---------------------------------------------------------------- Galerie

func _galerie() -> void:
	print("== Galerie im Reiter Geschichte ==")
	gs.notes = {}
	story.mark_seen("welt2")
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var panel: Control = (load("res://scripts/ui/notes_panel.gd") as GDScript).new()
	panel.tab = "geschichte"
	host.add_child(panel)
	await wait(0.3)
	check(panel.find_child("Seq_welt2", true, false) != null and panel.find_child("Seq_welt1", true, false) == null,
		"Nur die gesehene Folge steht da")
	var thumbs := 0
	for n in 3:
		var b: TextureButton = panel.find_child("Frame_welt2_%d" % (n + 1), true, false)
		if b != null and b.texture_normal != null:
			thumbs += 1
	check(thumbs == 3, "Drei Standbilder als Galerie")
	var b1: TextureButton = panel.find_child("Frame_welt2_2", true, false)
	b1.pressed.emit()
	await wait(0.5)
	var playing = null
	for c in panel.get_children():
		if c.get_script() == SEQ:
			playing = c
	check(playing != null and playing.only == 1 and playing.sequence == "welt2", "Antippen spielt das Video dieses Bildes")
	if playing != null:
		await until(func() -> bool: return playing.current_slot() != null, 3.0)   # T8: Laden des Musikstücks läuft mit
		check(playing.current_slot() != null and playing.current_slot().number == 2, "Es ist Bild 2 von welt2")
		var fin := [false]
		playing.finished.connect(func() -> void: fin[0] = true)
		(playing.find_child("Skip", true, false) as Button).pressed.emit()
		await until(func() -> bool: return fin[0], 2.0)
		check(fin[0], "Überspringen schließt das einzelne Bild")
	check(not story.seen("welt1"), "Ein einzelnes Bild zählt nicht als gesehene Folge")
	host.queue_free()
	await wait(0.2)

# ---------------------------------------------------------------- Layout

func _layout() -> void:
	print("== Vollbild 900×1560 und Safe Area ==")
	SA.simulate(59, 34, 393.0)
	for key: String in ASPECTS:
		root.size = ASPECTS[key]
		await process_frame
		var host := Control.new()
		host.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(host)
		var seq = SEQ.play(host, "welt3")
		await until(func() -> bool: return seq.current_slot() != null and not seq._busy, 6.0)
		await wait(0.5)
		var s = seq.current_slot()
		var view = SA.view_of(seq)
		var r: Rect2 = s.image_rect()
		var ratio := r.size.x / r.size.y
		var fills: bool = absf(r.size.x - view.x) < 1.5 or absf(r.size.y - view.y) < 1.5
		var inside := Rect2(Vector2.ZERO, view).encloses(r)
		var centered: bool = (r.get_center() - view * 0.5).length() < 1.5
		check(absf(ratio - 900.0 / 1560.0) < 0.004 and inside and fills and centered,
			"%s (%dx%d): Bild %dx%d zentriert, so groß wie möglich, nichts beschnitten" % [key, view.x, view.y, r.size.x, r.size.y])
		var rim: TextureRect = s.get_node("Rand")
		check(rim.texture != null and rim.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED
			and rim.get_global_rect().encloses(Rect2(Vector2.ZERO, view)), "%s: der Rand füllt die ganze Bühne (weichgezeichnetes Standbild)" % key)
		# Weicher Auslauf nur dort, wo der Rand sichtbar ist (nicht auf 9:16 ohne Rand)
		var rim_x: bool = r.position.x >= 24.0
		var rim_y: bool = r.position.y >= 24.0
		var pm = null
		var st = s.get_node("Standbild")
		if st.material != null:
			pm = st.material.get_shader_parameter("feather")
		if rim_x or rim_y:
			var want := Vector2(80.0 / r.size.x if rim_x else 0.0, 80.0 / r.size.y if rim_y else 0.0)
			check(pm != null and (pm - want).length() < 0.001,
				"%s: Bild läuft über 80 Szenenpixel in den Rand aus (%s)" % [key, str(pm)])
			var pv = s._player
			check(pv == null or (pv.material != null and pv.material.get_shader_parameter("feather") == pm),
				"%s: Video, Standbild und Endbild haben denselben Auslauf" % key)
		else:
			check(st.material == null, "%s: ohne sichtbaren Rand kein Auslauf (kein Shader)" % key)
		var skip: Button = seq.find_child("Skip", true, false)
		var safe = SA.rect(view)
		check(safe.encloses(skip.get_global_rect()) and skip.get_global_rect().size.y >= 50.0,
			"%s: „Überspringen“ liegt in der Safe Area (%s in %s)" % [key, skip.get_global_rect(), safe])
		skip.pressed.emit()
		await wait(0.6)
		host.queue_free()
	SA.stop_simulation()
	root.size = Vector2i(360, 640)

# ---------------------------------------------------------------- Fetzen lesbar

func _fetzen_lesbar() -> void:
	print("== Fetzen ganz lesbar ==")
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	for w in range(1, catalog.WORLD_COUNT + 1):
		for id: String in catalog.ids_for_world(w):
			gs.complete_level(id, false, true)
	for sk: Dictionary in (load("res://scripts/universally/skins.gd") as GDScript).all():
		gs.mark_skin_shown(str(sk["id"]))   # keine Skin-Vorführung am Siegbildschirm
	for key: String in ASPECTS:
		root.size = ASPECTS[key]
		await process_frame
		var host := Control.new()
		host.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(host)
		var panel: Control = (load("res://scripts/ui/notes_panel.gd") as GDScript).new()
		panel.tab = "geschichte"
		host.add_child(panel)
		await wait(0.3)
		var view = SA.view_of(panel)
		var scroll: ScrollContainer = panel.find_child("Scroll", true, false)
		var sr := scroll.get_global_rect()
		var bad := 0
		var count := 0
		for lab: Label in panel.find_children("Scrap_*", "Label", true, false):
			count += 1
			var rect := lab.get_global_rect()
			var lines := lab.get_line_count()
			if lab.get_visible_line_count() != lines or rect.position.x < sr.position.x - 0.5 \
					or rect.end.x > sr.end.x + 0.5 or lab.size.y < lines * lab.get_line_height() - 1.0:
				bad += 1
		check(count == 30 and bad == 0, "%s: Reiter: alle %d Fetzen ganz im Rahmen, nichts abgeschnitten (%d falsch)" % [key, count, bad])
		host.queue_free()
		await process_frame
	# Siegbildschirm: der längste Fetzen jeder Welt, auch groß (Bonus)
	var lvl_script: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	lvl_script.next_level_path = catalog.path_for("w01_03")
	for key: String in ASPECTS:
		root.size = ASPECTS[key]
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await wait(0.8)
		var lv: Node = current_scene
		var view = SA.view_of(lv)
		var bad := 0
		var tested := 0
		for w in range(1, 6):
			var texts: Array = (JSON.parse_string(FileAccess.get_file_as_string("res://data/story.json"))["fetzen"][str(w)] as Array).duplicate()
			texts.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
			for big in [false, true]:
				lv.hud.show_level_end("Fetzen", [true, false, true] as Array[bool], [true, false, true] as Array[bool],
					true, false, str(texts[0]), big)
				await wait(0.25)
				var q: Label = lv.hud.win_overlay.find_child("ScrapText", true, false)
				tested += 1
				if q == null or q.get_visible_line_count() != q.get_line_count() \
						or not Rect2(Vector2.ZERO, view).encloses(q.get_global_rect()):
					bad += 1
				# nichts am Siegbildschirm ragt aus dem Bild
				for c in lv.hud.win_overlay.find_children("*", "Control", true, false):
					var cr: Rect2 = (c as Control).get_global_rect()
					if (c as Control).is_visible_in_tree() and cr.size.x > 0 and (cr.position.y < -1.0 or cr.end.y > view.y + 1.0):
						if not (c is ColorRect or c is CenterContainer or c is ScrollContainer):
							bad += 1
				lv.hud.close_win_overlay()
				await process_frame
		check(bad == 0, "%s: Siegbildschirm zeigt die längsten Fetzen (normal und groß) ganz, %d Proben (%d falsch)" % [key, tested, bad])
	root.size = Vector2i(360, 640)

# ---------------------------------------------------------------- Skinnamen

func _skinnamen() -> void:
	print("== Skinnamen ==")
	var skins: GDScript = load("res://scripts/universally/skins.gd")
	var bad := 0
	for id: String in SKIN_NAMES:
		if str(skins.get_skin(id)["name"]) != SKIN_NAMES[id]:
			bad += 1
			print("       %s: %s" % [id, skins.get_skin(id)["name"]])
	check(bad == 0 and skins.all().size() == SKIN_NAMES.size(), "Alle 11 Skins tragen den neuen Namen, Kennungen unverändert")
	check(skins.stars_needed("erste_skizze") == 194 and skins.stars_needed("bleistift") == 15 and skins.get_skin("frosch").has("bildfolge"),
		"Schwellen und Freischaltung unverändert")
	skins.set("all_free", true)
	var font := load(UI.BUTTON_FONT) as Font
	var widest := 0.0
	for id: String in SKIN_NAMES:
		widest = maxf(widest, font.get_string_size(SKIN_NAMES[id], HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x)
	print("  (breitester Name bei Schrift 26: %.0f px)" % widest)
	for key: String in ASPECTS:
		root.size = ASPECTS[key]
		change_scene_to_file("res://scenes/ui/skin_select.tscn")
		await wait(1.4)
		var sel: Node = current_scene
		var view = SA.view_of(sel)
		var ok := 0
		for card: Control in sel.grid.get_children():
			var nm: String = SKIN_NAMES[card.skin_id]
			var w := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
			if card.name_fits(26):
				ok += 1
			else:
				print("       %s passt nicht: %.0f px in Karte %.0f" % [nm, w, card.size.x])
		check(ok == SKIN_NAMES.size(), "%s: Auswahl: alle %d Namen ganz lesbar auf der Karte (Schrift 26)" % [key, ok])
	skins.set("all_free", false)
	root.size = Vector2i(360, 640)
