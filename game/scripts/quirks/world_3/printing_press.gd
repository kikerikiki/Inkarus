extends Node2D

@export var flat_echo_scene: PackedScene # Hier die Szene des flachen Echos zuweisen

func _ready():
	# Signalverbindung zur CrushZone (Area2D)
	if has_node("CrushZone"):
		$CrushZone.body_entered.connect(_on_crush_zone_entered)

func _on_crush_zone_entered(body: Node2D):
	# FALL 1: Spieler wird getroffen
	if body is Player:
		if typeof(Ink) != TYPE_NIL:
			# Sofortiger Tod durch maximalen Schaden
			Ink.damage(99999.0) 
			if body.has_method("_play_damage_flicker"):
				body._play_damage_flicker()
	
	# FALL 2: Echo oder Statue wird flachgedrückt
	# Prüft auf alle relevanten Gruppen (ink_objects, statue oder echo)
	elif body.is_in_group("ink_objects") or body.is_in_group("statue") or body.is_in_group("echo"):
		_flatten_object(body)

func _flatten_object(obj):
	if flat_echo_scene == null: 
		push_warning("Keine flat_echo_scene in der Druckerpresse zugewiesen!")
		return
	
	var flat = flat_echo_scene.instantiate()
	
	# Wir speichern die EXAKTE globale Position des Echos/der Statue
	# bevor wir das Objekt löschen.
	var exact_spawn_pos = obj.global_position
	
	# Wir fügen die neue Plattform dem Level-Root hinzu (get_parent)
	get_parent().add_child(flat)
	
	# Die Position wird nun 1:1 vom alten Objekt übernommen
	flat.global_position = exact_spawn_pos
	
	# Falls das flache Echo die Blickrichtung übernehmen kann:
	if "facing_sign" in obj and flat.has_method("set_facing"):
		flat.set_facing(obj.facing_sign)
	
	# Altes Objekt entfernen
	if obj.has_method("dissolve"):
		obj.dissolve()
	else:
		obj.queue_free()
