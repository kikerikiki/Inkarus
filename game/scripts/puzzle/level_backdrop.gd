class_name LevelBackdrop
extends CanvasLayer

## Der Hintergrund der Level-Szene: Ebene 1 (hinten), 2 (Mitte), im
## Abschlusslevel die Boss-Ebene, 3 (vorn), alles HINTER den Räumen und mit
## Parallaxe nach Inkys Abstand zur Raummitte. Reine Darstellung.
##
## Wo das Spielfeld liegt, werden die Ebenen 2, Boss und 3 ausgeblendet
## (weicher Rand): Dort steht nur das ruhige Papier. Die Kamerafahrt nimmt
## den Hintergrund nicht mit; Verschiebung und Maske gleiten ihren Zielen
## nach, also springt auch bei Undo und Raumwechsel nichts.

const FACTOR_BACK := 0.03
const FACTOR_MIDDLE := 0.08
const FACTOR_FRONT := 0.16
const OVERSIZE := 1.08
## Ebene 1 braucht für ihren kleinen Weg selbst etwas Rand.
const OVERSIZE_BACK := 1.04
const GLIDE := 6.0
## Was im Bereich des Spielfelds von jeder Ebene übrig bleibt.
const FIELD_MIDDLE := 0.0
const FIELD_FRONT := 0.0
const FIELD_BOSS := 0.12
const BREATH_SECONDS := 5.0
## Welt 4 (Lauf T2, 5.3): Das Dunkel am Rand (`WorldTheme.dark_frame`) wird
## von Level 1 (Deckkraft 0) bis Level 11 (Deckkraft 1) in elf gleichen Stufen
## sichtbar; Level 12 und 13 bleiben bei 1. Im Bereich des Spielfelds bleibt
## davon nur FIELD_DARK: Das Feld muss lesbar bleiben.
const DARK_FIRST := 1
const DARK_FULL := 11
const FIELD_DARK := 0.12
const DARK_FEATHER := 64.0

## Für Bilder und Tests: diese Levelnummer statt der aus der Level-ID (0 = aus).
static var dark_level_override := 0

static func dark_alpha(level: int) -> float:
	return clampf(float(level - DARK_FIRST) / float(DARK_FULL - DARK_FIRST), 0.0, 1.0)

## Nummer des Levels für das Dunkel am Rand: aus der Level-ID `wWW_LL`.
static func dark_level(level_id: String) -> int:
	if dark_level_override > 0:
		return dark_level_override
	if level_id.begins_with("w") and level_id.contains("_") and level_id.substr(1, level_id.find("_") - 1).is_valid_int():
		return LevelCatalog.number_of(level_id)
	return 0

const MASK_SHADER := "
shader_type canvas_item;
uniform vec4 field = vec4(0.0);   // Mitte, halbe Größe (Bildschirm)
uniform float inside = 0.0;
uniform float feather = 34.0;
varying vec2 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	vec2 d = abs(at - field.xy) - field.zw;
	float outside = length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
	COLOR.a *= mix(inside, 1.0, smoothstep(0.0, feather, outside));
}
"

var scene: PuzzleLevelScene
var theme_res: WorldTheme
## Hintergrund eines Raums mit `look` (Lauf T3): ohne Boss-Ebene und ohne
## das Dunkel am Rand, nur die Ebenen der Welt.
var plain := false
var back: Layer
var middle: Layer
var boss: Layer
var front: Layer
var dark: Layer
## Lauf T6, A1: halbe Zeichnung (Welt 1), über allen Ebenen des Papiers, unter dem Spielfeld.
var pencil: Layer
## Lauf N3 (B): Zeichnung der Heftseite des Levels auf dem großen Blatt (Welt 1), gleich über `back`.
var drawing: Layer
var _shift := Vector2.ZERO      # geglätteter Abstand Inkys zur Raummitte
var _field := Vector2.ZERO      # geglättete halbe Feldgröße
var _mid := Vector2.ZERO
var _fresh := true
var _t := 0.0

