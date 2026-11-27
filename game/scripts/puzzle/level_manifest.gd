class_name LevelManifest
extends RefCounted

## Ein Level ist eine Strecke aus Räumen (Runde 4). Das Manifest
## `levels/w<Welt>_<Level>.level` nennt Name, Typ und die Räume in
## Spielreihenfolge, jeweils mit ihrer Ideenzeile:
##
##   # name: Erste Schritte
##   # type: normal            (normal | boss | bonus)
##   w01_01_01 | Ein Echo ist eine Stufe.
##   w01_01_02 | ...
##
## Raumdateien liegen unter `levels/rooms/<raum-id>.txt` (Format: LEGEND.md).
## Gespiegelt in tools/solver/levels.py.

const TYPES := ["normal", "boss", "bonus"]

var id: String = ""
var display_name: String = ""
var type: String = "normal"
var room_ids: PackedStringArray = PackedStringArray()
var room_paths: PackedStringArray = PackedStringArray()
var ideas: PackedStringArray = PackedStringArray()
var error: String = ""

static func load_from_file(path: String) -> LevelManifest:
	# Eine einzelne Raumdatei ist ein Level mit genau einem Raum (Testlevel,
	# Dev-Screenshots).
	if path.ends_with(".txt"):
		return single_room(path)
	var m := LevelManifest.new()
	m.id = path.get_file().get_basename()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		m.error = "Datei nicht lesbar: " + path
		return m
	var rooms_dir := path.get_base_dir() + "/rooms"
	for raw_line in f.get_as_text().split("\n"):
		var line := raw_line.strip_edges()
		if line.is_empty():
			continue
		if line.begins_with("#"):
			var body := line.trim_prefix("#").strip_edges()
			var idx := body.find(":")
			if idx < 0:
				continue
			var key := body.substr(0, idx).strip_edges()
			var value := body.substr(idx + 1).strip_edges()
			match key:
				"name": m.display_name = value
				"type": m.type = value
				_: pass
			continue
		var sep := line.find("|")
		var room_id := (line if sep < 0 else line.substr(0, sep)).strip_edges()
		var idea := "" if sep < 0 else line.substr(sep + 1).strip_edges()
		m.room_ids.append(room_id)
		m.room_paths.append("%s/%s.txt" % [rooms_dir, room_id])
		m.ideas.append(idea)
	if m.room_ids.is_empty():
		m.error = "Manifest ohne Räume"
	elif not TYPES.has(m.type):
		m.error = "Unbekannter Leveltyp '%s'" % m.type
	return m

static func single_room(path: String) -> LevelManifest:
	var m := LevelManifest.new()
	m.id = path.get_file().get_basename()
	m.room_ids.append(m.id)
	m.room_paths.append(path)
	m.ideas.append("")
	return m

func room_count() -> int:
	return room_ids.size()
