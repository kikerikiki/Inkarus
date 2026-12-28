extends SceneTree

## Lauf N13, Strang A: neues letztes Bild (Bild 20) der Schluss-Bildfolge `finale`. Läuft im Editor und auf der
## Export-Paketdatei (nur `res://`; das Git-Stück nur im Editor):
##   export APPDATA="C:\dev\Inkarus\build\n13\a\appdata" INKARUS_LANG=de
##   godot --path game --script res://../tools/dev/n13_a_view_test.gd
##   godot --resolution 1080x1920 --main-pack <pck> --script <ABS>/tools/dev/n13_a_view_test.gd
## Ohne Fenster (headless) gibt es kein Videobild: dann werden nur Dateien und Zahlen geprüft.
const D := "res://textures/geschichte/finale/"
const BASIS := "b399cf90"
var failures := 0
var headless := false

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func _run() -> void:
	await process_frame
	create_timer(120).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	headless = DisplayServer.get_name() == "headless"
	var gs := root.get_node("GameState")
	gs.save_path = "user://n13-a-test.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(540, 960)
	print("(Fenster: %s, res:// = %s)" % [DisplayServer.get_name(), ProjectSettings.globalize_path("res://")])
	_dateien()
	_git()
	await _lauf()
	gs.wipe()
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

func _dateien() -> void:
	print("== Dateien ==")
	var tex: Texture2D = load(D + "04.png")
	check(tex != null and tex.get_size() == Vector2(900, 1560), "04.png (Standbild) ist 900×1560")
	var ende: Texture2D = load(D + ("04_ende.png" if ResourceLoader.exists(D + "04_ende.png") else "04.png"))
	check(ende != null and ende.get_size() == Vector2(900, 1560), "Endbild (seit N17 das gleiche 04.png) ist 900×1560")
	var klein: Texture2D = load(D + "04_klein.png")
	check(klein != null and klein.get_size() == Vector2(180, 312), "04_klein.png ist 180×312")
	var rand: Texture2D = load(D + "04_rand.png")
	check(rand != null and rand.get_size() == Vector2(54, 94), "04_rand.png ist 54×94")
	check(ResourceLoader.exists(D + "04.ogv"), "04.ogv liegt im Spiel")
	var fa := FileAccess.open(D + "04.ogv", FileAccess.READ)
	check(fa != null and fa.get_length() > 1_200_000 and fa.get_length() < 5_000_000, "04.ogv hat die Größe des neuen Films (seit N17 kleiner kodiert) (%d Bytes)" % (fa.get_length() if fa else 0))
	check(not FileAccess.file_exists(D + "04_alt.ogv"), "keine alte Fassung daneben")
	var story: GDScript = load("res://scripts/universally/story.gd")
	var fr: Array = story.frames("finale")
	check(fr.size() == 4, "Folge finale hat 4 Bilder")
	if fr.size() == 4:
		check(str(fr[3].get("video", "")).ends_with("finale/04.ogv") and str(fr[3].get("art", "")) == "einmal", "Bild 4 der Folge: Film 04.ogv, art einmal")
		check(str(fr[3].get("end", "")).ends_with("finale/04_ende.png"), "Endbild ist 04_ende.png")

func _git() -> void:
	print("== die anderen 19 Bilder unverändert (nur Editor) ==")
	var root_dir := ProjectSettings.globalize_path("res://").path_join("..")
	if not OS.has_feature("editor") or not FileAccess.file_exists(root_dir.path_join(".git")) and not DirAccess.dir_exists_absolute(root_dir.path_join(".git")):
		print("       (Paketdatei, kein Git-Ordner neben res://: übersprungen)")
		return
	var out: Array = []
	OS.execute("git", ["-C", root_dir, "diff", "--name-only", BASIS, "b43f1b7d", "--", "game/textures/geschichte", "game/data/story.json", "game/textures/story"], out)
	var changed := str(out[0]).strip_edges().split("\n", false) if out.size() > 0 else PackedStringArray()
	var ok := true
	for f in changed:
		if not str(f).begins_with("game/textures/geschichte/finale/04"):
			ok = false
			print("       geändert: ", f)
	check(ok and changed.size() > 0, "gegenüber %s ändern sich nur Dateien von finale/04* (%d Dateien)" % [BASIS, changed.size()])
	check("game/data/story.json" not in changed, "story.json ist unverändert")

func _lauf() -> void:
	print("== Wiedergabe von Bild 20 ==")
	if headless:
		print("       (headless: ohne Video)")
		return
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var seq = (load("res://scripts/ui/story_sequence.gd") as GDScript).play_frame(host, "finale", 4)
	var ok := await _until(func() -> bool: return seq.current_slot() != null and seq.current_slot().picture_ready, 10.0)
	var s = seq.current_slot()
	check(ok and s != null and not seq.is_placeholder(), "Bild 20 steht, kein leeres Blatt")
	check(s != null and s.video_ok and s.has_video(), "es läuft als Video")
	if s == null or not s.has_video():
		return
	var vt: Texture2D = s._player.get_video_texture()
	await process_frame
	vt = s._player.get_video_texture()
	check(vt != null and vt.get_size() == Vector2(900, 1560), "Videobild ist 900×1560 (%s)" % [vt.get_size() if vt else "-"])
	check(not s._player.loop, "Der Film läuft einmal (keine Schleife)")
	var t0 := Time.get_ticks_msec()
	var last := 0.0
	var restarted := false
	var maxpos := 0.0
	while not s.held and (Time.get_ticks_msec() - t0) / 1000.0 < 20.0:
		await process_frame
		if s.has_video():
			var p: float = s._player.stream_position
			if p + 0.5 < last:
				restarted = true
			last = p
			maxpos = maxf(maxpos, p)
	var dauer := (Time.get_ticks_msec() - t0) / 1000.0
	check(s.held and s.has_video(), "Am Ende ist der Film festgehalten (nach %.1f s Wanduhr, letzte Position %.2f s)" % [dauer, maxpos])
	check(dauer > 10.0 and dauer < 14.5, "Länge etwa 12 s (gemessen %.1f s)" % dauer)
	check(maxpos > 11.0 and maxpos < 12.3, "Position erreicht das Ende des Films (%.2f s)" % maxpos)
	check(not restarted, "kein Neustart auf dem Weg")
	await create_timer(2.0).timeout
	# Lauf N19: Der Film hält auf seinem eigenen letzten Bild an, es wird nichts mehr von der Grafikkarte zurückgelesen.
	check(s.held and s._player.paused and s._player.stream_position > 11.9, "Zwei Sekunden später steht er immer noch auf seinem letzten Bild (kein Neustart)")
	host.queue_free()
	await process_frame

func _until(cond: Callable, limit: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - t0) / 1000.0 < limit:
		if cond.call():
			return true
		await process_frame
	return cond.call()
