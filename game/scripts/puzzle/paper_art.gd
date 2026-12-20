class_name PaperArt
extends RefCounted

## Die Mechaniken von Welt 3 (Origami) und Welt 5 (Tuschebild) aus den Streifen
## des Grafikpakets (Lauf B, Teil 1; vorher Platzhalter aus Lauf A, A3). Die
## Zell-Klassen rechnen nur, welches Bild zu welchem Zustand gehört; Bildzahl
## und fps stehen in data/object_strips.json (ObjectArt).
##
## Reine Darstellung: Was fest ist, wer stirbt und wohin etwas fliegt, sagt
## allein PuzzleRules.

const CS := PuzzleGrid.CELL_SIZE
## Gemessen wird in einem 72er-Raster je Zelle.
const U := CS / 72.0

const DANGER := Color(0.78, 0.22, 0.16)

## Wie weit unter der Zelloberkante die Fläche liegt, auf der man steht,
## gemessen an den Streifen (PuzzleLevelScene.support_drop).
const SHIP_DROP := 9.0 * U
## Lauf D, 4.2: Der Koi liegt ganz im Wasser, nur sein Rücken schaut heraus.
## Er ist um KOI_SINK tiefer gezeichnet als sein Streifen; die Wasserlinie
## liegt WATERLINE unter der Zellmitte (gemessen am Streifen
## pfuetze_wasser). Was auf ihm steht, steht bündig auf dem Rücken.
const KOI_SINK := 38.0 * U
const WATERLINE := 12.0 * U
const KOI_DROP := 6.0 * U + KOI_SINK
## Lauf N7 E: Das gemalte Koi-Bild schwimmt an der Oberfläche (Rücken bei Zeile 34 von 128), die
## Wasserlinie des gemalten Wassers liegt bei Zeile 36 von 128. Sein Bild ist nicht abgesenkt.
const KOI_DROP_N7 := 34.0 / 128.0 * CS
const WATERLINE_N7 := 36.0 / 128.0 * CS - CS * 0.5

static func n7_koi(welt: int) -> bool:
	return N7Stil.hat_element(welt, "koi")

## Versatz von Fracht auf dem Koi in der Welt `welt` (0 = alte Bilder).
static func koi_drop(welt: int = 0) -> float:
	return KOI_DROP_N7 if n7_koi(welt) else KOI_DROP

static func koi_sink(welt: int = 0) -> float:
	return 0.0 if n7_koi(welt) else KOI_SINK

## Wasserlinie relativ zur Zellmitte (Auflösen im Wasser).
static func waterline(welt: int = 0) -> float:
	return WATERLINE_N7 if N7Stil.hat_element(welt, "wasser") else WATERLINE
const FROG_DROP := 23.0 * U

## Der Frosch füllt im Streifen nur gut die halbe Zelle: so breit gezeichnet,
## wie die Zelle es zulässt, die Füße auf dem Zellboden.
const FROG_RECT := Rect2(-41.0 * U, -42.95 * U, 80.6 * U, 80.6 * U)
## Faltboden: der Teil des Bildes, der die Zelle füllt (Bild 4 bündig).
const FOLD_PART := Rect2(3.0 / 144.0, 4.0 / 144.0, 141.0 / 144.0, 135.0 / 144.0)
## Strich (Lauf E): Das Bild ist die Zelle, unbeschnitten. Seine dunkle
## Trittkante (Zeile 9 von 144) liegt auf der Oberkante der Zelle; dort
## stehen Inky und Echos bündig. Der Ansatz liegt genauso hoch.
const TREAD := 9.0 / 144.0
## Pinselpunkt: Sockelstrich auf Zeile 134 von 144. Ein Echo im Punkt steht
## darauf (PuzzleLevelScene.cargo_drop), auch wenn darunter Luft ist.
const BRUSH_BASE := 134.0 / 144.0
const BRUSH_DROP := -(1.0 - BRUSH_BASE) * CS
## Ansatz zum Strich nach oben (Lauf F, 2.2: `strich_ansatz_hoch`, nicht
## mehr der gedrehte waagerechte): Das Bild ist die Zelle, oben bündig mit
## dem Halm der Leiter; Tinte nur in den oberen 86 von 144 Zeilen.
const ANSATZ_UP_LEN := 86.0 / 144.0
## Vorschau beim Zielen: dieselben Bilder halb durchsichtig, nass blasser.
const PREVIEW_ALPHA := 0.5
const PREVIEW_ALPHA_WET := 0.3
## Unterkante der Blätter im Bild der Bambusspitze: Darüber ist kein Halm.
const BAMBOO_NECK := 46.0 / 144.0

## Lauf N7 E: Das gemalte Bild der Schere, zugeschnappt, um die Mitte auf diese Breite gestaucht.
const SCISSOR_SHUT := 0.35
## Lauf N7 E: Die Tür in Welt 3 (Ziehharmonika), offen auf diesen Anteil der Zellbreite.
const DOOR_OPEN_WIDTH := 0.15

## Dauer der kurzen Bewegungen. Nichts davon hält eine Aktion auf.
const FOLD_TIME := 0.3   # Lauf N12 W (C1): faltet sich in 0,3 s
## Lauf T7, B2: Koi, Froschflug und Anstoßen tragen Inky: sie laufen im Tempo
## von LevelAnimator.INKY_TEMPO.
const KOI_TIME := 0.16 * LevelAnimator.INKY_TEMPO
const STROKE_DRAW := 0.25
const STROKE_BACK := 0.15
## Lauf N14 A2: Jeder neue Bambus-Abschnitt wächst in dieser Zeit heraus, sein Blatt wächst mit; mehrere
## Abschnitte wachsen nacheinander, von unten nach oben.
const GROW_TIME := 0.4
const WAKE_TIME := 0.22
## Neigung und Ton des schlafenden Bambus.
const SLEEP_TILT := 0.17
const SLEEP_TONE := Color(0.82, 0.87, 0.82, 0.72)
## Froschwurf: Dauer des vollen Flugs über drei Bahnzellen.
const FLING_TIME := 0.2 * LevelAnimator.INKY_TEMPO

## Lauf D, 1.2: Der Flug folgt den Bahnzellen. `pts` sind die Mitten von Start
## und durchflogenen Bahnzellen (mindestens zwei Punkte). Bei t = i/n steht
## der Flieger genau in der Mitte von pts[i]. Dazwischen geht es gerade bis
## zur Zellgrenze und um jede Mitte in einem Viertelbogen, der in der Zelle
## bleibt: Die Bahn berührt Nachbarzellen höchstens in einer Ecke und
## schneidet nie eine feste Zelle.
static func flight_point(pts: Array, t: float) -> Vector2:
	var n := pts.size() - 1
	if n <= 0:
		return pts[0] if n == 0 else Vector2.ZERO
	var sv := clampf(t, 0.0, 1.0) * float(n)
	if sv <= 0.5:
		return (pts[0] as Vector2).lerp((pts[0] + pts[1]) * 0.5, sv * 2.0)
	if sv >= float(n) - 0.5:
		var m: Vector2 = (pts[n - 1] + pts[n]) * 0.5
		return m.lerp(pts[n], (sv - (float(n) - 0.5)) * 2.0)
	var i := clampi(int(round(sv)), 1, n - 1)
	var u := sv - (float(i) - 0.5)
	var a: Vector2 = (pts[i - 1] + pts[i]) * 0.5
	var c: Vector2 = pts[i]
	var b: Vector2 = (pts[i] + pts[i + 1]) * 0.5
	return a.lerp(c, u).lerp(c.lerp(b, u), u)

## Anstoßen am Hindernis: von `at` ein Stück auf `hit` zu und zurück (t 0..1).
const IMPACT_TIME := 0.09 * LevelAnimator.INKY_TEMPO
static func impact_point(at: Vector2, hit: Vector2, t: float) -> Vector2:
	return at.lerp(hit, 0.28 * sin(PI * clampf(t, 0.0, 1.0)))

# ---------------------------------------------------------------- Helfer

