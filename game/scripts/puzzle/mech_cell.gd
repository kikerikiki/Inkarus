class_name MechCell
extends Node2D

## Darstellung einer Mechanik-Zelle: die Streifen des Grafikpakets (ObjectArt);
## was in keinem Raum verbaut ist (Lichtfalle, Sperrzone, Zahnrad, Magnet,
## Förderband, Tintensauger, Klebestreifen, Redacted), bleibt wie es war.
## refresh(state) zieht zustandsabhängige Optik nach — Regeln stecken
## ausschließlich in PuzzleRules.

var ch := "."
var cell: Vector2i
var cs: float
var ink := Color(0.10, 0.09, 0.08)
var accent := Color(0.16, 0.30, 0.62)
var data: PuzzleLevelData
## Einkleidung der Welt (WorldTheme.look): in Welt 5 ist die Lampe eine
## Papierlaterne (Streifen `laterne` statt `lampe`).
var look := 0
## Welt 2 (Lauf T3, B3): Die Presse wackelt doppelt so stark.
var jolt := 1.0
var _spr: Sprite2D      # L, h
var _art: StripSprite   # Streifen des Grafikpakets
var _extra: StripSprite # l: Lichtkegel, Waage: Kette
var _open := false      # L/z/G: Takt-Phase
var _used := false      # i/V/N: Einmal-Bit
var _near := false      # h: Player angrenzend; N: Inky steht darauf; c: Tinte klebt
var _known := false     # erster refresh: alles steht sofort
var _pan_offset := 0    # </>: -1 oben, 0 home, +1 unten
var _pan_y := 0.0       # gezeichnete Höhe der Schale in Zellen
var _pan_tween: Tween
var _cone := -1         # l: Zellen, die der Lichtkegel gerade erreicht
## Lauf N7 E: Welt der gemalten Elementbilder (RoomView.n7_welt), 0 = alte Streifen.
var n7_welt := 0
var _n7_pan := false    # </>: gemalte Schale; die Kette ist dann ein gezeichneter Strich
var _rope := Vector2.ZERO   # </>: Strich von y (Spitze der Schale) bis y (Decke), in Zellkoordinaten

const DANGER := Color(0.78, 0.22, 0.16)
const GOLD := Color(0.98, 0.80, 0.22)

## Lage im Bild von waage_schale: Oberkante der Schale, auf der man steht.
const PAN_TOP := 115.0 / 144.0
## Lauf N7 E: Oberkante der gemalten Schale (Zeile 86 von 128), auf der man steht.
const PAN_TOP_N7 := 86.0 / 128.0
## Unterkante der Glühbirne im Bild der Lampe.
const BULB := 100.0 / 144.0
## Lauf N8 E: Unterkante des Schirms der gemalten Lampe (Zeile 140 von 192, Zelle ab 32 von 128).
const BULB_N8 := 108.0 / 128.0

const SPRITES := {
	"L": "res://textures/quirks/redlamp.png",
	"h": "res://textures/quirks/REDACTED_Platform.png",
}
const STRIPS := {"z": "presse_ruhe", "c": "kaffeefleck", "j": "zahnluecke", "i": "tintenfass",
	"N": "sticky_note", "R": "rift", "l": "lampe", "<": "waage_schale", ">": "waage_schale"}

func setup(p_ch: String, p_cell: Vector2i, top_left: Vector2,
		p_theme: WorldTheme, p_data: PuzzleLevelData) -> void:
	ch = p_ch
	cell = p_cell
	cs = PuzzleGrid.CELL_SIZE
	position = top_left
	ink = p_theme.wall_ink
	data = p_data
	look = p_theme.look
	jolt = 2.0 if p_theme.wut else 1.0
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
		_extra = StripSprite.make("lichtkegel")
		add_child(_extra)
	elif ch == "<" or ch == ">":
		_extra = StripSprite.make("waage_kette")
		add_child(_extra)
	if STRIPS.has(ch):
		_art = StripSprite.make("laterne" if ch == "l" and look == 4 else str(STRIPS[ch]), Vector2(cs, cs) * 0.5)
		if ch == "<" or ch == ">":
			_n7_pan = N7Stil.hat_element(n7_welt, "waagschale")
			if _n7_pan:
				_art.n7_welt = n7_welt
				_art.set_n7("waagschale")
				_extra.visible = false
		_n8_bilder()
		add_child(_art)
	match ch:
		"R":
			# Der Partner dreht in die Gegenrichtung.
			var partner := data.rift_partner(cell)
			_art.loop(0, partner.x >= 0 and (partner.y < cell.y or (partner.y == cell.y and partner.x < cell.x)))
		"z":
			_open = true
			_press_rest()
		"l":
			_set_cone(_cone_cells(null))
		"<", ">":
			_set_pan(0.0)
	queue_redraw()

