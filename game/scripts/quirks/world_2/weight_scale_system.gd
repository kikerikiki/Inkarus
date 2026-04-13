extends Node2D

signal boulder_landed

@export var platform_a: AnimatableBody2D
@export var platform_b: AnimatableBody2D
@export var max_travel := 120.0 
@export var lerp_speed := 2.5

var start_y_a: float
var start_y_b: float

func _ready():
	if platform_a and platform_b:
		start_y_a = platform_a.global_position.y
		start_y_b = platform_b.global_position.y
		print("DEBUG WAAGE: Plattformen bereit.")
	else:
		push_error("WeightScale: Plattformen fehlen!")

func _physics_process(delta):
	if not platform_a or not platform_b: return

	var weight_a = _get_total_weight(platform_a)
	var weight_b = _get_total_weight(platform_b)
	
	var ink_a = platform_a.get("ink_weight") if platform_a.get("ink_weight") != null else 0.0
	var ink_b = platform_b.get("ink_weight") if platform_b.get("ink_weight") != null else 0.0
	
	var total_a = weight_a + ink_a
	var total_b = weight_b + ink_b
	
	var diff = total_a - total_b
	
	var target_a = start_y_a + (diff * (max_travel / 2.0))
	var target_b = start_y_b - (diff * (max_travel / 2.0))
	
	platform_a.global_position.y = lerp(platform_a.global_position.y, target_a, lerp_speed * delta)
	platform_b.global_position.y = lerp(platform_b.global_position.y, target_b, lerp_speed * delta)

func _get_total_weight(platform) -> float:
	var detector = platform.get_node_or_null("InkDetector")
	if not detector: return 0.0
		
	var weight = 0.0
	var bodies = detector.get_overlapping_bodies()
	
	for body in bodies:
		if body.is_in_group("player"):
			weight += 1.25 
		
		# --- BOULDER CHECK ---
		elif body.is_in_group("actors") or "Boulder" in body.name:
			# DEBUG: Wir loggen die Positionen, um zu sehen, warum der Check fehlschlägt
			print("DEBUG WAAGE: Boulder erkannt auf %s!" % platform.name)
			print(" > Boulder Y: %f | Plattform Y: %f" % [body.global_position.y, platform.global_position.y])

			# Wir machen den Check VIEL toleranter: 
			# Wenn der Boulder den Detector berührt, lassen wir ihn "fressen"
			# Wir prüfen nur grob, ob er nicht weit UNTER der Plattform ist
			if body.global_position.y < (platform.global_position.y + 50):
				print("!!! WAAGE: BOULDER LANDUNG AKZEPTIERT !!!")
				boulder_landed.emit()
				return 100.0 # Voller Ausschlag
			
			weight += 3.0
			
		elif body.is_in_group("echo"):
			weight += 2.0
			
	return weight
