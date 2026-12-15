class_name WorldIcon
extends Node2D

## Lauf N1, Strang K: Das Bild einer Welt auf der Weltkarte.
## Freie Welt: Bildfolge (360×440, 15 Bilder/s, Schleife), Bild für Bild geladen,
## ohne Atlas. Die Bilder kommen erst beim Öffnen der Weltkarte (im Hintergrund,
## das erste Bild steht sofort da) und gehen mit dem Knoten wieder weg.
## Gesperrte Welt: die Bleistiftskizze, unbewegt.
## „Bewegung reduzieren“: nur das erste Bild, nichts wird nachgeladen.
## Der Knoten sitzt auf der Icon-Mitte; Bildkoordinaten (180, 210) im Bild.

const ROOT := "res://textures/map/icons/"
const DIRS := {1: "welt1_notizbuch", 2: "welt2_wueste", 3: "welt3_origami",
	4: "welt4_regen", 5: "welt5_tusche"}
## Bilder je Folge (15 Bilder/s: 9 s, 3 s, 9 s, 2 s, 8 s). Gleiche Bilder liegen
## nur einmal als Datei da und stehen mehrere Bilder lang (WorldIconRuns).
const COUNT := {1: 135, 2: 45, 3: 135, 4: 30, 5: 120}
const FPS := 15.0
const FRAME := Vector2(360.0, 440.0)
const ORIGIN := Vector2(180.0, 210.0)

signal ready_to_play

var world := 0
var sketch: Sprite2D
var live: AnimatedSprite2D
var playing := false
var loaded := 0               # Dateien der Folge, die im Speicher liegen
var _tex: Dictionary = {}     # Dateinummer -> Bild
var _files: Array = []        # Dateinummern, in der Reihenfolge des ersten Auftretens
var _next := 0
var _requested := false

## Anzahl Bilder (nicht Dateien) der Folge.
static func frame_count(w: int) -> int:
	var n := 0
	for r: Array in WorldIconRuns.RUNS[w]:
		n += int(r[1])
	return n

## Dateinummern der Folge, jede einmal, in der Reihenfolge des ersten Auftretens.
static func files_of(w: int) -> Array:
	var out: Array = []
	for r: Array in WorldIconRuns.RUNS[w]:
		if not out.has(int(r[0])):
			out.append(int(r[0]))
	return out

static func frame_path(w: int, i: int) -> String:
	return "%s%s/%03d.webp" % [ROOT, DIRS[w], i]

static func sketch_path(w: int) -> String:
	return "%sgesperrt/welt%d_skizze.webp" % [ROOT, w]

## `open`: freie Welt. `with_sketch`: die Skizze liegt auch darunter (Welt, die
## gerade frei wird, blendet von ihr zum Gemalten). `animate`: Folge laden.
func setup(w: int, open: bool, with_sketch: bool, animate: bool) -> void:
	world = w
	name = "Icon%d" % w
	if not open or with_sketch:
		sketch = Sprite2D.new()
		sketch.name = "Sketch"
		sketch.texture = load(sketch_path(w)) as Texture2D
		sketch.centered = false
		sketch.offset = -ORIGIN
		add_child(sketch)
	if not open:
		return
	live = AnimatedSprite2D.new()
	live.name = "Live"
	live.centered = false
	live.offset = -ORIGIN
	_files = files_of(w)
	var first := int(_files[0])
	_tex[first] = load(frame_path(w, first)) as Texture2D
	_next = 1
	loaded = 1
	live.sprite_frames = _build(true)   # nur das erste Bild
	add_child(live)
	if animate and _files.size() > 1:
		_requested = true
		for i in range(1, _files.size()):
			ResourceLoader.load_threaded_request(frame_path(w, int(_files[i])))
		set_process(true)
	else:
		set_process(false)

func _ready() -> void:
	set_process(live != null and _requested)

## `first_only`: ein Bild, solange die Folge noch lädt (oder bei „Bewegung reduzieren“).
func _build(first_only: bool) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", FPS)
	sf.set_animation_loop("default", not first_only)
	if first_only:
		sf.add_frame("default", _tex[int(_files[0])])
		return sf
	for r: Array in WorldIconRuns.RUNS[world]:
		sf.add_frame("default", _tex[int(r[0])], float(r[1]))
	return sf

func _process(_delta: float) -> void:
	if live == null or not _requested:
		set_process(false)
		return
	var n := 0
	while _next < _files.size() and n < 64:
		var idx := int(_files[_next])
		var path := frame_path(world, idx)
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			break
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_tex[idx] = ResourceLoader.load_threaded_get(path) as Texture2D
		else:
			_tex[idx] = load(path) as Texture2D
		_next += 1
		n += 1
	loaded = _tex.size()
	if _next >= _files.size():
		_requested = false
		live.sprite_frames = _build(false)
		live.play("default")
		playing = true
		set_process(false)
		ready_to_play.emit()

func is_complete() -> bool:
	return live != null and _next >= _files.size() and not _requested

## Skizze (1 - a) und Gemaltes (a); nur für eine Welt, die gerade frei wird.
func set_painted(a: float) -> void:
	if sketch != null:
		sketch.modulate.a = 1.0 - a if live != null else 1.0
	if live != null:
		live.modulate.a = a

## Gibt die Bilder frei (auch die, die noch im Hintergrund geladen werden).
func release() -> void:
	if live != null:
		live.stop()
		live.sprite_frames = null
	if _requested:
		for i in range(_next, _files.size()):
			ResourceLoader.load_threaded_get(frame_path(world, int(_files[i])))
	_requested = false
	_tex.clear()
	loaded = 0
	playing = false
	set_process(false)

func _exit_tree() -> void:
	release()
