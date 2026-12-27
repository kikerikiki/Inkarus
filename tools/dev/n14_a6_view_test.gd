extends SceneTree

## Lauf N14, Strang a6: Abspann nie überspringbar, Zurück-Taste nur beim Wiederansehen, Ausblenden nach Schwarz
## (1,2 s) und Aufblenden der Karte (0,8 s), Titelblock in der Mitte, Lizenzblatt, Projekt-Icon.
## Echtzeit, auf dem Export-Paket oder im Editor:
##   export APPDATA="C:\dev\Inkarus\build\n14\a6\appdata" INKARUS_LANG=de
##   godot --resolution 1080x1920 --main-pack <pck> --script <ABS>/n14_a6_view_test.gd
const SAVE := "user://n14-a6-test.save"
const TEXTS := "res://data/abspann_texte.json"

var gs: Node
var AF: GDScript
var LANG: GDScript
var music: Node
var failures := 0
var checks := 0

func _init() -> void:
	_run()

func check(ok: bool, what: String) -> void:
	checks += 1
	if ok:
		print("OK   ", what)
	else:
		failures += 1
		print("FAIL ", what)

func wait(t: float) -> void:
	await create_timer(t).timeout

func until(cond: Callable, limit: float) -> bool:
	var t := 0.0
	while t < limit:
		if cond.call():
			return true
		await process_frame
		t += 1.0 / 60.0
	return cond.call()

func _fresh() -> void:
	gs = root.get_node("GameState")
	music = root.get_node("Music")
	gs.save_path = SAVE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	gs._load(false)
	gs.wipe()
	gs.notes = {}
	gs.settings["reduce_motion"] = false

func _new_film(back := false) -> Node:
	var holder := Node.new()
	holder.name = "Halter"
	root.add_child(holder)
	return AF.play(holder, root.get_visible_rect().size, back)

func _drop(film: Node) -> void:
	var holder := film.get_parent()
	if is_instance_valid(film) and not film.done:
		film._close(false)
	holder.queue_free()

func _key_cancel() -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.physical_keycode = KEY_ESCAPE
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	var up := InputEventKey.new()
	up.keycode = KEY_ESCAPE
	up.physical_keycode = KEY_ESCAPE
	up.pressed = false
	Input.parse_input_event(up)

func _run() -> void:
	await process_frame
	AF = load("res://scripts/ui/abspann_film.gd")
	LANG = load("res://scripts/universally/lang.gd")
	_fresh()
	print("== N14 a6: Abspann, Sprache %s ==" % str(LANG.call("current")))
	await _no_skip()
	await _title_block()
	await _back_key()
	await _ending()
	await _map_reveal()
	await _settings_return()
	await _licenses()
	_icon()
	gs.wipe()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("== %d Prüfungen, %d Fehler ==" % [checks, failures])
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- nie überspringbar

func _no_skip() -> void:
	print("-- nie überspringbar, auch beim Wiederansehen --")
	gs.mark_note(AF.SEEN_NOTE)   # schon ganz gesehen
	var film = _new_film(true)
	await until(func() -> bool: return film.music_started, 8.0)
	check(not film.has_method("skip") and not "skippable" in film, "Code: keine skip()-Funktion, kein `skippable`")
	await wait(3.8)
	check(film.find_child("Skip", true, false) == null, "gesehen + Wiederansehen: nach 3 s kein Knopf")
	var n_buttons := 0
	var stack: Array = [film]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		if nd is BaseButton:
			n_buttons += 1
		stack.append_array(nd.get_children())
	check(n_buttons == 0, "im ganzen Film kein einziger Knopf (%d)" % n_buttons)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = film.view * 0.5
	Input.parse_input_event(ev)
	await wait(0.4)
	check(not film.done, "Tippen tut nichts")
	_drop(film)
	await wait(0.4)

# ---------------------------------------------------------------- Titelblock

func _title_block() -> void:
	print("-- Titelblock in der Mitte --")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TEXTS))
	var last: Dictionary = (data["texte"] as Array).back()
	check(int(last["groesse"]) == 0 and is_equal_approx(float(last["mitte_y"]), 0.5), "texte.json: Titelblock mitte_y = %.2f" % float(last["mitte_y"]))
	var film = _new_film()
	await until(func() -> bool: return film.music_started, 8.0)
	var i: int = film.blocks.size() - 1
	check(is_equal_approx(float(film.blocks[i]["mid"]), 0.5), "Code liest den Wert aus der Datei (mid %.2f)" % float(film.blocks[i]["mid"]))
	film.jump_to((float(last["von"]) + float(last["bis"])) * 0.5)
	await wait(0.6)
	var box: VBoxContainer = film.blocks[i]["text_box"]
	var rect: Rect2 = film.film_rect()
	var cy := (box.position.y + box.size.y * 0.5) / rect.size.y
	check(absf(cy - 0.5) < 0.006, "Titelblock sitzt bei %.3f der Filmhöhe (Mitte)" % cy)
	_drop(film)
	await wait(0.4)

