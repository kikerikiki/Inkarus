class_name StorySequence
extends Control

## Eine Bildfolge der Geschichte als Video (Lauf T7, A1). Jedes Bild ist ein
## Theora-Video (`textures/geschichte/<folge>/NN.ogv`, 900×1560, 30 fps, ohne
## Ton), dazu ein Standbild `NN.png`. Art und Dauer je Bild stehen in
## story.json (`bildfolgen.<folge>.folge`).
##
##   einmal    läuft durch und bleibt auf dem LETZTEN Bild stehen (das Bild
##             wird beim Ende festgehalten, Godot leert es sonst).
##   schleife  läuft nahtlos weiter, bis der Spieler tippt.
##
## Tipp: in einem laufenden Einmal-Video springt er ans Ende (echtes letztes
## Bild `NN_ende.png`, weil das Standbild davon abweicht), sonst blättert er
## weiter. In der ersten Sekunde eines Bildes tut ein Tipp nichts, kurz nach
## einem Tipp auch nichts (Doppeltipp).
##
## Ein Bild liegt als `Slot` über dem vorigen; der neue blendet auf dem alten
## ein (0,5 s), der alte bleibt dabei deckend: kein Schwarz, kein Durchscheinen.
## Höchstens zwei Slots (und damit zwei Player) leben gleichzeitig. Das nächste
## Bild wird geladen (Standbild, Rand, Videodatei), während das aktuelle läuft;
## sein Player startet erst beim Übergang.
##
## Fehlt das Video oder liefert es nicht rechtzeitig ein Bild, steht das
## Standbild da; fehlt auch das, ein leeres Blatt mit Nummer. Bei „Bewegung
## reduzieren“ gibt es keine Videos, nur Standbilder mit Überblendung.
##
## Musik (Lauf T8, A): Jede Folge hat ein Stück (`audio/geschichte/<folge>.ogg`, in
## `Music`). `Music.story_begin` beim Öffnen (Weltmusik aus, Stück wird geladen),
## `Music.story_start` genau dann, wenn das erste Bild steht (`picture_shown` des
## ersten Slots; ohne Video mit dem Standbild), in der Galerie an der Stelle, an
## der das Bild bei normaler Dauer beginnt (`Story.music_offset`). Tipps, Doppeltipp,
## „Überspringen“ und der Sprung ans Ende ändern an der Musik nichts; `Music.story_end`
## beim Schließen blendet sie in 1,5 s aus, danach kehrt die Weltmusik zurück.
##
## Läuft als Overlay über jeder Szene (`StorySequence.play`), als einzelnes Bild
## (`StorySequence.play_frame`, Geschichte-Reiter) oder als eigene Szene
## (`story_sequence.tscn` mit `pending` und `next_scene`).

signal finished

## Messprotokoll: je vorbereitetem Bild [Folge, Nummer, Dauer von prepare() in ms]. Nur für Messungen.
static var prepare_log: Array = []
static var pending := ""
static var next_scene := "res://scenes/ui/world_map.tscn"

const FADE := 0.5              ## Überblendung zwischen zwei Bildern
const MIN_DWELL := 1.0         ## so lange tut ein Tipp nichts
const TAP_GAP := 0.35          ## Doppeltipp
const LOAD_LIMIT := 3.0        ## länger darf ein Video auf sein erstes Bild warten
const STALL_LIMIT := 2.5       ## so lange darf ein laufendes Video stehen
const END_JUMP := 0.3          ## Blende beim Sprung ans Ende
const FEATHER := 80.0          ## so viele Szenenpixel läuft das Bild in den Rand aus
const RIM_MIN := 24.0          ## schmalere Ränder bekommen keinen Auslauf (9:16: 16 px)

var sequence := ""
var index := -1
## >= 0: nur dieses eine Bild (Galerie).
var only := -1
var _frames: Array = []
var _own_scene := false
var _reduced := false
var _stage: Control
var _counter: Label
var _skip: Button
var _cur: Slot
var _next: Slot
var _busy := false
var _finishing := false
var _clock := 0.0
var _shown_at := -100.0
var _last_tap := -100.0
var _suspended := false
var _prepare_token := 0
var _music_offset := 0.0
var _music_started := false
## Messprotokoll (Tests): Ticks (µs), bei denen das erste Bild stand und die
## Musik startete, und die Position des Videos in diesem Moment.
var music_log := {}

