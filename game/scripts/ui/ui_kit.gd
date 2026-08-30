class_name UiKit
extends RefCounted

## Gemeinsame UI-Bausteine für Menüs: Nine-Patch-Buttons aus den vorhandenen
## Tusche-Grafiken, Cover-Hintergründe und der Tinten-Fortschrittsbalken.
## Alles statisch — kein Zustand, keine Nodes im Baum außer dem, was die
## Screens selbst einhängen.

const COLOR_INK := Color(0.10, 0.09, 0.08)
const COLOR_PAPER := Color(0.965, 0.945, 0.905)
const COLOR_ACCENT := Color(0.16, 0.30, 0.62)

const BUTTON_TEX := "res://textures/ui/Button.png"
const BUTTON_DARK_TEX := "res://textures/ui/EndOfLvlBtn1.png"
const PROGRESS_FRAME_TEX := "res://textures/ui/ProgressFrame.png"
const PROGRESS_FILL_TEX := "res://textures/ui/ProgressFill.png"

## Vollflächiger Hintergrund, mittiger Crop ohne Verzerrung; frisst keine Taps.
static func cover_background(tex: Texture2D, tint := Color.WHITE) -> TextureRect:
	var bg := TextureRect.new()
	bg.texture = tex
	bg.modulate = tint
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	return bg

# Inhalts-Region (Alpha-Bounding-Box, gemessen) und Nine-Patch-Ränder der
# Button-Texturen — die PNGs haben große transparente Canvas-Ränder, die
# sonst als Border mitgedehnt würden.
const _BTN_REGION := Rect2(40, 62, 366, 143)       # Button.png
const _BTN_DARK_REGION := Rect2(15, 29, 567, 206)  # EndOfLvlBtn1.png

static func stylebox(tex: Texture2D, region: Rect2, margin_lr: float,
		margin_t: float, margin_b: float, tint := Color.WHITE) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.region_rect = region
	sb.modulate_color = tint
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		sb.set_texture_margin(side, margin_lr)
		sb.set_content_margin(side, margin_lr * 0.8)
	sb.set_texture_margin(SIDE_TOP, margin_t)
	sb.set_texture_margin(SIDE_BOTTOM, margin_b)  # Tintentropfen unten nicht dehnen
	sb.set_content_margin(SIDE_TOP, margin_t * 0.5)
	sb.set_content_margin(SIDE_BOTTOM, margin_b * 0.6)
	return sb

## Tusche-Button: hell (Button.png, Tinten-Schrift) oder dunkel
## (EndOfLvlBtn1.png, Papier-Schrift). Trefferfläche über min_size sichern.
static func button(text: String, min_size: Vector2, font_size: int, dark := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	var tex := load(BUTTON_DARK_TEX if dark else BUTTON_TEX) as Texture2D
	if tex != null:
		var region := _BTN_DARK_REGION if dark else _BTN_REGION
		var mb := 55.0 if dark else 40.0
		b.add_theme_stylebox_override("normal", stylebox(tex, region, 32.0, 26.0, mb))
		b.add_theme_stylebox_override("hover", stylebox(tex, region, 32.0, 26.0, mb, Color(1.06, 1.06, 1.06)))
		b.add_theme_stylebox_override("pressed", stylebox(tex, region, 32.0, 26.0, mb, Color(0.78, 0.78, 0.78)))
		b.add_theme_stylebox_override("disabled", stylebox(tex, region, 32.0, 26.0, mb, Color(1, 1, 1, 0.45)))
	var fc := COLOR_PAPER if dark else COLOR_INK
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, fc)
	b.add_theme_color_override("font_disabled_color", Color(fc, 0.5))
	return b

## Fortschrittsbalken: ProgressFill hinter ProgressFrame, Füllung wird
## horizontal beschnitten (nicht gestaucht). Zeichnet ohne Allokationen.
class ProgressInk:
	extends Control
	var value := 0.0:  # 0..1
		set(v):
			value = clampf(v, 0.0, 1.0)
			queue_redraw()
	var _frame: Texture2D
	var _fill: Texture2D

	func _ready() -> void:
		_frame = load(UiKit.PROGRESS_FRAME_TEX)
		_fill = load(UiKit.PROGRESS_FILL_TEX)

	func _draw() -> void:
		if _frame == null or _fill == null:
			draw_rect(Rect2(Vector2.ZERO, size), Color(UiKit.COLOR_INK, 0.2), false, 2.0)
			draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * value, size.y)), UiKit.COLOR_ACCENT)
			return
		if value > 0.02:
			var pad := size * Vector2(0.045, 0.1)
			var inner := Rect2(pad, size - pad * 2.0)
			var w := inner.size.x * value
			draw_texture_rect_region(_fill,
				Rect2(inner.position, Vector2(w, inner.size.y)),
				Rect2(Vector2.ZERO, Vector2(_fill.get_width() * value, _fill.get_height())))
		draw_texture_rect(_frame, Rect2(Vector2.ZERO, size), false)
