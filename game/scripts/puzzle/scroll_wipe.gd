class_name ScrollWipe
extends InkWipe

## Raumwechsel in Welt 2 (Lauf N12, B4): die echte Rolle des Raums. Ihre beiden Stäbe fahren aufeinander zu,
## das Papier samt Raum, Brandlöchern und Figuren wird dabei zusammengeschoben (abgeschnitten, nicht
## gestaucht), dann geht dieselbe Rolle mit dem neuen Raum wieder auf. Keine zweite Rolle, kein Überblenden.
##
## So geht das: Die ganze Welt (`scene.world` mit Räumen, Inky und Effekten) wird auf das Fenster zwischen den
## Stäben beschnitten (`RenderingServer.canvas_item_set_clip`). Das Papier der Rolle (`WallPainter.RolleNode`)
## bleibt unverändert gezeichnet und wird so mit beschnitten. Die Stäbe selbst zeichnet diese Ebene aus
## demselben Bild (`rolle.webp`, oberes und unteres Randstück wie `RolleNode`) an den wandernden Rändern des
## Fensters. Ruht die Rolle, ist der Beschnitt aus und es läuft nichts mit.
##
## Dauer wie bisher: Zufahren `CLOSE_TIME` (0,3 s, das ist die Wartezeit des Raumwechsels), danach Stoß
## `MEET_TIME` (0,1 s) und Aufgehen `OPEN_TIME` (0,3 s); ab dem Zusammenstoß nimmt der neue Raum Eingaben an,
## Stoß und Aufgehen laufen nebenher. Bei "Bewegung reduzieren" blendet wie bei InkWipe Papier aus.
##
## Einhänge-Stelle für die Raum-verlassen-Animation (Lauf N12, A4): `LevelAnimator.room_transition`, direkt vor
## `scene.wipe.cover(out)`; ihre Wartezeit gehört in `lead()` (hier 0) oder davor in `out`.

const CLOSE_TIME := 0.3
const MEET_TIME := 0.1
const OPEN_TIME := 0.3
const BOUNCE := 7.0
## Lauf T7, B5: Holz hinter der Rolle, nicht mehr fast schwarz (vorher 40, 26, 14).
const GROUND := Color8(104, 72, 42)
const ROLLE_TEX := "res://textures/n7/welt2_rolle/rolle.webp"

var scene: PuzzleLevelScene
var _rolls := Node2D.new()
var _amount := 0.0      # 0 = die Rolle steht wie im Raum, 1 = die Stäbe berühren sich
var _from := 0.0
var _back := 0.0        # Zurückfedern in px (Bildschirm)
var _opening := false
var _center := 0.0      # Bildschirmhöhe, an der sich die Stäbe treffen
var _clipped := false
var _tex: Texture2D
## Lauf N14 (C): die Stäbe sind dieselben Zeichenknoten wie im Raum (`WallPainter.BandNode`), nur verschoben.
var _bands: Array[Node2D] = []     # oben Papier, oben Tönung, unten Papier, unten Tönung
var _band_room: RoomView

func _ready() -> void:
	super()
	layer = 1            # über Raum und Hintergrund; das HUD liegt auf 2
	_rolls.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_rolls.visible = false
	_rolls.draw.connect(_draw_rolls)
	add_child(_rolls)

func is_running() -> bool:
	return _rolls.visible or super()

func lead() -> float:
	return super() if ObjectArt.reduced() else 0.0

