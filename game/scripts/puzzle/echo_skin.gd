class_name EchoSkin
extends RefCounted

## Echos im Stil des Skins (Lauf N3, Teil 5). Mit einem Skin zeichnet der Shader des Skins
## (shaders/skins/<id>.gdshader, im Echo-Modus: `echo`, `echo_dry`, ...) auch die Echos, in
## Farbe und Stil: Origami-Echo gefaltet, Regen-Echo wolkig, Asche-Echo erkaltet.
##
## Gezeichnet wird NICHT laufend: Je Skin werden die Echo-Streifen einmal in eine Textur
## gerechnet (ein SubViewport je Streifen, einmal, im ersten Bild nach dem Anfordern); danach
## sind Echos gewöhnliche Sprites auf diesen Texturen, ohne Material. Die Shader der Skins sind
## teuer (Umriss, Muster, Randabstand), und ein Raum hat viele Echos. Die Bilder sind so groß wie
## die Vorlagen (96 px, Objekte 144 px): Geometrie, Ankerpunkte und Masken bleiben unverändert
## (Masken und Bahnen lesen weiter die Vorlagen, nie diese Texturen).
##
## Der Standard-Inky (`schwarz`) bleibt, wie er ist (echo_tint.gdshader, Skins.echo_material).
##
## Streifen: echo_spawn, echo_dry, echo_dissolve und ink_shot (Ordner textures/player/anim, beim Frosch
## textures/player/skins/frosch/echo), dazu die Objektstreifen altes_echo und echo_nass_form (textures/objects).
## Die Objektstreifen heißen im Spiel `<streifen>@<skin>` (ObjectArt liest sie von hier).
## Wie nass jedes Bild gezeichnet ist, steht in den Tabellen von EchoSprite (DRYING_WET, DISSOLVE_WET).

## Objektstreifen: [Bildzahl, echo_dry, Körperhelligkeit der Vorlage, Faktor auf die Deckkraft]
## altes_echo: grau (0,29) und durchscheinend (0,3 bis 0,5); echo_nass_form: weiß, halb durchsichtig.
const OBJECTS := {
	"altes_echo": [1, 1.0, 0.29, 2.3],
	"echo_nass_form": [4, 0.0, 1.0, 2.0],
}

## id -> {Streifen: {tex, fw, fh, n}}
static var _sets: Dictionary = {}
static var _holders: Array = []

## Gilt für den gewählten Skin der Stil? (Nicht beim Standard-Inky.)
static func active() -> bool:
	return styled(Skins.current_id())

static func styled(id: String) -> bool:
	return Skins.uses_shader(id)

## Name eines Objektstreifens im Spiel: mit Skin `name@skin`, sonst `name` (beim Frosch die Fassung mit Kopf).
static func object_strip(name: String) -> String:
	var base := FroschEcho.strip(name)
	return "%s@%s" % [base, Skins.current_id()] if active() else base

## Wie nass das Bild `i` des Streifens `strip` aus dem Ordner der Animationen gezeichnet wird (1 nass, 0 trocken).
static func wetness(strip: String, i: int) -> float:
	match strip:
		"echo_spawn":
			if i <= EchoSprite.WET_FRAME:
				return 1.0
			return EchoSprite.DRYING_WET[mini(i - EchoSprite.WET_FRAME - 1, EchoSprite.DRYING_WET.size() - 1)]
		"echo_dry":
			return 0.0
		"echo_dissolve":
			return EchoSprite.DISSOLVE_WET[i] if i < EchoSprite.DISSOLVE_WET.size() else 1.0
		_:
			return 1.0

## Die Textur des Bildes `i` von `strip` im Stil des Skins `id`: ein AtlasTexture auf der gebackenen Fläche.
static func cell(id: String, strip: String, i: int) -> AtlasTexture:
	var s: Dictionary = _sheet(id).get(strip, {})
	if s.is_empty():
		return null
	var at := AtlasTexture.new()
	at.atlas = s["tex"]
	at.region = Rect2(i * int(s["fw"]), 0, int(s["fw"]), int(s["fh"]))
	return at

