extends SceneTree

## Lauf T8, Strang M, Teil A und B5: Musik der Bildfolgen und WebP-Standbilder.
##   - Daten: sechs Stücke, `loop = true` und `loop_offset` laut json im Stream,
##     Länge stimmt, Pfad je Folge
##   - Start: Das Stück startet in dem Frame, in dem das erste Bild steht (nicht
##     beim Laden), mit dem Offset 0; Weltmusik davor ganz aus, nie zwei Stücke
##     hörbar übereinander
##   - Durchlauf: Tippen (auch Doppeltipp, Sprung ans Ende), kein Neustart, die
##     Position läuft weiter
##   - Ende („Überspringen“, Ende der Folge, Szene weg): 1,5 s Ausblendung, DANN
##     kommt die Weltmusik zurück, genau einmal; ein Szenenwechsel (play_world)
##     mitten in der Ausblendung schneidet sie nicht ab und startet nichts doppelt
##   - Aufrufwege: Overlay über der Karte, eigene Szene (Intro vom Titel), Ende
##     einer Welt auf der Karte (Abspann bleibt „leise“), Menü (Galerie)
##   - Galerie: Einsatz an der Stelle, an der das Bild bei normaler Dauer beginnt
##   - Regler 0, Ducken, Stille, App im Hintergrund, „Bewegung reduzieren“
##   - B5: alle Standbilder als verlustbehaftetes WebP importiert (Qualität 0,9)
## Im Fenster kommen echte Videobilder, headless nur der Ersatzweg (Standbild).
##   godot --path game --script res://../tools/dev/t8_musik_view_test.gd

const FOLGEN := {
	"intro": {"loop": 46.0, "laenge": 62.0, "dauer": [10, 10, 10, 8]},
	"welt1": {"loop": 36.0, "laenge": 52.0, "dauer": [8, 8, 10]},
	"welt2": {"loop": 32.0, "laenge": 48.0, "dauer": [8, 8, 8]},
	"welt3": {"loop": 32.0, "laenge": 48.0, "dauer": [8, 8, 8]},
	"welt4": {"loop": 45.0, "laenge": 61.0, "dauer": [8, 15, 10]},
	"finale": {"loop": 50.0, "laenge": 66.0, "dauer": [8, 8, 10, 14]},
}
const SAVE := "user://t8_musik_view_test.save"
const SOLUTIONS := "res://../tools/dev/solutions.json"

var failures := 0
var gs: Node
var music: Node
var SEQ: GDScript
var headless := false
## Wie lange (ms) Weltmusik und Folgenmusik zugleich hörbar waren (> -40 dB), und die
## Zeit des letzten Prüfens.
var overlap_ms := 0.0
var _last_watch := 0

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

## Wartet bis `cond` gilt (höchstens `limit` Sekunden Wanduhr) und prüft dabei
## jeden Frame, ob zwei Stücke zugleich hörbar sind.
func until(cond: Callable, limit: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - t0) / 1000.0 < limit:
		if cond.call():
			return true
		await process_frame
		_watch_overlap()
	return cond.call()

func idle(seconds: float) -> void:
	var t0 := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - t0) / 1000.0 < seconds:
		await process_frame
		_watch_overlap()

func _watch_overlap() -> void:
	var now := Time.get_ticks_usec()
	var dt := (now - _last_watch) / 1000.0 if _last_watch > 0 else 0.0
	_last_watch = now
	var sp: AudioStreamPlayer = music.story_player()
	if sp == null or not sp.playing or sp.volume_db < -40.0:
		return
	for p: AudioStreamPlayer in music.players():
		if p.playing and p.volume_db > -40.0:
			overlap_ms += minf(dt, 100.0)
			return

func world_audible() -> bool:
	for p: AudioStreamPlayer in music.players():
		if p.playing and p.volume_db > -40.0:
			return true
	return false

func story_audible() -> bool:
	var sp: AudioStreamPlayer = music.story_player()
	return sp != null and sp.playing and sp.volume_db > -40.0

func is_idle() -> bool:
	return music.story_state() == 0

func is_playing_state() -> bool:
	return music.story_state() == 2

