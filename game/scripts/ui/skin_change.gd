class_name SkinChange
extends Node2D

## Lauf S1, Strang 4: der Skin-Wechsel. Der alte Inky wird wegradiert, der neue
## gezeichnet (Vorlage vorschau/wechsel_morgen.gif). Ein Knoten zeigt Inky in
## einem Skin (`hold`) und wechselt auf Wunsch zu einem anderen (`change_to`).
## Der Ursprung ist der Fußpunkt der Figur, die Figur ist `height` Pixel hoch;
## über dem Kopf ist Platz für Stift und Gummi (`reserve_up`), darunter für die
## Krümel (`reserve_down`).
##
##   var c := SkinChange.new()
##   c.height = 160.0
##   parent.add_child(c)
##   c.hold("schwarz")
##   c.change_to("asche")          # läuft, Signal `finished(id)` am Ende
##   c.skip()                      # ein Tipp: sofort der Endzustand
##
## Ablauf (Summe 3,0 s, die Uhr läuft über `delta`, Tests steuern sie mit
## `advance` und `seek`):
##   1 Radieren 0,8   Gummi im Zickzack von oben nach unten, wo er war, ist
##                    Inky weg, rosa Krümel fallen
##   2 Leer     0,2   die Krümel fallen zu Boden und verschwinden
##   3 Umriss   0,8   der Bleistift zieht die Kontur von der Kapuzenspitze rund
##   4 Füllen   0,7   Schraffurstriche füllen die Figur von oben nach unten
##   5 Fertig   0,5   heller Schimmer, der echte Inky (mit Effekten) blendet ein
## Bei „Bewegung reduzieren“ blendet der alte Inky in 0,3 s in den neuen über.
##
## Der Umriss kommt aus dem Standbild des neuen Skins (`InkyStill.render` ohne
## Effekte; Rauch, Wolke, Pfütze, Krümel, Träne gehören nicht dazu, der Froschkopf
## schon, siehe `still_part` in inky_still.gd). Die Kontur der größten
## zusammenhängenden Fläche (und aller Flächen ab einem Zehntel davon) wird auf
## einem verkleinerten Bild gesucht, in Scheiben von höchstens `SLICE_USEC`
## je Bild: kein Hänger. Ohne Fenster (leeres Bild) gibt es keine Kontur: der
## Wechsel springt sofort in den Endzustand.
##
## Ton: `erase` beim Start, `draw` beim Start von Umriss und von Füllen.

signal finished(skin_id: String)
## Ein Ton-Slot wurde ausgelöst (auch für Tests, ohne Hörer geschieht nichts).
signal sound(slot: String)

const T_ERASE := 0.8
const T_EMPTY := 0.2
const T_OUTLINE := 0.8
const T_FILL := 0.7
const T_DONE := 0.5
const TOTAL := 3.0
const T_FADE := 0.3

## Standbilder: Höhe der Figur, Bildgröße (in Figurhöhen) und Fußabstand.
const REF_H := 320.0
const BOX := Vector2i(640, 576)
const FEET := 45.0
## Kontur: Verkleinerung des Bilds für die Suche, Alpha-Schwelle, kleinste
## Fläche (Anteil der größten), die noch eine eigene Kontur bekommt.
const CONTOUR_DOWN := 2
const CONTOUR_ALPHA := 0.35
const CONTOUR_MIN_AREA := 0.10
const SLICE_USEC := 3500

const PENCIL := "res://textures/player/skins/wechsel/bleistift.png"
const ERASER := "res://textures/player/skins/wechsel/radiergummi.png"
const SHADER_ERASE := "res://shaders/skin_change_erase.gdshader"
const SHADER_FILL := "res://shaders/skin_change_fill.gdshader"
## Stift und Gummi: Treffpunkt im Bild (Spitze, Mitte der Radierfläche) und
## sichtbare Länge, in Bildpixeln.
const PENCIL_TIP := Vector2(29.5, 211.0)
const PENCIL_LEN := 100.0
const ERASER_FACE := Vector2(39.5, 116.0)
const ERASER_LEN := 64.0
const LINE_COLOR := Color(0.27, 0.26, 0.31)
const CRUMBS := 72

