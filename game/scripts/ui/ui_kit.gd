class_name UiKit
extends RefCounted

## Gemeinsame UI-Bausteine für Menüs und HUD: Tintenpillen in drei Größen,
## runde Icon-Knöpfe, Papierkarten, Cover-Hintergründe. Alle Bilder liegen in
## textures/menu/ (Grafikpaket). Alles statisch, kein Zustand.

const COLOR_INK := Color(0.10, 0.09, 0.08)
const COLOR_PAPER := Color(0.965, 0.945, 0.905)
const COLOR_ACCENT := Color(0.16, 0.30, 0.62)

const MENU_TEX := "res://textures/menu/"
const EFFECT_TEX := "res://textures/effects/"
const BUTTON_FONT := "res://addons/coldrock-theme/assets/fonts/clean-bold.ttf"

## Die Pille im Bild (ohne Tropfen und Spritzer), gemessen. Alle Formen einer
## Größe haben dieselbe Pille; gedrückt ist sie flacher und ihre Mitte liegt um
## PRESSED_SINK tiefer (die Schrift wandert mit).
const PILLS := {
	"gross": Rect2(18, 14, 604, 132),
	"mittel": Rect2(18, 14, 424, 112),
	"klein": Rect2(18, 14, 264, 92),
}
const PRESSED_SINK := {"gross": 6.0, "mittel": 5.0, "klein": 4.0}
## Mitte des Körpers je runder Form (ohne Nasen und Rinner), gemessen; gedrückt
## liegt sie auf einen halben Pixel genau gleich.
const ROUND_CENTERS := [Vector2(84.8, 78.4), Vector2(84.6, 79.6), Vector2(85.1, 76.9),
	Vector2(85.2, 78.5), Vector2(83.6, 78.4), Vector2(85.2, 78.4), Vector2(85.5, 77.2)]
const ROUND_DIAMETER := 122.0

## Welcher Knopf welche Form hat (Nachtrag zum Grafikpaket): fest, überall
## dieselbe, und nie zweimal dieselbe direkt neben- oder untereinander.
## Pillen 1 bis 4, Schlüssel ist die Beschriftung (oder `key` in `button`).
## Lauf N3: Der Schlüssel ist der Übersetzungsschlüssel des Knopfs (BTN_...), damit die Form
## in beiden Sprachen gleich bleibt; die deutschen Beschriftungen gelten weiter (alte Aufrufer,
## Debug-Knöpfe).
const PILL_FORMS := {
	"BTN_PLAY": 1, "BTN_SETTINGS": 2,
	"BTN_CONTINUE": 3, "BTN_NOTES": 1, "BTN_TO_MAP": 4,
	"BTN_SKINS": 3, "BTN_START": 4, "BTN_WORLDS": 2,
	"PILL_VIBRATION": 1, "PILL_MOTION": 2, "BTN_WIPE": 3, "PILL_CREDITS": 4,
	"BTN_BACK": 4, "PILL_LANG_DE": 1, "PILL_LANG_EN": 2,
	"TAB_CARDS": 1, "TAB_STORY": 3,
	"BTN_SKIP": 2, "BTN_SHOW_SOLUTION": 2,
	"Spielen": 1, "Einstellungen": 2,                        # Titel (2 auch Kartenleiste)
	"Weiter": 3, "Notizen": 1, "Zur Karte": 4,               # Pause, Levelende, Abspann
	"Skins": 3,  "Start": 4, "Welten": 2,                    # Karten
	"Vibration": 1, "Bewegung": 2, "Fortschritt löschen": 3, # Einstellungen
	"Zurück": 4,
	"Karten": 1, "Geschichte": 3,                            # Notizen, Reiter
	"Seq_intro": 1, "Seq_welt1": 2, "Seq_welt2": 3, "Seq_welt3": 4, "Seq_finale": 1,
	"Überspringen": 2, "Lösung zeigen": 2,
	"Notiz": 2, "Testmodus": 2,                              # Lauf Playtest (Debug-Build)
	"Speichern": 3, "Teilen": 1, "Abbrechen": 2,
}
## Runde Knöpfe 1 bis 7, Schlüssel ist `glyph`. Jede der sieben Aufgaben hat ihre
## eigene Form. „?“ teilt sich die 6 mit „settings“: Ton, Einstellungen und
## Schließen gibt es noch nirgends als runden Knopf.
const ROUND_FORMS := {"menu": 1, "restart": 2, "undo": 3, "sound": 4, "map": 5, "settings": 6,
	"close": 7, "help": 6}

