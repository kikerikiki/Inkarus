class_name LevelFx
extends Node

## Die Effekte aus den Streifen des Grafikpakets (Spritzer, Staub, Funkeln,
## Tropfspur). Nichts wartet auf sie, sie kosten keinen Zug Zeit und gehören
## nicht zu `scene.effects` (dort liegt, was zu Wurf und Echo gehört). Jeder
## Abbruch (Undo, Neustart, Raumwechsel) räumt sie mit `clear` weg.
## Maße und fps: data/effect_strips.json (meta.json des Pakets).

const META := "res://data/effect_strips.json"
## Ursprung von spritzer_wurf im Bild: dort löst sich die Kugel.
const THROW_ORIGIN := Vector2(44, 95)
const TRAIL_MAX := 12
const TRAIL_SECONDS := 3.0
## Reihenfolge der Bilder der Tropfspur: meist Kleckse, dazwischen Abdrücke.
const TRAIL_FRAMES := [0, 3, 1, 4, 2, 3, 0, 4]
## Todes-Spritzer je Todesart: [Verzögerung s, Versatz in Zellen, Größe]. Er
## kommt mit dem Moment, in dem die Todes-Animation Inky zerstört; beim
## Abgrund an der Kante, beim Auflösen klein und erst am Ende.
const DEATH_AT := {
	"puddle": [0.1, 0.3, 0.42],
	"eraser": [0.12, 0.0, 0.42],
	"spikes": [0.07, 0.0, 0.55],
	"press": [0.05, 0.3, 0.55],
	"abyss": [0.14, 0.5, 0.42],
	"dissolve": [0.38, 0.2, 0.36],
	"light": [0.05, 0.0, 0.5],
	"ember": [0.2, 0.3, 0.42],
	"burst": [0.08, 0.0, 0.78],   # Welt 2: Inky zerplatzt
}

static var _meta: Dictionary = {}

var scene: PuzzleLevelScene
## Unter Inky (Spur) und über Inky (alles andere). Kinder von `world`.
var ground := Node2D.new()
var air := Node2D.new()
## Todes-Spritzer überlebt den Raum-Reset, den der Tod selbst auslöst.
var keep_death := false
var _cells := 0
var _trail_count := 0

static func info(strip: String) -> Dictionary:
	if _meta.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(META))
		if parsed is Dictionary:
			_meta = parsed
	return _meta.get(strip, {})

func setup(p_scene: PuzzleLevelScene, world: Node2D) -> void:
	scene = p_scene
	ground.name = "FxGround"
	air.name = "FxAir"
	air.z_index = 15
	for layer: Node2D in [ground, air]:
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		world.add_child(layer)

func clear() -> void:
	for layer: Node2D in [ground, air]:
		for n in layer.get_children():
			if keep_death and n.has_meta("death"):
				# läuft aus, aber hinter Inky, der schon wieder dasteht
				n.reparent(ground)
			else:
				n.queue_free()
	_cells = 0

## Alle lebenden Effekte (Tests).
func running() -> int:
	var n := 0
	for layer: Node2D in [ground, air]:
		for c in layer.get_children():
			if not c.is_queued_for_deletion():
				n += 1
	return n

# ---------------------------------------------------------------- Effekte

## Inky landet nach `cells` Zellen Fall in `cell`.
func landing(cell: Vector2i, cells: int) -> void:
	var at := scene.cell_pos(cell) + Vector2(0, scene.support_drop(cell + Vector2i.DOWN))
	dust(at)
	if cells >= 2 and not ObjectArt.reduced():
		var s := _play("spritzer_landung", at + Vector2(0, _half()),
			clampf(0.46 + 0.06 * float(cells), 0.55, 0.75))
		s.material = Skins.ink_material()

## Aufsetzen in der Zelle mit der Mitte `center` (Inky, Block, Brocken).
func dust(center: Vector2) -> void:
	if ObjectArt.reduced():
		return
	var s := _play("staub", center + Vector2(0, _half()), 0.42)
	s.offset.y = -float(s.texture.get_height()) * 0.5 + 2.0

func sparkle(cell: Vector2i) -> void:
	# Blau ist hier gemalt ("gut für dich") und bleibt blau: kein Skin-Material.
	_play("funkeln", scene.cell_pos(cell), 0.55)

