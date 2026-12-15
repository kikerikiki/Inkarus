class_name ArcMask
extends RefCounted

## Lauf T8, B2/B3 (Runde 2): Masken der SICHTBAREN Pixel für die Ausweichbahnen (ShotArc).
## Eine Maske ist ein Dictionary {x0, n, top, bot}: n Spalten à STEP Pixel ab x0
## (relativ zum Ankerpunkt), je Spalte der oberste und der unterste sichtbare Pixel.
## Gemessen wird am echten Bild (Alpha >= FigureBounds.ALPHA), im Maßstab und in der
## Drehung, in der es gezeichnet wird. Reine Darstellung.

## Breite einer Spalte in Pixeln des Spiels.
const STEP := 3.0
## Schrittweite beim Einlesen der Bildpixel (2 = jeder zweite Pixel; bei Maßstab ~0,5 dicht genug).
const PIXEL_STRIDE := 2

static var _img: Dictionary = {}
static var _pts: Dictionary = {}
static var _cache: Dictionary = {}

static func new_mask(x0: float, n: int) -> Dictionary:
	var top := PackedFloat32Array()
	top.resize(n)
	top.fill(INF)
	var bot := PackedFloat32Array()
	bot.resize(n)
	bot.fill(-INF)
	return {"x0": x0, "n": n, "top": top, "bot": bot}

## Eine Spalte voll: Kasten oder ganze Zelle.
static func box(x0: float, x1: float, y0: float, y1: float) -> Dictionary:
	var n := int(ceil((x1 - x0) / STEP))
	var top := PackedFloat32Array()
	top.resize(n)
	top.fill(y0)
	var bot := PackedFloat32Array()
	bot.resize(n)
	bot.fill(y1)
	return {"x0": x0, "n": n, "top": top, "bot": bot}

static func is_empty(m: Dictionary) -> bool:
	for v in (m["top"] as PackedFloat32Array):
		if v != INF:
			return false
	return true

## Zeilen und Spalten sichtbarer Pixel von `tex` (ein Bild oder ein Atlas-Ausschnitt), in Pixeln ab
## der linken oberen Ecke des Bildes, Mitte des Pixels. Einmal je Bild.
static func visible_points(tex: Texture2D) -> PackedVector2Array:
	var job := PointsJob.new(tex)
	while not job.done:
		job.step()
	return job.out

## Lauf W1, Strang D: Zeilen je Schritt beim Einlesen der Bildpixel in kleinen Schritten.
const SCAN_ROWS := 12
## Größte Zeit eines Ladeteilschritts (Messung).
static var load_worst_us := 0
static var load_by_phase := {}
## Nur während `ArcPlans.tick` an: dort darf das Lesen aus der Grafikkarte im Hintergrund laufen.
static var allow_thread := false
## Laufende Lese-Aufgaben im Hintergrund. Jede muss abgewartet werden, auch wenn ihr Auftrag verworfen
## wurde (Raumwechsel, Tod, Verlassen); sonst kann Godot beim Beenden abstürzen.
static var _open_tasks: Array[int] = []

## Alle offenen Lese-Aufgaben abwarten (beim Leeren des Speichers und beim Verlassen der Szene).
static func drain_tasks() -> void:
	for t: int in _open_tasks:
		WorkerThreadPool.wait_for_task_completion(t)
	_open_tasks.clear()

