class_name ShotArc
extends RefCounted

## Lauf T8, B2 und B3: Die GEZEICHNETE Bahn eines Echos (Wurf, Rückflug) und
## eines Froschflugs weicht Tödlichem aus. Reine Darstellung: Start, Landestelle,
## Ereignisse, Reihenfolge und Dauer bleiben, wie die Regeln sie festlegen.
##
## Die Bahn ist die alte Bahn plus eine glatte Beule nach oben (oder, wenn oben nichts
## frei ist, nach unten): `versatz(u) = h * u^p * (1-u)^q / Spitze`, u = 0..1 über die ganze
## Bahn. Sie ist an beiden Enden null, also bleiben Start und Landestelle, und bei h = 0 ist es
## genau die alte Bahn. Form (p, q) und Höhe h werden gesucht.
##
## Geprüft wird nicht mit Kasten und Kreis, sondern mit den SICHTBAREN PIXELN (ArcMask): das
## Bild der Figur oder des Geschosses, das an dieser Stelle der Bahn wirklich gezeichnet wird,
## gegen die sichtbaren Pixel der Gefahr (Stacheln als Dreiecke, die Schere selbst, nicht ihre
## rote Schraffur). Da die Beule nur senkrecht verschiebt, ist die Suche eindimensional:
## je Probe wird einmal berechnet, bei welchen Verschiebungen das Bild die Gefahr überlappt;
## aus den Sperrbereichen folgt die kleinste Höhe je Form ohne Probieren.
##
## Wände: Eine neue Bahn darf in keine Wandzelle ragen, die die alte nicht berührt hat (höchstens
## WALL_NEW Pixel), und in eine schon berührte höchstens WALL_TOL Pixel tiefer als die alte. Tiefe =
## kleinere der beiden Überlappungen (breit, hoch) von Bild und Wandzelle. Geht es so nicht, bleibt die alte Bahn.

## Proben je Bahn beim Planen und Mindestabstand (senkrecht) zur Gefahr in Pixeln.
const SAMPLES := 64
const MARGIN := 3.0
## Höchster Ausschlag der Beule in Pixeln (etwa 3,5 Zellen).
const H_MAX := 250.0
## So tief darf ein Bild in eine schon von der alten Bahn berührte Wand mehr ragen; in eine neue gar nicht.
const WALL_TOL := 5.0
const WALL_NEW := 1.0
## Formen der Beule: [Lage der Spitze 0..1, Breite]. p = Breite*Lage, q = Breite*(1-Lage), mindestens 1.
## Die erste (p = q = 1) ist ein höherer Bogen; weiter hinten schmalere und schiefere Formen.
const SHAPES: Array = [[0.5, 2.0], [0.5, 4.0], [0.5, 8.0], [0.35, 3.0], [0.65, 3.0], [0.35, 5.0], [0.65, 5.0],
	[0.2, 4.0], [0.8, 4.0], [0.35, 9.0], [0.65, 9.0], [0.2, 7.0], [0.8, 7.0]]

## Aus: jede Bahn bleibt, wie sie vor T8 war (nur für Vergleichsbilder und Tests).
static var enabled := true
## Zähler für Tests und Bericht: nicht ausweichbar / ausgewichen.
static var failed := 0
static var dodged := 0
## Rechenzeit je Plan in Mikrosekunden (Messung).
static var plans := 0
static var plan_us := 0
static var plan_us_worst := 0
static var plan_us_worst_stay := 0
## Längster Schritt je Stufe des PlanJob (us), Messung.
static var stage_worst_us: Dictionary = {}
static var _ctx_cache: Dictionary = {}
static var _bumps: Dictionary = {}

## Beschreibung der Szene: tödliche Zellen (mit ihrer sichtbaren Maske) und Zellen, durch die
## nicht gezeichnet werden darf. `origin` ist die linke obere Ecke der Zelle (0, 0).
class Ctx:
	extends RefCounted
	var origin := Vector2.ZERO
	var cols := 0
	var rows := 0
	var danger: Dictionary = {}    # Zelle -> Maske
	var kind: Dictionary = {}      # Zelle -> 1 tödlich, 2 Falle (Schere, Presse)
	var by_col: Dictionary = {}    # Spalte -> Array von Zellen
	var solid: Dictionary = {}
	## Hält die Raumdaten, solange die Szene im Zwischenspeicher liegt: Die Nummer eines freigegebenen
	## Objekts wird neu vergeben und würde sonst eine fremde Szene treffen.
	var keep: RefCounted
	## Schlüssel der Szene (Raum, Ursprung, Zustand), derselbe wie im Zwischenspeicher.
	var key := ""

	func blocked(c: Vector2i) -> bool:
		if c.x < 0 or c.y < 0 or c.x >= cols or c.y >= rows:
			return true
		return solid.has(c)

# ---------------------------------------------------------------- Beule

## u^p (1-u)^q, auf die Spitze 1 gebracht.
static func bump(u: float, p: float, q: float) -> float:
	var uu := clampf(u, 0.0, 1.0)
	var peak := p / (p + q)
	var norm := pow(peak, p) * pow(1.0 - peak, q)
	return pow(uu, p) * pow(1.0 - uu, q) / norm

static func bump_slope(u: float, p: float, q: float) -> float:
	var e := 0.002
	return (bump(minf(u + e, 1.0), p, q) - bump(maxf(u - e, 0.0), p, q)) / (minf(u + e, 1.0) - maxf(u - e, 0.0))

## Ausschlag nach oben (h > 0) am Punkt u der Bahn.
static func lift_at(dodge: Dictionary, u: float) -> float:
	if dodge.is_empty():
		return 0.0
	return float(dodge["h"]) * bump(u, float(dodge["p"]), float(dodge["q"]))

static func lift_slope(dodge: Dictionary, u: float) -> float:
	if dodge.is_empty():
		return 0.0
	return float(dodge["h"]) * bump_slope(u, float(dodge["p"]), float(dodge["q"]))