static func play(parent: Node, name: String) -> StorySequence:
	var seq := StorySequence.new()
	seq.sequence = name
	seq.z_index = 50
	parent.add_child(seq)
	return seq

## Nur ein Bild einer Folge (Galerie): Tipp auf ein Einmal-Video springt ans
## Ende, der nächste beendet. Zählt nicht als „Folge gesehen“.
static func play_frame(parent: Node, name: String, number: int) -> StorySequence:
	var seq := StorySequence.new()
	seq.sequence = name
	seq.only = number - 1
	seq.z_index = 50
	parent.add_child(seq)
	return seq

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reduced = bool(GameState.setting("reduce_motion"))
	if sequence == "":
		sequence = pending
		pending = ""
		_own_scene = true
		finished.connect(func() -> void: SceneFade.change_scene(next_scene))
	_frames = Story.frames(sequence)
	# Lauf T8, A: Die Musik der Folge. Weltmusik aus, Stück laden; gestartet wird
	# erst, wenn das erste Bild steht (`_start_music`). Galerie: an der Stelle,
	# an der dieses Bild bei normaler Dauer beginnt.
	_music_offset = Story.music_offset(sequence, only + 1) if only >= 0 else 0.0
	Music.story_begin(self, sequence)
	if only >= 0:
		_frames = [_frames[only]] if only < _frames.size() else []
	if _own_scene:
		var bg := UiKit.menu_background()   # Papier unter dem ersten Bild, nie Schwarz
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)

	_stage = Control.new()
	_stage.name = "Stage"
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_stage.gui_input.connect(_on_input)
	add_child(_stage)

	_counter = Label.new()
	_counter.name = "Counter"
	_counter.anchor_right = 0.0
	_counter.offset_left = 28
	_counter.offset_top = 56
	_counter.add_theme_font_size_override("font_size", 20)
	_counter.add_theme_color_override("font_color", Color(UiKit.COLOR_PAPER, 0.85))
	_counter.add_theme_color_override("font_outline_color", Color(UiKit.COLOR_INK, 0.7))
	_counter.add_theme_constant_override("outline_size", 6)
	_counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_counter)

	# „Überspringen“: klein, Papierpille mit Tintenschrift, lesbar auf hellem und
	# dunklem Bild; oben rechts in der Safe Area (unten steht oft Inky).
	_skip = Button.new()
	_skip.name = "Skip"
	_skip.text = Lang.t("BTN_SKIP")
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.add_theme_font_size_override("font_size", 22)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_skip.add_theme_color_override(c, UiKit.COLOR_INK)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiKit.COLOR_PAPER, 0.88)
	sb.set_corner_radius_all(26)
	sb.border_color = Color(UiKit.COLOR_INK, 0.55)
	sb.set_border_width_all(2)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	for state in ["normal", "hover", "pressed", "focus"]:
		_skip.add_theme_stylebox_override(state, sb)
	_skip.custom_minimum_size = Vector2(190, 56)
	_skip.anchor_left = 1.0
	_skip.anchor_right = 1.0
	_skip.offset_left = -218
	_skip.offset_right = -28
	_skip.offset_top = 48
	_skip.offset_bottom = 104
	_skip.pressed.connect(_finish)
	add_child(_skip)
	SafeArea.watch(self, func() -> void:
		SafeArea.fit([_skip, _counter],
			SafeArea.push(SafeArea.view_of(self), Vector4(26, 0, 28, 28))))

	if not _own_scene:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.4)
	advance()

func _process(delta: float) -> void:
	if not _suspended:
		_clock += delta

func _exit_tree() -> void:
	Music.story_end(self)   # fällt die Folge anders aus dem Baum: Musik nicht hängen lassen