func _run() -> void:
	await process_frame
	create_timer(280).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	headless = DisplayServer.get_name() == "headless"
	gs = root.get_node("GameState")
	music = root.get_node("Music")
	gs.save_path = SAVE
	gs.progress = {}
	gs.notes = {}
	gs.skins_shown = {}
	gs.settings["reduce_motion"] = false
	gs.settings["music_volume"] = 0.6
	SEQ = load("res://scripts/ui/story_sequence.gd")
	root.size = Vector2i(360, 640)
	print("(Fenster: %s)" % DisplayServer.get_name())

	_daten()
	_b5()
	await _start_und_ablauf()
	await _ende_und_wechsel()
	await _regler_stille_hintergrund()
	await _reduziert()
	await _galerie()
	await _aufrufwege()
	await _echtes_ende()
	gs.wipe()
	print("Überlappung Welt/Folge insgesamt: %.0f ms bei %d Starts" % [overlap_ms, music.story_starts])
	check(overlap_ms < 100.0 * maxf(1.0, music.story_starts), "über alle Starts: höchstens 100 ms je Start (%.0f ms)" % overlap_ms)
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- Daten

func _daten() -> void:
	print("== Daten: Stücke, Schleife, Offset ==")
	for name: String in FOLGEN:
		var d: Dictionary = FOLGEN[name]
		var path := "res://audio/geschichte/%s.ogg" % name
		check(ResourceLoader.exists(path) and music.story_music_path(name) == path, "%s: Stück liegt unter %s" % [name, path])
		var st := load(path) as AudioStreamOggVorbis
		check(st != null and st.loop and is_equal_approx(st.loop_offset, float(d["loop"])),
			"%s: loop = true, loop_offset = %.1f s (ist %s)" % [name, d["loop"], str(st.loop_offset) if st else "?"])
		check(st != null and absf(st.get_length() - float(d["laenge"])) < 0.2,
			"%s: Länge %.2f s (json: %.0f s)" % [name, st.get_length() if st else 0.0, d["laenge"]])
		var total := 0.0
		for x in d["dauer"]:
			total += x
		var story: GDScript = load("res://scripts/universally/story.gd")
		var frames: Array = story.frames(name)
		var sum := 0.0
		for f: Dictionary in frames:
			sum += float(f["dauer"])
		check(is_equal_approx(sum, total) and is_equal_approx(story.music_offset(name, frames.size() + 1), total),
			"%s: Summe der Bilddauern %.0f s, music_offset stimmt" % [name, total])
		check(is_equal_approx(story.music_offset(name, 1), 0.0) and is_equal_approx(story.music_offset(name, 2), float(frames[0]["dauer"])),
			"%s: Offset von Bild 1 ist 0, von Bild 2 die Dauer von Bild 1" % name)

# ---------------------------------------------------------------- B5

func _b5() -> void:
	print("== B5: Standbilder als WebP ==")
	var n := 0
	var lossy := 0
	var webp := 0
	var res_ok := 0
	for seq: String in FOLGEN:
		var dir := "res://textures/geschichte/%s" % seq
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".png"):
				continue
			n += 1
			var cfg := ConfigFile.new()
			cfg.load("%s/%s.import" % [dir, f])
			if int(cfg.get_value("params", "compress/mode", 0)) == 1 \
					and is_equal_approx(float(cfg.get_value("params", "compress/lossy_quality", 0.0)), 0.85):
				lossy += 1
			var imported := str(cfg.get_value("remap", "path", ""))
			if imported != "" and FileAccess.file_exists(imported):
				var bytes := FileAccess.get_file_as_bytes(imported)
				if bytes.size() > 100 and bytes.slice(0, 4).get_string_from_ascii() == "GST2":
					for i in range(20, 90):
						if bytes.slice(i, i + 4).get_string_from_ascii() == "RIFF" \
								and bytes.slice(i + 8, i + 16).get_string_from_ascii() == "WEBPVP8 ":
							webp += 1
							break
			# Größe wie vorher (Auflösung gleich), Quelle bleibt da
			var tex := load("%s/%s" % [dir, f]) as Texture2D
			var src := Image.load_from_file(ProjectSettings.globalize_path("%s/%s" % [dir, f]))
			if tex != null and src != null and tex.get_size() == Vector2(src.get_size()):
				res_ok += 1
	check(n == 68, "68 Standbilder (inkl. _ende, _klein, _rand) (sind: %d)" % n)
	check(lossy == n, "alle: compress/mode=1 (verlustbehaftet), lossy_quality=0.85 (%d von %d)" % [lossy, n])
	check(webp == n, "alle importierten Dateien enthalten WebP (%d von %d)" % [webp, n])
	check(res_ok == n, "Auflösung unverändert, die PNG-Quellen liegen noch da (%d von %d)" % [res_ok, n])

# ---------------------------------------------------------------- Start, Ablauf

func host() -> Control:
	var h := Control.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(h)
	return h

