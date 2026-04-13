extends Sprite2D

@export var sprite_texture: Texture2D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if sprite_texture:
		texture = sprite_texture