## `visible_points` in Schritten (Bild entpacken, dann je SCAN_ROWS Zeilen), damit die Vorplanung ihre
## Zeit je Bild halten kann. Gleiche Punkte in gleicher Reihenfolge wie die Rechnung am Stück.
class PointsJob:
	extends RefCounted
	var out := PackedVector2Array()
	var done := false
	var _atlas: Texture2D
	var _region := Rect2i()
	var _key := ""
	var _phase := 0
	var _y := 0
	var _w := 0
	var _bytes := PackedByteArray()
	var _r := Rect2i()
	var _lim := 0

	func _init(tex: Texture2D) -> void:
		_atlas = tex
		_region = Rect2i(Vector2i.ZERO, Vector2i(tex.get_size()))
		if tex is AtlasTexture:
			_atlas = (tex as AtlasTexture).atlas
			_region = Rect2i((tex as AtlasTexture).region)
		_key = "%d|%s" % [_atlas.get_instance_id(), _region]
		if ArcMask._pts.has(_key):
			out = ArcMask._pts[_key]
			done = true

	var _img: Image
	var _got: Image
	var _task := -1
	var _t0 := 0

	func step() -> void:
		if done:
			return
		if _phase < 5 or _phase >= 6:
			_t0 = Time.get_ticks_usec()
			_load_step()
			var dt := Time.get_ticks_usec() - _t0
			ArcMask.load_worst_us = maxi(ArcMask.load_worst_us, dt)
			ArcMask.load_by_phase[_phase] = maxi(int(ArcMask.load_by_phase.get(_phase, 0)), dt)
			return
		var y_end := mini(_y + ArcMask.SCAN_ROWS * ArcMask.PIXEL_STRIDE, _r.end.y)
		while _y < y_end:
			var x := _r.position.x
			while x < _r.end.x:
				if _bytes[(_y * _w + x) * 4 + 3] >= _lim:
					out.append(Vector2(float(x - _region.position.x) + 0.5, float(_y - _region.position.y) + 0.5))
				x += ArcMask.PIXEL_STRIDE
			_y += ArcMask.PIXEL_STRIDE
		if _y >= _r.end.y:
			_finish()

	## Das Bild laden und aufbereiten in fünf Teilschritten (aus der Grafikkarte holen, kopieren,
	## entpacken, umwandeln, Bytes nehmen), damit kein Schritt eine ganze große Bildfläche am Stück macht.
	func _load_step() -> void:
		if ArcMask._img.has(_atlas.get_instance_id()):
			_phase = 5
		else:
			match _phase:
				0:
					# Das Zurücklesen aus der Grafikkarte (`get_image`) hält im Fenster bis zu etwa 35 ms an, und das
					# lässt sich nicht in Schritte teilen. Es läuft darum als Aufgabe im Hintergrund; der Hauptfaden
					# fragt nur nach, ob sie fertig ist. Nur dieses eine Lesen läuft außerhalb des Hauptfadens.
					if not ArcMask.allow_thread:
						# Wer am Stück rechnet (Tests, Werkzeuge), blockiert den Hauptfaden; der Hintergrund
						# bräuchte ihn zum Lesen. Dann wird gleich hier gelesen.
						_img = FigureBounds._image_of(_atlas)
						_phase = 1 if _img != null and not _img.is_empty() else 6
					elif FigureBounds._images.has(_atlas.get_instance_id()):
						_img = FigureBounds._images[_atlas.get_instance_id()]
						_phase = 1 if _img != null and not _img.is_empty() else 6
					else:
						var tex := _atlas
						_task = WorkerThreadPool.add_task(func() -> void: _got = tex.get_image())
						ArcMask._open_tasks.append(_task)
						_phase = 10
				10:
					if not WorkerThreadPool.is_task_completed(_task):
						return
					WorkerThreadPool.wait_for_task_completion(_task)
					ArcMask._open_tasks.erase(_task)
					var im: Image = _got
					_got = null
					if im == null or im.is_empty() or im.get_size() != Vector2i(_atlas.get_size()):
						im = null
						if _atlas.resource_path != "" and FileAccess.file_exists(_atlas.resource_path):
							im = Image.load_from_file(ProjectSettings.globalize_path(_atlas.resource_path))
					if im != null and im.is_compressed():
						im.decompress()
					FigureBounds._images[_atlas.get_instance_id()] = im
					_img = im
					_phase = 1 if im != null and not im.is_empty() else 6
				6:
					ArcMask._img[_atlas.get_instance_id()] = []
					_phase = 5
				1:
					_img = _img.duplicate() as Image
					_phase = 2
				2:
					if _img.is_compressed():
						_img.decompress()
					_phase = 3
				3:
					if _img.get_format() != Image.FORMAT_RGBA8:
						_img.convert(Image.FORMAT_RGBA8)
					_phase = 4
				4:
					ArcMask._img[_atlas.get_instance_id()] = [_img.get_width(), _img.get_height(), _img.get_data()]
					_img = null
					_phase = 5
		if _phase != 5:
			return
		var d := ArcMask._data(_atlas)
		if d.is_empty():
			_finish()
			return
		_w = d[0]
		var h: int = d[1]
		_bytes = d[2]
		_lim = int(FigureBounds.ALPHA * 255.0)
		_r = _region.intersection(Rect2i(0, 0, _w, h))
		_y = _r.position.y
		if _y >= _r.end.y:
			_finish()

	func _finish() -> void:
		ArcMask._pts[_key] = out
		done = true

