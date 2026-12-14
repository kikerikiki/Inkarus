extends RefCounted

## Lauf T8: Unabhängige Messung der Ausweichbahnen für Scan, Test und Diagnose. Eigene Rechnung,
## nicht die des Planers (ShotArc): Je Probe die Überlappung der sichtbaren Pixel (Masken, ArcMask)
## mit jeder Gefahrenzelle (größte senkrechte Überlappung einer Spalte, px) und die Wandtiefe je
## Wandzelle (kleinere der Überlappungen breit/hoch). Eine Überlappung unter TOUCH gilt als
## Rasterrauschen der 3 px breiten Spalten, nicht als Berührung.
## Geladen wird per load(), weil ArcMask und ShotArc Autoloads brauchen.

const CS := 72.0
const TOUCH := 1.0
const FINE := 400

## Eine Probe: Maske `m` an Position `p`. Trägt in `hz` und `wall` ein (Zelle -> Tiefe).
static func at(cx: RefCounted, m: Dictionary, p: Vector2, exempt: Array, hz: Dictionary, wall: Dictionary,
		walls_only: bool, step: float) -> void:
	var top: PackedFloat32Array = m["top"]
	var bot: PackedFloat32Array = m["bot"]
	var n: int = m["n"]
	var x0: float = p.x + float(m["x0"])
	var bx0: float = x0 - float(cx.origin.x)
	var c0 := Vector2i(floori(bx0 / CS), floori((p.y - 140.0 - float(cx.origin.y)) / CS))
	var c1 := Vector2i(floori((bx0 + float(n) * step) / CS), floori((p.y + 140.0 - float(cx.origin.y)) / CS))
	for cy in range(c0.y, c1.y + 1):
		for cxx in range(c0.x, c1.x + 1):
			var cell := Vector2i(cxx, cy)
			var ox: float = float(cx.origin.x) + float(cxx) * CS
			var oy: float = float(cx.origin.y) + float(cy) * CS
			if cx.danger.has(cell):
				if walls_only or exempt.has(cell):
					continue
				var hm: Dictionary = cx.danger[cell]
				var ht: PackedFloat32Array = hm["top"]
				var hb: PackedFloat32Array = hm["bot"]
				var hn: int = hm["n"]
				var best := 0.0
				for k in n:
					if top[k] == INF:
						continue
					var xc := x0 + (float(k) + 0.5) * step - ox
					var j0 := int(floor(xc / step))
					for jj in [j0 - 1, j0, j0 + 1]:
						if jj < 0 or jj >= hn or ht[jj] == INF:
							continue
						if absf((float(jj) + 0.5) * step - xc) > step:
							continue
						var ov := minf(p.y + bot[k], oy + hb[jj]) - maxf(p.y + top[k], oy + ht[jj])
						best = maxf(best, ov)
				if best > TOUCH:
					hz[cell] = maxf(float(hz.get(cell, 0.0)), best)
			elif cx.blocked(cell):
				var cnt := 0
				var wt := INF
				var wb := -INF
				for k in n:
					if top[k] == INF:
						continue
					var xc2 := x0 + (float(k) + 0.5) * step - ox
					if xc2 < 0.0 or xc2 >= CS:
						continue
					cnt += 1
					wt = minf(wt, p.y + top[k])
					wb = maxf(wb, p.y + bot[k])
				if cnt == 0:
					continue
				var wy := minf(wb, oy + CS) - maxf(wt, oy)
				if wy > 0.0:
					wall[cell] = maxf(float(wall.get(cell, 0.0)), minf(float(cnt) * step, wy))

## Eine ganze Bahn: `pos` Callable(u) -> Vector2, `fig` Callable(u, Richtung) -> Maske. Die ersten
## und letzten 3 % der Bahn zählen bei der Gefahr nicht (dort lässt sich nichts verschieben).
static func path(cx: RefCounted, fig: Callable, pos: Callable, exempt: Array, step: float,
		walls_only: bool = false, n: int = FINE) -> Dictionary:
	var hz: Dictionary = {}
	var wall: Dictionary = {}
	for i in n + 1:
		var u := float(i) / float(n)
		var p: Vector2 = pos.call(u)
		var dir: Vector2 = (pos.call(minf(u + 0.005, 1.0)) as Vector2) - (pos.call(maxf(u - 0.005, 0.0)) as Vector2)
		var m: Dictionary = fig.call(u, dir)
		var h2: Dictionary = {}
		at(cx, m, p, exempt, h2 if u >= 0.03 and u <= 0.97 else {}, wall, walls_only, step)
		for c: Vector2i in h2:
			hz[c] = maxf(float(hz.get(c, 0.0)), float(h2[c]))
	return {"hz": hz, "wall": wall}
