extends SceneTree

## Lauf N6, Strang K: Bilder von Neun Leben aus der echten Level-Szene (braucht ein Fenster).
##   export APPDATA="C:\dev\Inkarus\build\n6\k\appdata"
##   godot --path game --script res://../tools/dev/n6_k_shot.gd -- --modus=raum --skin=katze --out=ORDNER
## --modus=raum    Stehen, Laufen, Springen, Fallen: jedes Bild der Szene als NNN.png (danach frames_to_gif.py)
## --modus=echo    Echo frisch (Lache, Wachsen, nass) und eingetrocknet, Bild
## --modus=tinte   volle und fast leere Tinte (Verblassen), Bild
## --skin=ID  --welt=N  --zoom=F  --weg=ZEILEN (Tests der Raumform)

const ROOM := "# name: N6K
# par: 1
# ink: 3
##########
#........#
#........#
#........#
#S...#..E#
##########
"
var gs: Node
var cls: GDScript
var skin := "katze"
var modus := "raum"
var world := 1
var zoom := 1.6
var out_dir := ""
var scene: Node
var shot_no := 0

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "user://shot.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	load("res://scripts/universally/skins.gd").set("all_free", true)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(720, 1280)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--skin="): skin = a.substr(7)
		elif a.begins_with("--modus="): modus = a.substr(8)
		elif a.begins_with("--welt="): world = int(a.substr(7))
		elif a.begins_with("--zoom="): zoom = float(a.substr(7))
		elif a.begins_with("--out="): out_dir = a.substr(6)
	gs.settings["skin"] = skin
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var path := "C:/dev/Inkarus/build/n6/k/raum.txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(ROOM)
	f.close()
	cls.set("theme_override_world", world)
	cls.set("next_level_path", path)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(1.2).timeout
	scene = current_scene
	scene.hud.visible = false
	match modus:
		"raum":
			await _raum()
		"echo":
			await _echo()
		"tinte":
			await _tinte()
	quit(0)

const FOOT := Vector2(150, 760)

func _snap(name := "") -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var tile := img.get_region(Rect2i(0, 520, 720, 330)) if name == "" else img
	var p := out_dir + "/" + ("%03d.png" % shot_no if name == "" else name)
	tile.save_png(ProjectSettings.globalize_path(p))
	shot_no += 1

func _raum() -> void:
	var rows: Array = []
	scene.world.scale = Vector2(zoom, zoom)
	var spr: AnimatedSprite2D = scene.player_sprite
	scene.world.position += FOOT - spr.to_global(Vector2(0, 48))
	for i in 14:
		await process_frame
		await _snap()
	for step in [1, 1, 1, 1, 1, 1, 1]:
		scene.act_step(step)
		var guard := 0
		while scene.is_busy() and guard < 200:
			await process_frame
			guard += 1
			print("anim ", spr.animation, " ", spr.frame)
			await _snap()
		for i in 6:
			await process_frame
			await _snap()

func _echo() -> void:
	pass

func _tinte() -> void:
	pass
