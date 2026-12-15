class_name MapPages
extends Node2D

## Lauf W1, Teil B: Die Heftseiten unter den Level-Klecksen der Levelkarte von
## Welt 1. Unter jedem Klecks liegt genau eine Seite (sechs Sprites mit weichem
## Schatten, RGBA). Reine Darstellung.
##
## Lage, Drehung und Wahl der Seite hängen fest an der Level-Kennung (kein Zufall,
## nichts hängt von der Reihenfolge des Aufbaus ab). Dann wird geprüft: Der ganze
## sichtbare Inhalt eines Levels (Klecks, Zahl, Haken, Sterne, Schloss, Inky) muss
## nach der Drehung in der OPAKEN Fläche der Seite liegen, mit mindestens
## MARGIN px Rand (bei 720 px Breite). Passt es nicht: erst den Versatz
## verkleinern, dann die Drehung, notfalls die Seite etwas größer machen.
## Der Inhalt wird für den größten möglichen Zustand gerechnet (alle Sterne,
## Schloss, Haken, Inky), damit sich die Seite nicht mit dem Spielstand verschiebt.

const TEX := "res://textures/map/seiten/seite_%d.png"
const COUNT := 6
const SPRITE := Vector2(860, 1100)
## Opake Fläche jeder Seite in Bildpixeln (Alpha >= 250, größtes Rechteck ohne
## Schattenrand und ohne den gerissenen Rand): tools/dev/w1_karte_view_test.gd
## prüft die Zahlen gegen die Bilder.
const BODY := [
	Rect2(102, 102, 656, 876),
	Rect2(102, 136, 656, 842),
	Rect2(102, 102, 656, 876),
	Rect2(102, 102, 656, 876),
	Rect2(102, 102, 656, 876),
	Rect2(102, 102, 656, 876),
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

## Eine Seite je Level: {id, page, center (Schirm, in Inhaltskoordinaten), rot (Grad),
## fraction, margin (px bei 720 Breite), ok}
var plans: Array = []
var view_w := 720.0
var bonus_id := ""
var bonus_shown := false

# ---------------------------------------------------------------- Rechnen (ohne Szene)

## FNV-1a über die Bytes der Kennung: fest, unabhängig von der Godot-Version.
static func hash32(s: String) -> int:
	var h := 2166136261
	for b in s.to_utf8_buffer():
		h = ((h ^ int(b)) * 16777619) & 0xFFFFFFFF
	return h

## Zufall in 0..1 zu (Kennung, Zweck): fest.
static func unit(id: String, purpose: String) -> float:
	var h := hash32(id + "|" + purpose)
	h = ((h ^ (h >> 15)) * 2246822519) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 3266489917) & 0xFFFFFFFF
	h ^= h >> 16
	return float(h & 0xFFFFFF) / float(0x1000000)

## Seite je Level. `path`: Level in Spielreihenfolge. Benachbarte Level (Vorgänger und
## Nachfolger im Pfad, der Bonus auch die Nachbarn seines Ausgangs) nie dieselbe Seite.
static func assign(path: PackedStringArray, bonus: String, bonus_from: String) -> Dictionary:
	var out := {}
	for i in path.size():
		var p := int(unit(path[i], "seite") * COUNT) % COUNT
		if i > 0 and p == int(out[path[i - 1]]):
			p = (p + 1 + int(unit(path[i], "ausweichen") * (COUNT - 1))) % COUNT
			if p == int(out[path[i - 1]]):
				p = (p + 1) % COUNT
		out[path[i]] = p
	if bonus != "" and bonus_from != "":
		var near: Array[int] = []
		var at := path.find(bonus_from)
		for k in [at - 1, at, at + 1]:
			if k >= 0 and k < path.size():
				near.append(int(out[path[k]]))
		var p := int(unit(bonus, "seite") * COUNT) % COUNT
		while near.has(p):
			p = (p + 1) % COUNT
		out[bonus] = p
	return out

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
## zur Mitte des Klecks (alle Zustände zusammen).
static func plan_for(id: String, page: int, points: PackedVector2Array, width: float) -> Dictionary:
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
func setup(path: PackedStringArray, p_bonus: String, bonus_from: String, points: Dictionary,
		contents: Dictionary, p_view_w: float) -> void:
	view_w = p_view_w
	bonus_id = p_bonus
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var pages := assign(path, bonus_id if points.has(bonus_id) else "", bonus_from)
	plans = []
	var ids: Array = Array(path)
	if pages.has(bonus_id):
		ids.append(bonus_id)
	for id: String in ids:
		if not points.has(id):
			continue
		var plan := plan_for(id, int(pages[id]), contents[id], view_w)
		plan["center"] = (points[id] as Vector2) + (plan["offset"] as Vector2)
		plans.append(plan)
	# Ein höheres Level liegt über dem niedrigeren: nach Nummer aufsteigend zeichnen.
	plans.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return LevelCatalog.number_of(str(a["id"])) < LevelCatalog.number_of(str(b["id"])))
	queue_redraw()

func set_bonus_shown(on: bool) -> void:
	if on != bonus_shown:
		bonus_shown = on
		queue_redraw()

func plan_of(id: String) -> Dictionary:
	for p: Dictionary in plans:
		if p["id"] == id:
			return p
	return {}

## Die Sprites hält `WorldMap.tex` fest (in `_draw` hält sonst niemand eine Referenz).
func _draw() -> void:
	for p: Dictionary in plans:
		var id: String = p["id"]
		if id == bonus_id and not bonus_shown:
			continue
		var page: int = p["page"]
		var s := scale_for(page, float(p["fraction"]), view_w)
		var b: Rect2 = BODY[page]
		draw_set_transform(p["center"], deg_to_rad(float(p["rot"])))
		draw_texture_rect(WorldMap.tex(TEX % (page + 1)),
			Rect2(-(b.position + b.size * 0.5) * s, SPRITE * s), false)
	draw_set_transform(Vector2.ZERO)
