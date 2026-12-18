class_name Notes
extends RefCounted

## Die Erklärkarten des Spiels. Alle Texte liegen zentral in
## `res://data/notes.json` (ein Eintrag pro Mechanik oder Grundlage), nicht im
## Code. Räume verweisen per Header `note: <id>` auf ihre Karte(n).
## Hier außerdem: die kleinen gezeichneten Symbole der Karten.

const PATH := "res://data/notes.json"
const MAX_WORDS := 12

static var _order: PackedStringArray = PackedStringArray()
static var _by_id: Dictionary = {}

static func _load() -> void:
	if not _by_id.is_empty():
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		push_error("Notizen nicht lesbar: " + PATH)
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Notizen: kaputtes JSON")
		return
	for entry: Variant in (parsed as Dictionary).get("notes", []):
		if typeof(entry) == TYPE_DICTIONARY and entry.has("id"):
			_order.append(str(entry["id"]))
			_by_id[str(entry["id"])] = entry

## Lauf N12 (D4): Karten, die der Spieler nie sieht (nicht als Karte im Raum, nicht in den Notizen, nicht als
## Tipp). „Das offene Blatt“ („Hier gibt es keine Gefahr ...“, letzter Raum von Welt 5): Der Spieler soll es selbst
## merken. Der Text bleibt in notes.json und texte.csv stehen, nur die Anzeige ist aus.
const HIDDEN: Array = PuzzleLevelData.HIDDEN_NOTES

static func is_hidden(id: String) -> bool:
	return HIDDEN.has(id)

static func ids() -> PackedStringArray:
	_load()
	var out := PackedStringArray()
	for id in _order:
		if not HIDDEN.has(id):
			out.append(id)
	return out

static func has(id: String) -> bool:
	_load()
	return _by_id.has(id) and not HIDDEN.has(id)

## In welcher Welt gerade gespielt wird (0 = keine, z. B. im Notizen-
## Bildschirm). Die Level-Szene setzt es beim Laden und nimmt es beim
## Verlassen zurück.
static var world := 0

## Alte Mechaniken heißen in Welt 3 und 5 anders (PLAN 5.4): Die Karte behält
## ihre id und ihren Text, nur der Titel folgt der Einkleidung.
const WORLD_TITLES := {
	3: {"papier": "Seidenpapier", "wind": "Fächer", "wind_rechts": "Fächer", "wind_links": "Fächer"},
	5: {"nass": "Frische Tusche", "lampe": "Papierlaterne", "presse": "Siegel"},
}

static func title(id: String) -> String:
	_load()
	var named: Dictionary = WORLD_TITLES.get(world, {})
	if named.has(id):
		return Lang.t_or("NOTE_%s_TITLE_W%d" % [id.to_upper(), world], str(named[id]))
	return Lang.t_or("NOTE_%s_TITLE" % id.to_upper(), str((_by_id.get(id, {}) as Dictionary).get("title", id)))

static func text(id: String) -> String:
	_load()
	return Lang.t_or("NOTE_%s_TEXT" % id.to_upper(), str((_by_id.get(id, {}) as Dictionary).get("text", "")))

## Lauf T3, A2.1: Tipp einer Karte (Feld `tip`, höchstens MAX_WORDS Wörter;
## "" = keiner). Er steht beim ersten Betreten eines Raums mit dieser Karte
## oben in der Mitte (PuzzleLevelScene._offer_tip).
static func tip(id: String) -> String:
	_load()
	if HIDDEN.has(id):
		return ""
	var german := str((_by_id.get(id, {}) as Dictionary).get("tip", ""))
	return Lang.t_or("NOTE_%s_TIP" % id.to_upper(), german) if german != "" else ""

## Wann der Tipp erledigt ist (Feld `tip_done`): "push_wet" = der Spieler hat
## ein nasses Echo geschoben. "" = er bleibt, bis der Raum verlassen ist.
static func tip_done(id: String) -> String:
	_load()
	return str((_by_id.get(id, {}) as Dictionary).get("tip_done", ""))