func cover(tw: Tween) -> void:
	if ObjectArt.reduced():
		super(tw)
		return
	# Läuft noch ein Aufgehen, geht es von dort wieder zu.
	_from = _amount if _rolls.visible else 0.0
	if _reveal != null:
		_reveal.kill()
		_reveal = null
	_opening = false
	if not _rolls.visible:
		_center = _natural().get_center().y
	_rolls.visible = true
	_make_bands()
	_set_roll(_from)
	tw.tween_method(func(v: float) -> void: _set_roll(lerpf(_from, 1.0, v)), 0.0, 1.0, CLOSE_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

func reveal() -> void:
	if ObjectArt.reduced():
		super()
		return
	if _reveal != null:
		_reveal.kill()
	_opening = true
	_rolls.visible = true
	_make_bands()
	_set_roll(1.0)
	SoundBank.play("scroll_meet")
	_reveal = create_tween()
	_reveal.tween_method(func(v: float) -> void:
		_back = sin(v * PI) * BOUNCE
		_set_roll(1.0), 0.0, 1.0, MEET_TIME)
	_reveal.tween_method(_set_roll, 1.0, 0.0, OPEN_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_reveal.tween_callback(_stop)

func _stop() -> void:
	super()
	_opening = false
	_amount = 0.0
	_back = 0.0
	_rolls.visible = false
	_clear_bands()
	_clip(false)

func _exit_tree() -> void:
	_clip(false)

func _set_roll(v: float) -> void:
	_amount = v
	_apply()

# ---------------------------------------------------------------- Lage der Rolle

## Rolle des gezeigten Raums auf dem Bildschirm (natürliche Lage, ruhend).
func _natural() -> Rect2:
	var room := scene.current_room() if scene != null else null
	if room == null or room.wall_painter == null:
		return Rect2(0, 0, 720, 1280)
	var rr: Rect2 = room.wall_painter.rolle_rect()
	var tf: Transform2D = scene.world.get_global_transform()
	return Rect2(tf * (room.position + rr.position), rr.size * tf.get_scale())

## Höhe eines Stabs auf dem Bildschirm (`WallPainter.ROLLE_FIXED`, wie `RolleNode`).
func _band(nat: Rect2) -> float:
	var ts := _roll_tex().get_size() if _roll_tex() != null else Vector2(1080, 1600)
	var sx := nat.size.x / ts.x
	return minf(WallPainter.ROLLE_FIXED * sx, nat.size.y * 0.5)

func _roll_tex() -> Texture2D:
	if _tex == null:
		_tex = N7Stil.tex(ROLLE_TEX)
	return _tex

## Oberer und unterer Stab: [Oberkante oben, Unterkante unten, Stabhöhe] auf dem Bildschirm.
func _edges() -> Array:
	var nat := _natural()
	var band := _band(nat)
	var top := lerpf(nat.position.y, _center - band, _amount) - _back
	var bottom := lerpf(nat.end.y, _center + band, _amount) + _back
	return [top, bottom, band, nat]

## Das Fenster zwischen den Stäben ist alles, was von Raum und Papier zu sehen ist.
func _apply() -> void:
	if scene == null or scene.world == null:
		return
	var e := _edges()
	var top: float = e[0] + e[2]
	var bottom: float = e[1] - e[2]
	_clip(true, top, maxf(bottom, top))
	_place_bands(e)
	_rolls.queue_redraw()

## Stab-Knoten des gezeigten Raums (neu, wenn der Raum wechselt: Rolle und Brandlöcher gehören zum Raum).
func _make_bands() -> void:
	var room := scene.current_room() if scene != null else null
	if room == _band_room and not _bands.is_empty():
		return
	_clear_bands()
	_band_room = room
	if room == null or room.wall_painter == null or room.wall_painter._tex_rolle == null:
		return
	for top in [true, false]:
		for tint in [false, true]:
			var b := WallPainter.BandNode.new()
			b.p = room.wall_painter
			b.top = top
			b.tint = tint
			b.name = "%s%s" % ["Oben" if top else "Unten", "Toenung" if tint else "Papier"]
			_rolls.add_child(b)
			_bands.append(b)

func _clear_bands() -> void:
	for b in _bands:
		if is_instance_valid(b):
			b.queue_free()
	_bands.clear()
	_band_room = null

## Stäbe an die Ränder des Fensters: das Raum-Transform bleibt, nur der Abstand zur Ruhelage kommt dazu.
func _place_bands(e: Array) -> void:
	if _bands.is_empty() or _band_room == null or not is_instance_valid(_band_room):
		return
	var nat: Rect2 = e[3]
	var tf := _band_room.get_global_transform()
	var dy_top: float = e[0] - nat.position.y
	var dy_bot: float = e[1] - nat.end.y
	for i in _bands.size():
		var dy := dy_top if i < 2 else dy_bot
		_bands[i].transform = Transform2D(tf.x, tf.y, tf.origin + Vector2(0.0, dy))

func _clip(on: bool, top := 0.0, bottom := 0.0) -> void:
	if scene == null or scene.world == null or not is_instance_valid(scene.world):
		return
	var rid := scene.world.get_canvas_item()
	if not on:
		if _clipped:
			RenderingServer.canvas_item_set_clip(rid, false)
			RenderingServer.canvas_item_set_custom_rect(rid, false)
			_clipped = false
		return
	# Fenster (Bildschirm) in die Koordinaten von `world`; waagrecht weit offen
	var tf := scene.world.get_global_transform().affine_inverse()
	var a := tf * Vector2(-4000.0, top)
	var b := tf * Vector2(24000.0, bottom)
	RenderingServer.canvas_item_set_custom_rect(rid, true, Rect2(a, b - a))
	RenderingServer.canvas_item_set_clip(rid, true)
	_clipped = true

func _draw_rolls() -> void:
	if not _bands.is_empty():
		return
	var tex := _roll_tex()
	if tex == null or scene == null or scene.world == null:
		return
	var e := _edges()
	var nat: Rect2 = e[3]
	var band: float = e[2]
	var ts := tex.get_size()
	var src_band := band / (nat.size.x / ts.x)
	var x := nat.position.x
	var w := nat.size.x
	# weicher Schatten des oberen und unteren Stabs auf dem Papier
	var top: float = e[0]
	var bottom: float = e[1]
	_rolls.draw_texture_rect_region(tex, Rect2(x, top, w, band), Rect2(0, 0, ts.x, src_band))
	_rolls.draw_texture_rect_region(tex, Rect2(x, bottom - band, w, band),
		Rect2(0, ts.y - src_band, ts.x, src_band))