## Rote Schraffur mit zwei Pfeilspitzen: "bei der nächsten Aktion schlägt es
## hier zu" (dieselbe Sprache wie unter der Presse). `inward`: Die Spitzen
## zeigen von den Seiten zur Mitte (Schere) statt nach unten (Siegel).
static func strike_zone(ci: CanvasItem, o: Vector2, zone: Rect2, inward: bool) -> void:
	var z := Rect2(o + zone.position * U, zone.size * U)
	ci.draw_rect(z, Color(DANGER, 0.16))
	var step := CS * 0.16
	var k := -z.size.y
	while k < z.size.x:
		var a := Vector2(z.position.x + maxf(k, 0.0), z.position.y + maxf(-k, 0.0))
		var e := minf(z.size.x - maxf(k, 0.0), z.size.y - maxf(-k, 0.0))
		ci.draw_line(a, a + Vector2(e, e), Color(DANGER, 0.45), 2.0, true)
		k += step
	var c := z.get_center()
	if inward:
		for side: float in [-1.0, 1.0]:
			var x := c.x + side * z.size.x * 0.3
			ci.draw_polyline(PackedVector2Array([Vector2(x, c.y - CS * 0.1),
				Vector2(x - side * CS * 0.12, c.y), Vector2(x, c.y + CS * 0.1)]), DANGER, 4.5, true)
	else:
		for i in 2:
			var y0 := z.position.y + z.size.y * (0.2 + 0.34 * float(i))
			ci.draw_polyline(PackedVector2Array([Vector2(c.x - CS * 0.16, y0),
				Vector2(c.x, y0 + CS * 0.13), Vector2(c.x + CS * 0.16, y0)]), DANGER, 4.5, true)

## Die Vorschau eines Strichs in der Wurfvorschau (Lauf E): Ansatz und Strich
## aus denselben Bildern, halb durchsichtig; `wet` blasser (der Strich kommt
## erst beim Trocknen). `col` ist nur noch für die Ablehnung (rot getönt).
static func stroke_preview(ci: CanvasItem, grid: PuzzleGrid, owner: Vector2i, cells: Array,
		wet: bool, col: Color) -> void:
	if cells.is_empty():
		return
	var tint := Color.WHITE if col == PuzzleLevelScene.COLOR_ACCENT else col
	var mod := Color(tint, PREVIEW_ALPHA_WET if wet else PREVIEW_ALPHA)
	draw_ansatz(ci, grid, owner, cells, 1.0, mod)
	draw_stroke(ci, grid, owner, cells, float(cells.size()), mod)

## Lauf N12 C (D1): Der Ansatz entfällt. Der neue Pinselpunkt zeigt selbst in die
## Strichrichtung, der Strich beginnt in der Nachbarzelle. (Die Funktion bleibt, damit
## Aufrufer und Tests unverändert laufen.)
static func draw_ansatz(_ci: CanvasItem, _grid: PuzzleGrid, _owner: Vector2i, _cells: Array,
		_amount: float, _mod: Color = Color.WHITE) -> void:
	return

## Lauf N12 C (D1): Die Bilder des Pinselstrichs (128 x 64, eine Zelle breit, waagrecht kachelbar):
## `pinselstrich` für Anfang und Mitte, `pinselstrich_ende` mit der Spitze für das Ende. Immer die
## Bilder von Welt 5, auch wenn ein anderes Thema den Strich zeigt.
static func strich_tex(ende: bool) -> Texture2D:
	return N7Stil.element_tex(5, "pinselstrich_ende" if ende else "pinselstrich")

## Oberkante der Tuschefläche im Bild (Zeile 12 von 128 Zellbreiten): Sie liegt auf der Oberkante
## der Zelle, dort stehen Inky und Echos.
const STRICH_TOP := 12.0 / 128.0

## Ein Stück des Strichs im Zellraster der gedrehten/gespiegelten Zeichnung: `x` und Breite `w` in
## Punkten entlang des Strichs, `part` der Anteil des Bildes (von links nach rechts).
static func _strich_stueck(ci: CanvasItem, ende: bool, vertical: bool, x: float, w: float,
		part_from: float, part_w: float, mod: Color) -> void:
	var t := strich_tex(ende)
	if t == null or w <= 0.0:
		return
	var y := -CS * 0.25 if vertical else -CS * STRICH_TOP
	ci.draw_texture_rect_region(t, Rect2(x, y, w, CS * 0.5),
		Rect2(128.0 * part_from, 0.0, 128.0 * part_w, 64.0), mod)

## Der Strich selbst, `head` Zellen weit aufgezogen (0..Zellzahl). Gezeichnet
## wird von der Quelle weg: Anfang und Mitte (`pinselstrich`, beliebig oft) und immer zuvorderst
## das Ende (`pinselstrich_ende`), das mit dem Strich hinausläuft. Eine einzelne Zelle nimmt nur das
## Ende. Nach links gespiegelt; nach oben um 90 Grad gedreht.
static func draw_stroke(ci: CanvasItem, grid: PuzzleGrid, owner: Vector2i, cells: Array,
		head: float, mod: Color = Color.WHITE) -> void:
	if cells.is_empty() or head <= 0.0:
		return
	var first: Vector2i = cells[0]
	var body := maxf(head - 1.0, 0.0)     # davor das Ende
	var ends := clampf(head, 0.0, 1.0)
	var top := grid.cell_top_left(first)
	var vertical := first.y != owner.y
	if not vertical:
		var sx := 1.0 if first.x > owner.x else -1.0
		ci.draw_set_transform(Vector2(top.x + (0.0 if sx > 0.0 else CS), top.y), 0.0, Vector2(sx, 1.0))
	else:
		# nach oben: Das Bild zeigt (um -90 Grad gedreht) nach oben, die Mitte der Zelle trägt es
		ci.draw_set_transform(Vector2(top.x + CS * 0.5, top.y + CS), -PI * 0.5)
	for i in ceili(body):
		var f := minf(1.0, body - float(i))
		_strich_stueck(ci, false, vertical, CS * float(i), CS * f, 0.0, f, mod)
	_strich_stueck(ci, true, vertical, CS * body, CS * ends, 1.0 - ends, ends, mod)
	ci.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- Zellen

## Gemeinsame Basis der festen Zellen (Frosch, Schere, Siegel, Pinselpunkt,
## Bambus, Faltboden): Node an der linken oberen Ecke der Zelle.
class Cell:
	extends Node2D
	var ch := "."
	var cell: Vector2i
	var data: PuzzleLevelData
	var ink := Color(0.10, 0.09, 0.08)
	## Lauf N7 E: Welt der gemalten Elementbilder (RoomView.n7_welt), 0 = alte Streifen.
	var n7_welt := 0
	var _known := false
	var art: StripSprite

	func setup(p_ch: String, p_cell: Vector2i, top_left: Vector2, p_theme: WorldTheme,
			p_data: PuzzleLevelData) -> void:
		ch = p_ch
		cell = p_cell
		position = top_left
		ink = p_theme.wall_ink
		data = p_data
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_built()
		queue_redraw()

	func _built() -> void:
		pass

	func _strip(strip: String) -> StripSprite:
		var s := StripSprite.make(strip, Vector2(PaperArt.CS, PaperArt.CS) * 0.5)
		s.n7_welt = n7_welt
		add_child(s)
		return s

	## Zustandsabhängige Optik nachziehen. `snap`: ohne Animation.
	func refresh(_s: PuzzleState, _snap: bool = false) -> void:
		pass

	## Die Aktion ist fertig gespielt (bei einem Tod: kurz vor dessen
	## Animation). `pending`: Auf der Zelle darüber entsteht noch ein Echo,
	## dessen Geschoss fliegt.
	func action_end(_s: PuzzleState, _pending: bool = false) -> void:
		pass

