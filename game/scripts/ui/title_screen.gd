class_name TitleScreen
extends Control

## Titelbildschirm "Die Skizze" (Lauf N1, Teil 4).
##
## Eine kurze Szene als Video (Theora, 720x1320, 30 fps; sicherer Bereich 540x960) mit der Titelmusik:
##   erster Titel der Sitzung  Intro (titel_intro.ogv) und Musik ab 0 zugleich,
##                             danach die Schleife (titel_schleife.ogv, 8 s)
##   später in der Sitzung     sofort die Schleife ab Bild 0, Musik ab 34,2 s
##   Antippen im Intro         Sprung in die Schleife mit 0,4 s Blende
##   Antippen in der Schleife  weiter wie "Spielen" (Tintenschleier, Musik 0,8 s aus)
## Die Musik (titel.ogg, 42,2 s, Schleife ab 34,2 s) läuft über `Music`
## (story_begin/start/end, wie die Bildfolgen). Bild und Ton werden aktiv im
## Takt gehalten: Musikzeit t >= 26,2 s gehört zum Schleifenbild (t - 26,2) mod 8.
## "Bewegung reduzieren": Standbild statt Video, Text ohne Einblenden und Atmen.

const SCENE := "res://scenes/ui/title_screen.tscn"
const DIR := "res://textures/titel/"
const INTRO := DIR + "titel_intro.ogv"
const LOOP := DIR + "titel_schleife.ogv"
const STILL := DIR + "titel_standbild.webp"
const MUSIC_NAME := "titel"
const FONT_PATH := "res://fonts/ReenieBeanie-Regular.ttf"
const FONT_FALLBACK := "res://fonts/Chewy-Regular.ttf"

const EDGE := Color("7d849c")
const TEXT_COLOR := Color("ececf0")
## Lauf N6: Leinwand 720x1320 mit dem sicheren Bereich 540x960 bei (90, 180).
## Alles Wichtige liegt im sicheren Bereich, der Rand ist nur Papier und darf beschnitten werden.
const VIDEO := Vector2(720, 1320)
const SAFE := Rect2(90, 180, 540, 960)

const LOOP_AT := 26.2           ## Musikzeit, ab der die Schleife läuft
const LOOP_LEN := 8.0
const LOOP_MUSIC := 34.2        ## Beginn der Musikschleife = Schleifenbild 0
const BLEND := 0.4              ## Sprung Intro -> Schleife
const TEXT_FADE := 0.8
const TEXT_MIN := 0.5
const TEXT_MAX := 0.75
const TEXT_PERIOD := 4.0
const TEXT_SIZE := 0.07         ## Schrifthöhe in Anteilen der Breite des sicheren Bereichs (Reenie Beanie, dünn)
const TEXT_SIZE_FALLBACK := 0.06  ## nur die Ersatzschrift (Chewy) ist dicker und kleiner gesetzt
const TEXT_Y := 0.935           ## Mitte des Textes in Anteilen der Höhe des sicheren Bereichs
const LEAVE_FADE := 0.8
const PREWARM := 1.2            ## so früh vor dem Ende wartet die Schleife angehalten
const FIRST_FRAME_LIMIT := 4.0
const TAP_GUARD := 0.3          ## nach dem Sprung in die Schleife kein Start

enum State { INTRO, LOOP }

## Nur einmal pro App-Start: Danach beginnt der Titel sofort in der Schleife.
static var intro_played := false

var state := State.INTRO
var reduce_motion := false
var loop_started_at := -1.0     ## Uhr (s) seit _ready, als die Schleife begann
var clock := 0.0
var leaving := false
var video_failed := false
## Messprotokoll: größte Abweichung Musik <-> Bild je Zustand, Zahl der Nachführungen.
var max_drift := {"intro": 0.0, "loop": 0.0}
var reseeks := 0
var music_started := false
var track_enabled := true       ## Tests: false = natürliche Abweichung messen
var _wraps := 0                 ## wie oft die Musik an ihr Ende kam (Rücksprung auf 34,2 s)
var _last_mt := -1.0

var clip: Control
var still: TextureRect
var intro_player: VideoStreamPlayer
var loop_player: VideoStreamPlayer
var label: Label
var gear: UiKit.IconButton

var _intro_ok := false
var _loop_ok := false
var _loop_armed := false        ## Schleife angelegt und angehalten (vorgewärmt)
var _takt := FilmTakt.new()     ## Lauf N19: führt den laufenden Film im Bildtakt an der Musik entlang
var _wait := 0.0
var _jump_tween: Tween
var _guard_until := 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	reduce_motion = bool(GameState.setting("reduce_motion"))
	_build()
	_layout()
	SafeArea.watch(self, _layout)
	resized.connect(_layout)
	Music.story_begin(self, MUSIC_NAME)
	var fresh := not intro_played
	intro_played = true
	if reduce_motion:
		_enter_loop_still()
	elif fresh:
		_start_intro()
	else:
		_start_loop(0.0)