## Eine Maske aus mehreren Bildern in Schritten: je Eintrag [Bild, Abbildung, halbe Pixelgröße] erst die
## Punkte einlesen (PointsJob), dann einzeichnen. `store`/`store_key`: wohin das Ergebnis kommt.
class MaskJob:
	extends RefCounted
	var m: Dictionary
	var done := false
	var items: Array = []
	var store: Dictionary
	var store_key: Variant = null
	var fallback_box := false
	var _i := 0
	var _pj: PointsJob

	func _init(x0: float, n: int, items_: Array) -> void:
		m = ArcMask.new_mask(x0, n)
		items = items_
		if items.is_empty():
			_finish()

	func step() -> void:
		if done:
			return
		var it: Array = items[_i]
		if _pj == null:
			_pj = PointsJob.new(it[0])
			if not _pj.done:
				_pj.step()
				return
		elif not _pj.done:
			_pj.step()
			return
		ArcMask.add_points(m, _pj.out, it[1], it[2])
		_pj = null
		_i += 1
		if _i >= items.size():
			_finish()

	func _finish() -> void:
		done = true
		if fallback_box and ArcMask.is_empty(m):
			var cs := PuzzleGrid.CELL_SIZE
			m = ArcMask.box(0.0, cs, 0.0, cs)
		if store_key != null:
			store[store_key] = m

## Mehrere Masken nacheinander (die Bilder einer Animation); das Ergebnis geht als Liste in `_cache`.
class FigureJob:
	extends RefCounted
	var jobs: Array = []
	var done := false
	var _i := 0
	var _key := ""

	func _init(key: String, jobs_: Array) -> void:
		_key = key
		jobs = jobs_
		if jobs.is_empty():
			_finish()

	func step() -> void:
		if done:
			return
		var j: MaskJob = jobs[_i]
		j.step()
		if j.done:
			_i += 1
			if _i >= jobs.size():
				_finish()

	func _finish() -> void:
		done = true
		var out: Array = []
		for j: MaskJob in jobs:
			out.append(j.m)
		ArcMask._cache[_key] = out

static func _data(atlas: Texture2D) -> Array:
	var id := atlas.get_instance_id()
	if _img.has(id):
		return _img[id]
	var out: Array = []
	var img: Image = FigureBounds._image_of(atlas)
	if img != null and not img.is_empty():
		var c := img.duplicate() as Image
		if c.is_compressed():
			c.decompress()
		if c.get_format() != Image.FORMAT_RGBA8:
			c.convert(Image.FORMAT_RGBA8)
		out = [c.get_width(), c.get_height(), c.get_data()]
	_img[id] = out
	return out

## Die Punkte `pts` unter `xf` in die Maske einzeichnen. `half`: halbe Pixelgröße im Spiel.
static func add_points(m: Dictionary, pts: PackedVector2Array, xf: Transform2D, half: float) -> void:
	var x0: float = m["x0"]
	var n: int = m["n"]
	var top: PackedFloat32Array = m["top"]
	var bot: PackedFloat32Array = m["bot"]
	for p in pts:
		var w := xf * p
		var k := int(floor((w.x - x0) / STEP))
		if k < 0 or k >= n:
			continue
		if w.y - half < top[k]:
			top[k] = w.y - half
		if w.y + half > bot[k]:
			bot[k] = w.y + half
	m["top"] = top
	m["bot"] = bot

