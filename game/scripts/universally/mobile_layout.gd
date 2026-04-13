class_name MobileLayout

const CONFIG_PATH := "user://mobile_layout.cfg"

const DEFAULTS := {
	"joystick": Vector2(0.10, 0.76),
	"spawn":    Vector2(0.83, 0.82),
	"restart":  Vector2(0.93, 0.62),
}

const DEFAULTS_SCALE := {
	"joystick": 1.0,
	"spawn":    1.0,
	"restart":  1.0,
}

# Real pixel sizes at scale 1.0
const BASE_SIZES := {
	"joystick": Vector2(200, 200),
	"spawn":    Vector2(100, 100),
	"restart":  Vector2(90, 90),
}

static func load_positions() -> Dictionary:
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) != OK:
		return DEFAULTS.duplicate()
	var result := {}
	for key in DEFAULTS.keys():
		result[key] = config.get_value("layout", key, DEFAULTS[key])
	return result

static func load_scales() -> Dictionary:
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) != OK:
		return DEFAULTS_SCALE.duplicate()
	var result := {}
	for key in DEFAULTS_SCALE.keys():
		result[key] = float(config.get_value("scales", key, DEFAULTS_SCALE[key]))
	return result

static func save_all(positions: Dictionary, scales: Dictionary) -> void:
	var config := ConfigFile.new()
	for key in positions.keys():
		config.set_value("layout", key, positions[key])
	for key in scales.keys():
		config.set_value("scales", key, scales[key])
	config.save(CONFIG_PATH)
