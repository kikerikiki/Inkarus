class_name MarkPlace
extends RefCounted

## Lauf S2, B3: Wo das Schildchen über einem nassen Echo sitzt (Regen-Anzeige
## `regen_anzeige` und Nass-Anzeige `nass_anzeige`, beide in `EchoSprite.Drops`).
##
## Es liegt nie über Inky. Standard ist die Lage von früher: Spitze mittig über
## dem Kopf des Echos (TOP). Steht jemand im Weg, nimmt es die erste Lage, die
## nichts Wichtiges verdeckt: seitlich auf der Seite, die von Inky wegzeigt,
## dann die andere Seite, dann schräg oben neben Inky, zuletzt unter dem Echo.
## Seitlich bleibt das Schildchen aufrecht (die Tropfen auch); nur sein Zeiger
## wandert an die Seite, sodass die Spitze auf das Echo zeigt.
##
## Gemessen wird an dem, was zu SEHEN ist (FigureBounds): Inkys Bild je Pose samt
## Effekten des Skins, die Echos, die Schildchen der anderen Echos, Inkys
## eigener Zähler. Dazu kommen Ausgang, Schalter, Tropfen und Gefahren des Raums.
## Das Schildchen bleibt im Raum und unter dem Rand der Kopfzeile.
##
## Ruhig: Es wechselt nicht bei jeder Kleinigkeit (eine bessere Lage muss kurz frei
## bleiben, bevor es zurückkehrt), gleitet in die neue Lage und springt bei
## „Bewegung reduzieren“ sofort. Inkys Weg wird ein Stück vorausgerechnet,
## damit es ihm aus dem Weg geht, bevor er da ist.
## Rein darstellend: Es liest nur Nodes und Zustand und ändert keine Regel.

const CS := PuzzleGrid.CELL_SIZE
## Mitte des Schildchens über seiner Spitze (Standardlage; Zeile 25,5 und 61 von 144).
const BODY_C := Vector2(0.0, -18.5)
const BODY_H := 23.0
## Länge des Zeigers zwischen Schildchen und Spitze.
const TAIL := 7.0
## Abstand zu Inky beim Wählen, Vorausrechnung seines Wegs in Sekunden und
## als Höchstweg in Pixeln.
const MARGIN := 3.0
const LOOK := 0.22 * LevelAnimator.INKY_TEMPO   # Lauf T7: Inky ist langsamer, der Weg voraus bleibt gleich lang
const LOOK_MAX := 60.0
const LOOK_Y := 6.0
## Weite Zone um Inky, in der ein gleitendes Schildchen sofort ans Ziel springt (Verzug
## von ein bis zwei Bildern zwischen Inkys Tween und dem Schildchen).
const GUARD := 18.0
## Zuschlag unter Inky für Lagen oberhalb des Echos (er fällt auf das Echo zu).
const HALO_BELOW := 14.0
## So lange muss eine bessere Lage frei sein, bevor das Schildchen zurückkehrt.
const HOLD := 0.25 * LevelAnimator.INKY_TEMPO
## Zeitkonstante des Gleitens.
const GLIDE := 0.06
## Seitlich sitzt die Spitze so tief unter dem Scheitel des Echos (unter Inkys Füßen).
const SIDE_DROP := 22.0
## So weit darf das Schildchen über den Rand des Rasters ragen (Standardlage
## eines Echos in der obersten Zeile), solange es unter der Kopfzeile bleibt.
const OVERHANG := 24.0
## Zellzeichen, die ein Schildchen nicht verdecken soll: Ausgänge, Tropfen,
## Gefahren, Platten, Türen, Tintenfass, Sauger, Lampe, Wurfpunkte.
const KEEP_FREE := "EX*x^zL~PQDFiVlo"

enum Where { TOP, LEFT, RIGHT, UP_LEFT, UP_RIGHT, BELOW }

## Alles, was ein Raum je Bild für alle seine Schildchen braucht.
class Ctx:
	extends RefCounted
	var frame := -1
	var cells: Array[Rect2] = []      # Zellen, die frei bleiben sollen (Raum-Koordinaten)
	var cells_ready := false
	var prev := Vector2.ZERO
	var has_prev := false
	var vel := Vector2.ZERO
	var inky_g := Rect2()             # global, jetzt
	var swept_g := Rect2()            # global, mit Vorausrechnung (senkrecht kaum)
	var full_g := Rect2()             # global, mit Vorausrechnung in alle Richtungen
	var counter_g := Rect2()          # Inkys Zähler
	var marks_g: Array[Rect2] = []    # Ziele der Schildchen, die schon gewählt sind