## Höhe der Figur in Pixeln (vor `_ready` setzen).
var height := 160.0
## Platz über der Figur (Stift an der Kapuzenspitze, Gummi am Anfang) und unter
## den Füßen (Krümel), in Figurhöhen.
const RESERVE_UP := 0.42
const RESERVE_DOWN := 0.14
## Tests steuern die Uhr selbst (`advance`, `seek`).
var manual := false

var held := ""                  # der Skin, der gerade zu sehen ist (Endzustand)
var target := ""                # wohin ein laufender Wechsel will
var running := false
var preparing := false
var time := 0.0                 # Uhr des laufenden Wechsels
var total := TOTAL
## Messwerte der letzten Vorbereitung (Mikrosekunden).
var stat_compute_usec := 0          # reine Rechenzeit der Kontur
var stat_wall_usec := 0             # Uhrzeit von Anfang bis Ende (über mehrere Bilder)
var stat_slice_max_usec := 0
var stat_render_usec := 0
var stat_points := 0

var _from := ""
var _serial := 0
var _fade := false
var _live: AnimatedSprite2D
var _live_new: AnimatedSprite2D
var _old_spr: Sprite2D
var _new_spr: Sprite2D
var _glow: GlowDraw
var _over: Overlay
var _contours: Array = []       # Array[PackedVector2Array] in Anzeigepixeln
var _new_img: Image
var _crumbs: Array = []
var _sounded := 0
var _warming := ""
## Tests: Bilder statt Rendern (id -> Image im Format von `InkyStill.render`).
var test_images := {}

static var _full_cache: Dictionary = {}    # id -> Image (mit Effekten)
static var _bare_cache: Dictionary = {}    # id -> Image (nur Form)
static var _contour_cache: Dictionary = {} # id -> Array[PackedVector2Array], Pixel des Standbilds um den Fuß

static func clear_cache() -> void:
	_full_cache.clear()
	_bare_cache.clear()
	_contour_cache.clear()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_process(false)

## Platz über und unter der Figur, für den Rahmen der Anzeige.
func box_height() -> float:
	return height * (1.0 + RESERVE_UP + RESERVE_DOWN)

func is_running() -> bool:
	return running or preparing

# ---------------------------------------------------------------- Halten

## Zeigt Inky in `id` (echter Sprite mit Skin, Effekten und Merkmalen), ohne Wechsel.
func hold(id: String) -> void:
	_serial += 1
	_cancel_visuals()
	running = false
	preparing = false
	target = id
	_live = _make_live(id)
	add_child(_live)
	held = id
	_warm(id)

func _make_live(id: String) -> AnimatedSprite2D:
	var spr := InkySprite.build(height, id)
	spr.position = Vector2.ZERO
	return spr

func _cancel_visuals() -> void:
	for n: Node in [_live, _live_new, _old_spr, _new_spr, _glow, _over]:
		if n != null and is_instance_valid(n):
			remove_child(n)
			n.queue_free()
	_live = null
	_live_new = null
	_old_spr = null
	_new_spr = null
	_glow = null
	_over = null

# ---------------------------------------------------------------- Wechsel

## Wechselt zu `id`. Läuft schon einer, wird er sofort zu Ende gebracht (der
## Endzustand gilt), dann beginnt der neue: zuletzt gewählt gilt. Wartet nicht;
## `finished` meldet das Ende.
func change_to(id: String) -> void:
	if id == target:
		return           # dorthin ist er schon unterwegs (oder da)
	if running:
		_finish()        # Endzustand des alten Wechsels
	var my := _serial + 1
	_serial = my
	preparing = false
	target = id
	if id == held:
		return
	_from = held
	if ObjectArt.reduced():
		_begin_fade(id)
	else:
		preparing = true
		var ok := await _prepare(_from, id, my)
		if my != _serial:
			return       # überholt: ein neuerer Wechsel oder ein Tipp
		preparing = false
		if not ok:
			_jump_to(id)
			return
		_begin_run(id)
	# Wer `await change_to(...)` aufruft, wartet bis zum Ende dieses Wechsels.
	while running and _serial == my:
		await finished

## Ein Tipp: springt in den Endzustand des laufenden Wechsels.
func skip() -> void:
	if running:
		_finish()
	elif preparing:
		_serial += 1
		preparing = false
		_jump_to(target)

