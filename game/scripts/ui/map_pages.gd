class_name MapPages
extends Node2D

## Lauf W1, Teil B, und Lauf N1, Strang H, Teil 1A: Die Heftseiten des Zeichners unter den
## Level-Klecksen der Levelkarte von Welt 1. Unter dem Klecks von Level N liegt Heftseite N
## (13 Seiten: 11 normale, Abschluss, Bonus), RGBA mit weichem Schatten. Reine Darstellung.
##
## Lage, Drehung und Breite sind FEST je Level (`MapPagesLage.LAGE`, einmal gerechnet von
## tools/dev/n1_heftseiten_lage.py: dort liegt der Klecks samt Zahl, Haken, Sternen und Inky so,
## dass er die wenigste Zeichnung der Seite verdeckt). Dazu gilt weiter die Bedingung aus
## Lauf W1: Der ganze sichtbare Inhalt eines Levels muss nach der Drehung in der OPAKEN Fläche
## der Seite liegen, mit mindestens MARGIN px Rand (bei 720 px Breite), für den größten
## möglichen Zustand (alle Sterne, Schloss, Haken, Inky). Fehlt eine Lage oder reicht sie nicht,
## sucht `plan_for` wie in Lauf W1 (erst Versatz, dann Drehung kleiner, dann die Seite breiter).
## Höhere Level liegen obenauf. Gesperrte Level: Seite blass (LOCKED_ALPHA).

const DIR := "res://textures/map/heftseiten/"
const COUNT := 13
## Seiten (0-basiert) mit Handschrift: Für Englisch gibt es eigene Bilder (Lauf N3).
const EN_PAGES := [5, 11]
## Die "3." oben links auf Seite 13 im Bild (x, y, Breite, Höhe): bleibt auf der Karte frei
## (tools/dev/n1_heftseiten_lage.py rechnet die Lage mit 14 Bildpunkten Luft darum).
const NUMBER_13 := Rect2(153, 168, 24, 22)
## Seite 13 (herausgerissen, mit der "3." oben links) hat seit Lauf N2 dieselbe Bildgröße wie die
## anderen; ihre deckende Fläche ist nur 271 Bildpunkte breit (der gerissene Rand beginnt dort).
## Einen Ausschnitt für die Karte gibt es nicht mehr.
const TORN_PAGE := 12
## Bildgröße der Seiten (Karten-Fassung).
const SIZES := [
	Vector2(860, 1100), Vector2(860, 1100), Vector2(860, 1100), Vector2(860, 1100),
	Vector2(860, 1100), Vector2(860, 1100), Vector2(860, 1100), Vector2(860, 1100),
	Vector2(860, 1100), Vector2(860, 1100), Vector2(860, 1100), Vector2(860, 1100),
	Vector2(860, 1100),
]
## Opake Fläche jeder Seite in Bildpixeln (Alpha >= 250, größtes Rechteck ohne Schattenrand und
## ohne den gerissenen Rand; Seite 13: die 271 Bildpunkte bis zur engsten Stelle des Risses): w1_karte_view_test.gd
## prüft die Zahlen gegen die Bilder.
const BODY := [
	Rect2(102, 102, 656, 876), Rect2(102, 102, 656, 876), Rect2(102, 102, 656, 876),
	Rect2(102, 102, 656, 876), Rect2(102, 102, 656, 876), Rect2(102, 102, 656, 876),
	Rect2(102, 102, 656, 876), Rect2(102, 102, 656, 876), Rect2(102, 102, 656, 876),
	Rect2(102, 102, 656, 876), Rect2(102, 102, 656, 876), Rect2(102, 102, 656, 876),
	Rect2(102, 102, 271, 876),
]
## Breite der opaken Fläche als Anteil der Bildschirmbreite (Auftrag: etwa 35 bis 40 %).
const FRACTION := 0.37
const MAX_FRACTION := 0.5
const FRACTION_STEP := 0.01
## Versatz höchstens so viel der Seitenbreite, Drehung höchstens so viele Grad.
const OFFSET_MAX := 0.12
const ROT_MAX := 8.0
const MARGIN := 24.0
const REF_WIDTH := 720.0
const STEPS := [1.0, 0.8, 0.6, 0.4, 0.2, 0.0]
const LOCKED_ALPHA := 0.35

## Eine Seite je Level: {id, page, center, rot, fraction, margin, ok, unlocked}
var plans: Array = []
var view_w := 720.0
var bonus_id := ""
var bonus_shown := false

# ---------------------------------------------------------------- Rechnen (ohne Szene)