## Lauf N8 E: die gemalten Bilder von Tintenfass, Rift, Haftnotiz, Lampe und Presse. Die Streifen
## laufen weiter (Bildnummer, Takt, Rückrufe), gezeichnet wird das eine Bild.
func _n8_bilder() -> void:
	if _art == null or _n7_pan:
		return
	_art.n7_welt = n7_welt
	match ch:
		"i":
			_art.set_n7("tintenfass")
			if N7Stil.hat_element(n7_welt, "tintenfass_leer"):
				_art.n7_wechsel = {1: "tintenfass_leer"}   # Lauf N9 E: eingesammelt (Bild 2): das leere Glas
			else:
				_art.n7_bis = 0          # eingesammelt (Bild 2): wie heute das leere Glas
		"R":
			_art.set_n7("rift")
			_art.n7_spin = TAU / N8_RIFT_UMLAUF
		"N":
			_art.set_n7("sticky_note")
			_art.n7_alpha = {2: 0.6, 3: 0.3}   # sie fällt ab: das Bild blendet in zwei Schritten aus
		"l":
			_art.set_n7("lampe")
		"z":
			_art.set_n7("presse")
			presse_bilder(_art, "presse", n7_welt)

## Eine Umdrehung des Rifts in Sekunden.
const N8_RIFT_UMLAUF := 6.0
## Presse und Siegel mit gemaltem Bild: Das Bild zeigt den Stempel unten (Aufschlag), hängt er oben,
## ist es um so viele Zellen angehoben. Schlüssel "Streifen:Bildnummer".
const PRESSE_OBEN := -0.3
const PRESSE_DY := {
	"presse_ruhe:0": PRESSE_OBEN, "presse_ruhe:1": PRESSE_OBEN, "presse_ruhe:2": PRESSE_OBEN,
	"presse_ruhe:3": PRESSE_OBEN,
	"presse_schlag:0": PRESSE_OBEN, "presse_schlag:1": PRESSE_OBEN, "presse_schlag:2": -0.15,
	"presse_schlag:3": 0.0, "presse_schlag:4": 0.0, "presse_schlag:5": -0.15,
	"siegel_ruhe:0": PRESSE_OBEN, "siegel_ruhe:1": PRESSE_OBEN, "siegel_ruhe:2": PRESSE_OBEN,
	"siegel_ruhe:3": PRESSE_OBEN,
	"siegel_schlag:0": PRESSE_OBEN, "siegel_schlag:1": PRESSE_OBEN, "siegel_schlag:2": -0.15,
	"siegel_schlag:3": 0.0, "siegel_schlag:4": 0.0, "siegel_schlag:5": -0.15,
}

## Lauf N9 E: Presse und Siegel mit den zwei Bildern `presse` (unten) und `presse_oben`. Beide bleiben
## in der Zelle. Hängt der Stempel (Ruhe, Schlag Bild 0 bis 2, hochfahren Bild 5), zeigt es
## `presse_oben`, auf dem Weg nach unten und nach oben (Bild 2 und 5) um `PRESSE_WEG` Zellen
## abgesenkt; beim Aufschlag (Bild 3 und 4) `presse`. Gibt es `presse_oben` in der Welt nicht, bleibt
## das Anheben aus N8.
const PRESSE_WEG := 0.2