## Setzt die Uhr (Tests, Bilder): `t` Sekunden seit dem Start.
func seek(t: float) -> void:
	if not running:
		return
	time = clampf(t, 0.0, total)
	_apply(time)
	if time >= total:
		_finish()

func advance(delta: float) -> void:
	if running:
		seek(time + delta)

func _process(delta: float) -> void:
	if running and not manual:
		advance(delta)

func _jump_to(id: String) -> void:
	_cancel_visuals()
	_live = _make_live(id)
	add_child(_live)
	held = id
	target = id
	running = false
	set_process(false)
	finished.emit(id)

# ---------------------------------------------------------------- Vorbereiten

func _can_render() -> bool:
	return not test_images.is_empty() or (DisplayServer.get_name() != "headless" and is_inside_tree())

func _still(id: String, full: bool, my: int) -> Image:
	if test_images.has(id):
		return test_images[id]
	var cache := _full_cache if full else _bare_cache
	if cache.has(id):
		return cache[id]
	var t0 := Time.get_ticks_usec()
	var frame := 0
	if full and _live != null and is_instance_valid(_live) and _live.animation == &"idle":
		frame = _live.frame
	var img: Image = await InkyStill.render(self, id, REF_H, BOX, 0.0, FEET, full, frame)
	stat_render_usec = Time.get_ticks_usec() - t0
	if my != _serial or img == null:
		return null
	if not img.is_invisible():
		cache[id] = img
	return img

func _prepare(from_id: String, to_id: String, my: int) -> bool:
	if not _can_render():
		return false
	var a := await _still(from_id, true, my)
	if my != _serial:
		return false
	var b := await _still(to_id, false, my)
	if my != _serial or a == null or b == null or a.is_invisible() or b.is_invisible():
		return false
	var conts: Array = []
	if _contour_cache.has(to_id) and test_images.is_empty():
		conts = _contour_cache[to_id]
	else:
		conts = await _find_contours(b, my)
		if my != _serial:
			return false
		if test_images.is_empty():
			_contour_cache[to_id] = conts
	if conts.is_empty():
		return false
	_new_img = b
	_build_run(a, b, conts)
	return true

## Rechnet das Standbild und die Kontur für `id` im Voraus (der Wechsel startet
## dann ohne Verzögerung). Läuft nebenbei, ohne Hänger.
func _warm(id: String) -> void:
	if not _can_render() or not test_images.is_empty() or _warming == id:
		return
	if _full_cache.has(id) and _bare_cache.has(id) and _contour_cache.has(id):
		return
	_warming = id
	var tree := get_tree()
	for i in 4:
		await tree.process_frame
	if not is_inside_tree() or held != id:
		_warming = ""
		return
	var my := _serial
	if not _full_cache.has(id):
		var f := await InkyStill.render(self, id, REF_H, BOX, 0.9, FEET, true, 0)
		if not f.is_invisible():
			_full_cache[id] = f
	if not is_inside_tree():
		return
	if not _bare_cache.has(id):
		var b := await InkyStill.render(self, id, REF_H, BOX, 0.0, FEET, false, 0)
		if not b.is_invisible():
			_bare_cache[id] = b
	if is_inside_tree() and _bare_cache.has(id) and not _contour_cache.has(id):
		var conts := await _find_contours(_bare_cache[id], my)
		if not conts.is_empty():
			_contour_cache[id] = conts
	_warming = ""

# ---------------------------------------------------------------- Kontur

const _DIRS := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1),
	Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]

var _slice_start := 0

func _slice() -> void:
	var now := Time.get_ticks_usec()
	if now - _slice_start > SLICE_USEC:
		stat_slice_max_usec = maxi(stat_slice_max_usec, now - _slice_start)
		stat_compute_usec += now - _slice_start
		await get_tree().process_frame
		_slice_start = Time.get_ticks_usec()