## Faltboden 'U'/'W'. Fest oder weg sagt PuzzleRules.fold_solid; hier nur das
## Auf- und Zuklappen (Bild 1 bis 4, rückwärts beim Wegklappen). Der Streifen
## ist neutral: Fläche und Umriss nehmen die Gruppenfarbe an.
class FoldCell:
	extends Cell
	var group := 0
	## Klebestreifen darüber (Lauf T4 B): -1 keiner, 0 oder 1 (Bild des Streifens).
	var tape := -1
	var _amount := 0.0
	var _solid := false
	var _tween: Tween
	## Lauf N12 W (C1): Fortschritt des Faltens 0..1 (-1 = keine Animation). Bis 0,5 klappt der alte Zustand zu,
	## ab 0,5 der neue wieder auf.
	var _fold_t := -1.0
	var _fold_tw: Tween
	## Lauf N7 E: so viel von `dunkel` füllt den festen Faltboden.
	const N7_FILL := 0.55

	func _built() -> void:
		group = 1 if ch == "W" else 0

	## Was gezeichnet wird (Ziel der Animation).
	func shown_solid() -> bool:
		return _solid

	func amount() -> float:
		return _amount

	func frame() -> int:
		return clampi(roundi(_amount * 3.0), 0, 3)

	func refresh(s: PuzzleState, snap: bool = false) -> void:
		set_solid(PuzzleRules.fold_solid(data, s, cell), snap or not _known)
		_known = true

	func set_solid(solid: bool, instant: bool = false) -> void:
		var target := 1.0 if solid else 0.0
		if solid == _solid and not instant and _known:
			return
		_solid = solid
		if _tween != null:
			_tween.kill()
			_tween = null
		_stop_fold()
		if instant:
			_set_amount(target)
			return
		RoomView.cue_from(self, "fold")
		_tween = create_tween()
		_tween.tween_method(_set_amount, _amount, target, PaperArt.FOLD_TIME)
		if n7_name() != "" and not ObjectArt.reduced():
			_fold_tw = create_tween()
			_fold_tw.tween_method(_set_fold_t, 0.0, 1.0, PaperArt.FOLD_TIME)
			_fold_tw.tween_callback(_stop_fold)

	func _set_amount(v: float) -> void:
		_amount = v
		queue_redraw()

	func _set_fold_t(v: float) -> void:
		_fold_t = v
		queue_redraw()

	func _stop_fold() -> void:
		if _fold_tw != null:
			_fold_tw.kill()
			_fold_tw = null
		if _fold_t >= 0.0:
			_fold_t = -1.0
			queue_redraw()

	## Springt ans Ende der Animation (der Spieler macht weiter).
	func finish() -> void:
		if _tween != null and _tween.is_running():
			_tween.kill()
			_tween = null
			_set_amount(1.0 if _solid else 0.0)
		_stop_fold()

	func folding() -> bool:
		return _fold_t >= 0.0

	## Lauf N7 E: Name des gemalten Bildes (Gruppe 2 hat in Welt 3 ein eigenes), "" = alter Streifen.
	func n7_name() -> String:
		if group == 1 and N7Stil.hat_element(n7_welt, "faltboden2"):
			return "faltboden2"
		return "faltboden" if N7Stil.hat_element(n7_welt, "faltboden") else ""

	## Gemalt: geliefert ist der offene Zustand (gestrichelt). Fest ist dasselbe Bild voll deckend,
	## dazu die Fläche zu 55 % in `dunkel` gefüllt.
	func _draw_n7(tex: Texture2D) -> void:
		var cs := PaperArt.CS
		var side := cs * N7Stil.ELEMENT_BILD / N7Stil.ELEMENT_ZELLE
		var img := Rect2(-cs * 0.25, -cs * 0.25, side, side)
		if _fold_t >= 0.0:
			_draw_folding(tex, img)
			return
		draw_texture_rect(tex, img, false)
		var a := clampf(_amount, 0.0, 1.0)
		if a > 0.0:
			draw_texture_rect(tex, img, false, Color(1, 1, 1, a))
			var inset := cs * 4.0 / N7Stil.ELEMENT_ZELLE
			draw_rect(Rect2(inset, inset, cs - inset * 2.0, cs - inset * 2.0),
				Color(N7Stil.dunkel(n7_welt), N7_FILL * a))
		var mid := Vector2(cs, cs) * 0.5
		if group == 1 and N7Stil.hat_element(n7_welt, "faltboden2"):
			pass   # eigenes Bild: die Farbe trägt die Gruppe
		elif N7Stil.hat_element(n7_welt, "faltboden2") and group == 0:
			pass
		elif frame() == 3:
			GroupStyle.draw_badge(self, mid, 10.5, group, ink)
		elif frame() == 0:
			GroupStyle.draw_mark(self, mid, 8.0, group, Color(GroupStyle.color(group).darkened(0.1), 0.7))
		if tape >= 0 and frame() >= 2:
			ObjectArt.draw(self, "klebestreifen", tape, Rect2(0, 0, cs, cs), ObjectArt.FULL,
				Color(1, 1, 1, 1.0 if frame() == 3 else 0.6))

	## Lauf N12 W (C1): Der Faltboden klappt an der Mitte zu (alter Zustand, bis 0,5) und wieder auf (neuer Zustand):
	## zwei Hälften, links heller, rechts dunkler. Fest = Bild plus `dunkel`-Füllung wie im Stand.
	func _draw_folding(tex: Texture2D, img: Rect2) -> void:
		var cs := PaperArt.CS
		var phi := 1.0 - absf(_fold_t * 2.0 - 1.0)
		var was_solid := _solid if _fold_t >= 0.5 else not _solid
		var c := N12Fold.width_k(phi)
		var s := N12Fold.tilt(phi)
		N12Fold.draw(self, tex, img, c, s)
		if was_solid:
			var inset := cs * 4.0 / N7Stil.ELEMENT_ZELLE
			N12Fold.draw(self, tex, img, c, s)
			N12Fold.draw(self, null, Rect2(inset, inset, cs - inset * 2.0, cs - inset * 2.0), c, s,
				Color(N7Stil.dunkel(n7_welt), N7_FILL))

	func _draw() -> void:
		var n7name := n7_name()
		if n7name != "":
			_draw_n7(N7Stil.element_tex(n7_welt, n7name))
			return
		var f := frame()
		var col := GroupStyle.color(group)
		var r := Rect2(0, 0, PaperArt.CS, PaperArt.CS)
		var mid := r.get_center()
		if f == 0:
			# gefaltet ist Luft: nur das Faltpaket am Rand und der Umriss in der
			# Gruppenfarbe, das Zeichen blass in der Mitte
			ObjectArt.draw(self, "faltboden", 0, r, PaperArt.FOLD_PART, col.lerp(Color.WHITE, 0.25))
			var q := [Vector2(2, 2), Vector2(r.end.x - 2, 2), r.end - Vector2(2, 2), Vector2(2, r.end.y - 2)]
			for i in 4:
				draw_dashed_line(q[i], q[(i + 1) % 4], Color(col.darkened(0.15), 0.8), 2.6, 8.0, true)
			GroupStyle.draw_mark(self, mid, 8.0, group, Color(col.darkened(0.1), 0.55))
			return
		ObjectArt.draw(self, "faltboden", f, r, PaperArt.FOLD_PART, col.lerp(Color.WHITE, 0.42))
		if f == 3:
			draw_rect(r.grow(-1.2), ink, false, 2.6)
			GroupStyle.draw_badge(self, mid, 10.5, group, ink)
		if tape >= 0 and f >= 2:
			ObjectArt.draw(self, "klebestreifen", tape, r, ObjectArt.FULL,
				Color(1, 1, 1, 1.0 if f == 3 else 0.6))