static func presse_bilder(art: StripSprite, name: String, welt: int) -> void:
	if not N7Stil.hat_element(welt, "presse_oben"):
		art.n7_dy = PRESSE_DY
		return
	var k := "presse" if name == "presse" else "siegel"
	var w := {}
	for i in 4:
		w["%s_ruhe:%d" % [k, i]] = "presse_oben"
	for i: int in [0, 1, 2, 5]:
		w["%s_schlag:%d" % [k, i]] = "presse_oben"
	art.n7_wechsel = w
	art.n7_dy = {"%s_schlag:2" % k: PRESSE_WEG, "%s_schlag:5" % k: PRESSE_WEG}

## Offene Presse: hängt oben und zittert. Im geraden Takt steht immer der
## Schlag bevor (die nächste Aktion), also zittert sie hier stets stark.
func _press_rest() -> void:
	_art.swap("presse_ruhe")
	_art.shake = 1.2 * jolt
	_art.loop(ObjectArt.start_of("presse_ruhe", cell), false, 2.0)

## Der Schlag im ungeraden Takt: Bild 2 bis 5 des Streifens, Bild 4 ist der
## Aufschlag. Der Stempel BLEIBT unten, solange der Takt ungerade ist — die
## Zelle ist dann fest, man steht darauf und läuft nicht hinein. Bild 6
## (hochfahren) gehört zur nächsten Aktion.
func _press_strike(under: bool) -> void:
	_art.shake = 0.0
	_art.swap("presse_schlag")
	_art.once(PackedInt32Array([2, 3, 4] if under else [1, 2, 3, 4]))

func _refresh_press(s: PuzzleState, snap: bool) -> void:
	var open_now := s.tick % 2 == 0
	if open_now == _open and not snap:
		return
	_open = open_now
	queue_redraw()
	if snap:
		if open_now:
			_press_rest()
		else:
			_art.shake = 0.0
			_art.swap("presse_schlag")
			_art.still(4)
	elif open_now:
		_art.once(PackedInt32Array([5]), _press_rest)
	else:
		_press_strike(s.player == cell)
		RoomView.cue_from(self, "press")
		EmberArt.press_struck(self)

## Lauf E: Der Lichtkegel aus drei Bildern, eine Zelle je Bild: "oben" direkt
## unter der Lampe, "unten" (mit Lichtfleck am Boden) in der letzten
## beleuchteten Zelle, dazwischen die kachelbare Mitte. Eine Zelle: nur unten.
## Normal überblendet; er liegt hinter Inky, Echos und Objekten. Das erste
## Bild beginnt direkt unter dem Schirm (BULB) und ist bis zum Boden seiner
## Zelle gestreckt, sonst klaffte unter der Lampe eine Lücke.
func _set_cone(depth: int) -> void:
	_cone = depth
	var parts: Array = []
	for i in depth:
		var part := 2 if i == depth - 1 else (0 if i == 0 else 1)
		var r := Rect2(0, cs * float(i + 1), cs, cs)
		if i == 0:
			var bulb := BULB_N8 if N7Stil.hat_element(n7_welt, "lampe") else BULB
			r = Rect2(0, cs * bulb, cs, cs * (2.0 - bulb))
		parts.append([r, ObjectArt.FULL, part])
	_extra.set_parts(parts)
	queue_redraw()

## Schale auf Höhe `y` (in Zellen, relativ zur Ruhelage): Ihre Oberkante ist
## die Oberkante der Schalenzelle. Darüber die Kette bis zum ersten Festen.
func _set_pan(y: float) -> void:
	_pan_y = y
	var top := y * cs - PAN_TOP * cs + 1.0
	_art.parts = [[Rect2(-cs * 0.5, top - cs * 0.5, cs, cs), ObjectArt.FULL]]
	var up := cell + Vector2i.UP
	while data.in_bounds(up) and not ("#DFNpjh" as String).contains(data.at(up)):
		up += Vector2i.UP
	var ceiling := float(up.y + 1 - cell.y) * cs
	if _n7_pan:
		# das gemalte Bild so setzen, dass die Oberkante der Schale auf Zellhöhe y liegt; von der
		# Spitze der Aufhängung geht ein Seil bis zur Decke
		var k := cs / N7Stil.ELEMENT_ZELLE
		var img_top := y * cs + 1.0 - (32.0 + PAN_TOP_N7 * N7Stil.ELEMENT_ZELLE) * k
		var side := N7Stil.ELEMENT_BILD * k
		_art.n7_parts = [[Rect2(-side * 0.5, img_top - cs * 0.5, side, side), ObjectArt.FULL]]
		_rope = Vector2(img_top + 32.0 * k + 1.0, ceiling)
		_art.queue_redraw()
		queue_redraw()
		return
	_art.queue_redraw()
	var parts: Array = []
	var yy := top + 1.0
	while yy > ceiling + 0.5:
		var h := minf(cs, yy - ceiling)
		parts.append([Rect2(0, yy - h, cs, h), Rect2(0, 1.0 - h / cs, 1, h / cs)])
		yy -= h
	_extra.set_parts(parts)

