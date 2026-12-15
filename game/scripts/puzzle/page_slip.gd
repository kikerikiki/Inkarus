class_name PageSlip
extends Control

## Lauf N1, Strang H, Teil 1B: In jedem Raum von Welt 1 schaut Heftseite N als kleiner Zettel hervor
## (N = Nummer des Levels). Etwa 22 % der Bildschirmbreite, leicht gedreht, unten links oder unten
## rechts im Streifen unter dem Raum, nie über dem Raum, den Knöpfen oder der Kopfzeile. Blass
## (70 % Deckkraft), kein Leuchten, kein Pfeil, kein Hinweis. Antippen: Die Seite gleitet groß in die
## Mitte (PageViewer), ein Tipp schließt. Das ist kein Zug: nichts im Raum ändert sich.
## Das erste Antippen merkt sich die Seite im Spielstand (GameState.mark_page).
##
## Reine Darstellung. Die Lage rechnet `layout` (ohne Szene, damit der Test sie für jeden Raum auf
## jedem Seitenverhältnis prüfen kann).

signal opened

## Breite der opaken Fläche als Anteil der Bildschirmbreite.
const FRACTION := 0.22
## Kleinster Anteil von FRACTION, auf den der Zettel schrumpft, wenn der Raum den Platz braucht.
const MIN_K := 0.55
const K_STEP := 0.04
const ALPHA := 0.7
## Abstände zum Rand des Bildschirms (innerhalb des sicheren Bereichs) und zu allem anderen.
const EDGE_X := 10.0
const EDGE_Y := 24.0
const PAD := 8.0
const MIN_TAP := 44.0
## Opake Fläche der Seiten im Bild (BODY der Seiten 1 bis 12; Seite 13 ist seit Lauf N2 ein
## 271 Bildpunkte breiter Streifen mit der "3.", ihre Mitte liegt links).
const BODY_SIZE := Vector2(656, 876)
const STRIP_BODY := Vector2(271, 876)
## Geometrie der Knöpfe unten (LevelHud._bottom_button) und der Kopfzeile (HEAD_BOTTOM).
const BUTTON_REACH := 116.0
const BUTTON_TOP := 152.0
const BUTTON_BOTTOM := 48.0
const HEAD_BOTTOM := 236.0

var level_id := ""
var page := 0
var side := 0                    # 0 links, 1 rechts
var rot_deg := 0.0
var body_px := Vector2.ZERO      # Größe der opaken Fläche auf dem Schirm
var scale_px := 0.4              # Pixel je Bildpixel
var fits := true
var _tex: Texture2D
var _press_at := Vector2.ZERO
var _pressing := false

# ---------------------------------------------------------------- Rechnen (ohne Szene)

## Gilt der Zettel in diesem Level? Nur Welt 1, Level 1 bis 13.
static func applies_to(id: String) -> bool:
	return id.begins_with("w01_") and LevelCatalog.number_of(id) >= 1 and LevelCatalog.number_of(id) <= MapPages.COUNT

## Der Raum auf dem Schirm (Kamera wie in PuzzleLevelScene.camera_pos): mittig, `zoom` mal so groß.
static func room_rect(cols: int, rows: int, view: Vector2) -> Rect2:
	var z := RoomView.fit_zoom(cols, rows, view)
	var field := Vector2(cols, rows) * PuzzleGrid.CELL_SIZE
	var origin := ((view - field) * 0.5).floor()
	var center := view * 0.5
	return Rect2(center * (1.0 - z) + origin * z + Vector2(0.0, SafeArea.room_shift(view)), field * z)

## Rechtecke, die der Zettel nie berühren darf, außer dem Raum: Knöpfe unten und Kopfzeile oben.
static func keep_out(view: Vector2, push: Vector4) -> Array[Rect2]:
	var out: Array[Rect2] = []
	out.append(Rect2(view.x * 0.5 - BUTTON_REACH, view.y - BUTTON_TOP - push.y, BUTTON_REACH * 2.0, BUTTON_TOP - BUTTON_BOTTOM + 0.0))
	out.append(Rect2(0.0, 0.0, view.x, HEAD_BOTTOM + push.x))
	return out

static func body_of(page_index: int) -> Vector2:
	return STRIP_BODY if page_index == MapPages.TORN_PAGE else BODY_SIZE