func _exit_tree() -> void:
	Music.story_end(self)

# ------------------------------------------------------------------ Aufbau

func _build() -> void:
	var back := ColorRect.new()
	back.color = EDGE
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	clip = Control.new()
	clip.name = "Clip"
	clip.clip_contents = true
	clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(clip)
	still = TextureRect.new()
	still.name = "Still"
	still.texture = load(STILL) as Texture2D
	still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	still.stretch_mode = TextureRect.STRETCH_SCALE
	still.mouse_filter = Control.MOUSE_FILTER_IGNORE
	still.visible = false
	clip.add_child(still)

	label = Label.new()
	label.name = "Hint"
	label.text = Lang.t("TITLE_HINT")
	label.add_theme_font_override("font", _font())
	label.add_theme_color_override("font_color", TEXT_COLOR)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.modulate.a = 0.0
	add_child(label)

	gear = UiKit.IconButton.new("settings", 84.0)
	gear.name = "Gear"
	gear.halo = false
	gear.focus_mode = Control.FOCUS_NONE
	gear.pressed.connect(_on_settings)
	gear.modulate.a = 0.0
	gear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gear)

## Gibt es die Schrift des Titels (Reenie Beanie, Lauf N2 in game/fonts/)?
static func has_title_font() -> bool:
	return ResourceLoader.exists(FONT_PATH)

static func _font() -> Font:
	if has_title_font():
		return load(FONT_PATH) as Font
	return load(FONT_FALLBACK) as Font

func _make_player(path: String, loop: bool) -> VideoStreamPlayer:
	var p := VideoStreamPlayer.new()
	p.stream = load(path) as VideoStream
	p.expand = true
	p.loop = loop
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.name = "Loop" if loop else "Intro"
	return p

## Maßstab so, dass der sichere Bereich (540x960) ganz in den Bildschirm passt.
static func fit_scale(view: Vector2) -> float:
	return minf(view.x / SAFE.size.x, view.y / SAFE.size.y)

## Das ganze Video mit diesem Maßstab, mittig. Der Rand füllt den Rest des Bildschirms.
func video_rect(view: Vector2) -> Rect2:
	var s := VIDEO * fit_scale(view)
	return Rect2((view - s) * 0.5, s)

## Wo der sichere Bereich auf dem Bildschirm liegt (Bildschirmpixel).
func safe_rect(view: Vector2) -> Rect2:
	var r := video_rect(view)
	var k := fit_scale(view)
	return Rect2(r.position + SAFE.position * k, SAFE.size * k)