## Seitlicher Anteil einer schrägen Beule: sx * Ausschlag (sx = 0 für die senkrechte).
static func shift_at(dodge: Dictionary, u: float) -> float:
	if dodge.is_empty() or not dodge.has("sx"):
		return 0.0
	return float(dodge["sx"]) * lift_at(dodge, u)

static func shift_slope(dodge: Dictionary, u: float) -> float:
	if dodge.is_empty() or not dodge.has("sx"):
		return 0.0
	return float(dodge["sx"]) * lift_slope(dodge, u)

## Der Bogen des Wurfs (quadratische Bezier mit Hub `lift`, wie früher) samt
## Ausweichen. Ohne `dodge` genau die alte Rechnung.
static func throw_point(a: Vector2, b: Vector2, lift: float, dodge: Dictionary, t: float) -> Vector2:
	var mid := (a + b) * 0.5 + Vector2(0, -lift)
	var p := a.lerp(mid, t).lerp(mid.lerp(b, t), t)
	if dodge.is_empty():
		return p
	return p + Vector2(shift_at(dodge, t), -lift_at(dodge, t))

static func throw_tangent(a: Vector2, b: Vector2, lift: float, dodge: Dictionary, t: float) -> Vector2:
	var mid := (a + b) * 0.5 + Vector2(0, -lift)
	var d := 2.0 * (1.0 - t) * (mid - a) + 2.0 * t * (b - mid)
	if dodge.is_empty():
		return d
	return d + Vector2(shift_slope(dodge, t), -lift_slope(dodge, t))

## Froschflug: `PaperArt.flight_point` plus Ausweichen. `cut` verkürzt den Flug
## (er endet bei t = cut in einer Bahnzelle); die Beule läuft bis dorthin.
static func frog_point(pts: Array, t: float, dodge: Dictionary) -> Vector2:
	var p := PaperArt.flight_point(pts, t)
	if dodge.is_empty() or not dodge.has("h"):
		return p
	var cut := float(dodge.get("cut", 1.0))
	return p + Vector2(shift_at(dodge, t / cut), -lift_at(dodge, t / cut))

# ---------------------------------------------------------------- Gestalten

## Das Geschoss: Maske der sichtbaren Pixel in der Flugrichtung `dir`.
static func shot_fig() -> Callable:
	var tbl := ArcMask.shot_table()
	return func(_u: float, dir: Vector2) -> Dictionary:
		return ArcMask.shot_in(tbl, dir)

## Ein Kasten (Objekte, die als Node fliegen).
static func box_fig(hx: float, up: float, down: float) -> Callable:
	var m := ArcMask.box(-hx, hx, -up, down)
	return func(_u: float, _dir: Vector2) -> Dictionary:
		return m

## Eine Figur (Inky, Echo) in der Animation `anim`: je Zeitpunkt der Bahn das Bild, das dort
## gezeichnet wird (Bild = Zeit * fps; ein Bild davor und danach dazu, weil der Takt nicht auf
## das Bild genau feststeht). Läuft die Animation schon, zählen alle Bilder.
static func figure_fig(spr: AnimatedSprite2D, anim: StringName, t0: float, dur: float,
		mirror: int = -1, fresh: bool = false, pos: Vector2 = Vector2(INF, INF)) -> Callable:
	var frames := ArcMask.figure_frames(spr, anim, spr.scale.x < 0.0 if mirror < 0 else mirror == 1, pos)
	if frames.is_empty():
		return box_fig(27.0, 32.0, 28.0)
	var n := frames.size()
	var fps := spr.sprite_frames.get_animation_speed(anim)
	var loop := spr.sprite_frames.get_animation_loop(anim)
	var running := not fresh and spr.animation == anim and spr.is_playing()
	var every: Dictionary = frames[0]
	for i in range(1, n):
		every = ArcMask.union(every, frames[i])
	var near: Array = []
	for f in n:
		near.append(ArcMask.union(ArcMask.union(frames[maxi(f - 1, 0)], frames[f]), frames[mini(f + 1, n - 1)]))
	return func(u: float, _dir: Vector2) -> Dictionary:
		if running:
			return every
		var f := int((t0 + u * dur) * fps)
		f = posmod(f, n) if loop else mini(f, n - 1)
		return near[f]

# ---------------------------------------------------------------- Szene

## 0 nichts, 1 tödlich (Dornen, Radiergummi, offenes Wasser, Sperrzone, Dunkel, Fresser), 2 Falle
## (Schere, Presse). Stand `s`.
static func danger_kind(data: PuzzleLevelData, s: PuzzleState, c: Vector2i) -> int:
	if s.ships.has(c) or (not s.koi.is_empty() and PuzzleRules.koi_at(s, c)):
		return 0
	var ch := PuzzleRules.cell_at(data, s, c)
	if ch == "^" or PuzzleRules.is_lethal_for_player(data, s, c):
		return 1
	if not s.dark.is_empty() and s.dark.has(c):
		return 1
	for e: Array in s.eaters:
		if e[0] == c:
			return 1
	if ch == "L" or ch == "z":
		return 2
	return 0

## Zellen, durch die nicht gezeichnet wird: feste Zellen ohne die beweglichen
## Dinge (Echo, Block, Brocken, Schiff, Koi, Frosch bleibt) und ohne Dunkel.
static func is_wall(data: PuzzleLevelData, s: PuzzleState, c: Vector2i) -> bool:
	if not s.dark.is_empty() and s.dark.has(c):
		return false
	if PuzzleRules.obj_at(s, c) != "" or s.ships.has(c):
		return false
	if not s.koi.is_empty() and PuzzleRules.koi_at(s, c):
		return false
	return PuzzleRules.is_solid(data, s, c)

