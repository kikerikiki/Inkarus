class_name MechCell
extends Node2D

## Darstellung einer Mechanik-Zelle (Runde 3, Lauf D). Sprite, wo eins im
## Repo liegt (ART_INVENTORY Reserve), sonst gezeichnet im Tusche-Stil des
## Weltthemas. refresh(state) zieht zustandsabhängige Optik nach —
## Regeln stecken ausschließlich in PuzzleRules.

var ch := "."
var cell: Vector2i
var cs: float
var ink := Color(0.10, 0.09, 0.08)
var accent := Color(0.16, 0.30, 0.62)
var data: PuzzleLevelData
var _spr: Sprite2D
var _open := false      # L/z/G: Takt-Phase
var _used := false      # i/V/N/p/j: Einmal-Bit
var _near := false      # h: Player angrenzend
var _pan_offset := 0    # </>: -1 oben, 0 home, +1 unten
var _cone := -1         # l: Zellen, die der Lichtkegel gerade erreicht

const DANGER := Color(0.78, 0.22, 0.16)
const GOLD := Color(0.95, 0.78, 0.22)
const COFFEE := Color(0.45, 0.27, 0.12)

const SPRITES := {
	"R": "res://textures/quirks/Rift.png",
	"N": "res://textures/quirks/StickyNote.png",
	"i": "res://textures/quirks/InkBehälter.png",
	"L": "res://textures/quirks/redlamp.png",
	"h": "res://textures/quirks/REDACTED_Platform.png",
}

func setup(p_ch: String, p_cell: Vector2i, top_left: Vector2,
		p_theme: WorldTheme, p_data: PuzzleLevelData) -> void:
	ch = p_ch
	cell = p_cell
	cs = PuzzleGrid.CELL_SIZE
	position = top_left
	ink = p_theme.wall_ink
	data = p_data
	if SPRITES.has(ch):
		_spr = Sprite2D.new()
		var tex := load(SPRITES[ch]) as Texture2D
		if tex != null:
			_spr.texture = tex
			var sc := cs * 0.86 / maxf(tex.get_size().x, tex.get_size().y)
			_spr.scale = Vector2(sc, sc)
			_spr.position = Vector2(cs, cs) * 0.5
		add_child(_spr)
	if ch == "l":
		_cone = _cone_cells(null)
	queue_redraw()

## Zustandsabhängige Optik nachziehen.
func refresh(s: PuzzleState) -> void:
	var changed := false
	match ch:
		"L", "z":
			var open_now := s.tick % 2 == 0
			changed = open_now != _open
			_open = open_now
		"G":
			var gopen := PuzzleRules.gear_open(data, s, cell)
			changed = gopen != _open
			_open = gopen
		"i":
			var u := s.used.has(PuzzleState.used_key(cell, "i"))
			changed = u != _used
			_used = u
		"V":
			var u2 := s.used.has(PuzzleState.used_key(cell, "V"))
			changed = u2 != _used
			_used = u2
		"N":
			var g := s.used.has(PuzzleState.used_key(cell, "gone"))
			changed = g != _used
			_used = g
		"p":
			var b := s.used.has(PuzzleState.used_key(cell, "p"))
			changed = b != _used
			_used = b
		"j":
			var f := s.used.has(PuzzleState.used_key(cell, "j"))
			changed = f != _used
			_used = f
		"h":
			var near := PuzzleRules.manhattan(s.player, cell) <= 1
			changed = near != _near
			_near = near
		"a":
			var sunk := s.filled.has(cell)
			changed = sunk != _used
			_used = sunk
		"l":
			var depth := _cone_cells(s)
			changed = depth != _cone
			_cone = depth
		"<", ">":
			var pans := PuzzleRules.scale_pans(data, s)
			if not pans.is_empty():
				var pan: Vector2i = pans[0] if ch == "<" else pans[1]
				var home := data.scale_l if ch == "<" else data.scale_r
				var off := pan.y - home.y
				changed = off != _pan_offset
				_pan_offset = off
		_:
			pass
	if changed:
		queue_redraw()