# ---------------------------------------------------------------- Zurück-Taste

func _back_key() -> void:
	print("-- Zurück-Taste --")
	var quit_before: bool = root.get_tree().quit_on_go_back
	# nach dem letzten Raum (nicht erlaubt)
	var film = _new_film(false)
	var res := {"done": false}
	film.finished.connect(func(ok: bool) -> void: res["done"] = true)
	await until(func() -> bool: return film.music_started, 8.0)
	check(root.get_tree().quit_on_go_back == false, "Film läuft: Zurück beendet die App nicht")
	film._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _key_cancel()
	await wait(0.5)
	check(not film.done and not res["done"], "nach dem letzten Raum: Zurück tut nichts")
	_drop(film)
	await wait(0.4)
	check(root.get_tree().quit_on_go_back == quit_before, "danach ist die Einstellung wie vorher (%s)" % str(quit_before))
	# Wiederansehen (erlaubt): Handy-Zurück
	var f2 = _new_film(true)
	var r2 := {"done": false, "ok": true}
	f2.finished.connect(func(ok: bool) -> void: r2["done"] = true; r2["ok"] = ok)
	await until(func() -> bool: return f2.music_started, 8.0)
	f2._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait(0.2)
	check(r2["done"] and r2["ok"] == false and f2.done, "Wiederansehen: Zurück-Anforderung verlässt den Abspann")
	check(root.get_tree().quit_on_go_back == quit_before, "… und stellt die Einstellung zurück")
	_drop(f2)
	await until(func() -> bool: return music.story_state() == 0, 4.0)
	# Wiederansehen: Escape / ui_cancel
	var f3 = _new_film(true)
	var r3 := {"done": false}
	f3.finished.connect(func(_ok: bool) -> void: r3["done"] = true)
	await until(func() -> bool: return f3.music_started, 8.0)
	await _key_cancel()
	await wait(0.3)
	check(r3["done"], "Wiederansehen: ui_cancel verlässt den Abspann")
	_drop(f3)
	await until(func() -> bool: return music.story_state() == 0, 4.0)

# ---------------------------------------------------------------- Ende: Ausblenden

func _ending() -> void:
	print("-- Ende: Ausblenden nach Schwarz in 1,2 s --")
	check(is_equal_approx(AF.FADE_OUT, 1.2), "FADE_OUT = 1,2 s")
	var film = _new_film(false)
	var r := {"done": false, "t_done": 0.0}
	film.finished.connect(func(ok: bool) -> void: r["done"] = ok; r["t_done"] = Time.get_ticks_msec() / 1000.0)
	await until(func() -> bool: return film.music_started, 8.0)
	check(film.black != null and film.black.get_index() == film.root_ctl.get_child_count() - 1, "Schwarz liegt über Film und Text")
	film.jump_to(84.0)
	var samples := []
	var t_start := -1.0
	var text_seen := 0
	while not r["done"]:
		await process_frame
		if film._end_at >= 0.0:
			for b: Dictionary in film.blocks:
				if (b["node"] as Control).visible:
					text_seen += 1
		if film._end_at >= 0.0 and t_start < 0.0:
			t_start = Time.get_ticks_msec() / 1000.0
		if t_start >= 0.0:
			samples.append([Time.get_ticks_msec() / 1000.0 - t_start, film.black.modulate.a])
		if Time.get_ticks_msec() / 1000.0 - t_start > 4.0 and t_start > 0.0:
			break
	check(r["done"] == true, "Film zu Ende: finished(true)")
	check(text_seen == 0, "während des Ausblendens steht kein Text (Musik ist schon aus): %d Bilder mit Text" % text_seen)
	var dur: float = r["t_done"] - t_start
	check(absf(dur - 1.2) < 0.12, "Ausblenden dauert %.2f s (1,2 s)" % dur)
	var mono := true
	for k in range(1, samples.size()):
		if samples[k][1] < samples[k - 1][1] - 0.001:
			mono = false
	var half := 0.0
	for sm: Array in samples:
		if sm[0] >= 0.6:
			half = sm[1]
			break
	check(mono and absf(half - 0.5) < 0.1, "Deckkraft steigt gleichmäßig, bei 0,6 s %.2f (halb schwarz)" % half)
	check(film.black.modulate.a > 0.97, "am Ende ganz schwarz (%.2f)" % film.black.modulate.a)
	check(gs.note_seen(AF.SEEN_NOTE), "ganz gesehen: gemerkt")
	_drop(film)
	await wait(0.4)