## Symbol einer Karte: ein paar Tuschestriche, mittig in `c`, Größe `s`.
static func draw_symbol(ci: CanvasItem, id: String, c: Vector2, s: float,
		ink: Color, accent: Color, danger: Color) -> void:
	var w := maxf(2.0, s * 0.09)
	var h := s * 0.5
	match id:
		"laufen":
			ci.draw_arc(c, h * 0.75, 0.0, TAU, 24, accent, w, true)
			ci.draw_circle(c, h * 0.25, accent)
		"fallen":
			ci.draw_line(c + Vector2(0, -h), c + Vector2(0, h * 0.6), ink, w, true)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-h * 0.5, h * 0.1),
				c + Vector2(0, h * 0.75), c + Vector2(h * 0.5, h * 0.1)]), ink, w, true)
		"tropfen":
			PuzzleLevelScene.draw_drop(ci, c, h * 0.8, accent, true)
		"sterne":
			var pts := PackedVector2Array()
			for i in 10:
				var r := h if i % 2 == 0 else h * 0.45
				pts.append(c + Vector2.from_angle(-PI * 0.5 + TAU * float(i) / 10.0) * r)
			ci.draw_colored_polygon(pts, Color(0.86, 0.66, 0.16))
		"werfen":
			ci.draw_circle(c + Vector2(-h * 0.8, h * 0.5), h * 0.28, ink)
			ci.draw_arc(c + Vector2(0, h * 0.5), h * 0.8, PI, TAU, 16, accent, w, true)
			ci.draw_circle(c + Vector2(h * 0.8, h * 0.5), h * 0.2, accent)
		"steigen":
			ci.draw_rect(Rect2(c + Vector2(-h * 0.1, 0), Vector2(h * 0.9, h * 0.9)), ink)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-h * 0.9, h * 0.9),
				c + Vector2(-h * 0.9, -h * 0.2), c + Vector2(h * 0.3, -h * 0.2)]), accent, w, true)
		"saugen":
			ci.draw_circle(c + Vector2(h * 0.8, 0), h * 0.28, ink)
			ci.draw_line(c + Vector2(h * 0.4, 0), c + Vector2(-h * 0.7, 0), accent, w, true)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-h * 0.3, -h * 0.35),
				c + Vector2(-h * 0.75, 0), c + Vector2(-h * 0.3, h * 0.35)]), accent, w, true)
		"budget":
			for i in 3:
				ci.draw_circle(c + Vector2((float(i) - 1.0) * h * 0.75, 0), h * 0.3,
					Color(ink, 1.0 - 0.35 * float(i)))
		"letztes":
			# Inky selbst, rot gestrichelt umrandet: das letzte Stück
			ci.draw_arc(c + Vector2(0, h * 0.1), h * 0.55, PI, TAU, 14, ink, w * 1.6, true)
			ci.draw_line(c + Vector2(-h * 0.55, h * 0.1), c + Vector2(h * 0.55, h * 0.1), ink, w * 1.6, true)
			var box := Rect2(c - Vector2(h * 0.9, h * 0.8), Vector2(h * 1.8, h * 1.5))
			var q := [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
			for i in 4:
				ci.draw_dashed_line(q[i], q[(i + 1) % 4], danger, w * 0.7, h * 0.3, true)
		"undo":
			ci.draw_arc(c, h * 0.7, -PI * 0.5, PI * 0.5, 14, ink, w, true)
			ci.draw_line(c + Vector2(0, -h * 0.7), c + Vector2(-h * 0.7, -h * 0.7), ink, w, true)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-h * 0.35, -h),
				c + Vector2(-h * 0.75, -h * 0.7), c + Vector2(-h * 0.35, -h * 0.4)]), ink, w, true)
		"platte":
			ci.draw_line(c + Vector2(-h, h * 0.6), c + Vector2(-h * 0.1, h * 0.6), accent, w * 1.6, true)
			ci.draw_rect(Rect2(c + Vector2(h * 0.3, -h * 0.8), Vector2(h * 0.6, h * 1.5)), ink, false, w)
		"pfuetze":
			ci.draw_arc(c + Vector2(0, -h * 0.2), h * 0.9, 0.15, PI - 0.15, 16, accent, w, true)
			ci.draw_line(c + Vector2(-h * 0.85, -h * 0.05), c + Vector2(h * 0.85, -h * 0.05), accent, w, true)
		"radierer":
			ci.draw_rect(Rect2(c + Vector2(-h * 0.8, -h * 0.4), Vector2(h * 1.6, h * 0.8)), danger, false, w)
			ci.draw_line(c + Vector2(-h * 0.2, -h * 0.4), c + Vector2(-h * 0.2, h * 0.4), danger, w, true)
		"leiter":
			ci.draw_line(c + Vector2(-h * 0.45, -h), c + Vector2(-h * 0.45, h), ink, w, true)
			ci.draw_line(c + Vector2(h * 0.45, -h), c + Vector2(h * 0.45, h), ink, w, true)
			for i in 3:
				var y := (float(i) - 1.0) * h * 0.6
				ci.draw_line(c + Vector2(-h * 0.45, y), c + Vector2(h * 0.45, y), ink, w, true)
		"block":
			ci.draw_rect(Rect2(c + Vector2(-h * 0.2, -h * 0.6), Vector2(h * 1.1, h * 1.1)), ink, false, w)
			ci.draw_line(c + Vector2(-h, 0), c + Vector2(-h * 0.35, 0), accent, w, true)
		"punkte":
			ci.draw_arc(c, h * 0.55, 0.0, TAU, 20, ink, w * 0.8, true)
		"riss":
			ci.draw_polyline(PackedVector2Array([c + Vector2(h * 0.2, -h), c + Vector2(-h * 0.3, -h * 0.3),
				c + Vector2(h * 0.25, h * 0.2), c + Vector2(-h * 0.15, h)]), accent, w, true)
		"notiz":
			ci.draw_rect(Rect2(c + Vector2(-h * 0.7, -h * 0.7), Vector2(h * 1.4, h * 1.4)),
				Color(0.78, 0.86, 0.93))
			ci.draw_rect(Rect2(c + Vector2(-h * 0.7, -h * 0.7), Vector2(h * 1.4, h * 1.4)), ink, false, w * 0.7)
		"fass":
			ci.draw_rect(Rect2(c + Vector2(-h * 0.55, -h * 0.3), Vector2(h * 1.1, h * 1.2)), ink)
			ci.draw_rect(Rect2(c + Vector2(-h * 0.25, -h * 0.8), Vector2(h * 0.5, h * 0.5)), ink)
		"fresser":
			ci.draw_arc(c, h * 0.8, 0.5, TAU - 0.5, 20, danger, w, true)
			ci.draw_circle(c + Vector2(-h * 0.1, -h * 0.35), h * 0.14, danger)
		"sand":
			for i in 3:
				for j in 2:
					ci.draw_circle(c + Vector2((float(i) - 1.0) * h * 0.6, (float(j) - 0.5) * h * 0.6),
						h * 0.12, Color(0.78, 0.6, 0.3))
			ci.draw_line(c + Vector2(-h, h * 0.8), c + Vector2(h, h * 0.8), ink, w, true)
		"boulder":
			ci.draw_circle(c, h * 0.7, ink)
			ci.draw_line(c + Vector2(-h, h * 0.75), c + Vector2(h, h * 0.75), ink, w * 0.7, true)
		"spikes":
			for i in 3:
				var x := (float(i) - 1.0) * h * 0.65
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(x - h * 0.3, h * 0.6),
					c + Vector2(x, -h * 0.6), c + Vector2(x + h * 0.3, h * 0.6)]), danger)
		"wind", "wind_rechts", "wind_links":
			# Lauf E: Windwellen (Streifen `windwelle`) statt Pfeilen; das Bild
			# zieht nach rechts, für Wind nach links gespiegelt.
			var dir := -1.0 if id == "wind_links" else 1.0
			for i in 3:
				var at := c + Vector2((float(i) - 1.0) * h * 0.35 * dir, (float(i) - 1.0) * h * 0.55)
				ci.draw_set_transform(at, 0.0, Vector2(dir, 1.0))
				ObjectArt.draw(ci, "windwelle", 3, Rect2(-h * 1.1, -h * 1.1, h * 2.2, h * 2.2))
			ci.draw_set_transform(Vector2.ZERO)
		"waage":
			ci.draw_line(c + Vector2(0, -h * 0.8), c + Vector2(0, h * 0.8), ink, w, true)
			ci.draw_line(c + Vector2(-h, -h * 0.5), c + Vector2(h, -h * 0.1), ink, w, true)
			ci.draw_line(c + Vector2(-h * 1.1, -h * 0.2), c + Vector2(-h * 0.5, -h * 0.2), accent, w * 1.4, true)
			ci.draw_line(c + Vector2(h * 0.5, h * 0.2), c + Vector2(h * 1.1, h * 0.2), accent, w * 1.4, true)
		"nass", "dauernass":
			ci.draw_rect(Rect2(c + Vector2(-h * 0.55, -h * 0.55), Vector2(h * 1.1, h * 1.1)),
				Color(ink, 0.45))
			ci.draw_rect(Rect2(c + Vector2(-h * 0.55, -h * 0.55), Vector2(h * 1.1, h * 1.1)), ink, false, w * 0.8)
			PuzzleLevelScene.draw_drop(ci, c + Vector2(h * 0.75, h * 0.6), h * 0.3, accent, true)
			if id == "dauernass":
				ci.draw_line(c + Vector2(-h * 0.9, -h * 0.9), c + Vector2(-h * 0.5, -h * 0.9),
					Color(0.9, 0.75, 0.2), w * 1.5, true)
		"lampe":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.3, -h * 0.7),
				c + Vector2(h * 0.3, -h * 0.7), c + Vector2(h * 0.8, h * 0.8), c + Vector2(-h * 0.8, h * 0.8)]),
				Color(0.95, 0.85, 0.35, 0.55))
			ci.draw_line(c + Vector2(-h * 0.4, -h * 0.75), c + Vector2(h * 0.4, -h * 0.75), ink, w * 1.4, true)
		"papier":
			ci.draw_line(c + Vector2(-h, 0), c + Vector2(-h * 0.15, 0), ink, w * 0.7, true)
			ci.draw_line(c + Vector2(h * 0.15, 0), c + Vector2(h, 0), ink, w * 0.7, true)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-h * 0.15, 0), c + Vector2(0, h * 0.3),
				c + Vector2(h * 0.15, 0)]), danger, w * 0.7, true)
		"presse":
			ci.draw_rect(Rect2(c + Vector2(-h * 0.6, -h), Vector2(h * 1.2, h * 0.9)), ink)
			ci.draw_line(c + Vector2(-h * 0.9, h * 0.8), c + Vector2(h * 0.9, h * 0.8), ink, w, true)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-h * 0.3, h * 0.2), c + Vector2(0, h * 0.55),
				c + Vector2(h * 0.3, h * 0.2)]), danger, w, true)
		"kaffee":
			ci.draw_arc(c, h * 0.65, 0.0, TAU, 24, Color(0.45, 0.28, 0.14), w * 1.5, true)
			ci.draw_circle(c, h * 0.25, ink)
		"zahnluecke":
			ci.draw_rect(Rect2(c + Vector2(-h, -h * 0.6), Vector2(h * 0.7, h * 1.2)), ink)
			ci.draw_rect(Rect2(c + Vector2(h * 0.3, -h * 0.6), Vector2(h * 0.7, h * 1.2)), ink)
			ci.draw_rect(Rect2(c + Vector2(-h * 0.3, -h * 0.6), Vector2(h * 0.6, h * 1.2)), accent, false, w * 0.8)
		"wurfweite":
			ci.draw_circle(c + Vector2(-h * 0.8, 0), h * 0.26, ink)
			for i in 2:
				ci.draw_arc(c + Vector2(-h * 0.1 + float(i) * h * 0.7, 0), h * 0.22, 0.0, TAU, 16, accent, w, true)
			ci.draw_line(c + Vector2(h * 1.0, -h * 0.6), c + Vector2(h * 1.0, h * 0.6), danger, w, true)
		"nassplatte":
			ci.draw_line(c + Vector2(-h * 0.9, h * 0.7), c + Vector2(h * 0.9, h * 0.7), accent, w * 1.6, true)
			ci.draw_rect(Rect2(c + Vector2(-h * 0.45, -h * 0.35), Vector2(h * 0.9, h * 0.9)), Color(ink, 0.45))
			ci.draw_rect(Rect2(c + Vector2(-h * 0.45, -h * 0.35), Vector2(h * 0.9, h * 0.9)), ink, false, w * 0.8)
			PuzzleLevelScene.draw_drop(ci, c + Vector2(0, -h * 0.75), h * 0.28, accent, true)
		# Welt 3 (Origami) und Welt 5 (Tuschebild, bis T1.0 Welt 4), Lauf A, A3
		"faltboden", "falt_verkehrt":  # verkehrt: Platzhalter, Bild in Lauf E
			# links weggefaltet (gestrichelt), rechts aufgefaltet (Fläche mit Knick)
			var a := Rect2(c + Vector2(-h, -h * 0.45), Vector2(h * 0.85, h * 0.9))
			var qa := [a.position, Vector2(a.end.x, a.position.y), a.end, Vector2(a.position.x, a.end.y)]
			for i in 4:
				ci.draw_dashed_line(qa[i], qa[(i + 1) % 4], accent, w * 0.8, h * 0.22, true)
			var b := Rect2(c + Vector2(h * 0.15, -h * 0.45), Vector2(h * 0.85, h * 0.9))
			ci.draw_rect(b, Color(accent, 0.55))
			ci.draw_rect(b, ink, false, w * 0.8)
			ci.draw_line(Vector2(b.position.x, c.y), Vector2(b.end.x, c.y), Color(1, 1, 1, 0.9), w * 0.7, true)
		"schiff", "schiff_stopp":
			var shift := Vector2(-h * 0.25, 0) if id == "schiff_stopp" else Vector2.ZERO
			var hull := PackedVector2Array([c + shift + Vector2(-h * 0.8, -h * 0.05),
				c + shift + Vector2(h * 0.8, -h * 0.05), c + shift + Vector2(h * 0.45, h * 0.55),
				c + shift + Vector2(-h * 0.45, h * 0.55), c + shift + Vector2(-h * 0.8, -h * 0.05)])
			ci.draw_polyline(hull, ink, w, true)
			ci.draw_polyline(PackedVector2Array([c + shift + Vector2(-h * 0.35, -h * 0.05),
				c + shift + Vector2(0, -h * 0.8), c + shift + Vector2(h * 0.35, -h * 0.05)]), ink, w, true)
			ci.draw_line(c + Vector2(-h, h * 0.75), c + Vector2(h, h * 0.75), accent, w, true)
			if id == "schiff_stopp":
				ci.draw_rect(Rect2(c + Vector2(h * 0.55, h * 0.3), Vector2(h * 0.5, h * 0.6)), ink)
		"frosch", "frosch_wurf", "frosch_aufprall":  # nur ohne Bild; die Karten haben seit Lauf E alle ihr PNG
			# der Frosch als Keil unten links, darüber der Bogen des Sprungs
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-h, h * 0.85),
				c + Vector2(-h * 0.75, h * 0.2), c + Vector2(-h * 0.2, h * 0.45), c + Vector2(-h * 0.3, h * 0.85)]),
				Color(0.45, 0.72, 0.62))
			ci.draw_arc(c + Vector2(h * 0.15, h * 0.2), h * 0.75, PI * 1.05, PI * 1.95, 14, accent, w, true)
			ci.draw_polyline(PackedVector2Array([c + Vector2(h * 0.55, -h * 0.15),
				c + Vector2(h * 0.88, h * 0.1), c + Vector2(h * 1.05, -h * 0.3)]), accent, w, true)
			if id == "frosch_wurf":
				ci.draw_circle(c + Vector2(-h * 0.6, -h * 0.05), h * 0.2, ink)
				ci.draw_arc(c + Vector2(h * 0.85, h * 0.6), h * 0.2, 0.0, TAU, 14, accent, w * 0.8, true)
			else:
				ci.draw_line(c + Vector2(-h, h * 0.9), c + Vector2(h, h * 0.9), ink, w * 0.7, true)
		"schere":
			ci.draw_line(c + Vector2(-h * 0.2, -h * 0.55), c + Vector2(h * 0.7, h * 0.85), ink, w * 1.2, true)
			ci.draw_line(c + Vector2(h * 0.2, -h * 0.55), c + Vector2(-h * 0.7, h * 0.85), ink, w * 1.2, true)
			for side: float in [-1.0, 1.0]:
				ci.draw_arc(c + Vector2(side * h * 0.42, -h * 0.72), h * 0.24, 0.0, TAU, 14, danger, w, true)
		"pinsel", "pinsel_hoch", "pinsel_weg", "pinsel_nass":
			var up := id == "pinsel_hoch"
			var at := c + (Vector2(0, h * 0.7) if up else Vector2(-h * 0.75, 0))
			ci.draw_arc(at, h * 0.22, 0.0, TAU, 14, ink, w * 0.9, true)
			if up:
				for x: float in [-0.22, 0.22]:
					ci.draw_line(c + Vector2(h * x, h * 0.35), c + Vector2(h * x, -h), ink, w, true)
				for i in 3:
					var y := h * (0.15 - 0.45 * float(i))
					ci.draw_line(c + Vector2(-h * 0.3, y), c + Vector2(h * 0.3, y), ink, w * 0.8, true)
			elif id == "pinsel":
				ci.draw_line(c + Vector2(-h * 0.4, 0), c + Vector2(h, 0), ink, w * 2.6, true)
			elif id == "pinsel_weg":
				ci.draw_dashed_line(c + Vector2(-h * 0.4, 0), c + Vector2(h, 0), Color(ink, 0.5), w * 2.2, h * 0.3, true)
				ci.draw_polyline(PackedVector2Array([c + Vector2(-h * 0.4, -h * 0.8),
					c + Vector2(-h * 0.8, -h * 0.5), c + Vector2(-h * 0.4, -h * 0.2)]), accent, w, true)
				ci.draw_line(c + Vector2(-h * 0.8, -h * 0.5), c + Vector2(h * 0.2, -h * 0.5), accent, w, true)
			else:
				ci.draw_dashed_line(c + Vector2(-h * 0.4, 0), c + Vector2(h, 0), Color(ink, 0.5), w * 1.4, h * 0.3, true)
				PuzzleLevelScene.draw_drop(ci, c + Vector2(-h * 0.75, -h * 0.65), h * 0.3, accent, true)
		"koi":
			var body := PackedVector2Array()
			for i in 17:
				var ang := TAU * float(i) / 16.0
				body.append(c + Vector2(h * 0.15 + cos(ang) * h * 0.6, sin(ang) * h * 0.32))
			ci.draw_polyline(body, ink, w, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.45, 0),
				c + Vector2(-h, -h * 0.4), c + Vector2(-h, h * 0.4)]), ink)
			ci.draw_circle(c + Vector2(h * 0.45, -h * 0.08), h * 0.08, ink)
			ci.draw_line(c + Vector2(-h, h * 0.7), c + Vector2(h, h * 0.7), accent, w, true)
			ci.draw_polyline(PackedVector2Array([c + Vector2(h * 0.55, -h * 0.9),
				c + Vector2(h * 0.9, -h * 0.65), c + Vector2(h * 0.55, -h * 0.4)]), accent, w, true)
		"bambus":
			for x: float in [-0.25, 0.25]:
				ci.draw_line(c + Vector2(h * x, h), c + Vector2(h * x, -h * 0.35), ink, w, true)
			for y: float in [0.95, 0.3, -0.35]:
				ci.draw_line(c + Vector2(-h * 0.38, h * y), c + Vector2(h * 0.38, h * y), ink, w, true)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-h * 0.3, -h * 0.6),
				c + Vector2(0, -h * 0.95), c + Vector2(h * 0.3, -h * 0.6)]), accent, w, true)
		_:
			ci.draw_arc(c, h * 0.6, 0.0, TAU, 20, ink, w, true)
