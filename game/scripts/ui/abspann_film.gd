class_name AbspannFilm
extends CanvasLayer

## Lauf N13, Strang B: der Abspann als Film (90 s). Er ersetzt den rollenden Text-Abspann
## (EndScroll). Aufgerufen vom Ende des Spiels (letzter Raum von Welt 5, nach der Bildfolge
## `finale`) und, wenn er einmal ganz gesehen ist, aus den Einstellungen.
##
##   Film     textures/abspann/abspann.ogv (540 x 990, ohne Ton): bildfüllend in der Höhe,
##            mittig; breiter Schirm: schwarze Ränder, schmaler Schirm: seitlich beschnitten.
##            Nie verzerrt.
##   Musik    audio/geschichte/abspann.ogg über den Folgen-Weg des Autoloads `Music`
##            (story_begin / story_start / story_end): Weltmusik ist aus, die Datei läuft
##            einmal (loop=false), danach gilt wieder, was am Zielort üblich ist.
##   Text     data/abspann_texte.json (Kikis Wortlaut, unverändert), Deutsch oder Englisch.
##            Die Zeiten hängen an der Abspielzeit der MUSIK (`Music.story_time()`), nicht an
##            einer eigenen Uhr. Lauf N19: FilmTakt führt den Film im Bildtakt an der Musik
##            entlang, ohne im Film zu springen.
##   Ende     Film zu Ende: er blendet in FADE_OUT (1,2 s) nach Schwarz aus, Spielstand merkt
##            „ganz gesehen“ (Notiz `abspann:ganz`), dann `finished(true)`; der Schirm bleibt
##            schwarz, bis der Aufrufer ihn aufblendet. Lauf N14: Der Abspann ist nie
##            überspringbar, Tippen tut nichts. Einzige Ausnahme `back_allowed` (Wiederansehen
##            aus den Einstellungen): Zurück-Taste des Handys (ui_cancel,
##            NOTIFICATION_WM_GO_BACK_REQUEST) beendet ihn (`finished(false)`). Sonst tut sie
##            nichts: solange der Film läuft, beendet sie auch die App nicht.
## „Bewegung reduzieren“: Der Film läuft trotzdem (er ist der Inhalt); die Texte
## blenden wie sonst, es kommt keine zusätzliche Bewegung dazu.
## Reine Darstellung.

signal finished(completed: bool)

const VIDEO := "res://textures/abspann/abspann.ogv"
const TEXTS := "res://data/abspann_texte.json"
const FONT := "res://fonts/caveat-brush.ttf"
const MUSIC_NAME := "abspann"
const SEEN_NOTE := "abspann:ganz"
const FILM := Vector2(540, 990)
const REF_HEIGHT := 1320.0        ## `groesse` der Texte gilt bei dieser Filmhöhe
const TITLE_SIZES := [110, 46, 20, 34]   ## Titelblock: Inkarus, Tales of Ink, Leerzeile (Höhe nach der Referenz), Credits
const TEXT_COLOR := Color("fcf6e6")
const GLOW_COLOR := Color(0.13, 0.13, 0.15)
## Weicher Schein: sechs Hüllen, groß und schwach bis klein und kräftiger (px bei 1320 Filmhöhe, Deckkraft).
const GLOW := [[50.0, 0.05], [40.0, 0.06], [31.0, 0.07], [23.0, 0.08], [16.0, 0.09], [9.0, 0.10]]
const FILM_FPS := 24.0
const FIRST_FRAME_LIMIT := 4.0
## Ausblenden nach Schwarz am Ende des Films.
const FADE_OUT := 1.2
## So lange (µs) rastert der Abspann je Bild Schrift voraus, mindestens ein Zeichen.
const VORRAT_US := 1500

