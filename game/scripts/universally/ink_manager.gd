extends Node
class_name InkManager

@export var max_ink: float = 100.0
var ink: float
var ink_per_echo: float = 2.0

var current_level_time: float = 0.0
var game_over_ui: Control = null 

var hud: Node = null
var player: Player = null
var _hud_has_set_ink: bool = false

signal ink_changed(current: float, max_value: float)
signal game_over
signal ink_depleted

func _ready() -> void:
	ink = max_ink

func _process(delta: float) -> void:
	if player and player.active:
		current_level_time += delta

func register(hud_node: Node, player_node: Player, game_over_ui_node: Control = null) -> void:
	hud = hud_node
	player = player_node
	game_over_ui = game_over_ui_node
	_hud_has_set_ink = hud_node != null and hud_node.has_method("set_ink")
	
	if game_over_ui:
		game_over_ui.visible = false
	
	_update_hud()

func clear_refs() -> void:
	hud = null
	player = null
	game_over_ui = null
	_hud_has_set_ink = false

func add(amount: float) -> void:
	ink = clampf(ink + amount, 0.0, max_ink)
	_update_hud()

func spend(amount: float) -> bool:
	if ink < amount:
		return false
	ink = clampf(ink - amount, 0.0, max_ink)
	_update_hud()
	_check_game_over()
	return true

func damage(amount: float) -> void:
	ink = clampf(ink - amount, 0.0, max_ink)
	_update_hud()
	_check_game_over()

func _update_hud() -> void:
	if _hud_has_set_ink:
		hud.set_ink(ink, max_ink)
	ink_changed.emit(ink, max_ink)

func _check_game_over() -> void:
	if ink <= 0.0:
		game_over.emit()
		ink_depleted.emit()

		if player and game_over_ui:
			var death_duration = 0.0
			if player.anim_sprite.sprite_frames and player.anim_sprite.sprite_frames.has_animation("death"):
				var frames = player.anim_sprite.sprite_frames.get_frame_count("death")
				var fps = player.anim_sprite.sprite_frames.get_animation_speed("death")
				death_duration = frames / fps

			await get_tree().create_timer(death_duration + 0.2).timeout
			game_over_ui.visible = true
			game_over_ui.modulate.a = 0.0 
			game_over_ui.setup_ui(current_level_time)