# ---------------------------------------------------------------- Zeichnen

## Der Zeiger eines Schildchens: von der Kante von `body` zur Spitze `tip`.
static func draw_tail(ci: CanvasItem, tip: Vector2, body: Rect2, alpha: float = 1.0) -> void:
	var c := body.get_center()
	var d := tip - c
	var hx := body.size.x * 0.5
	var hy := body.size.y * 0.5
	if absf(d.x) < 0.01 and absf(d.y) < 0.01:
		return
	var tx := hx / absf(d.x) if absf(d.x) > 0.001 else INF
	var ty := hy / absf(d.y) if absf(d.y) > 0.001 else INF
	var horizontal := tx < ty
	var p := c + d * minf(minf(tx, ty), 1.0)
	var n := Vector2(signf(d.x), 0.0) if horizontal else Vector2(0.0, signf(d.y))
	var u := Vector2(0.0, 1.0) if horizontal else Vector2(1.0, 0.0)
	var half := 5.0
	var lim := (hy if horizontal else hx) - 4.0
	var along := clampf(p.dot(u) - c.dot(u), -lim, lim)
	var base := c + u * along + n * (hx if horizontal else hy)
	var a := base + u * half - n * 2.0
	var b := base - u * half - n * 2.0
	var paper := Color(RainArt.PAPER, alpha)
	var ink := Color(RainArt.INK, alpha)
	ci.draw_colored_polygon(PackedVector2Array([a, b, tip]), paper)
	ci.draw_polyline(PackedVector2Array([a + n * 1.5, tip, b + n * 1.5]), ink, 2.0, true)

## Die Nass-Anzeige (`nass_anzeige`, Bild `f`) mit der Spitze auf `tip`; `shift`
## verschiebt das Schildchen gegen die Standardlage über der Spitze, der Zeiger folgt.
static func draw_nass(ci: CanvasItem, tip: Vector2, f: int, shift: Vector2) -> void:
	var s := EchoSprite.MARK_PX
	var top := tip.y - EchoSprite.MARK_TIP * s / 144.0
	if shift.length() < 0.05 or f >= 2:
		ObjectArt.draw(ci, "nass_anzeige", f, Rect2(tip.x - s * 0.5 + shift.x, top + shift.y, s, s))
		return
	var cut := 47.0 / 144.0   # ohne den Zeiger des Bildes (ab Zeile 47)
	ObjectArt.draw(ci, "nass_anzeige", f,
		Rect2(tip.x - s * 0.5 + shift.x, top + shift.y, s, s * cut), Rect2(0, 0, 1, cut))
	close_gap(ci, "nass_anzeige", f, tip, shift)
	var size := Vector2(46.0, BODY_H)
	draw_tail(ci, tip, Rect2(tip + BODY_C + shift - size * 0.5, size))

## Schließt die Lücke im unteren Rand des Bildes, wo dort der Zeiger ansetzte
## (Zeile 43 bis 46, Spalte 61 bis 82 von 144), wenn der Zeiger an anderer Stelle
## sitzt: mit einem Stück des Rands daneben (Spalte 36 bis 58) aus demselben Bild.
## So liegt es immer in einer Linie mit dem Rand, auch zwischen zwei Pixeln.
static func close_gap(ci: CanvasItem, strip: String, f: int, tip: Vector2, shift: Vector2, alpha: float = 1.0) -> void:
	var px := CS / 144.0
	var at := Vector2(tip.x - CS * 0.5, tip.y - EchoSprite.MARK_TIP * px) + shift
	ObjectArt.draw(ci, strip, f, Rect2(at + Vector2(61.0, 43.0) * px, Vector2(22.0, 4.0) * px),
		Rect2(36.0 / 144.0, 43.0 / 144.0, 22.0 / 144.0, 4.0 / 144.0), Color(1, 1, 1, alpha))

# ---------------------------------------------------------------- Lauf je Bild

static func _room_of(n: Node) -> RoomView:
	var p := n.get_parent()
	while p != null and not (p is RoomView):
		p = p.get_parent()
	return p as RoomView

