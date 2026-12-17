extends SceneTree

## Lauf N8, Strang E: Belegbilder ganzer Räume (braucht ein Fenster), JPG 1080 x 1920:
##   export APPDATA="C:\dev\Inkarus\build\n8\e\appdata" INKARUS_LANG=de
##   godot --path game --script res://../tools/dev/n8_e_shot.gd -- --out=<ABSOLUTER Pfad> [--raum=w03_11_01,...] [--probe]
## Ohne --raum: je Welt Räume mit möglichst vielen neuen Elementen. `--probe` baut je Welt zusätzlich einen
## Schaubild-Raum mit allen neuen Zeichen der Welt (keine echte Aufgabe). Dazu für Welt 3 die Zustände:
## Seidenpapier heil und gerissen, Schere offen, Warnung und zu (ganze Räume und ein Streifen aus Ausschnitten).
## Der Raumrand ist der aus N7 (Strang R baut ihn gleichzeitig um).

const DEFAULT_ROOMS := ["w01_13_03", "w01_12_01", "w01_11_02", "w02_11_02", "w02_12_02", "w02_10_02",
	"w04_10_03", "w04_08_03", "w04_10_01", "w05_12_02", "w05_12_05", "w05_10_01", "w05_09_02"]
const PROBES := {
	1: "##########\n#S.i.N..E#\n#.D.F.H..#\n#.R....R.#\n#..k.x..o#\n##########",
	2: "##########\n#S.D.F.HE#\n#.g.a..O.#\n#...%....#\n##########",
	4: "##########\n#K.I.u.vE#\n#S.D.F.H.#\n##########",
	5: "##########\n#S.l.z..E#\n#.e.w.n..#\n#Y.D.F.H.#\n##########",
}
const CS := 72.0

var scene: Node
var out := ""
var rooms: Array = DEFAULT_ROOMS.duplicate()
var with_probe := false
var size := Vector2i(1080, 1920)
var PR: GDScript
var PS: GDScript
var cls: GDScript
var gs: Node

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func settle() -> void:
	for i in 600:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			break
	await wait(0.6)

func save_jpg(img: Image, name: String) -> void:
	var rgb := img.duplicate()
	rgb.convert(Image.FORMAT_RGB8)
	rgb.save_jpg("%s/%s.jpg" % [out, name], 0.88)

func shot(name: String) -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	save_jpg(img, name)
	print("Bild ", name, " ", img.get_size())
	return img

func crop_of(img: Image, cell: Vector2i, cells: float) -> Image:
	var rm: Node2D = scene.current_room()
	var k := float(size.x) / 720.0
	var c: Vector2 = rm.get_global_transform() * rm.grid.cell_center(cell) * k
	var half := cells * 0.5 * CS * k
	var r := Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0)
	r.position.x = clampf(r.position.x, 0.0, float(size.x) - r.size.x)
	r.position.y = clampf(r.position.y, 0.0, float(size.y) - r.size.y)
	return img.get_region(Rect2i(r))

func open_room(path: String, world: int) -> void:
	gs.notes = {}
	cls.set("theme_override_world", world)
	cls.set("next_level_path", path)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	scene = current_scene
	scene.hud.hide_notes()
	await settle()

func find_all(rv: Node, ch: String) -> Array:
	var res: Array = []
	for r in rv.data.rows:
		for c in rv.data.cols:
			if rv.data.at(Vector2i(c, r)) == ch:
				res.append(Vector2i(c, r))
	return res