## Faltfrosch '(' ')'. Er duckt sich und schnellt (Bild 2 bis 4), wenn er etwas
## schleudert; ist sein Bogen blockiert, duckt er sich nur. In Ruhe blinzelt er,
## jeder Frosch mit eigenem Zufall, nie im Schleudern.
##
## Lauf T4 B: `frog_mood` (0 wach, 1 müde, 2 sehr müde) wählt die Bilder
## (`faltfrosch`, `_m1`, `_m2`, mit Klebestreifen schon im Bild) und den Takt
## des Blinzelns (alle 3 bis 5 s, bei 1 halb so oft, bei 2 ein Drittel so oft;
## langsamer über die fps der meta.json). Mit `frog_uses` steht eine kleine Zahl
## mit den übrigen Würfen über ihm, und nach dem letzten Wurf taucht er ab
## (`frosch_abtauchen`): Danach ist die Zelle Wasser (PuddleCell, `water`).
class FrogCell:
	extends Cell
	## Bilder je Stimmung: Ruhe/Wurf, Blinzeln.
	const MOOD_STRIPS := [["faltfrosch", "faltfrosch_blinzeln"],
		["faltfrosch_m1", "faltfrosch_m1_blinzeln"],
		["faltfrosch_m2", "faltfrosch_m2_blinzeln"]]
	## Wie viel länger er bis zum nächsten Blinzeln wartet: 1 = wie bisher.
	const MOOD_PAUSE := [1.0, 2.0, 3.0]
	## Die Wasserlinie im Tauchbild liegt auf Zeile 78 von 144, die unserer
	## Pfütze auf etwa 94: So viel tiefer (in Bildzeilen) wird das Tauchbild
	## gezeichnet, ab dem Sprung (Bild 2); der Anlauf bleibt, wo der Frosch sitzt.
	const DIVE_SHIFT := 16.0
	## Das Wasser erscheint, wenn der Frosch eintaucht (Bild 3 des Tauchbilds).
	const DIVE_SPLASH_FRAME := 2
	var dir := 1
	var mood := 0
	var _rng := RandomNumberGenerator.new()
	var _wait := 4.0
	var _spring_mark := 0
	var _had := ""
	## Die Pfütze dieser Zelle (nur mit `frog_uses`), vom Raum gesetzt.
	var water: PuddleCell
	var _tag: Tag
	## Er ist abgetaucht (Regelstand, den die Darstellung zeigt).
	var _gone := false
	var _diving := false
	## Zahl über ihm: gezeigt, laut Zustand, und festgehalten bis zum Sprung.
	var shown_left := -1
	var _final_left := -1
	var _hold := -1
	## Wie oft er geschleudert, sich nur geduckt und geblinzelt hat (Tests).
	var springs := 0
	var ducks := 0
	var blinks := 0
	var dives := 0

	func _built() -> void:
		dir = PuzzleRules.frog_dir(ch)
		mood = clampi(data.frog_mood, 0, 2)
		_rng.randomize()
		_wait = _pause()
		art = _strip(_rest_strip())
		art.set_parts([[PaperArt.FROG_RECT, ObjectArt.FULL]])
		art.scale.x = float(dir)
		if data.frog_uses > 0:
			_tag = Tag.new()
			_tag.frog = self
			# auf der Seite, von der er nicht wirft, über seiner Zelle
			_tag.position = Vector2(PaperArt.CS * (0.80 if dir < 0 else 0.20), PaperArt.CS * 0.26)
			add_child(_tag)

	func _rest_strip() -> String:
		return MOOD_STRIPS[mood][0]

	func _blink_strip() -> String:
		return MOOD_STRIPS[mood][1]

	func _pause() -> float:
		return _rng.randf_range(3.0, 5.0) * float(MOOD_PAUSE[mood])

	func resting() -> bool:
		return not art.is_playing_once()

	func gone() -> bool:
		return _gone

	func diving() -> bool:
		return _diving

	## Lebende Staubwölkchen des Abgangs (Tests).
	func puff_count() -> int:
		var n := 0
		for p in _puffs:
			if is_instance_valid(p) and p.is_inside_tree():
				n += 1
		return n

	func spring(left: int = -1) -> void:
		if _gone:
			return
		springs += 1
		if left >= 0:
			set_left(left)
			if left == _final_left:
				_hold = -1
			if _tag != null:
				_tag.pop()
		_play(PackedInt32Array([1, 2, 2, 3, 3, 0]), 1.6)

	func duck() -> void:
		if _gone:
			return
		ducks += 1
		_play(PackedInt32Array([1, 1, 1, 0]), 1.0)

	func _play(seq: PackedInt32Array, speed: float) -> void:
		art.swap(_rest_strip())
		art.once(seq, _rest, speed)
		_wait = _pause()

	func _rest() -> void:
		art.swap(_rest_strip())
		art.still(0)

	func blink() -> void:
		if not resting() or _gone:
			return
		blinks += 1
		art.swap(_blink_strip())
		art.once(PackedInt32Array([0, 1, 2, 3]), _rest)

	func _process(delta: float) -> void:
		_wait -= delta
		if _wait > 0.0:
			return
		_wait = _pause()
		if not ObjectArt.reduced():
			blink()

	func _above(s: PuzzleState) -> String:
		var up := cell + Vector2i.UP
		return "p" if s.player == up else PuzzleRules.obj_at(s, up)

	# ---- Zahl und Abtauchen

	func set_left(n: int) -> void:
		if n != shown_left:
			shown_left = n
			if _tag != null:
				_tag.queue_redraw()

	## Die Zahl bleibt auf dem Stand vor der Aktion, bis er springt.
	func hold_left(n: int) -> void:
		_hold = n
		set_left(n)

	func release() -> void:
		_hold = -1

	## Zeigt sofort Frosch oder Wasser.
	func _set_gone(g: bool) -> void:
		_stop_dive()
		_gone = g
		art.visible = not g
		if _tag != null:
			_tag.visible = not g and shown_left >= 0
		if water != null:
			water.visible = g
		if not g:
			_rest()

	func _stop_dive() -> void:
		_diving = false
		if _leave_tw != null:
			_leave_tw.kill()
			_leave_tw = null
		for p in _puffs:
			if is_instance_valid(p):
				(p as Node).queue_free()
		_puffs.clear()
		art.position = Vector2(PaperArt.CS, PaperArt.CS) * 0.5
		art.rotation = 0.0
		art.scale = Vector2(float(dir), 1.0)
		art.modulate = Color.WHITE
		art.z_index = 0

	## Lauf N12 W (C4): Das Ereignis `frog_dive` (sein letzter Wurf ist getan): Er duckt sich, springt in einem
	## Bogen aus dem Bild (0,5 s) und hinterlässt zwei Staubwölkchen; danach ist die Zelle Wasser. Mit „Bewegung
	## reduzieren“ ist er einfach weg und das Wasser da. Rückgängig/Neuaufbau (`_set_gone`) bricht alles ab.
	const LEAVE_DUCK := 0.1
	const LEAVE_FLIGHT := 0.4
	var _leave_tw: Tween
	var _puffs: Array = []

	func dive() -> void:
		if _gone:
			return
		dives += 1
		if ObjectArt.reduced():
			_set_gone(true)
			return
		_gone = true
		_diving = true
		if _tag != null:
			_tag.visible = false
		art.swap(_rest_strip())
		art.still(1)   # geduckt
		art.z_index = 2   # über dem Wasser, das unter ihm erscheint
		var base := Vector2(PaperArt.CS, PaperArt.CS) * 0.5
		art.position = base
		var dx := float(dir) * PaperArt.CS * 1.6
		# Ziel: oberhalb des Bildschirms (Zeichenfläche), in Zellkoordinaten
		var inv := get_global_transform_with_canvas().affine_inverse()
		var up := minf((inv * Vector2(get_global_transform_with_canvas().origin.x, -160.0)).y - base.y,
			-PaperArt.CS * 2.0)
		_leave_tw = create_tween()
		_leave_tw.tween_property(art, "scale", Vector2(float(dir) * 1.12, 0.82), LEAVE_DUCK)
		_leave_tw.tween_callback(_leave_launch)
		_leave_tw.tween_method(func(t: float) -> void:
			var arch := -PaperArt.CS * 0.9 * 4.0 * t * (1.0 - t)
			art.position = base + Vector2(dx * t, up * t * t * (3.0 - 2.0 * t) + arch)
			art.rotation = float(dir) * 0.9 * t
			art.scale = Vector2(float(dir) * lerpf(0.9, 1.0, t), lerpf(1.2, 1.0, t)), 0.0, 1.0, LEAVE_FLIGHT) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_leave_tw.tween_callback(_dive_done)

	## Abflug: Staubwölkchen links und rechts der Füße; die Zelle wird Wasser.
	func _leave_launch() -> void:
		art.still(3)   # gestreckt
		if water != null:
			water.visible = true
		var feet := Vector2(PaperArt.CS * 0.5, PaperArt.CS * 0.3)
		for side in [-1.0, 1.0]:
			var puff := DustPuff.new()
			puff.position = feet + Vector2(side * PaperArt.CS * 0.22, 0.0)
			puff.side = side
			puff.tint = N7Stil.boden_farbe(3) if get_parent() != null else Color.WHITE
			puff.edge = N7Stil.dunkel(3)
			add_child(puff)
			_puffs.append(puff)

	## Ein Staubwölkchen: wächst, treibt nach außen und blendet in 0,45 s aus; danach weg.
	class DustPuff:
		extends Node2D
		var side := 1.0
		var tint := Color(0.96, 0.94, 0.98)
		var edge := Color(0.12, 0.25, 0.31)
		var _t := 0.0
		var _x0 := 0.0

		func _ready() -> void:
			z_index = 3
			_x0 = position.x
			var tw := create_tween()
			tw.tween_method(func(v: float) -> void:
				_t = v
				scale = Vector2.ONE * lerpf(0.5, 1.5, v)
				position.x = _x0 + side * PaperArt.CS * 0.2 * v
				queue_redraw(), 0.0, 1.0, 0.45)
			tw.tween_callback(queue_free)

		func _draw() -> void:
			var a := 0.85 * (1.0 - _t)
			var r := PaperArt.CS * 0.13
			draw_circle(Vector2.ZERO, r, Color(tint, a))
			draw_circle(Vector2(side * r * 0.9, -r * 0.5), r * 0.7, Color(tint, a))
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 18, Color(edge, a * 0.6), 1.6, true)

	## Springt ans Ende des Abgangs (der Spieler macht weiter).
	func finish() -> void:
		if _diving:
			if _leave_tw != null:
				_leave_tw.kill()
				_leave_tw = null
			for p in _puffs:
				if is_instance_valid(p):
					(p as Node).queue_free()
			_puffs.clear()
			_dive_done()

	func _dive_done() -> void:
		if not _diving:
			return
		_diving = false
		art.visible = false
		art.z_index = 0
		art.position = Vector2(PaperArt.CS, PaperArt.CS) * 0.5
		art.rotation = 0.0
		art.scale = Vector2(float(dir), 1.0)
		if water != null:
			water.visible = true

	func refresh(s: PuzzleState, snap: bool = false) -> void:
		_final_left = PuzzleRules.frog_left(data, s, cell)
		var is_gone := PuzzleRules.frog_gone(data, s, cell)
		if snap or not _known:
			_hold = -1
			_had = _above(s)
			_spring_mark = springs
			shown_left = _final_left
			_set_gone(is_gone)
			if not is_gone:
				_rest()
		elif _hold < 0:
			set_left(_final_left)
		if _tag != null:
			_tag.visible = not _gone and shown_left >= 0
		_known = true

	## Etwas ist auf ihm gelandet und liegen geblieben: Der Bogen war blockiert.
	func action_end(s: PuzzleState, pending: bool = false) -> void:
		# Der Frosch ist laut Zustand abgetaucht, sein Ereignis kam nicht an.
		if PuzzleRules.frog_gone(data, s, cell) and not _gone:
			dive()   # Lauf N12 W (C4): er geht mit Animation (reduziert: sofort weg)
		if _gone:
			return
		var now := _above(s)
		if now != "" and _had == "" and springs == _spring_mark and not pending:
			duck()
		_had = now
		_spring_mark = springs

	## Die kleine Zahl über dem Frosch: wie viele Würfe er noch hat.
	class Tag:
		extends Node2D
		var frog: FrogCell
		var _pop := 0.0
		var _tw: Tween

		func pop() -> void:
			if ObjectArt.reduced():
				return
			if _tw != null:
				_tw.kill()
			_tw = create_tween()
			_tw.tween_method(func(v: float) -> void:
				_pop = v
				scale = Vector2.ONE * (1.0 + 0.35 * v)
				queue_redraw(), 1.0, 0.0, 0.25)

		func _draw() -> void:
			if frog == null or frog.shown_left < 0:
				return
			var r := PaperArt.CS * 0.17
			draw_circle(Vector2.ZERO, r, Color(0.985, 0.97, 0.925, 0.95))
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 20, frog.ink, 2.4, true)
			var font := ThemeDB.fallback_font
			var fs := int(r * 1.5)
			var label := str(frog.shown_left)
			var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, Vector2(-w * 0.5, (font.get_ascent(fs) - font.get_descent(fs)) * 0.5),
				label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, frog.ink)

