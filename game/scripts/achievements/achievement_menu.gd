extends Control

@export var item_scene: PackedScene

@onready var grid: GridContainer = $HBoxContainer/ScrollContainer/GridContainer
@onready var detail_title: Label = $NinePatchRect/VBoxContainer/Title
@onready var detail_desc: Label = $NinePatchRect/VBoxContainer/Desc 
@onready var detail_bar: ProgressBar = $NinePatchRect/VBoxContainer/ProgressBar
@onready var detail_prog_text: Label = $NinePatchRect/VBoxContainer/ProgressText
@onready var detail_icon: TextureRect = $NinePatchRect/VBoxContainer/LargeIcon

func _ready() -> void:
	_rebuild()
	Stats.stat_changed.connect(func(_n,_v): _refresh())
	Achievements.achievement_unlocked.connect(func(_id): _refresh())
	detail_bar.visible = false

func _rebuild() -> void:
	for c in grid.get_children():
		c.queue_free()

	for d in Achievements.get_all_defs():
		var item = item_scene.instantiate()
		grid.add_child(item)
		item.set_data(d)
		item.achievement_selected.connect(_on_achievement_clicked)

func _refresh() -> void:
	for item in grid.get_children():
		if item is AchievementItem:
			item.set_data(item.achievement_data)

func _on_achievement_clicked(data: Dictionary) -> void:
	var id = data.get("id", "")
	var need = int(data.get("need", 0))
	var stat = str(data.get("stat", ""))
	var have = Stats.get_stat(stat)
	var unlocked = Achievements.is_unlocked(id)
	
	detail_title.text = data.get("title", "Unknown")
	detail_desc.text = data.get("desc", "")
	
	detail_bar.visible = true
	detail_bar.max_value = need
	detail_bar.value = min(have, need)
	
	detail_prog_text.text = "Fertig! (%d/%d)" % [need, need] if unlocked else "Fortschritt: %d/%d" % [have, need]
		
	if detail_icon:
		if data.has("icon_path"):
			detail_icon.texture = load(data["icon_path"])
			
			
		detail_icon.modulate = Color(1, 1, 1) if unlocked else Color(0.3, 0.3, 0.3)