# ---------------------------------------------------------------- Karte blendet auf

func _map_reveal() -> void:
	print("-- Weltkarte blendet in 0,8 s aus Schwarz auf --")
	var sf: Node = root.get_node("SceneFade")
	var loadings_before: int = sf.loadings
	var MapCls: GDScript = load("res://scripts/ui/world_map.gd")
	sf.change_scene_from_black(MapCls.SCENE, 0.8)
	var rect: ColorRect = sf._rect
	check(rect.visible and rect.modulate.a > 0.99 and rect.color == Color.BLACK and rect.material == null, "sofort schwarz, kein Tintenfleck")
	var t_first := -1.0
	var t_clear := -1.0
	var t0 := Time.get_ticks_msec() / 1000.0
	var guard := 0
	while guard < 900 and (t_clear < 0.0):
		await process_frame
		guard += 1
		var now := Time.get_ticks_msec() / 1000.0
		if rect.visible and rect.modulate.a < 0.99 and t_first < 0.0 and sf.is_busy():
			t_first = now
		if t_first > 0.0 and (rect.modulate.a < 0.02 or not rect.visible):
			t_clear = now
	check(t_first > 0.0 and t_clear > 0.0, "Aufblenden beobachtet")
	var dur := t_clear - t_first
	check(absf(dur - 0.8) < 0.15, "Aufblenden dauert %.2f s (0,8 s)" % dur)
	check(sf.loadings == loadings_before, "kein Ladebild zwischen Schwarz und Karte")
	await until(func() -> bool: return not sf.is_busy(), 3.0)
	check(not sf.is_busy() and current_scene != null, "Karte steht, Wechsel fertig")
	if current_scene != null:
		current_scene.queue_free()
	await wait(0.5)

# ---------------------------------------------------------------- Einstellungen: zurück aus dem Wiederansehen