## Aufruf aus `Drops._process`: wählt (einmal je Bild und Raum) die Lage aller
## Schildchen und lässt dieses eines dorthin gleiten.
static func tick(d: Node2D, st: MarkSpot, delta: float, size: Vector2) -> void:
	if not d.is_visible_in_tree():
		return
	var frame := Engine.get_process_frames()
	var room := _room_of(d)
	if room != null:
		_solve(room, delta, frame - st.last_frame > 3)
	var fresh := frame - st.last_frame > 3
	st.last_frame = frame
	var before := [st.tip, st.body]
	if fresh or ObjectArt.reduced():
		st.tip = st.goal_tip
		st.body = st.goal_body
	else:
		var k := 1.0 - exp(-delta / GLIDE)
		st.tip = st.tip.lerp(st.goal_tip, k)
		st.body = st.body.lerp(st.goal_body, k)
		if st.tip.distance_to(st.goal_tip) < 0.05 and st.body.distance_to(st.goal_body) < 0.05:
			st.tip = st.goal_tip
			st.body = st.goal_body
		elif room != null:
			# Unterwegs nie über Inky: Läge das Schildchen jetzt auf ihm, springt es ans Ziel.
			var ctx: Ctx = room.get_meta("mark_ctx") if room.has_meta("mark_ctx") else null
			if ctx != null and ctx.full_g.size != Vector2.ZERO:
				var inv := d.get_global_transform().affine_inverse()
				var zone := FigureBounds.bbox(inv, ctx.full_g.grow(GUARD))
				var inky := FigureBounds.bbox(inv, ctx.inky_g)
				if _rect_of(st.tip, st.body, size).intersects(zone) \
						and not _rect_of(st.goal_tip, st.goal_body, size).intersects(inky):
					st.tip = st.goal_tip
					st.body = st.goal_body
	if before[0] != st.tip or before[1] != st.body:
		d.queue_redraw()

## Schildchen samt Zeiger als Rechteck (Raum des Drops-Nodes).
## Lauf T7: Zur früheren Lage kehrt es nur zurück, wenn Inky auch einen Schritt weiter
## nicht hineinliefe. Inky ist jetzt langsamer: Steht er zwischen zwei Zügen neben
## dem Echo, wäre die Lage frei, bis der nächste Schritt sie wieder besetzt, und das
## Schildchen sprang hin und zurück.
static func _calm_for_return(rect: Rect2, inky_full: Rect2) -> bool:
	if inky_full.size == Vector2.ZERO:
		return true
	return not rect.intersects(inky_full.grow_individual(CS, 0.0, CS, 0.0))

static func _rect_of(tip_off: Vector2, body_off: Vector2, size: Vector2) -> Rect2:
	var tip0 := Vector2(0.0, -EchoSprite.MARK_GAP)
	var r := Rect2(tip0 + BODY_C + body_off - size * 0.5, size)
	return r.expand(tip0 + tip_off)

static func _solve(room: RoomView, delta: float, force: bool = false) -> void:
	var frame := Engine.get_process_frames()
	var ctx: Ctx = room.get_meta("mark_ctx") if room.has_meta("mark_ctx") else null
	if ctx == null:
		ctx = Ctx.new()
		room.set_meta("mark_ctx", ctx)
	if ctx.frame == frame and not force:
		return
	ctx.frame = frame
	var scene := room.scene
	if scene == null or scene.rooms.is_empty() or scene.current_room() != room or scene.state == null:
		return
	# Alle Echos des Raums und ihre Schildchen, von oben nach unten und links nach rechts.
	var echoes: Array[EchoSprite] = []
	for e: EchoSprite in room.echo_sprites():
		echoes.append(e)
	var marked: Array[EchoSprite] = []
	for e in echoes:
		if e.drops != null and e.drops.is_visible_in_tree() and not e.drops.flash:
			marked.append(e)
	if marked.is_empty():
		return
	marked.sort_custom(func(a: EchoSprite, b: EchoSprite) -> bool:
		var pa := a.get_global_transform().origin
		var pb := b.get_global_transform().origin
		return pa.y < pb.y - 0.5 or (absf(pa.y - pb.y) <= 0.5 and pa.x < pb.x))
	_measure_inky(scene, ctx, delta)
	ctx.marks_g.clear()
	if not ctx.cells_ready:
		_collect_cells(room, ctx)
	var rg := room.get_global_transform()
	var statics: Array[Rect2] = []
	for r in ctx.cells:
		statics.append(FigureBounds.bbox(rg, r))
	for c: Vector2i in scene.state.dark:
		statics.append(FigureBounds.bbox(rg, room.grid.cell_rect(c).grow(-10.0)))
	var allowed_g := _allowed(room, scene)
	var body_g: Dictionary = {}
	for e in echoes:
		body_g[e] = FigureBounds.echo(e, Transform2D.IDENTITY)
	for e in marked:
		_place(e, ctx, statics, allowed_g, body_g, delta)

