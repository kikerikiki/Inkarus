extends SceneTree

## Lauf S1, Strang 2: InkyStill von Asche, Regen und Frosch nebeneinander (mit Fenster).
##   godot --path game --script res://../tools/dev/s1_strang2_still.gd -- <pfad.png>
func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/s1_2/still.save"
	root.get_node("GameState").set("progress", {})
	load("res://scripts/universally/skins.gd").set("all_free", true)
	var still: GDScript = load("res://scripts/ui/inky_still.gd")
	var out := "res://../docs/screenshots/s1/frosch/inkystill.png"
	for a in OS.get_cmdline_user_args():
		out = a
	var imgs: Array = []
	for id in ["asche", "regen", "frosch"]:
		imgs.append(await still.render(root, id, 200.0, Vector2i(300, 420), 1.2))
	var sheet := Image.create(900, 420, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.97, 0.95, 0.9))
	for i in imgs.size():
		sheet.blend_rect(imgs[i], Rect2i(0, 0, 300, 420), Vector2i(i * 300, 0))
	sheet.save_png(ProjectSettings.globalize_path(out))
	print("Bild: ", out)
	quit(0)