## Die sichtbaren Pixel der Gefahr in ihrer Zelle (Maske ab der linken oberen Ecke der Zelle):
## die Streifen der Objekte (alle Bilder vereinigt). Stacheln sitzen am Boden, hängen an der Decke
## oder sitzen an einer Seitenwand (wie ElementRun._spike_angle). Alles ohne Streifen füllt die Zelle.
static func art_mask(data: PuzzleLevelData, s: PuzzleState, c: Vector2i) -> Dictionary:
	var spec := art_spec(data, s, c)
	if spec.is_empty():
		return ArcMask.full_cell()
	return ArcMask.strip_in_cell(spec["strips"], spec["angle"])

## Welche Streifen (und in welcher Drehung) die Gefahr in der Zelle zeigt; {} = füllt die Zelle.
static func art_spec(data: PuzzleLevelData, s: PuzzleState, c: Vector2i) -> Dictionary:
	if not s.dark.is_empty() and s.dark.has(c):
		return {}
	for e: Array in s.eaters:
		if e[0] == c:
			return {}
	match PuzzleRules.cell_at(data, s, c):
		"^":
			var ang := 0.0
			match _spike_side(data, c):
				1: ang = PI
				2: ang = PI * 0.5
				3: ang = -PI * 0.5
			return {"strips": ["stacheln"], "angle": ang}
		"x":
			if data.at(c + Vector2i.DOWN) != "#":
				return {"strips": ["radiergummi", "gefahr_rand"], "angle": 0.0}
			return {"strips": ["radiergummi"], "angle": 0.0}
		"~":
			return {"strips": ["pfuetze_wasser"], "angle": 0.0}
		"L":
			return {"strips": ["schere"], "angle": 0.0}
		"z":
			return {"strips": ["presse_ruhe", "presse_schlag"], "angle": 0.0}
	return {}

## Wie ElementRun._spike_angle, für den waagrechten Lauf der Stacheln um `c`:
## 0 Boden, 1 Decke, 2 linke Wand, 3 rechte Wand.
static func _spike_side(data: PuzzleLevelData, c: Vector2i) -> int:
	var first := c
	while data.at(first + Vector2i.LEFT) == "^":
		first += Vector2i.LEFT
	var cur := first
	var hanging := true
	var floor_any := false
	var count := 0
	while data.at(cur) == "^":
		count += 1
		if data.at(cur + Vector2i.UP) != "#" or data.at(cur + Vector2i.DOWN) == "#":
			hanging = false
		if data.at(cur + Vector2i.DOWN) == "#":
			floor_any = true
		cur += Vector2i.RIGHT
	if hanging:
		return 1
	if not floor_any and count == 1:
		if data.at(first + Vector2i.LEFT) == "#":
			return 2
		if data.at(first + Vector2i.RIGHT) == "#":
			return 3
	return 0

## Schlüssel der Szene zum Stand `s`, ohne sie zu bauen.
static func ctx_key(data: PuzzleLevelData, s: PuzzleState, origin: Vector2) -> String:
	return "%d|%s|%s" % [data.get_instance_id(), origin, s.key()]

## Die Szene zum Stand `s` (zwischengespeichert: derselbe Stand und Raum gibt dieselbe Beschreibung).
static func context(data: PuzzleLevelData, s: PuzzleState, origin: Vector2) -> Ctx:
	var job := CtxJob.new(data, s, origin)
	job.run(-1)
	return job.cx

## Lauf W1, Strang D: Der Bau der Szene in Schritten (eine Zeile des Raums je Schritt), damit die
## Vorplanung ihre Zeit je Bild halten kann. `context` ruft ihn ohne Grenze auf.
class CtxJob:
	extends RefCounted
	var data: PuzzleLevelData
	var s: PuzzleState
	var cx: Ctx
	var done := false
	var worst_step_us := 0
	var _y := 0
	var _mjob: ArcMask.MaskJob

	func _init(data_: PuzzleLevelData, s_: PuzzleState, origin: Vector2) -> void:
		data = data_
		s = s_
		var key := ShotArc.ctx_key(data_, s_, origin)
		if ShotArc._ctx_cache.has(key):
			cx = ShotArc._ctx_cache[key]
			done = true
			return
		cx = Ctx.new()
		cx.key = key
		cx.origin = origin
		cx.keep = data_
		cx.cols = data_.cols
		cx.rows = data_.rows

	func run(budget_us: int = -1, force_one: bool = false) -> bool:
		var t_start := Time.get_ticks_usec()
		var did := 0
		while not done:
			var s0 := Time.get_ticks_usec()
			if budget_us >= 0 and (did > 0 or not force_one) and (s0 - t_start) + worst_step_us > budget_us:
				break
			if _mjob != null:
				_mjob.step()   # eine kalte Gefahren-Maske, ein kleiner Schritt
				if _mjob.done:
					_mjob = null
			else:
				_row()
			did += 1
			worst_step_us = maxi(worst_step_us, Time.get_ticks_usec() - s0)
		return done

	## Eine Zeile. Fehlt für eine Gefahr in ihr noch die Maske, wird erst diese gebaut (in Schritten) und
	## die Zeile danach gemacht; `_row` ändert nichts, bevor alle Masken da sind.
	func _row() -> void:
		var kinds: Dictionary = {}
		for x in data.cols:
			var c := Vector2i(x, _y)
			var k := ShotArc.danger_kind(data, s, c)
			if k > 0:
				var spec := ShotArc.art_spec(data, s, c)
				if not spec.is_empty() and not ArcMask.strip_cached(spec["strips"], spec["angle"]):
					_mjob = ArcMask.strip_job(spec["strips"], spec["angle"])
					return
			kinds[x] = k
		for x in data.cols:
			var c := Vector2i(x, _y)
			var k: int = kinds[x]
			if k > 0:
				cx.danger[c] = ShotArc.art_mask(data, s, c)
				cx.kind[c] = k
				if not cx.by_col.has(x):
					cx.by_col[x] = []
				(cx.by_col[x] as Array).append(c)
			elif ShotArc.is_wall(data, s, c):
				cx.solid[c] = true
		_y += 1
		if _y >= data.rows:
			done = true
			if ShotArc._ctx_cache.size() > 12:
				ShotArc._ctx_cache.clear()
			ShotArc._ctx_cache[cx.key] = cx