## Die Konturen aus dem Alpha eines Standbilds (Pixel um den Fuß, y nach unten):
## größte zusammenhängende Fläche zuerst, jede von ihrem obersten Punkt aus
## entgegen dem Uhrzeigersinn. Allgemein: nimmt nichts über die Form an.
func _find_contours(img: Image, my: int) -> Array:
	var t_all := Time.get_ticks_usec()
	stat_slice_max_usec = 0
	stat_compute_usec = 0
	_slice_start = t_all
	var out: Array = []
	var rect := img.get_used_rect()
	if rect.size.x < 2 or rect.size.y < 2:
		return out
	var crop := img.get_region(rect)
	crop.convert(Image.FORMAT_RGBA8)
	var w := maxi(2, int(round(float(rect.size.x) / float(CONTOUR_DOWN))))
	var h := maxi(2, int(round(float(rect.size.y) / float(CONTOUR_DOWN))))
	crop.resize(w, h, Image.INTERPOLATE_BILINEAR)
	var data := crop.get_data()
	var W := w + 2
	var H := h + 2
	var mask := PackedByteArray()
	mask.resize(W * H)
	var thr := int(CONTOUR_ALPHA * 255.0)
	for y in h:
		var row := y * w * 4
		var mrow := (y + 1) * W + 1
		for x in w:
			if data[row + x * 4 + 3] > thr:
				mask[mrow + x] = 1
	await _slice()
	# Flächen (8 zusammenhängend)
	var label := PackedInt32Array()
	label.resize(W * H)
	var areas: Array[int] = [0]
	var starts: Array[int] = [0]
	var stack := PackedInt32Array()
	var neighbors := PackedInt32Array([1, W + 1, W, W - 1, -1, -W - 1, -W, -W + 1])
	var n := 0
	for i in range(W + 1, W * H - W - 1):
		if mask[i] == 0 or label[i] != 0:
			continue
		n += 1
		label[i] = n
		stack.append(i)
		var count := 0
		while not stack.is_empty():
			var p: int = stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			count += 1
			for d in neighbors:
				var q: int = p + d
				if mask[q] != 0 and label[q] == 0:
					label[q] = n
					stack.append(q)
			if (count & 255) == 0:
				await _slice()
		areas.append(count)
		starts.append(i)     # erster Pixel in Zeilenreihenfolge: ganz oben, dort ganz links
	if my != _serial and test_images.is_empty():
		return out
	var biggest := 0
	for k in range(1, n + 1):
		if areas[k] > areas[biggest]:
			biggest = k
	if biggest == 0:
		return out
	var order: Array[int] = [biggest]
	for k in range(1, n + 1):
		if k != biggest and float(areas[k]) >= float(areas[biggest]) * CONTOUR_MIN_AREA:
			order.append(k)
	# Umrechnung vom kleinen Bild in Pixel des Standbilds, um den Fuß
	var sx := float(rect.size.x) / float(w)
	var sy := float(rect.size.y) / float(h)
	var origin := Vector2(float(BOX.x) * 0.5, float(BOX.y) - FEET)
	for k: int in order:
		var pts := _moore(mask, W, label, k, starts[k])
		await _slice()
		if pts.size() < 6:
			continue
		var world := PackedVector2Array()
		for p: Vector2i in pts:
			world.append(Vector2((float(p.x) - 0.5) * sx + float(rect.position.x),
				(float(p.y) - 0.5) * sy + float(rect.position.y)) - origin)
		out.append(_smooth(world))
	var end := Time.get_ticks_usec()
	stat_compute_usec += end - _slice_start
	stat_slice_max_usec = maxi(stat_slice_max_usec, end - _slice_start)
	stat_wall_usec = end - t_all
	stat_points = 0
	for c: PackedVector2Array in out:
		stat_points += c.size()
	return out

## Moore-Randverfolgung einer Fläche, von ihrem obersten Pixel aus; die Punkte
## laufen entgegen dem Uhrzeigersinn (erst die linke Seite hinunter).
func _moore(mask: PackedByteArray, W: int, label: PackedInt32Array, k: int, start: int) -> Array[Vector2i]:
	var pts: Array[Vector2i] = []
	var sp := Vector2i(start % W, start / W)
	var p := sp
	var back := 4                       # Rückweg: der Pixel links davon ist leer
	var first_back := back
	var guard := mask.size() * 2
	pts.append(p)
	while guard > 0:
		guard -= 1
		var found := false
		for i in range(1, 9):
			var d := (back + i) % 8
			var q: Vector2i = p + _DIRS[d]
			if label[q.y * W + q.x] == k:
				var prev: Vector2i = p + _DIRS[(back + i - 1) % 8]
				var rel := prev - q
				p = q
				back = _DIRS.find(rel)
				found = true
				break
		if not found:
			break
		if p == sp and back == first_back:
			break
		pts.append(p)
	# Moore läuft im Uhrzeigersinn: umdrehen, Anfang bleibt die Spitze
	var rev: Array[Vector2i] = [pts[0]]
	for i in range(pts.size() - 1, 0, -1):
		rev.append(pts[i])
	return rev

