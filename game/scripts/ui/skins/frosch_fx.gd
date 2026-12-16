extends SkinFx

## Effekt des Skins Frosch (Lauf S1, Strang 2): Inkys Kopf ist weg, ein Froschkopf sitzt am Hals.
## Der Shader (shaders/skins/frosch.gdshader) blendet alles über der Halslinie aus; die Linie
## und der Ankerpunkt je Bild jeder Animation stehen in data/frosch_hals.json
## (tools/dev/make_frosch_hals.py misst sie, wie data/inky_eye.json das Auge; verdrehte Posen:
## tools/dev/frosch_hals_hand.py). Der Kopf (`frosch_kopf`, 4 Bilder, 256 x 200; Bild 1 offen,
## 2 bis 4 geschlossen) steht mit dem Boden seiner Grafik auf dem Hals, dreht mit der Neigung
## des Halses (Fall, Tod) und wird dort kleiner, wo Inky sich duckt oder liegt.
## Er blinzelt alle 2,5 bis 4 s. „Bewegung reduzieren“: kein Blinzeln, Augen offen.
## Die Ebene der Merkmale (Welt 2: angesengter, Welt 4: nasser Umhang) bekommt dieselbe
## Halslinie (shaders/skins/frosch_ebene.gdshader), sonst ragte sie über den Hals hinaus.
## Träne (Welt 4/5, nach Welt 3 in Menüs): Sie sitzt unter dem großen Froschauge
## (tear_point) statt am Auge des Inky-Bilds, das es nicht mehr gibt.
## Texturen: textures/player/skins/frosch/.

const HALS_FILE := "res://data/frosch_hals.json"
const HEAD_TEX := "res://textures/player/skins/frosch/frosch_kopf.png"
const EBENE_SHADER := "res://shaders/skins/frosch_ebene.gdshader"
## großes Auge im Kopfbild (Mitte, Radius in Pixeln der Grafik)
const EYE := Vector2(119.0, 59.0)
const EYE_R := 25.0
## Der Kopf steht ein Pixel (96er-Bild) tief in den Körper, damit am Hals nie ein Spalt bleibt.
const OVERLAP := 1.0
const BLINK_EVERY := Vector2(2.5, 4.0)
const BLINK_TIME := 0.20

static var _hals: Dictionary = {}

var head: AnimatedSprite2D
var _anchor_tex := Vector2(110.5, 199.0)
var _head_k := 0.205
var _ebene: ShaderMaterial
var _cut: Dictionary = {"hals_an": 0.0}
var _next_blink := 3.0
var _blink := -1.0
var _rng := RandomNumberGenerator.new()
var _applied_anim: StringName = &""
var _applied_frame := -1

## Die Messdaten (einmal geladen): {anim: [[x, y, rot, lo, hi, s, an] | null, ...]}.
static func table() -> Dictionary:
	if _hals.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(HALS_FILE))
		if parsed is Dictionary:
			_hals = parsed
	return _hals

## Eintrag für Bild `frame` der Animation `anim` oder null (Bild ohne Kopf / ohne Daten).
## Animationen ohne eigene Messung (zum Beispiel ink_shot) benutzen den Stand von idle.
static func record(anim: StringName, frame: int) -> Variant:
	var t := table()
	var key := str(anim)
	if not t.has(key):
		key = "idle"
		frame = 0
	var arr: Array = t.get(key, [])
	if frame < 0 or frame >= arr.size() or arr[frame] == null:
		return null
	return arr[frame]

func _setup() -> void:
	behind = false
	animates = true
	_rng.randomize()
	_next_blink = _rng.randf_range(BLINK_EVERY.x, BLINK_EVERY.y)
	var t := table()
	if t.has("kopf_anker"):
		_anchor_tex = Vector2(float(t["kopf_anker"][0]), float(t["kopf_anker"][1]))
	_head_k = float(t.get("kopf_s", _head_k))
	head = AnimatedSprite2D.new()
	head.name = "Froschkopf"
	head.sprite_frames = SkinFx.strip(HEAD_TEX, 4, 1.0, false)
	head.animation = "a"
	head.centered = false
	head.offset = -_anchor_tex
	head.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	head.visible = false
	add_child(head)
	head.stop()
	head.frame = 0
	own_material()
	_swap_ebene()
	# als Letzter in jedem Bild: Inkys Bild hat sich dann schon geändert
	process_priority = 100
	_apply(spr.animation, source_frame())

## Die Ebene der Merkmale (Welt 2, 4) bekommt die Halslinie auch.
func _swap_ebene() -> void:
	var traits := spr.get_node_or_null("Merkmale")
	if traits == null:
		return
	var overlay: Variant = traits.get("overlay")
	if not (overlay is AnimatedSprite2D) or not ((overlay as AnimatedSprite2D).material is ShaderMaterial):
		return
	var old := (overlay as AnimatedSprite2D).material as ShaderMaterial
	_ebene = ShaderMaterial.new()
	_ebene.shader = load(EBENE_SHADER)
	for p: String in ["mode", "ink", "frame_h", "y_top", "fig_top"]:
		_ebene.set_shader_parameter(p, old.get_shader_parameter(p))
	(overlay as AnimatedSprite2D).material = _ebene