## Die ganze Textur eines Objektstreifens (`name@skin`), für ObjectArt.
static func object_texture(strip: String) -> Texture2D:
	var parts := strip.split("@")
	var s: Dictionary = _sheet(parts[1]).get(parts[0].trim_suffix("_frosch"), {})
	return s["tex"] if not s.is_empty() else null

## Alle gebackenen Streifen eines Skins (für Tests und Belegbilder).
static func strips_of(id: String) -> PackedStringArray:
	return PackedStringArray(_sheet(id).keys())

## Ist die Textur eine gebackene dieses Skins? (Test)
static func is_baked(tex: Texture2D, id: String) -> bool:
	var base: Texture2D = tex
	if tex is AtlasTexture:
		base = (tex as AtlasTexture).atlas
	for s: Dictionary in _sheet(id).values():
		if s["tex"] == base:
			return true
	return false

## Im Voraus rechnen (Szene lädt), damit das erste Echo nicht wartet.
static func warm() -> void:
	if active():
		_sheet(Skins.current_id())

# ---------------------------------------------------------------- Backen

static func _sheet(id: String) -> Dictionary:
	if not _sets.has(id):
		_sets[id] = _bake(id) if styled(id) else {}
	return _sets[id]

static func _bake(id: String) -> Dictionary:
	var out := {}
	var tree := Engine.get_main_loop() as SceneTree
	var dir := Skins.DEFAULT_ANIM_DIR
	var meta := EchoSprite._meta(dir)
	var fw := int(meta.get("frame_w", 96))
	var fh := int(meta.get("frame_h", 96))
	var anims: Dictionary = meta.get("anims", {})
	var frosch := id == FroschEcho.ID
	for strip: String in ["echo_spawn", "echo_dry", "echo_dissolve", "ink_shot"]:
		var path := "%s/%s.png" % [FroschEcho.DIR if frosch and FroschEcho.ANIM_STRIPS.has(strip) else dir, strip]
		var tex := load(path) as Texture2D
		if tex == null:
			continue
		var n := int(anims.get(strip, {}).get("frames", tex.get_width() / fw))
		var drys: Array = []
		for i in n:
			drys.append(1.0 - wetness(strip, i))
		out[strip] = _bake_strip(tree, id, tex, fw, fh, n, drys, -1.0, 1.0, strip)
	for name: String in OBJECTS:
		var spec: Array = OBJECTS[name]
		var base := name + "_frosch" if frosch else name
		var tex := load(ObjectArt.DIR % base) as Texture2D
		if tex == null:
			continue
		var n: int = spec[0]
		var drys: Array = []
		for i in n:
			drys.append(spec[1])
		out[name] = _bake_strip(tree, id, tex, tex.get_width() / n, tex.get_height(), n, drys, spec[2], spec[3])
	return out

## Ein Streifen: ein SubViewport, ein Sprite je Bild mit dem Skin-Material im Echo-Modus.
static func _bake_strip(tree: SceneTree, id: String, tex: Texture2D, fw: int, fh: int, n: int,
		drys: Array, base: float, alpha: float, strip := "") -> Dictionary:
	var vp := SubViewport.new()
	vp.size = Vector2i(fw * n, fh)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	for i in n:
		var spr := Sprite2D.new()
		spr.centered = false
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * fw, 0, fw, fh)
		spr.texture = at
		spr.position = Vector2(i * fw, 0)
		spr.material = Skins.echo_style_material(id, float(drys[i]), base, alpha, strip, i)
		vp.add_child(spr)
	_holders.append(vp)
	if tree != null:
		tree.root.add_child.call_deferred(vp)
	return {"tex": vp.get_texture(), "fw": fw, "fh": fh, "n": n}
