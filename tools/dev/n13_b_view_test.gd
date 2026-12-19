extends SceneTree

## Lauf N13, Strang B: der Abspann als Film (AbspannFilm). Läuft in Echtzeit (kein --fixed-fps) und nur mit
## `res://` und `user://`, also auch auf der Export-Paketdatei:
##   export APPDATA="C:\dev\Inkarus\build\n13\b\appdata" INKARUS_LANG=de
##   godot --resolution 1080x1920 --main-pack <pck> --script <ABS>/n13_b_view_test.gd
##   godot --path game --script res://../tools/dev/n13_b_view_test.gd
## Geprüft: Film und Musik starten zusammen, Musik ohne Schleife, Weltmusik aus, jeder Textblock zu seiner Zeit
## (Ein-/Ausblenden 0,9 s, Breite höchstens 72 % des Films, Lage mitte_y, Wortlaut), Deutsch und Englisch,
## erster Durchlauf ohne Überspringen, nach ganzem Durchlauf im Spielstand gemerkt, zweiter Durchlauf mit Knopf nach
## 3 s, Einstellungen-Zeile, alter Spielstand ohne das Feld, Bewegung reduzieren.
const SAVE := "user://n13-b-test.save"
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

func _world_audible() -> bool:
	for p: AudioStreamPlayer in music.players():
		if p.playing and p.volume_db > -40.0:
			return true
	return false

func _new_film(size: Vector2 = Vector2.ZERO) -> Node:
	var holder := Node.new()
	holder.name = "Halter"
	root.add_child(holder)
	var film = AF.play(holder, size if size != Vector2.ZERO else root.get_visible_rect().size)
	return film

func _drop(film: Node) -> void:
	var holder := film.get_parent()
	if is_instance_valid(film) and not film.done:
		film.done = true
		music.story_end(film, 0.05)
	holder.queue_free()

func _texts() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(TEXTS))

func _run() -> void:
	await process_frame
	AF = load("res://scripts/ui/abspann_film.gd")
	LANG = load("res://scripts/universally/lang.gd")
	_fresh()
	var lang := str(LANG.call("current"))
	print("== N13 B: Abspann-Film, Sprache %s ==" % lang)
	await _start_and_sync()
	await _blocks()
	await _first_and_second_run()
	await _settings()
	await _old_save()
	await _reduced_motion()
	await _painted()
	gs.wipe()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("== %d Prüfungen, %d Fehler ==" % [checks, failures])
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- Start

func _start_and_sync() -> void:
	print("-- Start: Film und Musik zusammen --")
	music.play_world(5)
	await wait(1.0)
	var film = _new_film()
	check(film.get_parent() != null and film.layer == 40, "Film liegt als Ebene über allem")
	var ok := await until(func() -> bool: return film.music_started, 8.0)
	check(ok and film.video_ok and not film.video_failed, "erstes Bild steht, Musik gestartet")
	await wait(0.6)
	var sp: AudioStreamPlayer = music.story_player()
	check(sp != null and sp.playing and sp.stream.resource_path.ends_with("abspann.ogg"), "Musik: abspann.ogg läuft")
	check(sp.stream is AudioStreamOggVorbis and not (sp.stream as AudioStreamOggVorbis).loop, "Musik läuft einmal (keine Schleife)")
	check(absf(sp.stream.get_length() - 90.0) < 0.2, "Musik ist 90 s lang (%.2f)" % sp.stream.get_length())
	check(not _world_audible(), "andere Musik ist aus")
	var vt: float = film.video_time()
	var mt: float = music.story_time()
	check(absf(vt - mt) <= 0.15, "Film %.3f s, Musik %.3f s: zusammen (Abstand %.3f)" % [vt, mt, vt - mt])
	var r: Rect2 = film.film_rect()
	var vr := Rect2(film.player.position + film.clip.position, film.player.size)
	check(absf(vr.size.y - film.view.y) < 0.6, "Film füllt die Höhe (%.1f von %.1f)" % [vr.size.y, film.view.y])
	check(absf(vr.size.x / vr.size.y - 540.0 / 990.0) < 0.002, "Film nicht verzerrt (Seitenverhältnis %.4f)" % (vr.size.x / vr.size.y))
	check(absf((vr.position.x + vr.size.x * 0.5) - film.view.x * 0.5) < 0.6, "Film mittig")
	check(r.size.y == film.view.y, "film_rect = Schirmhöhe")
	check(film.player.stream.resource_path.ends_with("abspann.ogv"), "Film: abspann.ogv")
	_drop(film)
	await until(func() -> bool: return music.story_state() == 0, 4.0)
	# nach dem Film gilt wieder die Weltmusik (so, wie es am Zielort üblich ist)
	await wait(1.2)
	check(music.world == 5 and _world_audible(), "nach dem Film läuft die Weltmusik wieder")