## Schere: die Lichtfalle 'L' in Welt 3 (Regel Lauf B, 0.1). Nie fest. Bild 1:
## Die nächste Aktion ist harmlos. Bild 2, zitternd und rot schraffiert: Die
## nächste Aktion schnappt (PuzzleRules.takt_strikes_next). Am Ende der
## ungeraden Aktion kurz Bild 3 und 4, danach wieder Bild 1.
class ScissorCell:
	extends Cell
	var _warn := false
	var _beat := 0.0
	## Wie oft sie geschnappt hat (Tests).
	var snips := 0

	## Lauf N8 E: Pulsieren des roten Scheins (Deckkraft 0,45 bis 1,0, Periode 0,8 s).
	const GLOW_MIN := 0.45
	const GLOW_MAX := 1.0
	const GLOW_PERIOD := 0.8
	## Bei „Bewegung reduzieren“ steht der Schein still.
	const GLOW_STILL := 0.8
	var _glow: Sprite2D
	var _glow_t := 0.0

	func _built() -> void:
		art = _strip("schere")
		art.set_n7("schere")
		# zugeschnappt (Bild 3 und 4 des Streifens): das Bild `schere_zu`
		art.n7_wechsel = {2: "schere_zu", 3: "schere_zu"}
		var gtex := N7Stil.element_tex(n7_welt, "schere_warnung")
		if gtex != null:
			# Warnung „schnappt als Nächstes“: der Schein liegt unter der Schere, sie trägt ihn mit
			_glow = Sprite2D.new()
			_glow.name = "Warnschein"
			_glow.texture = gtex
			_glow.show_behind_parent = true
			var side := PaperArt.CS * N7Stil.ELEMENT_BILD / N7Stil.ELEMENT_ZELLE
			_glow.scale = Vector2.ONE * side / float(gtex.get_width())
			_glow.visible = false
			art.add_child(_glow)

	## Deckkraft des Warnscheins jetzt (Tests), 0 wenn er nicht zu sehen ist.
	func glow_alpha() -> float:
		return _glow.modulate.a if _glow != null and _glow.visible else 0.0

	func glow_node() -> Sprite2D:
		return _glow

	func _update_glow() -> void:
		if _glow == null:
			return
		_glow.visible = _warn and not snapping()
		if ObjectArt.reduced():
			_glow.modulate.a = GLOW_STILL
		else:
			var mid := (GLOW_MIN + GLOW_MAX) * 0.5
			_glow.modulate.a = mid + (GLOW_MAX - GLOW_MIN) * 0.5 * sin(_glow_t * TAU / GLOW_PERIOD)

	func warns() -> bool:
		return _warn

	func snapping() -> bool:
		return art.is_playing_once()

	func refresh(s: PuzzleState, snap: bool = false) -> void:
		if snap or not _known:
			_set_warn(PuzzleRules.takt_strikes_next(s), true)
		_known = true

	func action_end(s: PuzzleState, _pending: bool = false) -> void:
		if PuzzleRules.takt_strikes_next(s):
			_set_warn(true, false)
			return
		snips += 1
		RoomView.cue_from(self, "scissors")   # SoundBank: einmal je Aktion, leiser
		_set_warn(false, true)
		art.once(PackedInt32Array([2, 3, 3]), _rest, 1.5)

	func _rest() -> void:
		art.still(1 if _warn else 0)
		art.position.x = PaperArt.CS * 0.5

	## `now`: sofort, sonst wartet ein laufender Schnapp das Ende ab.
	func _set_warn(warn: bool, now: bool) -> void:
		_warn = warn
		set_process(warn)
		if now or not snapping():
			_rest()
		_update_glow()
		queue_redraw()

	func _process(delta: float) -> void:
		_glow_t += delta
		_update_glow()
		if ObjectArt.reduced() or snapping():
			art.position.x = PaperArt.CS * 0.5
			return
		_beat += delta
		if _beat >= 0.07:
			_beat = 0.0
			var right := art.position.x > PaperArt.CS * 0.5
			art.position.x = PaperArt.CS * 0.5 + (-1.3 if right else 1.3)

	func _draw() -> void:
		# Lauf N8 E: mit dem gemalten Warnschein entfällt die rote Schraffur
		if _warn and _glow == null:
			PaperArt.strike_zone(self, Vector2.ZERO, Rect2(7, 5, 58, 63), true)

