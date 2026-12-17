extends RefCounted

## Lauf N10, Strang K: Pfeile in die Kartenbilder einbacken (nur Werkzeug, nicht im Spiel).
## Die Masken liegen unter tools/dev/pfeile/ (weiß mit Alpha, gelieferte Bilder, nie verändert).
## Beim Backen: Maske auf die Strichdicke des fertigen Bildes skalieren, spiegeln, drehen, in `ui_tinte`
## der Welt färben, Lichthof `#fcf6e6` (Maske um HALO_PX erweitert) darunter, alles in das 480 x 300 Bild.
##
## Ein Eintrag im Katalog (`pfeile` einer Karte):
##   {"b": "gerade|bogen|zurueck|hoch|fall|tipp",
##    "z": [x, y],        Mitte des Pfeils in Zellkoordinaten des Raums (ganze Zahl = Mitte der Zelle)
##    "r": 0,             Drehung in Grad im Uhrzeigersinn (nach dem Spiegeln)
##    "sx": true,         waagerecht spiegeln (vor dem Drehen)
##    "sy": true,         senkrecht spiegeln (vor dem Drehen)
##    "g": 1.0,           Größe, 1.0 = Strichdicke DICKE_PX (gleichmäßig skaliert)
##    "h": 0}             Teil des Bildes (bei zweigeteilten Karten 0 links, 1 rechts)
## Grundrichtungen der Masken: gerade nach rechts; bogen von links unten nach rechts unten (Bogen oben);
## zurueck (gestrichelt) von rechts unten nach links unten (Bogen oben, Spitze links); hoch von unten nach
## rechts oben (Knick); fall nach unten; tipp ein Ring mit Punkt.

const DIR := "res://../tools/dev/pfeile/"
const HALO_FARBE := Color("#fcf6e6")
const HALO_PX := 6.0
## Strichdicke im fertigen Bild (Bildpunkte bei g = 1).
const DICKE_PX := 10.0
## Datei, gemessene Strichdicke der Maske (Bildpunkte im 512er Original).
const BILDER := {
	"gerade": ["pfeil_gerade.png", 28.0],
	"bogen": ["pfeil_bogen.png", 24.0],
	"zurueck": ["pfeil_zurueck.png", 21.0],
	"hoch": ["pfeil_hoch.png", 24.0],
	"fall": ["pfeil_fall.png", 24.0],
	"tipp": ["tipp.png", 8.0],
}

static var _cache: Dictionary = {}

static func lade(name: String) -> Image:
	if not _cache.has(name):
		var f: String = BILDER[name][0]
		var img := Image.load_from_file(ProjectSettings.globalize_path(DIR + f))
		img.convert(Image.FORMAT_RGBA8)
		_cache[name] = img
	return _cache[name]

## Maske (RGBA8, nur Alpha zählt) in Bildpunkten des fertigen Bildes, gespiegelt und gedreht.
static func maske(p: Dictionary) -> Image:
	var name: String = p["b"]
	var k: float = DICKE_PX / float(BILDER[name][1]) * float(p.get("g", 1.0))
	var src: Image = lade(name).duplicate()
	src.resize(maxi(2, roundi(src.get_width() * k)), maxi(2, roundi(src.get_height() * k)), Image.INTERPOLATE_LANCZOS)
	if p.get("sx", false):
		src.flip_x()
	if p.get("sy", false):
		src.flip_y()
	var deg := float(p.get("r", 0.0))
	return src if is_zero_approx(deg) else drehen(src, deg)

