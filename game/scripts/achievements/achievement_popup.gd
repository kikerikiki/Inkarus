extends Control
class_name AchievementPopup

@onready var title_lbl: Label = $HBoxContainer/VBoxContainer/Title
@onready var desc_lbl: Label = $HBoxContainer/VBoxContainer/Desc
@onready var icon_rect: TextureRect = $HBoxContainer/Icon

@export var show_time := 2.2
@export var slide_time := 0.18

var _tween: Tween

func _ready() -> void:
	visible = false
	modulate.a = 0.0

func show_achievement(title: String, desc: String, icon_path: String = "") -> void:
	title_lbl.text = title
	desc_lbl.text = desc
	
	# Debugging-Druck:
	print("Pfad empfangen: ", icon_path)
	
	if icon_path != "":
		var tex = load(icon_path)
		if tex:
			icon_rect.texture = tex
			icon_rect.visible = true
			print("Textur wurde erfolgreich geladen!")
		else:
			print("FEHLER: Textur konnte nicht geladen werden, obwohl Pfad da ist.")
	else:
		icon_rect.visible = false
		print("KEIN PFAD: Icon wird ausgeblendet.")

	# --- Dein Tween-Code (bleibt genau so wie er war) ---
	var end_pos := position
	var start_pos := end_pos + Vector2(size.x + 20.0, 0.0)
	position = start_pos
	modulate.a = 0.0
	visible = true

	if _tween and _tween.is_valid():
		_tween.kill()

	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 1.0, slide_time)
	_tween.parallel().tween_property(self, "position", end_pos, slide_time)
	_tween.tween_interval(show_time)
	_tween.set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "modulate:a", 0.0, 0.18)
	_tween.parallel().tween_property(self, "position", end_pos + Vector2(30, 0), 0.18)
	_tween.tween_callback(func(): visible = false)
