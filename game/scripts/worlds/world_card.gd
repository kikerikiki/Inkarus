extends Button
class_name WorldCard

@export var world_id: int = 0
@export var world_name: String = ""
@export var preview: Texture2D
@export var locked: bool = false
@export var trophy_count: int = 0

@onready var name_label: Label = $Name
@onready var preview_rect: TextureRect = $Preview
@onready var lock_overlay: ColorRect = $LockOverlay
@onready var trophy_label: Label = $TrophyLabel

signal world_selected(world_id: int)

func _ready() -> void:
	refresh()

func refresh() -> void:
	name_label.text = world_name
	if preview != null:
		preview_rect.texture = preview
	lock_overlay.visible = locked
	disabled = locked
	trophy_label.text = "" if locked else "Trophies: %d" % trophy_count

func _pressed() -> void:
	world_selected.emit(world_id)