var view := Vector2(720, 1280)
var root_ctl: Control
var bg: ColorRect
var clip: Control
var player: VideoStreamPlayer
var text_layer: Control
var black: ColorRect          ## Ausblenden am Ende (liegt über Film und Text)
var black_alpha := 0.0
var duration := 90.0
var fade := 0.9
var width_frac := 0.72
var blocks: Array = []        ## je {von, bis, mid, node, text_box, lines}
var back_allowed := false     ## Wiederansehen aus den Einstellungen: Zurück-Taste verlässt den Abspann
var _quit_on_back := true
var video_ok := false
var video_failed := false
var music_started := false
var clock := 0.0              ## eigene Zeit seit dem Start: nur für Rückfälle und Schonfristen
var running_since := 0.0      ## Zeit auf `clock`, als der Film wirklich lief
var max_drift := 0.0
var last_t := 0.0             ## Filmzeit, nach der die Texte zuletzt gesetzt wurden (Tests)
var reseeks := 0
var track_enabled := true
var done := false
var completed := false
var _wait := 0.0
var _takt := FilmTakt.new(FILM_FPS)
var _end_at := -1.0
var _paused := false
var _font: Font
var _vorrat: Array = []        ## noch zu rasternde Zeichen: [Schrift, Größe, Hülle, Zeichen]
var _vorrat_ci := RID()       ## unsichtbares Ziel dafür

static func play(parent: Node, p_view: Vector2, p_back_allowed := false) -> AbspannFilm:
	var film := AbspannFilm.new()
	film.back_allowed = p_back_allowed
	parent.add_child(film)
	film.start(p_view)
	return film

func _init() -> void:
	layer = 40
	name = "AbspannFilm"

func start(p_view: Vector2) -> void:
	view = p_view
	# Zurück-Taste des Handys beendet sonst die App: solange der Film läuft, nicht.
	_quit_on_back = get_tree().quit_on_go_back
	get_tree().quit_on_go_back = false
	root_ctl = Control.new()
	root_ctl.name = "Root"
	root_ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctl.mouse_filter = Control.MOUSE_FILTER_STOP   # Tippen tut nichts, fällt aber auch nicht durch
	root_ctl.clip_contents = true
	add_child(root_ctl)
	bg = ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctl.add_child(bg)
	clip = Control.new()
	clip.name = "Film"
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctl.add_child(clip)
	text_layer = Control.new()
	text_layer.name = "Texte"
	text_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctl.add_child(text_layer)
	_font = load(FONT) as Font
	# Wie der EndScroll: Die Stücke des Bildes gelten als gezeigt, die Levelauswahl malt sie danach nicht
	# noch einmal ein (dieselben Stücke, am Anfang wie dort; gilt für Ende, Überspringen und Abbruch).
	var sheet := PictureSheet.new()
	GameState.mark_painted(sheet.piece_set())
	sheet.free()
	_load_blocks()
	# Musik zuerst anmelden: Weltmusik aus. Sie startet, sobald das erste Bild steht.
	Music.story_begin(self, MUSIC_NAME)
	var stream := load(VIDEO) as VideoStream if ResourceLoader.exists(VIDEO) else null
	if stream == null:
		_fail_video()
	else:
		player = VideoStreamPlayer.new()
		player.name = "Video"
		player.stream = stream
		player.expand = true
		player.loop = false
		player.mouse_filter = Control.MOUSE_FILTER_IGNORE
		player.finished.connect(_on_video_finished)
		clip.add_child(player)
		player.play()
	_build_black()
	_layout()
	_vorrat_planen()
	root_ctl.resized.connect(func() -> void:
		_layout()
		_vorrat_planen())
	set_process(true)

# ---------------------------------------------------------------- Aufbau