## Vereinigung (Spalte für Spalte) zweier Masken mit gleichem x0 und n.
static func union(a: Dictionary, b: Dictionary) -> Dictionary:
	var m := new_mask(a["x0"], a["n"])
	var ta: PackedFloat32Array = a["top"]
	var tb: PackedFloat32Array = b["top"]
	var ba: PackedFloat32Array = a["bot"]
	var bb: PackedFloat32Array = b["bot"]
	var t: PackedFloat32Array = m["top"]
	var bo: PackedFloat32Array = m["bot"]
	for k in int(a["n"]):
		t[k] = minf(ta[k], tb[k])
		bo[k] = maxf(ba[k], bb[k])
	m["top"] = t
	m["bot"] = bo
	return m

## Maske einer Bildfolge (Frames `tex`) mit der Abbildung `xf` (Pixel im Bild -> Ankerraum).
static func of_textures(texs: Array, x0: float, n: int, xf: Transform2D, half: float) -> Dictionary:
	var m := new_mask(x0, n)
	for t: Texture2D in texs:
		add_points(m, visible_points(t), xf, half)
	return m

## Streifen der Objekte (144 px je Bild, Zelle 72 px): Vereinigung aller Bilder, in der Zelle
## ab der linken oberen Ecke, um die Zellmitte um `angle` gedreht (Stacheln an Decke und Wand).
static func strip_in_cell(strips: Array, angle: float) -> Dictionary:
	var job := strip_job(strips, angle)
	if job != null:
		while not job.done:
			job.step()
	return _cache["strip|%s|%.3f" % [strips, angle]]

static func strip_cached(strips: Array, angle: float) -> bool:
	return _cache.has("strip|%s|%.3f" % [strips, angle])

## Der Bau von `strip_in_cell` in Schritten (null, wenn schon im Speicher).
static func strip_job(strips: Array, angle: float) -> MaskJob:
	var key := "strip|%s|%.3f" % [strips, angle]
	if _cache.has(key):
		return null
	var cs := PuzzleGrid.CELL_SIZE
	var items: Array = []
	for strip: String in strips:
		var tex := ObjectArt.tex(strip)
		if tex == null:
			continue
		var fn := ObjectArt.frames(strip)
		var fw := float(tex.get_width()) / float(fn)
		var k := cs / fw
		var xf := Transform2D(angle, Vector2(cs, cs) * 0.5) * Transform2D(Vector2(k, 0), Vector2(0, k), Vector2(-cs, -cs) * 0.5)
		for f in fn:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(fw * float(f), 0.0, fw, float(tex.get_height()))
			items.append([at, xf, 0.5 * k * float(PIXEL_STRIDE)])
	var job := MaskJob.new(0.0, int(ceil(cs / STEP)), items)
	job.fallback_box = true
	job.store = _cache
	job.store_key = key
	if job.done:
		# keine Bilder: ganze Zelle (wie früher), `_finish` lief schon im Aufbau
		job.m = box(0.0, cs, 0.0, cs) if is_empty(job.m) else job.m
		_cache[key] = job.m
	return job

static func full_cell() -> Dictionary:
	if not _cache.has("full"):
		var cs := PuzzleGrid.CELL_SIZE
		_cache["full"] = box(0.0, cs, 0.0, cs)
	return _cache["full"]

## Bilder einer Figur-Animation, je Bild eine Maske um die Position des Nodes. Gespiegelt
## wird, wenn `scale.x` negativ ist. Ergebnis: Array von Masken, [] ohne die Animation.
static func figure_frames(spr: AnimatedSprite2D, anim: StringName, mirrored: bool,
		pos: Vector2 = Vector2(INF, INF)) -> Array:
	var sf := spr.sprite_frames
	if sf == null or not sf.has_animation(anim):
		return []
	var job := figure_job(spr, anim, mirrored, pos)
	if job != null:
		while not job.done:
			job.step()
	return _cache[_figure_key(spr, anim, mirrored, pos)]

