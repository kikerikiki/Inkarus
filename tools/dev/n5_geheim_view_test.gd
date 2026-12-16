extends SceneTree

## Lauf N5, Strang A, Teil 2: geheime Ausgänge. Je Welt das Level mit dem geheimen Ausgang
## (w01_07, w02_08, w03_11, w04_11, w05_10):
##  Zustand (GameState): zuerst geheim -> Level nicht geschafft, nächstes Level zu, Tropfen bleibt;
##   danach normal -> geschafft, nächstes offen; zuerst normal, dann geheim -> beides bleibt, nichts
##   wird weggenommen; ein alter Stand (Level schon geschafft) behält sein „geschafft“.
##  Szene (echtes Level): der letzte Raum endet auf `X`: Siegbildschirm mit Hinweis, „Weiter“ führt
##   direkt in das geheime Level (w0N_13), `Zur Karte` und die normale Rückkehr auf die Karte; endet
##   er auf `E`, führt „Weiter“ wie bisher auf die Karte.
## Hinweis: In Welt 5 liegt `X` im ersten Raum von w05_10 (der Durchgang geht danach weiter); die
## Szene wird dort trotzdem mit dem Ausgang im letzten Raum geprüft (Verhalten des Spiels, nicht der Regel).
##   export APPDATA="C:\dev\Inkarus\build\n5\a\appdata" INKARUS_LANG=de
##   godot --headless --path game --script res://../tools/dev/n5_geheim_view_test.gd

const SAVE := "res://../build/n5/a_geheim_view_test.save"
const SECRET := {1: "w01_07", 2: "w02_08", 3: "w03_11", 4: "w04_11", 5: "w05_10"}

var failures := 0
var gs: Node
var cat: GDScript
var scene_script: GDScript
var checks := 0

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

## Alle Level der Welt vor `id` geschafft (normal), so dass `id` offen ist.
func _open_up_to(id: String) -> void:
	gs.progress = {}
	for w in range(1, cat.world_of(id)):
		for other: String in cat.path_ids(w):
			gs.complete_level(other, false, false)
	for other: String in cat.path_ids(cat.world_of(id)):
		if other == id:
			break
		gs.complete_level(other, false, false)

func _state_tests() -> void:
	print("== Zustand ==")
	for w in range(1, 6):
		var id: String = SECRET[w]
		var nxt: String = cat.next_id(id)
		var bonus: String = cat.bonus_of(w)
		check(nxt != "" and bonus != "", "Welt %d: %s hat ein nächstes Level (%s) und ein geheimes Level (%s)" % [w, id, nxt, bonus])
		# --- zuerst geheim, dann normal
		_open_up_to(id)
		check(cat.is_unlocked(id) and not cat.is_unlocked(nxt), "Welt %d: %s offen, %s zu" % [w, id, nxt])
		var fl: Array[bool] = gs.complete_level(id, false, true, true)
		check(not fl[0] and fl[2], "Welt %d: geheim verlassen: nicht geschafft, Tropfen im Ergebnis" % w)
		check(not gs.is_solved(id), "Welt %d: %s nach dem geheimen Ausgang nicht geschafft" % [w, id])
		check(not cat.is_unlocked(nxt), "Welt %d: %s bleibt zu" % [w, nxt])
		check(gs.star_flags(id)[2] and gs.left_via_secret(id), "Welt %d: Tropfen bleibt gespeichert" % w)
		gs.mark_secret(w)
		check(cat.is_unlocked(bonus), "Welt %d: geheimes Level %s offen" % [w, bonus])
		fl = gs.complete_level(id, false, false)
		check(fl[0] and gs.is_solved(id) and cat.is_unlocked(nxt), "Welt %d: danach normal: geschafft, %s offen" % [w, nxt])
		check(gs.star_flags(id)[2], "Welt %d: der Tropfen vom geheimen Durchgang bleibt" % w)
		# --- zuerst normal, dann geheim
		_open_up_to(id)
		gs.complete_level(id, true, false)
		check(cat.is_unlocked(nxt), "Welt %d: normal zuerst: %s offen" % [w, nxt])
		fl = gs.complete_level(id, false, true, true)
		check(gs.is_solved(id) and cat.is_unlocked(nxt), "Welt %d: danach geheim: geschafft und %s bleiben" % [w, nxt])
		var sf: Array[bool] = gs.star_flags(id)
		check(sf[0] and sf[1] and sf[2], "Welt %d: Sterne alle behalten (geschafft, sparsam, Tropfen)" % w)
		# --- alter Stand: schon geschafft ohne secret_out
		_open_up_to(id)
		gs.progress[id] = {"done": true, "thrifty": false, "drop": false, "room": 0, "run_thrifty": true, "run_drop": false}
		gs.complete_level(id, false, false, true)
		check(gs.is_solved(id) and cat.is_unlocked(nxt), "Welt %d: alter Stand bleibt geschafft" % w)
	gs.progress = {}