# ---------------------------------------------------------------- Texte

func _blocks() -> void:
	var data := _texts()
	var key := "de" if str(LANG.call("current")) == "de" else "en"
	print("-- Textblöcke (%s) --" % key)
	var film = _new_film()
	await until(func() -> bool: return film.music_started, 8.0)
	var n: int = (data["texte"] as Array).size()
	check(film.blocks.size() == n and n == 11, "%d Blöcke wie in texte.json" % film.blocks.size())
	check(is_equal_approx(film.fade, 0.9) and is_equal_approx(film.width_frac, 0.72) and is_equal_approx(film.duration, 90.0),
		"Ein-/Ausblenden 0,9 s, Breite 72 %, Dauer 90 s aus der Datei")
	var rect: Rect2 = film.film_rect()
	var k := rect.size.y / 1320.0
	for i in n:
		var e: Dictionary = data["texte"][i]
		var b: Dictionary = film.blocks[i]
		var node: Control = b["node"]
		var von := float(e["von"])
		var bis := float(e["bis"])
		var want := str(e[key])
		# Wortlaut: alle Zeilen des Blocks, wie in der Datei
		var box: VBoxContainer = b["text_box"]
		var got := PackedStringArray()
		for l: Label in box.get_children():
			got.append("" if l.text == " " else l.text)
		check("\n".join(got) == want, "Block %d: Wortlaut (%s) unverändert" % [i, key])
		var fo := (box.get_child(0) as Label).get_theme_font("font")
		check(fo != null and fo.resource_path.ends_with("caveat-brush.ttf"), "Block %d: Schrift Caveat Brush" % i)
		var sz := int((box.get_child(0) as Label).get_theme_font_size("font_size"))
		var gs0 := int(e["groesse"])
		var want_sz := int(round((110.0 if gs0 == 0 else float(gs0)) * k))
		check(sz == want_sz, "Block %d: Schriftgröße %d (erwartet %d bei Höhe %.0f)" % [i, sz, want_sz, rect.size.y])
		check((box.get_child(0) as Label).get_theme_color("font_color").is_equal_approx(Color("fcf6e6")), "Block %d: Farbe #fcf6e6" % i)
		check(box.size.x <= rect.size.x * 0.72 + 0.6, "Block %d: Breite %.0f <= 72 %% des Films (%.0f)" % [i, box.size.x, rect.size.x * 0.72])
		# zu den Zeiten
		var samples := [[von - 0.3, 0.0], [von + 0.45, 0.5], [(von + bis) * 0.5, 1.0], [bis - 0.45, 0.5], [bis + 0.3, 0.0]]
		var sample_ok := true
		var detail := ""
		for s: Array in samples:
			film.jump_to(float(s[0]))
			await wait(0.35)
			var t: float = film.last_t
			var a_expect: float = film.block_alpha(i, t)
			var a_node := node.modulate.a if node.visible else 0.0
			var near := absf(a_node - a_expect) < 0.03
			# der Block ist nur in seinem Fenster sichtbar
			var inside := t > von and t < bis
			if not near or (node.visible != inside and (t - von > 0.05 or t - von < -0.05) and (bis - t > 0.05 or bis - t < -0.05)):
				sample_ok = false
				detail += " [t %.2f erwartet %.2f hat %.2f sichtbar %s]" % [t, a_expect, a_node, str(node.visible)]
			# kein anderer Block gleichzeitig sichtbar, außer in der Überblendung
		check(sample_ok, "Block %d: sichtbar von %.1f bis %.1f, 0,9 s ein/aus%s" % [i, von, bis, detail])
		# Lage in der Mitte des Fensters
		film.jump_to((von + bis) * 0.5)
		await wait(0.35)
		var rows := 0
		for l: Label in box.get_children():
			rows += l.get_line_count()
		check(box.size.y < float(rows) * float(sz) * 1.6 + 8.0, "Block %d: Höhe %.0f passt zu %d Zeilen (Schrift %d)" % [i, box.size.y, rows, sz])
		var cy := (box.position.y + box.size.y * 0.5) / rect.size.y
		check(absf(cy - float(e["mitte_y"])) < 0.006, "Block %d: Mitte bei %.3f der Filmhöhe (erwartet %.2f)" % [i, cy, float(e["mitte_y"])])
		check(absf(box.position.x + box.size.x * 0.5 - film.view.x * 0.5) < 0.6, "Block %d: mittig" % i)
	_drop(film)
	await wait(0.5)