func _start_und_ablauf() -> void:
	print("== Start mit dem ersten Bild, Durchlauf ohne Neustart ==")
	music.play_world(2)
	await idle(0.5)
	check(music.world == 2 and world_audible() and is_idle(), "vorher: Welt 2 läuft, keine Folge")
	var starts_before: int = music.story_starts
	var h := host()
	var seq = SEQ.play(h, "intro")
	await process_frame
	check(not is_idle() and music.world == 0, "Folge öffnet: Weltmusik aus (world = 0)")
	check(music.story_player() == null or not music.story_player().playing, "Stück startet nicht beim Laden")
	await until(func() -> bool: return is_playing_state(), 8.0)
	var log: Dictionary = seq.music_log
	check(is_playing_state() and not log.is_empty() and music.story_starts == starts_before + 1,
		"Stück läuft, genau einmal gestartet")
	var gap_ms := (int(log.get("music_us", 0)) - int(log.get("picture_us", 0))) / 1000.0
	check(not log.is_empty() and gap_ms >= 0.0 and gap_ms < 5.0,
		"Start im selben Bild wie das erste Bild (%.3f ms Abstand im Code)" % gap_ms)
	var s0 = seq.current_slot()
	await until(func() -> bool: return seq.current_slot() != null and not seq._busy, 8.0)
	s0 = seq.current_slot()
	check(s0 != null and s0.picture_ready, "Bild 1 steht")
	var sp: AudioStreamPlayer = music.story_player()
	check(sp.stream.resource_path == "res://audio/geschichte/intro.ogg", "es ist das Stück „intro“")
	check(sp.volume_db > -0.5 and sp.bus == &"Musik", "volle Lautstärke auf dem Bus „Musik“ (%.2f dB)" % sp.volume_db)
	check(not world_audible(), "Weltmusik ist ganz aus")
	var pos0 := sp.get_playback_position()
	# Durchtippen: Doppeltipp, Sprung ans Ende, Weiterblättern
	var positions := [pos0]
	for round in 4:
		await until(func() -> bool: return seq._clock - seq._shown_at >= 1.1 and not seq._busy, 4.0)
		seq._last_tap = -100.0
		seq.tap_screen()
		seq.tap_screen()   # Doppeltipp
		await idle(0.7)
		if round == 1:
			seq._last_tap = -100.0
			seq.tap_screen()
			await idle(0.7)
		positions.append(sp.get_playback_position())
	check(music.story_starts == starts_before + 1, "Tippen, Doppeltipp, Sprung ans Ende starten nichts neu (Starts: %d)" % (music.story_starts - starts_before))
	var rising := true
	for i in range(1, positions.size()):
		rising = rising and (positions[i] > positions[i - 1] or positions[i] < positions[i - 1] - 5.0)   # nur Schleifensprung darf fallen
	check(rising, "Die Position läuft über alle Tipps weiter: %s" % str(positions.map(func(p: float) -> String: return "%.1f" % p)))
	check(sp.playing and is_playing_state(), "nach vier Tipps läuft das Stück")
	# Musik behält die Zeit: Sprung nicht zurück auf 0
	check(float(positions[positions.size() - 1]) > 2.0, "die Musik ist nach den Tipps nicht bei 0 (%.1f s)" % positions[positions.size() - 1])
	# „Überspringen“ ändert vorher nichts
	var t_skip := Time.get_ticks_msec()
	seq._skip.pressed.emit()
	await process_frame
	check(music.story_state() == 3, "Überspringen: Ausblendung beginnt (Zustand FADING)")
	await idle(0.7)
	check(story_audible() and not world_audible() and music.world == 0, "0,7 s nach dem Ende: Stück klingt aus, Weltmusik noch nicht da")
	var v_mid := sp.volume_db
	await until(func() -> bool: return is_idle(), 3.0)
	var dt := (Time.get_ticks_msec() - t_skip) / 1000.0
	check(dt >= 1.4 and dt <= 1.9, "Ausblendung dauert rund 1,5 s (%.2f s)" % dt)
	check(v_mid < -1.0 and v_mid > -20.0, "mitten in der Ausblendung stufenlos leiser (%.1f dB bei 0,7 s)" % v_mid)
	check(not sp.playing, "Stück steht danach")
	await idle(0.3)
	check(music.world == 2 and world_audible() and music.story_resumes >= 1, "DANN kommt Welt 2 zurück")
	h.queue_free()
	# nie zwei Stücke übereinander
	check(overlap_ms < 100.0, "nie zwei Stücke übereinander: höchstens ein 0,04-s-Abschnitt beim Start (%.0f ms)" % overlap_ms)

# ---------------------------------------------------------------- Ende und Wechsel

