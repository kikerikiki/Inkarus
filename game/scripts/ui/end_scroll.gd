class_name EndScroll
extends CanvasLayer

## Das Ende des Spiels (Lauf T5, 4.3), nach dem letzten Raum. Kein Ende-Bildschirm:
##   1. Das Bild „Neuer Morgen“, wie der Spieler es gemalt hat (Lauf S2, B1): nur die
##      Stücke der geschafften Räume (Lauf R1, Teil C; höchstens 41), die Lichter der
##      eingesammelten Tränen über Farbe (`PictureSheet.lights_for`). Wo ein Raum
##      fehlt, bleibt die Bleistift-Vorzeichnung stehen. Langsam von unten nach oben
##      gezeigt. Der Abspann (credits.txt) läuft dabei über dem Bild.
##   2. Dann ein leeres Blatt, darauf der erste Strich (`erster_strich`, zwölf
##      Bilder, einmal gespielt, bleibt stehen).
##   3. Zurück: `finished` (das Spiel geht zur Weltkarte).
## Ein Tipp geht zum nächsten Abschnitt (nach einer kurzen Schonfrist).
## Der Ton läuft weiter (die Musik gehört dem Autoload `Music`); `credits` und
## `brush_end` sind Slots ohne Datei. Mit „Bewegung reduzieren“ fährt nichts:
## Das Bild steht in drei Ausschnitten (unten, Mitte, oben), blendet zwischen
## ihnen, und der Strich steht schon fertig da.
## Reine Darstellung.

signal finished

const CREDITS := "res://data/credits.txt"
## Lauf N3: englischer Abspann (Platzhalter, bis Kiki schreibt); fehlt er, gilt der deutsche.
const CREDITS_EN := "res://data/credits_en.json"
const STROKE := "res://textures/ende/erster_strich.png"
const STROKE_META := Vector2(1200, 360)
const STROKE_FRAMES := 12
const STROKE_FPS := 14.0
const FADE := 1.0
const PAN_SECONDS := 32.0
const BLANK_HOLD := 3.0
const STROKE_HOLD := 4.0
const STILL_HOLD := 3.5
const GRACE := 1.2
const INK := Color(0.10, 0.09, 0.08)

## Tests laufen schneller.
static var speed := 1.0

enum Phase { FADE_IN, PICTURE, TO_BLANK, STROKE, FADE_OUT, DONE }

var phase := Phase.FADE_IN
var clock := 0.0           # Sekunden im Abschnitt (mal `speed`)
var total := 0.0
var view := Vector2(720, 1280)
var root_ctl: Control
var paper: ColorRect
var clip: Control
var sheet: PictureSheet
var credits: Label
var blank: ColorRect
var first_stroke: FirstStroke
var veil: ColorRect
## Das Bild hat gesehen: unten (0), Mitte (1), oben (2) bei „Bewegung reduzieren“.
var stop := 0
var _shown_stop := -1
var reduced := false
## Für Tests: gezeigte Bildlage 0 (unten) bis 1 (oben).
var pan_t := 0.0
var credits_text := ""

func _init() -> void:
	layer = 40
	name = "EndScroll"

func start(p_view: Vector2) -> void:
	view = p_view
	reduced = ObjectArt.reduced()
	root_ctl = Control.new()
	root_ctl.name = "Root"
	root_ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctl.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root_ctl)
	paper = ColorRect.new()
	paper.color = PictureSheet.PAPER
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctl.add_child(paper)
	# das Bild
	clip = Control.new()
	clip.name = "Bild"
	clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctl.add_child(clip)
	sheet = PictureSheet.new()
	sheet.name = "Blatt"
	# Das Ende zeigt, was gemalt ist: die Stücke der geschafften Räume und die Lichter
	# der Tränen (dieselbe Regel wie in der Levelauswahl, PictureSheet.piece_set und
	# light_set). Der Bonus, den der Spieler nicht gespielt hat, bleibt Vorzeichnung.
	# Das Ende hat die Stücke gezeigt, die da sind: Die Levelauswahl malt sie danach
	# nicht noch einmal ein (nur diese; nichts Ungezeigtes gilt als eingemalt).
	GameState.mark_painted(sheet.piece_set())
	clip.add_child(sheet)
	sheet.setup(view.x)
	sheet.load_all_now()
	_set_pan(0.0)
	# der Abspann über dem Bild
	credits_text = FileAccess.get_file_as_string(CREDITS) if FileAccess.file_exists(CREDITS) else ""
	if not Lang.is_german() and FileAccess.file_exists(CREDITS_EN):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CREDITS_EN))
		if typeof(parsed) == TYPE_DICTIONARY and str((parsed as Dictionary).get("text", "")) != "":
			credits_text = str((parsed as Dictionary)["text"])
	credits = Label.new()
	credits.name = "Abspann"
	credits.text = credits_text
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credits.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credits.custom_minimum_size = Vector2(view.x - 120.0, 0.0)
	credits.size = Vector2(view.x - 120.0, 10.0)
	credits.add_theme_font_size_override("font_size", 34)
	credits.add_theme_color_override("font_color", INK)
	credits.add_theme_color_override("font_outline_color", Color(PictureSheet.PAPER, 0.95))
	credits.add_theme_constant_override("outline_size", 10)
	credits.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctl.add_child(credits)
	# das leere Blatt
	blank = ColorRect.new()
	blank.name = "LeeresBlatt"
	blank.color = PictureSheet.PAPER
	blank.set_anchors_preset(Control.PRESET_FULL_RECT)
	blank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blank.modulate.a = 0.0
	root_ctl.add_child(blank)
	first_stroke = FirstStroke.new()
	first_stroke.name = "ErsterStrich"
	first_stroke.view = view
	first_stroke.reduced = reduced
	blank.add_child(first_stroke)
	# Schleier für Ein- und Ausblenden
	veil = ColorRect.new()
	veil.color = PictureSheet.PAPER
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.modulate.a = 1.0
	root_ctl.add_child(veil)
	_place_credits(0.0)
	SoundBank.play("credits")
	root_ctl.gui_input.connect(_on_input)
	set_process(true)