func _h(i: int) -> float:
	return WallPainter._hs(cell.x, cell.y, i)

func _draw() -> void:
	var center := Vector2(cs, cs) * 0.5
	match ch:
		"L":
			# Lichtfalle: offener Takt = blasse Lampe, gesperrter = roter Kegel
			if _spr != null:
				_spr.modulate = Color(1, 1, 1, 0.7) if _open else Color.WHITE
			if not _open:
				draw_rect(Rect2(3, 3, cs - 6, cs - 6), Color(0.85, 0.2, 0.15, 0.35))
		"z":
			# Presse. Zu (ungerader Takt): voller Stempel. Offen: leere Zelle
			# mit gestricheltem Stempel — so steht da, was der NÄCHSTE Schritt
			# bringt, und niemand muss zählen.
			var box := Rect2(5, 5, cs - 10, cs - 10)
			if _open:
				# Offen heißt nicht frei: Der Stempel hängt sichtbar oben,
				# darunter ist die Zelle rot schraffiert (Runde 6: nicht
				# drunter, der nächste Schritt hinein zerdrückt).
				var head := Rect2(5, 3, cs - 10, cs * 0.26)
				draw_rect(head, Color(ink, 0.92))
				draw_line(Vector2(cs * 0.5, 0), Vector2(cs * 0.5, 4), ink, 6.0)
				var zone := Rect2(5, head.end.y + 3, cs - 10, cs - head.end.y - 8)
				draw_rect(zone, Color(DANGER, 0.12))
				var step := cs * 0.16
				var k := -zone.size.y
				while k < zone.size.x:
					var a := Vector2(zone.position.x + maxf(k, 0.0), zone.position.y + maxf(-k, 0.0))
					var e := minf(zone.size.x - maxf(k, 0.0), zone.size.y - maxf(-k, 0.0))
					draw_line(a, a + Vector2(e, e), Color(DANGER, 0.55), 2.0, true)
					k += step
				_dashed_rect(zone, Color(DANGER, 0.9), 3.0)
				for i in 2:
					var y0 := zone.position.y + zone.size.y * (0.18 + 0.36 * float(i))
					draw_polyline(PackedVector2Array([Vector2(cs * 0.34, y0),
						Vector2(cs * 0.5, y0 + cs * 0.14), Vector2(cs * 0.66, y0)]),
						Color(DANGER, 1.0), 4.0, true)
			else:
				draw_rect(box, Color(ink, 0.92))
				draw_polyline(PackedVector2Array([Vector2(cs * 0.36, cs * 0.56),
					Vector2(cs * 0.5, cs * 0.42), Vector2(cs * 0.64, cs * 0.56)]),
					Color(1, 1, 1, 0.75), 3.0, true)
			draw_line(Vector2(2, 3), Vector2(cs - 2, 3), ink, 3.0, true)
		"c":
			# Kaffeefleck: großer Ring mit Rand und zwei Spritzern.
			draw_circle(center, cs * 0.36, Color(COFFEE, 0.28))
			draw_arc(center, cs * 0.36, 0.0, TAU, 28, Color(COFFEE, 0.95), 4.0, true)
			draw_arc(center + Vector2(_h(1), _h(2)) * 0.5, cs * 0.27, 0.4, TAU - 0.9, 22,
				Color(COFFEE, 0.55), 2.0, true)
			draw_circle(center + Vector2(cs * 0.34, cs * 0.3), cs * 0.05, Color(COFFEE, 0.8))
			draw_circle(center + Vector2(-cs * 0.38, -cs * 0.26), cs * 0.035, Color(COFFEE, 0.8))
		"G":
			# Zahnrad: Kreis mit Zähnen; zu = Zähne im Weg (voll), offen = blass
			var alpha := 0.35 if _open else 0.95
			draw_arc(center, cs * 0.32, 0, TAU, 18, Color(ink, alpha), 3.0, true)
			for i in 8:
				var ang := TAU * float(i) / 8.0
				var a := center + Vector2.from_angle(ang) * cs * 0.32
				var b := center + Vector2.from_angle(ang) * cs * 0.44
				draw_line(a, b, Color(ink, alpha), 3.0, true)
		"j":
			# Zahnlücke: Zahnrad mit Lücke; gefüllt = dunkler Kern
			draw_arc(center, cs * 0.32, 0.5, TAU - 0.5, 16, Color(ink, 0.95), 3.0, true)
			for i in 6:
				var ang2 := 0.6 + (TAU - 1.2) * float(i) / 6.0
				draw_line(center + Vector2.from_angle(ang2) * cs * 0.32,
					center + Vector2.from_angle(ang2) * cs * 0.44, Color(ink, 0.95), 3.0, true)
			if _used:
				draw_circle(center, cs * 0.2, Color(ink, 0.9))
		"i":
			if _spr != null and _used:
				var empty := load("res://textures/quirks/InkBehälterEmpty.png") as Texture2D
				if empty != null:
					_spr.texture = empty
		"V":
			# Tintensauger: Trichter, der nach dem Bezahlen voll ist
			draw_colored_polygon(PackedVector2Array([
				Vector2(cs * 0.2, cs * 0.25), Vector2(cs * 0.8, cs * 0.25),
				Vector2(cs * 0.5, cs * 0.75),
			]), Color(ink, 0.85 if _used else 0.35))
			draw_line(Vector2(cs * 0.5, cs * 0.7), Vector2(cs * 0.5, cs * 0.92), ink, 3.0, true)
		"N":
			if _spr != null:
				_spr.visible = not _used
				_spr.modulate = Color(0.72, 0.84, 1.0)
		"p":
			if _spr != null:
				_spr.visible = not _used
			if not _used:
				draw_line(Vector2(2, cs - 4), Vector2(cs - 2, cs - 4), Color(ink, 0.6), 2.0, true)
		"h":
			if _spr != null:
				_spr.modulate = Color(1, 1, 1, 1.0 if _near else 0.0)
		"a":
			# Sand: Körnung; versunkene Tinte = fester dunkler Sandblock
			if _used:
				draw_rect(Rect2(2, 2, cs - 4, cs - 4), Color(0.4, 0.3, 0.16, 0.9))
				draw_rect(Rect2(2, 2, cs - 4, cs - 4), ink, false, 2.5)
			for i in 10:
				var px := 4.0 + WallPainter._h01(cell.x, cell.y, i * 2) * (cs - 8.0)
				var py := 4.0 + WallPainter._h01(cell.x, cell.y, i * 2 + 1) * (cs - 8.0)
				draw_circle(Vector2(px, py), 1.6, Color(0.65, 0.5, 0.25, 0.75))
		"f":
			# Sperrzone: rote Diagonal-Schraffur
			var step := 9.0
			var k := -cs
			while k < cs:
				draw_line(Vector2(maxf(0, k), maxf(0, -k)),
					Vector2(minf(cs, k + cs), minf(cs, cs - k)),
					Color(0.8, 0.2, 0.15, 0.4), 2.0, true)
				k += step
		"t":
			# Klebestreifen: gelbes Band am Zellboden
			draw_rect(Rect2(1, cs - 12, cs - 2, 10), Color(0.62, 0.70, 0.78, 0.7))
			draw_line(Vector2(1, cs - 12), Vector2(cs - 1, cs - 12), Color(ink, 0.5), 1.5, true)
		"m":
			# Magnet: Hufeisen
			draw_arc(center + Vector2(0, -3), cs * 0.26, PI, TAU, 14, Color(0.75, 0.2, 0.2), 5.0, true)
			draw_line(center + Vector2(-cs * 0.26, -3), center + Vector2(-cs * 0.26, 8), Color(0.75, 0.2, 0.2), 5.0, true)
			draw_line(center + Vector2(cs * 0.26, -3), center + Vector2(cs * 0.26, 8), accent, 5.0, true)
		"[", "]":
			# Förderband: Rollenlinie + Richtungspfeile
			var y := cs * 0.5
			draw_line(Vector2(2, y), Vector2(cs - 2, y), ink, 3.0, true)
			var dirx := -1.0 if ch == "[" else 1.0
			for i in 2:
				var x0 := cs * (0.32 + 0.36 * float(i))
				draw_line(Vector2(x0, y - 6 * 0.0 - 8), Vector2(x0 + dirx * 8.0, y - 8), Color(ink, 0.7), 2.0, true)
				draw_line(Vector2(x0 + dirx * 8.0, y - 8), Vector2(x0 + dirx * 4.0, y - 13), Color(ink, 0.7), 2.0, true)
		"l":
			# Lampe: Schirm oben in der Zelle, darunter der Lichtkegel bis zum
			# ersten Hindernis (folgt dem Zustand: ein Echo wirft Schatten).
			var depth := float(maxi(_cone, 0)) * cs
			if depth > 0.0:
				draw_colored_polygon(PackedVector2Array([
					Vector2(cs * 0.3, cs * 0.62), Vector2(cs * 0.7, cs * 0.62),
					Vector2(cs * 0.96, cs + depth), Vector2(cs * 0.04, cs + depth),
				]), Color(GOLD, 0.34))
				draw_line(Vector2(cs * 0.3, cs * 0.62), Vector2(cs * 0.04, cs + depth), Color(GOLD, 0.8), 2.0, true)
				draw_line(Vector2(cs * 0.7, cs * 0.62), Vector2(cs * 0.96, cs + depth), Color(GOLD, 0.8), 2.0, true)
			draw_line(Vector2(cs * 0.5, 0), Vector2(cs * 0.5, cs * 0.2), ink, 3.0, true)
			draw_colored_polygon(PackedVector2Array([
				Vector2(cs * 0.36, cs * 0.2), Vector2(cs * 0.64, cs * 0.2),
				Vector2(cs * 0.84, cs * 0.6), Vector2(cs * 0.16, cs * 0.6)]), Color(ink, 0.92))
			draw_circle(Vector2(cs * 0.5, cs * 0.66), cs * 0.1, GOLD)
		"<", ">":
			# Waagschale: eine flache Schale auf aktueller Höhe, an zwei
			# Ketten aufgehängt. Sie ist der Boden der Zelle darüber.
			var py2 := float(_pan_offset) * cs + 6.0
			draw_colored_polygon(PackedVector2Array([Vector2(2, py2), Vector2(cs - 2, py2),
				Vector2(cs - 12, py2 + 16), Vector2(12, py2 + 16)]), Color(ink, 0.9))
			draw_line(Vector2(2, py2), Vector2(cs - 2, py2), ink, 4.0, true)
			draw_line(Vector2(8, py2), Vector2(cs * 0.5, py2 - cs * 0.55), Color(ink, 0.6), 2.0, true)
			draw_line(Vector2(cs - 8, py2), Vector2(cs * 0.5, py2 - cs * 0.55), Color(ink, 0.6), 2.0, true)
		_:
			pass

## Zellen unter der Lampe, die das Licht erreicht (wie PuzzleRules._lamp_step:
## bis zum ersten Festen; ein Echo in der Säule wird noch beleuchtet).
func _cone_cells(s: PuzzleState) -> int:
	if data == null:
		return 2
	var depth := 0
	var cur := cell + Vector2i(0, 1)
	while data.in_bounds(cur) and depth < 14:
		if s != null and (s.wet.has(cur) or s.statues.has(cur)):
			return depth + 1
		var solid := data.at(cur) == "#"
		if s != null:
			solid = PuzzleRules.is_solid(data, s, cur)
		if solid:
			break
		depth += 1
		cur += Vector2i(0, 1)
	return depth

func _dashed_rect(r: Rect2, col: Color, width: float) -> void:
	var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		draw_dashed_line(pts[i], pts[(i + 1) % 4], col, width, 9.0, true)
