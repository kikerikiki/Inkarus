extends SceneTree

## Lauf T7: Belegbilder (nur mit Fenster), Bildfolgen für GIFs:
##   export APPDATA="C:\dev\Inkarus\build\t7\t\appdata"
##   godot --fixed-fps 60 --path game --script res://../tools/dev/t7_shot.gd -- <fall> [<fall> ...]
## Fälle: stufe, stufe_tod, tuer, tuer_alt, falt, falt_alt, waage, waage_alt, block,
##        block_alt, risswand
## Jedes zweite Bild (30 B/s) des Raums nach build/t7/t/frames/<fall>/NNN.png;
## `python tools/dev/t7_gif.py <fall>` macht daraus ein GIF.

const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")
const LevelData := preload("res://scripts/puzzle/puzzle_level_data.gd")
const OUT := "res://../build/t7/t/frames/"
const DIR := "res://../build/t7_shot_rooms/"

const STUFE := "######\n#....#\n#S#.E#\n######"
const STUFE_TOD := "######\n#....#\n#x.E.#\n#S#..#\n######"
const TUER := "#########\n#.......#\n#.S.P...#\n##D######\n#...E...#\n#########"
const FALT := "#########\n#.......#\n#.S.P...#\n##U######\n#...E...#\n#########"
const BLOCK := "#########\n#.......#\n#..B.P.S#\n###D#####\n#...E...#\n#########"

var cls: GDScript
var anim_cls: GDScript
var scene: Node
var out_dir := ""
var n := 0
var every := 2   # jedes `every`-te Bild wird gespeichert (1 = alle)

func _init() -> void:
	_run()

func grab_frame(region: Rect2i) -> void:
	await RenderingServer.frame_post_draw
	n += 1
	if n % every != 0:
		return
	var img := root.get_texture().get_image()
	img = img.get_region(region.intersection(Rect2i(Vector2i.ZERO, img.get_size())))
	img.save_png("%s/%03d.png" % [out_dir, n / every])

func load_text(name: String, text: String, extra := "", world := 0) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := DIR + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 1\n# ink: 2\n%s%s\n" % [name, extra, text])
	f.close()
	await load_path(path, world)

func load_path(path: String, world: int) -> void:
	cls.theme_override_world = world
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	for i in 40:
		await process_frame
	scene = current_scene
	scene.hud.hide_notes()
	for i in 40:
		await process_frame

func set_state(s: PuzzleState) -> void:
	scene.anim.cancel()
	scene._busy = false
	scene.state = s.clone()
	scene.current_room().sync_objects(scene.state, false)
	scene._place_player()
	scene.set_facing(1)
	scene.sync_board()
	for i in 20:
		await process_frame

func region() -> Rect2i:
	var tf := root.get_final_transform()
	var a: Vector2 = tf * scene.cell_screen(Vector2i(0, 0))
	var data = scene.data
	var b: Vector2 = tf * scene.cell_screen(Vector2i(data.cols - 1, data.rows - 1))
	var half := (b - a) / Vector2(maxf(data.cols - 1, 1), maxf(data.rows - 1, 1)) * 0.5
	return Rect2i(Vector2i(a - half), Vector2i(b - a + half * 2.0))

func throw_to(rest: Vector2i) -> Array:
	for t: Vector2i in Rules.valid_throw_targets(scene.data, scene.state):
		var s: PuzzleState = scene.state.clone()
		Rules.apply_throw(scene.data, s, t)
		if s.statues.has(rest) or s.wet.has(rest):
			return ["t", [t.x, t.y]]
	return []

func act(a: Array) -> void:
	match str(a[0]):
		"t": scene.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
		"s": scene.act_suck(Vector2i(int(a[1][0]), int(a[1][1])))
		"m": scene.act_walk([["m", int(a[1])]])
		"c": scene.act_walk([["c", int(a[1])]])

func apply_rules(data: PuzzleLevelData, s: PuzzleState, a: Array) -> Array:
	match str(a[0]):
		"m": return Rules.apply_move(data, s, int(a[1]))
		"c": return Rules.apply_climb(data, s, int(a[1]))
		"t": return Rules.apply_throw(data, s, Vector2i(int(a[1][0]), int(a[1][1])))
		"s": return Rules.apply_suck(data, s, Vector2i(int(a[1][0]), int(a[1][1])))
	return []