## Bild einer Seite. "voll" (860 x 1100): nur, solange eine Seite groß offen ist. "klein" (0,7):
## Vorschau in den Notizen. "karte": wie klein (die Karte zeigt die ganze Seite).
## Die Geometrie (BODY, SIZES) gilt für "voll"; die kleine Fassung ist 0,7 davon.
## Lauf N3 (B): `lang` "en" nimmt für die Seiten mit Handschrift (6 und 12) die englische Fassung
## (`en/`); alle anderen Seiten sind in beiden Sprachen dieselben. Die Aufrufer übergeben `Lang.current()`.
static func tex_path(page: int, kind: String = "voll", lang: String = "de") -> String:
	var dir := DIR + "en/" if lang == "en" and EN_PAGES.has(page) else DIR
	if kind == "voll":
		return dir + "heftseite_%02d.webp" % (page + 1)
	return dir + "heftseite_%02d_klein.webp" % (page + 1)

## Nur die Zeichnung der Seite (Farbe + Alpha, 860 x 1100, gleiche Lage wie die Heftseite, ohne
## Papier und Linien), für den Raum (Lauf N3, B). Seiten 6 und 12 haben eine englische Fassung.
static func drawing_path(page: int, lang: String = "de") -> String:
	var suffix := "_en" if lang == "en" and EN_PAGES.has(page) else ""
	return DIR + "zeichnung/zeichnung_%02d%s.webp" % [page + 1, suffix]

## Wie `drawing_path`, aber zu einem Level von Welt 1 (Kennung "w01_NN"). Leer, wenn das Level keine
## Heftseite hat.
static func page_drawing_path(level: String, lang: String = "de") -> String:
	if not applies_to(level):
		return ""
	return drawing_path(page_of(level), lang)

## Gilt eine Heftseite für dieses Level? Nur Welt 1, Level 1 bis 13 (Seite N = Level N).
static func applies_to(id: String) -> bool:
	return id.begins_with("w01_") and LevelCatalog.number_of(id) >= 1 and LevelCatalog.number_of(id) <= COUNT

## Kennung des Levels von Welt 1 zu einer Seite (0-basiert).
static func level_id(page: int) -> String:
	return "w01_%02d" % (page + 1)

## Heftseite (0-basiert) zu einem Level: Level N hat Seite N (Abschluss 12, Bonus 13).
static func page_of(id: String) -> int:
	return clampi(LevelCatalog.number_of(id) - 1, 0, COUNT - 1)

## FNV-1a über die Bytes der Kennung: fest, unabhängig von der Godot-Version.
static func hash32(s: String) -> int:
	var h := 2166136261
	for b in s.to_utf8_buffer():
		h = ((h ^ int(b)) * 16777619) & 0xFFFFFFFF
	return h

## Zufall in 0..1 zu (Kennung, Zweck): fest. (Nur noch für den Ausweichweg in `plan_for`.)
static func unit(id: String, purpose: String) -> float:
	var h := hash32(id + "|" + purpose)
	h = ((h ^ (h >> 15)) * 2246822519) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 3266489917) & 0xFFFFFFFF
	h ^= h >> 16
	return float(h & 0xFFFFFF) / float(0x1000000)

## Opake Fläche der Seite `page` in Seitenkoordinaten (Mitte = Ursprung), Maßstab `s`.
static func body_rect(page: int, s: float) -> Rect2:
	var b: Rect2 = BODY[page]
	return Rect2(-b.size * s * 0.5, b.size * s)

## Maßstab: Bildschirmpixel je Bildpixel, so dass die opake Breite `fraction` der Bildschirmbreite ist.
static func scale_for(page: int, fraction: float, width: float) -> float:
	return fraction * width / (BODY[page] as Rect2).size.x

## Kleinster Abstand der Punkte (relativ zum Klecks) zum Rand der opaken Fläche, in
## Pixeln bei 720 Breite. Negativ: ein Punkt liegt draußen.
static func margin_of(points: PackedVector2Array, page: int, offset: Vector2, rot_deg: float,
		fraction: float, width: float) -> float:
	var body := body_rect(page, scale_for(page, fraction, width))
	var worst := INF
	for v in points:
		var q := (v - offset).rotated(-deg_to_rad(rot_deg))
		var d := minf(minf(q.x - body.position.x, body.end.x - q.x),
			minf(q.y - body.position.y, body.end.y - q.y))
		worst = minf(worst, d)
	return worst * REF_WIDTH / width

## Lage der Seite zu einem Level. `points`: der sichtbare Inhalt als Eckpunkte relativ
## zur Mitte des Klecks (alle Zustände zusammen). Erst die feste Lage aus MapPagesLage.
static func plan_for(id: String, page: int, points: PackedVector2Array, width: float) -> Dictionary:
	if MapPagesLage.LAGE.has(id):
		var l: Array = MapPagesLage.LAGE[id]
		var fixed_fraction := float(l[3])
		var fixed_offset := Vector2(float(l[0]), float(l[1])) * (fixed_fraction * width)
		var m0 := margin_of(points, page, fixed_offset, float(l[2]), fixed_fraction, width)
		if m0 >= MARGIN:
			return {"id": id, "page": page, "offset": fixed_offset, "rot": float(l[2]),
				"fraction": fixed_fraction, "margin": m0, "ok": true, "offset_factor": 1.0,
				"rot_factor": 1.0, "fixed": true}
	return _search_plan(id, page, points, width)