## Inkys sichtbare Figur jetzt und mit Vorausrechnung, dazu sein Zähler.
static func _measure_inky(scene: PuzzleLevelScene, ctx: Ctx, delta: float) -> void:
	ctx.inky_g = Rect2()
	ctx.swept_g = Rect2()
	ctx.full_g = Rect2()
	ctx.counter_g = Rect2()
	var pn := scene.player_node
	var spr := scene.player_sprite
	if pn == null or spr == null or not pn.visible or not spr.visible:
		ctx.has_prev = false
		return
	var r := FigureBounds.inky(spr, Transform2D.IDENTITY)
	if r.size == Vector2.ZERO:
		return
	# Lauf T7: Die Geschwindigkeit kommt vom Knoten, nicht von der Mitte des sichtbaren
	# Bildes: Wechselt das Laufbild mit dem Weg (Füße am Boden), springt die Mitte
	# von Pose zu Pose und ließe die Vorausrechnung und damit das Schildchen zappeln.
	var c := pn.get_global_transform().origin
	if ctx.has_prev and delta > 0.0001:
		var raw := (c - ctx.prev) / delta
		ctx.vel = ctx.vel.lerp(raw if raw.length() < 4000.0 else Vector2.ZERO, 0.5)
	else:
		ctx.vel = Vector2.ZERO
	ctx.prev = c
	ctx.has_prev = true
	var ahead := (ctx.vel * LOOK).limit_length(LOOK_MAX)
	var ahead_x := Vector2(ahead.x, clampf(ahead.y, -LOOK_Y, LOOK_Y))   # Fallen auf das Echo trifft die Seiten nicht
	ctx.inky_g = r
	ctx.swept_g = r.merge(r.grow(MARGIN).merge(Rect2(r.position + ahead_x, r.size).grow(MARGIN)))
	ctx.full_g = r.merge(r.grow(MARGIN).merge(Rect2(r.position + ahead, r.size).grow(MARGIN)))
	ctx.full_g = ctx.full_g.grow_individual(0.0, 0.0, 0.0, HALO_BELOW)   # Fall: ein Bild Verzug
	var mark := pn.get_node_or_null("RainMark") as RainArt.InkyMark
	if mark != null and mark.visible:
		var sz := RainArt.counter_size(mark.count, mark.total)
		ctx.counter_g = FigureBounds.bbox(mark.get_global_transform(),
			Rect2(-sz.x * 0.5, -(TAIL + sz.y), sz.x, TAIL + sz.y)).grow(1.0)

static func _collect_cells(room: RoomView, ctx: Ctx) -> void:
	ctx.cells_ready = true
	ctx.cells.clear()
	var d := room.data
	for y in d.rows:
		for x in d.cols:
			var c := Vector2i(x, y)
			if KEEP_FREE.contains(d.at(c)):
				ctx.cells.append(room.grid.cell_rect(c).grow(-10.0))

## Wohin ein Schildchen darf (global): im Raster des Raums, etwas über dem oberen
## Rand erlaubt, aber unter dem Rand der Kopfzeile.
static func _allowed(room: RoomView, scene: PuzzleLevelScene) -> Rect2:
	var g := room.grid
	var field := Rect2(g.origin, Vector2(float(g.cols), float(g.rows)) * CS)
	var fg := FigureBounds.bbox(room.get_global_transform(), field)
	var view := scene.get_viewport_rect().size
	var head := LevelHud.HEAD_BOTTOM + SafeArea.level_push(view).x
	var z := absf(room.get_global_transform().get_scale().y)
	var top := maxf(head + 2.0, fg.position.y - OVERHANG * z)
	return Rect2(fg.position.x, top, fg.size.x, maxf(0.0, fg.end.y - top))