static func form_suffix(form: int) -> String:
	return "" if form == 1 else "_%d" % form

## Das Stern-Bild eines Platzes: 0 Geschafft, 1 Sparsam, 2 Tropfen (blau).
static func star_file(slot: int, full: bool) -> String:
	return "stern_%d_%s" % [slot + 1, ("voll_blau" if slot == 2 else "voll") if full else "leer"]

## Ein einzelner Stern als Zeichen (Zähler, Kosten) links vor dem Text.
static func star_before(l: Label) -> void:
	var tex := load(EFFECT_TEX + star_file(1, true) + ".png") as Texture2D
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.draw.connect(func() -> void:
		var fs := l.get_theme_font_size("font_size")
		var w := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var px := float(fs) * 1.7
		l.draw_texture_rect(tex, Rect2((l.size.x - w) * 0.5 - px - 2.0, (l.size.y - px) * 0.5, px, px), false))

## Vollflächiger Hintergrund, mittiger Crop ohne Verzerrung; frisst keine Taps.
static func cover_background(tex: Texture2D, tint := Color.WHITE) -> TextureRect:
	var bg := TextureRect.new()
	bg.texture = tex
	bg.modulate = tint
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	return bg

## Lauf N10 R: das gemalte, linierte Papier von Welt 1 (vorher das Linienpapier mit Klecksen aus `textures/menu`).
const MENU_BACKGROUND := "res://textures/n7/hintergrund/welt1.webp"

## Der Hintergrund aller Menüs (Einstellungen, Skins, Notizen, Abspann, Bildfolgen-Unterlage): gemaltes Papier, bis zum Rand.
static func menu_background() -> TextureRect:
	var bg := cover_background(load(MENU_BACKGROUND) as Texture2D)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE   # das Bild ist größer als die Bühne
	return bg

## Glattes Papierblatt mit weichem Schatten; frisst keine Taps.
static func paper_sheet(rect: Rect2, color: Color) -> Panel:
	var sheet := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.shadow_color = Color(0, 0, 0, 0.28)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(4, 6)
	sheet.add_theme_stylebox_override("panel", sb)
	sheet.position = rect.position
	sheet.size = rect.size
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sheet

static var _tex_cache: Dictionary = {}

## Hält die Bilder fest: Wer in `_draw` zeichnet, hält selbst keine Referenz,
## und ein frei gewordenes Bild erscheint als weiße Fläche.
static func menu_tex(file: String) -> Texture2D:
	if not _tex_cache.has(file):
		_tex_cache[file] = load(MENU_TEX + file + ".png") as Texture2D
	return _tex_cache[file]

## `light` = Papierfarbe (auf Tinte), sonst Tintenfarbe (auf Papier).
static func icon(name: String, light: bool) -> Texture2D:
	return menu_tex("icons/%s_%s" % [name, "hell" if light else "dunkel"])

static func icon_rect(name: String, light: bool, px: float) -> TextureRect:
	return picture(icon(name, light), px)

