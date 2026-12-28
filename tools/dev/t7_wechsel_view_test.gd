extends SceneTree

## Lauf T7, B5: Wechsel ohne schwarzen Bildschirm (soweit headless möglich;
## die Messung im Fenster ist tools/dev/wechsel_mess.gd).
##   godot --headless --path game --script res://../tools/dev/t7_wechsel_view_test.gd
## Geprüft: Farben (nie schwarz, kein Rot, kein Gelb als Tinte), Blende in
## 0,4 bis 0,6 s, Ladebildschirm bei langem Laden (Inky läuft, mindestens 0,4 s),
## kein Stapeln bei Doppel-Tipp, Laden schlägt fehl ohne Hänger, „Bewegung
## reduzieren“, Raum-Wischer ohne Schwarz, Startbild und Löschfarbe in Papierfarbe.

var failures := 0
var gs: Node
var fade: Node
var world_ink: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

static func lum(c: Color) -> float:
	return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b

func settle() -> void:
	for i in 600:
		await process_frame
		if not fade.is_busy():
			break
	for i in 4:
		await process_frame

## Wechselt und gibt zurück, wie lange es dauerte (Sekunden).
func timed_change(path: String) -> float:
	var t0 := Time.get_ticks_msec()
	fade.change_scene(path)
	await settle()
	return float(Time.get_ticks_msec() - t0) / 1000.0