static func _place(e: EchoSprite, ctx: Ctx, statics: Array[Rect2], allowed_g: Rect2,
		body_g: Dictionary, delta: float) -> void:
	var d := e.drops
	var st: MarkSpot = d.place
	var xf := d.get_global_transform()
	var inv := xf.affine_inverse()
	var size := d.body_size()
	var tip0 := Vector2(0.0, -EchoSprite.MARK_GAP)
	var echo_r := FigureBounds.bbox(inv, body_g[e]) if (body_g[e] as Rect2).size != Vector2.ZERO \
		else Rect2(tip0 + Vector2(-18.0, EchoSprite.MARK_GAP), Vector2(36.0, 56.0))
	var allowed := FigureBounds.bbox(inv, allowed_g)
	# Hindernisse im Raum dieses Schildchens.
	var inky := FigureBounds.bbox(inv, ctx.swept_g) if ctx.swept_g.size != Vector2.ZERO else Rect2()
	var inky_full := FigureBounds.bbox(inv, ctx.full_g) if ctx.full_g.size != Vector2.ZERO else Rect2()
	var inky_c := FigureBounds.bbox(inv, ctx.counter_g) if ctx.counter_g.size != Vector2.ZERO else Rect2()
	var others: Array[Rect2] = []
	for o: EchoSprite in body_g:
		if o != e and (body_g[o] as Rect2).size != Vector2.ZERO:
			others.append(FigureBounds.bbox(inv, body_g[o]))
	for m in ctx.marks_g:
		others.append(FigureBounds.bbox(inv, m))
	if inky_c.size != Vector2.ZERO:
		others.append(inky_c)
	var soft: Array[Rect2] = []
	for s in statics:
		soft.append(FigureBounds.bbox(inv, s))
	# Lagen: [Spitze, Mitte des Schildchens] im Raum des Drops-Nodes.
	var cand: Array = []
	var inky_left := inky.size != Vector2.ZERO and inky.get_center().x < echo_r.get_center().x
	var side_y := minf(echo_r.position.y + SIDE_DROP, echo_r.end.y - 6.0)
	var tip_l := Vector2(echo_r.position.x - 1.0, side_y)
	var tip_r := Vector2(echo_r.end.x + 1.0, side_y)
	var left := [Where.LEFT, tip_l, tip_l + Vector2(-(TAIL + size.x * 0.5), 0.0)]
	var right := [Where.RIGHT, tip_r, tip_r + Vector2(TAIL + size.x * 0.5, 0.0)]
	var up_l := [Where.UP_LEFT, tip0, Vector2(tip0.x - (size.x * 0.5 + 22.0), tip0.y - (TAIL + size.y * 0.5))]
	var up_r := [Where.UP_RIGHT, tip0, Vector2(tip0.x + (size.x * 0.5 + 22.0), tip0.y - (TAIL + size.y * 0.5))]
	var tip_b := Vector2(echo_r.get_center().x, echo_r.end.y + 1.0)
	var below := [Where.BELOW, tip_b, tip_b + Vector2(0.0, TAIL + size.y * 0.5)]
	cand.append([Where.TOP, tip0, tip0 + BODY_C])
	if inky_left:
		cand.append_array([right, left, up_r, up_l, below])
	else:
		cand.append_array([left, right, up_l, up_r, below])
	var costs: Array[float] = []
	var rects: Array[Rect2] = []
	var best := 0
	for i in cand.size():
		var c: Array = cand[i]
		var tip: Vector2 = c[1]
		var mid: Vector2 = c[2]
		var rect := Rect2(mid - size * 0.5, size).expand(tip)
		var cost := float(i) * 0.01
		if not allowed.grow(0.5).encloses(rect):
			cost += 100.0
		var iw := inky_full if i == 0 or (cand[i] as Array)[0] in [Where.UP_LEFT, Where.UP_RIGHT] else inky
		if iw.size != Vector2.ZERO and rect.intersects(iw):
			cost += 100.0
		for o in others:
			if rect.intersects(o):
				cost += 30.0
		for s in soft:
			if rect.intersects(s):
				cost += 5.0
		costs.append(cost)
		rects.append(rect)
		if cost < costs[best]:
			best = i
	# Ruhig bleiben: Die jetzige Lage hält, solange sie nicht schlechter ist als die beste;
	# zu einer früheren, freien Lage kehrt es erst zurück, wenn sie kurz frei war.
	st.costs = costs
	var cur := 0
	for i in cand.size():
		if (cand[i] as Array)[0] == st.where:
			cur = i
	var pick := cur
	if costs[cur] >= 1.0:
		if costs[best] < costs[cur]:
			# Lauf T7: Steht jemand im Weg (Inky: >= 100), wechselt es sofort. Stört
			# die jetzige Lage nur Weiches (Schildchen, Zierrat), wechselt es erst,
			# wenn die bessere kurz frei war: sonst sprang es bei einem Schritt Inkys
			# hin und gleich wieder zurück.
			if costs[cur] >= 100.0 or st.better >= HOLD:
				pick = best
				st.better = 0.0
			else:
				st.better += delta
		else:
			st.better = 0.0
	elif best < cur and costs[best] < 1.0 and _calm_for_return(rects[best], inky_full):
		st.better += delta
		if st.better >= HOLD:
			pick = best
			st.better = 0.0
	else:
		st.better = 0.0
	var chosen: Array = cand[pick]
	st.where = chosen[0]
	st.goal_tip = (chosen[1] as Vector2) - tip0
	st.goal_body = (chosen[2] as Vector2) - (tip0 + BODY_C)
	ctx.marks_g.append(FigureBounds.bbox(xf, Rect2((chosen[2] as Vector2) - size * 0.5, size)
		.expand(chosen[1] as Vector2)))