## Nimmt `after` Sekunden vor der Aktion, die Aktion und `tail` Sekunden danach auf.
func record(name: String, action: Array, tail := 0.8) -> void:
	out_dir = ProjectSettings.globalize_path(OUT + name)
	DirAccess.make_dir_recursive_absolute(out_dir)
	var reg := region()
	n = 0
	for i in 10:
		await grab_frame(reg)
	act(action)
	var quiet := 0
	for i in 900:
		await grab_frame(reg)
		if not scene._busy and not scene.anim.visuals_busy():
			quiet += 1
			if quiet > int(tail * 60.0):
				break
		else:
			quiet = 0
	print("Fall ", name, ": ", n / 2, " Bilder")

func _run() -> void:
	await process_frame
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	anim_cls = load("res://scripts/puzzle/level_animator.gd")
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/t7/t/shot-progress.save"
	gs.progress = {}
	gs.notes = {}
	root.size = Vector2i(360, 800)
	for name: String in OS.get_cmdline_user_args():
		anim_cls.order_legacy = name.ends_with("_alt")
		var base := name.trim_suffix("_alt")
		match base:
			"fuesse_exakt", "fuesse_exakt_zeitlupe", "fuesse_zwei", "fuesse_zwei_zeitlupe":
				# Sechs Schritte durch die Reihe; Weg-Variante: exakt (0) oder 2 Zellen je Zyklus.
				anim_cls.foot_cells = 2.0 if name.begins_with("fuesse_zwei") else 0.0
				Engine.time_scale = 0.2 if name.ends_with("zeitlupe") else 1.0
				await load_text("fuesse", "##########\n#........#\n#S......E#\n##########")
				var reg2 := region()
				out_dir = ProjectSettings.globalize_path(OUT + name)
				DirAccess.make_dir_recursive_absolute(out_dir)
				n = 0
				every = 1
				for i in 6:
					await grab_frame(reg2)
				scene.act_walk(Rules.pathfind(scene.data, scene.state, Vector2i(7, 2)))
				var frames_n := 300 if name.ends_with("zeitlupe") else 90
				for i in frames_n:
					await grab_frame(reg2)
				Engine.time_scale = 1.0
				every = 2
				anim_cls.foot_cells = 0.0
				print("Fall ", name, ": ", n, " Bilder")
			"stufe":
				await load_text("stufe", STUFE)
				await record(name, ["m", 1])
			"stufe_tod":
				await load_text("stufe_tod", STUFE_TOD)
				await record(name, ["m", 1])
			"tuer", "falt":
				await load_text(base, TUER if base == "tuer" else FALT, "" if base == "tuer" else "# fold: inverse\n")
				await record(name, throw_to(Vector2i(4, 2)))
			"block":
				await load_text("block", BLOCK)
				var path := Rules.pathfind(scene.data, scene.state, Vector2i(5, 2))
				scene.act_walk(path)
				out_dir = ProjectSettings.globalize_path(OUT + name)
				DirAccess.make_dir_recursive_absolute(out_dir)
				var reg := region()
				n = 0
				for i in 360:
					await grab_frame(reg)
					if i > 60 and not scene._busy and not scene.anim.visuals_busy():
						break
			"waage", "risswand":
				var id := "w02_05_01" if base == "waage" else "w02_02_02"
				var f := FileAccess.open("res://../tools/dev/solutions.json", FileAccess.READ)
				var sol: Dictionary = JSON.parse_string(f.get_as_text())
				var catalog_script: GDScript = load("res://scripts/puzzle/level_catalog.gd")
				var manifest_script: GDScript = load("res://scripts/puzzle/level_manifest.gd")
				var m = manifest_script.load_from_file(catalog_script.path_for(id.substr(0, 6)))
				var path: String = m.room_paths[m.room_ids.find(id)]
				await load_path(path, 2)
				var data: PuzzleLevelData = scene.data
				var s := Rules.initial_state(data)
				var want := "scale_ride" if base == "waage" else "crack"
				var acts: Array = sol[id]["actions"]
				if id == "w02_02_02":
					# Lösung des neuen Raums (T2,1 R R R R L R L), falls solutions.json noch alt ist
					acts = [["t", [2, 1]], ["m", 1], ["m", 1], ["m", 1], ["m", 1], ["m", -1], ["m", 1], ["m", -1]]
				var played := s.clone()
				for a: Array in acts:
					var before := s.clone()
					var ev := apply_rules(data, s, a)
					var hit := false
					for e: Dictionary in ev:
						hit = hit or e["t"] == want
					if hit and (base != "waage" or str(a[0]) == "t"):
						await set_state(before)
						await record(name, a, 1.0)
						break
	quit()
