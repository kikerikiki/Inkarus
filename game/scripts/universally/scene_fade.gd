extends CanvasLayer

## Autoload "SceneFade": Szenenwechsel ohne schwarzes Bild (Lauf T7, B5).
##
## Ein Tintenfleck in der Farbe der Welt, in die man geht (WorldInk), wächst vom
## Berührpunkt aus über das Bild, die neue Szene wird dahinter gewechselt, und
## der Fleck zieht sich zurück: zusammen etwa 0,5 s ohne Ladezeit. Die Szene
## und ihre schweren Ressourcen laden im Hintergrund (`ResourceLoader.
## load_threaded_*`), solange der Fleck wächst. Braucht das Laden länger als
## 0,25 s, zeigt der Ladebildschirm Papier in der Farbe der Welt, Inky, der
## klein läuft, und Tintentropfen als Fortschritt; einmal gezeigt, steht er
## mindestens 0,4 s. Schlägt das Laden fehl, lädt `change_scene_to_file` wie
## zuvor. Eingaben frisst das Overlay, bis der Wechsel fertig ist: Ein
## Doppel-Tipp stapelt keinen zweiten Wechsel.
##
## „Bewegung reduzieren“: statt des Flecks eine einfache Überblendung in
## derselben Farbe, kürzer.

const COVER_TIME := 0.24
const REVEAL_TIME := 0.26
const REDUCED_OUT := 0.12
const REDUCED_IN := 0.16
## Dauert das Laden länger, kommt der Ladebildschirm.
const LOAD_AFTER := 0.25
## Einmal gezeigt, steht er mindestens so lange.
const LOAD_MIN := 0.4
const LOAD_FADE := 0.16
const SHADER := preload("res://shaders/scene_ink.gdshader")
## Auf dem Handy: Rückkehr aus dem Hintergrund, Schleier in Papierfarbe.
const RESUME_FADE := 0.28

var _block: Control
var _rect: ColorRect
var _mat: ShaderMaterial
var _loading: LoadingScreen
var _busy := false
## Letzter Berührpunkt (0..1 im Bild): von dort breitet sich die Tinte aus.
var _origin := Vector2(0.5, 0.62)
var _seed := 1.0
## Zählt Wechsel und Ladebildschirme (Tests).
var changes := 0
var loadings := 0
var last_loading_seconds := 0.0
var last_world := 0
## Nur für Tests: so lange tut der Lader künstlich, als dauere das Laden.
var test_delay := 0.0
var _resume: Tween
## Lauf N14: Wechsel aus Schwarz (Abspann -> Weltkarte): kein Fleck, kein Ladebild, die neue Szene blendet in `_black_in` s auf.
var _from_black := false
var _black_in := 0.8
## Die vorgeladenen Beigaben der neuen Szene: Sie bleiben bis zum nächsten
## Wechsel gehalten, damit `load()` sie aus dem Zwischenspeicher bekommt.
var _held: Array = []

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_block = Control.new()
	_block.name = "Block"
	_block.set_anchors_preset(Control.PRESET_FULL_RECT)
	_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_block)
	_rect = ColorRect.new()
	_rect.name = "Ink"
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.visible = false
	_block.add_child(_rect)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER

func is_busy() -> bool:
	return _busy

func _input(event: InputEvent) -> void:
	var at := Vector2(-1, -1)
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		at = (event as InputEventScreenTouch).position
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		at = (event as InputEventMouseButton).position
	if at.x >= 0.0 and not _busy:
		var view := get_viewport().get_visible_rect().size
		if view.x > 0.0 and view.y > 0.0:
			_origin = (at / view).clamp(Vector2(0.05, 0.05), Vector2(0.95, 0.95))

## Wie `change_scene`, aber der Schirm ist schon schwarz (der Abspann blendet am Ende nach
## Schwarz aus): Die neue Szene blendet in `seconds` aus Schwarz auf, ohne Tintenfleck.
func change_scene_from_black(path: String, seconds := 0.8) -> void:
	if _busy:
		return
	_from_black = true
	_black_in = seconds
	change_scene(path)

