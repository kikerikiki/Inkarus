class_name MapBurn
extends Node2D

## Lauf N5, Strang M (5.1): Auf der Levelkarte von Welt 2 brennt die Schriftrolle.
## Je mehr Level der Welt geschafft sind (Anteil = geschaffte / 13), desto mehr
## von der Rolle ist weg: von den Rändern und den vorhandenen Brandlöchern aus,
## mit verkohltem braunem Rand, leichtem Glutschimmer (flackert sanft) und dem
## dunklen Grund dahinter.
##
## Fest je Anteil: Ein Feld (R8-Bild, eine Zelle = 8 px der Karte) sagt für jeden
## Ort, wann er brennt (0 = schon verbrannt, 1 = nie). Es wird einmal gerechnet,
## aus Abstand zu Rand und Brandlöchern plus festem Rauschen, und dann nach Rang
## geordnet. Der Anteil schiebt nur die Schwelle (`level * REACH`): Alles, was bei
## 4 von 13 brennt, brennt auch bei 5 von 13 (gleiches Muster jedes Mal, weich
## überblendbar). Gezeichnet wird in einem Shader, nichts pro Bild in GDScript.
##
## Nie verbrannt: ein Streifen von 60 px um den Weg und um jeden Level-Klecks
## (Feld = 1 dort; die Zellen im Umkreis sind um anderthalb Zellen größer
## geschützt, damit auch die Zwischenwerte beim Glätten nicht brennen).

const WORLD := 2
const CELL := 8.0
const PROTECT := 60.0
## Anteil der brennbaren Fläche, der bei 13 von 13 verbrannt ist.
const REACH := 0.72
const TOTAL := 13
const HOLES := "res://textures/map/w2_brandloecher.png"
const FADE_SECONDS := 1.6
## Bis hierhin (Feld) gilt eine Zelle als brennbar; darüber nie.
const NEVER := 0.99

const SHADER := "
shader_type canvas_item;
uniform sampler2D field : filter_linear, repeat_disable;
uniform float level = 0.0;
uniform float reach = 0.72;
uniform float flicker = 1.0;
uniform vec2 area_px = vec2(720.0, 2800.0);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	float t = level * reach;
	if (t <= 0.0) {
		COLOR = vec4(0.0);
	} else {
		float f = texture(field, UV).r;
		vec2 px = UV * area_px;
		float n = vnoise(px / 41.0) * 0.55 + vnoise(px / 13.0) * 0.45 - 0.5;
		float fn = f + n * 0.045;
		float bw = max(fwidth(fn), 0.0003);
		float d = (t - fn) / bw;            // Abstand zum Brandrand in Pixeln, innen positiv
		float burn = smoothstep(-0.8, 0.8, d);
		float grain = vnoise(px / 5.0);
		vec3 ground = mix(vec3(0.075, 0.052, 0.040), vec3(0.115, 0.080, 0.058), grain);
		// Kohle- und Bräunungsrand vor dem Feuer
		float outside = clamp(-d / 11.0, 0.0, 1.0);
		float char_a = (1.0 - outside) * (1.0 - burn) * smoothstep(-11.0, -1.5, d);
		vec3 scorch = mix(vec3(0.16, 0.075, 0.03), vec3(0.42, 0.25, 0.11), outside);
		// Glut an der Kante, innen
		float wob = 0.5 + 0.5 * sin(TIME * 2.3 + vnoise(px / 17.0) * 9.0) * flicker;
		float pulse = 0.78 + 0.22 * wob;
		float glow = exp(-max(d, 0.0) / 3.2) * burn * pulse;
		vec3 ember = vec3(1.0, 0.43, 0.10);
		vec3 col = mix(ground, ember, clamp(glow * 0.85, 0.0, 1.0));
		float a = burn;
		col = mix(scorch, col, burn);
		a = max(a, char_a * 0.92);
		COLOR = vec4(col, a);
	}
}
"

## Zum Anschauen und für Tests.
var level := 0.0:
	set(v):
		level = clampf(v, 0.0, 1.0)
		if _mat != null:
			_mat.set_shader_parameter("level", level)
var area := Vector2(720, 2800)
var field: Image

var _mat: ShaderMaterial
var _tween: Tween
static var _shader: Shader
static var _cache: Dictionary = {}

## Anteil: geschaffte Level von 13 (nie über 1).
static func share(done: int) -> float:
	return clampf(float(done) / float(TOTAL), 0.0, 1.0)

static func shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	return _shader

# ---------------------------------------------------------------- Rechnen (rein)

