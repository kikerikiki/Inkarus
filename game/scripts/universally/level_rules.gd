extends Resource
class_name LevelRules

@export var time_3: float = 20.0
@export var time_2: float = 35.0

@export var max_ink_used_for_3: float = -1.0
@export var max_echoes_for_3: int = -1

func calc_trophies(time_sec: float, ink_used: float, echoes: int) -> int:
	var t := 1
	if time_sec <= time_3: t = 3
	elif time_sec <= time_2: t = 2
	else: t = 1

	if t == 3:
		if max_ink_used_for_3 >= 0.0 and ink_used > max_ink_used_for_3:
			t = 2
		if max_echoes_for_3 >= 0 and echoes > max_echoes_for_3:
			t = 2

	return t
