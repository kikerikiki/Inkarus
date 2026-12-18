class_name EraserFx
extends Node2D

## Lauf N12, Strang B1: Ein Echo geht im Radiergummi verloren. Der Radiergummi (der Streifen der Zelle)
## wischt zweimal kurz hin und her (`WIPE_TIME`, 0,35 s), das Echo verblasst dabei von einer Seite her,
## ein paar Radierkrümel bleiben liegen und blenden nach `CRUMB_HOLD` (1 s) aus. Reine Darstellung:
## Der Regelzustand hat das Echo schon verloren. `LevelAnimator.cancel()` räumt die Effekte ab, dabei
## kommt der Radiergummi (`_exit_tree`) an seinen Platz zurück. Bei „Bewegung reduzieren“ steht der
## Radiergummi still und das Echo blendet nur aus, die Krümel liegen trotzdem da.

const WIPE_TIME := 0.35
const CRUMB_HOLD := 1.0
const CRUMB_FADE := 0.35
const SWING := 0.22          # Ausschlag in Zellbreiten
const CRUMBS := 8
const FADE_SHADER := "
shader_type canvas_item;
uniform float p = 0.0;       // 0 = ganz da, 1 = ganz weg
uniform float dir = 1.0;     // +1: von rechts her weg, -1: von links her
uniform float half_width = 34.0;
uniform float soft = 0.4;
uniform sampler2D grp : hint_screen_texture, filter_linear;
varying float lx;
void vertex() { lx = VERTEX.x; }
void fragment() {
	float t = clamp(lx / (2.0 * half_width) * dir + 0.5, 0.0, 1.0);
	float front = p * (1.0 + soft);
	float gone = smoothstep(1.0 - front, 1.0 - front + soft, t);
	vec4 c = texture(grp, SCREEN_UV);
	COLOR = vec4(c.rgb, c.a * (1.0 - gone));
}
"

static var _shader: Shader

var _strip: Node2D
var _strip_home := Vector2.ZERO
var _group: CanvasGroup
var _mat: ShaderMaterial
var _crumbs: Array[Node2D] = []

## Spielt den Wisch auf `cell` von `room`. `anim` räumt der Animator mit seinen Effekten auf
## (`scene.effects`). Gibt den Effekt zurück (Tests).
static func play(scene: PuzzleLevelScene, room: RoomView, cell: Vector2i, facing: int) -> EraserFx:
	var fx := EraserFx.new()
	fx.name = "EraserFx"
	fx.position = room.cell_center(cell)
	fx.z_index = 19
	scene.effects.add_child(fx)
	fx._start(room, cell, facing)
	return fx

func _start(room: RoomView, cell: Vector2i, facing: int) -> void:
	var cs := PuzzleGrid.CELL_SIZE
	var calm := bool(GameState.setting("reduce_motion"))
	var dir := -float(facing) if facing != 0 else 1.0   # von der Rückseite des Echos her
	# das Echo, schon nass und stehend, in einer Gruppe mit Verblassen von der Seite
	_group = CanvasGroup.new()
	_group.fit_margin = 8.0
	_mat = ShaderMaterial.new()
	if _shader == null:
		_shader = Shader.new()
		_shader.code = FADE_SHADER
	_mat.shader = _shader
	_mat.set_shader_parameter("dir", dir)
	_mat.set_shader_parameter("half_width", cs * 0.5)
	_group.material = _mat
	add_child(_group)
	var echo := EchoSprite.make(facing)
	_group.add_child(echo)
	echo.settle(true)
	echo.drops.visible = false
	# der Radiergummi der Zelle (Streifen im Raum)
	_strip = _find_strip(room, cell)
	if _strip != null:
		_strip_home = _strip.position
	var tw := create_tween()
	if calm:
		tw.tween_method(_set_p, 0.0, 1.0, 0.2)
	else:
		tw.tween_method(_set_p, 0.0, 1.0, WIPE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		if _strip != null:
			# hin, her, hin, zurück in die Mitte: zwei Wischer
			var seq := create_tween()
			var a := cs * SWING
			for x: float in [a, -a, a, 0.0]:
				seq.tween_property(_strip, "position:x", _strip_home.x + x, WIPE_TIME / 4.0) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_make_crumbs(cs, calm)
	# nach dem Wisch: Echo-Gruppe weg, Krümel eine Sekunde liegen lassen, ausblenden, fertig
	var end := create_tween()
	end.tween_interval(WIPE_TIME if not calm else 0.2)
	end.tween_callback(_wiped)
	end.tween_interval(CRUMB_HOLD)
	end.tween_callback(_fade_crumbs)
	end.tween_interval(CRUMB_FADE + 0.02)
	end.tween_callback(queue_free)

func _set_p(v: float) -> void:
	if _mat != null:
		_mat.set_shader_parameter("p", v)

func _wiped() -> void:
	if _group != null:
		_group.queue_free()
		_group = null
	_restore()

func _restore() -> void:
	if _strip != null and is_instance_valid(_strip):
		_strip.position = _strip_home

func _exit_tree() -> void:
	_restore()

func _make_crumbs(cs: float, calm: bool) -> void:
	for i in CRUMBS:
		var c := Crumb.new()
		var h1 := WallPainter._h01(i, 31, 7)
		var h2 := WallPainter._h01(i, 17, 11)
		var h3 := WallPainter._h01(i, 5, 23)
		# vor dem Radiergummi und rechts und links daneben, auf dem Boden der Zelle
		var side := -1.0 if i % 2 == 0 else 1.0
		var spot := Vector2(side * cs * (0.28 + 0.4 * h1) * (0.6 + 0.4 * float(i) / float(CRUMBS)),
			cs * (0.4 + 0.07 * h2))
		c.rot = (h3 - 0.5) * 1.6
		c.size = Vector2(6.0 + 3.0 * h2, 3.6 + 1.6 * h1)
		c.position = spot
		c.z_index = -1
		c.modulate.a = 0.0
		add_child(c)
		_crumbs.append(c)
		var t0 := 0.04 + WIPE_TIME * 0.7 * h1 if not calm else 0.02 * float(i)
		var tw := c.create_tween()
		tw.tween_interval(t0)
		tw.tween_property(c, "modulate:a", 1.0, 0.04)
		if not calm:
			c.position = spot + Vector2((h3 - 0.5) * 8.0, -cs * 0.28)
			tw.parallel().tween_property(c, "position", spot, 0.16) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _fade_crumbs() -> void:
	for c in _crumbs:
		if is_instance_valid(c):
			c.create_tween().tween_property(c, "modulate:a", 0.0, CRUMB_FADE)

## Der Streifen des Radiergummis auf der Zelle im Element-Halter des Raums.
static func _find_strip(room: RoomView, cell: Vector2i) -> Node2D:
	var holder := room.get_node_or_null("Elements")
	if holder == null:
		return null
	var at := room.cell_center(cell)
	for n in holder.get_children():
		if n is StripSprite and (n as StripSprite).strip == "radiergummi" \
				and n.position.distance_to(at) < 2.0:
			return n
	return null

## Ein Krümel: kleines rosa Stück mit dünnem Rand in `dunkel` der Welt 1.
class Crumb:
	extends Node2D
	var rot := 0.0
	var size := Vector2(5, 3)

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, rot, Vector2.ONE)
		var r := Rect2(-size * 0.5, size)
		draw_rect(r.grow(0.9), Color(N7Stil.dunkel(1), 0.85))
		draw_rect(r, Color(0.93, 0.58, 0.64))