# ---------------------------------------------------------------- Messen

## Fügt das Sperrintervall (lo, hi) in die Liste `list` (Paare) ein und verschmilzt Überlappendes.
static func _add_iv(list: PackedFloat32Array, lo: float, hi: float) -> void:
	var i := 0
	while i < list.size():
		var a := list[i]
		var b := list[i + 1]
		if lo <= b and hi >= a:
			lo = minf(lo, a)
			hi = maxf(hi, b)
			list.remove_at(i + 1)
			list.remove_at(i)
		else:
			i += 2
	list.append(lo)
	list.append(hi)

## Sperrintervalle der Verschiebung s (nach oben positiv) für die Figur `m` an Position `p`:
## Array aus [Zelle, Paare lo, hi]. Gesperrt ist s in (lo, hi): dort überlappen sich sichtbare Pixel.
static func hazard_intervals(cx: Ctx, p: Vector2, m: Dictionary, exempt: Array) -> Array:
	var out: Array = []
	var cs := PuzzleGrid.CELL_SIZE
	var step := ArcMask.STEP
	var n: int = m["n"]
	var top: PackedFloat32Array = m["top"]
	var bot: PackedFloat32Array = m["bot"]
	var x_lo := p.x + float(m["x0"])
	var rel := x_lo - cx.origin.x
	var cc_lo := floori(rel / cs)
	var cc_hi := floori((rel + float(n) * step - 0.01) / cs)
	for cc in range(cc_lo, cc_hi + 1):
		if not cx.by_col.has(cc):
			continue
		for c: Vector2i in cx.by_col[cc]:
			if exempt.has(c):
				continue
			var hm: Dictionary = cx.danger[c]
			var htop: PackedFloat32Array = hm["top"]
			var hbot: PackedFloat32Array = hm["bot"]
			var hn: int = hm["n"]
			var hox := cx.origin.x + float(c.x) * cs
			var hoy := cx.origin.y + float(c.y) * cs
			var ivs := PackedFloat32Array()
			for k in n:
				if top[k] == INF:
					continue
				var xa := x_lo + float(k) * step - hox
				var ja := clampi(int(floor(xa / step)), -1, hn)
				var jb := clampi(int(floor((xa + step - 0.01) / step)), -1, hn)
				var ht := INF
				var hb := -INF
				if ja >= 0 and ja < hn:
					ht = htop[ja]
					hb = hbot[ja]
				if jb != ja and jb >= 0 and jb < hn:
					ht = minf(ht, htop[jb])
					hb = maxf(hb, hbot[jb])
				if ht == INF:
					continue
				_add_iv(ivs, p.y + top[k] - hoy - hb, p.y + bot[k] - hoy - ht)
			if not ivs.is_empty():
				out.append([c, ivs])
	return out

## Wandberührung: je Wandzelle die größte Eindringtiefe der alten Bahn ({Zelle: px}) und je
## Probe das, was Verschiebung nach oben und unten höchstens darf (`up`, `dn`, in Pixeln).
## Tiefe = kleinere der Überlappungen (Breite, Höhe) von Bild und Wandzelle.
static func wall_scan(cx: Ctx, pos: Array, masks: Array, pen_in: Variant = null) -> Dictionary:
	var cs := PuzzleGrid.CELL_SIZE
	var step := ArcMask.STEP
	var ox := cx.origin.x
	var oy := cx.origin.y
	var n := pos.size()
	var pen: Dictionary = {}
	var groups: Array = []
	for i in n:
		var p: Vector2 = pos[i]
		var m: Dictionary = masks[i]
		var top: PackedFloat32Array = m["top"]
		var bot: PackedFloat32Array = m["bot"]
		var mn: int = m["n"]
		var x_lo := p.x + float(m["x0"]) - ox
		var g: Array = []
		for cc in range(floori(x_lo / cs), floori((x_lo + float(mn) * step - 0.01) / cs) + 1):
			var k0 := maxi(0, ceili((float(cc) * cs - x_lo) / step - 0.5))
			var k1 := mini(mn - 1, ceili((float(cc + 1) * cs - x_lo) / step - 0.5) - 1)
			var ht := INF
			var hb := -INF
			var cnt := 0
			for k in range(k0, k1 + 1):
				if top[k] != INF:
					cnt += 1
					ht = minf(ht, top[k])
					hb = maxf(hb, bot[k])
			if cnt == 0:
				continue
			ht += p.y - oy
			hb += p.y - oy
			var wx := float(cnt) * step
			g.append([cc, ht, hb, wx])
			for r in range(floori(ht / cs), floori(hb / cs) + 1):
				if pen_in == null and cx.blocked(Vector2i(cc, r)):
					var wy := minf(hb, float(r + 1) * cs) - maxf(ht, float(r) * cs)
					if wy > 0.0:
						var key := Vector2i(cc, r)
						var pe := minf(wx, wy)
						if pe > float(pen.get(key, 0.0)):
							pen[key] = pe
		groups.append(g)
	if pen_in != null:
		pen = pen_in
	var up := PackedFloat32Array()
	up.resize(n)
	var dn := PackedFloat32Array()
	dn.resize(n)
	for i in n:
		var ul := INF
		var dl := INF
		for gr: Array in groups[i]:
			var cc: int = gr[0]
			var ht: float = gr[1]
			var hb: float = gr[2]
			var wx: float = gr[3]
			var r := floori(ht / cs)
			var guard := 0
			while guard < 40:
				guard += 1
				var key := Vector2i(cc, r)
				if cx.blocked(key):
					var d := float(pen[key]) + WALL_TOL if pen.has(key) else WALL_NEW
					if wx > d:
						ul = minf(ul, ht - float(r + 1) * cs + d)
						break
				r -= 1
			r = floori(hb / cs)
			guard = 0
			while guard < 40:
				guard += 1
				var key2 := Vector2i(cc, r)
				if cx.blocked(key2):
					var d2 := float(pen[key2]) + WALL_TOL if pen.has(key2) else WALL_NEW
					if wx > d2:
						dl = minf(dl, float(r) * cs - hb + d2)
						break
				r += 1
		up[i] = ul
		dn[i] = dl
	return {"pen": pen, "up": up, "dn": dn}