func _settings_return() -> void:
	print("-- Einstellungen: Wiederansehen, Rückkehr --")
	gs.mark_note(AF.SEEN_NOTE)
	var m := (load("res://scenes/ui/settings_menu.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await wait(0.5)
	var b: Button = m.get("credits_btn")
	check(b != null, "Zeile „Abspann ansehen“ da")
	b.pressed.emit()
	await wait(1.2)
	var film = m.get("credits_film")
	check(film != null and film.back_allowed, "Wiederansehen: Zurück-Taste erlaubt")
	film._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait(0.4)
	check(m.get("credits_film") == null and m.is_inside_tree(), "Zurück: wieder in den Einstellungen")
	check(m.get_node_or_null("AufblendenSchwarz") == null, "Zurück-Ausstieg: kein Aufblenden aus Schwarz (Film war ja zu sehen)")
	await until(func() -> bool: return music.story_state() == 0, 4.0)
	b.pressed.emit()
	await wait(1.2)
	film = m.get("credits_film")
	film.jump_to(84.0)
	var seen := {"layer": false, "alpha_max": 0.0}
	var guard := 0
	while m.get("credits_film") != null and guard < 900:
		await process_frame
		guard += 1
	var lay := m.get_node_or_null("AufblendenSchwarz") as CanvasLayer
	check(lay != null, "Ende: Aufblenden aus Schwarz in den Einstellungen")
	if lay != null:
		var rc := lay.get_child(0) as ColorRect
		check(rc.modulate.a > 0.7, "beginnt schwarz (%.2f)" % rc.modulate.a)
		await wait(1.0)
		check(not is_instance_valid(lay), "nach 0,8 s weg")
	m.queue_free()
	await wait(0.4)

# ---------------------------------------------------------------- Lizenzen

func _licenses() -> void:
	print("-- Lizenzen --")
	var want := FileAccess.get_file_as_string("res://fonts/OFL_Caveat_Brush.txt")
	check(want.length() > 3000 and "SIL OPEN FONT LICENSE" in want, "Lizenztext liegt in der App (%d Zeichen)" % want.length())
	var m := (load("res://scenes/ui/settings_menu.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await wait(0.5)
	var lb: Button = m.get("licenses_btn")
	check(lb != null and lb.text == str(LANG.call("t", "SET_LICENSES")), "Zeile „%s“ in den Einstellungen" % (lb.text if lb != null else "-"))
	var view := root.get_visible_rect().size
	check(lb != null and lb.get_global_rect().end.y < view.y and lb.get_global_rect().position.y > 0.0, "Zeile steht auf dem Schirm")
	var back: Button = m.get("back_btn")
	check(back.get_global_rect().end.y <= view.y, "Zurück-Knopf noch auf dem Schirm (%.0f von %.0f)" % [back.get_global_rect().end.y, view.y])
	check(lb.get_global_rect().end.y <= back.get_global_rect().position.y, "Lizenzen-Zeile liegt über Zurück")
	lb.pressed.emit()
	await wait(0.5)
	var sheet = m.get("license_sheet")
	check(sheet != null and sheet is Control, "Textblatt geöffnet")
	var body: Control = sheet.body
	check(sheet.get_global_rect().size.is_equal_approx(view), "Blatt füllt den Schirm (%s von %s)" % [str(sheet.get_global_rect().size), str(view)])
	check(body.size.x > view.x * 0.75 and absf(sheet.title_label.get_global_rect().get_center().x - view.x * 0.5) < 2.0, "Text so breit wie der Schirm (%.0f), Titel mittig" % body.size.x)
	# Lauf N15, A10: mehrere Texte in Stücken; die Datei steht wörtlich darin
	check(want.replace("\r\n", "\n").strip_edges() in str(sheet.call("read_text")), "die Datei steht wörtlich im Text")
	check(sheet.scroll is ScrollContainer and sheet.scroll.get_v_scroll_bar().max_value > sheet.scroll.size.y, "Blatt ist länger als der Schirm: scrollt")
	check(sheet.title_label.text == str(LANG.call("t", "SET_LICENSES")), "Titel „%s“" % sheet.title_label.text)
	check(sheet.back_btn.get_global_rect().end.y <= view.y, "Zurück-Knopf auf dem Blatt auf dem Schirm")
	sheet.scroll.scroll_vertical = 100000
	await wait(0.3)
	check(sheet.scroll.scroll_vertical > 0, "nach unten gescrollt (%d)" % sheet.scroll.scroll_vertical)
	await _key_cancel()
	await wait(0.4)
	check(m.get("license_sheet") == null, "ui_cancel schließt das Blatt")
	lb.pressed.emit()
	await wait(0.4)
	sheet = m.get("license_sheet")
	sheet.back_btn.pressed.emit()
	await wait(0.3)
	check(m.get("license_sheet") == null and m.is_inside_tree(), "Zurück-Knopf schließt das Blatt, Einstellungen bleiben")
	m.queue_free()
	await wait(0.3)

# ---------------------------------------------------------------- Icon

func _icon() -> void:
	print("-- Icon --")
	var want := {"icon_1024": 1024, "icon_512": 512, "icon_192": 192, "adaptiv_vordergrund_432": 432, "adaptiv_hintergrund_432": 432, "adaptiv_einfarbig_432": 432}
	for n: String in want:
		var p := "res://textures/icon/%s.png" % n
		if FileAccess.file_exists("res://export_presets.example.cfg"):   # nur im Projekt; im Paket sind die Icons ausgenommen
			check(FileAccess.file_exists(p), "%s vorhanden" % p)
	check(str(ProjectSettings.get_setting("application/config/icon")) == "res://textures/icon/icon_192.png", "Projekt-Icon: icon_192.png (Lauf N17: roh im Paket, das Symbol der App kommt aus dem Preset)")
	check(not FileAccess.file_exists("res://icon.svg") and not FileAccess.file_exists("res://icon.svg.import"), "altes icon.svg ist weg")
	for old in ["android_main_192", "android_adaptive_fg_432", "android_adaptive_bg_432", "android_adaptive_mono_432", "inkarus_icon_1024"]:
		check(not FileAccess.file_exists("res://textures/icon/%s.png" % old), "alt: %s.png ist weg" % old)
	for cfg in ["res://export_presets.example.cfg", "res://export_presets.ci.cfg"]:
		if not FileAccess.file_exists(cfg):
			print("     (%s nicht im Paket: Preset-Pfade siehe Bericht)" % cfg)
			continue
		var txt := FileAccess.get_file_as_string(cfg)
		var rx := RegEx.new()
		rx.compile('"(res://textures/icon/[^"]+)"')
		var all_ok := true
		var count := 0
		for m in rx.search_all(txt):
			count += 1
			if not FileAccess.file_exists(m.get_string(1)):
				all_ok = false
		check(count > 0 and all_ok, "%s: %d Icon-Pfade, alle vorhanden" % [cfg, count])