static func _search_plan(id: String, page: int, points: PackedVector2Array, width: float) -> Dictionary:
	var off_unit := Vector2(unit(id, "ox"), unit(id, "oy")) * 2.0 - Vector2.ONE
	var rot_unit := unit(id, "rot") * 2.0 - 1.0
	var fraction := FRACTION
	while fraction <= MAX_FRACTION + 0.0001:
		var body_w := fraction * width
		# Erst der Versatz (bei voller Drehung), dann die Drehung (ohne Versatz).
		var tries: Array = []
		for k: float in STEPS:
			tries.append([k, 1.0])
		for k: float in STEPS:
			if k < 1.0:
				tries.append([0.0, k])
		for t: Array in tries:
			var offset := off_unit * OFFSET_MAX * body_w * float(t[0])
			var rot := rot_unit * ROT_MAX * float(t[1])
			var m := margin_of(points, page, offset, rot, fraction, width)
			if m >= MARGIN:
				return {"id": id, "page": page, "offset": offset, "rot": rot, "fraction": fraction,
					"margin": m, "ok": true, "offset_factor": float(t[0]), "rot_factor": float(t[1])}
		fraction += FRACTION_STEP
	var o := Vector2.ZERO
	return {"id": id, "page": page, "offset": o, "rot": 0.0, "fraction": MAX_FRACTION,
		"margin": margin_of(points, page, o, 0.0, MAX_FRACTION, width), "ok": false,
		"offset_factor": 0.0, "rot_factor": 0.0}

# ---------------------------------------------------------------- Zeichnen

## `contents`: id -> Eckpunkte des Inhalts relativ zum Klecks; `points`: id -> Mitte des Klecks.
## `path`: Hauptpfad in Spielreihenfolge.
func setup(path: PackedStringArray, p_bonus: String, _bonus_from: String, points: Dictionary,
		contents: Dictionary, p_view_w: float) -> void:
	view_w = p_view_w
	bonus_id = p_bonus
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	plans = []
	var ids: Array = Array(path)
	if points.has(bonus_id):
		ids.append(bonus_id)
	for id: String in ids:
		if not points.has(id):
			continue
		var plan := plan_for(id, page_of(id), contents[id], view_w)
		plan["center"] = (points[id] as Vector2) + (plan["offset"] as Vector2)
		plan["unlocked"] = _unlocked(id)
		plans.append(plan)
	# Ein höheres Level liegt über dem niedrigeren: nach Nummer aufsteigend zeichnen.
	plans.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return LevelCatalog.number_of(str(a["id"])) < LevelCatalog.number_of(str(b["id"])))
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()   # Seite 6 und 12 wechseln die Sprache

func set_bonus_shown(on: bool) -> void:
	if on != bonus_shown:
		bonus_shown = on
		queue_redraw()

func plan_of(id: String) -> Dictionary:
	for p: Dictionary in plans:
		if p["id"] == id:
			return p
	return {}

## Gesperrte Level liegen blass auf der Karte: Zustand neu lesen, bei Änderung neu zeichnen.
func refresh_locks() -> void:
	var changed := false
	for p: Dictionary in plans:
		var u := _unlocked(str(p["id"]))
		if u != bool(p.get("unlocked", true)):
			p["unlocked"] = u
			changed = true
	if changed:
		queue_redraw()

static func _unlocked(id: String) -> bool:
	return LevelCatalog.is_unlocked(id)

## Die Sprites hält `WorldMap.tex` fest (in `_draw` hält sonst niemand eine Referenz).
func _draw() -> void:
	for p: Dictionary in plans:
		var id: String = p["id"]
		if id == bonus_id and not bonus_shown:
			continue
		var page: int = p["page"]
		var s := scale_for(page, float(p["fraction"]), view_w)
		var b: Rect2 = BODY[page]
		var size: Vector2 = SIZES[page]
		draw_set_transform(p["center"], deg_to_rad(float(p["rot"])))
		var tint := Color(1, 1, 1, 1.0 if bool(p.get("unlocked", true)) else LOCKED_ALPHA)
		draw_texture_rect(WorldMap.tex(tex_path(page, "karte", Lang.current())),
			Rect2(-(b.position + b.size * 0.5) * s, size * s), false, tint)
	draw_set_transform(Vector2.ZERO)