func _ready() -> void:
	layer = -1
	if theme_res.room_background != null:
		# Lauf W1 (Welt 1): ein einziges Bild, cover, ohne Parallaxe. Mittel-, Vorder- und
		# Boss-Ebene gibt es nicht (sie werden nicht gebaut, nicht nur überdeckt).
		# Lauf N1: im Abschluss-Level (w01_12) mit eigenem Grund und dem Tintenfresser.
		# Lauf N2: der Abschluss-Grund sitzt oben bündig (der Tintenfresser steht am oberen Rand; auf
		# 3:4 wird sonst oben die Augen abgeschnitten), beschnitten wird nur unten.
		var bg_tex := room_background_for(theme_res, scene.manifest.id if scene.manifest != null else "")
		var bg_fit := "cover_top" if bg_tex != theme_res.room_background else "cover"
		back = _add(bg_tex, bg_fit, 1.0, 0.0)
		if not plain and scene.manifest != null and SheetDrawing.applies_to(scene.manifest.id):
			drawing = _add_drawing(SheetDrawing.texture(scene.manifest.id), bg_fit, scene.manifest.id)
	elif theme_res.background != null:
		back = _add(theme_res.background, "top" if theme_res.background_top else "cover",
			OVERSIZE_BACK, FACTOR_BACK)
		back.modulate = theme_res.background_modulate
	else:
		var solid := ColorRect.new()
		solid.color = theme_res.background_modulate
		solid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		solid.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(solid)
	middle = _add(theme_res.layer_middle, "cover", OVERSIZE, FACTOR_MIDDLE, FIELD_MIDDLE)
	if not plain and scene.manifest != null and scene.manifest.type == "boss" and theme_res.boss_layer != "":
		boss = _add(load(theme_res.boss_layer) as Texture2D, "top", OVERSIZE, FACTOR_MIDDLE, FIELD_BOSS)
		boss.drop = theme_res.boss_drop
	front = _add(theme_res.layer_front, "split",
		1.0 if theme_res.front_still else OVERSIZE,
		0.0 if theme_res.front_still else FACTOR_FRONT, FIELD_FRONT)
	if not plain and scene.manifest != null and HalfDrawing.stage_of(scene.manifest.id) > 0:
		pencil = _add(HalfDrawing.texture(HalfDrawing.stage_of(scene.manifest.id)), "cover",
			OVERSIZE, HalfDrawing.FACTOR)
		pencil.name = "HalfDrawing"
	if theme_res.dark_frame != null and not plain:
		dark = _add(theme_res.dark_frame, "cover", 1.0, 0.0, FIELD_DARK, DARK_FEATHER)
		dark.name = "DarkFrame"
		var level := dark_level(scene.manifest.id if scene.manifest != null else "")
		dark.modulate.a = dark_alpha(level)
		dark.visible = dark.modulate.a > 0.0
	get_viewport().size_changed.connect(_resize)
	_resize()

## Der Raumgrund für ein Level: im Abschluss-Level (BOSS_NUMBER) `room_background_boss`, wenn das
## Thema einen hat, sonst `room_background`.
static func room_background_for(t: WorldTheme, level_id: String) -> Texture2D:
	if t.room_background_boss != null and LevelCatalog.number_of(level_id) == LevelCatalog.BOSS_NUMBER \
			and LevelCatalog.world_of(level_id) > 0:
		return t.room_background_boss
	return t.room_background

func _add(tex: Texture2D, fit: String, scale_f: float, factor: float, inside := 1.0,
		feather := 34.0) -> Layer:
	if tex == null:
		return null
	var l := Layer.new()
	l.tex = tex
	l.fit = fit
	l.scale_f = scale_f
	l.factor = factor
	if inside < 1.0:
		var sh := Shader.new()
		sh.code = MASK_SHADER
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("inside", inside)
		mat.set_shader_parameter("feather", feather)
		l.material = mat
	add_child(l)
	return l

## Lauf N3 (B): Die Zeichnung der Heftseite (SheetDrawing). 80 % auf dem Blatt, im Feld des Raums 35 %
## (die Maske von `_add` blendet das Feld auf 35/80 ab, `field` folgt dem Raum wie bei den anderen Ebenen).
func _add_drawing(tex: Texture2D, fit: String, level_id: String = "") -> Layer:
	if tex == null:
		return null
	var l := DrawingLayer.new()
	l.name = "SheetDrawing"
	l.tex = tex
	l.fit = fit
	l.level_id = level_id
	var sh := Shader.new()
	sh.code = MASK_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("inside", SheetDrawing.ALPHA_FIELD / SheetDrawing.ALPHA_OUT)
	mat.set_shader_parameter("feather", SheetDrawing.FEATHER)
	l.material = mat
	l.modulate.a = SheetDrawing.ALPHA_OUT
	add_child(l)
	return l

func _resize() -> void:
	# Das Signal kann beim Szenenwechsel nach dem Entfernen noch kommen.
	if not is_inside_tree():
		return
	for l: Layer in [back, drawing, middle, boss, front, pencil, dark]:
		if l != null:
			l.view = get_viewport().get_visible_rect().size
			l.queue_redraw()
	_fresh = true

## Harter Schnitt (Raumwechsel unter dem Wisch): nicht gleiten.
func jump() -> void:
	_fresh = true