func _run() -> void:
	await process_frame
	create_timer(120).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	gs = root.get_node("GameState")
	fade = root.get_node("SceneFade")
	gs.save_path = "res://../build/t7-wechsel-view.save"
	gs.progress = {}
	gs.notes = {}
	gs.map_pos = {}
	world_ink = load("res://scripts/universally/world_ink.gd")
	var map_path := "res://scenes/ui/world_map.tscn"
	var title_path := "res://scenes/ui/title_screen.tscn"

	# ------------------------------------------------------------ Farben
	for w in range(0, 6):
		var ink: Color = world_ink.ink(w)
		var rim: Color = world_ink.rim(w)
		var paper: Color = world_ink.paper(w)
		check(lum(ink) > 0.17, "Welt %d: Tinte ist nicht schwarz (Helligkeit %.2f)" % [w, lum(ink)])
		check(lum(rim) > 0.10, "Welt %d: Tintenrand ist nicht schwarz (%.2f)" % [w, lum(rim)])
		check(lum(paper) > 0.45, "Welt %d: Papier des Ladebildschirms ist hell (%.2f)" % [w, lum(paper)])
		# Rot heißt nur tödlich, Gelb gibt es nicht: weder Rot- noch Gelbstich als Tinte.
		check(not (ink.r > ink.g * 1.9 and ink.r > ink.b * 1.9), "Welt %d: Tinte ist nicht rot" % w)
		check(not (ink.r > 0.8 and ink.g > 0.7 and ink.b < 0.4), "Welt %d: Tinte ist nicht gelb" % w)
	var ink_script := load("res://scripts/puzzle/ink_wipe.gd")
	check(lum(ink_script.INK) > 0.17, "InkWipe.INK ist nicht schwarz")
	var scroll_script := load("res://scripts/puzzle/scroll_wipe.gd")
	check(lum(scroll_script.GROUND) > 0.17, "ScrollWipe.GROUND (Holz hinter der Rolle) ist nicht schwarz")
	var rain_script := load("res://scripts/puzzle/rain_wipe.gd")
	for tone: Color in rain_script.TONES:
		check(lum(tone) > 0.17, "RainWipe-Ton ist nicht schwarz")
	check(world_ink.from_level_path("res://levels/w03_05.level") == 3, "Welt aus dem Levelpfad (3)")
	check(world_ink.from_level_path("res://levels/test_rooms.level") == 1, "Testlevel fällt auf Welt 1")
	var level_cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	level_cls.next_level_path = "res://levels/w04_02.level"
	check(world_ink.target_world("res://scenes/puzzle/puzzle_level.tscn") == 4, "Ziel Level in Welt 4: Farbe von Welt 4")
	check(world_ink.target_world(title_path) == 0, "Ziel Titel: Menüfarbe")

	# ------------------------------------------------------------ Start
	check(ProjectSettings.get_setting("application/boot_splash/bg_color") == Color.BLACK,
		"Startbild (boot_splash) ist schwarz wie der Anfang des Vorspanns (Lauf N18)")
	check(not bool(ProjectSettings.get_setting("application/boot_splash/show_image", true)),
		"Startbild zeigt kein Godot-Logo")
	var clear: Color = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")
	check(lum(clear) > 0.8, "Löschfarbe ist Papier, nicht grau oder schwarz (%.2f)" % lum(clear))

	# ------------------------------------------------------------ Blende
	var title: GDScript = load("res://scripts/ui/title_screen.gd")
	title.set("intro_played", true)
	change_scene_to_file(title_path)
	for i in 30:
		await process_frame
	gs.mark_note("seq:intro")
	gs.set_setting("reduce_motion", false)
	var changes0: int = fade.changes
	var took: float = await timed_change(map_path)
	check(current_scene.scene_file_path == map_path, "Wechsel Titel zur Karte kommt an")
	check(took >= 0.40 and took <= 0.80, "Blende dauert 0,4 bis 0,6 s ohne Ladezeit (gemessen %.2f s, mit 4 Bildern Ruhe)" % took)
	check(fade.changes == changes0 + 1, "ein Wechsel gezählt")
	check(fade.loadings == 0, "kein Ladebildschirm bei schnellem Laden")
	check(not fade.is_busy(), "danach nicht mehr beschäftigt")

	# Doppel-Tipp stapelt nicht.
	var before: int = fade.changes
	fade.change_scene(title_path)
	fade.change_scene(title_path)
	fade.change_scene("res://scenes/ui/settings_menu.tscn")
	await settle()
	check(fade.changes == before + 1, "Doppel-Tipp: nur ein Wechsel (%d)" % (fade.changes - before))
	check(current_scene.scene_file_path == title_path, "Doppel-Tipp: der erste Wechsel gilt")

	# ------------------------------------------------------------ Ladebildschirm
	fade.test_delay = 0.9
	var l0: int = fade.loadings
	fade.change_scene(map_path)
	var seen_run := false
	var seen_paper := false
	var t0 := Time.get_ticks_msec()
	var saw_loading_at := -1.0
	for i in 900:
		await process_frame
		var ld: Node = fade.get_node_or_null("Block/Loading")
		if ld != null and saw_loading_at < 0.0:
			saw_loading_at = float(Time.get_ticks_msec() - t0) / 1000.0
		if ld != null and ld.modulate.a > 0.9:
			seen_run = seen_run or ld.is_running_animation()
			seen_paper = true
		if not fade.is_busy():
			break
	check(fade.loadings == l0 + 1, "langes Laden zeigt den Ladebildschirm")
	check(saw_loading_at >= 0.24 and saw_loading_at <= 0.6, "Ladebildschirm kommt nach etwa 0,25 s (%.2f s)" % saw_loading_at)
	check(seen_paper, "Ladebildschirm war voll sichtbar")
	check(seen_run, "Inky läuft im Ladebildschirm (Laufanimation)")
	check(fade.get_node_or_null("Block/Loading") == null, "Ladebildschirm danach weg")
	check(current_scene.scene_file_path == map_path, "nach dem Laden steht die Karte")
	fade.test_delay = 0.0

	# Einmal gezeigt, mindestens 0,4 s: Laden endet kurz nach der Anzeige.
	fade.test_delay = 0.30
	var tl := Time.get_ticks_msec()
	fade.change_scene(title_path)
	await settle()
	var shown_total := float(Time.get_ticks_msec() - tl) / 1000.0
	check(fade.loadings >= 1 and shown_total >= 0.25 + 0.4 - 0.05,
		"Ladebildschirm blitzt nicht: mindestens 0,4 s (Wechsel gesamt %.2f s)" % shown_total)
	fade.test_delay = 0.0

	# ------------------------------------------------------------ Laden schlägt fehl
	var f0: float = Time.get_ticks_msec()
	fade.change_scene("res://scenes/gibt_es_nicht.tscn")
	await settle()
	check(not fade.is_busy(), "Laden schlägt fehl: kein Hänger")
	check(float(Time.get_ticks_msec() - f0) < 4000.0, "Laden schlägt fehl: kommt zurück")
	check(current_scene != null, "Laden schlägt fehl: die alte Szene bleibt")

	# ------------------------------------------------------------ Bewegung reduzieren
	gs.set_setting("reduce_motion", true)
	var rt: float = await timed_change(map_path)
	check(current_scene.scene_file_path == map_path, "reduziert: Wechsel kommt an")
	check(rt < took, "reduziert: kürzer als die Tinten-Blende (%.2f s)" % rt)
	check((fade.get_node("Block/Ink") as ColorRect).material == null, "reduziert: keine Form, nur Überblendung")
	check(fade.get_node("Block/Ink").color == world_ink.ink(world_ink.target_world(map_path)), "reduziert: Farbe der Welt")
	gs.set_setting("reduce_motion", false)

	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
