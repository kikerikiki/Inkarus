extends RigidBody2D

@export var swing_distance: float = 300.0
@export var swing_speed: float = 2.0

@onready var pivot = $Pivot
@onready var detector = $Pivot/LightConeDetector
@onready var los_ray = $Pivot/LosRay

var _debug_timer := 0.0
var _swinging := false
var _swing_tween : Tween

func _ready():
	freeze = true

func start_swinging():
	if _swinging:
		return
	_swinging = true
	var base_x = position.x
	_swing_tween = create_tween()
	_swing_tween.set_loops()
	_swing_tween.tween_property(self, "position:x", base_x + swing_distance, swing_speed)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_swing_tween.tween_property(self, "position:x", base_x, swing_speed)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func stop_swinging():
	if _swing_tween:
		_swing_tween.kill()
	_swinging = false

func _physics_process(delta):
	_debug_timer += delta
	
	var bodies = detector.get_overlapping_bodies()
	var areas = detector.get_overlapping_areas()
	var all_targets = bodies + areas
	
	if _debug_timer >= 1.0:
		_debug_timer = 0.0
		print("=== LAMP DEBUG ===")
		print("  Bodies im Cone (", bodies.size(), "): ", bodies.map(func(b): return b.name))
		print("  Areas im Cone  (", areas.size(), "): ", areas.map(func(a): return a.name))
		var hidden = all_targets.filter(func(o): return o.is_in_group("hidden_object"))
		print("  davon 'hidden_object': ", hidden.map(func(o): return o.name))
		if all_targets.is_empty():
			print("  !! Cone erkennt GAR NICHTS – Layer/Mask Problem?")
	
	for obj in all_targets:
		print("  check obj: ", obj.name, " | groups: ", obj.get_groups())
		if obj.is_in_group("hidden_object"):
			_check_visibility(obj)

func _check_visibility(obj):
	var player_blocking = false
	for body in detector.get_overlapping_bodies():
		if body.is_in_group("player"):
			var lamp_pos = global_position
			var plat_pos = obj.global_position
			var player_pos = body.global_position
			var lamp_to_plat = plat_pos - lamp_pos
			var lamp_to_player = player_pos - lamp_pos
			if lamp_to_player.length() < lamp_to_plat.length():
				var angle = lamp_to_plat.angle_to(lamp_to_player)
				if abs(angle) < 0.3:
					player_blocking = true
					break
	
	if player_blocking:
		if obj.has_method("hide_object"): obj.hide_object()
	else:
		if obj.has_method("reveal"): obj.reveal()

func _on_light_cone_detector_body_exited(body):
	if body.is_in_group("hidden_object"):
		print("LAMP: body_exited – ", body.name)
		if body.has_method("hide_object"):
			body.hide_object()

func _on_light_cone_detector_area_exited(area):
	if area.is_in_group("hidden_object"):
		print("LAMP: area_exited – ", area.name)
		if area.has_method("hide_object"):
			area.hide_object()
