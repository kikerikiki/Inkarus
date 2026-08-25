extends TextureButton
class_name LevelButton

@export_file("*.tscn") var level_path: String = ""

@export var world_id: int
@export var level_id: int

@export var trophy_on: Texture2D
@export var trophy_off: Texture2D

@onready var trophy_row: HBoxContainer = $TrophyRow
@onready var t1: TextureRect = $TrophyRow/T1
@onready var t2: TextureRect = $TrophyRow/T2
@onready var t3: TextureRect = $TrophyRow/T3
@onready var level_num_label: Label = $LevelNumLabel

var locked: bool = false

func _ready() -> void:
	level_num_label.text = str(level_id)
	refresh()
	call_deferred("_layout_trophy_row")

func _layout_trophy_row() -> void:
	const ICON_SIZE := 20.0
	const SPACING := 3
	const BOTTOM_MARGIN := 8.0

	for t: TextureRect in [t1, t2, t3]:
		t.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	trophy_row.add_theme_constant_override("separation", SPACING)
	trophy_row.reset_size()

	trophy_row.position = Vector2(
		(size.x - trophy_row.size.x) / 2.0,
		size.y - trophy_row.size.y - BOTTOM_MARGIN
	)

func refresh() -> void:
	locked = not GameState.is_unlocked(world_id, level_id)
	disabled = locked
	modulate = Color(1, 1, 1, 0.45 if locked else 1.0)

	trophy_row.visible = not locked
	var trophies: int = GameState.get_trophies(world_id, level_id)
	_set_trophies(trophies)

func _set_trophies(count: int) -> void:
	count = clampi(count, 0, 3)
	var earned := Color(1, 1, 1, 1.0)
	var unearned := Color(0.35, 0.35, 0.35, 0.65)

	t1.texture = trophy_on
	t2.texture = trophy_on
	t3.texture = trophy_on
	t1.modulate = earned if count >= 1 else unearned
	t2.modulate = earned if count >= 2 else unearned
	t3.modulate = earned if count >= 3 else unearned

func _pressed() -> void:
	if locked or level_path == "":
		return

	GameState.selected_world_id = world_id
	GameState.selected_level = level_id

	get_tree().change_scene_to_file(level_path)
