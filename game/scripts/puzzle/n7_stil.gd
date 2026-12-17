class_name N7Stil
extends RefCounted

## Lauf N7: der gemalte Stil der Räume. Liest `data/n7_stil.json` (Farben je Welt, Karte,
## Knöpfe) und nennt die Pfade der gemalten Bilder unter `textures/n7/`. Reine Darstellung.
## `welt` ist immer die Welt, deren Optik der Raum zeigt (`PuzzleLevelData.appearance()`,
## sonst die eigene Welt des Levels), 1 bis 5.

const DIR := "res://textures/n7/"
const PATH := "res://data/n7_stil.json"
## Jedes Elementbild ist 192 x 192, die Spielzelle das mittlere Feld 128 x 128.
const ELEMENT_BILD := 192.0
const ELEMENT_ZELLE := 128.0

static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data = parsed
	return _data

static func welt(n: int) -> Dictionary:
	var w: Dictionary = data().get("welten", {})
	return w.get(str(clampi(n, 1, 5)), {})

static func farbe(n: int, key: String, fallback := Color.BLACK) -> Color:
	var v: Variant = welt(n).get(key, null)
	return Color(str(v)) if v != null else fallback

static func dunkel(n: int) -> Color:
	return farbe(n, "dunkel")

static func akzent(n: int) -> Color:
	return farbe(n, "akzent")

static func ui_tinte(n: int) -> Color:
	return farbe(n, "ui_tinte")

static func boden_farbe(n: int) -> Color:
	return farbe(n, "boden_farbe", Color.WHITE)

## Wand-Tönung samt Deckkraft im Alpha.
static func wand(n: int) -> Color:
	var c := farbe(n, "wand_farbe")
	c.a = float(welt(n).get("wand_deckkraft", 0.78))
	return c

static func karte() -> Dictionary:
	return data().get("karte", {})

static func knopf() -> Dictionary:
	return data().get("knopf", {})

static func hintergrund_pfad(n: int) -> String:
	return "%shintergrund/welt%d.webp" % [DIR, clampi(n, 1, 5)]

static func boden_pfad(n: int) -> String:
	return "%sboden/welt%d.webp" % [DIR, clampi(n, 1, 5)]

## Pfad eines Elementbilds der Welt, "" wenn es das Bild für diese Welt nicht gibt.
static func element_pfad(n: int, name: String) -> String:
	var p := "%selemente/welt%d/%s.png" % [DIR, clampi(n, 1, 5), name]
	return p if ResourceLoader.exists(p) else ""

static func strich_pfad(name: String) -> String:
	return "%sstriche/%s.png" % [DIR, name]

# ---------------------------------------------------------------- Bedienung (Teil 5)

## Die Maße in stil.json (Karte, Knöpfe) gelten für die Bezugsbreite 1080; das Spiel
## rechnet in 720 x 1280 (Stretch canvas_items).
const BEZUG_SKALA := 720.0 / 1080.0

static func ui_px(v: float) -> float:
	return v * BEZUG_SKALA

## Fläche der Levelkarte samt Deckkraft im Alpha.
static func karte_flaeche() -> Color:
	var k := karte()
	var c := Color(str(k.get("flaeche", "#fcf6e6")))
	c.a = float(k.get("deckkraft", 0.93))
	return c

static func karte_randbreite() -> float:
	return ui_px(float(karte().get("randbreite", 6)))

static func karte_eckenradius() -> float:
	return ui_px(float(karte().get("eckenradius", 34)))

static func knopf_ring() -> Color:
	return Color(str(knopf().get("ring", "#fcf6e6")))

static func knopf_ringbreite() -> float:
	return ui_px(float(knopf().get("ringbreite", 5)))
# ---------------------------------------------------------------- Lauf N7, Strang E (Elemente)

## Elemente, die alle Welten gemeinsam haben (je Welt ein eigenes Bild).
const ELEMENT_NAMEN := ["ausgang", "block", "dunkel", "faltboden", "haken", "koi", "platte",
	"stacheln", "tropfen", "waagschale", "wasser"]

## Alte Elemente ohne neues Bild, die eine dunkle Kontur von 2 px (in `dunkel` der Welt) bekommen,
## wenn sie auf dem neuen Boden schlecht zu lesen sind. Namen der Streifen (object_strips.json).
## Bewusst leer: Über Kontur entscheidet die Regie nach dem Zusammenführen. Ein Name genügt, dann
## zeichnet jeder StripSprite mit diesem Streifen die Kontur (Schalter je Element).
## Mögliche Namen: radiergummi, gefahr_rand, lichtkegel, lampe, laterne, presse_ruhe, presse_schlag,
## kaffeefleck, sand, sand_fest, duennes_papier, brocken, tintenfass, sticky_note, rift, zahnluecke,
## faltfrosch, strich_waagerecht, strich_leiter, bambus_spross, bambus_spitze, wolken_stopper.
const KONTUR: Array[String] = []
const KONTUR_PX := 2.0   # bei 136 px Zelle
## Nur für Tests: zusätzliche Namen, die jetzt Kontur tragen.
static var kontur_extra: Array[String] = []

static func kontur_an(strip: String) -> bool:
	return KONTUR.has(strip) or kontur_extra.has(strip)

static var _kontur_mats: Dictionary = {}

## Material der Kontur (Shader n7_kontur) in der dunklen Farbe der Welt.
static func kontur_material(n: int) -> ShaderMaterial:
	var k := clampi(n, 1, 5)
	if not _kontur_mats.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/n7_kontur.gdshader")
		m.set_shader_parameter("kontur_farbe", dunkel(k))
		_kontur_mats[k] = m
	return _kontur_mats[k]

static var _tex: Dictionary = {}

## Das Elementbild als Textur, null, wenn es für diese Welt keines gibt.
static func element_tex(n: int, name: String) -> Texture2D:
	var key := "%d/%s" % [n, name]
	if not _tex.has(key):
		var p := element_pfad(n, name)
		_tex[key] = load(p) as Texture2D if p != "" else null
	return _tex[key]

static func hat_element(n: int, name: String) -> bool:
	return n >= 1 and n <= 5 and element_tex(n, name) != null

## Welt, deren Elementbilder ein Raum zeigt: die Optik (`look`/`skin`), sonst die eigene Welt.
## 0 = keine (Testräume ohne Welt): dann bleiben die alten Bilder.
static func welt_des_raums(appearance: int, own_world: int) -> int:
	if appearance > 0:
		return clampi(appearance, 1, 5)
	return clampi(own_world, 1, 5) if own_world > 0 else 0

## Drehung (0, 90, 180, 270 Grad) der Dunkelheit je Zelle, fest pro Zelle.
static func dunkel_drehung(cell: Vector2i) -> float:
	var h := (cell.x * 73856093) ^ (cell.y * 19349663) ^ 0x5bd1e995
	return float(posmod(h >> 7, 4)) * PI * 0.5