func _ende_und_wechsel() -> void:
	print("== Szenenwechsel mitten in der Ausblendung ==")
	music.play_world(1)
	await idle(0.4)
	var w_starts: int = music.starts
	var h := host()
	var seq = SEQ.play(h, "welt1")
	await until(func() -> bool: return is_playing_state(), 8.0)
	await idle(0.5)
	seq._skip.pressed.emit()
	await idle(0.4)
	# neuer Raum / neue Karte ruft mitten in der Ausblendung
	var sp: AudioStreamPlayer = music.story_player()
	var v1 := sp.volume_db
	music.play_world(3)
	await idle(0.4)
	var v2 := sp.volume_db
	check(music.story_state() == 3 and sp.playing and v2 < v1, "mitten in der Ausblendung: sie läuft weiter (%.1f -> %.1f dB), nichts abgeschnitten" % [v1, v2])
	check(not world_audible() and music.starts == w_starts, "Weltmusik startet erst nach der Ausblendung (keine neuen Starts)")
	await until(func() -> bool: return is_idle(), 3.0)
	await idle(0.3)
	check(music.world == 3 and world_audible() and music.starts == w_starts + 1,
		"danach genau ein Start der Musik von Welt 3 (Starts +%d)" % (music.starts - w_starts))
	h.queue_free()
	await idle(0.2)

	print("== Folge fällt aus dem Baum, neue Folge in der Ausblendung ==")
	var h2 := host()
	var seq2 = SEQ.play(h2, "welt2")
	await until(func() -> bool: return is_playing_state(), 8.0)
	await idle(0.3)
	h2.queue_free()   # ohne „Überspringen“: _exit_tree
	await idle(0.3)
	check(music.story_state() == 3, "Folge ohne Ende aus dem Baum: Musik blendet trotzdem aus")
	var h3 := host()
	var seq3 = SEQ.play(h3, "welt3")
	await until(func() -> bool: return is_playing_state(), 8.0)
	await idle(0.4)
	var playing_story := 0
	for p: AudioStreamPlayer in music.story_players():
		if p.playing and p.volume_db > -40.0:
			playing_story += 1
	check(music.story_player().stream.resource_path.ends_with("welt3.ogg") and playing_story == 1,
		"die neue Folge löst die ausklingende ab: nur ein Stück hörbar")
	seq3._skip.pressed.emit()
	await until(func() -> bool: return is_idle(), 3.0)
	h3.queue_free()
	await idle(0.5)
	check(music.world == 3 and world_audible(), "am Ende wieder Welt 3")

# ---------------------------------------------------------------- Regler, Stille, Hintergrund

func _regler_stille_hintergrund() -> void:
	print("== Regler, Ducken, Stille, Hintergrund ==")
	var bus := AudioServer.get_bus_index("Musik")
	var h := host()
	var seq = SEQ.play(h, "welt4")
	await until(func() -> bool: return is_playing_state(), 8.0)
	var sp: AudioStreamPlayer = music.story_player()
	gs.set_setting("music_volume", 0.3)
	await process_frame
	check(is_equal_approx(AudioServer.get_bus_volume_db(bus), linear_to_db(0.3) + music.MIX_DB) and not AudioServer.is_bus_mute(bus),
		"Regler 0,3 während der Folge zieht am Bus, Stück läuft")
	gs.set_setting("music_volume", 0.0)
	await process_frame
	check(AudioServer.is_bus_mute(bus) and sp.playing, "Regler 0: Bus stumm, das Stück läuft lautlos weiter (Position bleibt)")
	var p0 := sp.get_playback_position()
	await idle(0.4)
	check(sp.get_playback_position() > p0, "… und die Position läuft (%.2f -> %.2f s)" % [p0, sp.get_playback_position()])
	gs.set_setting("music_volume", 0.6)
	await process_frame
	check(not AudioServer.is_bus_mute(bus), "Regler wieder auf, Bus nicht mehr stumm")
	music.silence(true)
	await idle(0.7)
	check(sp.volume_db > -0.5 and sp.playing, "Stille der Räume (silence) lässt das Stück der Folge klingen")
	music.duck(0.6)
	await idle(0.2)
	check(music.duck_db() < -3.0 and sp.playing, "Ducken wirkt am Bus (%.1f dB), Stück läuft" % music.duck_db())
	await idle(1.2)
	check(absf(music.duck_db()) < 0.5, "Ducken ist wieder weg")
	# Hintergrund
	var pa := sp.get_playback_position()
	music.set_paused(true)
	await idle(0.4)
	var pb := sp.get_playback_position()
	check(sp.stream_paused and absf(pb - pa) < 0.12, "App im Hintergrund: Stück hält an (%.2f -> %.2f s)" % [pa, pb])
	music.set_paused(false)
	await idle(0.4)
	var pc := sp.get_playback_position()
	check(not sp.stream_paused and pc > pb + 0.2 and pc < pb + 1.0, "danach läuft es an derselben Stelle weiter (%.2f -> %.2f s)" % [pb, pc])
	# Die Folge pausiert mit
	seq._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(seq._suspended, "die Folge selbst hält zugleich an")
	seq._suspend(false)
	music.silence(false)
	seq._skip.pressed.emit()
	await until(func() -> bool: return is_idle(), 3.0)
	h.queue_free()
	await idle(0.3)