## Wechselt zur Szene `path`. Ein zweiter Aufruf während eines Wechsels
## zählt nicht.
func change_scene(path: String) -> void:
	if _busy:
		return
	_busy = true
	changes += 1
	_stop_resume()
	var t_start := Time.get_ticks_msec()
	var world := WorldInk.target_world(path)
	last_world = world
	_look(world)
	_block.mouse_filter = Control.MOUSE_FILTER_STOP
	var wanted := _request(path, world)

	if _from_black:
		_rect.material = null
		_rect.color = Color.BLACK
		_rect.modulate.a = 1.0
		_rect.visible = true
	else:
		await _cover()

	# Warten, bis alles geladen ist; nach 0,25 s zeigt der Ladebildschirm.
	var loaded := true
	var shown_at := -1
	while true:
		var st := _status(wanted)
		if st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			loaded = false
			break
		if st == ResourceLoader.THREAD_LOAD_LOADED \
				and float(Time.get_ticks_msec() - t_start) / 1000.0 >= test_delay:
			break
		if shown_at < 0 and not _from_black and float(Time.get_ticks_msec() - t_start) / 1000.0 > LOAD_AFTER:
			shown_at = Time.get_ticks_msec()
			loadings += 1
			await _show_loading(world)
			continue
		if _loading != null:
			_loading.set_progress(_progress(wanted))
		await get_tree().process_frame
	if shown_at >= 0:
		_loading.set_progress(1.0)
		var left := LOAD_MIN - float(Time.get_ticks_msec() - shown_at) / 1000.0
		if left > 0.0:
			await get_tree().create_timer(left).timeout

	var packed: PackedScene = null
	var held: Array = []
	if loaded:
		packed = ResourceLoader.load_threaded_get(path) as PackedScene
		for p in wanted:
			if p != path and ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_LOADED:
				held.append(ResourceLoader.load_threaded_get(p))
	_held = held
	if packed != null:
		get_tree().change_scene_to_packed(packed)
	else:
		get_tree().change_scene_to_file(path)
	# Zwei Bilder Ruhe: Aufbau und erstes Zeichnen der neuen Szene (Shader,
	# Texturen) liegen dann hinter der Tinte, nicht in der Rückblende.
	await get_tree().process_frame
	await get_tree().process_frame
	last_loading_seconds = float(Time.get_ticks_msec() - t_start) / 1000.0
	if _loading != null:
		await _hide_loading()
	await _reveal()
	_from_black = false
	_rect.visible = false
	_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false

# ---------------------------------------------------------------- Laden

## Bestellt die Szene und ihre schweren Ressourcen beim Hintergrund-Lader.
func _request(path: String, world: int) -> PackedStringArray:
	var wanted := PackedStringArray([path])
	if (path.ends_with("puzzle_level.tscn") or path.ends_with("world_map.tscn")) and world >= 1:
		var theme := "res://themes/world_%d.tres" % world
		if ResourceLoader.exists(theme):
			wanted.append(theme)
			for dep in ResourceLoader.get_dependencies(theme):
				var file := dep.get_slice("::", 2) if dep.contains("::") else dep
				if file.begins_with("res://") and ResourceLoader.exists(file) \
						and not file.ends_with(".gd") and not wanted.has(file):
					wanted.append(file)
	wanted.append(Skins.DEFAULT_ANIM_DIR + "/run.png")
	for p in wanted:
		ResourceLoader.load_threaded_request(p, "", p == path)
	return wanted

## Der schlechteste Stand aller bestellten Pfade.
func _status(wanted: PackedStringArray) -> int:
	var worst := ResourceLoader.THREAD_LOAD_LOADED
	for p in wanted:
		var st := ResourceLoader.load_threaded_get_status(p)
		if st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			# Nur die Szene selbst ist ein Muss; fehlt eine Beigabe, lädt sie später im Spiel.
			if p == wanted[0]:
				return st
			continue
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			worst = st
	return worst

func _progress(wanted: PackedStringArray) -> float:
	var sum := 0.0
	for p in wanted:
		var prog := []
		var st := ResourceLoader.load_threaded_get_status(p, prog)
		sum += 1.0 if st == ResourceLoader.THREAD_LOAD_LOADED else (float(prog[0]) if prog.size() > 0 else 0.0)
	return sum / float(maxi(wanted.size(), 1))

# ---------------------------------------------------------------- Blende

func _look(world: int) -> void:
	_rect.color = WorldInk.ink(world)
	_mat.set_shader_parameter("rim_color", WorldInk.rim(world))

func _reduced() -> bool:
	return ObjectArt.reduced()