static func picture(tex: Texture2D, px: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

## Tintenknopf. `filled`: gefüllte Pille (Hauptaktion), sonst Umriss
## (Nebenaktion). Die Trefferfläche ist `min_size`; die Pille wird hinein
## eingepasst, nie verzerrt. Passt der Text nicht, wird er kleiner.
## `text` ist ein Übersetzungsschlüssel (BTN_...) oder ein fertiger Text; ein Schlüssel
## wird in die aktuelle Sprache gesetzt und gibt (ohne `key`) die Form vor.
static func button(text: String, min_size: Vector2, font_size: int, filled := false, key := "") -> Button:
	var b := Button.new()
	if key == "" and Lang.has(text):
		key = text
	b.text = Lang.t(text) if Lang.has(text) else text
	b.custom_minimum_size = min_size
	dress(b, font_size, filled, "", true, key)
	return b

## Zieht einem vorhandenen Knopf die Tintenpille an. `size_name` erzwingt eine
## der drei Größen, sonst gewinnt die, die den Platz am besten füllt.
static func dress(b: Button, font_size: int, filled: bool, size_name := "", squash := true,
		key := "") -> Pill:
	_strip(b)
	b.clip_text = true
	b.add_theme_font_override("font", load(BUTTON_FONT) as Font)
	b.add_theme_font_size_override("font_size", font_size)
	var pill := Pill.new()
	pill.name = "Pill"
	pill.font_size = font_size
	pill.filled = filled
	pill.size_name = size_name
	pill.form = PILL_FORMS.get(key if key != "" else b.text, 1)
	_attach(b, pill, squash)
	return pill

## Umschalten zwischen gefüllter Pille und Umriss (Reiter).
static func set_filled(b: Button, filled: bool) -> void:
	var pill := b.get_node_or_null("Pill") as Pill
	if pill != null:
		pill.filled = filled
		pill.refresh()

static func _strip(b: Button) -> void:
	b.focus_mode = Control.FOCUS_NONE
	var empty := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, empty)

static func _attach(b: Button, skin: Control, squash: bool) -> void:
	skin.show_behind_parent = true
	skin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skin.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	skin.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(skin)
	b.draw.connect(skin.call.bind("refresh"))
	if squash:
		b.button_down.connect(func() -> void: squash_button(b))

## Kurzes Stauchen beim Antippen; verändert keine Trefferfläche dauerhaft.
static func squash_button(b: Control) -> void:
	if bool(GameState.setting("reduce_motion")) or not b.is_inside_tree():
		return
	b.pivot_offset = b.size * 0.5
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2(1.05, 0.88), 0.05)
	tw.tween_property(b, "scale", Vector2.ONE, 0.16) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Die Pille hinter der Schrift eines Knopfs.
