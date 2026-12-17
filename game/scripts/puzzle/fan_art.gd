class_name FanArt
extends RefCounted

## Lauf N7, Strang E: der gemalte Fächer von Welt 3 (`faecher.png`, 320 x 192, kein Zellbild) und
## die Windlinien daneben. Beides ersetzt die bisherige Windanzeige (Fächer-Streifen und Wellen).
## Reine Darstellung, der Wind selbst steht in PuzzleRules.

## Breite des Fächers (die flache Seite, 307 px im Bild) in Zellen.
const WIDTH_CELLS := 1.7
## Im Bild: Breite der flachen Seite und der Drehpunkt (Mitte der flachen Seite).
const BILD := Vector2(320.0, 192.0)
const FAECHER_BREITE := 307.0
const DREHPUNKT := Vector2(160.0, 173.0)

## Maße des Fächers: Größe in px je Bildpunkt.
static func scale_px() -> float:
	return WIDTH_CELLS * PuzzleGrid.CELL_SIZE / FAECHER_BREITE

## Ziel und Ausschnitt für den StripSprite: Der Drehpunkt liegt im Nullpunkt des Nodes.
static func parts() -> Array:
	var k := scale_px()
	return [[Rect2(-DREHPUNKT * k, BILD * k), ObjectArt.FULL]]

## Drehung des Fächers: Die flache Seite liegt an der Wand, der Bogen zeigt in den Raum.
static func rotation_for(dir: int) -> float:
	return PI * 0.5 * float(dir)

## Drei helle, geschwungene Windlinien vor dem Fächer in Windrichtung. Sie wandern langsam mit
## dem Wind und blenden an beiden Enden aus; bei „Bewegung reduzieren“ stehen sie still.
class WindLines:
	extends Node2D

	const LINES := 3
	const STEPS := 28
	const CYCLE := 2.4        # s für einen Weg über die Linie
	var room: RoomView
	var dir := 1
	var strength := 1
	## Mitte der flachen Seite des Fächers (Raumkoordinaten) und Lage der Zeilen.
	var origin := Vector2.ZERO
	var _t := 0.0
	var _acc := 0.0
	var _shown_t := -1.0

	func setup(p_room: RoomView, p_origin: Vector2) -> void:
		room = p_room
		origin = p_origin
		dir = signi(room.data.wind)
		strength = absi(room.data.wind)
		name = "WindLines"
		z_index = 3
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		set_process(true)
		queue_redraw()

	## Länge einer Linie in Zellen: Stärke 2 und mehr weht weiter.
	func line_length() -> float:
		return 1.35 if strength <= 1 else 2.2

	func _current() -> bool:
		return room.scene == null or room.scene.rooms.size() <= room.scene.room_index \
			or room.scene.current_room() == room

	func _process(delta: float) -> void:
		if ObjectArt.reduced() or not _current():
			if _shown_t != 0.35:
				_shown_t = 0.35
				_t = 0.35
				queue_redraw()
			return
		_t = fmod(_t + delta / CYCLE * (1.0 if strength <= 1 else 1.5), 1.0)
		_acc += delta
		if _acc >= 1.0 / 30.0:
			_acc = 0.0
			_shown_t = _t
			queue_redraw()

	## Der Weg einer Linie, `u` 0..1 entlang ihrer Länge, y geschwungen.
	func _pt(row: int, u: float) -> Vector2:
		var cs := PuzzleGrid.CELL_SIZE
		var start := 0.95   # hinter dem Bogen des Fächers (Tiefe 0,85 Zellen)
		var y := (float(row) - 1.0) * cs * 0.5
		var wave := sin(u * TAU * 0.9 + float(row) * 1.7) * cs * 0.11
		return origin + Vector2(float(dir) * (start + u * line_length()) * cs, y + wave)

	func _draw() -> void:
		var window := 0.62
		for row in LINES:
			var shift := fmod(_t + float(row) * 0.31, 1.0)
			var a0 := shift * (1.0 + window) - window
			var pts := PackedVector2Array()
			var cols := PackedColorArray()
			for i in range(STEPS + 1):
				var u := float(i) / float(STEPS)
				var w := (u - a0) / window
				if w < 0.0 or w > 1.0:
					continue
				pts.append(_pt(row, u))
				cols.append(Color(0.97, 0.98, 1.0, 0.82 * sin(w * PI)))
			if pts.size() >= 2:
				# erst ein dunkler Saum, damit die hellen Linien auch auf hellem Boden zu lesen sind
				var shade := PackedColorArray()
				for c in cols:
					shade.append(Color(N7Stil.dunkel(room.n7_welt), c.a * 0.45))
				draw_polyline_colors(pts, shade, 5.0, true)
				draw_polyline_colors(pts, cols, 2.4, true)