# ---------------------------------------------------------------- Bewegung reduzieren

func _reduziert() -> void:
	print("== „Bewegung reduzieren“ ==")
	gs.settings["reduce_motion"] = true
	music.play_world(1)
	await idle(0.3)
	var h := host()
	var seq = SEQ.play(h, "finale")
	await until(func() -> bool: return is_playing_state(), 8.0)
	var s0 = seq.current_slot()
	await until(func() -> bool: return seq.current_slot() != null, 5.0)
	s0 = seq.current_slot()
	check(is_playing_state() and not s0.has_video(), "ohne Video (Standbild) startet die Musik trotzdem, mit dem Standbild")
	check(is_equal_approx(float(seq.music_log.get("offset", -1.0)), 0.0) and music.story_player().volume_db > -0.5,
		"Musik gleich laut und ab Anfang wie sonst")
	seq._skip.pressed.emit()
	await until(func() -> bool: return is_idle(), 3.0)
	gs.settings["reduce_motion"] = false
	h.queue_free()
	await idle(0.3)

# ---------------------------------------------------------------- Galerie

func _galerie() -> void:
	print("== Galerie: ein Bild, Musik an der Stelle des Bildes ==")
	gs.notes = {}
	music.play_menu()
	await idle(0.4)
	var menu_world: int = music.world
	check(menu_world > 0 and music.is_quiet(), "vorher: Menümusik (leise)")
	for case: Array in [["intro", 4, 30.0], ["finale", 4, 26.0], ["welt1", 3, 16.0], ["welt2", 2, 8.0], ["intro", 1, 0.0]]:
		var name: String = case[0]
		var n: int = case[1]
		var off: float = case[2]
		var h := host()
		var seq = SEQ.play_frame(h, name, n)
		await until(func() -> bool: return is_playing_state(), 8.0)
		await idle(0.3)
		var sp: AudioStreamPlayer = music.story_player()
		var pos := sp.get_playback_position()
		check(absf(seq.music_log.get("offset", -1.0) - off) < 0.001 and pos >= off - 0.01 and pos < off + 1.5,
			"%s Bild %d: Musik setzt bei %.0f s ein (Position %.2f s, Video %.3f s)" % [name, n, off, pos, seq.music_log.get("video_pos", -1.0)])
		check(not world_audible() and music.world == 0, "Menümusik ist aus")
		seq._skip.pressed.emit()
		await until(func() -> bool: return is_idle(), 3.0)
		await idle(0.4)
		check(music.world == menu_world and music.is_quiet() and world_audible(),
			"danach kommt die Menümusik zurück (leise)")
		h.queue_free()
		await idle(0.1)
	check(not gs.note_seen("seq:intro"), "ein einzelnes Bild zählt nicht als „Folge gesehen“")

# ---------------------------------------------------------------- Aufrufwege