## Höhe der gezeichneten Schale in Zellen (Tests, Bilder).
func pan_y() -> float:
	return _pan_y

## Zustandsabhängige Optik nachziehen. `snap`: ohne Animation (Undo, Neustart).
func refresh(s: PuzzleState, snap: bool = false) -> void:
	snap = snap or not _known
	_known = true
	var changed := false
	match ch:
		"z":
			_refresh_press(s, snap)
		"L":
			var open_now := s.tick % 2 == 0
			changed = open_now != _open
			_open = open_now
		"G":
			var gopen := PuzzleRules.gear_open(data, s, cell)
			changed = gopen != _open
			_open = gopen
		"i":
			_art.still(1 if s.used.has(PuzzleState.used_key(cell, "i")) else 0)
		"V":
			var u2 := s.used.has(PuzzleState.used_key(cell, "V"))
			changed = u2 != _used
			_used = u2
		"N":
			_refresh_note(s, snap)
		"c":
			var stuck := s.statues.has(cell) or s.wet.has(cell)
			if stuck and not _near and not snap:
				_art.swap("kaffeefleck_klebt")
				_art.once(PackedInt32Array([0, 1, 2, 3]), _coffee_rest)
			elif not stuck or snap:
				_coffee_rest()
			_near = stuck
		"j":
			var f := s.used.has(PuzzleState.used_key(cell, "j"))
			_art.still(1 if f else 0)   # 0: zu, ein Zahn fehlt; 1: offen, begehbar
		"h":
			var near := PuzzleRules.manhattan(s.player, cell) <= 1
			changed = near != _near
			_near = near
		"l":
			var depth := _cone_cells(s)
			if depth != _cone:
				_set_cone(depth)
		"<", ">":
			var pans := PuzzleRules.scale_pans(data, s)
			if not pans.is_empty():
				var pan: Vector2i = pans[0] if ch == "<" else pans[1]
				var home := data.scale_l if ch == "<" else data.scale_r
				var off := pan.y - home.y
				if off != _pan_offset or snap:
					_pan_offset = off
					if _pan_tween != null:
						_pan_tween.kill()
					if snap:
						_set_pan(float(off))
					else:
						if ch == "<":
							RoomView.cue_from(self, "plate")   # Waage: einmal für beide Schalen
						_pan_tween = create_tween()
						_pan_tween.tween_method(_set_pan, _pan_y, float(off), LevelAnimator.SCALE_TIME) \
							.set_trans(ScaleMotion.trans()).set_ease(ScaleMotion.ease_type())
		_:
			pass
	if changed:
		queue_redraw()

func _coffee_rest() -> void:
	_art.swap("kaffeefleck")
	_art.still(0)

## Zettel: Bild 2, sobald Inky darauf steht; fällt ab, wenn er weitergeht.
func _refresh_note(s: PuzzleState, snap: bool) -> void:
	var gone := s.used.has(PuzzleState.used_key(cell, "gone"))
	if gone != _used or snap:
		_used = gone
		if gone and not snap:
			_art.once(PackedInt32Array([2, 2, 3, 3]), _art.hide)
		else:
			_art.visible = not gone
	if not gone:
		_art.show()
		_art.still(1 if s.player == cell + Vector2i.UP else 0)

## Lauf N8 E: 2-px-Kontur (N7Stil.KONTUR) um die gezeichneten Flächen von Sperrzone und
## Klebestreifen, in `dunkel` der Welt, die der Raum zeigt.
## Wurde die Kontur gezeichnet (Tests)?
var kontur_gezeichnet := false

