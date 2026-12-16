class_name SkinFx
extends Node2D

## Lauf S1: Basis der Effekte eines Skins (Rauch, Wolke, Briefmarke, Froschkopf ...).
## NICHT von einem Strang ändern: Wer etwas Gemeinsames braucht, meldet es.
##
## Ein Effekt ist ein Kind von Inkys AnimatedSprite2D (Level, Karte, Skin-Auswahl)
## und erbt damit Lage, Skalierung, Spiegelung, Blässe und Ausblenden. Pro Skin
## mit Effekt gibt es eine Datei scripts/ui/skins/<id>_fx.gd (`extends SkinFx`,
## ohne class_name); sie wird von SkinFx.attach geladen, wenn sie existiert.
## Die Datei überschreibt nur die Haken unten.
##
## Koordinaten: Ein Kind von SkinFx liegt im Raum des Sprites (die Einheit ist ein
## Pixel des Strips, die Figur ist 81 hoch). `at96(p)` rechnet einen Punkt im
## 96er-Bild dorthin um, `foot_point()` und `hood_tip()` geben die Anker des
## aktuellen Bildes (data/inky_anker.json). Der Raum folgt der Spiegelung von
## Inky; wer nicht mitspiegeln soll, setzt `mirror = false`.
## Grafik der Regie (144 px je Zelle, Inky ist darin 115,2 hoch): `art_k()` ist
## der Faktor in Sprite-Einheiten, `strip()` baut SpriteFrames aus einem Streifen.
##
## Haken (alle leer, überschreiben):
##   _setup()                    einmal, wenn Sprite und Skin da sind
##   _on_standing(standing)      Inky steht (idle) / bewegt sich (alles andere)
##   _on_frame(anim, frame)      Animation oder Bild hat gewechselt (frame = Bild im Quellstreifen)
##   _on_facing(dir)             Blickrichtung hat gewechselt (+1 rechts, -1 links)
##   _on_reduced(reduced)        „Bewegung reduzieren“ hat gewechselt (auch beim Start)
##   _tick(delta)                jedes Bild, nicht bei reduzierter Bewegung, wenn `animates`
##   tear_point(anim, frame)     wo die Träne sitzt (siehe unten)
## Eigenschaften, im _setup() zu setzen:
##   behind   true = hinter Inky gezeichnet, false = davor
##   mirror   true = spiegelt mit Inky
##   animates false = _tick läuft nie (reiner Standbild-Effekt)
##   reach    Rechteck im Raum des Effekts, das über Inky hinausragt (Rauch, Wolke,
##            Pfütze); leer = der Effekt bleibt auf Inky. Im Level hält die Regel
##            ihn halb durchsichtig (0,5), wo er über eine Wand oder ein Objekt
##            geht: Zellen, die fürs Rätsel wichtig sind, bleiben lesbar.
##   pallor   true = der Effekt wird mit Inky blass (Briefmarke auf der Brust);
##            false = er bleibt voll (Wolke, Rauch). Ausblenden nimmt ihn immer mit.
## Der Körper selbst: `own_material()` gibt ein eigenes Material dieses Sprites
## (Kopie des Skin-Materials), dessen Uniforms der Effekt je Bild setzen darf
## (Frosch: Halslinie). Gemeinsame Materialien werden nie verändert.
##
## Träne: InkyTraits fragt `tear_point` ab. null = Standard (am Auge des Inky-Bilds),
## Vector3.INF = keine Träne in diesem Bild, sonst Vector3(x, y, Radius) im 96er-Bild
## wie data/inky_eye.json.

enum Mode { MENU, LEVEL }

const DIR := "res://scripts/ui/skins/%s_fx.gd"
const ANKER_FILE := "res://data/inky_anker.json"
## Inky in der 144-px-Grafik der Regie (0,8 Zelle) und im Strip.
const ART_HEIGHT := 115.2
const CHAR_H := 81.0
const FRAME := 96.0
const SEE_THROUGH := 0.5
const CHECK_EVERY := 0.12

static var _anker: Dictionary = {}

var spr: AnimatedSprite2D
var skin_id := ""
var mode := Mode.MENU
## Die Level-Szene (PuzzleLevelScene) im Level, sonst null.
var scene: Node = null
var behind := false:
	set(v):
		behind = v
		show_behind_parent = v
var mirror := true
var animates := true
var reach := Rect2()
var pallor := false