class Pill:
	extends Control
	var filled := true
	var size_name := ""
	var form := 1
	var font_size := 24
	var tint_text := true        # setzt die Schriftfarbe selbst
	var _seen := []
	var _sink := 0.0

	func chosen_size() -> String:
		if size_name != "":
			return size_name
		# Von den drei Größen die, deren Pille den Knopf am besten füllt.
		var best := "gross"
		var area := -1.0
		for key: String in UiKit.PILLS:
			var p: Rect2 = UiKit.PILLS[key]
			var k := minf(size.x / p.size.x, size.y / p.size.y)
			if p.size.x * p.size.y * k * k > area:
				area = p.size.x * p.size.y * k * k
				best = key
		return best

	## Die Pille (ohne Tropfen) in Knopfkoordinaten.
	func pill_rect() -> Rect2:
		var p: Rect2 = UiKit.PILLS[chosen_size()]
		var k := minf(size.x / p.size.x, size.y / p.size.y)
		return Rect2((size - p.size * k) * 0.5, p.size * k)

	func refresh() -> void:
		var b := get_parent() as Button
		var now := [b.text, b.disabled, b.get_draw_mode(), filled, size]
		if now == _seen:
			return
		_seen = now
		queue_redraw()
		_fit.call_deferred()

	func _fit() -> void:
		var b := get_parent() as Button
		if b == null:
			return
		var r := pill_rect()
		var font := b.get_theme_font("font")
		var room := r.size.x - r.size.y * 0.55
		var fs := font_size
		while fs > 12 and (font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room
				or font.get_height(fs) > r.size.y):
			fs -= 1
		if b.get_theme_font_size("font_size") != fs:
			b.add_theme_font_size_override("font_size", fs)
		# Gedrückt sinkt der gefüllte Körper: die Schrift sinkt mit.
		var sink := 0.0
		if filled:
			var key := chosen_size()
			sink = UiKit.PRESSED_SINK[key] * r.size.y / UiKit.PILLS[key].size.y
			sink = clampf(sink * 2.0, 0.0, maxf(0.0, size.y - font.get_height(fs)))
		if not is_equal_approx(sink, _sink):
			_sink = sink
			var down := StyleBoxEmpty.new()
			down.content_margin_top = sink
			for st in ["pressed", "hover_pressed"]:
				b.add_theme_stylebox_override(st, down)
		if tint_text:
			var c := UiKit.COLOR_PAPER if filled else UiKit.COLOR_INK
			if b.get_theme_color("font_color") != c or not b.has_theme_color_override("font_color"):
				for st in ["font_color", "font_hover_color", "font_pressed_color",
						"font_focus_color", "font_hover_pressed_color"]:
					b.add_theme_color_override(st, c)
				b.add_theme_color_override("font_disabled_color", Color(c, 0.55))

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			refresh()

	func _draw() -> void:
		var b := get_parent() as Button
		var key := chosen_size()
		var file := "knopf_" + key
		var mode := b.get_draw_mode()
		var pressed := mode == BaseButton.DRAW_PRESSED or mode == BaseButton.DRAW_HOVER_PRESSED
		file += UiKit.form_suffix(form)
		if not filled:
			file += "_umriss"
		elif pressed:
			file += "_gedrueckt"
		var tex := UiKit.menu_tex(file)
		var src: Rect2 = UiKit.PILLS[key]
		var r := pill_rect()
		var k := r.size.x / src.size.x
		var tint := Color.WHITE
		if b.disabled:
			tint.a = 0.5
		elif pressed and not filled:
			tint = Color(0.84, 0.83, 0.81)
		draw_texture_rect(tex, Rect2(r.position - src.position * k, tex.get_size() * k), false, tint)

## Runder Tintenknopf mit einem Icon. `glyph` ist die Aufgabe des Knopfs.
class IconButton:
	extends Button
	const ICONS := {"menu": "pause", "undo": "zurueck", "restart": "neustart", "map": "karte",
		"settings": "einstellungen"}
	## Optische Mitte des Zeichens im 128er-Bild, gemessen; sonst die Bildmitte.
	const ICON_CENTERS := {"zurueck": Vector2(65, 62), "neustart": Vector2(66, 65.7)}
	var glyph := "menu"
	var halo := false            # heller Papierkreis dahinter (über dunklem Grund)
	## Lauf N7, Teil 5: > 0 = gemalter Stil dieser Welt (Scheibe in ui_tinte, heller Ring).
	var n7_welt := 0:
		set(v):
			n7_welt = v
			if _face != null:
				_face.queue_redraw()
	var dimmed := false:
		set(v):
			dimmed = v
			if _face != null:
				_face.refresh()
	var _face: RoundFace

	func _init(p_glyph: String, px: float = 84.0) -> void:
		glyph = p_glyph
		custom_minimum_size = Vector2(px, px)
		UiKit._strip(self)
		_face = RoundFace.new()
		_face.name = "Face"
		UiKit._attach(self, _face, true)

