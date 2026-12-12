class_name SelectPicture
extends Node2D

## Lauf T6, B5 (Masterplan 7.5): Die Levelkarte zeigt den Stand der Welt als
## Bild. Die Zahl ist die der geschafften Level der Welt, das Bonuslevel zählt
## mit (0 bis 13):
##   Welt 1  `w1_heft_00..13`   das Heft: je geschafftem Level eine Kritzelei,
##                              unten rechts bleibt die Seite immer leer
##   Welt 2  `w2_rolle_00..13`  die Rolle brennt von unten weiter
##   Welt 3  die Kraniche an der Leine (CraneLine, Lauf T4), bleiben
##   Welt 4  `w4_blatt_00..13`  das Blatt wird vom Rand her dunkler
##   Welt 5  das Bild aus Strichen (PictureSheet)
##
## Lage: Das Bild steht fest unter der Kopfzeile, HINTER dem Pfad und den
## Knoten (der Karteninhalt scrollt darüber hinweg, `show_behind_parent`). Es
## deckt also nie einen Knoten, nimmt keine Tipps an und bleibt beim Scrollen
## stehen, damit der Stand immer zu sehen ist. Die Knoten bleiben Tippflächen.
## Wenn ein Level eben zum ersten Mal geschafft ist, blendet das neue Bild über
## das alte (nicht bei „Bewegung reduzieren“: dort sofort).

const DIR := "res://textures/map/auswahl/%s_%02d.png"
const NAMES := {1: "w1_heft", 2: "w2_rolle", 4: "w4_blatt"}
const SIZE := Vector2(1000, 640)
const MAX := 13
## Gezeichnete Breite und Oberkante auf dem Schirm (Entwurfsmaße 720 x 1280).
const WIDTH := 600.0
const TOP := 176.0
const FADE_SECONDS := 1.1

var world := 1
var count := 0
var _from := -1
var _mix := 1.0
var _tween: Tween
## Wie oft das Bild neu gewählt wurde (Tests).
var changes := 0

static func has_picture(w: int) -> bool:
	return NAMES.has(w)

## Geschaffte Level der Welt, Bonus eingerechnet.
static func count_for(w: int) -> int:
	var n := 0
	for id in LevelCatalog.ids_for_world(w):
		if GameState.is_solved(id):
			n += 1
	return clampi(n, 0, MAX)

static func path_for(w: int, n: int) -> String:
	return DIR % [NAMES[w], clampi(n, 0, MAX)]

## Das Rechteck auf dem Schirm.
static func rect() -> Rect2:
	return Rect2(Vector2((720.0 - WIDTH) * 0.5, TOP), SIZE * (WIDTH / SIZE.x))

static var _cache: Dictionary = {}

## Das Bild `n` der Welt; höchstens zwei bleiben im Speicher (je 2,5 MB).
static func tex(w: int, n: int) -> Texture2D:
	var path := path_for(w, n)
	if not _cache.has(path):
		if _cache.size() >= 2:
			_cache.erase(_cache.keys()[0])
		_cache[path] = load(path) as Texture2D
	return _cache[path]

func setup(p_world: int) -> void:
	world = p_world
	show_behind_parent = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	count = count_for(world)
	_from = -1
	_mix = 1.0
	queue_redraw()

## Ein Level ist eben zum ersten Mal geschafft: das alte Bild bleibt stehen und
## wird vom neuen überblendet.
func reveal_from(old_count: int) -> void:
	if ObjectArt.reduced() or old_count == count:
		return
	_from = old_count
	_mix = 0.0
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(v: float) -> void:
		_mix = v
		queue_redraw(), 0.0, 1.0, FADE_SECONDS)
	_tween.tween_callback(func() -> void:
		_from = -1
		_tween = null
		queue_redraw())

func _process(_delta: float) -> void:
	# fest auf dem Schirm, auch wenn der Karteninhalt scrollt
	var at := rect().position
	if global_position != at:
		global_position = at
	var now := count_for(world)
	if now != count and _tween == null:
		count = now
		changes += 1
		queue_redraw()

func _draw() -> void:
	var r := rect()
	var area := Rect2(Vector2.ZERO, r.size)
	if _from >= 0 and _mix < 1.0:
		draw_texture_rect(tex(world, _from), area, false)
	var t := tex(world, count)
	draw_texture_rect(t, area, false, Color(1, 1, 1, _mix if _from >= 0 else 1.0))
