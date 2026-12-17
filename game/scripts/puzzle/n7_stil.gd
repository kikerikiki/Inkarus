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