func world3_states() -> void:
	var rid := "w03_09_02"
	await open_room("res://levels/rooms/%s.txt" % rid, 3)
	var rv: Node = scene.current_room()
	var ps := find_all(rv, "p")
	var ls := find_all(rv, "L")
	var runs: Array = []
	for r in rv._runs:
		if r.kind == "p":
			runs.append(r)
	var torn = PR.initial_state(rv.data)
	for c: Vector2i in ps:
		torn.used[PS.used_key(c, "p")] = true
	var heil = PR.initial_state(rv.data)
	var tiles: Array = []
	var focus: Vector2i = ps[0]
	# 1: heil, Schere offen
	for r in runs:
		r.refresh(heil, true)
	for c: Vector2i in ls:
		var sc = rv.paper_at(c)
		sc._set_warn(false, true)
		sc.art.still(0)
	await wait(0.3)
	var img := await shot(rid + "_seidenpapier_heil_schere_offen")
	tiles.append(crop_of(img, ls[0], 4.0))
	tiles.append(crop_of(img, focus, 4.0))
	# 2: Warnung (Schein an), zwei Phasen des Pulses
	for c: Vector2i in ls:
		rv.paper_at(c)._set_warn(true, true)
	await wait(0.05)
	var low := 9.0
	var high := -9.0
	var best_lo: Image = null
	var best_hi: Image = null
	var t0 := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) < 1700.0:
		await RenderingServer.frame_post_draw
		var a: float = rv.paper_at(ls[0]).glow_alpha()
		if a < low:
			low = a
			best_lo = root.get_texture().get_image()
		if a > high:
			high = a
			best_hi = root.get_texture().get_image()
	save_jpg(best_hi, rid + "_schere_warnung")
	print("Warnung: Deckkraft %.2f bis %.2f" % [low, high])
	tiles.append(crop_of(best_lo, ls[0], 4.0))
	tiles.append(crop_of(best_hi, ls[0], 4.0))
	# 3: zugeschnappt, Seidenpapier gerissen
	for r in runs:
		r.refresh(torn, true)
	for c: Vector2i in ls:
		var sc = rv.paper_at(c)
		sc._set_warn(false, true)
		sc.art.still(2)
	await wait(0.3)
	var img3 := await shot(rid + "_seidenpapier_gerissen_schere_zu")
	tiles.append(crop_of(img3, ls[0], 4.0))
	tiles.append(crop_of(img3, focus, 4.0))
	# Streifen: Schere offen | Warnung schwach | Warnung stark | zu | Seidenpapier heil | gerissen
	var tile: int = tiles[0].get_width()
	var strip := Image.create(tile * tiles.size(), tile, false, Image.FORMAT_RGBA8)
	for i in tiles.size():
		var t: Image = tiles[i]
		t.convert(Image.FORMAT_RGBA8)
		strip.blit_rect(t, Rect2i(Vector2i.ZERO, t.get_size()), Vector2i(i * tile, 0))
	save_jpg(strip, "w03_zustaende_streifen")
	print("Streifen: Schere offen, Seidenpapier heil, Warnung schwach, Warnung stark, Schere zu, Seidenpapier gerissen")

## Welt 2: Sand leer und fest (Tinte), Glut frisst (Mitte der Bildfolge).
func world2_states() -> void:
	var rid := "w02_11_03"
	await open_room("res://levels/rooms/%s.txt" % rid, 2)
	var rv: Node = scene.current_room()
	var tiles: Array = []
	var cell: Vector2i = find_all(rv, "a")[0]
	var img := await shot(rid + "_sand_leer")
	tiles.append(crop_of(img, cell, 4.0))
	var st = PR.initial_state(rv.data)
	for c: Vector2i in find_all(rv, "a"):
		st.filled[c] = true
	for r in rv._runs:
		if r.kind == "a":
			r.refresh(st, true)
	await wait(0.3)
	var img2 := await shot(rid + "_sand_fest")
	tiles.append(crop_of(img2, cell, 4.0))
	var tile: int = tiles[0].get_width()
	var strip := Image.create(tile * tiles.size(), tile, false, Image.FORMAT_RGBA8)
	for i in tiles.size():
		var t: Image = tiles[i]
		t.convert(Image.FORMAT_RGBA8)
		strip.blit_rect(t, Rect2i(Vector2i.ZERO, t.get_size()), Vector2i(i * tile, 0))
	save_jpg(strip, "w02_sand_leer_fest")

func _run() -> void:
	await process_frame
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--raum="):
			rooms = Array(a.substr(7).split(","))
		elif a.begins_with("--probe"):
			with_probe = true
	if out == "":
		printerr("--out=<absoluter Pfad> fehlt")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n8/e/shot.save"
	gs.progress = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	root.size = size
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	PR = load("res://scripts/puzzle/puzzle_rules.gd")
	PS = load("res://scripts/puzzle/puzzle_state.gd")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/n8/e/raeume"))
	for rid: String in rooms:
		if rid == "w02":
			await world2_states()
			continue
		if rid == "w03":
			await world3_states()
			continue
		await open_room("res://levels/rooms/%s.txt" % rid, int(rid.substr(1, 2)))
		await shot(rid)
	if with_probe:
		for w: int in PROBES:
			var path := "res://../build/n8/e/raeume/schaubild_w%d.txt" % w
			var f := FileAccess.open(path, FileAccess.WRITE)
			f.store_string("# name: Schaubild\n# par: 0\n# ink: 2\n%s%s\n" % ["# rain: 1\n" if w == 4 else "", PROBES[w]])
			f.close()
			await open_room(path, w)
			await shot("schaubild_w%d" % w)
	quit()
