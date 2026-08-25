extends Node2D

@export var world_id: int = 2
@export var level_id: int = 9

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI
@onready var plates = [$PressurePlate, $PressurePlate2, $PressurePlate3, $PressurePlate4]
@onready var spikes_6 = $Spikes6
@onready var plate_5 = $PressurePlate5
@onready var boulder = $Boulder
@onready var tilemap = $World1TileSet

var boulder_triggered := false
var boulder_radius: float = 0.0
var last_destroyed_col: int = -1

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)
	
	print("--- LEVEL 9 START ---")

	# Signale Pressure Plates 1-4 für Spikes
	for i in range(plates.size()):
		if plates[i]:
			plates[i].body_entered.connect(_on_any_plate_changed)
			plates[i].body_exited.connect(_on_any_plate_changed)
	
	# Boulder-Radius aus CollisionShape auslesen (mit Scale verrechnet)
	var col_shape = boulder.get_node("CollisionShape2D")
	if col_shape and col_shape.shape is CircleShape2D:
		boulder_radius = col_shape.shape.radius * boulder.scale.x
	print("DEBUG: Boulder Radius (skaliert): ", boulder_radius)

	# Logik für PressurePlate 5 (Boulder Schub)
	if plate_5:
		plate_5.body_entered.connect(_on_plate_5_entered)

func _physics_process(_delta: float) -> void:
	if not boulder_triggered:
		return
	# Lookahead: Tiles weit genug voraus löschen bevor Physik-Kollision stattfindet
	var lookahead: float = 48.0
	var right_edge = boulder.global_position.x + boulder_radius + lookahead
	var col = tilemap.local_to_map(tilemap.to_local(Vector2(right_edge, boulder.global_position.y))).x
	if col > last_destroyed_col:
		last_destroyed_col = col
		# Feste Range: gesamte Wandhöhe (34-41), Boden-Tile (42) bleibt
		for y in range(34, 43):
			tilemap.erase_cell(0, Vector2i(col, y))
			tilemap.erase_cell(1, Vector2i(col, y))
		print("DEBUG: Spalte ", col, " komplett zerstört")

func _on_plate_5_entered(_body: Node) -> void:
	if not boulder_triggered:
		boulder_triggered = true
		print("DEBUG: Platte 5 ausgelöst! Boulder startet in 2 Sekunden...")
		get_tree().create_timer(2.0).timeout.connect(_push_boulder)

func _push_boulder() -> void:
	if boulder:
		print("DEBUG: Boulder wird jetzt gestoßen.")
		if boulder.has_method("trigger_push"):
			boulder.trigger_push(Vector2(600, 0))
		else:
			# Fallback falls trigger_push nicht im Boulder-Script ist
			boulder.freeze = false
			boulder.apply_central_impulse(Vector2(600, 0))

# --- SPIKES LOGIK ---

func _on_any_plate_changed(_body: Node) -> void:
	_check_logic_delayed.call_deferred()

func _check_logic_delayed() -> void:
	var total_active_plates = 0
	for i in range(plates.size()):
		if plates[i] and plates[i].get_overlapping_bodies().size() > 0:
			total_active_plates += 1
	
	if total_active_plates >= 4:
		_hide_spikes()
	else:
		_show_spikes()

func _hide_spikes() -> void:
	if spikes_6 and spikes_6.visible:
		var tween = create_tween()
		tween.tween_property(spikes_6, "modulate:a", 0.0, 0.4)
		tween.finished.connect(func(): 
			spikes_6.visible = false
			spikes_6.set_deferred("monitoring", false)
		)

func _show_spikes() -> void:
	if spikes_6 and not spikes_6.visible:
		spikes_6.visible = true
		spikes_6.set_deferred("monitoring", true)
		var tween = create_tween()
		tween.tween_property(spikes_6, "modulate:a", 1.0, 0.2)