## Lage des Zettels. `room`: Raum auf dem Schirm. Liefert {fits, side, k, center, rot, bbox, body, scale}.
## Bevorzugte Seite aus der Kennung; es gilt die Seite, auf der der Zettel am größten bleiben kann.
static func layout(id: String, view: Vector2, room: Rect2, push: Vector4) -> Dictionary:
	var page_index := MapPages.page_of(id)
	var pref := 0 if MapPages.unit(id, "zettel_seite") < 0.5 else 1
	var rot_abs := 3.0 + 3.0 * MapPages.unit(id, "zettel_dreh")
	var insets := SafeArea.insets(view)
	var blocked := keep_out(view, push)
	blocked.append(room.grow(PAD))
	var best: Dictionary = {}
	for s in [pref, 1 - pref]:
		var steps: Array[float] = []
		var kk := 1.0
		while kk > MIN_K + 0.0001:
			steps.append(kk)
			kk -= K_STEP
		steps.append(MIN_K)
		for k: float in steps:
			var cand := _place(view, page_index, s, k, rot_abs, push, insets)
			var bbox: Rect2 = cand["bbox"]
			var clear := true
			for r: Rect2 in blocked:
				if bbox.grow(PAD).intersects(r):
					clear = false
					break
			if clear:
				cand["fits"] = true
				if best.is_empty() or float(cand["k"]) > float(best["k"]) + 0.0001:
					best = cand
				break
	if best.is_empty():
		# Nichts frei: so klein wie erlaubt, auf der bevorzugten Seite; der Test meldet das.
		best = _place(view, page_index, pref, MIN_K, rot_abs, push, insets)
		best["fits"] = false
	return best

static func _place(view: Vector2, page_index: int, s: int, k: float, rot_abs: float, push: Vector4,
		insets: Vector4) -> Dictionary:
	var body0 := body_of(page_index)
	var sc := FRACTION * k * view.x / BODY_SIZE.x          # alle Seiten gleich hoch und gleich groß gezeichnet
	var body := body0 * sc
	var rot := -rot_abs if s == 0 else rot_abs
	var a := deg_to_rad(absf(rot))
	var half := Vector2((body.x * cos(a) + body.y * sin(a)) * 0.5, (body.x * sin(a) + body.y * cos(a)) * 0.5)
	# Tippfläche mindestens MIN_TAP
	half = Vector2(maxf(half.x, MIN_TAP * 0.5), maxf(half.y, MIN_TAP * 0.5))
	var cx := insets.z + EDGE_X + half.x if s == 0 else view.x - insets.w - EDGE_X - half.x
	var cy := view.y - EDGE_Y - push.y - half.y
	var center := Vector2(cx, cy)
	return {"fits": true, "side": s, "k": k, "center": center, "rot": rot, "scale": sc,
		"body": body, "bbox": Rect2(center - half, half * 2.0), "page": page_index}

# ---------------------------------------------------------------- Szene

func setup(id: String) -> void:
	level_id = id
	page = MapPages.page_of(id)
	name = "PageSlip"
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	modulate.a = ALPHA
	_tex = load(MapPages.tex_path(page, "klein")) as Texture2D

## Setzt den Zettel nach der Lage `lay` (aus `layout`).
func place(lay: Dictionary) -> void:
	side = int(lay["side"])
	rot_deg = float(lay["rot"])
	scale_px = float(lay["scale"])
	body_px = lay["body"]
	fits = bool(lay["fits"])
	var bbox: Rect2 = lay["bbox"]
	position = bbox.position
	size = bbox.size
	custom_minimum_size = bbox.size
	queue_redraw()

## Rechteck auf dem Schirm (die Tippfläche).
func screen_rect() -> Rect2:
	return Rect2(position, size)

## Ort der Seite für den Viewer: Mitte, Drehung (Grad), Pixel je Bildpixel.
func origin_for_viewer() -> Dictionary:
	# Der Viewer dreht um dieselbe Mitte wie der Zettel (Mitte der opaken Fläche, Seite 13: des Streifens).
	var c := position + size * 0.5
	return {"center": c, "rot": rot_deg, "scale": scale_px}

func _draw() -> void:
	if _tex == null:
		return
	# Die kleine Fassung (0,7) wird auf die Größe der großen gezeichnet.
	var full := Vector2(860, 1100)
	var anchor := PageViewer.center_of(page)
	draw_set_transform(size * 0.5, deg_to_rad(rot_deg))
	draw_texture_rect(_tex, Rect2(-anchor * scale_px, full * scale_px), false)
	draw_set_transform(Vector2.ZERO)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressing = true
			_press_at = event.position
		elif _pressing:
			_pressing = false
			if (event.position - _press_at).length() <= 30.0:
				activate()
		accept_event()

## Antippen: gleitet groß in die Mitte. Gibt den Viewer zurück (null, wenn schon einer offen ist).
func activate() -> PageViewer:
	var host := get_parent()
	if host == null or host.get_node_or_null("PageViewer") != null:
		return null
	GameState.mark_page(level_id)
	opened.emit()
	return PageViewer.open(host, [page] as Array[int], 0, origin_for_viewer())
