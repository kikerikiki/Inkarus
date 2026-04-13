extends Area2D
class_name PressurePlate

# Mit @export kannst du den Block jetzt einfach im Inspektor zuweisen oder leer lassen
@export var block: MoveableBlock 

@onready var sprite: AnimatedSprite2D = $PressurePlateSprite
@onready var plate_shape: CollisionShape2D = $CollisionShape2D

var _pressed := false
var _query_params: PhysicsShapeQueryParameters2D

# Wir fügen ein Signal hinzu, damit das Level-Script weiß, wann sich was tut
signal toggled(is_pressed: bool)

func _physics_process(_delta: float) -> void:
	var has_actor := _query_has_actor()

	if has_actor and not _pressed:
		_pressed = true
		sprite.play("StepOn")
		toggled.emit(true) # Signal senden
		# Nur aufrufen, wenn ein Block zugewiesen wurde
		if block:
			block.set_pressed(true)
			
	elif not has_actor and _pressed:
		_pressed = false
		sprite.play("Idle")
		toggled.emit(false) # Signal senden
		# Nur aufrufen, wenn ein Block zugewiesen wurde
		if block:
			block.set_pressed(false)

func _ensure_query_params() -> void:
	if _query_params != null:
		return
	if plate_shape == null or plate_shape.shape == null:
		return
	_query_params = PhysicsShapeQueryParameters2D.new()
	_query_params.shape = plate_shape.shape
	_query_params.collision_mask = collision_mask
	_query_params.collide_with_areas = false
	_query_params.collide_with_bodies = true
	_query_params.exclude = [get_rid()]

func _query_has_actor() -> bool:
	_ensure_query_params()
	if _query_params == null:
		return false

	_query_params.transform = plate_shape.global_transform
	var space := get_world_2d().direct_space_state
	# Wir holen uns alle Treffer
	var hits := space.intersect_shape(_query_params, 32)

	for h in hits:
		var c = h.get("collider")
		if c != null:
			# DEBUG: Falls es immer noch nicht geht, nimm das Raute-Zeichen vorne weg:
			# print("Platte berührt: ", c.name, " Gruppen: ", c.get_groups())
			
			# Wir prüfen auf alle relevanten Gruppen
			if c.is_in_group("ink_objects") or c.is_in_group("player") or c.is_in_group("echo"):
				return true

	return false