## Glättet die Treppen des Rasters (gleitender Mittelwert über drei Punkte).
func _smooth(poly: PackedVector2Array) -> PackedVector2Array:
	var cur := poly
	for _i in 2:
		var nxt := PackedVector2Array()
		var n := cur.size()
		for i in n:
			nxt.append((cur[(i + n - 1) % n] + cur[i] * 2.0 + cur[(i + 1) % n]) * 0.25)
		cur = nxt
	cur.append(cur[0])
	return cur

# ---------------------------------------------------------------- Aufbau des Laufs

func _k() -> float:
	return height / REF_H

func _tex_sprite(img: Image, shader: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.centered = false
	var k := _k()
	s.position = Vector2(-float(BOX.x) * 0.5, -(float(BOX.y) - FEET)) * k
	s.scale = Vector2(k, k)
	var m := ShaderMaterial.new()
	m.shader = load(shader)
	s.material = m
	return s

func _build_run(old_img: Image, new_img: Image, conts: Array) -> void:
	_cancel_visuals_keep_live()
	_glow = GlowDraw.new()
	_glow.h = height
	add_child(_glow)
	_old_spr = _tex_sprite(old_img, SHADER_ERASE)
	add_child(_old_spr)
	_new_spr = _tex_sprite(new_img, SHADER_FILL)
	_new_spr.visible = false
	add_child(_new_spr)
	_live_new = _make_live(target)
	_live_new.modulate.a = 0.0
	_live_new.visible = false
	add_child(_live_new)
	_over = Overlay.new()
	_over.h = height
	_over.pencil_tex = load(PENCIL) as Texture2D
	_over.eraser_tex = load(ERASER) as Texture2D
	_over.inside = _inside
	add_child(_over)
	var k := _k()
	_contours = []
	for c: PackedVector2Array in conts:
		var d := PackedVector2Array()
		for p in c:
			d.append(p * k)
		_contours.append(d)
	_over.set_contours(_contours)
	_make_crumbs()

func _cancel_visuals_keep_live() -> void:
	for n: Node in [_live_new, _old_spr, _new_spr, _glow, _over]:
		if n != null and is_instance_valid(n):
			remove_child(n)
			n.queue_free()
	_live_new = null
	_old_spr = null
	_new_spr = null
	_glow = null
	_over = null

func _inside(p: Vector2) -> bool:
	if _new_img == null:
		return false
	var k := _k()
	var x := int(p.x / k + float(BOX.x) * 0.5)
	var y := int(p.y / k + float(BOX.y) - FEET)
	if x < 0 or y < 0 or x >= _new_img.get_width() or y >= _new_img.get_height():
		return false
	return _new_img.get_pixel(x, y).a > 0.3

func _begin_run(id: String) -> void:
	running = true
	time = 0.0
	total = TOTAL
	_fade = false
	_sounded = 0
	if _live != null:
		_live.visible = false
	set_process(not manual)
	_apply(0.0)

func _begin_fade(id: String) -> void:
	# Bewegung reduzieren: der alte Inky blendet in den neuen über.
	running = true
	_fade = true
	time = 0.0
	total = T_FADE
	_live_new = _make_live(id)
	_live_new.modulate.a = 0.0
	add_child(_live_new)
	_sounded = 3
	set_process(not manual)
	_apply(0.0)

func _finish() -> void:
	if not running:
		return
	running = false
	set_process(false)
	var id := target
	var fresh := _live_new
	if _live != null and is_instance_valid(_live):
		remove_child(_live)
		_live.queue_free()
	_live = null
	_live_new = null
	_cancel_visuals_keep_live()
	if fresh != null and is_instance_valid(fresh):
		fresh.visible = true
		fresh.modulate.a = 1.0
		_live = fresh
	else:
		_live = _make_live(id)
		add_child(_live)
	held = id
	time = total
	finished.emit(id)

# ---------------------------------------------------------------- Zustand zur Zeit t

func _phase(t: float) -> int:
	if t < T_ERASE:
		return 1
	if t < T_ERASE + T_EMPTY:
		return 2
	if t < T_ERASE + T_EMPTY + T_OUTLINE:
		return 3
	if t < T_ERASE + T_EMPTY + T_OUTLINE + T_FILL:
		return 4
	return 5

func _play(slot: String) -> void:
	SoundBank.play(slot)
	sound.emit(slot)

func _apply(t: float) -> void:
	if _fade:
		_apply_fade(t)
		return
	if _over == null:
		return
	var H := height
	var ph := _phase(t)
	# Töne: beim Start der Schritte 1, 3 und 4 (auch wenn die Uhr springt)
	if _sounded < 1:
		_sounded = 1
		_play("erase")
	if t >= T_ERASE + T_EMPTY and _sounded < 2:
		_sounded = 2
		_play("draw")
	if t >= T_ERASE + T_EMPTY + T_OUTLINE and _sounded < 3:
		_sounded = 3
		_play("draw")
	var o := _over
	var mo := _old_spr.material as ShaderMaterial
	var mn := _new_spr.material as ShaderMaterial
	_old_spr.visible = t < T_ERASE + T_EMPTY
	_new_spr.visible = false
	o.eraser_on = false
	o.pencil_on = false
	o.shine = 0.0
	o.fill_on = false
	_glow.amount = 0.0
	# 1 Radieren: der Gummi im Zickzack, die Front hinter ihm
	if ph == 1:
		var u := t / T_ERASE
		var phi := u * TAU * 1.75
		var front := lerpf(-0.12, 1.14, u)
		var ex := -0.34 * cos(phi)
		mo.set_shader_parameter("front", front)
		mo.set_shader_parameter("tilt", 0.2 * sin(phi))
		mo.set_shader_parameter("ex", ex)
		mo.set_shader_parameter("ghost", 1.0)
		o.eraser_on = true
		o.eraser_pos = Vector2(ex * H, (front - 1.0) * H)
		o.eraser_rot = -0.38 * sin(phi)
	elif ph == 2:
		mo.set_shader_parameter("front", 2.0)
		mo.set_shader_parameter("ghost", 1.0 - clampf((t - T_ERASE) / T_EMPTY, 0.0, 1.0))
	o.t_crumb = t
	o.crumb_alpha = 1.0 - smoothstep(0.82, 1.0, t)
	# 3 Umriss: der Stift zieht die Kontur
	var t3 := T_ERASE + T_EMPTY
	if ph == 3:
		var p := (t - t3) / T_OUTLINE
		o.set_progress(p)
		o.line_alpha = 1.0
		o.pencil_on = true
		o.pencil_rot = 0.5
	elif ph >= 4:
		o.set_progress(1.0)
		var t4a := t3 + T_OUTLINE
		# in der Füllung heller (0,5), mit Fertig ganz weg
		var a := lerpf(1.0, 0.5, clampf((t - t4a) / 0.12, 0.0, 1.0))
		if ph == 5:
			a = 0.5 * (1.0 - clampf((t - (t4a + T_FILL)) / 0.25, 0.0, 1.0))
		o.line_alpha = a
	else:
		o.set_progress(0.0)
	# 4 Füllen: Schraffur von oben nach unten
	var t4 := t3 + T_OUTLINE
	if ph == 4 or ph == 5:
		var q := clampf((t - t4) / T_FILL, 0.0, 1.0)
		var phi2 := q * TAU * 1.5
		var front2 := lerpf(-0.06, 1.16, q)
		var ex2 := -0.3 * cos(phi2)
		_new_spr.visible = true
		mn.set_shader_parameter("front", front2)
		mn.set_shader_parameter("tilt", 0.18 * sin(phi2))
		mn.set_shader_parameter("ex", ex2)
		_new_spr.modulate.a = 1.0
		if ph == 4:
			o.pencil_on = true
			o.pencil_pos = Vector2(ex2 * H, (front2 - 1.0) * H)
			o.pencil_rot = 0.5
			o.fill_on = true
			o.fill_front = front2
			o.fill_tilt = 0.18 * sin(phi2)
			o.fill_ex = ex2
	# 5 Fertig: Schimmer, der echte Inky blendet ein
	if ph == 5:
		var d := (t - (t4 + T_FILL)) / T_DONE
		_live_new.visible = true
		var f := smoothstep(0.0, 0.6, d)
		_live_new.modulate.a = f
		_new_spr.modulate.a = 1.0 - f
		var s := sin(PI * clampf(d, 0.0, 1.0))
		o.shine = s
		_glow.amount = s
	o.queue_redraw()
	_glow.queue_redraw()

func _apply_fade(t: float) -> void:
	var f := clampf(t / T_FADE, 0.0, 1.0)
	if _live != null and is_instance_valid(_live):
		_live.modulate.a = 1.0 - f
	if _live_new != null and is_instance_valid(_live_new):
		_live_new.modulate.a = f

func _make_crumbs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1707
	var H := height
	_crumbs = []
	var g := 3.6 * H
	for i in CRUMBS:
		var ts := rng.randf() * T_ERASE * 0.97
		var u := ts / T_ERASE
		var phi := u * TAU * 1.75
		var p0 := Vector2(-0.34 * cos(phi) * H, (lerpf(-0.12, 1.14, u) - 1.0) * H)
		p0 += Vector2(rng.randf_range(-0.2, 0.2) * H, rng.randf_range(-0.04, 0.12) * H)
		var v := Vector2(rng.randf_range(-0.3, 0.3) * H, rng.randf_range(-0.2, 0.05) * H)
		var floor_y := rng.randf_range(-0.01, RESERVE_DOWN * 0.7) * H
		# Landezeit: p0.y + v.y*s + g/2*s^2 = floor_y
		var landing := 0.0
		if p0.y < floor_y:
			var disc := v.y * v.y + 2.0 * g * (floor_y - p0.y)
			landing = (-v.y + sqrt(disc)) / g
		var r := rng.randf_range(0.011, 0.026) * H
		var tone := rng.randi() % 3
		var col := Color(0.89, 0.64, 0.72) if tone == 0 else (Color(0.94, 0.74, 0.8) if tone == 1 else Color(0.82, 0.54, 0.64))
		_crumbs.append([ts, p0, v, g, floor_y, landing, r, col])
	_over.crumbs = _crumbs

# ---------------------------------------------------------------- Zeichnen

## Schimmer hinter der Figur (Schritt 5): weiches warmes Licht.
class GlowDraw:
	extends Node2D
	var h := 160.0
	var amount := 0.0
	static var _tex: GradientTexture2D

	func _draw() -> void:
		if amount <= 0.01:
			return
		if _tex == null:
			var g := Gradient.new()
			g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
			g.colors = PackedColorArray([Color(1.0, 0.9, 0.7, 0.55), Color(1.0, 0.88, 0.68, 0.2), Color(1.0, 0.88, 0.68, 0.0)])
			_tex = GradientTexture2D.new()
			_tex.gradient = g
			_tex.fill = GradientTexture2D.FILL_RADIAL
			_tex.fill_from = Vector2(0.5, 0.5)
			_tex.fill_to = Vector2(1.0, 0.5)
			_tex.width = 128
			_tex.height = 128
		var r := h * 0.8
		draw_texture_rect(_tex, Rect2(Vector2(-r, -h * 0.5 - r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, amount))

## Bildschirm-Ebene über den Bildern: Krümel, Kontur, Stift, Gummi, Schraffur.
class Overlay:
	extends Node2D
	var h := 160.0
	var pencil_tex: Texture2D
	var eraser_tex: Texture2D
	var inside := Callable()
	var eraser_on := false
	var eraser_pos := Vector2.ZERO
	var eraser_rot := 0.0
	var pencil_on := false
	var pencil_pos := Vector2.ZERO
	var pencil_rot := 0.5
	var line_alpha := 1.0
	var crumbs: Array = []
	var t_crumb := 0.0
	var crumb_alpha := 1.0
	var shine := 0.0
	var fill_on := false
	var fill_front := 0.0
	var fill_tilt := 0.0
	var fill_ex := 0.0
	var _polys: Array = []
	var _lens: Array = []       # je Kontur die Längen bis zum Punkt i
	var _total := 0.0
	var _drawn := 0.0           # gezeichnete Länge

	func set_contours(conts: Array) -> void:
		_polys = conts
		_lens = []
		_total = 0.0
		for c: PackedVector2Array in conts:
			var l := PackedFloat32Array()
			var s := 0.0
			l.append(0.0)
			for i in range(1, c.size()):
				s += c[i].distance_to(c[i - 1])
				l.append(s)
			_lens.append(l)
			_total += s

	## `p`: Anteil 0..1 der gesamten Kontur. Die Stiftspitze sitzt auf dem
	## letzten gezeichneten Punkt.
	func set_progress(p: float) -> void:
		_drawn = clampf(p, 0.0, 1.0) * _total
		if _polys.is_empty() or _drawn <= 0.0:
			return
		var rest := _drawn
		for i in _polys.size():
			var l: PackedFloat32Array = _lens[i]
			var tail: float = l[l.size() - 1]
			if rest <= tail or i == _polys.size() - 1:
				pencil_pos = _point_at(_polys[i], l, minf(rest, tail))
				return
			rest -= tail

	static func _point_at(c: PackedVector2Array, l: PackedFloat32Array, at: float) -> Vector2:
		var lo := 0
		var hi := l.size() - 1
		while hi - lo > 1:
			var mid := (lo + hi) / 2
			if l[mid] <= at:
				lo = mid
			else:
				hi = mid
		var span := l[hi] - l[lo]
		return c[lo].lerp(c[hi], 0.0 if span <= 0.0 else (at - l[lo]) / span)

	func _draw() -> void:
		_draw_crumbs()
		_draw_line()
		if fill_on:
			_draw_hatch()
		if eraser_on and eraser_tex != null:
			var s := 0.3 * h / ERASER_LEN
			draw_set_transform(eraser_pos, eraser_rot, Vector2(s, s))
			draw_texture(eraser_tex, -ERASER_FACE)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if pencil_on and pencil_tex != null:
			var s2 := 0.34 * h / PENCIL_LEN
			draw_set_transform(pencil_pos, pencil_rot, Vector2(s2, s2))
			draw_texture(pencil_tex, -PENCIL_TIP)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_crumbs() -> void:
		if crumb_alpha <= 0.0:
			return
		for c: Array in crumbs:
			var ts: float = c[0]
			if t_crumb < ts:
				continue
			var tau := t_crumb - ts
			var p0: Vector2 = c[1]
			var v: Vector2 = c[2]
			var g: float = c[3]
			var floor_y: float = c[4]
			var landing: float = c[5]
			var s := minf(tau, landing)
			var pos := Vector2(p0.x + v.x * s, p0.y + v.y * s + 0.5 * g * s * s)
			if landing > 0.0 and tau >= landing:
				pos.y = floor_y
			var col: Color = c[7]
			col.a = crumb_alpha * 0.95
			draw_circle(pos, c[6], col)

	func _draw_line() -> void:
		if _polys.is_empty() or _drawn <= 0.0 or line_alpha <= 0.0:
			return
		var width := maxf(2.0, 0.02 * h)
		var col := Color(LINE_COLOR, line_alpha)
		var rest := _drawn
		for i in _polys.size():
			var c: PackedVector2Array = _polys[i]
			var l: PackedFloat32Array = _lens[i]
			var tail: float = l[l.size() - 1]
			var upto := minf(rest, tail)
			if upto > 0.0:
				var pts := PackedVector2Array()
				var j := 0
				while j < l.size() and l[j] <= upto:
					pts.append(c[j])
					j += 1
				if j < l.size():
					pts.append(_point_at(c, l, upto))
				if pts.size() > 1:
					draw_polyline(pts, col, width, true)
					draw_circle(pts[0], width * 0.5, col)
					draw_circle(pts[pts.size() - 1], width * 0.5, col)
			rest -= tail
			if rest <= 0.0:
				break

	## Kurze schräge Striche an der Front der Füllung, nur innerhalb der Figur.
	func _draw_hatch() -> void:
		var n := 15
		var col := Color(LINE_COLOR, 0.55)
		var w := maxf(1.5, 0.012 * h)
		for i in n:
			var xn := (float(i) / float(n - 1) - 0.5) * 0.74
			for row in 2:
				var yn := fill_front + fill_tilt * (xn - fill_ex) + 0.035 + 0.05 * float(row) + 0.012 * sin(float(i) * 2.3)
				var p := Vector2(xn * h, (yn - 1.0) * h)
				if inside.is_valid() and not bool(inside.call(p)):
					continue
				var r := 0.022 * h
				draw_line(p + Vector2(-r, r), p + Vector2(r, -r), col, w, true)
