extends SkinFx

## Effekt des Skins Radiert (Lauf S1, Strang 1): Radierkrümel am Boden unter Inky,
## nur im Stand. Die Krümel (radiert_kruemel.png, rosa) liegen hinter Inky auf Höhe der
## Füße, auf der Seite, die radiert ist, und gehen mit seiner Spiegelung mit. Sie
## bewegen sich nie: „Bewegung reduzieren“ ändert nichts, nur das Einblenden entfällt.
## Sie bleiben innerhalb von ein paar Pixeln um die Füße und ragen nicht über Inky
## hinaus (kein `reach`).

const TEX := "res://textures/player/skins/radiert/radiert_kruemel.png"
## Pixel der Figur (Strip) je Pixel der Krümel-Textur.
const K := 0.42
## Versatz zu den Füßen: zur radierten (rechten) Seite hin.
const SHIFT := Vector2(8.0, -4.0)
const FADE := 0.25

var _crumbs: Sprite2D
var _fade: Tween

func _setup() -> void:
	behind = true
	animates = false
	_crumbs = Sprite2D.new()
	_crumbs.texture = load(TEX) as Texture2D
	_crumbs.scale = Vector2(K, K)
	_crumbs.centered = true
	add_child(_crumbs)
	_crumbs.visible = false
	_place()

func _on_standing(standing: bool) -> void:
	if _fade != null:
		_fade.kill()
	_place()
	if standing:
		_crumbs.visible = true
		if is_reduced():
			_crumbs.modulate.a = 1.0
		else:
			_crumbs.modulate.a = 0.0
			_fade = create_tween()
			_fade.tween_property(_crumbs, "modulate:a", 1.0, FADE)
	else:
		_crumbs.visible = false

func _on_frame(_anim_name: StringName, _src_frame: int) -> void:
	_place()

## Die Krümel hängen an den Füßen des aktuellen Bildes.
func _place() -> void:
	if _crumbs != null:
		_crumbs.position = foot_point() + SHIFT
