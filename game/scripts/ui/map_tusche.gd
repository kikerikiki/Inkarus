class_name MapTusche
extends Node2D

## Lauf N5, Strang M (5.3): Die Levelkarte von Welt 5 „Tuschebild“. Das Kartenbild
## (`textures/map/w5_karte.webp`, 1080 x 3840: unten See mit Lotus, in der Mitte Tal mit Bambus
## und Nebel, oben Tuscheberge und Morgenhimmel mit Sonne) ersetzt das alte Blatt aus
## Strichen (Vögel, Wolke, Sonne sind weg). Es wird auf die Breite des Schirms eingepasst;
## ist die Karte höher als das Bild, geht oben der Himmel in seiner Farbe weiter (die oberste
## Bildzeile, gestreckt), unten (unter der Startleiste) das Wasser. Der Frosch sitzt auf dem
## großen Seerosenblatt bei (260, 3520) in Bildkoordinaten (`MapFrog`).

const WORLD := 5
const IMG := "res://textures/map/w5_karte.webp"
const RAND := "res://textures/map/w5_karte_rand.png"
const IMG_SIZE := Vector2(1080, 3840)
const FROG_AT := Vector2(260, 3520)

## Die Knoten der 13 Level in Bildkoordinaten: unten Level 1 auf dem See, im Zickzack
## nach oben bis zum Abschluss unter der Sonne (12), das Bonuslevel (13) abseits links. Das Blatt des Frosches (links, 3520) bleibt frei.
const NODES := {
	"w05_01": Vector2(650, 3660), "w05_02": Vector2(850, 3400), "w05_03": Vector2(590, 3170),
	"w05_04": Vector2(310, 2900), "w05_05": Vector2(620, 2670), "w05_06": Vector2(870, 2420),
	"w05_07": Vector2(560, 2180), "w05_08": Vector2(260, 1940), "w05_09": Vector2(560, 1700),
	"w05_10": Vector2(850, 1450), "w05_11": Vector2(470, 1210), "w05_12": Vector2(660, 830),
	"w05_13": Vector2(170, 1090),
}

static var _tex: Texture2D
static var _rand: Texture2D

var k := 1.0                 # Schirmpunkte je Bildpunkt
var image_top := 0.0         # Oberkante des Bildes im Inhalt der Karte
var width := 720.0
var content_height := 1280.0
var frog: MapFrog
## Lauf N6, E: die Stücke von „Neuer Morgen“ über dem Kartenbild.
var pieces: MapPieces

static func texture() -> Texture2D:
	if _tex == null:
		_tex = load(IMG) as Texture2D
	return _tex

static func rand_texture() -> Texture2D:
	if _rand == null:
		_rand = load(RAND) as Texture2D
	return _rand

## Höhe des Bildes bei Breite `w`.
static func image_height(w: float) -> float:
	return IMG_SIZE.y * w / IMG_SIZE.x

## Ort eines Bildpunkts im Inhalt der Karte.
func to_content(p: Vector2) -> Vector2:
	return Vector2(p.x * k, image_top + p.y * k)

func node_points() -> Dictionary:
	var out := {}
	for id: String in NODES:
		out[id] = to_content(NODES[id])
	return out

## `p_top`: Oberkante des Bildes im Inhalt; das Bild reicht bis `p_top + Bildhöhe`.
func setup(p_width: float, p_content_height: float, p_top: float, bonus_from := "") -> void:
	name = "Tusche"
	show_behind_parent = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	width = p_width
	content_height = p_content_height
	image_top = p_top
	k = width / IMG_SIZE.x
	# Die Stücke liegen über dem Kartenbild, aber unter dem Frosch (Reihenfolge der Kinder).
	if pieces == null:
		pieces = MapPieces.new()
		add_child(pieces)
	pieces.position = Vector2(0.0, image_top)
	pieces.setup(width, bonus_from)
	if frog == null:
		frog = MapFrog.new()
		add_child(frog)
	frog.position = to_content(FROG_AT)
	frog.scale = Vector2(k, k)
	queue_redraw()

func _draw() -> void:
	var tex := texture()
	if tex == null:
		return
	var h := image_height(width)
	var edge := rand_texture()
	if image_top > 0.5 and edge != null:
		# oben setzt sich der Himmel in seiner Farbe fort (geglättete oberste Zeile, 64 x 4: Zeile 0)
		draw_texture_rect_region(edge, Rect2(0, 0, width, image_top + 1.0), Rect2(0, 0, 64, 1))
	var end := image_top + h
	if end < content_height - 0.5 and edge != null:
		draw_texture_rect_region(edge, Rect2(0, end - 1.0, width, content_height - end + 1.0), Rect2(0, 3, 64, 1))
	draw_texture_rect(tex, Rect2(0, image_top, width, h), false)