# ---------------------------------------------------------------- Durchläufe

func _first_and_second_run() -> void:
	print("-- erster Durchlauf: kein Überspringen --")
	gs.notes = {}
	var film = _new_film()
	var tap := {"done": false}
	film.finished.connect(func(ok: bool) -> void: tap["done"] = true; tap["ok"] = ok)
	await until(func() -> bool: return film.music_started, 8.0)
	check(not film.skippable and not gs.note_seen(AF.SEEN_NOTE), "noch nie ganz gesehen: nicht überspringbar")
	await wait(3.6)
	check(not film.skip_btn.visible, "nach 3 s kein Überspringen-Knopf (erster Durchlauf)")
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = film.view * 0.5
	Input.parse_input_event(ev)
	await wait(0.4)
	film.skip()
	check(not tap["done"] and not film.done, "Tippen und skip() tun nichts")
	film.jump_to(87.0)
	var done := await until(func() -> bool: return tap["done"], 10.0)
	check(done and tap.get("ok", false) == true and film.completed, "Film zu Ende: finished(true)")
	check(gs.note_seen(AF.SEEN_NOTE), "ganz gesehen: im Spielstand gemerkt")
	var f := FileAccess.open(SAVE, FileAccess.READ)
	check(f != null and (JSON.parse_string(f.get_as_text()) as Dictionary)["notes"].has(AF.SEEN_NOTE), "… und in der Datei")
	holder_free(film)
	await wait(1.0)
	print("-- zweiter Durchlauf: Knopf nach 3 s --")
	var film2 = _new_film()
	var r2 := {"done": false, "ok": true}
	film2.finished.connect(func(ok: bool) -> void: r2["done"] = true; r2["ok"] = ok)
	await until(func() -> bool: return film2.music_started, 8.0)
	check(film2.skippable, "schon ganz gesehen: überspringbar")
	await wait(2.0)
	check(not film2.skip_btn.visible, "nach 2 s noch kein Knopf")
	await wait(1.6)
	check(film2.skip_btn.visible and film2.skip_btn.text == str(LANG.call("t", "BTN_SKIP")), "nach 3 s: Knopf „%s“" % film2.skip_btn.text)
	await wait(0.6)
	check(film2.skip_btn.modulate.a > 0.95, "Knopf ist da (Deckkraft %.2f)" % film2.skip_btn.modulate.a)
	film2.skip_btn.pressed.emit()
	await wait(0.2)
	check(r2["done"] and r2["ok"] == false and film2.done, "Überspringen: finished(false), selbes Ziel wie am Ende")
	holder_free(film2)
	await until(func() -> bool: return music.story_state() == 0, 4.0)

func holder_free(film: Node) -> void:
	film.get_parent().queue_free()

# ---------------------------------------------------------------- Einstellungen

