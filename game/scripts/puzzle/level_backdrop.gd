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

## Lauf N8: Deckkraft des dunklen Rands: Level 1 = 0, gleichmäßig bis Level 11 = 0,85, danach 0,85.
const DARK_MAX := 0.85

static func dark_opacity(level: int) -> float:
	return dark_alpha(level) * DARK_MAX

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
## Lauf N7 R: der Tintenfresser des Abschluss-Levels von Welt 1 (freigestellt), über dem neuen Grund.
var eater: Layer
var _shift := Vector2.ZERO      # geglätteter Abstand Inkys zur Raummitte
var _field := Vector2.ZERO      # geglättete halbe Feldgröße
var _mid := Vector2.ZERO
var _fresh := true
var _t := 0.0

func _ready() -> void:
	layer = -1
	# Lauf N7 (Strang R): Ein gemalter Hintergrund je Welt (`hintergrund/welt<n>.webp`), cover, mittig,
	# ohne Parallaxe. Er ersetzt den alten Raumgrund samt Mittel- und Vorderebene und dem Dunkel am Rand
	# von Welt 4 (die Stimmung steckt jetzt im Bild). Was ein Level darüber an Sonderem hat, bleibt über
	# dem neuen Grund: der Tintenfresser des Abschlussraums w01_12 (freigestellt aus dem alten Abschluss-
	# grund), die Boss-Ebene (Auge, Kraniche, Lampe), die halbe Zeichnung von Welt 1 und die Zeichnung
	# der Heftseite. `n` ist die Optik des Raums (Thema, auch bei `look`/`skin`).
	var n := N7Stil.welt_of(theme_res)
	var id := scene.manifest.id if scene.manifest != null else ""
	back = _add(N7Stil.tex(N7Stil.hintergrund_pfad(n)), "cover", 1.0, 0.0)
	if back == null:
		var solid := ColorRect.new()
		solid.color = theme_res.background_modulate
		solid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		solid.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(solid)
	if not plain and scene.manifest != null and SheetDrawing.applies_to(id):
		drawing = _add_drawing(SheetDrawing.texture(id), "cover", id)
	if not plain and n == 1 and has_eater(id):
		# Lauf N8: der gemalte große Tintenfresser (1080 x 900), oben und rechts bündig, auf voller Breite.
		eater = _add(N7Stil.tex(N7Stil.TINTENFRESSER), "breite_oben", 1.0, 0.0)
		if eater != null:
			eater.name = "Tintenfresser"
	# Lauf N8 (Teil 6): Welt 4: der dunkle Rand liegt bildschirmfüllend über dem Hintergrund (und der
	# Heftseite, die es dort nicht gibt), unter Tönung und Boden, und wird von Level zu Level dunkler.
	# Räume mit `look`/`skin` (plain) zeigen ihn wie vor N7 nicht.
	if not plain and n == 4:
		dark = _add(N7Stil.tex(N7Stil.DUNKEL_RAND), "cover", 1.0, 0.0)
		if dark != null:
			dark.name = "DarkFrame"
			dark.modulate.a = dark_opacity(dark_level(id))
			dark.visible = dark.modulate.a > 0.0
	if not plain and scene.manifest != null and scene.manifest.type == "boss" and theme_res.boss_layer != "":
		boss = _add(load(theme_res.boss_layer) as Texture2D, "top", OVERSIZE, FACTOR_MIDDLE, FIELD_BOSS)
		boss.drop = theme_res.boss_drop
	if not plain and scene.manifest != null and HalfDrawing.stage_of(scene.manifest.id) > 0:
		pencil = _add(HalfDrawing.texture(HalfDrawing.stage_of(scene.manifest.id)), "cover",
			OVERSIZE, HalfDrawing.FACTOR)
		pencil.name = "HalfDrawing"
	get_viewport().size_changed.connect(_resize)
	_resize()

## Hat das Level den Tintenfresser im Hintergrund? Der Abschluss-Level von Welt 1.
static func has_eater(level_id: String) -> bool:
	return level_id.begins_with("w") and level_id.contains("_") \
		and LevelCatalog.world_of(level_id) == 1 and LevelCatalog.number_of(level_id) == LevelCatalog.BOSS_NUMBER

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

## Lauf N3 (B), N7 R: Die Zeichnung der Heftseite (SheetDrawing), scharf, 80 %, fest am Bildschirm,
## über dem Grund und unter Wand-Tönung und Boden (die liegen im Raum). Kein Maskieren im Feld mehr:
## Der Boden deckt die Zeichnung dort ab.
func _add_drawing(tex: Texture2D, fit: String, level_id: String = "") -> Layer:
	if tex == null:
		return null
	var l := DrawingLayer.new()
	l.name = "SheetDrawing"
	l.tex = tex
	l.fit = fit
	l.level_id = level_id
	l.modulate.a = SheetDrawing.ALPHA_OUT
	add_child(l)
	return l

func _resize() -> void:
	# Das Signal kann beim Szenenwechsel nach dem Entfernen noch kommen.
	if not is_inside_tree():
		return
	for l: Layer in [back, drawing, eater, middle, boss, front, pencil, dark]:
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
	for l: Layer in [back, drawing, eater, middle, boss, front, pencil, dark]:
		if l == null:
			continue
		l.place(_shift)
		if l.material != null:
			(l.material as ShaderMaterial).set_shader_parameter("field",
				Vector4(mid.x, mid.y, _field.x, _field.y))

## Eine Ebene. Sie hält ihre Textur selbst fest (`_draw` tut das nicht).
##   cover  deckt den Schirm, mittig; bewegt sich in beide Richtungen
##   breite_oben  auf voller Breite, oben und rechts bündig (Lauf N8: der große Tintenfresser)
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
	## Lauf N7 R: Höhe des Bildes, nach der „cover“ rechnet, wenn das Bild nur ein Ausschnitt eines
	## größeren Bildes ist (Tintenfresser: 1080 x 560 aus 1080 x 1920). 0 = die eigene Höhe.
	var ref_h := 0.0

	func _k() -> float:
		var ts := tex.get_size()
		var k := view.x / ts.x
		if fit != "split" and fit != "breite_oben":
			k = maxf(k, view.y / (ref_h if ref_h > 0.0 else ts.y))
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
			"breite_oben":
				# Lauf N8: volle Bildschirmbreite, oben und rechts bündig (der Tintenfresser von w01_12)
				draw_texture_rect(tex, Rect2(view.x - w, 0.0, w, ts.y * k), false)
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
		draw_texture_rect(tex, SheetDrawing.n7_rect(view, tex.get_size()), false)