# ---------------------------------------------------------------- Planen

static func _bump_table(p: float, q: float) -> PackedFloat32Array:
	var key := "%s|%s" % [p, q]
	if _bumps.has(key):
		return _bumps[key]
	var t := PackedFloat32Array()
	t.resize(SAMPLES + 1)
	for i in SAMPLES + 1:
		t[i] = bump(float(i) / float(SAMPLES), p, q)
	_bumps[key] = t
	return t

## Kleinste Höhe h > 0 (Richtung `sg`: +1 oben, -1 unten) für die Beule `b` bei den Sperrintervallen
## `avoid` (je Probe Paare lo, hi) und Wandgrenzen `lim` (je Probe, in Pixeln). INF = keine.
static func _min_h(b: PackedFloat32Array, avoid: Array, lim: PackedFloat32Array, sg: float) -> float:
	var starts := PackedFloat32Array()
	var ends := PackedFloat32Array()
	var hw := H_MAX
	for i in b.size():
		var bi := b[i]
		var iv: PackedFloat32Array = avoid[i]
		if bi < 0.02:
			for j in range(0, iv.size(), 2):
				if iv[j] - MARGIN < 0.0 and 0.0 < iv[j + 1] + MARGIN:
					return INF   # an den Enden lässt sich nichts verschieben
			continue
		if not lim.is_empty():
			hw = minf(hw, lim[i] / bi)
		for j in range(0, iv.size(), 2):
			var lo := iv[j] - MARGIN
			var hi := iv[j + 1] + MARGIN
			if sg > 0.0:
				if hi > 0.0:
					starts.append(lo / bi)
					ends.append(hi / bi)
			else:
				if lo < 0.0:
					starts.append(-hi / bi)
					ends.append(-lo / bi)
	var h := 0.0
	var changed := true
	var guard := 0
	while changed and guard < 100:
		changed = false
		guard += 1
		for k in starts.size():
			if starts[k] < h and ends[k] > h:
				h = ends[k] + 0.02
				changed = true
	if h < H_STEP_MIN:
		h = H_STEP_MIN
		# der Mindesthub kann in einen Sperrbereich fallen: noch einmal prüfen
		changed = true
		guard = 0
		while changed and guard < 100:
			changed = false
			guard += 1
			for k in starts.size():
				if starts[k] < h and ends[k] > h:
					h = ends[k] + 0.02
					changed = true
	return h if h <= hw else INF

const H_STEP_MIN := 2.0

## Sucht die Beule. `curve` ist Callable(u, dodge) -> Vector2 mit dem gezeichneten Mittelpunkt
## (dodge leer = alte Bahn), `mask_at` Callable(u, Richtung) -> Maske. `exempt`: Zellen, die
## nicht zählen (Landezelle, eigene Zelle). `trap_mode`: Schere und Presse: 0 wie Tödliches,
## 1 die alte Bahn darf sie streifen, aber nicht neu, 2 egal. Rückgabe:
##   {"status": "frei"}                         die alte Bahn berührt nichts Tödliches
##   {"status": "ausgewichen", "dodge": …}      neue Bahn gefunden
##   {"status": "bleibt", "cells": [...], "wand": bool, ...}  keine saubere Bahn, alte bleibt
## Rechnet alles auf einmal (Tests, Scan, Messung). Im Spiel läuft dieselbe Arbeit als `PlanJob`
## in kleinen Schritten (ArcPlans), nie beim Wurf.
static func plan(cx: Ctx, curve: Callable, mask_at: Callable, down: bool = true,
		exempt: Array = [], trap_mode: int = 0, rot: bool = false) -> Dictionary:
	if not enabled or cx.danger.is_empty():
		return {"status": "frei"}
	var job := PlanJob.new(cx, curve, mask_at, down, exempt, trap_mode, rot)
	job.run(-1)
	return job.result