## Siegel: die Presse 'z' in Welt 5. Streifen und Ablauf wie die Presse
## (MechCell): bei ungeradem Takt bleibt es unten, die Zelle ist dann fest;
## bei geradem hängt es oben und zittert, darunter die rote Schraffur.
class SealCell:
	extends Cell
	var _open := true

	func _built() -> void:
		art = _strip("siegel_ruhe")
		art.set_n7("presse")
		MechCell.presse_bilder(art, "siegel", n7_welt)
		_hang()

	func is_open_shown() -> bool:
		return _open

	func _hang() -> void:
		art.swap("siegel_ruhe")
		art.shake = 1.2
		art.loop(ObjectArt.start_of("siegel_ruhe", cell), false, 2.0)

	func refresh(s: PuzzleState, snap: bool = false) -> void:
		var open_now := s.tick % 2 == 0
		snap = snap or not _known
		_known = true
		if open_now == _open and not snap:
			return
		_open = open_now
		queue_redraw()
		if open_now and snap:
			_hang()
			return
		art.shake = 0.0
		art.swap("siegel_schlag")
		if snap:
			art.still(4)
		elif open_now:
			art.once(PackedInt32Array([5]), _hang)
		else:
			art.once(PackedInt32Array([2, 3, 4] if s.player == cell else [1, 2, 3, 4]))
			RoomView.cue_from(self, "press")

	func _draw() -> void:
		if _open:
			PaperArt.strike_zone(self, Vector2.ZERO, Rect2(9, 36, 54, 35), false)

## Pinselpunkt 'e' 'w' 'n': der blaue Pfeil zeigt die Strichrichtung. Blass,
## solange ein Echo daraufsteht; der Sockelstrich unten (Lauf E) bleibt satt,
## denn auf ihm steht das Echo.
class BrushCell:
	extends Cell
	var _dim := false
	var _base: StripSprite

	## Ab dieser Zeile (126 von 144) ist im Bild nur noch der Sockelstrich.
	const BASE_FROM := 126.0 / 144.0

	func _built() -> void:
		var up := ch == "n"
		art = _strip("pinselpunkt_hoch" if up else "pinselpunkt_rechts")
		if N7Stil.hat_element(n7_welt, "pinselpunkt"):
			# Lauf N8 E: ein Bild für alle drei: Es zeigt nach rechts; `w` ist gespiegelt, `n` um -90 Grad
			# gedreht. Blass wird das ganze Bild, solange ein Echo darauf steht.
			art.set_n7("pinselpunkt")
			art.loop(ObjectArt.start_of(art.strip, cell))
			if up:
				art.rotation = -PI * 0.5
			else:
				art.scale.x = float(PuzzleRules.stroke_dir(data, cell).x)
			return
		_base = _strip(art.strip)
		var h := PaperArt.CS
		art.parts = [[Rect2(-h * 0.5, -h * 0.5, h, h * BASE_FROM), Rect2(0, 0, 1, BASE_FROM)]]
		_base.parts = [[Rect2(-h * 0.5, -h * 0.5 + h * BASE_FROM, h, h * (1.0 - BASE_FROM)),
			Rect2(0, BASE_FROM, 1, 1.0 - BASE_FROM)]]
		for sp: StripSprite in [art, _base]:
			sp.loop(ObjectArt.start_of(art.strip, cell))
			if not up:
				sp.scale.x = float(PuzzleRules.stroke_dir(data, cell).x)

	func refresh(s: PuzzleState, _snap: bool = false) -> void:
		var dim := s.statues.has(cell) or s.wet.has(cell)
		if dim != _dim:
			_dim = dim
			art.modulate.a = (0.4 if _base == null else 0.35) if dim else 1.0

## Bambus 'Y': Spross und alles, was über ihm gewachsen ist. Schlafend (Regel
## Lauf B, 0.6) lehnt er blass und still zur Seite; wach steht er gerade. Wächst
## er bei der nächsten Aktion, steht statt der Spitze `bambus_waechst_gleich`.
class BambooCell:
	extends Cell
	var _height := 0       # laut Regeln
	var _shown := 0.0      # gezeichnet (wächst kurz nach)
	var _next := false
	var _awake := false
	var _sleep := 1.0      # 1 schläft, 0 wach
	var _tween: Tween
	var _wake_tween: Tween
	var _t := 0.0
	var _frame := 0

	func shown_height() -> int:
		return _height

	func grows_next_shown() -> bool:
		return _next

	func awake_shown() -> bool:
		return _awake

	## Neigung in rad (0 = gerade).
	func tilt() -> float:
		return PaperArt.SLEEP_TILT * _sleep * (1.0 if (cell.x + cell.y) % 2 == 0 else -1.0)

	func refresh(s: PuzzleState, snap: bool = false) -> void:
		snap = snap or not _known
		_known = true
		var h := int(s.bamboo.get(cell, 0))
		if snap:
			_set_awake(s.awake.has(cell), true)
			_set_next(PuzzleRules.bamboo_grows_next(data, s, cell))
		if h == _height and not snap:
			return
		var prev := _height
		_height = h
		if _tween != null:
			_tween.kill()
			_tween = null
		if snap or h < _shown or ObjectArt.reduced():
			_set_shown(float(h), snap or ObjectArt.reduced() or h < int(ceilf(_shown)))
		else:
			_set_next(false)
			# Lauf N12 C (D2): Tippt der Spieler weiter, springt das Wachsen davor ans Ende.
			if _shown < float(prev):
				_set_shown(float(prev))
			# Lauf N14 A2: 0,4 s je Abschnitt, gleichmäßig, damit sie nacheinander von unten nach oben wachsen.
			_tween = create_tween()
			_tween.tween_method(_set_shown, _shown, float(h), PaperArt.GROW_TIME * (float(h) - _shown))

	func action_end(s: PuzzleState, _pending: bool = false) -> void:
		_set_awake(s.awake.has(cell), false)
		_set_next(PuzzleRules.bamboo_grows_next(data, s, cell))

	func _set_awake(on: bool, instant: bool) -> void:
		if on == _awake and not instant:
			return
		_awake = on
		if _wake_tween != null:
			_wake_tween.kill()
			_wake_tween = null
		var target := 0.0 if on else 1.0
		if instant:
			_set_sleep(target)
			return
		_wake_tween = create_tween()
		_wake_tween.tween_method(_set_sleep, _sleep, target, PaperArt.WAKE_TIME) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _set_next(on: bool) -> void:
		if on != _next:
			_next = on
			_t = 0.0
			_frame = 0
			queue_redraw()
		set_process(on)

	func _set_sleep(v: float) -> void:
		_sleep = v
		queue_redraw()

	## Lauf N14 A2: Das Blatt jedes Abschnitts wächst mit ihm (`_shown`); es gibt keinen eigenen Zustand mehr.
	func _set_shown(v: float, _instant: bool = false) -> void:
		_shown = v
		queue_redraw()

	## Welches Blatt trägt Abschnitt i: unten (i = 0) rechts, dann abwechselnd (Lauf N12 C, D2).
	static func leaf_side(i: int) -> String:
		return "bambus_blatt_rechts" if i % 2 == 0 else "bambus_blatt_links"

	## Die Blätter von unten nach oben, wie sie gezeichnet werden (Tests): Abschnitt -> Name des Bildes.
	func leaves() -> PackedStringArray:
		var out := PackedStringArray()
		for i in ceili(_shown - 0.001):
			out.append(leaf_side(i))
		return out

	## Wie weit das Blatt von Abschnitt i gewachsen ist (0..1, Tests).
	func leaf_open(i: int) -> float:
		return clampf(_shown - float(i), 0.0, 1.0)

	func _process(delta: float) -> void:
		if not _next:
			set_process(false)
			return
		_t += delta
		var f := 0 if ObjectArt.reduced() else int(_t * ObjectArt.fps("bambus_waechst_gleich")) % 2
		if f != _frame:
			_frame = f
			queue_redraw()

	## Ein Halmbild in der Zelle `i` über dem Spross, oberhalb von `from_y`
	## abgeschnitten (dort beginnt die Spitze).
	func _stem(frame: int, i: int, from_y: float, tone: Color) -> void:
		var cs := PaperArt.CS
		var top := -cs * float(i)
		var cut := clampf((from_y - top) / cs, 0.0, 1.0)
		if cut < 1.0:
			ObjectArt.draw(self, "bambus", frame, Rect2(0, top + cut * cs, cs, (1.0 - cut) * cs),
				Rect2(0, cut, 1, 1.0 - cut), tone)

	## Lauf N8 E: gemalt. Jedes Stück über dem Spross ist `bambus_stamm`, das oberste `bambus_spitze`.
	## Wächst er bei der nächsten Aktion, wippt die Spitze (statt `bambus_waechst_gleich`).
	## Die Bilder von unten nach oben, wie sie gezeichnet werden (Tests): Stämme, zuoberst die Spitze.
	func n8_pieces() -> PackedStringArray:
		var out := PackedStringArray()
		for i in ceili(_shown - 0.001):
			out.append("bambus_stamm")
		out.append("bambus_spitze")
		return out

	func _draw_n8(stamm: Texture2D, spitze: Texture2D, tone: Color) -> void:
		var cs := PaperArt.CS
		var foot := Vector2(cs * 0.5, cs)
		draw_set_transform(foot - foot.rotated(tilt()), tilt(), Vector2.ONE)
		var side := cs * N7Stil.ELEMENT_BILD / N7Stil.ELEMENT_ZELLE
		var pad := (side - cs) * 0.5
		var k := side / N7Stil.ELEMENT_BILD
		for i in ceili(_shown - 0.001):
			# Lauf N12 C (D2): Ein neuer Abschnitt wächst von unten nach oben aus dem darunter heraus.
			var f := clampf(_shown - float(i), 0.0, 1.0)
			var r := Rect2(-pad, -cs * float(i) - pad, side, side)
			if f >= 1.0:
				draw_texture_rect(stamm, r, false, tone)
			else:
				var cut := (N7Stil.ELEMENT_BILD - N7Stil.ELEMENT_ZELLE) * 0.5 + N7Stil.ELEMENT_ZELLE * (1.0 - f)
				draw_texture_rect_region(stamm, Rect2(r.position.x, r.position.y + cut * k, side, side - cut * k),
					Rect2(0, cut, N7Stil.ELEMENT_BILD, N7Stil.ELEMENT_BILD - cut), tone)
		var tilt_xf := Transform2D(tilt(), foot - foot.rotated(tilt()))
		for i in ceili(_shown - 0.001):
			var lt := leaf_open(i)
			if lt <= 0.0:
				continue
			var right := i % 2 == 0
			var leaf := N7Stil.element_tex(n7_welt, "bambus_blatt_rechts" if right else "bambus_blatt_links")
			if leaf == null:
				continue
			# Das Blatt klappt um seinen Ansatz am Halm aus: wächst, dreht sich aus dem Halm heraus.
			var piv := (Vector2(115.0, 100.0) if right else Vector2(77.0, 101.0)) * k + Vector2(-pad, -cs * float(i) - pad)
			var e := 1.0 - pow(1.0 - lt, 3.0)
			var sc := lerpf(0.25, 1.0, e) * (1.0 + 0.08 * sin(lt * PI))
			var rot := (1.0 - e) * (0.9 if right else -0.9)
			var xf := tilt_xf * Transform2D(0.0, piv) * Transform2D(rot, Vector2.ZERO) \
				* Transform2D(Vector2(sc, 0), Vector2(0, sc), Vector2.ZERO) * Transform2D(0.0, -piv)
			draw_set_transform_matrix(xf)
			draw_texture_rect(leaf, Rect2(-pad, -cs * float(i) - pad, side, side), false, Color(tone, tone.a * minf(1.0, lt * 3.0)))
		draw_set_transform(foot - foot.rotated(tilt()), tilt(), Vector2.ONE)
		var wob := -cs * 0.05 if _next and _frame == 1 else 0.0
		draw_texture_rect(spitze, Rect2(-pad, -cs * _shown - pad + wob, side, side), false, tone)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw() -> void:
		var cs := PaperArt.CS
		var tone := Color.WHITE.lerp(PaperArt.SLEEP_TONE, clampf(_sleep, 0.0, 1.0))
		var stamm := N7Stil.element_tex(n7_welt, "bambus_stamm")
		var spitze := N7Stil.element_tex(n7_welt, "bambus_spitze")
		if stamm != null and spitze != null:
			_draw_n8(stamm, spitze, tone)
			return
		# gekippt um den Fuß des Sprosses
		var foot := Vector2(cs * 0.5, cs)
		draw_set_transform(foot - foot.rotated(tilt()), tilt(), Vector2.ONE)
		var tip := -cs * _shown
		var neck := tip + PaperArt.BAMBOO_NECK * cs
		_stem(0, 0, neck, tone)
		for i in range(1, ceili(_shown - 0.001)):
			_stem(1, i, neck, tone)
		var r := Rect2(0, tip, cs, cs)
		if _next:
			ObjectArt.draw(self, "bambus_waechst_gleich", _frame, r, ObjectArt.FULL, tone)
		else:
			ObjectArt.draw(self, "bambus", 2, r, ObjectArt.FULL, tone)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ---------------------------------------------------------------- Bewegliches

