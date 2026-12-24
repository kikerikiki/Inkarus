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
# ---------------------------------------------------------------- Lauf N9, Strang K (Erklärkarten)

## Heimatwelt einer Erklärkarte (die Welt ihres Bildes), 1 bis 5. Der Notizen-Bildschirm
## zeigt Karten aus allen Welten nebeneinander; Rand und Schrift tragen dort `ui_tinte`
## dieser Welt, passend zum Bild. Unbekannte Karte (oder "") = Welt 1.
static func karten_welt(id: String) -> int:
	var m: Dictionary = data().get("karten_welt", {})
	return clampi(int(m.get(id, 1)), 1, 5)

## Der Zettel: Fläche, Rand und Ecken wie die Levelkarte, Rand in `ui_tinte` der Welt.
## `alpha` blasst alles gemeinsam aus (noch nicht gesehene Karte).
static func zettel_style(welt: int, alpha := 1.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	var f := karte_flaeche()
	f.a *= alpha
	sb.bg_color = f
	sb.border_color = Color(ui_tinte(welt), alpha)
	sb.set_border_width_all(roundi(karte_randbreite()))
	sb.set_corner_radius_all(roundi(karte_eckenradius()))
	sb.anti_aliasing = true
	return sb

## Der Klebestreifen auf dem Zettel: ein Streifen in `ui_tinte` (Füllung) mit etwas dunklerer Kante.
static func zettel_streifen_fuellung(welt: int) -> Color:
	return Color(ui_tinte(welt), float(data().get("zettel", {}).get("streifen_deckkraft", 0.3)))

static func zettel_streifen_kante(welt: int) -> Color:
	return Color(ui_tinte(welt), float(data().get("zettel", {}).get("streifen_kante", 0.55)))

## Breite des dünnen Rahmens um das Kartenbild.
static func zettel_bildrahmen() -> float:
	return float(data().get("zettel", {}).get("bildrahmen", 2))

# ---------------------------------------------------------------- Lauf N7, Strang E (Elemente)

## Elemente, die alle Welten gemeinsam haben (je Welt ein eigenes Bild).
const ELEMENT_NAMEN := ["ausgang", "block", "dunkel", "faltboden", "haken", "koi", "platte",
	"stacheln", "tropfen", "waagschale", "wasser"]

## Alte Elemente ohne neues Bild, die eine dunkle Kontur von 2 px (in `dunkel` der Welt) bekommen,
## wenn sie auf dem neuen Boden schlecht zu lesen sind. Namen der Streifen (object_strips.json).
## Lauf N8: an für Sperrzone und Klebestreifen (beide sind gezeichnete Flächen, die Kontur ist dort
## ein Rahmen in `dunkel`; der Streifen `klebestreifen` auf dem Schiff trägt sie über den Shader). Ein Name genügt, dann
## zeichnet jeder StripSprite mit diesem Streifen die Kontur (Schalter je Element).
## Mögliche Namen: radiergummi, gefahr_rand, lichtkegel, lampe, laterne, presse_ruhe, presse_schlag,
## kaffeefleck, sand, sand_fest, duennes_papier, brocken, tintenfass, sticky_note, rift, zahnluecke,
## faltfrosch, strich_waagerecht, strich_leiter, bambus_spross, bambus_spitze, wolken_stopper.
const KONTUR: Array[String] = ["sperrzone", "klebestreifen"]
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

static var _tinte_mats: Dictionary = {}

## Lauf N10 R: Kante in `ui_tinte` der Welt (Shader n10_kante, Breite `KANTE_TINTE_PX` Bildpunkte des 192er Bilds),
## für das Weichpapier in Welt 4. Das Bild selbst bleibt unverändert, die Kante entsteht aus seiner Maske.
const KANTE_TINTE_PX := 2.0

static func kante_tinte_material(n: int) -> ShaderMaterial:
	var k := clampi(n, 1, 5)
	if not _tinte_mats.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/n10_kante.gdshader")
		m.set_shader_parameter("kante_farbe", ui_tinte(k))
		m.set_shader_parameter("breite", KANTE_TINTE_PX)
		_tinte_mats[k] = m
	return _tinte_mats[k]

static var _tex: Dictionary = {}

## Das Elementbild als Textur, null, wenn es für diese Welt keines gibt.
static func element_tex(n: int, name: String) -> Texture2D:
	if name == "tropfen":
		return FetzenArt.tex(n)   # Lauf N12 (A1): das Sammelstück ist ein Papierfetzen, Rand in ui_tinte der Welt
	var key := "%d/%s" % [n, name]
	if not _tex.has(key):
		var p := element_pfad(n, name)
		if p == "" and (name == "sand_fest" or name == "sand"):
			# Lauf N14/N15: das gemalte Sand (lose und fest) gibt es nur in Welt 2 und gilt unverändert in jeder Welt
			p = element_pfad(2, name)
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
# ---------------------------------------------------------------- Strang R (Raumebenen)

## Lauf N8: der gemalte große Tintenfresser von w01_12 (1080 x 900), oben und rechts bündig,
## auf voller Bildschirmbreite (`breite_oben`).
const TINTENFRESSER := "res://textures/n7/hintergrund/tintenfresser_gross.png"
## Lauf N8: Rauschen für den Rand-Shader (R fein, G grob) und der dunkle Rand von Welt 4.
const RAND_RAUSCHEN := "res://textures/n7/rand/rand_rauschen.png"
const DUNKEL_RAND := "res://textures/n7/welt4/dunkel_rand.png"
## Schriftrolle, Brandloch (Welt 2).
const ROLLE := "res://textures/n7/welt2_rolle/rolle.webp"
## Lauf N8: drei Formen (k = 0, 1, 2 -> Dateien 1 bis 3).
static func brandloch_maske(k: int) -> String:
	return "res://textures/n7/welt2_rolle/brandloch_maske_%d.png" % (clampi(k, 0, 2) + 1)

static func brandloch_rand(k: int) -> String:
	return "res://textures/n7/welt2_rolle/brandloch_rand_%d.png" % (clampi(k, 0, 2) + 1)

## Maße der Vorlage: Zelle 136 px. Alle Maße des Auftrags (px) gelten für diese Zelle und werden auf
## die Spielzelle (PuzzleGrid.CELL_SIZE) umgerechnet.
const VORLAGE_ZELLE := 136.0
## Regenfarbe Welt 4 (Lauf N8: heller, `#b4c6e8`), Deckkraft 40 % höher (gekappt bei 1), Strichbreite x 1,5.
const REGEN_FARBE := Color("#b4c6e8")
## Lauf N9: Über dem Boden dunkler, damit er auf dem hellen Boden zu sehen ist.
const REGEN_BODEN := Color("#4a5a86")
const REGEN_ALPHA_K := 1.4
const REGEN_BREITE_K := 1.5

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

## Lauf N8: Anzahl Brandlöcher der Schriftrolle in Welt 2 im Raum eines Levels (jeder Raum des Levels
## bekommt dieselbe Zahl): Level 1 bis 12 = 0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 3; Bonuslevel (und alles
## darüber) = 3. `first`/`last`: erstes und letztes Level des Hauptpfads.
const BRANDLOECHER := [0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 3]
const BRANDLOECHER_BONUS := 3

static func brandloecher(level_number: int, first: int, last: int) -> int:
	if last <= first:
		return 0
	if level_number > last:
		return BRANDLOECHER_BONUS
	return int(BRANDLOECHER[clampi(level_number - first, 0, BRANDLOECHER.size() - 1)])

static func tex(path: String) -> Texture2D:
	return load(path) as Texture2D