## Lauf W1, Strang D: Ein Plan als teilbare Arbeit. Dieselbe Rechnung wie früher in einem Stück
## (`plan` ruft sie ohne Zeitgrenze auf, das Ergebnis ist darum bitgleich), nur in Schritten, die
## je einige hundert Mikrosekunden dauern: Positionen, Masken, Überlappungen, Wandsuche, je eine
## Form der Beule, je eine Probe der schrägen Beulen. Der Zustand bleibt im Objekt; `run(budget_us)`
## macht Schritte, bis die Zeit um ist, und gibt zurück, ob der Plan fertig ist.
class PlanJob:
	extends RefCounted
	var cx: Ctx
	var curve: Callable
	var mask_at: Callable
	var down := true
	var exempt: Array = []
	var trap_mode := 0
	var rot := false
	var result: Dictionary = {}
	## Wird bei "ausgewichen" in die Beule gemischt (Froschflug: "cut").
	var extra: Dictionary = {}
	var done := false
	## Rechenzeit aller Schritte (us), der längste Schritt, Anzahl Schritte.
	var spent_us := 0
	var worst_step_us := 0
	var steps := 0
	var _stage := 0
	var _i := 0
	var _pos: Array = []
	var _lo_b := Vector2(INF, INF)
	var _hi_b := Vector2(-INF, -INF)
	var _masks: Array = []
	var _raw: Array = []
	var _old_cells: Dictionary = {}
	var _old_hit := false
	var _hit_lo := 0
	var _hit_hi := 0
	var _wall: Dictionary = {}
	var _avoid: Array = []
	var _up := PackedFloat32Array()
	var _dn := PackedFloat32Array()
	var _best: Array = []
	var _free_h := false
	var _signs: Array = []
	var _sg_i := 0
	var _si := 0
	var _tries := 0
	var _order: Array = []
	var _tilt_i := 0

	func _init(cx_: Ctx, curve_: Callable, mask_at_: Callable, down_: bool, exempt_: Array,
			trap_mode_: int, rot_: bool) -> void:
		cx = cx_
		curve = curve_
		mask_at = mask_at_
		down = down_
		exempt = exempt_
		trap_mode = trap_mode_
		rot = rot_
		_signs = [1.0, -1.0] if down else [1.0]
		_pos.resize(ShotArc.SAMPLES + 1)
		_masks.resize(ShotArc.SAMPLES + 1)
		_raw.resize(ShotArc.SAMPLES + 1)

	## Schritte, bis fertig oder `budget_us` verbraucht ist (-1: ohne Grenze). Ein Schritt wird nur
	## begonnen, wenn er nach dem längsten bisherigen noch in die Zeit passt (außer dem ersten).
	func run(budget_us: int = -1, force_one: bool = false) -> bool:
		var t_start := Time.get_ticks_usec()
		var did := 0
		while not done:
			var s0 := Time.get_ticks_usec()
			if budget_us >= 0 and (did > 0 or not force_one) and (s0 - t_start) + worst_step_us > budget_us:
				break
			var stage_was := _stage
			_step()
			var s1 := Time.get_ticks_usec()
			spent_us += s1 - s0
			worst_step_us = maxi(worst_step_us, s1 - s0)
			ShotArc.stage_worst_us[stage_was] = maxi(int(ShotArc.stage_worst_us.get(stage_was, 0)), s1 - s0)
			steps += 1
			did += 1
			if done:
				_stats()
		return done

	func _finish(res: Dictionary) -> void:
		done = true
		result = res
		if not extra.is_empty() and str(res.get("status", "")) == "ausgewichen":
			(res["dodge"] as Dictionary).merge(extra, true)

	## Nach dem letzten Schritt (Zeit und Zähler wie früher in `plan`).
	func _stats() -> void:
		ShotArc.plans += 1
		ShotArc.plan_us += spent_us
		ShotArc.plan_us_worst = maxi(ShotArc.plan_us_worst, spent_us)
		if str(result.get("status", "")) == "bleibt":
			ShotArc.plan_us_worst_stay = maxi(ShotArc.plan_us_worst_stay, spent_us)
		result["us"] = spent_us

	func _step() -> void:
		var n := ShotArc.SAMPLES
		match _stage:
			0:   # Probepunkte der alten Bahn
				var hi := mini(_i + 22, n + 1)
				while _i < hi:
					var p: Vector2 = curve.call(float(_i) / float(n), {})
					_pos[_i] = p
					_lo_b = _lo_b.min(p)
					_hi_b = _hi_b.max(p)
					_i += 1
				if _i > n:
					# grob vor fein: liegt keine Gefahrenzelle auch nur in der Nähe der Bahn?
					var cs := PuzzleGrid.CELL_SIZE
					var near := false
					for c: Vector2i in cx.danger:
						var r := Rect2(cx.origin + Vector2(c) * cs, Vector2(cs, cs)).grow(64.0)
						if r.intersects(Rect2(_lo_b, _hi_b - _lo_b), true):
							near = true
							break
					if not near:
						_finish({"status": "frei"})
						return
					_stage = 1
					_i = 0
			1:   # Masken
				var hi := mini(_i + 16, n + 1)
				while _i < hi:
					var dir: Vector2 = (_pos[mini(_i + 1, n)] as Vector2) - (_pos[maxi(_i - 1, 0)] as Vector2)
					_masks[_i] = mask_at.call(float(_i) / float(n), dir)
					_i += 1
				if _i > n:
					_stage = 2
					_i = 0
					_hit_lo = n
					_hit_hi = 0
			2:   # Wo überlappt die alte Bahn die Gefahr? (Die zwei ersten und letzten Proben bleiben außen vor.)
				var hi := mini(_i + 8, n + 1)
				while _i < hi:
					if _i < 2 or _i > n - 2:
						_raw[_i] = []
					else:
						var iv := ShotArc.hazard_intervals(cx, _pos[_i], _masks[_i], exempt)
						_raw[_i] = iv
						for e: Array in iv:
							var ivs: PackedFloat32Array = e[1]
							for j in range(0, ivs.size(), 2):
								if ivs[j] < 0.0 and 0.0 < ivs[j + 1]:
									_old_cells[e[0]] = true
									var k: int = cx.kind[e[0]]
									if k == 1 or (k == 2 and trap_mode == 0):
										_old_hit = true
										_hit_lo = mini(_hit_lo, _i)
										_hit_hi = maxi(_hit_hi, _i)
					_i += 1
				if _i > n:
					if not _old_hit:
						_finish({"status": "frei"})
						return
					# Sperrintervalle je Probe: tödliche Zellen, Fallen nach `trap_mode`
					for i in n + 1:
						var flat := PackedFloat32Array()
						for e: Array in _raw[i]:
							var k: int = cx.kind[e[0]]
							if k == 2 and (trap_mode == 2 or (trap_mode == 1 and _old_cells.has(e[0]))):
								continue
							var ivs: PackedFloat32Array = e[1]
							for v in ivs:
								flat.append(v)
						_avoid.append(flat)
					_stage = 3
			3:   # Wände
				_wall = ShotArc.wall_scan(cx, _pos, _masks)
				_up = _wall["up"]
				_dn = _wall["dn"]
				_stage = 4
			4:   # Suche: eine Form der Beule je Schritt
				var sg: float = _signs[_sg_i]
				if _si < ShotArc.SHAPES.size():
					var sp: Array = ShotArc.SHAPES[_si]
					var pp := maxf(1.0, float(sp[1]) * float(sp[0]))
					var qq := maxf(1.0, float(sp[1]) * (1.0 - float(sp[0])))
					var b := ShotArc._bump_table(pp, qq)
					var h := ShotArc._min_h(b, _avoid, _up if sg > 0.0 else _dn, sg)
					if h == INF:
						if not _free_h and ShotArc._min_h(b, _avoid, PackedFloat32Array(), sg) != INF:
							_free_h = true
					else:
						var score := h * (1.0 + 0.04 * float(_si)) + (0.0 if sg > 0.0 else 400.0)
						_best.append([score, h * sg, pp, qq])
					_si += 1
					return
				var stop := not _best.is_empty() and sg > 0.0   # nach oben geht es: nach unten wird nicht gesucht
				_sg_i += 1
				_si = 0
				if stop or _sg_i >= _signs.size():
					_best.sort_custom(func(a: Array, c: Array) -> bool: return a[0] < c[0])
					_stage = 5
			5:   # die besten drei Kandidaten, je einer je Schritt
				if _tries < _best.size() and _tries < 3:
					var cand: Array = _best[_tries]
					_tries += 1
					var dodge := {"h": cand[1], "p": cand[2], "q": cand[3]}
					if not rot or ShotArc._verify(cx, curve, mask_at, dodge, exempt, trap_mode, _old_cells, _wall["pen"]):
						_finish({"status": "ausgewichen", "dodge": dodge})
					return
				# Senkrecht geht es nicht: schräge Beulen (seitlich versetzt), nur selten und nur
				# beim kleinen Geschoss. Für die ganze Figur fand die Suche in keinem Raum etwas
				# (Scan über alle Räume), kostete aber bis 43 ms.
				if not rot:
					_finish({"status": "bleibt", "cells": _old_cells.keys(), "wand": _free_h})
					return
				for i in range(maxi(2, _hit_lo - 6), mini(n - 1, _hit_hi + 7)):
					_order.append(i)
				for i in range(2, n - 1):
					if i < _hit_lo - 6 or i > _hit_hi + 6:
						_order.append(i)
				_stage = 6
			6:   # schräge Beulen: Ausschlag h, Neigung sx, Form; je eine Probe je Schritt
				var per_h := ShotArc.TILTS.size() * ShotArc.TILT_SHAPES.size()
				if _tilt_i >= ShotArc.TILT_H.size() * per_h:
					_finish({"status": "bleibt", "cells": _old_cells.keys(), "wand": _free_h})
					return
				var hh: float = ShotArc.TILT_H[_tilt_i / per_h]
				var rem := _tilt_i % per_h
				var sx: float = ShotArc.TILTS[rem / ShotArc.TILT_SHAPES.size()]
				var sp2: Array = ShotArc.SHAPES[ShotArc.TILT_SHAPES[rem % ShotArc.TILT_SHAPES.size()]]
				_tilt_i += 1
				var dodge2 := {"h": hh, "p": maxf(1.0, float(sp2[1]) * float(sp2[0])),
					"q": maxf(1.0, float(sp2[1]) * (1.0 - float(sp2[0]))), "sx": sx}
				if ShotArc._check(cx, curve, mask_at, dodge2, exempt, trap_mode, _old_cells, _wall["pen"], _order):
					_finish({"status": "ausgewichen", "dodge": dodge2})