static func _figure_key(spr: AnimatedSprite2D, anim: StringName, mirrored: bool, pos: Vector2) -> String:
	var at_pos := spr.position if pos.x == INF else pos
	return "fig|%d|%s|%s|%s|%s|%s" % [spr.sprite_frames.get_instance_id(), anim, mirrored, spr.scale, spr.offset, at_pos]

## Der Bau von `figure_frames` in Schritten (null, wenn schon im Speicher oder ohne die Animation).
static func figure_job(spr: AnimatedSprite2D, anim: StringName, mirrored: bool,
		pos: Vector2 = Vector2(INF, INF)) -> FigureJob:
	var sf := spr.sprite_frames
	if sf == null or not sf.has_animation(anim):
		return null
	var key := _figure_key(spr, anim, mirrored, pos)
	if _cache.has(key):
		return null
	var at_pos := spr.position if pos.x == INF else pos
	var sx := absf(spr.scale.x) * (-1.0 if mirrored else 1.0)
	var sy := absf(spr.scale.y)
	var jobs: Array = []
	for i in sf.get_frame_count(anim):
		var tex := sf.get_frame_texture(anim, i)
		var c := tex.get_size() * 0.5
		var org := at_pos + Vector2(sx, sy) * (spr.offset - c)
		var xf := Transform2D(Vector2(sx, 0), Vector2(0, sy), org)
		jobs.append(MaskJob.new(-64.0, int(128.0 / STEP), [[tex, xf, 0.5 * sy * float(PIXEL_STRIDE)]]))
	return FigureJob.new(key, jobs)

## Das Geschoss (ink_shot, alle Bilder vereinigt) in Richtung `dir`, nach EchoSprite/ShotFx
## gezeichnet: Maßstab art_scale * SHOT_SCALE, gedreht in Flugrichtung, bei Richtung nach links
## vertikal gespiegelt. Auf 15-Grad-Stufen gerundet (`angle_bin`).
static func shot(dir: Vector2) -> Dictionary:
	return shot_in(shot_table(), dir)

## Die Tabelle der Geschoss-Masken des Skins (eine Suche je Plan statt je Probe).
static func shot_table() -> Dictionary:
	var id := str(Skins.current()["id"])
	if not _shots.has(id):
		_shots[id] = {}
	return _shots[id]

static func shot_in(tbl: Dictionary, dir: Vector2) -> Dictionary:
	var bin := roundi(dir.angle() / (PI / 12.0))
	var flip := dir.x < 0.0
	var key := bin * 2 + (1 if flip else 0)
	if tbl.has(key):
		return tbl[key]
	var job := shot_job(tbl, dir)
	while not job.done:
		job.step()
	return tbl[key]

## Der Bau einer Geschoss-Maske in Schritten (null, wenn schon in `tbl`).
static func shot_job(tbl: Dictionary, dir: Vector2) -> MaskJob:
	var bin := roundi(dir.angle() / (PI / 12.0))
	var flip := dir.x < 0.0
	var key := bin * 2 + (1 if flip else 0)
	if tbl.has(key):
		return null
	var job := _build_shot(bin, flip)
	job.store = tbl
	job.store_key = key
	return job

static var _shots: Dictionary = {}

static func _build_shot(bin: int, flip: bool) -> MaskJob:
	var sf := EchoSprite.frames()
	var sc := EchoSprite.art_scale() * LevelAnimator.SHOT_SCALE
	var fy := -sc if flip else sc
	var xf := Transform2D(float(bin) * (PI / 12.0), Vector2.ZERO) * Transform2D(Vector2(sc, 0), Vector2(0, fy), Vector2.ZERO)
	var items: Array = []
	for i in sf.get_frame_count(EchoSprite.A_SHOT):
		var tex := sf.get_frame_texture(EchoSprite.A_SHOT, i)
		var c := tex.get_size() * 0.5
		var shifted := Transform2D(Vector2(1, 0), Vector2(0, 1), -c)
		items.append([tex, xf * shifted, 0.5 * sc * float(PIXEL_STRIDE)])
	return MaskJob.new(-24.0, int(48.0 / STEP), items)