# ---------------------------------------------------------------- Bild

## Lage 0 = unten (Start), 1 = oben.
func _set_pan(t: float) -> void:
	pan_t = clampf(t, 0.0, 1.0)
	var span := maxf(sheet.height() - view.y, 0.0)
	sheet.position = Vector2(0.0, -span * (1.0 - pan_t))

## Der Abspann rollt von unten nach oben über den Schirm (`t` 0 bis 1). Bei
## „Bewegung reduzieren“ steht er in der Mitte (Aufruf nur mit t = 0,5).
func _place_credits(t: float) -> void:
	var h := maxf(credits.get_minimum_size().y, 40.0)
	credits.size = Vector2(view.x - 120.0, h)
	credits.position = Vector2(60.0, lerpf(view.y, -h, t))

func _on_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventMouseButton and event.pressed)
	if pressed and total > GRACE * 2.0:
		advance()

## Zum nächsten Abschnitt (Tipp, Tests).
func advance() -> void:
	match phase:
		Phase.FADE_IN, Phase.PICTURE:
			_enter(Phase.TO_BLANK)
		Phase.TO_BLANK:
			_enter(Phase.STROKE)
		Phase.STROKE:
			_enter(Phase.FADE_OUT)

func _enter(p: Phase) -> void:
	phase = p
	clock = 0.0
	if p == Phase.STROKE:
		blank.modulate.a = 1.0
		first_stroke.play()

func _process(delta: float) -> void:
	var d := delta * speed
	clock += d
	total += d
	match phase:
		Phase.FADE_IN:
			veil.modulate.a = 1.0 - clampf(clock / FADE, 0.0, 1.0)
			if clock >= FADE:
				_enter(Phase.PICTURE)
		Phase.PICTURE:
			if reduced:
				_still_picture()
			else:
				var t := clock / PAN_SECONDS
				_set_pan(t)
				_place_credits(t)
				if t >= 1.0:
					_enter(Phase.TO_BLANK)
		Phase.TO_BLANK:
			blank.modulate.a = clampf(clock / FADE, 0.0, 1.0)
			credits.modulate.a = 1.0 - blank.modulate.a
			if clock >= FADE:
				_enter(Phase.STROKE)
		Phase.STROKE:
			first_stroke.tick(d)
			if first_stroke.finished_once and clock >= first_stroke.duration() + STROKE_HOLD:
				_enter(Phase.FADE_OUT)
		Phase.FADE_OUT:
			veil.modulate.a = clampf(clock / FADE, 0.0, 1.0)
			if clock >= FADE:
				phase = Phase.DONE
				set_process(false)
				finished.emit()

## „Bewegung reduzieren“: drei feste Ausschnitte, weich überblendet.
func _still_picture() -> void:
	var slot := int(clock / STILL_HOLD)
	if slot >= 3:
		_enter(Phase.TO_BLANK)
		return
	var local := clock - float(slot) * STILL_HOLD
	if slot != stop or _shown_stop < 0:
		stop = slot
		_shown_stop = slot
		_set_pan(float(stop) * 0.5)
		credits.modulate.a = 1.0 if stop == 2 else 0.0
		_place_credits(0.5)
	veil.modulate.a = 1.0 - local / 0.5 if (slot > 0 and local < 0.5) else 0.0

## Der Strich auf dem leeren Blatt: zwölf Bilder untereinander (1200 x 360),
## einmal gespielt, bleibt auf dem letzten stehen.
class FirstStroke:
	extends Node2D
	var view := Vector2(720, 1280)
	var reduced := false
	var frame := 0
	var finished_once := false
	var _t := 0.0
	var _playing := false
	var _tex: Texture2D

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_tex = load(EndScroll.STROKE) as Texture2D
		if reduced:
			frame = EndScroll.STROKE_FRAMES - 1
			finished_once = true
		else:
			frame = 0
		queue_redraw()

	func duration() -> float:
		return float(EndScroll.STROKE_FRAMES) / EndScroll.STROKE_FPS

	func play() -> void:
		_playing = not reduced
		_t = 0.0
		if reduced:
			finished_once = true
			SoundBank.play("brush_end")

	func tick(delta: float) -> void:
		if not _playing:
			return
		_t += delta
		var f := mini(int(_t * EndScroll.STROKE_FPS), EndScroll.STROKE_FRAMES - 1)
		if f != frame:
			frame = f
			queue_redraw()
		if _t >= duration():
			_playing = false
			finished_once = true
			SoundBank.play("brush_end")

	func _draw() -> void:
		if _tex == null:
			return
		var w := view.x * 0.84
		var h := w * EndScroll.STROKE_META.y / EndScroll.STROKE_META.x
		var src := Rect2(0, EndScroll.STROKE_META.y * float(frame), EndScroll.STROKE_META.x, EndScroll.STROKE_META.y)
		draw_texture_rect_region(_tex, Rect2((view.x - w) * 0.5, (view.y - h) * 0.5, w, h), src)
