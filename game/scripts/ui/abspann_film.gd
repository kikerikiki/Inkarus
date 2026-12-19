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
##            einer eigenen Uhr. Weicht der Film um mehr als MAX_DRIFT ab, wird er an die
##            Musik angeglichen.
##   Ende     Film zu Ende: Spielstand merkt „ganz gesehen“ (Notiz `abspann:ganz`), dann
##            `finished(true)`. Wer ihn schon ganz gesehen hat, bekommt nach 3 s einen
##            Knopf „Überspringen“ (`finished(false)`); Tippen tut sonst nichts.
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
const SKIP_AFTER := 3.0
const SKIP_FADE := 0.4
const MAX_DRIFT := 0.10
const RESEEK_GAP := 2.0
const FIRST_FRAME_LIMIT := 4.0
const END_HOLD := 1.0

var view := Vector2(720, 1280)
var root_ctl: Control
var bg: ColorRect
var clip: Control
var player: VideoStreamPlayer
var text_layer: Control
var skip_btn: Button
var duration := 90.0
var fade := 0.9
var width_frac := 0.72
var blocks: Array = []        ## je {von, bis, mid, node, text_box, lines}
var skippable := false        ## beim Start: schon einmal ganz gesehen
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
var _last_seek := -10.0
var _end_at := -1.0
var _paused := false
var _font: Font

static func play(parent: Node, p_view: Vector2) -> AbspannFilm:
	var film := AbspannFilm.new()
	parent.add_child(film)
	film.start(p_view)
	return film

func _init() -> void:
	layer = 40
	name = "AbspannFilm"

func start(p_view: Vector2) -> void:
	view = p_view
	skippable = GameState.note_seen(SEEN_NOTE)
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
	_build_skip()
	_layout()
	root_ctl.resized.connect(_layout)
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

func _build_skip() -> void:
	skip_btn = UiKit.button("BTN_SKIP", Vector2(210, 64), 26, false)
	skip_btn.name = "Skip"
	skip_btn.visible = false
	skip_btn.modulate.a = 0.0
	skip_btn.pressed.connect(skip)
	root_ctl.add_child(skip_btn)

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
	if skip_btn != null:
		skip_btn.size = skip_btn.get_combined_minimum_size()
		var inset := SafeArea.insets(view)
		skip_btn.position = Vector2(view.x - skip_btn.size.x - maxf(24.0, inset.w + 16.0),
			maxf(24.0, inset.x + 16.0))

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
			_start_music(maxf(0.0, player.stream_position))
		elif _wait > FIRST_FRAME_LIMIT:
			_fail_video()
	var t := film_time()
	last_t = t
	_update_blocks(t)
	_update_skip(t)
	_track(t)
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

func _update_skip(t: float) -> void:
	if skip_btn == null or not skippable or _end_at >= 0.0:
		return
	if clock - running_since >= SKIP_AFTER and (video_ok or video_failed) and t >= 0.0:
		if not skip_btn.visible:
			skip_btn.visible = true
			create_tween().tween_property(skip_btn, "modulate:a", 1.0, SKIP_FADE)

## Hält Film und Musik im Takt: weicht das Bild um mehr als MAX_DRIFT von der Musik ab, wird es
## nachgeführt (höchstens alle RESEEK_GAP Sekunden).
func _track(t: float) -> void:
	if player == null or not video_ok or not player.is_playing() or _paused:
		return
	var mt := Music.story_time()
	if mt < 0.0 or _end_at >= 0.0 or mt > duration - 1.0:
		return
	var diff := player.stream_position - mt
	max_drift = maxf(max_drift, absf(diff))
	if track_enabled and absf(diff) > MAX_DRIFT and clock - _last_seek > RESEEK_GAP:
		_last_seek = clock
		reseeks += 1
		player.stream_position = mt

func _on_video_finished() -> void:
	if _end_at < 0.0 and not done:
		_begin_end()

func _begin_end() -> void:
	_end_at = clock + END_HOLD
	if skip_btn != null:
		skip_btn.visible = false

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

## „Überspringen“ (nur nach ganz gesehenem Film).
func skip() -> void:
	if done or not skippable:
		return
	SoundBank.play("ui_tap")
	_close(false)

func _close(ok: bool) -> void:
	if done:
		return
	done = true
	set_process(false)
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
	_last_seek = clock

func _notification(what: int) -> void:
	match what:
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
	# Fällt die Szene weg, bevor der Film zu Ende ist: Musik sauber zumachen.
	if not done and Music != null:
		Music.story_end(self, 0.8)
