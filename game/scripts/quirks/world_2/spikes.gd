extends Area2D

func _ready():
	# Signal verbinden
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D):
	# 1. Check für den Player
	if body.is_in_group("player"):
		_kill_player(body)
	
	# 2. Check für alles, was mit Tinte zu tun hat (Echos & Statuen)
	elif body.is_in_group("ink_objects"):
		_destroy_ink_object(body)

func _kill_player(player):
	print("Player hat Spikes berührt!")
	# Nutzt deine Reset-Logik aus dem VisibleOnScreenNotifier
	if player.has_method("_on_visible_on_screen_notifier_2d_screen_exited"):
		player._on_visible_on_screen_notifier_2d_screen_exited()
	else:
		# Fallback: Falls Ink ein Singleton ist
		Ink.damage(9999)

func _destroy_ink_object(obj):
	print("Tinten-Objekt zerstört: ", obj.name)
	# Falls das Objekt eine eigene Auflöse-Animation hat (z.B. Echos)
	if obj.has_method("dissolve"):
		obj.dissolve()
	else:
		# Für Statuen oder einfache Objekte: Sofort löschen
		obj.queue_free()
