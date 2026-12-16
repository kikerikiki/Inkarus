extends SceneTree

## Lauf N5, Strang A, Teil 1.1: Am Ende eines Levels kommt genau der Fetzen dieses Levels.
## Für JEDES Level mit Fetzen (alle Welten, DE und EN): Die echte Level-Szene wird geladen, der
## Durchgang endet mit eingesammeltem Tropfen (`_finish_level`), und der Text im Siegbildschirm ist
## der Text dieses Levels aus story.json (Welt, Platz in `fetzen.level`), und keiner sonst.
## Dazu: Ohne Tropfen (weder jetzt noch früher) kommt kein Text; Level ohne Fetzen zeigen keinen;
## früher gesammelt (kept) zeigt den Text ebenfalls; der Text eines anderen Levels steht nie da.
##   export APPDATA="C:\dev\Inkarus\build\n5\a\appdata" INKARUS_LANG=de
##   godot --headless --path game --script res://../tools/dev/n5_fetzen_view_test.gd

const SAVE := "res://../build/n5/a_fetzen_view_test.save"

var failures := 0
var gs: Node
var checked := 0

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	if not ok:
		print("FAIL ", message)
		failures += 1

## Der Soll-Text unabhängig vom Spielcode: Welt, Platz in der Liste der Fetzen-Level.
func _want(id: String, en: bool) -> String:
	var world := int(id.substr(1, 2))
	var nr := int(id.substr(4, 2))
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story.json"))
	var at: Array = d["fetzen"]["level"]
	var k := -1
	for i in at.size():
		if int(at[i]) == nr:
			k = i
	if k < 0:
		return ""
	if en:
		var e: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/fetzen_en.json"))
		return str(e[str(world)][k])
	return str(d["fetzen"][str(world)][k])

func _quote(lv: Node) -> String:
	var q: Node = lv.hud.win_overlay.find_child("ScrapText", true, false) if lv.hud.win_overlay != null else null
	return "" if q == null else (q as Label).text

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = SAVE
	gs.progress = {}
	create_timer(900).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var scene_script: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var story: GDScript = load("res://scripts/universally/story.gd")
	var with_scrap := 0
	var all_texts := {}
	for w in range(1, 6):
		for id: String in catalog.ids_for_world(w):
			var want := _want(id, false)
			if want != "":
				with_scrap += 1
				all_texts[want] = id
	check(with_scrap == 30, "30 Level mit Fetzen (%d)" % with_scrap)
	check(all_texts.size() == 30, "30 verschiedene Texte (%d)" % all_texts.size())
	for id: String in catalog.all_ids():
		if not id.begins_with("w0"):
			continue
		var is_final: bool = catalog.is_finale(id)
		for variant in ["jetzt", "frueher", "keiner"]:
			gs.progress = {}
			if variant == "frueher":
				gs.complete_level(id, false, true)
			scene_script.next_level_path = catalog.path_for(id)
			change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
			await create_timer(0.35).timeout
			var lv: Node = current_scene
			if lv == null or lv.get("manifest") == null:
				check(false, "%s: Level-Szene fehlt" % id)
				continue
			check(lv.manifest.id == id, "%s: Manifest ist das Level (%s)" % [id, lv.manifest.id])
			if is_final:
				# Das letzte Level des Spiels hat keinen Siegbildschirm (Abspann), nur die Zuordnung.
				check(story.scrap_text(id) == _want(id, false), "%s: Text des Finales" % id)
				break
			lv.run_drop = variant == "jetzt"
			lv._finish_level()
			await create_timer(0.1).timeout
			var got := _quote(lv)
			var want := _want(id, false)
			var has_drop: bool = lv._has_drop
			if not has_drop or variant == "keiner" or want == "":
				check(got == "", "%s (%s): kein Text (war %s)" % [id, variant, got])
			else:
				check(got == "„%s“" % want, "%s (%s): Text des Levels (war %s)" % [id, variant, got])
				for other in all_texts:
					if other != want:
						check(not got.contains(str(other)), "%s (%s): Text von %s" % [id, variant, all_texts[other]])
			checked += 1
	# Englisch: Zuordnung über die Fetzen-API (die Szene nutzt dieselbe Funktion).
	var lang: GDScript = load("res://scripts/universally/lang.gd")
	lang.call("set_language", "en")
	for w in range(1, 6):
		for id: String in catalog.ids_for_world(w):
			check(story.scrap_text(id) == _want(id, true), "%s: englischer Text" % id)
	lang.call("set_language", "de")
	gs.wipe()
	print("== %d Läufe, %d Fehler ==" % [checked, failures])
	quit(1 if failures > 0 else 0)