const TILTS: Array = [0.27, -0.27, 0.58, -0.58, 1.0, -1.0]
const TILT_H: Array = [6.0, 10.0, 15.0, 22.0, 32.0, 46.0]
const TILT_SHAPES: Array = [0, 6, 3, 1]

static func _check(cx: Ctx, curve: Callable, mask_at: Callable, dodge: Dictionary, exempt: Array,
		trap_mode: int, old_cells: Dictionary, pen: Dictionary, order: Array) -> bool:
	var n := SAMPLES
	var pos: Array = []
	pos.resize(n + 1)
	var masks: Array = []
	masks.resize(n + 1)
	for i: int in order:
		for k in [maxi(i - 1, 0), i, mini(i + 1, n)]:
			if pos[k] == null:
				pos[k] = curve.call(float(k) / float(n), dodge)
		var dir: Vector2 = (pos[mini(i + 1, n)] as Vector2) - (pos[maxi(i - 1, 0)] as Vector2)
		var m: Dictionary = mask_at.call(float(i) / float(n), dir)
		masks[i] = m
		for e: Array in hazard_intervals(cx, pos[i], m, exempt):
			var k2: int = cx.kind[e[0]]
			if k2 == 2 and (trap_mode == 2 or (trap_mode == 1 and old_cells.has(e[0]))):
				continue
			var ivs: PackedFloat32Array = e[1]
			for j in range(0, ivs.size(), 2):
				if ivs[j] < 0.0 and 0.0 < ivs[j + 1]:
					return false
	for i in n + 1:
		if pos[i] == null:
			pos[i] = curve.call(float(i) / float(n), dodge)
	for i in n + 1:
		if masks[i] == null:
			var dir2: Vector2 = (pos[mini(i + 1, n)] as Vector2) - (pos[maxi(i - 1, 0)] as Vector2)
			masks[i] = mask_at.call(float(i) / float(n), dir2)
	var wall := wall_scan(cx, pos, masks, pen)
	var up: PackedFloat32Array = wall["up"]
	var dn: PackedFloat32Array = wall["dn"]
	for i in n + 1:
		if up[i] < -0.01 or dn[i] < -0.01:
			return false
	return true