func _process(delta: float) -> void:
	if scene.rooms.is_empty() or scene.player_node == null:
		return
	if pencil != null:
		pencil.visible = HalfDrawing.shown(scene.manifest.id, scene.room_index, scene.rooms.size())
	var calm := bool(GameState.setting("reduce_motion"))
	if boss != null and theme_res.boss_breathes:
		_t = 0.0 if calm else _t + delta
		boss.modulate.a = 0.93 + 0.07 * cos(_t * TAU / BREATH_SECONDS)
	var view := get_viewport().get_visible_rect().size
	var room := scene.current_room()
	var want := Vector2.ZERO
	if not calm:
		want = (scene.player_node.position - room.position - view * 0.5) * room.zoom
	var half := Vector2(room.data.cols, room.data.rows) * PuzzleGrid.CELL_SIZE * room.zoom * 0.5
	# Der Raum sitzt zwischen Kopfzeile und Knöpfen, nicht immer genau mittig.
	var mid := scene.to_screen(view * 0.5)
	if not _fresh and want.distance_to(_shift) < 0.05 and half.distance_to(_field) < 0.05 and mid == _mid:
		return
	var k := 1.0 if _fresh or calm else 1.0 - exp(-GLIDE * delta)
	_fresh = false
	_mid = mid
	_shift = _shift.lerp(want, k)
	_field = _field.lerp(half, k)
	for l: Layer in [back, drawing, middle, boss, front, pencil, dark]:
		if l == null:
			continue
		l.place(_shift)
		if l.material != null:
			(l.material as ShaderMaterial).set_shader_parameter("field",
				Vector4(mid.x, mid.y, _field.x, _field.y))

## Eine Ebene. Sie hält ihre Textur selbst fest (`_draw` tut das nicht).
##   cover  deckt den Schirm, mittig; bewegt sich in beide Richtungen
##   cover_top  wie cover, aber oben bündig (beschnitten wird nur unten); nur der Abschluss-Grund von Welt 1
##   top    hängt an der Oberkante (Auge, Lampe, das Leuchten über Welt 5); bewegt sich nur waagerecht
##   split  obere Hälfte an der Oberkante, untere an der Unterkante (Rollen,
##          Spiralbindung): auf kurzen Schirmen fällt die Mitte weg, nicht
##          der Rand; bewegt sich nur waagerecht
class Layer:
	extends Node2D
	var tex: Texture2D
	var fit := "cover"
	var scale_f := 1.0
	var factor := 0.0
	var drop := 0.0
	var view := Vector2(720, 1280)

	func _k() -> float:
		var ts := tex.get_size()
		var k := view.x / ts.x
		if fit != "split":
			k = maxf(k, view.y / ts.y)
		return k * scale_f

	## Nie weiter, als die Ebene über den Schirm hinausreicht.
	func place(distance: Vector2) -> void:
		var slack := (tex.get_size() * _k() - view) * 0.5
		var off := -distance * factor
		off.x = clampf(off.x, -maxf(slack.x, 0.0), maxf(slack.x, 0.0))
		off.y = clampf(off.y, -maxf(slack.y, 0.0), maxf(slack.y, 0.0)) if fit == "cover" else 0.0
		position = off

	func _draw() -> void:
		var ts := tex.get_size()
		var k := _k()
		var w := ts.x * k
		var x := (view.x - w) * 0.5
		match fit:
			"cover":
				draw_texture_rect(tex, Rect2(x, (view.y - ts.y * k) * 0.5, w, ts.y * k), false)
			"cover_top":
				draw_texture_rect(tex, Rect2(x, 0.0, w, ts.y * k), false)
			"top":
				draw_texture_rect(tex, Rect2(x, drop, w, ts.y * k), false)
			_:
				var h := minf(ts.y * k, view.y) * 0.5
				draw_texture_rect_region(tex, Rect2(x, 0.0, w, h), Rect2(0, 0, ts.x, h / k))
				draw_texture_rect_region(tex, Rect2(x, view.y - h, w, h),
					Rect2(0, ts.y - h / k, ts.x, h / k))

## Lauf N3 (B): die Zeichnung der Heftseite, fest am Bildschirm wie der Grund (keine Parallaxe).
## `fit` ist die Einpassung des Grunds dahinter ("cover" oder "cover_top").
class DrawingLayer:
	extends Layer
	var level_id := ""

	func _notification(what: int) -> void:
		if what == NOTIFICATION_TRANSLATION_CHANGED and level_id != "":
			var t := SheetDrawing.texture(level_id)   # Sprache gewechselt: Seite 6 und 12 anders
			if t != null and t != tex:
				tex = t
				queue_redraw()

	func place(_distance: Vector2) -> void:
		position = Vector2.ZERO

	func _draw() -> void:
		draw_texture_rect(tex, SheetDrawing.screen_rect(view, fit, tex.get_size()), false)