var _standing := true
var _anim: StringName = &""
var _frame := -1
var _dir := 0
var _reduced := false
var _frame_size := Vector2(FRAME, FRAME)
var _see := 1.0
var _check := 0.0
var _own: ShaderMaterial

# ---------------------------------------------------------------- Anbau

## Hängt den Effekt des Skins `p_skin_id` an `p_spr`, falls es einen gibt.
## `p_scene`: die Level-Szene (Level) oder null (Menü). Rückgabe: der Effekt oder null.
static func attach(p_spr: AnimatedSprite2D, p_skin_id: String, p_scene: Node = null) -> SkinFx:
	var path := DIR % p_skin_id
	if p_skin_id == Skins.DEFAULT_ID or not ResourceLoader.exists(path):
		return null
	var fx := (load(path) as GDScript).new() as SkinFx
	if fx == null:
		return null
	fx.name = "Effekt"
	fx.spr = p_spr
	fx.skin_id = p_skin_id
	fx.scene = p_scene
	fx.mode = Mode.LEVEL if p_scene != null else Mode.MENU
	p_spr.add_child(fx)
	p_spr.set_meta("skin_fx", fx)
	return fx

## Der Effekt, der an diesem Sprite hängt (oder null).
static func of(p_spr: AnimatedSprite2D) -> SkinFx:
	return p_spr.get_meta("skin_fx") as SkinFx if p_spr.has_meta("skin_fx") else null

func _ready() -> void:
	var sf := spr.sprite_frames
	var tex0 := sf.get_frame_texture("idle", 0) if sf != null and sf.has_animation("idle") else null
	if tex0 is AtlasTexture:
		_frame_size = (tex0 as AtlasTexture).region.size
	elif tex0 != null:
		_frame_size = tex0.get_size()
	# Lauf N6: Eigene Streifen (Neun Leben) haben Rand um das 96er Bild; die Einheiten bleiben die des 96er Bilds.
	_frame_size -= Vector2.ONE * (2.0 * float(spr.get_meta("pad", 0)))
	_setup()
	show_behind_parent = behind
	_reduced = ObjectArt.reduced()
	_on_reduced(_reduced)
	if not GameState.changed.is_connected(_on_settings):
		GameState.changed.connect(_on_settings)
	set_process(true)

func _exit_tree() -> void:
	if GameState.changed.is_connected(_on_settings):
		GameState.changed.disconnect(_on_settings)

# ---------------------------------------------------------------- Haken

func _setup() -> void:
	pass

func _on_standing(_standing_now: bool) -> void:
	pass

func _on_frame(_anim_name: StringName, _src_frame: int) -> void:
	pass

func _on_facing(_new_dir: int) -> void:
	pass

func _on_reduced(_is_reduced: bool) -> void:
	pass

func _tick(_delta: float) -> void:
	pass

func tear_point(_anim_name: StringName, _src_frame: int) -> Variant:
	return null

# ---------------------------------------------------------------- Abfragen

func is_level() -> bool:
	return mode == Mode.LEVEL

func is_reduced() -> bool:
	return _reduced

func is_standing() -> bool:
	return _standing

func facing() -> int:
	return InkySprite.facing_of(spr)

func animation() -> StringName:
	return spr.animation

## Bild im Quellstreifen (SpriteFrames überspringt beschädigte Bilder).
func source_frame() -> int:
	return InkyTraits.source_frame(str(spr.animation), spr.frame)

## Skalierung des Sprites (immer positiv): Bildschirmpixel je Strip-Pixel,
## ohne die Gesamtgröße des Menüs oder des Levels.
func art_scale() -> float:
	return absf(spr.scale.y)

## Faktor von Pixeln der 144-px-Grafik der Regie in Sprite-Einheiten.
func art_k() -> float:
	return (_frame_size.y * CHAR_H / FRAME) / ART_HEIGHT

## Punkt (x, y) im 96er-Bild als Punkt im Raum des Effekts (Sprite-Einheiten).
func at96(p: Vector2) -> Vector2:
	return spr.offset + (p / FRAME - Vector2(0.5, 0.5)) * _frame_size

func _anchor() -> Array:
	if _anker.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ANKER_FILE))
		if parsed is Dictionary:
			_anker = parsed
	var arr: Array = _anker.get(str(spr.animation), [])
	var i := source_frame()
	if i < 0 or i >= arr.size() or arr[i] == null:
		return []
	return arr[i]