## Prüft eine gefundene Beule an der wirklichen Bahn (nur beim Geschoss: dessen Drehung ändert sich mit der Beule).
static func _verify(cx: Ctx, curve: Callable, mask_at: Callable, dodge: Dictionary, exempt: Array,
		trap_mode: int, old_cells: Dictionary, pen: Dictionary) -> bool:
	var n := SAMPLES / 2
	var pos: Array = []
	for i in n + 1:
		pos.append(curve.call(float(i) / float(n), dodge))
	var masks: Array = []
	for i in n + 1:
		var dir: Vector2 = (pos[mini(i + 1, n)] as Vector2) - (pos[maxi(i - 1, 0)] as Vector2)
		masks.append(mask_at.call(float(i) / float(n), dir))
	for i in range(2, n - 1):
		for e: Array in hazard_intervals(cx, pos[i], masks[i], exempt):
			var k: int = cx.kind[e[0]]
			if k == 2 and (trap_mode == 2 or (trap_mode == 1 and old_cells.has(e[0]))):
				continue
			var ivs: PackedFloat32Array = e[1]
			for j in range(0, ivs.size(), 2):
				if ivs[j] < 0.0 and 0.0 < ivs[j + 1]:
					return false
	var wall := wall_scan(cx, pos, masks, pen)
	var up: PackedFloat32Array = wall["up"]
	var dn: PackedFloat32Array = wall["dn"]
	for i in n + 1:
		if up[i] < -0.01 or dn[i] < -0.01:
			return false
	return true

# ---------------------------------------------------------------- Vorwärmen

## Wo das Sprite Inkys im Froschflug sitzt: Ruhelage plus das Einsinken auf dem Frosch (so wie der
## Flug es beim Start sieht; die Masken der Sprungbilder hängen an dieser Lage).
static func jump_pos(rest: Vector2) -> Vector2:
	return rest + Vector2(0, PaperArt.FROG_DROP)

## Die Schritte, mit denen beim Betreten eines Raums alle Masken einmal gebaut werden (Gefahren des
## Raums, Geschoss in allen Richtungen, Inky beim Sprung, links und rechts). Jeder Schritt ist klein;
## der Aufrufer führt einen je Bild aus, damit nichts ruckelt.
static func warm_steps(data: PuzzleLevelData, s: PuzzleState, origin: Vector2, spr: AnimatedSprite2D,
		rest: Vector2 = Vector2(INF, INF)) -> Array:
	var steps: Array = []
	steps.append(func() -> void: context(data, s, origin))
	for k in range(-12, 13, 3):
		steps.append(func() -> void:
			for j in 3:
				ArcMask.shot(Vector2.from_angle(float(k + j) * PI / 12.0)))
	if spr != null:
		var jp := jump_pos(rest if rest.x != INF else spr.position)
		steps.append(func() -> void: ArcMask.figure_frames(spr, &"jump", false, jp))
		steps.append(func() -> void: ArcMask.figure_frames(spr, &"jump", true, jp))
	return steps

# ---------------------------------------------------------------- Aufrufer

## Linke obere Ecke der Zelle (0, 0) im Koordinatensystem der Effekte.
static func origin_of(room: RoomView) -> Vector2:
	return room.cell_center(Vector2i.ZERO) - Vector2(PuzzleGrid.CELL_SIZE, PuzzleGrid.CELL_SIZE) * 0.5

## Wohin der Bogen eines Wurfs führt: auf die Mitte der Zelle, wenn das Echo dort
## im Wasser aufgeht oder weiterfällt, sonst auf ihren Boden.
static func throw_end(origin: Vector2, entry: Vector2i, stop: Vector2i, direct: bool) -> Vector2:
	if stop != entry or direct:
		return center_of(origin, entry)
	return floor_of(origin, entry)

static func center_of(origin: Vector2, c: Vector2i) -> Vector2:
	return origin + (Vector2(c) + Vector2(0.5, 0.5)) * PuzzleGrid.CELL_SIZE

static func floor_of(origin: Vector2, c: Vector2i) -> Vector2:
	return center_of(origin, c) + Vector2(0, PuzzleGrid.CELL_SIZE * 0.34)

static func throw_lift(a: Vector2, entry: Vector2i, player: Vector2i) -> float:
	var dist := float(absi(entry.x - player.x) + absi(entry.y - player.y))
	return PuzzleGrid.CELL_SIZE * (0.3 + 0.12 * dist)

## Plan für den Bogen eines Wurfs oder Rückflugs (Geschoss). `exempt`: Landezelle. Schere und
## Presse darf die alte Bahn streifen, die neue nicht neu.
static func plan_shot(cx: Ctx, a: Vector2, b: Vector2, lift: float, exempt: Array) -> Dictionary:
	return plan(cx, func(u: float, d: Dictionary) -> Vector2:
		return throw_point(a, b, lift, d, u), shot_fig(), true, exempt, 1, true)

## Plan für einen Froschflug entlang `pts` (verkürzt auf `cut`) mit der Gestalt `fig`
## (shot_fig, figure_fig, box_fig). Schere und Presse zählen wie Tödliches.
static func plan_frog(cx: Ctx, fig: Callable, pts: Array, cut: float, exempt: Array,
		rot: bool = false) -> Dictionary:
	var res := plan(cx, func(u: float, d: Dictionary) -> Vector2:
		var dd := d.duplicate()
		dd["cut"] = cut
		return frog_point(pts, u * cut, dd), fig, true, exempt, 0, rot)
	if res["status"] == "ausgewichen":
		(res["dodge"] as Dictionary)["cut"] = cut
	return res

## Die Bahnzelle, in der ein (verkürzter) Flug endet.
static func frog_end_index(cut: float, n: int) -> int:
	return clampi(int(ceil(cut * float(n) - 0.0001)) - 1, 0, maxi(n - 1, 0))