## Papierschiff: Node in der Mitte seiner Wasserzelle. Bei einer Fahrt führt
## es der Animator Zelle für Zelle (`driven`), sonst der Abgleich im Raum.
class ShipNode:
	extends Node2D
	var cell: Vector2i
	var driven := false
	var move: Tween
	## Klebestreifen auf dem Schiff (Lauf T4 B): -1 keiner, 0 oder 1.
	var tape := -1
	var n7_welt := 0

	func _ready() -> void:
		var art := StripSprite.make("papierschiff")
		art.n7_welt = n7_welt
		art.set_n7("schiffchen")   # ohne Wasser gemalt: Es liegt auf dem Wasser der Zelle (PuddleCell)
		art.loop(ObjectArt.start_of("papierschiff", cell))
		add_child(art)
		if tape >= 0:
			var strip := StripSprite.make("klebestreifen", Vector2.ZERO, tape)
			strip.name = "Tape"
			add_child(strip)

	func stop() -> void:
		if move != null and move.is_valid():
			move.kill()
		move = null
		rotation = 0.0

## Koi: Node in der Mitte seiner Wasserzelle. `cell` und `dir` sind, was
## gezeigt wird (das Ziel einer laufenden Bewegung). Er schaut, wohin er
## schwimmt.
class KoiNode:
	extends Node2D
	var cell: Vector2i
	var dir := 1
	var n7_welt := 0
	## Über der Wasserlinie: der Rücken. Darunter blass der Leib im Wasser.
	var art := StripSprite.make("koi", Vector2(0, KOI_SINK))
	var under := StripSprite.make("koi", Vector2(0, KOI_SINK))
	var _face := 1.0
	var move: Tween
	var _turn: Tween
	## Lauf N14 A4: der neue Koi der Welt 5 (null = alter Koi)
	var pic: KoiPic

	func _ready() -> void:
		var start := ObjectArt.start_of("koi", cell)
		if n7_welt == 5 and N7Stil.hat_element(5, "koi_schwimmen") and N7Stil.hat_element(5, "koi"):
			pic = KoiPic.new()
			pic.phase = float(posmod(cell.x * 7 + cell.y * 13, 10)) / 10.0
			pic.scale.x = _face
			add_child(pic)
			under.visible = false
			add_child(under)
			return
		if PaperArt.n7_koi(n7_welt):
			# Lauf N7 E: gemalt, ganz im Bild und an der Oberfläche; das Wasser liegt darunter
			# (PuddleCell). Kein Absenken, keine Maske, kein blasser Leib.
			art.position = Vector2.ZERO
			art.n7_welt = n7_welt
			art.set_n7("koi")
			art.loop(start)
			art.material = N12Anim.koi_material(cell)   # Lauf N12 W (D3): schlängelt, zieht hin und her
			add_child(art)
			under.visible = false
			add_child(under)
			return
		# Die Masken schneiden an der Wasserlinie und am Zellboden ab.
		var low := Clip.new(Rect2(-CS, WATERLINE, 2.0 * CS, CS * 0.5 - WATERLINE))
		var top := Clip.new(Rect2(-CS, -CS, 2.0 * CS, CS + WATERLINE))
		add_child(low)
		add_child(top)
		under.modulate = Color(0.62, 0.74, 0.86, 0.5)
		under.loop(start)
		low.add_child(under)
		art.loop(start)
		top.add_child(art)

	func stop() -> void:
		if move != null and move.is_valid():
			move.kill()
		move = null

	func face(p_dir: int, instant: bool) -> void:
		if p_dir == dir and not instant:
			return
		dir = p_dir
		if _turn != null and _turn.is_valid():
			_turn.kill()
		_turn = null
		if instant:
			_set_face(float(dir))
			return
		_turn = create_tween()
		_turn.tween_method(_set_face, _face, float(dir), PaperArt.KOI_TIME)

	func swim_to(pos: Vector2, p_cell: Vector2i, instant: bool) -> void:
		if not instant and p_cell == cell and move != null and move.is_valid():
			return   # schwimmt schon dorthin
		cell = p_cell
		stop()
		if instant or position.distance_to(pos) < 1.0:
			position = pos
			return
		move = create_tween()
		move.tween_property(self, "position", pos, PaperArt.KOI_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	func _set_face(v: float) -> void:
		_face = v
		art.scale.x = v if absf(v) > 0.12 else (0.12 if v >= 0.0 else -0.12)
		under.scale.x = art.scale.x
		if pic != null:
			pic.scale.x = art.scale.x

## Lauf N14 A4: Der Koi der Welt 5. Acht Bilder `koi_schwimmen` in einer Schleife (10 Bilder/s), dazu hebt und
## senkt er sich um 3 px (2,4 s je Schwingung). 1,5-mal so groß wie das Bild zuvor, der Rücken bleibt auf der
## Linie, auf der das Echo steht. Mit „Bewegung reduzieren“ steht das Bild `koi` still. Das Bild ist 192 x 192,
## sein Kopf schaut nach rechts; nach links schwimmt er gespiegelt (scale.x des Nodes).
class KoiPic:
	extends Node2D
	const FRAMES := 8
	const FPS := 10.0
	const BOB := 3.0
	const BOB_PERIOD := 2.4
	const SIZE_K := 1.5
	## Zeile im Bild, auf der der Rücken liegt; Ziel ist die Zeile 66 des alten Bildes (KOI_DROP_N7).
	const BACK_ROW := 72.0
	const OLD_BACK_ROW := 66.0
	var phase := 0.0
	var _frame := -1
	var _strip: Texture2D
	var _still: Texture2D

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_strip = N7Stil.element_tex(5, "koi_schwimmen")
		_still = N7Stil.element_tex(5, "koi")

	## Bildnummer jetzt (Tests): 0 bei „Bewegung reduzieren“.
	func frame_now() -> int:
		return 0 if ObjectArt.reduced() else int(Time.get_ticks_msec() / 1000.0 * FPS + phase * FRAMES) % FRAMES

	func bob_now() -> float:
		return 0.0 if ObjectArt.reduced() else BOB * sin((Time.get_ticks_msec() / 1000.0 / BOB_PERIOD + phase) * TAU)

	func _process(_delta: float) -> void:
		position.y = bob_now()
		var f := frame_now()
		if f != _frame:
			_frame = f
			queue_redraw()

	func _draw() -> void:
		var k := PuzzleGrid.CELL_SIZE / N7Stil.ELEMENT_ZELLE * SIZE_K
		var s := N7Stil.ELEMENT_BILD
		var back := (OLD_BACK_ROW - s * 0.5) * PuzzleGrid.CELL_SIZE / N7Stil.ELEMENT_ZELLE
		var r := Rect2(-s * 0.5 * k, back - BACK_ROW * k, s * k, s * k)
		if ObjectArt.reduced() or _strip == null:
			draw_texture_rect(_still, r, false)
		else:
			draw_texture_rect_region(_strip, r, Rect2(float(maxi(_frame, 0)) * s, 0.0, s, s))

## Zeichnet nur ihre Kinder, und nur innerhalb von `rect` (Koi im Wasser).
class Clip:
	extends Node2D
	var rect: Rect2

	func _init(p_rect: Rect2) -> void:
		rect = p_rect
		clip_children = CanvasItem.CLIP_CHILDREN_ONLY

	func _draw() -> void:
		draw_rect(rect, Color.WHITE)

## Alle Pinselstriche eines Raums. Ein Strich zieht sich in 0,25 s von der
## Quelle her auf (zuerst der Ansatz, dann die Zellen der Reihe nach) und in
## 0,15 s zu ihr zurück. Was steht, sagt der Zustand (`sync`). Der Ansatz liegt
## über dem Echo im Pinselpunkt (eigener Node über den Objekten).
class StrokeLayer:
	extends Node2D
	var grid: PuzzleGrid
	var data: PuzzleLevelData
	## Pinsel-Echo-Zelle -> {"cells", "t" (0..1 aufgezogen)}
	var _strokes: Dictionary = {}
	## Striche, die sich zurückziehen und keinem Echo mehr gehören.
	var _fading: Array = []
	var _over: Node2D

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_over = Node2D.new()
		_over.name = "Ansatz"
		_over.z_index = 1   # über Echos und Objekten
		_over.texture_filter = texture_filter
		_over.draw.connect(_draw_over)
		add_child(_over)

	## Die gezeigten Striche: Pinsel-Echo-Zelle -> Zellen (Tests).
	func shown() -> Dictionary:
		var out: Dictionary = {}
		for owner: Vector2i in _strokes:
			out[owner] = _strokes[owner]["cells"]
		return out

	## Wie weit der Strich von `owner` aufgezogen ist (0..1, -1 = keiner).
	func progress(owner: Vector2i) -> float:
		return float(_strokes[owner]["t"]) if _strokes.has(owner) else -1.0

	## Wie viele Striche sich gerade zurückziehen (Tests).
	func leaving() -> int:
		return _fading.size()

	## `state`: Regelzustand. `shown_state`: derselbe, aber ohne Echos, deren
	## Geschoss noch fliegt (der Strich beginnt, wenn das Echo steht).
	func sync(state: PuzzleState, shown_state: PuzzleState, snap: bool) -> void:
		for owner: Vector2i in _strokes.keys():
			var cells: Array = _strokes[owner]["cells"]
			if not state.strokes.has(owner) or state.strokes[owner] != cells:
				if not snap and not cells.is_empty():
					_fading.append({"owner": owner, "cells": cells, "t": float(_strokes[owner]["t"])})
				_strokes.erase(owner)
		for owner: Vector2i in state.strokes:
			if _strokes.has(owner) or not shown_state.statues.has(owner):
				continue
			_strokes[owner] = {"cells": (state.strokes[owner] as Array).duplicate(),
				"t": 1.0 if snap else 0.0}
			if not snap and not (state.strokes[owner] as Array).is_empty():
				RoomView.cue_from(self, "brush")
		if snap:
			_fading.clear()
			for owner: Vector2i in _strokes:
				_strokes[owner]["t"] = 1.0
		_wake()
		_redraw()

	func _wake() -> void:
		var busy := not _fading.is_empty()
		for owner: Vector2i in _strokes:
			busy = busy or float(_strokes[owner]["t"]) < 1.0
		set_process(busy)

	func _redraw() -> void:
		queue_redraw()
		if _over != null:
			_over.queue_redraw()

	func _process(delta: float) -> void:
		for owner: Vector2i in _strokes:
			var st: Dictionary = _strokes[owner]
			st["t"] = minf(1.0, float(st["t"]) + delta / PaperArt.STROKE_DRAW)
		for i in range(_fading.size() - 1, -1, -1):
			_fading[i]["t"] = float(_fading[i]["t"]) - delta / PaperArt.STROKE_BACK
			if float(_fading[i]["t"]) <= 0.0:
				_fading.remove_at(i)
		_wake()
		_redraw()

	## Aufgezogen in Einheiten: 1 für den Ansatz, dann je Zelle eine.
	static func _units(cells: Array, t: float) -> float:
		return t * float(cells.size() + 1)

	func _draw() -> void:
		for st: Dictionary in _fading:
			PaperArt.draw_stroke(self, grid, st["owner"], st["cells"],
				_units(st["cells"], float(st["t"])) - 1.0)
		for owner: Vector2i in _strokes:
			var cells: Array = _strokes[owner]["cells"]
			PaperArt.draw_stroke(self, grid, owner, cells, _units(cells, float(_strokes[owner]["t"])) - 1.0)

	func _draw_over() -> void:
		for st: Dictionary in _fading:
			PaperArt.draw_ansatz(_over, grid, st["owner"], st["cells"], _units(st["cells"], float(st["t"])))
		for owner: Vector2i in _strokes:
			var cells: Array = _strokes[owner]["cells"]
			PaperArt.draw_ansatz(_over, grid, owner, cells, _units(cells, float(_strokes[owner]["t"])))