## Das Feld für eine Fläche `area` (Karte, oben links = 0/0): `holes` ist die Maske der
## Brandlöcher (255 = Loch) in Bildkoordinaten, `hole_v(y)` sagt, welche Bildzeile (0..1)
## in Höhe y der Fläche liegt (das Weltbild ist gespiegelt gestapelt, siehe
## MapGround.back_v). `rects`: Flächen, die nie brennen (Klecks samt Inhalt),
## `lines`: Wege (Linienzüge); um beides 60 px.
static func build_field(p_area: Vector2, holes: Image, hole_v: Callable, rects: Array,
		lines: Array) -> Image:
	var key := _key(p_area, rects, lines)
	if _cache.has(key):
		return _cache[key]
	var img := _build(p_area, holes, hole_v, rects, lines)
	if _cache.size() > 6:
		_cache.clear()
	_cache[key] = img
	return img

static func _key(p_area: Vector2, rects: Array, lines: Array) -> String:
	var h := hash([p_area, rects, lines])
	return "%d x %d / %d" % [int(p_area.x), int(p_area.y), h]

static func _build(p_area: Vector2, holes: Image, hole_v: Callable, rects: Array,
		lines: Array) -> Image:
	var gw := maxi(2, int(ceilf(p_area.x / CELL)))
	var gh := maxi(2, int(ceilf(p_area.y / CELL)))
	var cx := p_area.x / float(gw)
	var cy := p_area.y / float(gh)
	var n := gw * gh
	var d := PackedFloat32Array()
	d.resize(n)
	var hole := PackedByteArray()
	hole.resize(n)
	var prot := PackedByteArray()
	prot.resize(n)
	# Rand und Löcher sind die Quellen
	var hw := holes.get_width()
	var hh := holes.get_height()
	for j in gh:
		var y := (float(j) + 0.5) * cy
		var v: float = hole_v.call(y)
		var hy := clampi(int(v * float(hh)), 0, hh - 1)
		for i in gw:
			var x := (float(i) + 0.5) * cx
			var k := j * gw + i
			d[k] = minf(minf(x, p_area.x - x), minf(y, p_area.y - y))
			var hx := clampi(int(x / p_area.x * float(hw)), 0, hw - 1)
			if holes.get_pixel(hx, hy).r > 0.5:
				hole[k] = 1
				d[k] = 0.0
	# Abstand zu den Quellen (Fasenabstand in zwei Durchgängen, in px)
	var ax := cx
	var ay := cy
	var ad := sqrt(ax * ax + ay * ay)
	for j in gh:
		for i in gw:
			var k := j * gw + i
			var v := d[k]
			if i > 0:
				v = minf(v, d[k - 1] + ax)
			if j > 0:
				v = minf(v, d[k - gw] + ay)
				if i > 0:
					v = minf(v, d[k - gw - 1] + ad)
				if i < gw - 1:
					v = minf(v, d[k - gw + 1] + ad)
			d[k] = v
	for j in range(gh - 1, -1, -1):
		for i in range(gw - 1, -1, -1):
			var k := j * gw + i
			var v := d[k]
			if i < gw - 1:
				v = minf(v, d[k + 1] + ax)
			if j < gh - 1:
				v = minf(v, d[k + gw] + ay)
				if i < gw - 1:
					v = minf(v, d[k + gw + 1] + ad)
				if i > 0:
					v = minf(v, d[k + gw - 1] + ad)
			d[k] = v
	# Schutz: Umkreis um Wege und Klecks
	var r := PROTECT + 1.5 * maxf(cx, cy)
	var rough := FastNoiseLite.new()
	rough.seed = 99
	rough.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	rough.frequency = 1.0 / 60.0
	for rc: Rect2 in rects:
		_stamp_rect(prot, gw, gh, cx, cy, rc, r, rough)
	for line: PackedVector2Array in lines:
		for s in range(1, line.size()):
			var a := line[s - 1]
			var b := line[s]
			var steps := maxi(1, int(ceilf(a.distance_to(b) / (CELL * 2.0))))
			for q in steps + 1:
				_stamp_disc(prot, gw, gh, cx, cy, a.lerp(b, float(q) / float(steps)), r)
	# festes Rauschen macht die Front unregelmäßig
	var noise := FastNoiseLite.new()
	noise.seed = 20261216
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 1.0 / 170.0
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 2
	noise.fractal_lacunarity = 3.0
	noise.fractal_gain = 0.4
	var raw := PackedFloat32Array()
	raw.resize(n)
	var order := PackedFloat32Array()
	for j in gh:
		for i in gw:
			var k := j * gw + i
			var x := (float(i) + 0.5) * cx
			var y := (float(j) + 0.5) * cy
			raw[k] = d[k] + noise.get_noise_2d(x, y) * 100.0
			if hole[k] == 0 and prot[k] == 0:
				order.append(raw[k])
	order.sort()
	var img := Image.create(gw, gh, false, Image.FORMAT_R8)
	var m := float(order.size())
	for j in gh:
		for i in gw:
			var k := j * gw + i
			var f := 1.0
			if prot[k] != 0:
				f = 1.0
			elif hole[k] != 0:
				f = 0.0
			else:
				f = clampf((float(order.bsearch(raw[k])) + 0.5) / m, 0.0, NEVER)
			img.set_pixel(i, j, Color(f, 0, 0, 1))
	return img