static func drehen(src: Image, deg: float) -> Image:
	var w := src.get_width()
	var h := src.get_height()
	var rad := deg_to_rad(deg)
	var c := cos(rad)
	var sn := sin(rad)
	var nw := int(ceil(absf(w * c) + absf(h * sn))) + 2
	var nh := int(ceil(absf(w * sn) + absf(h * c))) + 2
	var sd: PackedByteArray = src.get_data()
	var out := PackedByteArray()
	out.resize(nw * nh * 4)
	for y in nh:
		for x in nw:
			var dx := x + 0.5 - nw * 0.5
			var dy := y + 0.5 - nh * 0.5
			var fx := dx * c + dy * sn + w * 0.5 - 0.5
			var fy := -dx * sn + dy * c + h * 0.5 - 0.5
			var x0 := floori(fx)
			var y0 := floori(fy)
			var tx := fx - x0
			var ty := fy - y0
			var a := 0.0
			for j in 2:
				for i in 2:
					var xx := x0 + i
					var yy := y0 + j
					if xx < 0 or yy < 0 or xx >= w or yy >= h:
						continue
					var wgt := (tx if i == 1 else 1.0 - tx) * (ty if j == 1 else 1.0 - ty)
					a += wgt * float(sd[(yy * w + xx) * 4 + 3])
			var o := (y * nw + x) * 4
			out[o] = 255
			out[o + 1] = 255
			out[o + 2] = 255
			out[o + 3] = clampi(roundi(a), 0, 255)
	return Image.create_from_data(nw, nh, false, Image.FORMAT_RGBA8, out)

static func faerben(mask: Image, farbe: Color) -> Image:
	var d: PackedByteArray = mask.get_data()
	var r := int(farbe.r8)
	var g := int(farbe.g8)
	var b := int(farbe.b8)
	for i in range(0, d.size(), 4):
		d[i] = r
		d[i + 1] = g
		d[i + 2] = b
	return Image.create_from_data(mask.get_width(), mask.get_height(), false, Image.FORMAT_RGBA8, d)

## Zellkoordinate -> Bildpunkt im fertigen Bild. `reg`: {x, y, w, h, fx, fy, wz} (Teil des Bildes, Mitte des
## Ausschnitts in Zellen, Breite des Ausschnitts in Zellen).
static func zelle_zu_bild(reg: Dictionary, cell: Vector2) -> Vector2:
	var k := float(reg["w"]) / float(reg["wz"])
	return Vector2(float(reg["x"]) + float(reg["w"]) * 0.5 + (cell.x - float(reg["fx"])) * k,
		float(reg["y"]) + float(reg["h"]) * 0.5 + (cell.y - float(reg["fy"])) * k)

## Rechteck eines Pfeils samt Lichthof im Bild (Bildpunkte) für eine Region.
static func rect_von(p: Dictionary, reg: Dictionary) -> Rect2i:
	var m := maske(p)
	var used := m.get_used_rect()
	var mitte: Vector2 = zelle_zu_bild(reg, Vector2(float(p["z"][0]), float(p["z"][1])))
	var pos := Vector2i((mitte - Vector2(used.get_center())).round())
	return Rect2i(pos + used.position, used.size).grow(int(HALO_PX))

## Abstand zum Bildrand (der Region), den ein Pfeil samt Lichthof mindestens haben muss.
const RAND_PX := 8

## Backt alle Pfeile in `img` (480 x 300, RGBA8). Gibt je Pfeil das Rechteck (Bildpunkte, mit Lichthof) zurück.
static func backen(img: Image, pfeile: Array, regionen: Array, tinte: Color) -> Array:
	var rects: Array = []
	for p: Dictionary in pfeile:
		var reg: Dictionary = regionen[int(p.get("h", 0))]
		var m := maske(p)
		var used := m.get_used_rect()
		var mitte: Vector2 = zelle_zu_bild(reg, Vector2(float(p["z"][0]), float(p["z"][1])))
		var pos := Vector2i((mitte - Vector2(used.get_center())).round())
		# Lichthof: die Silhouette mehrfach versetzt (Ring um den Strich), dann die Tinte darüber.
		var halo := faerben(m, HALO_FARBE)
		var rect := Rect2i(Vector2i.ZERO, m.get_size())
		for ring: Array in [[HALO_PX, 36], [HALO_PX * 0.6, 18], [HALO_PX * 0.3, 8]]:
			var rad: float = ring[0]
			var n: int = ring[1]
			for i in n:
				var an := TAU * float(i) / float(n)
				img.blend_rect(halo, rect, pos + Vector2i((Vector2(cos(an), sin(an)) * rad).round()))
		img.blend_rect(halo, rect, pos)
		img.blend_rect(faerben(m, tinte), rect, pos)
		rects.append(Rect2i(pos + used.position, used.size).grow(int(HALO_PX)))
	return rects