func _kontur_rahmen(r: Rect2, name: String) -> void:
	if n7_welt > 0 and N7Stil.kontur_an(name):
		kontur_gezeichnet = true
		draw_rect(r, N7Stil.dunkel(n7_welt), false, N7Stil.px(N7Stil.KONTUR_PX))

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
			# Offen heißt nicht frei: Unter dem Stempel ist die Zelle rot
			# schraffiert, zwei Pfeile zeigen nach unten (Runde 6: nicht
			# drunter, der nächste Schritt hinein zerdrückt).
			if _open:
				var zone := Rect2(9, cs * 0.45, cs - 18, cs * 0.53)
				draw_rect(zone, Color(DANGER, 0.16))
				var step := cs * 0.16
				var k := -zone.size.y
				while k < zone.size.x:
					var a := Vector2(zone.position.x + maxf(k, 0.0), zone.position.y + maxf(-k, 0.0))
					var e := minf(zone.size.x - maxf(k, 0.0), zone.size.y - maxf(-k, 0.0))
					draw_line(a, a + Vector2(e, e), Color(DANGER, 0.45), 2.0, true)
					k += step
				for i in 2:
					var y0 := zone.position.y + zone.size.y * (0.2 + 0.34 * float(i))
					draw_polyline(PackedVector2Array([Vector2(cs * 0.34, y0),
						Vector2(cs * 0.5, y0 + cs * 0.13), Vector2(cs * 0.66, y0)]),
						DANGER, 4.5, true)
		"<", ">":
			if _n7_pan and _rope.x > _rope.y:
				draw_line(Vector2(cs * 0.5, _rope.x), Vector2(cs * 0.5, _rope.y),
					Color(N7Stil.dunkel(n7_welt), 0.9), 1.8, true)
		"G":
			# Zahnrad: Kreis mit Zähnen; zu = Zähne im Weg (voll), offen = blass
			var alpha := 0.35 if _open else 0.95
			draw_arc(center, cs * 0.32, 0, TAU, 18, Color(ink, alpha), 3.0, true)
			for i in 8:
				var ang := TAU * float(i) / 8.0
				var a := center + Vector2.from_angle(ang) * cs * 0.32
				var b := center + Vector2.from_angle(ang) * cs * 0.44
				draw_line(a, b, Color(ink, alpha), 3.0, true)
		"V":
			# Tintensauger: Trichter, der nach dem Bezahlen voll ist
			draw_colored_polygon(PackedVector2Array([
				Vector2(cs * 0.2, cs * 0.25), Vector2(cs * 0.8, cs * 0.25),
				Vector2(cs * 0.5, cs * 0.75),
			]), Color(ink, 0.85 if _used else 0.35))
			draw_line(Vector2(cs * 0.5, cs * 0.7), Vector2(cs * 0.5, cs * 0.92), ink, 3.0, true)
		"h":
			if _spr != null:
				_spr.modulate = Color(1, 1, 1, 1.0 if _near else 0.0)
		"f":
			# Sperrzone: rote Diagonal-Schraffur
			var step := 9.0
			var k := -cs
			while k < cs:
				draw_line(Vector2(maxf(0, k), maxf(0, -k)),
					Vector2(minf(cs, k + cs), minf(cs, cs - k)),
					Color(0.8, 0.2, 0.15, 0.4), 2.0, true)
				k += step
			_kontur_rahmen(Rect2(1, 1, cs - 2, cs - 2), "sperrzone")
		"t":
			# Klebestreifen: gelbes Band am Zellboden
			draw_rect(Rect2(1, cs - 12, cs - 2, 10), Color(0.62, 0.70, 0.78, 0.7))
			draw_line(Vector2(1, cs - 12), Vector2(cs - 1, cs - 12), Color(ink, 0.5), 1.5, true)
			_kontur_rahmen(Rect2(1, cs - 12, cs - 2, 10), "klebestreifen")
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
		# "l": Lauf E, der Lichtkegel (Streifen) ersetzt den goldenen Grund.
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
