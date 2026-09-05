extends Node

## Autoload "GameState": Fortschritt pro Level — Sterne und beste Echo-Anzahl.
## Keine Zeiten, nirgends. Ein kaputtes Savefile wird still verworfen.

const SAVE_PATH := "user://progress.save"
var save_path: String = SAVE_PATH

signal changed

# "w1_04" -> {"stars": int, "best_echoes": int}
var progress: Dictionary = {}

func _ready() -> void:
	_load()

func get_stars(level_id: String) -> int:
	var entry: Variant = progress.get(level_id)
	if typeof(entry) != TYPE_DICTIONARY:
		return 0
	return clampi(int((entry as Dictionary).get("stars", 0)), 0, 3)

## -1 = noch nie gelöst.
func get_best_echoes(level_id: String) -> int:
	var entry: Variant = progress.get(level_id)
	if typeof(entry) != TYPE_DICTIONARY:
		return -1
	return int((entry as Dictionary).get("best_echoes", -1))

func is_solved(level_id: String) -> bool:
	return get_stars(level_id) > 0

## Trägt ein Levelergebnis ein (bestes Ergebnis zählt) und liefert die
## Sterne DIESES Durchgangs zurück.
func complete_level(level_id: String, echoes_used: int, par: int) -> int:
	var stars := PuzzleRules.stars_for(echoes_used, par)
	var entry: Variant = progress.get(level_id)
	var d: Dictionary = entry if typeof(entry) == TYPE_DICTIONARY else {}
	d["stars"] = maxi(int(d.get("stars", 0)), stars)
	var best := int(d.get("best_echoes", -1))
	d["best_echoes"] = echoes_used if best < 0 else mini(best, echoes_used)
	progress[level_id] = d
	_save()
	changed.emit()
	return stars

func total_stars() -> int:
	var total := 0
	for id: String in progress.keys():
		total += get_stars(id)
	return total

func wipe() -> void:
	progress = {}
	_save()
	changed.emit()

func _save() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		push_warning("Savefile nicht schreibbar: " + save_path)
		return
	f.store_string(JSON.stringify(progress))

func _load() -> void:
	progress = {}
	if not FileAccess.file_exists(save_path):
		return
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return
	var json := JSON.new()
	if json.parse(f.get_as_text()) != OK:
		return
	var parsed: Variant = json.data
	if typeof(parsed) != TYPE_DICTIONARY:
		return  # kaputtes Savefile: leer starten statt crashen
	for key: Variant in (parsed as Dictionary).keys():
		var value: Variant = (parsed as Dictionary)[key]
		if typeof(key) == TYPE_STRING and typeof(value) == TYPE_DICTIONARY:
			progress[key] = value