func _load_blocks() -> void:
	var raw := FileAccess.get_file_as_string(TEXTS) if FileAccess.file_exists(TEXTS) else ""
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	duration = float(d.get("dauer", duration))
	fade = float(d.get("ein_aus", fade))
	width_frac = float(d.get("breite", width_frac))
	var key := "de" if Lang.is_german() else "en"
	for e: Variant in d.get("texte", []):
		var entry: Dictionary = e
		var text := str(entry.get(key, entry.get("de", "")))
		var size := int(entry.get("groesse", 0))
		var lines := PackedStringArray()
		var sizes := PackedInt32Array()
		if size == 0:
			lines = text.split("\n")
			for i in lines.size():
				sizes.append(int(TITLE_SIZES[mini(i, TITLE_SIZES.size() - 1)]))
		else:
			lines.append(text)
			sizes.append(size)
		var node := Control.new()
		node.name = "Block%d" % blocks.size()
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.visible = false
		var main_box: VBoxContainer = null
		# hinten der Schein (drei Hüllen), vorn der Text
		var layers: Array = []
		for g: Array in GLOW:
			layers.append([float(g[0]), float(g[1])])
		layers.append([0.0, 1.0])
		for layer_def: Array in layers:
			var box := VBoxContainer.new()
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_theme_constant_override("separation", 0)
			for i in lines.size():
				var label := Label.new()
				label.text = lines[i]
				label.mouse_filter = Control.MOUSE_FILTER_IGNORE
				label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				label.add_theme_font_override("font", _font)
				label.set_meta("ref_size", sizes[i])
				label.set_meta("block_size", size)
				label.set_meta("glow", float(layer_def[0]))
				var glow_alpha := float(layer_def[1])
				if float(layer_def[0]) > 0.0:
					label.add_theme_color_override("font_color", Color(GLOW_COLOR, glow_alpha))
					label.add_theme_color_override("font_outline_color", Color(GLOW_COLOR, glow_alpha))
				else:
					label.add_theme_color_override("font_color", TEXT_COLOR)
					label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
				box.add_child(label)
			node.add_child(box)
			main_box = box
		text_layer.add_child(node)
		blocks.append({"von": float(entry.get("von", 0.0)), "bis": float(entry.get("bis", 0.0)),
			"mid": float(entry.get("mitte_y", 0.5)), "node": node, "text_box": main_box,
			"text": text})

func _build_black() -> void:
	black = ColorRect.new()
	black.name = "Schwarz"
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.modulate.a = 0.0
	root_ctl.add_child(black)

## Film = Höhe des Schirms, Breite nach dem Seitenverhältnis des Films, mittig.
func film_rect() -> Rect2:
	var h := view.y
	var w := h * FILM.x / FILM.y
	return Rect2((view.x - w) * 0.5, 0.0, w, h)

func _layout() -> void:
	if root_ctl == null:
		return
	view = root_ctl.size if root_ctl.size.x > 0.0 else view
	var r := film_rect()
	clip.position = r.position.max(Vector2.ZERO)
	clip.size = Vector2(minf(r.size.x, view.x), view.y)
	if player != null:
		player.position = r.position - clip.position
		player.size = r.size
	text_layer.position = Vector2.ZERO
	text_layer.size = view
	var k := r.size.y / REF_HEIGHT
	var w := r.size.x * width_frac
	for b: Dictionary in blocks:
		var node: Control = b["node"]
		for box: VBoxContainer in node.get_children():
			box.size = Vector2(w, 0.0)
			box.position = Vector2(view.x * 0.5 - w * 0.5, 0.0)
			for label: Label in box.get_children():
				label.custom_minimum_size = Vector2(w, 0.0)
				var px := int(round(float(label.get_meta("ref_size")) * k))
				label.add_theme_font_size_override("font_size", maxi(px, 8))
				if int(label.get_meta("block_size")) > 0:
					# Zeilenabstand wie in der Referenz (1,21 statt der 1,33 der Schrift)
					label.add_theme_constant_override("line_spacing", -int(round(float(px) * 0.125)))
				var glow := float(label.get_meta("glow")) * k
				label.add_theme_constant_override("outline_size", int(round(glow)))
				if label.text == "":
					label.text = " "   # Leerzeile hat die Höhe ihrer Schriftgröße