## Das Geschoss `shot` erscheint: Spritzer am Startpunkt, in Flugrichtung.
func watch_shot(shot: Node2D) -> void:
	shot.visibility_changed.connect(_on_shot_shown.bind(shot), CONNECT_ONE_SHOT)

func _on_shot_shown(shot: LevelAnimator.ShotFx) -> void:
	if not shot.visible or ObjectArt.reduced():
		return
	var s := _play("spritzer_wurf", shot.start_pos, 0.5)
	s.centered = false
	s.offset = -THROW_ORIGIN
	s.rotation = shot.rotation
	if cos(shot.rotation) < 0.0:
		s.scale.y = -s.scale.y
	s.material = Skins.throw_splash_material()

func death(cause: String, at: Vector2) -> void:
	if ObjectArt.reduced():
		return
	var spec: Array = DEATH_AT.get(cause, [0.0, 0.0, 0.5])
	var s := _play("spritzer_tod", at + Vector2(0, float(spec[1]) * PuzzleGrid.CELL_SIZE), spec[2])
	s.wait = spec[0]
	s.visible = float(spec[0]) <= 0.0
	s.material = Skins.ink_material()
	s.set_meta("death", true)

## Inky ist von `from` nach `to` gelaufen: alle zwei Zellen ein Klecks hinter
## ihm. Nur auf fester Wand, sonst schwebt er, sobald das Echo weg ist.
func on_step(from: Vector2i, to: Vector2i) -> void:
	# Lauf T6, B2, Welt 2: bei jedem Schritt ein Spritzer am Fußpunkt (unter Inky).
	# Lauf N14 (C): die Welt, deren Optik der Raum trägt (`skin`), nicht die des Levels.
	var look_world: int = scene.current_room().n7_welt if not scene.rooms.is_empty() else scene._world_number()
	if look_world == 2 and not ObjectArt.reduced():
		InkyTraits.splash(ground, scene.cell_pos(to) + Vector2(0, _half() - 1.0))
	_cells += 1
	if _cells % 2 != 0 or ObjectArt.reduced():
		return
	if scene.data.at(from + Vector2i.DOWN) != "#" or scene.data.at(from) == "H":
		return
	if ground.get_child_count() >= TRAIL_MAX:
		ground.get_child(0).free()
	var frame: int = TRAIL_FRAMES[_trail_count % TRAIL_FRAMES.size()]
	_trail_count += 1
	var dir := signi(to.x - from.x)
	var s := Sprite2D.new()
	s.texture = load(UiKit.EFFECT_TEX + "tropfspur.png")
	s.hframes = 5
	s.frame = frame
	s.material = Skins.ink_material()
	s.position = scene.cell_pos(from) + Vector2(0, _half() - 8.0)
	if frame >= 3:
		# Abdruck: Zehen in Laufrichtung, flach auf dem Boden gesehen.
		s.transform = Transform2D(Vector2(0.0, 0.36), Vector2(0.55, 0.0) * -dir, s.position)
	else:
		s.scale = Vector2(0.7 * dir, 0.55)
	ground.add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "modulate:a", 0.0, TRAIL_SECONDS)
	tw.tween_callback(s.queue_free)

func _half() -> float:
	return PuzzleGrid.CELL_SIZE * 0.5

func _play(strip: String, at: Vector2, k: float) -> FxSprite:
	var i := info(strip)
	var s := FxSprite.new()
	s.texture = load(UiKit.EFFECT_TEX + strip + ".png")
	s.hframes = int(i.get("frames", 1))
	s.fps = float(i.get("fps", 16.0))
	s.position = at
	s.scale = Vector2(k, k)
	# `ursprung` = der Punkt im Bild, der auf `at` gehört; ohne ihn die Bildmitte.
	if i.has("ursprung"):
		s.centered = false
		s.offset = -Vector2(i["ursprung"][0], i["ursprung"][1])
	air.add_child(s)
	return s

## Ein Streifen, der einmal läuft und dann weg ist.
class FxSprite:
	extends Sprite2D
	var fps := 16.0
	var wait := 0.0
	var _t := 0.0

	func _process(delta: float) -> void:
		if wait > 0.0:
			wait -= delta
			return
		visible = true
		_t += delta * fps
		if int(_t) >= hframes:
			set_process(false)
			queue_free()
		else:
			frame = int(_t)