class RoundFace:
	extends Control
	var _seen := []

	func refresh() -> void:
		var b := get_parent() as IconButton
		if b == null:
			return
		var now := [b.dimmed, b.disabled, b.get_draw_mode(), size, b.n7_welt]
		if now != _seen:
			_seen = now
			queue_redraw()

	func _draw() -> void:
		var b := get_parent() as IconButton
		var mode := b.get_draw_mode()
		var pressed := mode == BaseButton.DRAW_PRESSED or mode == BaseButton.DRAW_HOVER_PRESSED
		if b.n7_welt > 0:
			_draw_n7(b, pressed)
			return
		var form: int = UiKit.ROUND_FORMS.get(b.glyph, 1)
		var tex := UiKit.menu_tex("knopf_rund" + UiKit.form_suffix(form)
			+ ("_gedrueckt" if pressed else ""))
		var d := minf(size.x, size.y)
		var k := d / UiKit.ROUND_DIAMETER
		var c := size * 0.5
		if b.halo:
			draw_circle(c, d * 0.5 + 5.0, Color(UiKit.COLOR_PAPER, 0.92), true, -1.0, true)
		var tint := Color(1, 1, 1, 0.4 if b.dimmed or b.disabled else 1.0)
		draw_texture_rect(tex, Rect2(c - (UiKit.ROUND_CENTERS[form - 1] as Vector2) * k, tex.get_size() * k), false, tint)
		if IconButton.ICONS.has(b.glyph):
			# 0,66: das Bild hat rundum Rand, das Zeichen füllt etwa den halben Kreis
			var s := d * 0.66
			var name: String = IconButton.ICONS[b.glyph]
			var mid: Vector2 = IconButton.ICON_CENTERS.get(name, Vector2(64, 64))
			draw_texture_rect(UiKit.icon(name, true), Rect2(c - mid * s / 128.0, Vector2(s, s)), false, tint)
		else:
			# Für das Fragezeichen gibt es kein Icon: Schrift in Papierfarbe.
			var font := load(UiKit.BUTTON_FONT) as Font
			var fs := int(d * 0.56)
			var w := font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, c + Vector2(-w * 0.5, (font.get_ascent(fs) - font.get_descent(fs)) * 0.5), "?",
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(UiKit.COLOR_PAPER, tint.a))

	## Lauf N7, Teil 5: Scheibe in `ui_tinte` der Welt, heller Ring, Symbol hell. Größe und
	## Lage des Knopfs wie vorher (Scheibe = alter Kreis, der Ring sitzt auf seinem Rand).
	func _draw_n7(b: IconButton, pressed: bool) -> void:
		var d := minf(size.x, size.y)
		var c := size * 0.5
		var a := 0.4 if b.dimmed or b.disabled else 1.0
		var disc := N7Stil.ui_tinte(b.n7_welt)
		if pressed:
			disc = disc.lerp(Color.WHITE, 0.18)
		var ring := N7Stil.knopf_ring()
		var rw := N7Stil.knopf_ringbreite()
		disc.a = a
		ring.a = a
		draw_circle(c, d * 0.5, disc, true, -1.0, true)
		draw_arc(c, d * 0.5, 0.0, TAU, 64, ring, rw, true)
		if IconButton.ICONS.has(b.glyph):
			var s := d * 0.66
			var name: String = IconButton.ICONS[b.glyph]
			var mid: Vector2 = IconButton.ICON_CENTERS.get(name, Vector2(64, 64))
			draw_texture_rect(UiKit.icon(name, true), Rect2(c - mid * s / 128.0, Vector2(s, s)), false, Color(1, 1, 1, a))
		else:
			var font := load(UiKit.BUTTON_FONT) as Font
			var fs := int(d * 0.56)
			var w := font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, c + Vector2(-w * 0.5, (font.get_ascent(fs) - font.get_descent(fs)) * 0.5), "?",
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(ring, a))