static func _stamp_disc(prot: PackedByteArray, gw: int, gh: int, cx: float, cy: float, c: Vector2,
		r: float) -> void:
	var i0 := maxi(0, int(floorf((c.x - r) / cx)))
	var i1 := mini(gw - 1, int(ceilf((c.x + r) / cx)))
	var j0 := maxi(0, int(floorf((c.y - r) / cy)))
	var j1 := mini(gh - 1, int(ceilf((c.y + r) / cy)))
	var r2 := r * r
	for j in range(j0, j1 + 1):
		var dy := (float(j) + 0.5) * cy - c.y
		for i in range(i0, i1 + 1):
			var dx := (float(i) + 0.5) * cx - c.x
			if dx * dx + dy * dy <= r2:
				prot[j * gw + i] = 1

## Abgerundeter Streifen um ein Rechteck: Zellen, deren Mittelpunkt höchstens `r` (plus ein
## leichtes, festes Ausfransen von 0 bis 16 px nach außen) vom Rechteck entfernt ist.
static func _stamp_rect(prot: PackedByteArray, gw: int, gh: int, cx: float, cy: float, rc: Rect2,
		r: float, rough: FastNoiseLite) -> void:
	var reach := r + 16.0
	var i0 := maxi(0, int(floorf((rc.position.x - reach) / cx)))
	var i1 := mini(gw - 1, int(ceilf((rc.end.x + reach) / cx)))
	var j0 := maxi(0, int(floorf((rc.position.y - reach) / cy)))
	var j1 := mini(gh - 1, int(ceilf((rc.end.y + reach) / cy)))
	for j in range(j0, j1 + 1):
		var y := (float(j) + 0.5) * cy
		var dy := maxf(maxf(rc.position.y - y, y - rc.end.y), 0.0)
		for i in range(i0, i1 + 1):
			var x := (float(i) + 0.5) * cx
			var dx := maxf(maxf(rc.position.x - x, x - rc.end.x), 0.0)
			var lim := r + (rough.get_noise_2d(x, y) * 0.5 + 0.5) * 16.0
			if dx * dx + dy * dy <= lim * lim:
				prot[j * gw + i] = 1

## Feld an einem Ort der Fläche (bilinear wie der Shader, ohne Rauschen).
static func field_at(img: Image, p_area: Vector2, p: Vector2) -> float:
	var gw := img.get_width()
	var gh := img.get_height()
	var u := clampf(p.x / p_area.x * float(gw) - 0.5, 0.0, float(gw - 1))
	var v := clampf(p.y / p_area.y * float(gh) - 0.5, 0.0, float(gh - 1))
	var i := mini(int(u), gw - 2)
	var j := mini(int(v), gh - 2)
	var fx := u - float(i)
	var fy := v - float(j)
	var a := lerpf(img.get_pixel(i, j).r, img.get_pixel(i + 1, j).r, fx)
	var b := lerpf(img.get_pixel(i, j + 1).r, img.get_pixel(i + 1, j + 1).r, fx)
	return lerpf(a, b, fy)

## Ist der Ort bei diesem Anteil verbrannt? (Kern, ohne den Shader-Rauschzusatz.)
static func burned(img: Image, p_area: Vector2, p: Vector2, p_level: float) -> bool:
	return field_at(img, p_area, p) < p_level * REACH

# ---------------------------------------------------------------- Anzeige

## `origin`: oben links der Fläche im Inhalt der Karte.
func setup(p_origin: Vector2, p_area: Vector2, p_field: Image) -> void:
	name = "Burn"
	show_behind_parent = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR      # das Feld wird glatt überblendet
	position = p_origin
	area = p_area
	field = p_field
	var tex := ImageTexture.create_from_image(field)
	_mat = ShaderMaterial.new()
	_mat.shader = shader()
	_mat.set_shader_parameter("field", tex)
	_mat.set_shader_parameter("reach", REACH)
	_mat.set_shader_parameter("area_px", area)
	_mat.set_shader_parameter("level", level)
	_mat.set_shader_parameter("flicker", 0.0 if ObjectArt.reduced() else 1.0)
	material = _mat
	_tex = tex
	queue_redraw()

var _tex: ImageTexture

func _draw() -> void:
	if _tex != null:
		draw_texture_rect(_tex, Rect2(Vector2.ZERO, area), false)

## Stellt den Anteil ein; `seconds` > 0 blendet weich über (nicht bei „Bewegung reduzieren“).
func show_level(target: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	if seconds <= 0.0 or ObjectArt.reduced() or not is_inside_tree():
		level = target
		return
	_tween = create_tween()
	_tween.tween_property(self, "level", target, seconds).set_trans(Tween.TRANS_SINE) \
		.set_ease(Tween.EASE_IN_OUT)

func is_fading() -> bool:
	return _tween != null and _tween.is_running()