## Lauf N19: Godot rastert jedes Zeichen beim ersten Zeichnen. Mit den sechs Hüllen des Scheins waren das bis zu 180 ms auf
## einmal, genau wenn ein Text erschien, und der Film stand so lange. Deshalb liegen die Zeichen schon vorher bereit:
## je Bild ein paar, in der Reihenfolge, in der die Texte kommen.
func _vorrat_planen() -> void:
	_vorrat.clear()
	var ts := TextServerManager.get_primary_interface()
	var schon := {}
	for b: Dictionary in blocks:
		for box: VBoxContainer in (b["node"] as Control).get_children():
			for label: Label in box.get_children():
				var px := label.get_theme_font_size("font_size")
				var hof := label.get_theme_constant("outline_size")
				var zeile := TextLine.new()
				zeile.add_string(label.text, _font, px)
				for g: Dictionary in ts.shaped_text_get_glyphs(zeile.get_rid()):
					var key := [g["font_rid"], px, hof, g["index"]]
					if int(g["index"]) != 0 and (g["font_rid"] as RID).is_valid() and not schon.has(key):
						schon[key] = true
						_vorrat.append(key)
	_vorrat.reverse()   # genommen wird von hinten

func _vorrat_schritt() -> void:
	if _vorrat.is_empty():
		return
	var ts := TextServerManager.get_primary_interface()
	if not _vorrat_ci.is_valid():
		_vorrat_ci = RenderingServer.canvas_item_create()
	var os := root_ctl.get_viewport().get_oversampling()
	var ende := Time.get_ticks_usec() + VORRAT_US
	while not _vorrat.is_empty():
		var z: Array = _vorrat.pop_back()
		if int(z[2]) > 0:
			ts.font_draw_glyph_outline(z[0], _vorrat_ci, z[1], z[2], Vector2.ZERO, z[3], Color.WHITE, os)
		else:
			ts.font_draw_glyph(z[0], _vorrat_ci, z[1], Vector2.ZERO, z[3], Color.WHITE, os)
		if Time.get_ticks_usec() >= ende:
			break
	if _vorrat.is_empty():
		_vorrat_weg()

func _vorrat_weg() -> void:
	if _vorrat_ci.is_valid():
		RenderingServer.free_rid(_vorrat_ci)
	_vorrat_ci = RID()

# ---------------------------------------------------------------- Zeit

## Filmzeit in Sekunden: die Musik, wie sie jetzt zu hören ist; ohne Musik der Film, sonst die
## eigene Uhr (nur im Notfall).
func film_time() -> float:
	var mt := Music.story_time()
	if mt >= 0.0:
		return mt
	if video_ok and player != null and player.is_playing():
		return player.stream_position
	return maxf(clock - running_since, 0.0)

func video_time() -> float:
	return player.stream_position if player != null and is_instance_valid(player) else -1.0

static func _ready_frame(p: VideoStreamPlayer) -> bool:
	if p == null or not p.is_playing():
		return false
	var tex := p.get_video_texture()
	return tex != null and tex.get_width() > 0 and p.stream_position > 0.0

func _process(delta: float) -> void:
	if done:
		return
	if not _paused:
		clock += delta
	if not video_ok and not video_failed:
		_wait += delta
		if _ready_frame(player):
			video_ok = true
			running_since = clock
			_takt.beginnen(player.stream_position)
			_start_music(maxf(0.0, player.stream_position))
		elif _wait > FIRST_FRAME_LIMIT:
			_fail_video()
	var t := film_time()
	if _end_at >= 0.0:
		# Film und Musik sind zu Ende (die Musik meldet dann keine Zeit mehr): Die Texte bleiben,
		# wie sie am Ende stehen, und blenden nicht noch einmal ein, während das Bild ausblendet.
		t = duration
	last_t = t
	if not _paused:
		_vorrat_schritt()
	_update_blocks(t)
	_update_black()
	_track(delta)
	if _end_at < 0.0 and t >= duration - 0.02 and (video_failed or player == null or not player.is_playing()):
		_begin_end()
	elif _end_at < 0.0 and t >= duration + 1.0:
		_begin_end()    # Film hängt: Musik ist schon lange zu Ende
	if _end_at >= 0.0 and clock >= _end_at:
		_complete()

func _start_music(at: float) -> void:
	if music_started:
		return
	music_started = true
	Music.story_start(self, at)

