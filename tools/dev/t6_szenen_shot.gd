extends SceneTree
## Bilder zu Lauf T6, Strang Szenen (nur mit Fenster):
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"   (immer davor)
##   godot --path game --script res://../tools/dev/t6_szenen_shot.gd
## Je stumme Szene drei Bilder (Anfang, Mitte, Ende) nach
## docs/screenshots/t6/szenen/<id>_1..3.png, dazu der dunkle Tintenfresser,
## ein Platzhalter einer Bildfolge und ein Fetzen-Platzhalter im Level-Ende.

const OUT := "res://../docs/screenshots/t6/szenen/"
const SAVE := "res://../build/t6/szenen_shot.save"
const SOLUTIONS := "res://../tools/dev/solutions.json"
const EATER_ROOM := "res://../build/t6/eater_room.txt"

var gs: Node
var cls: GDScript
var SS: GDScript
var scene: Node
var solutions: Dictionary

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(OUT + name + ".png")
	print("Bild: ", name)

func running() -> bool:
	return SS.current != null and is_instance_valid(SS.current) and SS.current.is_running()

func idle() -> void:
	for i in 900:
		await process_frame
		if not scene._busy and not running() and not scene._transitioning:
			break
	await wait(0.2)

func open_level(level_id: String, room_index: int) -> void:
	gs.notes = {}
	gs.clear_run(level_id)
	if room_index > 0:
		gs.save_run(level_id, room_index, true, false)
	cls.theme_override_world = 0
	cls.next_level_path = load("res://scripts/puzzle/level_catalog.gd").path_for(level_id)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene

func hide_cards() -> void:
	scene.hud.hide_notes()
	scene.hud.set_tip("")

func play_action(a: Array) -> void:
	match str(a[0]):
		"m":
			scene.act_step(int(a[1]))
		"c":
			scene.act_walk([["c", int(a[1])]])
		"t":
			scene.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
		"s":
			scene.act_suck(Vector2i(int(a[1][0]), int(a[1][1])))

## Drei Bilder über die Laufzeit der Szene.
func film(id: String, dur: float) -> void:
	hide_cards()
	await wait(dur * 0.18)
	hide_cards()
	await snap(id + "_1")
	await wait(dur * 0.32)
	await snap(id + "_2")
	await wait(dur * 0.3)
	await snap(id + "_3")

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	gs.save_path = SAVE
	gs.wipe()
	gs.settings["reduce_motion"] = false
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	SS = load("res://scripts/puzzle/silent_scene.gd")
	SS.enabled = true
	root.size = Vector2i(540, 960)
	solutions = JSON.parse_string(FileAccess.get_file_as_string(SOLUTIONS))
	for d: Dictionary in SS.defs():
		var id := str(d["id"])
		var rid: String = SS.room_of(d)
		if rid == "":
			continue
		gs.scenes = {}
		var dur: float = SS.duration(d)
		await open_level(rid.substr(0, 6), int(rid.substr(7, 2)) - 1)
		if str(d["ausloeser"]) == "betreten":
			await film(id, dur)
		else:
			await wait(0.6)
			hide_cards()
			for a: Array in (solutions[rid] as Dictionary)["actions"]:
				play_action(a)
				for i in 600:
					await process_frame
					if running() or (not scene._busy and not scene._transitioning):
						break
				if running():
					break
				await idle()
			if running():
				await film(id, dur)
		await idle()
	# Tintenfresser (heute in keinem Raum): Probe-Raum in der Optik von Welt 1
	var f := FileAccess.open(EATER_ROOM, FileAccess.WRITE)
	f.store_string("# name: Fresser\n# par: 0\n# ink: 1\n#########\n#.......#\n#S..k..E#\n#########\n")
	f.close()
	gs.scenes = {}
	cls.theme_override_world = 1
	cls.next_level_path = EATER_ROOM
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(0.8)
	scene = current_scene
	hide_cards()
	await snap("fresser_dunkel")
	SS.start(scene, SS.by_id("w1_fresser"), [])
	await film("w1_fresser", SS.duration(SS.by_id("w1_fresser")))
	await idle()
	cls.theme_override_world = 0
	# Bildfolge: Platzhalter
	var seq: Node = load("res://scripts/ui/story_sequence.gd").play(root, "welt4")
	await wait(0.8)
	await snap("bildfolge_platzhalter")
	seq.queue_free()
	await wait(0.3)
	# Fetzen im Level-Ende (Welt 2, Level 5 = Fetzen 2.3)
	gs.scenes = {"w2_stein": true}
	await open_level("w02_05", 2)
	await wait(0.6)
	hide_cards()
	scene.run_drop = true
	scene._finish_level()
	await wait(1.6)
	await snap("fetzen_platzhalter")
	SS.enabled = false
	quit(0)