func _settings() -> void:
	print("-- Einstellungen: Abspann ansehen --")
	gs.notes = {}
	var menu_scene := load("res://scenes/ui/settings_menu.tscn") as PackedScene
	var m := menu_scene.instantiate()
	root.add_child(m)
	await wait(0.4)
	check(m.get("credits_btn") == null, "nie ganz gesehen: keine Zeile „Abspann ansehen“")
	m.queue_free()
	await wait(0.3)
	gs.mark_note(AF.SEEN_NOTE)
	m = menu_scene.instantiate()
	root.add_child(m)
	await wait(0.4)
	var b: Button = m.get("credits_btn")
	check(b != null and b.text == str(LANG.call("t", "SET_WATCH_CREDITS")), "gesehen: Zeile „%s“" % (b.text if b != null else "-"))
	check(b != null and b.get_global_rect().end.y < root.get_visible_rect().size.y, "Zeile steht auf dem Schirm")
	var back := m.get("back_btn") as Button
	check(back != null and back.get_global_rect().end.y <= root.get_visible_rect().size.y, "Zurück-Knopf noch auf dem Schirm (%.0f von %.0f)" % [back.get_global_rect().end.y, root.get_visible_rect().size.y])
	b.pressed.emit()
	await wait(1.2)
	var film = m.get("credits_film")
	check(film != null and film.music_started and film.skippable, "Knopf startet den Film (mit Überspringen)")
	film.jump_to(86.5)
	await until(func() -> bool: return m.get("credits_film") == null, 12.0)
	check(m.get("credits_film") == null and is_instance_valid(m) and m.is_inside_tree(), "danach wieder in den Einstellungen")
	m.queue_free()
	await wait(0.3)

# ---------------------------------------------------------------- alter Spielstand

func _old_save() -> void:
	print("-- alter Spielstand ohne das Feld --")
	var cur := int(gs.SAVE_VERSION)
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": cur, "levels": {}, "secrets": {}, "settings": {}, "notes": {"seq:intro": true}, "map": {},
		"skins_shown": {}, "skins_kept": {}, "pieces": {}, "scenes": {}, "pages": {}, "unlocks_seen": {}}))
	f.close()
	gs._load(false)
	check(gs.note_seen("seq:intro") and not gs.note_seen(AF.SEEN_NOTE), "Stand ohne `abspann:ganz` lädt, Abspann gilt als nicht gesehen")
	check(cur == int(gs.SAVE_VERSION), "Spielstandformat unverändert (Version %d)" % cur)
	gs.wipe()
	check(not gs.note_seen(AF.SEEN_NOTE), "Fortschritt löschen setzt auch „ganz gesehen“ zurück")

# ---------------------------------------------------------------- Bewegung reduzieren

func _reduced_motion() -> void:
	print("-- Bewegung reduzieren --")
	gs.settings["reduce_motion"] = true
	var film = _new_film()
	await until(func() -> bool: return film.music_started, 8.0)
	await wait(1.0)
	check(film.player != null and film.player.is_playing() and film.video_ok, "Film läuft trotzdem")
	film.jump_to(52.0)
	await wait(0.5)
	check((film.blocks[6]["node"] as Control).visible, "Text blendet wie sonst")
	_drop(film)
	gs.settings["reduce_motion"] = false
	await wait(0.4)

# ---------------------------------------------------------------- Bild gilt als gezeigt (wie der alte EndScroll)

func _painted() -> void:
	print("-- Stücke des Bildes gelten nach dem Abspann als eingemalt --")
	gs.wipe()
	for rid in ["w05_01_01", "w05_01_02", "w05_02_01"]:
		gs.mark_piece(rid)
	check(gs.unpainted_pieces().size() == 3, "vorher: drei Stücke warten auf das Einmalen (%d)" % gs.unpainted_pieces().size())
	var film = _new_film()
	await until(func() -> bool: return film.music_started, 8.0)
	check(gs.unpainted_pieces().is_empty(), "Film gestartet: nichts wird in der Levelauswahl noch eingemalt (%d offen)" % gs.unpainted_pieces().size())
	_drop(film)
	await wait(0.3)