func _update_blocks(t: float) -> void:
	var r := film_rect()
	for b: Dictionary in blocks:
		var node: Control = b["node"]
		var a := clampf(minf((t - float(b["von"])) / fade, (float(b["bis"]) - t) / fade), 0.0, 1.0)
		node.modulate.a = a
		var show := a > 0.0
		if show != node.visible:
			node.visible = show
		if show:
			# Höhe immer auf das Kleinste zurücksetzen: Ein Container wächst, schrumpft aber nicht von
			# selbst (zuerst, bei Breite 0, bricht der Text auf einen Buchstaben je Zeile um).
			var box: VBoxContainer = b["text_box"]
			for child: Control in node.get_children():
				child.size = Vector2(child.size.x, 0.0)
			var h := box.size.y
			var top := r.size.y * float(b["mid"]) - h * 0.5 + r.position.y
			for child: Control in node.get_children():
				child.position.y = top

## Block-Deckkraft zur Zeit `t` (Tests).
func block_alpha(i: int, t: float) -> float:
	var b: Dictionary = blocks[i]
	return clampf(minf((t - float(b["von"])) / fade, (float(b["bis"]) - t) / fade), 0.0, 1.0)

## Ausblenden nach Schwarz: läuft über die eigene Uhr ab dem Ende des Films.
func _update_black() -> void:
	if black == null or _end_at < 0.0:
		return
	black_alpha = clampf(1.0 - (_end_at - clock) / FADE_OUT, 0.0, 1.0)
	black.modulate.a = black_alpha

## Hält Film und Musik im Takt. In der letzten Sekunde (und ohne Musik) läuft der Film nach der Uhr bis an sein Ende.
func _track(delta: float) -> void:
	if player == null or not video_ok or not player.is_playing() or _paused:
		return
	var mt := Music.story_time()
	if mt < 0.0 or _end_at >= 0.0 or mt > duration - 1.0:
		_takt.schritt(player, delta)
		return
	var diff := player.stream_position - mt
	max_drift = maxf(max_drift, absf(diff))
	_takt.schritt(player, delta, mt if track_enabled else -1.0)
	reseeks = _takt.spruenge

func _on_video_finished() -> void:
	if _end_at < 0.0 and not done:
		_begin_end()

func _begin_end() -> void:
	_end_at = clock + FADE_OUT

func _fail_video() -> void:
	video_failed = true
	video_ok = false
	if player != null:
		player.stop()
		player.queue_free()
		player = null
	_start_music(0.0)

# ---------------------------------------------------------------- Ende

## Film zu Ende gesehen.
func _complete() -> void:
	if done:
		return
	completed = true
	GameState.mark_note(SEEN_NOTE)
	_close(true)

## Zurück-Taste (nur beim Wiederansehen aus den Einstellungen).
func leave() -> void:
	if done or not back_allowed:
		return
	_close(false)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if back_allowed:
			leave()
		get_viewport().set_input_as_handled()

func _close(ok: bool) -> void:
	if done:
		return
	done = true
	set_process(false)
	_restore_back()
	if player != null and is_instance_valid(player):
		player.stop()
	Music.story_end(self, 0.8 if not ok else Music.STORY_OUT)
	finished.emit(ok)

## Zu einer Zeit springen (Tests, Bildaufnahme): Film und Musik gehören danach zur selben Zeit.
func jump_to(t: float) -> void:
	if player != null and video_ok:
		player.stream_position = t
	if music_started:
		Music.story_seek(self, t)
	_takt.beginnen(t)

func _restore_back() -> void:
	if is_inside_tree():
		get_tree().quit_on_go_back = _quit_on_back

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			leave()
		NOTIFICATION_APPLICATION_PAUSED:
			_set_paused(true)
		NOTIFICATION_APPLICATION_RESUMED:
			_set_paused(false)
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			if OS.has_feature("mobile"):
				_set_paused(true)
		NOTIFICATION_APPLICATION_FOCUS_IN:
			if OS.has_feature("mobile"):
				_set_paused(false)

func _set_paused(on: bool) -> void:
	_paused = on
	if player != null and is_instance_valid(player):
		player.paused = on

func _exit_tree() -> void:
	_vorrat_weg()
	# Fällt die Szene weg, bevor der Film zu Ende ist: Musik sauber zumachen.
	if not done and Music != null:
		Music.story_end(self, 0.8)
	if not done and get_tree() != null:
		get_tree().quit_on_go_back = _quit_on_back
