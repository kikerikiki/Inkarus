class_name PlaytestNotes
extends RefCounted

## Lauf Playtest: Notizen für Kikis Spieltest (nur Debug-Build, siehe TestMode).
## Der Notiz-Knopf im Pausenmenü schreibt einen Eintrag an `playtest_notizen.txt`:
## Raum, Zeit, Zug-Stand und ein kurzer Text. Die Datei lässt sich teilen.
##
## Alles hier LIEST nur: Zustand, Raumdaten und die Mitschrift der Aktionen
## (PuzzleLevelScene.move_log). Die Regeln bleiben unberührt.
##
## Zug-Stand (Auslegung, siehe DECISIONS): Zahl der Züge seit Raumbeginn, die
## Zugfolge in der Schreibweise des Solvers (`R L U D T3,4 S3,4`, wie
## `solution` in challenge.json), benutzte und volle Tinte, Inkys Zelle und
## tot/lebend. Die Folge führt, mit PuzzleRules vom Anfang des Raums nachgespielt,
## zum selben `state.key()`.

const FILE_NAME := "playtest_notizen.txt"
const MAX_TEXT := 400
const SHARE_TITLE := "Inkarus Playtest-Notizen"

## Wohin geschrieben wird (Tests lenken um).
static var path := "user://" + FILE_NAME

# ---------------------------------------------------------------- Zugfolge

## Eine Aktion in der Schreibweise des Solvers.
static func token(a: Array) -> String:
	match str(a[0]):
		"m":
			return "R" if int(a[1]) > 0 else "L"
		"c":
			return "U" if int(a[1]) < 0 else "D"
		"t":
			return "T%d,%d" % [(a[1] as Vector2i).x, (a[1] as Vector2i).y]
	return "S%d,%d" % [(a[1] as Vector2i).x, (a[1] as Vector2i).y]

## "1 Zug", "3 Züge".
static func moves_noun(n: int) -> String:
	return "%d Zug" % n if n == 1 else "%d Züge" % n

static func moves_text(moves: Array) -> String:
	var out := PackedStringArray()
	for a: Array in moves:
		out.append(token(a))
	return " ".join(out)

## Zugfolge als Text -> Aktionen im Format der Regeln; null bei einem Fehler.
static func parse(text: String) -> Variant:
	var out: Array = []
	for w in text.split(" ", false):
		var c := w.substr(0, 1)
		if w == "R" or w == "L":
			out.append(["m", 1 if w == "R" else -1])
		elif w == "U" or w == "D":
			out.append(["c", -1 if w == "U" else 1])
		elif (c == "T" or c == "S") and w.substr(1).split(",").size() == 2:
			var xy := w.substr(1).split(",")
			if not (xy[0].is_valid_int() and xy[1].is_valid_int()):
				return null
			out.append(["t" if c == "T" else "s", Vector2i(int(xy[0]), int(xy[1]))])
		else:
			return null
	return out

## Spielt eine Zugfolge vom Anfang des Raums durch die echten Regeln; null,
## wenn eine Aktion abgelehnt wird.
static func replay(data: PuzzleLevelData, text: String) -> Variant:
	var acts: Variant = parse(text)
	if acts == null:
		return null
	var s := PuzzleRules.initial_state(data)
	for a: Array in acts:
		var ev: Array = []
		match str(a[0]):
			"m": ev = PuzzleRules.apply_move(data, s, int(a[1]))
			"c": ev = PuzzleRules.apply_climb(data, s, int(a[1]))
			"t": ev = PuzzleRules.apply_throw(data, s, a[1])
			"s": ev = PuzzleRules.apply_suck(data, s, a[1])
		if ev.is_empty():
			return null
	return s

# ---------------------------------------------------------------- Eintrag

## Was der Eintrag vom Spiel festhält, im Augenblick des Antippens.
static func snapshot(scene: PuzzleLevelScene) -> Dictionary:
	var s := scene.state
	var moves := scene.move_log()
	return {
		"time": Time.get_datetime_string_from_system(false, true),
		"level": scene.manifest.id,
		"room": scene.data.id if scene.data.id != "" else scene.manifest.id,
		"room_no": scene.room_index + 1,
		"room_count": scene.rooms.size(),
		"count": moves.size(),
		"moves": moves_text(moves),
		"spent": s.spent,
		"budget": PuzzleRules.budget_of(scene.data, s),
		"cell": s.player,
		"dead": s.dead,
		"won": s.won,
		"key": s.key(),
	}

static func build_label() -> String:
	var version := str(ProjectSettings.get_setting("application/config/version", "ohne Version"))
	return "%s (%s), Godot %s, %s" % [version,
		"debug" if OS.is_debug_build() else "release",
		Engine.get_version_info().get("string", "?"), OS.get_name()]

## Der Eintrag als Text (immer mit Leerzeile davor, damit angehängte Einträge
## sich trennen).
static func format_entry(snap: Dictionary, text: String, test_mode: bool) -> String:
	var cell: Vector2i = snap["cell"]
	var life := "tot" if bool(snap["dead"]) else "lebend"
	if bool(snap["won"]):
		life += ", Raum geschafft"
	var note := text.strip_edges().replace("\r", " ").replace("\n", " ")
	if note.length() > MAX_TEXT:
		note = note.substr(0, MAX_TEXT)
	var moves := str(snap["moves"])
	return "\n".join([
		"=== %s ===" % snap["time"],
		"Raum:       %s (Level %s, Raum %d von %d)" % [snap["room"], snap["level"],
			snap["room_no"], snap["room_count"]],
		"Zug-Stand:  %s seit Raumbeginn" % moves_noun(int(snap["count"])),
		"Zugfolge:   %s" % (moves if moves != "" else "(leer)"),
		"Tinte:      %d von %d benutzt" % [int(snap["spent"]), int(snap["budget"])],
		"Inky:       Zelle %d,%d, %s" % [cell.x, cell.y, life],
		"Test-Modus: %s" % ("ja" if test_mode else "nein"),
		"Build:      %s" % build_label(),
		"Text:       %s" % (note if note != "" else "(ohne Text)"),
		"", ""])