func _layout() -> void:
	var view := size
	if view.x <= 0.0:
		return
	var r := video_rect(view)
	for c: Control in [still, intro_player, loop_player]:
		if c != null:
			c.position = r.position
			c.size = r.size
	# Text: Mitte bei 93,5 % der Höhe des sicheren Bereichs, 7 % seiner Breite;
	# liegt das außerhalb der Safe Area des Geräts, rückt er nach oben.
	var sr := safe_rect(view)
	var fs := roundi(sr.size.x * (TEXT_SIZE if has_title_font() else TEXT_SIZE_FALLBACK))
	var font := label.get_theme_font("font")
	while fs > 12 and font.get_string_size(Lang.t("TITLE_HINT"), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > view.x * 0.92:
		fs -= 1
	label.add_theme_font_size_override("font_size", fs)
	var ls := font.get_string_size(Lang.t("TITLE_HINT"), HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var h := font.get_height(fs)
	var safe := SafeArea.insets(view)
	var cy := minf(sr.position.y + sr.size.y * TEXT_Y, view.y - safe.y - h * 0.5 - 4.0)
	label.size = Vector2(ls.x + 8.0, h)
	label.position = Vector2(sr.position.x + (sr.size.x - label.size.x) * 0.5, cy - h * 0.5)
	# Zahnrad oben rechts, im sicheren Bereich
	var margin := 24.0
	gear.size = gear.custom_minimum_size
	gear.position = Vector2(view.x - gear.size.x - maxf(margin, safe.w + 16.0),
		maxf(margin, safe.x + 16.0))

# ------------------------------------------------------------------ Start

func _start_intro() -> void:
	intro_player = _make_player(INTRO, false)
	clip.add_child(intro_player)
	_layout()
	intro_player.play()
	state = State.INTRO

func _start_loop(pos: float) -> void:
	still.visible = true
	loop_player = _make_player(LOOP, true)
	clip.add_child(loop_player)
	_layout()
	loop_player.play()
	if pos > 0.0:
		loop_player.stream_position = pos
	state = State.LOOP
	loop_started_at = clock
	_loop_armed = false

## "Bewegung reduzieren": Standbild, Musik ab dem Schleifenbeginn.
func _enter_loop_still() -> void:
	still.visible = true
	state = State.LOOP
	loop_started_at = clock
	_start_music(LOOP_MUSIC)

func _start_music(at: float) -> void:
	if music_started:
		return
	music_started = true
	Music.story_start(self, at)

# ------------------------------------------------------------------ Ablauf

func _process(delta: float) -> void:
	clock += delta
	_update_text()
	if leaving:
		return
	if reduce_motion:
		return
	if state == State.INTRO:
		_process_intro(delta)
	else:
		_process_loop(delta)

## Musikzeit; zählt Rücksprünge der Musikschleife mit.
func _music_time() -> float:
	var mt := Music.story_time()
	if mt < 0.0:
		return mt
	if _last_mt >= 0.0 and mt < _last_mt - 4.0:
		_wraps += 1
	_last_mt = mt
	return mt

## Musikzeit ohne Rücksprung (Tests): Sekunden seit Beginn der Schleife (Musik 26,2 s), -1 ohne Musik.
func loop_elapsed_music() -> float:
	var mt := Music.story_time()
	if mt < 0.0 or _last_mt < 0.0:
		return -1.0
	return mt + float(_wraps) * LOOP_LEN - LOOP_AT

static func _ready_frame(p: VideoStreamPlayer) -> bool:
	if p == null or not p.is_playing():
		return false
	var tex := p.get_video_texture()
	return tex != null and tex.get_width() > 0 and p.stream_position > 0.0

func _process_intro(delta: float) -> void:
	if not _intro_ok:
		_wait += delta
		if _ready_frame(intro_player):
			_intro_ok = true
			_takt.beginnen(intro_player.stream_position)
			_takt.laenge = intro_player.get_stream_length()
			_start_music(maxf(0.0, intro_player.stream_position))
		elif _wait > FIRST_FRAME_LIMIT:
			_fail_video()
		return
	var mt := _music_time()
	if mt < 0.0:
		return
	_track(intro_player, mt, "intro", delta)
	# Schleife vorwärmen, solange das Intro ausläuft
	if not _loop_armed and mt >= LOOP_AT - PREWARM:
		loop_player = _make_player(LOOP, true)
		clip.add_child(loop_player)
		clip.move_child(loop_player, intro_player.get_index())
		_layout()
		loop_player.play()
		loop_player.paused = true
		_loop_armed = true
		still.visible = true   # liegt unter beiden Filmen: kein leeres Bild beim Wechsel (Lauf N18)
	if mt >= LOOP_AT:
		_switch_to_loop(0.0)

func _process_loop(_delta: float) -> void:
	if not _loop_ok:
		_wait += _delta
		if _ready_frame(loop_player):
			_loop_ok = true
			_takt_schleife(loop_player.stream_position)
			still.visible = false
			_start_music(LOOP_MUSIC)
		elif _wait > FIRST_FRAME_LIMIT:
			_fail_video()
		return
	var mt := _music_time()
	if mt < 0.0 or mt < LOOP_AT - 0.5:
		_takt.schritt(loop_player, _delta)   # Musik noch nicht dort (oder keine): der Film läuft nach der Uhr
		return
	var expect := fposmod(mt - LOOP_AT, LOOP_LEN)
	_track(loop_player, expect, "loop", _delta)

func _takt_schleife(ab: float) -> void:
	_takt.laenge = LOOP_LEN
	_takt.schleife = true
	_takt.beginnen(ab)

## Hält Bild und Ton im Takt (Lauf N19: FilmTakt führt den Film sanft, Bild für Bild, an der Musik entlang;
## im Film gesprungen wird nur noch bei großer Abweichung, das kostete jedes Mal einen Hänger).
func _track(p: VideoStreamPlayer, expect: float, kind: String, delta: float) -> void:
	if p == null or not p.is_playing():
		return
	var diff := p.stream_position - expect
	if kind == "loop":
		diff = fposmod(diff + LOOP_LEN * 0.5, LOOP_LEN) - LOOP_LEN * 0.5
	max_drift[kind] = maxf(float(max_drift[kind]), absf(diff))
	_takt.schritt(p, delta, expect if track_enabled else -1.0)
	reseeks = _takt.spruenge

## Das Video fehlt oder startet nicht: Standbild, Musik trotzdem.
func _fail_video() -> void:
	video_failed = true
	for p in [intro_player, loop_player]:
		if p != null:
			p.stop()
			p.queue_free()
	intro_player = null
	loop_player = null
	_enter_loop_still()

## Intro -> Schleife. `blend` > 0: weiche Blende (Antippen), sonst harter Schnitt
## bei Musikzeit 26,2 s (gleiches Bild: das Intro endet in der Schleife).
func _switch_to_loop(blend: float) -> void:
	if state == State.LOOP:
		return
	state = State.LOOP
	loop_started_at = clock
	_guard_until = clock + TAP_GUARD
	_loop_ok = true
	_intro_ok = false
	if loop_player == null:
		loop_player = _make_player(LOOP, true)
		clip.add_child(loop_player)
		clip.move_child(loop_player, intro_player.get_index())
		_layout()
		loop_player.play()
	elif _loop_armed:
		loop_player.paused = false
	_loop_armed = false
	if blend > 0.0:
		# Musik: Schleifenbeginn, aus Stille eingeblendet (noch nicht gestartet: gleich dort)
		if music_started:
			Music.story_seek(self, LOOP_MUSIC, blend)
		else:
			_start_music(LOOP_MUSIC)
		intro_player.modulate.a = 1.0
		_jump_tween = create_tween()
		_jump_tween.tween_property(intro_player, "modulate:a", 0.0, blend)
		_jump_tween.tween_callback(_drop_intro)
	else:
		_drop_intro()
	_takt_schleife(0.0)

func _drop_intro() -> void:
	if intro_player != null:
		intro_player.paused = true   # nicht stop(): das spult zurück und kostet Zeit
		intro_player.queue_free()
		intro_player = null

# ------------------------------------------------------------------ Text, Eingabe

func _update_text() -> void:
	var a := 0.0
	var fade_start := loop_started_at
	if state == State.LOOP and fade_start >= 0.0 and (_loop_ok or reduce_motion):
		var since := clock - fade_start
		if reduce_motion:
			a = 0.65
		else:
			var breath := lerpf(TEXT_MIN, TEXT_MAX, 0.5 - 0.5 * cos(TAU * since / TEXT_PERIOD))
			a = breath * clampf(since / TEXT_FADE, 0.0, 1.0)
	label.modulate.a = a
	gear.modulate.a = clampf(a / TEXT_MIN, 0.0, 1.0) if a > 0.0 else 0.0
	gear.mouse_filter = Control.MOUSE_FILTER_STOP if gear.modulate.a > 0.5 and not leaving \
			else Control.MOUSE_FILTER_IGNORE

func _gui_input(event: InputEvent) -> void:
	var down := false
	if event is InputEventScreenTouch:
		down = (event as InputEventScreenTouch).pressed
	elif event is InputEventMouseButton:
		down = (event as InputEventMouseButton).pressed
	if down:
		accept_event()
		tap()

## Ein Antippen irgendwo (außer dem Zahnrad).
func tap() -> void:
	if leaving:
		return
	if state == State.INTRO and not reduce_motion:
		if intro_player == null:
			return
		_switch_to_loop(BLEND)
		return
	if clock < _guard_until:
		return
	_on_play()

func _on_play() -> void:
	if leaving:
		return
	leaving = true
	SoundBank.play("ui_tap")
	Music.story_end(self, LEAVE_FADE)
	# Beim ersten Start erzählt die Bildfolge "intro", wer Inky ist.
	if Story.seen("intro"):
		SceneFade.change_scene(WorldMap.SCENE)
	else:
		StorySequence.pending = "intro"
		StorySequence.next_scene = WorldMap.SCENE
		SceneFade.change_scene("res://scenes/ui/story_sequence.tscn")

func _on_settings() -> void:
	if leaving:
		return
	leaving = true
	SoundBank.play("ui_tap")
	Music.story_end(self, LEAVE_FADE)
	SettingsMenu.return_scene = SCENE
	SceneFade.change_scene("res://scenes/ui/settings_menu.tscn")

## Für Tests: Zeit des Videobilds (Intro oder Schleife), -1 ohne Video.
func video_time() -> float:
	var p := intro_player if state == State.INTRO else loop_player
	return p.stream_position if p != null and p.is_playing() else -1.0

## Für Tests: nimmt das Zahnrad gerade Taps an?
func tappable_gear() -> bool:
	return gear.mouse_filter == Control.MOUSE_FILTER_STOP