func _unit() -> float:
	return _frame_size.y / FRAME

func _set_cut(on: float, p := Vector2.ZERO, n := Vector2(0.0, -1.0), t := Vector2(-60.0, 60.0), k := Vector2.ZERO) -> void:
	_cut = {"hals_an": on, "hals_p": p, "hals_n": n, "hals_t": t, "hals_k": k}
	for m: ShaderMaterial in [_own, _ebene]:
		if m == null:
			continue
		m.set_shader_parameter("hals_an", on)
		m.set_shader_parameter("hals_p", p)
		m.set_shader_parameter("hals_n", n)
		m.set_shader_parameter("hals_t", t)
		m.set_shader_parameter("hals_k", k)

## Wie tief der Kopf in den Körper reicht (96er-Einheiten): Eintrag 10, sonst OVERLAP.
static func _depth(r: Array) -> float:
	return float(r[9]) if r.size() > 9 else OVERLAP

## Halslinie und Kopf für Bild `frame` von `anim` einstellen.
func _apply(anim: StringName, frame: int) -> void:
	_applied_anim = anim
	_applied_frame = frame
	var rec: Variant = record(anim, frame)
	if rec == null:
		head.visible = false
		_set_cut(0.0)
		return
	var r: Array = rec
	var rot := deg_to_rad(float(r[2]))
	var n := Vector2(sin(rot), -cos(rot))
	var k := Vector2(float(r[7]) if r.size() > 7 else 0.0, float(r[8]) if r.size() > 8 else 0.0)
	_set_cut(float(r[6]), Vector2(float(r[0]), float(r[1])), n, Vector2(float(r[3]), float(r[4])), k)
	var s := float(r[5])
	head.visible = int(r[6]) == 1
	head.rotation = rot
	var hk := _head_k * s * _unit()
	head.scale = Vector2(hk, hk)
	head.position = at96(Vector2(float(r[0]), float(r[1]))) - n * _depth(r) * _unit()

func _on_frame(anim_name: StringName, src_frame: int) -> void:
	_apply(anim_name, src_frame)

func _on_reduced(is_reduced_now: bool) -> void:
	_blink = -1.0
	if is_reduced_now:
		head.frame = 0

func _process(delta: float) -> void:
	super._process(delta)
	# Sicherheitsnetz: Wechselt Inkys Bild nach dem Effekt in diesem Bild, holt der nächste Lauf nach.
	var an := spr.animation
	var fr := source_frame()
	if an != _applied_anim or fr != _applied_frame:
		_apply(an, fr)

func _tick(delta: float) -> void:
	if not head.visible:
		return
	if _blink >= 0.0:
		_blink += delta
		if _blink >= BLINK_TIME:
			_blink = -1.0
			head.frame = 0
			_next_blink = _rng.randf_range(BLINK_EVERY.x, BLINK_EVERY.y)
		else:
			head.frame = 1 + mini(2, int(_blink / BLINK_TIME * 3.0))
		return
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink = 0.0
		head.frame = 1

## Die Träne sitzt unter dem großen Froschauge (96er-Bild). Kein Kopf in diesem Bild: keine Träne.
func tear_point(anim_name: StringName, src_frame: int) -> Variant:
	var rec: Variant = record(anim_name, src_frame)
	if rec == null or int((rec as Array)[6]) == 0:
		return Vector3.INF
	var r: Array = rec
	var rot := deg_to_rad(float(r[2]))
	var n := Vector2(sin(rot), -cos(rot))
	var k := _head_k * float(r[5])           # Einheiten je Grafikpixel, bezogen auf ein 96er-Bild
	var neck := Vector2(float(r[0]), float(r[1])) - n * _depth(r)
	var e := (EYE - _anchor_tex) * k
	var p := neck + e.rotated(rot)
	return Vector3(p.x, p.y, EYE_R * k)

## Lauf N5 (Teil 1.6): Der Papierrand auf den Karten (InkyRim) folgt der Form des Frosches: Er rechnet
## dieselbe Halslinie mit (Uniforms hals_*) und umrandet den Froschkopf für sich.
func cut_params() -> Dictionary:
	return _cut

func head_sprite() -> AnimatedSprite2D:
	return head

## Für InkyStill (Skin-Wechsel): der Teil des Effekts, der zur Figur gehört. Alles andere am
## Effekt wird für den Umriss ausgeblendet. Der Kopf bleibt dafür ein Kind-Knoten des Effekts.
func still_part() -> Node:
	return head