## Hängt den Eintrag an die Datei an (nie überschreiben). Rückgabe: "" oder
## die Fehlermeldung.
static func append_entry(entry: String) -> String:
	var f: FileAccess = null
	if FileAccess.file_exists(path):
		f = FileAccess.open(path, FileAccess.READ_WRITE)
		if f != null:
			f.seek_end()
	else:
		f = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return "Datei nicht schreibbar (Fehler %d)" % FileAccess.get_open_error()
	f.store_string(entry)
	var err := f.get_error()
	f.close()
	if err != OK:
		return "Schreiben schlug fehl (Fehler %d)" % err
	return ""

static func read_all() -> String:
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path)

static func entry_count() -> int:
	var all := read_all()
	return all.count("\n=== ") + (1 if all.begins_with("=== ") else 0)

# ---------------------------------------------------------------- Teilen

## Teilt die Datei. Rückgabe: {"ok": bool, "how": "android_file" | "android_text"
## | "folder" | "clipboard", "error": String}. Fängt jeden Fehler ab; es wird
## nichts automatisch gesendet, der Spieler wählt im System-Dialog selbst.
static func share() -> Dictionary:
	var content := read_all()
	if content == "":
		return {"ok": false, "how": "", "error": "Es gibt noch keine Notiz."}
	var os_name := OS.get_name()
	if os_name == "Android":
		return _share_android(content)
	if os_name == "Windows" or os_name == "macOS" or os_name == "Linux" or os_name == "FreeBSD":
		var err := OS.shell_show_in_file_manager(ProjectSettings.globalize_path(path), true)
		if err == OK:
			return {"ok": true, "how": "folder", "error": ""}
	DisplayServer.clipboard_set(content)
	return {"ok": true, "how": "clipboard", "error": ""}

const AUTHORITY := "dev.kiki.inkarus.fileprovider"
const ACTION_SEND := "android.intent.action.SEND"
const EXTRA_STREAM := "android.intent.extra.STREAM"
const EXTRA_TEXT := "android.intent.extra.TEXT"
const EXTRA_SUBJECT := "android.intent.extra.SUBJECT"
const FLAG_GRANT_READ_URI_PERMISSION := 1

static func _share_android(content: String) -> Dictionary:
	var how := "android_file"
	var why := ""
	var result := _android_send(true)
	if not bool(result["ok"]):
		why = str(result["error"])
		how = "android_text"
		result = _android_send(false, content)
	if bool(result["ok"]):
		return {"ok": true, "how": how, "error": why}
	DisplayServer.clipboard_set(content)
	return {"ok": true, "how": "clipboard", "error": "%s | %s" % [why, result["error"]]}

## Öffnet den System-Teilen-Dialog. `as_file`: die Datei über den FileProvider
## (content-URI); sonst der Inhalt als EXTRA_TEXT.
static func _android_send(as_file: bool, content := "") -> Dictionary:
	if not Engine.has_singleton("AndroidRuntime"):
		return {"ok": false, "error": "kein AndroidRuntime"}
	var runtime: Object = Engine.get_singleton("AndroidRuntime")
	var activity: Object = runtime.getActivity()
	if activity == null:
		return {"ok": false, "error": "keine Activity"}
	JavaClassWrapper.get_exception()   # alte Ausnahme verwerfen
	var intent_class: Object = JavaClassWrapper.wrap("android.content.Intent")
	if intent_class == null:
		return {"ok": false, "error": "Intent nicht erreichbar"}
	var intent: Object = intent_class.Intent()
	intent.setAction(ACTION_SEND)
	intent.setType("text/plain")
	intent.putExtra(EXTRA_SUBJECT, SHARE_TITLE)
	if as_file:
		var uri: Variant = _content_uri(activity)
		if uri == null:
			return {"ok": false, "error": "keine content-URI (FileProvider)"}
		intent.putExtra(EXTRA_STREAM, uri)
		intent.addFlags(FLAG_GRANT_READ_URI_PERMISSION)
	else:
		intent.putExtra(EXTRA_TEXT, content)
	var exc: Object = JavaClassWrapper.get_exception()
	if exc != null:
		return {"ok": false, "error": "Intent: " + str(exc.toString())}
	var chooser: Object = intent_class.createChooser(intent, SHARE_TITLE)
	if chooser != null and as_file:
		chooser.addFlags(FLAG_GRANT_READ_URI_PERMISSION)
	activity.startActivity(chooser if chooser != null else intent)
	exc = JavaClassWrapper.get_exception()
	if exc != null:
		return {"ok": false, "error": "startActivity: " + str(exc.toString())}
	return {"ok": true, "error": ""}

## content-URI der Datei über den FileProvider der App; null, wenn er sich
## nicht ansprechen lässt (der Manifest-Eintrag `androidx.startup...` trägt
## dieselbe Authority).
static func _content_uri(activity: Object) -> Variant:
	var provider: Object = JavaClassWrapper.wrap("androidx.core.content.FileProvider")
	var file_class: Object = JavaClassWrapper.wrap("java.io.File")
	if provider == null or file_class == null:
		return null
	var file: Object = file_class.File(ProjectSettings.globalize_path(path))
	var uri: Variant = provider.getUriForFile(activity, AUTHORITY, file)
	if JavaClassWrapper.get_exception() != null:
		return null
	return uri
