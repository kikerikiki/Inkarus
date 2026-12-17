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

# ---------------------------------------------------------------- Strang R (Raumebenen)

## Der Tintenfresser aus dem alten Abschlussgrund von Welt 1 (w01_12), freigestellt, 1080 x 560,
## oben bündig auf dem Schirm wie der alte Grund (`cover_top`).
const TINTENFRESSER := "res://textures/n7/hintergrund/welt1_tintenfresser.png"
## Schriftrolle, Brandloch (Welt 2).
const ROLLE := "res://textures/n7/welt2_rolle/rolle.webp"
const BRANDLOCH_MASKE := "res://textures/n7/welt2_rolle/brandloch_oval_maske.png"
const BRANDLOCH_RAND := "res://textures/n7/welt2_rolle/brandloch_oval_rand.png"
## Maße der Vorlage: Zelle 136 px. Alle Maße des Auftrags (px) gelten für diese Zelle und werden auf
## die Spielzelle (PuzzleGrid.CELL_SIZE) umgerechnet.
const VORLAGE_ZELLE := 136.0
## Regenfarbe Welt 4.
const REGEN_FARBE := Color("#96aad0")

## Die Welt (1 bis 5), deren Optik ein Thema zeigt: aus dem Dateinamen `world_N.tres`.
static func welt_of(theme: Resource) -> int:
	if theme == null:
		return 1
	var p := theme.resource_path.get_file().get_basename()   # world_3
	if p.begins_with("world_") and p.substr(6).is_valid_int():
		return clampi(int(p.substr(6)), 1, 5)
	return 1

## Auftragsmaß (px bei Zelle 136) in Spielpunkten.
static func px(v: float) -> float:
	return v * 72.0 / VORLAGE_ZELLE

## Anzahl Brandlöcher der Schriftrolle in Welt 2 nach Fortschritt: Level 1 = 0, letztes Level des
## Hauptpfads = 5, dazwischen gleichmäßig steigend. Bonuslevel (und alles darüber) = 5.
static func brandloecher(level_number: int, first: int, last: int) -> int:
	if last <= first:
		return 0
	return clampi(roundi(5.0 * float(level_number - first) / float(last - first)), 0, 5)

static func tex(path: String) -> Texture2D:
	return load(path) as Texture2D