## Fußpunkt der Figur im aktuellen Bild (Mitte der untersten Zeilen).
func foot_point() -> Vector2:
	var a := _anchor()
	return at96(Vector2(float(a[2]), float(a[3]) + 1.0)) if not a.is_empty() else at96(Vector2(40.0, 95.0))

## Spitze der Kapuze im aktuellen Bild.
func hood_tip() -> Vector2:
	var a := _anchor()
	return at96(Vector2(float(a[0]), float(a[1]))) if not a.is_empty() else at96(Vector2(35.0, 14.0))

## SpriteFrames aus einem waagrechten Streifen mit `frames` gleich breiten Bildern.
static func strip(path: String, frames: int, fps: float, looped: bool) -> SpriteFrames:
	var tex := load(path) as Texture2D
	var sf := SpriteFrames.new()
	sf.add_animation("a")
	sf.set_animation_speed("a", fps)
	sf.set_animation_loop("a", looped)
	var fw := tex.get_width() / frames
	for i in frames:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * fw, 0, fw, tex.get_height())
		sf.add_frame("a", at)
	return sf

## Eigenes Material dieses Sprites: eine Kopie des Skin-Materials, das nur er benutzt.
func own_material() -> ShaderMaterial:
	if _own == null and spr.material is ShaderMaterial:
		_own = (spr.material as ShaderMaterial).duplicate() as ShaderMaterial
		_own.set_shader_parameter("reduced", 1.0 if _reduced else 0.0)
		spr.material = _own
	return _own

# ---------------------------------------------------------------- Lauf

func _on_settings() -> void:
	var r := ObjectArt.reduced()
	if r == _reduced:
		return
	_reduced = r
	if _own != null:
		_own.set_shader_parameter("reduced", 1.0 if r else 0.0)
	_on_reduced(r)

func _process(delta: float) -> void:
	if spr == null or spr.sprite_frames == null:
		return
	var an := spr.animation
	var fr := source_frame()
	if an != _anim or fr != _frame:
		var was := _anim
		_anim = an
		_frame = fr
		var st := an == &"idle"
		if st != _standing or was == &"":
			_standing = st
			_on_standing(st)
		_on_frame(an, fr)
	var d := InkySprite.facing_of(spr)
	if d != _dir:
		_dir = d
		_on_facing(d)
	# Nicht mitspiegeln: Das Vorzeichen von Inkys Spiegelung wird aufgehoben.
	scale.x = 1.0 if mirror or spr.scale.x >= 0.0 else -1.0
	# Der Effekt bleibt voll, auch wenn Inky blass ist (modulate wird mit dem des
	# Sprites multipliziert); unter 0,4 (Ausblenden) folgt er Inky.
	var pa := spr.modulate.a
	var keep := 1.0 if pallor else 1.0 / maxf(pa, 0.4)
	if mode == Mode.LEVEL and reach.size != Vector2.ZERO:
		_check -= delta
		if _check <= 0.0:
			_check = CHECK_EVERY
			_see_target = SEE_THROUGH if _over_cells() else 1.0
		_see = move_toward(_see, _see_target, delta * 5.0)
	else:
		_see = 1.0
	modulate = Color(1.0, 1.0, 1.0, keep * _see)
	if animates and not _reduced:
		_tick(delta)

var _see_target := 1.0

## Liegt `reach` über einer Wand oder einem Objekt des Raums (außer der Zelle, in der
## Inky steht)? Fragt die Zellen der Level-Szene ab.
func _over_cells() -> bool:
	if scene == null or scene.get("state") == null or scene.get("grid") == null:
		return false
	var room: Node2D = scene.current_room()
	var to_field := room.get_global_transform().affine_inverse() * get_global_transform()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for corner: Vector2 in [reach.position, reach.position + Vector2(reach.size.x, 0.0),
			reach.position + Vector2(0.0, reach.size.y), reach.end]:
		var p := to_field * corner
		lo = lo.min(p)
		hi = hi.max(p)
	var grid: PuzzleGrid = scene.grid
	var data: PuzzleLevelData = scene.data
	var state: PuzzleState = scene.state
	var a := grid.world_to_cell(lo)
	var b := grid.world_to_cell(hi)
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var c := Vector2i(x, y)
			if not grid.in_bounds(c) or c == state.player:
				continue
			if data.at(c) != "." or PuzzleRules.obj_at(state, c) != "":
				return true
	return false
