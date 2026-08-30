extends CanvasLayer

## Autoload "SceneFade": kurze Tinten-Blende bei Szenenwechseln.
## 0.1 s aus + 0.1 s ein — nie länger als die 0.2-s-Grenze aus dem Auftrag.
## Während der Blende frisst das Overlay Eingaben, damit kein Doppel-Tap
## zwei Szenenwechsel stapelt.

const FADE := 0.1
const COLOR := Color(0.08, 0.07, 0.06)

var _rect: ColorRect
var _busy := false

func _ready() -> void:
	layer = 100
	_rect = ColorRect.new()
	_rect.color = Color(COLOR, 0.0)
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)

func change_scene(path: String) -> void:
	if _busy:
		return
	_busy = true
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var out := create_tween()
	out.tween_property(_rect, "color:a", 1.0, FADE)
	await out.finished
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	var back := create_tween()
	back.tween_property(_rect, "color:a", 0.0, FADE)
	await back.finished
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
