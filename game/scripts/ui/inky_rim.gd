class_name InkyRim
extends Node2D

## Lauf N5, Strang S (Teil 1.6): Papierrand um Inky auf Level- und Weltkarte (die Knoten sind schwarz wie
## er). Der Rand folgt der FORM des Skins, nicht der des Inky-Bilds: Beim Frosch fehlt Inkys Kopf (der
## Skin-Shader schneidet ihn an der Halslinie ab, der Froschkopf ist ein eigenes Bild). Vorher wuchs der Rand
## um den abgeschnittenen Inky-Kopf und stand als blasser Umriss des alten Inky hinter dem Frosch.
## Jetzt: Der Rand des Körpers rechnet die Halslinie mit (dieselben Uniforms `hals_*` wie das Material des
## Körpers, jedes Bild nachgeführt), und der Froschkopf bekommt seinen eigenen Rand (`HeadRim`).
## Alle anderen Skins haben Inkys Form: der Rand ist wie bisher.
## Lauf N6 (Teil 4.4): Eigene Tinte trägt ein Bambusblatt an der Kapuzenspitze, das der Shader des Skins über das
## Bild hinaus zeichnet (shaders/skins/tusche.gdshader, `leaf`). Der Rand rechnet das Blatt mit (Uniform `tip`,
## dieselbe Form wie im Skin-Shader, jedes Bild nachgeführt): Er schließt das Blatt ein, es ragt nicht mehr
## über das Papier. Neun Leben hat eigene Bilder mit Ohren und Schwanz im Bild: Der Rand folgt ihnen ohne Zutun.

const SHADER_CODE := "
shader_type canvas_item;
uniform vec4 paper : source_color;
uniform vec2 hals_p = vec2(40.0, 58.0);
uniform vec2 hals_n = vec2(0.0, -1.0);
uniform vec2 hals_t = vec2(-60.0, 60.0);
uniform vec2 hals_k = vec2(0.0, 0.0);
uniform float hals_an = 0.0;
uniform float reach_px = 4.0;
uniform vec2 tip = vec2(-100.0, -100.0);
// Bambusblatt von Eigene Tinte (Form wie in shaders/skins/tusche.gdshader): Deckkraft im 96er-Bild.
float leaf_at(vec2 px) {
	if (tip.x < -50.0) {
		return 0.0;
	}
	const float LEN = 11.5;
	const vec2 DIR = vec2(0.9063, -0.4226);
	vec2 p = px - (tip + vec2(-0.5, 1.2));
	float along = dot(p, DIR);
	float across = dot(p, vec2(-DIR.y, DIR.x));
	float t = along / LEN;
	if (t < -0.05 || t > 1.05) {
		return 0.0;
	}
	float w = 2.3 * pow(sin(3.14159 * clamp(t, 0.0, 1.0)), 0.75) + 0.25;
	return clamp((w - abs(across)) / 0.7, 0.0, 1.0) * step(-0.02, t) * step(t, 1.02);
}
float cut_at(vec2 px) {
	vec2 d = px - hals_p;
	float above = dot(d, hals_n);
	float t = dot(d, vec2(-hals_n.y, hals_n.x));
	float lim = 0.0;
	float on = 1.0;
	if (t < hals_t.x) {
		on = hals_k.x < 0.0 ? 0.0 : 1.0;
		lim = -(hals_t.x - t) * max(hals_k.x, 0.0);
	}
	if (t > hals_t.y) {
		on = hals_k.y < 0.0 ? 0.0 : 1.0;
		lim = -(t - hals_t.y) * max(hals_k.y, 0.0);
	}
	return smoothstep(lim - 0.3, lim + 0.3, above) * on * hals_an;
}
void fragment() {
	vec4 reg = REGION_RECT;
	if (reg.z <= 0.0 || reg.w <= 0.0) {
		reg = vec4(0.0, 0.0, 1.0, 1.0);
	}
	float a = 0.0;
	for (int r = 0; r < 2; r++) {
		float rad = reach_px * (r == 0 ? 1.0 : 0.5);
		for (int i = 0; i < 16; i++) {
			float w = 6.2831853 * float(i) / 16.0;
			vec2 uv = UV + vec2(cos(w), sin(w)) * rad * TEXTURE_PIXEL_SIZE;
			float na = texture(TEXTURE, uv).a;
			if (hals_an > 0.0) {
				na *= 1.0 - cut_at((uv - reg.xy) / reg.zw * 96.0);
			}
			if (tip.x > -50.0) {
				na = max(na, leaf_at((uv - reg.xy) / reg.zw * 96.0));
			}
			a = max(a, na);
		}
	}
	COLOR = vec4(paper.rgb, a);
}
"

static var _shader: Shader

var spr: AnimatedSprite2D
var body: AnimatedSprite2D
var head_rim: AnimatedSprite2D
var _mat: ShaderMaterial

## Hängt den Rand (Knoten „Rim“) hinter `p_spr`. Nach SkinFx.attach aufzurufen (der Frosch-Effekt ist dann da).
static func attach(p_spr: AnimatedSprite2D) -> InkyRim:
	var r := InkyRim.new()
	r.name = "Rim"
	r.show_behind_parent = true
	r.spr = p_spr
	p_spr.add_child(r)
	return r

static func _material() -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("paper", UiKit.COLOR_PAPER)
	return m

func _ready() -> void:
	body = AnimatedSprite2D.new()
	body.name = "Koerper"
	body.sprite_frames = spr.sprite_frames
	body.offset = spr.offset
	body.centered = spr.centered
	_mat = _material()
	body.material = _mat
	add_child(body)
	var fx := SkinFx.of(spr)
	if fx != null and fx.has_method("head_sprite"):
		var head: AnimatedSprite2D = fx.call("head_sprite")
		if head != null:
			head_rim = AnimatedSprite2D.new()
			head_rim.name = "HeadRim"
			head_rim.sprite_frames = head.sprite_frames
			head_rim.animation = head.animation
			head_rim.stop()
			head_rim.centered = head.centered
			head_rim.offset = head.offset
			head_rim.texture_filter = head.texture_filter
			head_rim.material = _material()
			add_child(head_rim)
	process_priority = 200   # nach dem Effekt des Frosches (100): sein Kopf ist dann schon gesetzt
	set_process(true)
	_sync()

func _process(_delta: float) -> void:
	_sync()

func _sync() -> void:
	if spr == null or body == null:
		return
	if body.animation != spr.animation:
		body.animation = spr.animation
	body.frame = spr.frame
	body.flip_h = spr.flip_h
	# Das Blatt von Eigene Tinte: die Kapuzenspitze dieses Bildes steht im Material des Körpers.
	var tip: Variant = null
	if spr.material is ShaderMaterial:
		tip = (spr.material as ShaderMaterial).get_shader_parameter("tip")
	_mat.set_shader_parameter("tip", tip if tip is Vector2 else Skins.NO_TIP)
	var fx := SkinFx.of(spr)
	if fx != null and fx.has_method("cut_params"):
		var p: Dictionary = fx.call("cut_params")
		for k: String in p:
			_mat.set_shader_parameter(k, p[k])
	if head_rim != null:
		var head: AnimatedSprite2D = fx.call("head_sprite")
		head_rim.visible = head.visible
		head_rim.position = head.position
		head_rim.rotation = head.rotation
		head_rim.scale = head.scale
		head_rim.frame = head.frame
		(head_rim.material as ShaderMaterial).set_shader_parameter("reach_px", 4.0 / maxf(absf(head.scale.x), 0.01))
