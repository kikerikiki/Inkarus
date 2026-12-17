class_name StripSprite
extends Node2D

## Ein Streifen aus ObjectArt als Node: steht, läuft als Schleife oder spielt
## einmal eine Bildfolge. Die Zeit kommt vom StripPlayer des Raums; gezeichnet
## wird nur, wenn sich das Bild ändert. Reine Darstellung, nichts wartet.

## Was gezeichnet wird: [Zielrechteck, Ausschnitt 0..1], relativ zum Node;
## optional als drittes ein festes Bild für diesen Teil (sonst `frame`).
var parts: Array = []
var strip := ""
var frame := 0
## Zittern in px (nur Schleifen, nicht bei "Bewegung reduzieren").
var shake := 0.0

var _mode := 0          # 0 steht, 1 Schleife, 2 einmal
var _start := 0
var _dir := 1
var _speed := 1.0
var _beat := 0
var _seq := PackedInt32Array()
var _t := 0.0
var _then := Callable()
var _player: StripPlayer

## Lauf N7, Strang E: das gemalte Bild an Stelle des Streifens. `n7` ist der Name in
## textures/n7/elemente/welt<n>/ ("" = alter Streifen, auch wenn es für die Welt des Raums kein
## Bild gibt). Der Streifen läuft unverändert weiter (Bildnummer, Takt, `once`-Rückrufe), nur
## gezeichnet wird das eine Bild: Es ist 192 x 192, die Zelle sein mittleres Feld 128 x 128.
var n7 := ""
## 0 = Welt des Raums, in dem der Node steht.
var n7_welt := 0
## Das gemalte Bild gilt nur bis zu dieser Bildnummer des Streifens (Seidenpapier: Bild 0, danach
## der alte Riss).
var n7_bis := 99
## Bildnummer -> Stauchung in x (Schere, zugeschnappt).
var n7_stauchung: Dictionary = {}
## Versatz in px und Abdunkelung (0..1) beim letzten Bild des Streifens, dazwischen anteilig
## (Platte, gedrückt).
var n7_versatz := Vector2.ZERO
var n7_dunkel := 0.0
## Eigene Ziele [Rect2 um den Node, Ausschnitt 0..1] statt der Zelle (Waagschale).
var n7_parts: Array = []
## Lauf N8, Strang E: Bildnummer -> Name eines anderen Bildes der Welt (Schere zu, Seidenpapier
## gerissen). Bildnummer -> Deckkraft (Haftnotiz fällt). "Streifen:Bildnummer" -> Versatz in
## Zellen nach unten (Presse hängt oben). Drehung in rad/s, solange `n7` gilt (Rift; nicht bei
## „Bewegung reduzieren“, dann steht das Bild). `n7_wisch`: Das Bild erscheint von links her, so
## weit wie der Streifen fortgeschritten ist (Glut frisst). `n7_unter`: Das alte Bild des Streifens
## wird über das gemalte gelegt (Sand, der fest geworden ist).
var n7_wechsel: Dictionary = {}
var n7_alpha: Dictionary = {}
var n7_dy: Dictionary = {}
var n7_spin := 0.0
var n7_wisch := false
var n7_unter := false
var _n7_world := 0
var _n7_checked := false
var _n7_tex: Texture2D

static func make(p_strip: String, at: Vector2 = Vector2.ZERO, p_frame: int = 0) -> StripSprite:
	var s := StripSprite.new()
	s.strip = p_strip
	s.frame = p_frame
	s.position = at
	var cs := PuzzleGrid.CELL_SIZE
	s.parts = [[Rect2(-cs * 0.5, -cs * 0.5, cs, cs), ObjectArt.FULL]]
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return s

func _enter_tree() -> void:
	var n := get_parent()
	while n != null and not (n is RoomView):
		n = n.get_parent()
	if n != null:
		_player = (n as RoomView).strip_player
		_player.add(self)
		_n7_world = (n as RoomView).n7_welt
		_n7_checked = false
		if N7Stil.kontur_an(strip) and material == null and _n7_world > 0:
			material = N7Stil.kontur_material(_n7_world)

## Nimmt ab jetzt das gemalte Bild `name`, wenn es die Welt des Raums gibt.
func set_n7(name: String) -> void:
	n7 = name
	_n7_checked = false
	queue_redraw()

## Name des gemalten Bildes, das beim jetzigen Bild des Streifens gezeichnet wird, "" = der alte
## Streifen (Tests).
func n7_name_jetzt() -> String:
	if n7_tex() == null or frame > n7_bis:
		return ""
	return n7_wechsel_name()

## Lauf N9 E: Name des Bildes beim jetzigen Bild. Ein Eintrag "Streifen:Bildnummer" gilt vor
## dem für die bloße Bildnummer.
func n7_wechsel_name() -> String:
	var key := "%s:%d" % [strip, frame]
	if n7_wechsel.has(key):
		return str(n7_wechsel[key])
	return str(n7_wechsel.get(frame, n7))

## Das gemalte Bild, null = der alte Streifen.
func n7_tex() -> Texture2D:
	if not _n7_checked:
		_n7_checked = true
		var w := n7_welt if n7_welt > 0 else _n7_world
		_n7_tex = N7Stil.element_tex(w, n7) if n7 != "" and w > 0 else null
	return _n7_tex

## Ändert sich das Bild nur mit der Bildnummer des Streifens?
func _n7_fest() -> bool:
	return n7_tex() != null and n7_bis >= 99 and n7_stauchung.is_empty() and n7_dark_free() \
		and n7_wechsel.is_empty() and n7_alpha.is_empty() and n7_dy.is_empty() and not n7_wisch \
		and not n7_unter

func n7_dark_free() -> bool:
	return n7_dunkel <= 0.0 and n7_versatz == Vector2.ZERO