func _notification(what: int) -> void:
	# Handy: App-Lebenszyklus. Am PC pausiert ein Fokusverlust das Video nicht
	# (andere Fenster davor sind kein „Hintergrund“, und Tests laufen im Fenster).
	var lost := what == NOTIFICATION_APPLICATION_PAUSED \
		or (what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and OS.has_feature("mobile"))
	var back := what == NOTIFICATION_APPLICATION_RESUMED \
		or (what == NOTIFICATION_WM_WINDOW_FOCUS_IN and OS.has_feature("mobile"))
	if lost:
		_suspend(true)
	elif back and is_inside_tree():
		# Zwei Bilder warten, bis die Zeitschritte wieder normal sind.
		await get_tree().process_frame
		await get_tree().process_frame
		_suspend(false)

## App im Hintergrund: Video anhalten (das Standbild bleibt stehen), danach
## weiterlaufen lassen.
func _suspend(on: bool) -> void:
	_suspended = on
	for s: Slot in [_cur, _next]:
		if s != null and is_instance_valid(s):
			s.suspend(on)

func _on_input(event: InputEvent) -> void:
	var tap := false
	if event is InputEventScreenTouch:
		tap = not (event as InputEventScreenTouch).pressed
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		tap = not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	if tap:
		tap_screen()

## Ein Tipp aufs Bild: nichts in der ersten Sekunde und kurz nach einem Tipp;
## sonst im laufenden Einmal-Video ans Ende springen, sonst weiter.
func tap_screen() -> void:
	if _busy or _finishing or _cur == null:
		return
	if _clock - _shown_at < MIN_DWELL or _clock - _last_tap < TAP_GAP:
		return
	_last_tap = _clock
	if _cur.can_jump():
		_cur.jump_to_end()
	elif _cur.jumping:
		return
	else:
		advance()

## Nächstes Bild, mit weicher Überblendung. Nach dem letzten endet die Folge.
func advance() -> void:
	if _busy or _finishing:
		return
	if index + 1 >= _frames.size():
		_finish()
		return
	_busy = true
	index += 1
	_prepare_token += 1
	var slot := _next
	if slot == null or slot.get_index_in_sequence() != index:
		if slot != null:
			slot.release()
		slot = _make_slot(index)
	_next = null
	if slot.get_parent() == null:
		_stage.add_child(slot)
	slot.modulate.a = 0.0
	slot.request()
	if not _music_started:
		slot.picture_shown.connect(_start_music.bind(slot), CONNECT_ONE_SHOT)
	var waited := 0.0
	while not slot.loaded() and waited < LOAD_LIMIT:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		waited += get_process_delta_time()
	slot.begin()
	waited = 0.0
	while not slot.picture_ready and waited < LOAD_LIMIT + 0.5:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		waited += get_process_delta_time()
	if not slot.picture_ready:
		slot.fail()
	var old := _cur
	_cur = slot
	_shown_at = _clock
	_counter.text = "%d / %d" % [index + 1, _frames.size()] if _frames.size() > 1 else ""
	var tw := create_tween()
	tw.tween_property(slot, "modulate:a", 1.0, FADE if old != null or not _own_scene else 0.4)
	await tw.finished
	if old != null and is_instance_valid(old):
		old.release()
	_busy = false
	_prepare_next(_prepare_token)

## Das erste Bild steht: jetzt (und nur einmal) startet die Musik der Folge.
func _start_music(slot: Slot) -> void:
	if _music_started:
		return
	_music_started = true
	var t_pic := Time.get_ticks_usec()
	var pos := slot.video_position()
	Music.story_start(self, _music_offset + pos)
	music_log = {"picture_us": t_pic, "music_us": Time.get_ticks_usec(), "video_pos": pos,
		"offset": _music_offset}

func _make_slot(i: int) -> Slot:
	var slot := Slot.new()
	slot.frame = _frames[i]
	slot.number = int(_frames[i].get("number", i + 1))
	slot.seq_index = i
	slot.reduced = _reduced
	slot.set_anchors_preset(Control.PRESET_FULL_RECT)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return slot

## Lädt das nächste Bild vor (Standbild, Rand, Videodatei), kurz nachdem das
## aktuelle steht. Der Player des nächsten startet erst beim Übergang.
func _prepare_next(token: int) -> void:
	if index + 1 >= _frames.size():
		return
	await get_tree().create_timer(0.6).timeout
	if token != _prepare_token or not is_inside_tree() or _next != null or _finishing:
		return
	var nxt := _make_slot(index + 1)
	_next = nxt
	_stage.add_child(nxt)
	nxt.modulate.a = 0.0
	nxt.request()   # lädt in Hintergrundthreads
	var waited := 0.0
	while not nxt.loaded() and waited < 5.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		if token != _prepare_token or not is_inside_tree() or _finishing or _next != nxt:
			return
	nxt.prepare()