# ---------------------------------------------------------------- Pixel (Diagnose)

## Sichtbare Pixel der Figur im Bild `i` der Animation, im Raum des Nodes (für Zählungen, nicht fürs Planen).
static func figure_pixels(spr: AnimatedSprite2D, anim: StringName, mirrored: bool, i: int,
		pos: Vector2) -> PackedVector2Array:
	var sf := spr.sprite_frames
	var tex := sf.get_frame_texture(anim, i)
	var sx := absf(spr.scale.x) * (-1.0 if mirrored else 1.0)
	var sy := absf(spr.scale.y)
	var org := pos + Vector2(sx, sy) * (spr.offset - tex.get_size() * 0.5)
	var xf := Transform2D(Vector2(sx, 0), Vector2(0, sy), org)
	var out := PackedVector2Array()
	for p in visible_points(tex):
		out.append(xf * p)
	return out

## Fläche, die ein Punkt von `figure_pixels` / `shot_pixels` vertritt (px²).
static func figure_cell_area(spr: AnimatedSprite2D) -> float:
	var s := absf(spr.scale.x) * float(PIXEL_STRIDE)
	return s * absf(spr.scale.y) * float(PIXEL_STRIDE)

## Die Pixel des Geschosses in Richtung `dir` (alle Bilder vereinigt, ein Punkt je sichtbarem Pixel).
static func shot_pixels(dir: Vector2) -> PackedVector2Array:
	var bin := roundi(dir.angle() / (PI / 12.0))
	var flip := dir.x < 0.0
	var sf := EchoSprite.frames()
	var sc := EchoSprite.art_scale() * LevelAnimator.SHOT_SCALE
	var fy := -sc if flip else sc
	var xf := Transform2D(float(bin) * (PI / 12.0), Vector2.ZERO) * Transform2D(Vector2(sc, 0), Vector2(0, fy), Vector2.ZERO)
	var seen: Dictionary = {}
	var out := PackedVector2Array()
	for i in sf.get_frame_count(EchoSprite.A_SHOT):
		var tex := sf.get_frame_texture(EchoSprite.A_SHOT, i)
		var c := tex.get_size() * 0.5
		for p in visible_points(tex):
			var w := xf * (p - c)
			var key := Vector2i(roundi(w.x), roundi(w.y))
			if not seen.has(key):
				seen[key] = true
				out.append(w)
	return out

static func shot_cell_area() -> float:
	var sc := EchoSprite.art_scale() * LevelAnimator.SHOT_SCALE
	return sc * sc * float(PIXEL_STRIDE * PIXEL_STRIDE)

## Die sichtbaren Pixel der Gefahr in ihrer Zelle als {Vector2i: true} (ein Pixel des Spiels je Eintrag).
static func strip_pixels(strips: Array, angle: float) -> Dictionary:
	var key := "pix|%s|%.3f" % [strips, angle]
	if _cache.has(key):
		return _cache[key]
	var cs := PuzzleGrid.CELL_SIZE
	var out: Dictionary = {}
	for strip: String in strips:
		var tex := ObjectArt.tex(strip)
		if tex == null:
			continue
		var fn := ObjectArt.frames(strip)
		var fw := float(tex.get_width()) / float(fn)
		var k := cs / fw
		var xf := Transform2D(angle, Vector2(cs, cs) * 0.5) * Transform2D(Vector2(k, 0), Vector2(0, k), Vector2(-cs, -cs) * 0.5)
		for f in fn:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(fw * float(f), 0.0, fw, float(tex.get_height()))
			for p in visible_points(at):
				var w := xf * p
				out[Vector2i(floori(w.x), floori(w.y))] = true
	_cache[key] = out
	return out
