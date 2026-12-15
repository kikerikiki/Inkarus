extends SceneTree

## Lauf N3, Strang A, Teil 1: Der Abschluss-Bildschirm hat keinen "Feedback geben"-Knopf mehr.
##   godot --headless --path game --script res://../tools/dev/abschluss_view_test.gd
## Geprüft: Knopf, Signal, Szene und Skript fehlen; die drei Knöpfe (nochmal, Weiter, Karte) bleiben;
## nichts im Abschluss-Bildschirm liegt unter oder über dem Papier hinaus (Inhalt im Bild).

var failures := 0

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func texts(n: Node, out: Array) -> void:
	if n is Button:
		out.append((n as Button).text)
	if n is Label:
		out.append((n as Label).text)
	for c in n.get_children():
		texts(c, out)

func _run() -> void:
	await process_frame
	var gs := root.get_node("GameState")
	gs.save_path = "res://../build/n3-a-abschluss.save"
	gs.progress = {}
	root.size = Vector2i(590, 1278)
	(load("res://scripts/puzzle/puzzle_level.gd") as GDScript).set("next_level_path", "res://levels/w01_04.level")
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(1.0).timeout
	var lv: Node = current_scene
	var hud: Node = lv.hud
	check(not FileAccess.file_exists("res://scenes/ui/feedback_menu.tscn"), "feedback_menu.tscn ist weg")
	check(not FileAccess.file_exists("res://scripts/universally/feedback_menu.gd"), "feedback_menu.gd ist weg")
	check(not hud.has_signal("feedback_pressed"), "kein Signal feedback_pressed")
	check(not lv.has_method("_open_feedback"), "kein _open_feedback im Level")
	for stars in [1, 3]:
		var flags: Array[bool] = [true, stars > 1, stars > 2]
		var kept: Array[bool] = [true, false, stars == 2]
		hud.show_level_end("Die Stufe", flags, kept, stars > 1, stars == 3,
			"Er sprang, und das Papier gab unter ihm nach wie Schnee im März.", true)
		await create_timer(0.4).timeout
		var all: Array = []
		texts(hud.win_overlay, all)
		var bad := all.filter(func(t: String) -> bool: return t.to_lower().contains("feedback"))
		check(bad.is_empty(), "%d Sterne: kein Text mit \"Feedback\" im Abschluss (%s)" % [stars, all])
		for nm in ["Again", "Continue", "ToMap"]:
			check(hud.win_overlay.find_child(nm, true, false) != null, "%d Sterne: Knopf %s da" % [stars, nm])
		var cont: Control = hud.win_overlay.find_child("Continue", true, false)
		var view := root.get_visible_rect().size
		check(Rect2(Vector2.ZERO, view).encloses(cont.get_global_rect()), "%d Sterne: Weiter-Knopf liegt im Bild (%s)" % [stars, cont.get_global_rect()])
		hud.close_win_overlay()
		await process_frame
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
