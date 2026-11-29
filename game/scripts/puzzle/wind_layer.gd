class_name WindLayer
extends Node2D

## Wind im Raum sichtbar (Runde 6, Phase 5a): dünne Tuschestriche ziehen in
## Windrichtung durch die Luftzellen. Jeder Strich hat vorn eine Pfeilspitze
## und wird nach hinten blasser — schon ein Standbild zeigt die Richtung.
## Nur in Räumen mit `wind`, nur solange der Raum der aktuelle ist, höchstens
## MAX_STREAKS Striche und rund 30 Neuzeichnungen pro Sekunde. Reine
## Darstellung, keine Regel.

const MAX_STREAKS := 16
const REDRAW := 1.0 / 30.0

var room: RoomView
var dir := 1
var strength := 1
var ink := Color(0.10, 0.09, 0.08)
## Jeder Strich: [y, xa, xb, länge, tempo, phase, welle]
var _streaks: Array = []
var _t := 0.0
var _acc := 0.0

func setup(p_room: RoomView) -> void:
	room = p_room
	var d := room.data
	dir = signi(d.wind)
	strength = absi(d.wind)
	ink = room.theme_res.wall_ink
	var cs := PuzzleGrid.CELL_SIZE
	var cands: Array = []
	for r in d.rows:
		var c := 0
		while c < d.cols:
			if _air(d, Vector2i(c, r)):
				var c0 := c
				while c < d.cols and _air(d, Vector2i(c, r)):
					c += 1
				if c - c0 >= 2:
					var n := maxi(1, int(round(float(c - c0) / 2.5)))
					for k in n:
						var tl := room.grid.cell_top_left(Vector2i(c0, r))
						cands.append([
							tl.y + cs * (0.16 + 0.5 * WallPainter._h01(c0 + k, r, 71)),
							tl.x, tl.x + float(c - c0) * cs,
							30.0 + 22.0 * WallPainter._h01(c0, r + k, 72),
							(62.0 + 40.0 * WallPainter._h01(c0 + k, r, 73)) * (0.75 + 0.25 * float(strength)),
							(float(k) + WallPainter._h01(c0, r, 74 + k)) / float(n),
							WallPainter._hs(c0 + k, r, 75)])
			else:
				c += 1
	# zu viele Kandidaten: gleichmäßig ausdünnen
	var stepf := maxf(1.0, float(cands.size()) / float(MAX_STREAKS))
	var f := 0.0
	while int(f) < cands.size() and _streaks.size() < MAX_STREAKS:
		_streaks.append(cands[int(f)])
		f += stepf
	z_index = 3
	set_process(not _streaks.is_empty())

static func _air(d: PuzzleLevelData, cell: Vector2i) -> bool:
	var ch := d.at(cell)
	return ch != "#" and ch != "h"

func _process(delta: float) -> void:
	if room.scene == null or room.scene.rooms.size() <= room.scene.room_index \
			or room.scene.current_room() != room:
		return
	_t += delta
	_acc += delta
	if _acc >= REDRAW:
		_acc = 0.0
		queue_redraw()

func _draw() -> void:
	for s: Array in _streaks:
		var y: float = s[0]
		var xa: float = s[1]
		var xb: float = s[2]
		var length: float = s[3]
		var span := xb - xa - length - 8.0
		if span <= 4.0:
			continue
		var cycle := (span + 24.0) / float(s[4])
		var u := fposmod(_t / cycle + float(s[5]), 1.0)
		var travel := u * (span + 24.0)
		if travel > span:
			continue  # Pause zwischen zwei Durchgängen
		var k := travel / span
		var env := clampf(minf(k, 1.0 - k) * 5.0, 0.0, 1.0)
		if env <= 0.02:
			continue
		# Kopf (vorn) und Schweif (hinten) in Windrichtung
		var head_x := (xa + 4.0 + length + travel) if dir > 0 else (xb - 4.0 - length - travel)
		var head := Vector2(head_x, y + sin(_t * 2.0 + float(s[6]) * 6.0) * 2.0)
		var back := Vector2(-float(dir), 0.0)
		var wave := float(s[6]) * 3.0
		var p1 := head + back * length * 0.4 + Vector2(0, wave)
		var p2 := head + back * length * 0.75 + Vector2(0, -wave * 0.6)
		var p3 := head + back * length
		var a := 0.62 * env
		draw_line(p3, p2, Color(ink, a * 0.25), 1.6, true)
		draw_line(p2, p1, Color(ink, a * 0.55), 2.0, true)
		draw_line(p1, head, Color(ink, a), 2.4, true)
		draw_line(head, head + Vector2(-float(dir) * 9.0, -6.0), Color(ink, a), 2.4, true)
		draw_line(head, head + Vector2(-float(dir) * 9.0, 6.0), Color(ink, a), 2.4, true)