## Kleiner Papierzettel aus karte_dialog (Papier, Schatten, Risskante unten),
## ohne Heftlinien und Randlinie. `r`: das Papier, `k`: Maßstab der Grafik.
static func paper_slip(ci: CanvasItem, r: Rect2, k: float, alpha := 1.0) -> void:
	const SEAM := 104.0            # rechts davon beginnt im Bild die rote Randlinie
	const BLANK := Vector2(60, 185)  # Zeilen ohne Linie
	const FOOT := 140.0            # Zeilen unter der letzten Linie, mit Risskante
	var tex := menu_tex("karte_dialog")
	var ts := tex.get_size()
	k = maxf(k, r.size.x / 780.0)
	var left := r.position.x - 40.0 * k
	var total_w := r.size.x / k + 40.0 + (ts.x - 841.0)
	var mid := r.size.y / k + 47.0 + (ts.y - 530.0) - FOOT
	var rows: Array[Vector2] = []      # [Bildzeile, Höhe]
	var take := minf(mid, BLANK.y)
	rows.append(Vector2(0, take))
	mid -= take
	while mid > 0.5:
		take = minf(mid, BLANK.y - BLANK.x)
		rows.append(Vector2(BLANK.x, take))
		mid -= take
	rows.append(Vector2(ts.y - FOOT, FOOT))
	var y := r.position.y - 47.0 * k
	var tint := Color(1, 1, 1, alpha)
	for row in rows:
		ci.draw_texture_rect_region(tex, Rect2(left, y, SEAM * k, row.y * k),
			Rect2(0, row.x, SEAM, row.y), tint)
		ci.draw_texture_rect_region(tex, Rect2(left + SEAM * k, y, (total_w - SEAM) * k, row.y * k),
			Rect2(ts.x - (total_w - SEAM), row.x, total_w - SEAM, row.y), tint)
		y += row.y * k

## Papierkarte (karte_levelende / karte_dialog) als Hintergrund eines
## Containers. Nicht verzerrt: Ist der Inhalt höher als das Bild, wiederholt
## sich der Streifen zwischen zwei Heftlinien (alle 64 px im Bild), ist er
## niedriger, fehlt ein solcher Streifen.
class PaperCard:
	extends MarginContainer
	const PERIOD := 64.0
	const PAPER_LEFT := 40.0       # Papierkante im Bild
	const PAPER_RIGHT := 841.0
	var _tex: Texture2D
	const _top := 222.0            # Bildzeile der Schnittkante, mitten zwischen zwei Linien
	var _tail := 105.0             # Papier unter dem letzten Streifen
	var _periods := 0              # ganze Linienabstände im Bild ab dort
	var _k := 1.0

	## `kind`: "levelende" oder "dialog"; `paper_width`: Breite des Papiers.
	func _init(kind: String, paper_width: float) -> void:
		_tex = UiKit.menu_tex("karte_" + kind)
		_periods = 3 if kind == "dialog" else 9
		_tail = 124.0 if kind == "dialog" else 105.0
		_k = paper_width / (PAPER_RIGHT - PAPER_LEFT)
		custom_minimum_size.x = paper_width
		add_theme_constant_override("margin_left", int(70 * _k))
		add_theme_constant_override("margin_right", int(70 * _k))
		add_theme_constant_override("margin_top", int((100.0 if kind == "levelende" else 74.0) * _k))
		add_theme_constant_override("margin_bottom", int(104 * _k))
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		var paper_top := 47.0
		var tail := _tex.get_height() - _top - PERIOD * _periods   # Rest unter den Streifen
		var paper_tail := _tail
		var want := size.y / _k - (_top - paper_top) - paper_tail
		var n := maxi(1, int(round(want / PERIOD)))
		var w := _tex.get_width()
		var x := -PAPER_LEFT * _k
		# Höhe des Papiers springt in Linienabständen; der Rest verteilt sich oben.
		var y := (size.y - ((_top - paper_top) + paper_tail + PERIOD * n) * _k) * 0.5 - paper_top * _k
		draw_texture_rect_region(_tex, Rect2(x, y, w * _k, _top * _k), Rect2(0, 0, w, _top))
		y += _top * _k
		var left := n
		while left > 0:
			var take := mini(left, _periods)
			var h := PERIOD * take
			draw_texture_rect_region(_tex, Rect2(x, y, w * _k, h * _k), Rect2(0, _top, w, h))
			y += h * _k
			left -= take
		draw_texture_rect_region(_tex, Rect2(x, y, w * _k, tail * _k),
			Rect2(0, _top + PERIOD * _periods, w, tail))