func _scene_tests() -> void:
	print("== Szene ==")
	for w in range(1, 6):
		var id: String = SECRET[w]
		var bonus: String = cat.bonus_of(w)
		var nxt: String = cat.next_id(id)
		for variant in ["geheim", "normal"]:
			_open_up_to(id)
			gs.mark_secret(w)
			scene_script.next_level_path = cat.path_for(id)
			change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
			await create_timer(0.4).timeout
			var lv: Node = current_scene
			var last: int = lv.rooms.size() - 1
			lv.room_index = last
			lv._enter_room(last)
			lv._room_won({"t": "win", "secret": variant == "geheim"})
			await create_timer(0.3).timeout
			var overlay: Control = lv.hud.win_overlay
			check(overlay != null, "%s (%s): Siegbildschirm da" % [id, variant])
			var hint: Node = overlay.find_child("SecretOpen", true, false) if overlay != null else null
			if variant == "geheim":
				check(hint != null, "%s: Hinweis, dass der normale Ausgang fehlt" % id)
				check(not gs.is_solved(id) and not cat.is_unlocked(nxt), "%s: nicht geschafft, %s zu" % [id, nxt])
				check(lv.secret_target() == bonus, "%s: „Weiter“ zielt auf %s" % [id, bonus])
				lv._continue()
				await create_timer(1.6).timeout
				var now: Node = current_scene
				check(now != null and now.get("manifest") != null and now.manifest.id == bonus,
					"%s: „Weiter“ startet direkt %s (ist %s)" % [id, bonus, str(now.manifest.id) if now != null and now.get("manifest") != null else "?"])
				check(not cat.is_unlocked(nxt), "%s: %s nach dem Start des geheimen Levels weiter zu" % [id, nxt])
			else:
				check(hint == null, "%s: normal verlassen: kein Hinweis" % id)
				check(gs.is_solved(id) and cat.is_unlocked(nxt), "%s: geschafft, %s offen" % [id, nxt])
				check(lv.secret_target() == "", "%s: normal: „Weiter“ geht auf die Karte" % id)
				lv._continue()
				await create_timer(1.6).timeout
				var m: Script = current_scene.get_script() if current_scene != null else null
				check(m != null and m.resource_path.ends_with("world_map.gd"), "%s: normal: Karte" % id)
	# Die Karte spielt das Ergebnis eines nur geheim verlassenen Levels ohne Fehler ab
	# und lässt das nächste Level zu.
	_open_up_to("w01_07")
	gs.mark_secret(1)
	gs.complete_level("w01_07", false, false, true)
	scene_script.next_level_path = ""
	gs.set_map_pos(1, "w01_07")
	var wm: GDScript = load("res://scripts/ui/world_map.gd")
	wm.pending_result = {"id": "w01_07", "before": [false, false, false] as Array, "secret_new": true}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(3.0).timeout
	check(not cat.is_unlocked("w01_08"), "Karte nach geheimem Ausgang: w01_08 bleibt zu")
	check(current_scene.get("current_id") != "w01_08", "Karte: Inky läuft nicht nach w01_08")

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = SAVE
	gs.progress = {}
	gs.secrets = {}
	create_timer(600).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	cat = load("res://scripts/puzzle/level_catalog.gd")
	scene_script = load("res://scripts/puzzle/puzzle_level.gd")
	_state_tests()
	await _scene_tests()
	gs.wipe()
	print("== %d Prüfungen, %d Fehler ==" % [checks, failures])
	quit(1 if failures > 0 else 0)