func _aufrufwege() -> void:
	print("== Aufrufwege: Titel -> Intro (eigene Szene), Welt-Ende auf der Karte, Abspann ==")
	music.last_world = 0
	gs.set_map_pos(1, "w01_01")
	# Titel: Menümusik; das Intro ist eine eigene Szene, danach die Karte
	change_scene_to_file("res://scenes/ui/title_screen.tscn")
	await idle(0.8)
	# Lauf N6: Seit N1 spielt der Titel sein eigenes Stück (titel.ogg) auf dem Bildfolgen-Spieler; die
	# Menümusik ist dann aus (world == 0). Der alte Prüfpunkt erwartete noch die Menümusik.
	await until(func() -> bool: return is_playing_state(), 5.0)
	check(is_playing_state() and music.world == 0 and not world_audible()
		and music.story_player().stream.resource_path.ends_with("titel.ogg"), "Titel: eigenes Stück titel.ogg, Menümusik aus")
	var starts: int = music.starts
	var resumes: int = music.story_resumes
	SEQ.pending = "intro"
	SEQ.next_scene = "res://scenes/ui/world_map.tscn"
	change_scene_to_file("res://scenes/ui/story_sequence.tscn")
	await until(func() -> bool: return is_playing_state(), 10.0)
	var seq: Node = current_scene
	var seq_id := seq.get_instance_id()
	check(current_scene.get_script() == SEQ and music.story_player().stream.resource_path.ends_with("intro.ogg"), "Intro als eigene Szene mit seinem Stück")
	await idle(0.2)
	check(not world_audible(), "Menümusik aus")
	await until(func() -> bool: return seq.current_slot() != null and not seq._busy, 8.0)
	seq._skip.pressed.emit()
	await idle(0.5)   # Szene wechselt jetzt (nach der Blende), mitten in der Ausblendung
	await until(func() -> bool: return instance_from_id(seq_id) == null and current_scene != null, 5.0)
	await idle(0.2)
	var in_fade: bool = music.story_state() == 3
	check(in_fade, "Szenenwechsel zur Karte mitten in der Ausblendung: sie läuft weiter")
	await until(func() -> bool: return is_idle(), 3.0)
	await idle(0.5)
	check(world_audible() and music.world > 0 and music.starts == starts + 1 and music.story_resumes == resumes + 1,
		"danach die Musik der Karte, genau ein Start (Starts +%d)" % (music.starts - starts))

	# Ende einer Welt auf der Karte (Overlay), danach die Weltübersicht; Abspann bleibt leise
	var map := current_scene
	map._show_world(1)
	await idle(0.6)
	check(music.world == 1 and not music.is_quiet(), "Karte Welt 1: Musik voll")
	starts = music.starts
	var done: Dictionary = {"ok": false}
	map._show_world_done(1)
	await until(func() -> bool: return map.has_node("WorldDone") and is_playing_state(), 10.0)
	var wd: Node = map.get_node("WorldDone")
	await idle(0.2)
	check(music.story_player().stream.resource_path.ends_with("welt1.ogg") and not world_audible(),
		"Ende Welt 1: eigene Musik, Weltmusik aus")
	wd.finished.connect(func() -> void: done["ok"] = true)
	await until(func() -> bool: return wd.current_slot() != null and not wd._busy, 8.0)
	wd._skip.pressed.emit()
	await until(func() -> bool: return done["ok"], 4.0)
	# SkinReveal / Weltübersicht laufen; die Musik wartet auf das Ende der Ausblendung
	check(music.story_state() == 3 or is_idle(), "Weltübersicht kam mitten in der Ausblendung")
	await until(func() -> bool: return is_idle(), 3.0)
	await idle(0.6)
	check(world_audible() and music.is_quiet() and music.starts == starts + 1,
		"danach Menümusik der Weltübersicht (leise), genau ein Start (Starts +%d)" % (music.starts - starts))
	# Abspann hält leise
	map._show_credits()
	await idle(0.7)
	check(music.is_quiet(), "Abspann: leise")
	# Finale im Level: StorySequence über dem Bildschirm
	print("== Finale vor dem Abspann (über der Raumszene) ==")
	map.queue_free()
	await idle(0.3)
	music.play_world(5)
	await idle(0.5)
	var hud := host()
	var fin = SEQ.play(hud, "finale")
	fin.name = "Finale"
	await until(func() -> bool: return is_playing_state(), 10.0)
	await idle(0.2)
	check(music.story_player().stream.resource_path.ends_with("finale.ogg") and not world_audible(), "Finale: eigenes Stück, Welt 5 aus")
	var fin_done := [false]
	fin.finished.connect(func() -> void: fin_done[0] = true)
	await until(func() -> bool: return fin.current_slot() != null and not fin._busy, 8.0)
	fin._skip.pressed.emit()
	await until(func() -> bool: return fin_done[0], 4.0)
	# der Abspann der Raumszene (EndScroll) folgt sofort; die Musik wartet 1,5 s
	var back_early := world_audible()
	await until(func() -> bool: return is_idle(), 3.0)
	await idle(0.5)
	check(not back_early and music.world == 5 and world_audible(), "Welt 5 kommt erst nach der Ausblendung zurück")
	hud.queue_free()
	await idle(0.2)

# ---------------------------------------------------------------- Das echte Ende

var level_scene: Node
var solutions: Dictionary = {}

func open_level(level_id: String, room_index: int) -> void:
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	gs.settings["reduce_motion"] = false
	cls.theme_override_world = 0
	gs.clear_run(level_id)
	if room_index > 0:
		gs.save_run(level_id, room_index, true, false)
	cls.next_level_path = load("res://scripts/puzzle/level_catalog.gd").path_for(level_id)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	level_scene = current_scene