func _cover() -> void:
	_rect.visible = true
	if _reduced():
		_rect.material = null
		_rect.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(_rect, "modulate:a", 1.0, REDUCED_OUT)
		await tw.finished
		return
	_seed = randf_range(1.0, 40.0)
	_rect.modulate.a = 1.0
	_rect.material = _mat
	_mat.set_shader_parameter("view_px", Vector2(_rect.size))
	_mat.set_shader_parameter("origin", _origin)
	_mat.set_shader_parameter("seed", _seed)
	_mat.set_shader_parameter("amount", 0.0)
	var tw2 := create_tween()
	tw2.tween_method(func(v: float) -> void: _mat.set_shader_parameter("amount", v),
		0.0, 1.0, COVER_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw2.finished

func _reveal() -> void:
	if _from_black:
		var tw0 := create_tween()
		tw0.tween_property(_rect, "modulate:a", 0.0, _black_in)
		await tw0.finished
		return
	if _reduced():
		_rect.material = null
		var tw := create_tween()
		tw.tween_property(_rect, "modulate:a", 0.0, REDUCED_IN)
		await tw.finished
		return
	_mat.set_shader_parameter("view_px", Vector2(_rect.size))
	_mat.set_shader_parameter("origin", _origin)
	_mat.set_shader_parameter("seed", _seed + 7.0)
	_mat.set_shader_parameter("amount", 1.0)
	var tw2 := create_tween()
	tw2.tween_method(func(v: float) -> void: _mat.set_shader_parameter("amount", v),
		1.0, 0.0, REVEAL_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw2.finished

# ---------------------------------------------------------------- Ladebildschirm

func _show_loading(world: int) -> void:
	if _loading == null:
		_loading = LoadingScreen.new()
		_loading.name = "Loading"
		_block.add_child(_loading)
	_loading.start(world, _reduced())
	_loading.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_loading, "modulate:a", 1.0, LOAD_FADE if not _reduced() else 0.08)
	await tw.finished

func _hide_loading() -> void:
	var tw := create_tween()
	tw.tween_property(_loading, "modulate:a", 0.0, LOAD_FADE if not _reduced() else 0.08)
	await tw.finished
	_loading.stop()
	_loading.queue_free()
	_loading = null

# ---------------------------------------------------------------- Rückkehr aus dem Hintergrund

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and not _busy and _rect != null:
		# Das Handy zeichnet nach dem Aufwachen ein, zwei Bilder lang nichts
		# Brauchbares: Papier in der Farbe der Welt deckt sie zu und blendet aus.
		_stop_resume()
		var world := _current_world()
		_rect.material = null
		_rect.color = WorldInk.paper(world)
		_rect.modulate.a = 1.0
		_rect.visible = true
		_resume = create_tween()
		_resume.tween_interval(0.08)
		_resume.tween_property(_rect, "modulate:a", 0.0, RESUME_FADE)
		_resume.tween_callback(func() -> void: _rect.visible = false)

func _stop_resume() -> void:
	if _resume != null:
		_resume.kill()
		_resume = null
		if not _busy:
			_rect.visible = false

func _current_world() -> int:
	var cs := get_tree().current_scene
	if cs != null and cs.get("manifest") != null:
		return LevelCatalog.world_of(str(cs.manifest.id))
	if cs is WorldMap and not WorldMap.open_overview:
		return clampi(int(GameState.map_pos.get("world", 1)), 1, LevelCatalog.WORLD_COUNT)
	return 0

## Ladebildschirm: Papier in der Farbe der Welt, Inky läuft klein auf der
## Stelle, darunter fünf Tintentropfen, die sich mit dem Laden füllen.
class LoadingScreen:
	extends Control

	const DROPS := 5
	var world := 0
	var reduced := false
	var inky: AnimatedSprite2D
	var _shown := 0.0
	var _target := 0.0
	var _t := 0.0
	var _ink := Color.BLACK

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func start(w: int, reduce: bool) -> void:
		world = w
		reduced = reduce
		_ink = WorldInk.ink(w)
		_shown = 0.0
		_target = 0.0
		_t = 0.0
		if inky != null:
			inky.queue_free()
		inky = InkySprite.build(104.0)
		inky.name = "Inky"
		inky.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(inky)
		if inky.sprite_frames.has_animation("run") and not reduce:
			inky.sprite_frames.set_animation_loop("run", true)
			inky.play("run")
		else:
			inky.play("idle")
		_place()
		set_process(true)
		queue_redraw()

	func stop() -> void:
		set_process(false)

	func set_progress(p: float) -> void:
		_target = clampf(p, 0.0, 1.0)

	func is_running_animation() -> bool:
		return inky != null and inky.animation == "run" and inky.is_playing()

	func _place() -> void:
		if inky != null:
			inky.position = Vector2(size.x * 0.5, size.y * 0.5 + 10.0)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			_place()

	func _process(delta: float) -> void:
		_t += delta
		# Die Tropfen füllen sich ruhig nach; ganz voll erst, wenn es geladen ist.
		_shown = move_toward(_shown, _target, delta * 1.6)
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), WorldInk.paper(world))
		var cx := size.x * 0.5
		var y := size.y * 0.5 + 92.0
		var gap := 46.0
		var filled := _shown * DROPS
		for i in DROPS:
			var c := Vector2(cx + (float(i) - float(DROPS - 1) * 0.5) * gap, y)
			var k := clampf(filled - float(i), 0.0, 1.0)
			var bob := 0.0
			if not reduced and k > 0.0 and k < 1.0:
				bob = -sin(_t * 9.0) * 3.0
			draw_arc(c, 11.0, 0.0, TAU, 28, Color(_ink, 0.40), 2.0, true)
			if k > 0.0:
				draw_circle(c + Vector2(0, bob), 11.0 * smoothstep(0.0, 1.0, k), _ink, true, -1.0, true)