func is_placeholder() -> bool:
	return _cur != null and _cur.is_placeholder()

## Das Bild, das gerade steht.
func current_slot() -> Slot:
	return _cur

func _finish() -> void:
	if _finishing or is_queued_for_deletion():
		return
	_finishing = true
	Music.story_end(self)   # in 1,5 s aus, dann kommt die Weltmusik zurück
	if only < 0:
		Story.mark_seen(sequence)
	var tw := create_tween()
	if _own_scene:
		tw.tween_property(_stage, "modulate:a", 0.0, 0.4)
		tw.parallel().tween_property(_counter, "modulate:a", 0.0, 0.4)
		tw.parallel().tween_property(_skip, "modulate:a", 0.0, 0.4)
	else:
		tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func() -> void:
		for s: Slot in [_cur, _next]:
			if s != null and is_instance_valid(s):
				s.release()
		finished.emit()
		queue_free())

# ------------------------------------------------------------------ Slot

## Ein Bild: Rand (weichgezeichnetes Standbild), Standbild, Video, Endbild.
class Slot:
	extends Control
	## Das Bild steht (erstes Videobild da, oder Standbild): Startschuss der Musik.
	signal picture_shown
	const BLUR_W := 54
	var frame: Dictionary = {}
	var number := 0
	var seq_index := 0
	var reduced := false
	## Das Bild steht (erstes Videobild da, oder Standbild).
	var picture_ready := false
	var video_ok := false
	var held := false         ## Einmal-Video steht am Ende
	var jumping := false
	var failed := false
	var _prepared := false
	var _requested := false
	var _paths: Dictionary = {}
	var prepare_ms := 0.0
	var _begun := false
	var _bg: TextureRect
	var _poster: TextureRect
	var _end: TextureRect
	var _sheet: Control
	var _player: VideoStreamPlayer
	var _stream: VideoStream
	var _waited := 0.0
	var _stall := 0.0
	var _last_pos := -1.0
	var _paused := false

	func get_index_in_sequence() -> int:
		return seq_index

	func is_einmal() -> bool:
		return str(frame.get("art", "schleife")) == "einmal"

	func is_placeholder() -> bool:
		return _sheet != null

	## Wo das Video steht (Sekunden), 0 ohne Video.
	func video_position() -> float:
		return _player.stream_position if has_video() else 0.0

	func has_video() -> bool:
		return video_ok and _player != null and is_instance_valid(_player)

	func can_jump() -> bool:
		return is_einmal() and has_video() and not held and not jumping

	## Dateien dieses Bildes: [Schlüssel, Pfad]. Rand (`NN_rand.png`, 54×94,
	## vorberechnet), Standbild, Endbild (nur Einmal-Videos), Video.
	func _wanted() -> Array:
		var out: Array = []
		var path := str(frame.get("image", ""))
		if path != "":
			out.append(["rim", path.get_basename() + "_rand.png"])
			out.append(["poster", path])
		var e := str(frame.get("end", ""))
		if e != "":
			out.append(["end", e])
		var v := str(frame.get("video", ""))
		if not reduced and v != "":
			out.append(["video", v])
		return out

	## Lädt die Dateien in Hintergrundthreads an; blockiert nicht.
	func request() -> void:
		if _requested:
			return
		_requested = true
		for w: Array in _wanted():
			var p: String = w[1]
			if ResourceLoader.exists(p):
				_paths[w[0]] = p
				ResourceLoader.load_threaded_request(p)

	## Alle angeforderten Dateien sind fertig (oder fehlgeschlagen).
	func loaded() -> bool:
		for k: String in _paths:
			if ResourceLoader.load_threaded_get_status(_paths[k]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return false
		return true

	func _got(key: String) -> Resource:
		if not _paths.has(key):
			return null
		return ResourceLoader.load_threaded_get(_paths[key])

	## Knoten aufbauen. Ist alles geladen, kostet das kaum Zeit (nur Textur-Upload).
	func prepare() -> void:
		if _prepared:
			return
		_prepared = true
		request()
		var t_us := Time.get_ticks_usec()
		var tex := _got("poster") as Texture2D
		var rim := _got("rim") as Texture2D
		if rim == null and tex != null:
			rim = blurred(tex)   # Notlösung, falls die vorberechnete Datei fehlt
		_bg = TextureRect.new()
		_bg.name = "Rand"
		_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_bg)
		_poster = _picture_rect("Standbild")
		_end = _picture_rect("Ende")
		_end.visible = false
		if tex != null:
			_bg.texture = rim
			_poster.texture = tex
		else:
			_bg.texture = null
			var paper := ColorRect.new()
			paper.color = UiKit.COLOR_PAPER
			paper.set_anchors_preset(Control.PRESET_FULL_RECT)
			paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(paper)
			move_child(paper, 0)
		_stream = _got("video") as VideoStream
		if tex == null and _stream == null:
			_sheet = Placeholder.new()
			(_sheet as Placeholder).number = number
			_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
			_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(_sheet)
		_layout()
		resized.connect(_layout)
		prepare_ms = (Time.get_ticks_usec() - t_us) / 1000.0
		StorySequence.prepare_log.append([str(frame.get("image", "")).get_base_dir().get_file(), number, prepare_ms])

	func _picture_rect(nm: String) -> TextureRect:
		var r := TextureRect.new()
		r.name = nm
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		return r

	## 900×1560, zentriert, so groß wie möglich ohne Beschnitt.
	func image_rect() -> Rect2:
		var k := minf(size.x / Story.IMAGE_SIZE.x, size.y / Story.IMAGE_SIZE.y)
		var s := Story.IMAGE_SIZE * k
		return Rect2(((size - s) * 0.5).round(), s.round())

	func _layout() -> void:
		var r := image_rect()
		# Wo der Rand sichtbar ist, läuft das Bild über FEATHER Szenenpixel weich aus.
		var f := Vector2(
			FEATHER / r.size.x if r.position.x >= RIM_MIN else 0.0,
			FEATHER / r.size.y if r.position.y >= RIM_MIN else 0.0)
		for c: Control in [_poster, _end, _player]:
			if c != null and is_instance_valid(c):
				c.position = r.position
				c.size = r.size
				var m := c.material as ShaderMaterial
				if f == Vector2.ZERO:
					c.material = null
				else:
					if m == null:
						m = ShaderMaterial.new()
						m.shader = _feather_shader()
						c.material = m
					m.set_shader_parameter("feather", f)

	static var _shader: Shader
	static func _feather_shader() -> Shader:
		if _shader == null:
			_shader = Shader.new()
			_shader.code = """shader_type canvas_item;
uniform vec2 feather = vec2(0.0);
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float ax = feather.x > 0.0 ? smoothstep(0.0, feather.x, min(UV.x, 1.0 - UV.x)) : 1.0;
	float ay = feather.y > 0.0 ? smoothstep(0.0, feather.y, min(UV.y, 1.0 - UV.y)) : 1.0;
	c.a *= ax * ay;
	COLOR = c;
}
"""
		return _shader

	## Videobild starten. Bei Standbild-Folgen ist das Bild sofort da.
	func begin() -> void:
		if _begun:
			return
		_begun = true
		prepare()
		if _stream == null:
			picture_ready = true
			held = is_einmal()
			picture_shown.emit()
			return
		_player = VideoStreamPlayer.new()
		_player.name = "Video"
		_player.stream = _stream
		_player.expand = true
		_player.loop = not is_einmal()
		_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_player.finished.connect(_on_finished)
		add_child(_player)
		_layout()
		_player.play()
		_player.paused = _paused
		set_process(true)

	func _process(delta: float) -> void:
		if _player == null or not is_instance_valid(_player) or _paused:
			return
		if not video_ok:
			_waited += delta
			var tex := _player.get_video_texture()
			if tex != null and tex.get_width() > 0 and _player.is_playing():
				video_ok = true
				picture_ready = true
				_poster.visible = false
				picture_shown.emit()
			elif _waited > LOAD_LIMIT:
				fail()
			return
		if held or jumping:
			return
		var pos := _player.stream_position
		if absf(pos - _last_pos) < 0.0005:
			_stall += delta
			if _stall > STALL_LIMIT:
				fail()
		else:
			_stall = 0.0
		_last_pos = pos

	## Video fehlt, startet nicht oder steht: Standbild.
	func fail() -> void:
		failed = true
		_drop_player()
		video_ok = false
		picture_ready = true
		_poster.visible = true
		_end.visible = false
		held = is_einmal()
		picture_shown.emit()

	func _drop_player() -> void:
		if _player != null and is_instance_valid(_player):
			_player.stop()
			_player.queue_free()
		_player = null

	## Einmal-Video am Ende: letztes Bild festhalten und den Player freigeben.
	func _on_finished() -> void:
		if not is_einmal() or held:
			return
		var kept: Texture2D = null
		var tex := _player.get_video_texture() if _player != null else null
		if tex != null and tex.get_width() > 0:
			var img := tex.get_image()
			if img != null and not img.is_empty():
				kept = ImageTexture.create_from_image(img)
		if kept == null:
			kept = _end_texture()
		_end.texture = kept
		_end.modulate.a = 1.0
		_end.visible = true
		held = true
		_drop_player()

	func _end_texture() -> Texture2D:
		var t := _got("end") as Texture2D
		return t if t != null else _poster.texture

	## Tipp im laufenden Einmal-Video: weich ans echte letzte Bild.
	func jump_to_end() -> void:
		if not can_jump():
			return
		jumping = true
		_end.texture = _end_texture()
		_end.modulate.a = 0.0
		_end.visible = true
		var tw := create_tween()
		tw.tween_property(_end, "modulate:a", 1.0, END_JUMP)
		tw.tween_callback(func() -> void:
			held = true
			jumping = false
			_drop_player())

	func suspend(on: bool) -> void:
		_paused = on
		if _player != null and is_instance_valid(_player):
			_player.paused = on

	func release() -> void:
		set_process(false)
		_drop_player()
		queue_free()

	# --- Rand: stark weichgezeichnetes Standbild, einmal je Bild berechnet
	static func blurred(tex: Texture2D) -> Texture2D:
		var img := tex.get_image()
		if img == null or img.is_empty():
			return null
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGB8)
		img.resize(160, 277, Image.INTERPOLATE_BILINEAR)
		img.resize(BLUR_W, 94, Image.INTERPOLATE_BILINEAR)
		for pass_i in 3:
			img = _box_blur(img, true)
			img = _box_blur(img, false)
		return ImageTexture.create_from_image(img)

	static func _box_blur(src: Image, horizontal: bool) -> Image:
		var w := src.get_width()
		var h := src.get_height()
		var dst := Image.create(w, h, false, Image.FORMAT_RGB8)
		for y in h:
			for x in w:
				var c := Color(0, 0, 0)
				for k in range(-2, 3):
					var px := clampi(x + (k if horizontal else 0), 0, w - 1)
					var py := clampi(y + (0 if horizontal else k), 0, h - 1)
					c += src.get_pixel(px, py)
				dst.set_pixel(x, y, c / 5.0)
		return dst

## Platzhalter für ein Bild, das ganz fehlt (Lauf T6, B6): ein leeres Blatt
## im Seitenverhältnis 900×1560, mittig, mit der Nummer des Bildes. Kein
## Motiv, keine Beschreibung.
class Placeholder:
	extends Control
	var number := 0
	func sheet_rect() -> Rect2:
		var ratio := Story.IMAGE_SIZE.x / Story.IMAGE_SIZE.y
		var h := size.y
		var w := h * ratio
		if w > size.x:
			w = size.x
			h = w / ratio
		return Rect2((size - Vector2(w, h)) * 0.5, Vector2(w, h))
	func _draw() -> void:
		var r := sheet_rect()
		draw_rect(r, Color(0.99, 0.985, 0.965))
		draw_rect(r, Color(UiKit.COLOR_INK, 0.35), false, 2.0)
		var font := ThemeDB.fallback_font
		var fs := int(clampf(r.size.x * 0.16, 28.0, 96.0))
		var text := str(number)
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(r.get_center().x - tw * 0.5, r.get_center().y + fs * 0.35), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(UiKit.COLOR_INK, 0.45))