func settle_level(limit := 8.0) -> void:
	var t0 := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - t0) / 1000.0 < limit:
		await process_frame
		_watch_overlap()
		if level_scene == null or not is_instance_valid(level_scene):
			return
		if not level_scene._busy and not level_scene._transitioning:
			break
	await idle(0.15)

func play_action(a: Array) -> void:
	match str(a[0]):
		"m":
			level_scene.act_step(int(a[1]))
		"c":
			level_scene.act_walk([["c", int(a[1])]])
		"t":
			level_scene.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
		"s":
			level_scene.act_suck(Vector2i(int(a[1][0]), int(a[1][1])))

## Spielt die Lösung eines Raums (bis der Raum wechselt oder das Level fertig ist).
## `each`: wird nach jeder Aktion gerufen.
func play_room(room_id: String, each: Callable = Callable()) -> void:
	var idx := int(room_id.substr(7, 2)) - 1
	for a: Array in solutions[room_id]["actions"]:
		play_action(a)
		await settle_level(6.0)
		if each.is_valid():
			each.call()
		if level_scene.level_done or level_scene.room_index != idx:
			break

func active_target_db() -> float:
	var i := -1
	for k in music.players().size():
		if music.players()[k] == music.active_player():
			i = k
	return music.target_db(i) if i >= 0 else -999.0

func _echtes_ende() -> void:
	print("== Das echte Spielende: letzter Raum Welt 5, Folge finale, EndScroll, Karte ==")
	solutions = JSON.parse_string(FileAccess.get_file_as_string(SOLUTIONS))
	var SS: GDScript = load("res://scripts/puzzle/silent_scene.gd")
	SS.enabled = false
	gs.wipe()
	gs.notes = {}   # „Folge gesehen“ löschen, sonst überspringt _play_end die Folge
	gs.settings["music_volume"] = 0.6
	music.last_world = 0
	await open_level("w05_12", 4)
	await settle_level()
	await idle(0.6)
	check(music.world == 5 and music.is_silenced() and world_audible() == false,
		"Raum: Welt 5, letzter Raum, still (Stille gesetzt, nichts hörbar)")
	var first_stroke := [-1]
	var each := func() -> void:
		if first_stroke[0] < 0 and not music.is_silenced():
			first_stroke[0] = 1
	await play_room("w05_12_05", each)
	check(level_scene.level_done, "letzter Raum von Welt 5 ist geschafft")
	check(first_stroke[0] > 0, "die Stille endete mit dem ersten Strich, noch im Raum")
	var silenced_at_finale: bool = music.is_silenced()
	print("       (Stille beim Start der Folge: %s)" % str(silenced_at_finale))
	var w_starts: int = music.starts
	# Die Folge `finale` läuft über der Raumszene
	var fin: Node = null
	await until(func() -> bool:
		return is_instance_valid(level_scene) and level_scene.find_child("Finale", true, false) != null \
			and is_playing_state(), 15.0)
	fin = level_scene.find_child("Finale", true, false)
	await idle(0.3)
	if fin == null:
		print("       DEBUG: Szene %s, level_done %s, end_scroll %s, Zustand %d, seen %s, Kinder %s" % [level_scene, level_scene.level_done, level_scene.end_scroll, music.story_state(), gs.note_seen("seq:finale"), level_scene.get_children().map(func(c: Node) -> String: return c.name)])
	check(fin != null and music.story_player().stream.resource_path.ends_with("finale.ogg"),
		"Folge finale läuft mit ihrem Stück")
	check(not world_audible() and story_audible(), "in der Folge nur ihr Stück hörbar")
	# Zusätzlich: Stille ist gesetzt, während die Folge läuft (z. B. durch den Raum darunter)
	music.silence(true)
	await idle(0.7)
	check(story_audible() and music.story_player().volume_db > -0.5, "gesetzte Stille macht das Stück der Folge nicht stumm")
	music.silence(false)
	var fin_done := [false]
	fin.finished.connect(func() -> void: fin_done[0] = true)
	await until(func() -> bool: return fin.current_slot() != null and not fin._busy, 8.0)
	fin._skip.pressed.emit()
	await until(func() -> bool: return fin_done[0], 4.0)
	await idle(0.3)
	check(level_scene.end_scroll != null and music.story_state() == 3 and not world_audible(),
		"EndScroll beginnt, das Stück klingt noch aus, Weltmusik noch nicht da")
	await until(func() -> bool: return is_idle(), 3.0)
	await idle(0.8)
	check(music.world == 5 and world_audible() and music.starts == w_starts + 1,
		"danach Welt 5, genau ein Start (Starts +%d)" % (music.starts - w_starts))
	check(not music.is_silenced() and absf(active_target_db()) < 0.01 and not music.is_quiet(),
		"im EndScroll wie vorher: gleiche Lautstärke (Ziel %.1f dB), nicht stumm, nicht leiser" % active_target_db())
	var pl: AudioStreamPlayer = music.active_player()
	check(pl != null and pl.volume_db > -1.0 and pl.playing, "… und sie klingt wirklich (%.1f dB)" % pl.volume_db)
	var es = level_scene.end_scroll
	var es_done := [false]
	es.finished.connect(func() -> void: es_done[0] = true)
	es.speed = 6.0
	await until(func() -> bool: return es.total > 2.5, 5.0)
	for i in 3:
		es.advance()
		await idle(0.4)
	await until(func() -> bool: return es_done[0], 15.0)
	await until(func() -> bool: return current_scene != null and current_scene.has_method("_show_overview"), 8.0)
	await idle(1.2)
	check(world_audible() and music.world == 5 and music.is_quiet() and music.starts == w_starts + 1,
		"Karte: Menümusik (leise), die Musik läuft durch, kein neuer Start (Starts +%d)" % (music.starts - w_starts))
	load("res://scripts/ui/end_scroll.gd").speed = 1.0

	# Welt 2 und 3: Abschluss mit Folge, danach die Karte
	await _welt_abschluss("w02_12", 4, ["w02_12_05"], 2)
	await _welt_abschluss("w03_12", 3, ["w03_12_04", "w03_12_05"], 3)
	SS.enabled = true