func _exit_tree() -> void:
	if _player != null:
		_player.remove(self)
		_player = null

func set_parts(p: Array) -> void:
	parts = p
	queue_redraw()

func still(p_frame: int) -> void:
	_mode = 0
	_set_frame(p_frame)

func loop(start: int = 0, backwards: bool = false, speed: float = 1.0) -> void:
	_mode = 1
	_start = start
	_dir = -1 if backwards else 1
	_speed = speed

## Anderer Streifen im selben Node.
func swap(p_strip: String) -> void:
	if strip != p_strip:
		strip = p_strip
		queue_redraw()

## Spielt die Bilder `seq` einmal und bleibt auf dem letzten stehen.
func once(seq: PackedInt32Array, then: Callable = Callable(), speed: float = 1.0) -> void:
	_mode = 2
	_seq = seq
	_speed = speed
	_t = 0.0
	_then = then
	_set_frame(seq[0])

func is_playing_once() -> bool:
	return _mode == 2

func tick(delta: float, clock: float, reduced: bool, on_screen: bool) -> void:
	if n7_spin != 0.0 and n7_tex() != null:
		rotation = 0.0 if reduced else fposmod(clock * n7_spin * float(_dir), TAU)
	if _mode == 1:
		if reduced:
			_beat = 0
			_set_frame(0)
		elif on_screen:
			var b := int(clock * ObjectArt.fps(strip) * _speed)
			if b != _beat:
				_beat = b
				if shake > 0.0:
					queue_redraw()
			_set_frame(posmod((_start + b) * _dir, ObjectArt.frames(strip)))
	elif _mode == 2:
		_t += delta * ObjectArt.fps(strip) * _speed
		var i := int(_t)
		if i < _seq.size():
			_set_frame(_seq[i])
		else:
			_mode = 0
			_set_frame(_seq[_seq.size() - 1])
			var cb := _then
			_then = Callable()
			if cb.is_valid():
				cb.call()

func _set_frame(f: int) -> void:
	if f != frame:
		frame = f
		if not _n7_fest():
			queue_redraw()

func _draw() -> void:
	var off := Vector2.ZERO
	if shake > 0.0 and _mode == 1 and not ObjectArt.reduced():
		off.x = shake if _beat % 2 == 0 else -shake
	var tex := n7_tex()
	if tex != null and frame <= n7_bis:
		_draw_n7(tex, off)
		if not n7_unter:
			return
	_draw_alt(off)

func _draw_alt(off: Vector2) -> void:
	for p: Array in parts:
		var r: Rect2 = p[0]
		r.position += off
		ObjectArt.draw(self, strip, int(p[2]) if p.size() > 2 else frame, r, p[1])

## Anteil des Wegs durch den Streifen (0 = erstes, 1 = letztes Bild).
func n7_anteil() -> float:
	var last := ObjectArt.frames(strip) - 1
	return clampf(float(frame) / float(last), 0.0, 1.0) if last > 0 else 0.0

## Versatz des gemalten Bilds jetzt, in px (Platte gedrückt).
func n7_versatz_jetzt() -> Vector2:
	return n7_versatz * n7_anteil()

## Abdunkelung des gemalten Bilds jetzt, 0..1.
func n7_dunkel_jetzt() -> float:
	return n7_dunkel * n7_anteil()

## Stauchung in x jetzt (Schere, zugeschnappt).
func n7_xscale() -> float:
	return float(n7_stauchung.get(frame, 1.0))

## Das Rechteck des gemalten Bilds um den Node (ohne Versatz): 192 x 192 Bildpunkte, das mittlere
## Feld 128 x 128 füllt genau eine Zelle.
static func n7_rect() -> Rect2:
	var side := PuzzleGrid.CELL_SIZE * N7Stil.ELEMENT_BILD / N7Stil.ELEMENT_ZELLE
	return Rect2(-side * 0.5, -side * 0.5, side, side)

func _draw_n7(tex: Texture2D, off: Vector2) -> void:
	var mod := Color.WHITE.darkened(n7_dunkel_jetzt())
	mod.a *= float(n7_alpha.get(frame, 1.0))
	var wname := n7_wechsel_name()
	if wname != n7:
		var w := n7_welt if n7_welt > 0 else _n7_world
		var other := N7Stil.element_tex(w, wname)
		if other != null:
			tex = other
	off += n7_versatz_jetzt()
	off.y += float(n7_dy.get("%s:%d" % [strip, frame], 0.0)) * PuzzleGrid.CELL_SIZE
	var sx := n7_xscale()
	var ps: Array = n7_parts if not n7_parts.is_empty() else [[n7_rect(), ObjectArt.FULL]]
	for p: Array in ps:
		var r: Rect2 = p[0]
		var src: Rect2 = p[1]
		if sx != 1.0:
			var mid := r.position.x + r.size.x * 0.5
			r.position.x = mid - r.size.x * 0.5 * sx
			r.size.x *= sx
		r.position += off
		var tw := float(tex.get_width())
		var th := float(tex.get_height())
		if n7_wisch:
			# von links her: das Bild ab der linken Zellkante bis zum Anteil des Streifens
			var last := maxi(ObjectArt.frames(strip) - 1, 1)
			var f := clampf(float(frame + 1) / float(last + 1), 0.0, 1.0)
			var cut := (32.0 + N7Stil.ELEMENT_ZELLE * f) / N7Stil.ELEMENT_BILD if f < 1.0 else 1.0
			src = Rect2(src.position.x, src.position.y, src.size.x * cut, src.size.y)
			r.size.x *= cut
		draw_texture_rect_region(tex, r, Rect2(tw * src.position.x, th * src.position.y,
			tw * src.size.x, th * src.size.y), mod)
