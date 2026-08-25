extends StaticBody2D

# Layer 13 (4096)  → Lamp-Detection: IMMER AN, wird NIE entfernt
#                    LightConeDetector und LosRay finden die Plattform immer
# Layer 14 (8192)  → Player-Kollision: wird bei reveal/hide getoggelt
@export var player_collision_layer: int = 1

var _revealed: bool = false
var _tween: Tween

func _ready():
	add_to_group("hidden_object")
	modulate.a = 0.0
	set_collision_layer_value(player_collision_layer, false)
	print("PLATFORM _ready: collision_layer=", collision_layer)

func reveal():
	if _revealed: return
	_revealed = true
	set_collision_layer_value(player_collision_layer, true)
	if _tween: _tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.25)

func hide_object():
	if not _revealed: return
	_revealed = false
	set_collision_layer_value(player_collision_layer, false)
	if _tween: _tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, 0.25)