func _welt_abschluss(level: String, start: int, rooms: Array, w: int) -> void:
	print("== Abschluss %s: Raum, Folge welt%d, Karte ==" % [level, w])
	music.last_world = 0
	gs.notes = {}
	await open_level(level, start)
	await settle_level()
	await idle(0.6)
	var silent_seen := [false]
	var each := func() -> void:
		silent_seen[0] = silent_seen[0] or music.is_silenced()
	for rid: String in rooms:
		await play_room(rid, each)
	check(level_scene.level_done, "%s geschafft" % level)
	print("       (Stille im Raum gesehen: %s, jetzt gesetzt: %s)" % [str(silent_seen[0]), str(music.is_silenced())])
	var starts: int = music.starts
	level_scene._continue_to_map()
	var map: Node = null
	await until(func() -> bool:
		return current_scene != null and current_scene.has_node("WorldDone") and is_playing_state(), 15.0)
	map = current_scene
	await idle(0.3)
	check(map != null and map.has_node("WorldDone") and music.story_player().stream.resource_path.ends_with("welt%d.ogg" % w),
		"Folge welt%d läuft mit ihrem Stück" % w)
	check(not music.is_silenced(), "Stille ist auf der Karte weg")
	check(not world_audible() and story_audible(), "in der Folge nur ihr Stück hörbar")
	var wd: Node = map.get_node("WorldDone")
	var done := [false]
	wd.finished.connect(func() -> void: done[0] = true)
	await until(func() -> bool: return wd.current_slot() != null and not wd._busy, 8.0)
	wd._skip.pressed.emit()
	await idle(0.5)
	check(music.story_state() == 3 and not world_audible(), "Ausblendung läuft, Weltmusik noch nicht da")
	await until(func() -> bool: return done[0], 4.0)
	# Frosch-Karte (Welt 3): wartet auf „Weiter“
	await idle(0.3)
	var reveal: Node = map.find_child("SkinReveal", true, false)
	if reveal != null:
		print("       (Skin-Karte steht, Musik: Zustand %d)" % music.story_state())
	await until(func() -> bool: return is_idle(), 3.0)
	await idle(0.6)
	check(music.world == w and world_audible() and music.starts == starts + 1,
		"nach der Ausblendung Welt %d, genau ein Start (Starts +%d)" % [w, music.starts - starts])
	if reveal != null and is_instance_valid(reveal):
		check(not music.is_quiet(), "unter der Skin-Karte: Karte der Welt, volle Lautstärke")
		var cont: Button = reveal.find_child("Continue", true, false)
		if cont != null:
			cont.pressed.emit()
		await idle(1.0)
	await until(func() -> bool: return map.overview if is_instance_valid(map) else false, 5.0)
	await idle(0.6)
	check(world_audible() and music.is_quiet() and music.starts == starts + 1,
		"Weltkarte danach: Menümusik (leise), nichts doppelt gestartet (Starts +%d)" % (music.starts - starts))
