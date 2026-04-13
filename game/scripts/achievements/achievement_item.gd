extends Button
class_name AchievementItem

@onready var achievement_icon: TextureRect = $Icon
@onready var title_lbl: Label = $TitleBackground/TitleLabel
@onready var status_lbl: Label = $StatusBackground/StatusLabel
@onready var frame_bg: NinePatchRect = $NinePatchRect

@onready var title_bg = $TitleBackground
@onready var status_bg = $StatusBackground

@export var tex_locked: Texture2D
@export var tex_unlocked: Texture2D

signal achievement_selected(data: Dictionary)
var achievement_data: Dictionary

func set_data(d: Dictionary) -> void:
	achievement_data = d
	var unlocked = Achievements.is_unlocked(d.get("id", ""))
	
	title_lbl.text = d.get("title", "Unbekannt")
	status_lbl.text = "Unlocked" if unlocked else "Locked"
	
	if d.has("icon_path") and d["icon_path"] != "":
		var tex = load(d["icon_path"])
		if tex:
			achievement_icon.texture = tex
	else:
		achievement_icon.texture = tex_locked 

	_apply_visuals(unlocked)

func _apply_visuals(unlocked: bool) -> void:
	if unlocked:
		achievement_icon.modulate = Color(1, 1, 1, 1)
		status_bg.color = Color(0.1, 0.4, 0.1, 1.0)
	else:
		achievement_icon.modulate = Color(0.2, 0.2, 0.2, 1)
		status_bg.color = Color(0.2, 0.2, 0.2, 1.0)

func _on_pressed() -> void:
	achievement_selected.emit(achievement_data)
