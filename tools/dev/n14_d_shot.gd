extends SceneTree

## Lauf N14 D: Raumbilder 1080 x 1920 (JPG q88), nur ueber das ganze Level aufgenommen.
## Laeuft im Export (--main-pack) wie aus dem Projekt; liest nichts aus res://../.
##   export APPDATA="C:\dev\Inkarus\build\n14\dshot\appdata" INKARUS_LANG=de
##   godot --resolution 1080x1920 --main-pack <pck> --script <ABS>/tools/dev/n14_d_shot.gd -- <Argumente>
##
## 1) Bonus-Level w05_13: Level laden, Raum fuer Raum durchspielen, je Raum start + geloest.
##      --bonus --out=<Ordner>
## 2) Wege in einem Raum: Datei mit einer Zeile je Weg ("name: R T5,10 U U T8,7 R"),
##    Zeichen: R/L Schritt, U/D Leiter (hoch/runter), Tx,y Wurf, Sx,y Zurueckholen.
##      --raum=w05_12_05 --wege=<Datei> --out=<Ordner> [--voll]
##    Das Level wird geladen und beim Raum aufgenommen (Wiedereinstieg ueber den Spielstand
##    im eigenen APPDATA). Je Weg ein Bild "<raum>_<name>.jpg" im Zustand VOR der letzten
##    Aktion (--voll: nach allen Aktionen, kurz vor dem Raumwechsel), dazu "<raum>_start.jpg".

const SCENE := "res://scenes/puzzle/puzzle_level.tscn"

var gs: Node
var cls: GDScript
var scene: Node
var out := ""

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_jpg("%s/%s.jpg" % [out, name], 0.88)
	print("Bild ", name, " ", img.get_size())

func settle() -> void:
	for i in 900:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			break
	await wait(0.3)

func cleanup_ui() -> void:
	scene.hud.hide_notes()
	scene.hud.set_tip("")

func open_level(level_id: String, room: int) -> void:
	gs.wipe()
	gs.notes = {}
	if room > 0:
		gs.save_run(level_id, room, true, false)
	cls.set("theme_override_world", 0)
	cls.set("next_level_path", "res://levels/%s.level" % level_id)
	change_scene_to_file(SCENE)
	await wait(1.5)
	scene = current_scene
	cleanup_ui()
	await settle()

## "R T5,10 U S3,3" -> [["m",1],["t",[5,10]],["c",-1],["s",[3,3]]]
func parse(line: String) -> Array:
	var res: Array = []
	for tok in line.strip_edges().split(" ", false):
		var k := tok.substr(0, 1).to_upper()
		match k:
			"R": res.append(["m", 1])
			"L": res.append(["m", -1])
			"U": res.append(["c", -1])
			"D": res.append(["c", 1])
			"T", "S":
				var xy := tok.substr(1).split(",")
				res.append([k.to_lower(), [int(xy[0]), int(xy[1])]])
			_:
				printerr("Unbekanntes Zeichen: ", tok)
	return res

func act(a: Array) -> void:
	match a[0]:
		"m": scene.act_step(int(a[1]))
		"t": scene.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
		"s": scene.act_suck(Vector2i(int(a[1][0]), int(a[1][1])))
		"c": scene.act_walk([["c", int(a[1])]])
	await process_frame
	await settle()

## Letzte Aktion: aufnehmen, sobald der Raum geschafft ist und der Raumwechsel beginnt.
func act_last_and_snap(a: Array, name: String) -> void:
	match a[0]:
		"m": scene.act_step(int(a[1]))
		"t": scene.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
		"s": scene.act_suck(Vector2i(int(a[1][0]), int(a[1][1])))
		"c": scene.act_walk([["c", int(a[1])]])
	var n := 0
	var prev: Image = null
	while n < 1200:
		await RenderingServer.frame_post_draw
		if scene.is_transitioning() or scene.level_done:
			break   # dieses Bild zeigt schon Raumwechsel/Abschlusskarte: das davor gilt
		prev = root.get_texture().get_image()
		n += 1
	if prev != null:
		prev.convert(Image.FORMAT_RGB8)
		prev.save_jpg("%s/%s.jpg" % [out, name], 0.88)
		print("Bild ", name, " ", prev.get_size())
	if scene.is_transitioning():
		while scene.is_transitioning():
			await process_frame
		await settle()

const BONUS := {
	1: "R T1,2 L T3,2 R R R R R S3,3 R T8,1 R R",
	2: "R T4,1 R T5,1 R R R R",
	3: "T3,2 T3,2 R R R R",
	4: "T3,3 R R R R R T7,2 R R R",
	5: "R R R R L L L T4,2 R R R R R",
}

func _bonus() -> void:
	await open_level("w05_13", 0)
	for r in range(1, 6):
		var nm := "w05_13_%02d" % r
		print("Raum ", nm, " aktuell: ", scene.data.id)
		await wait(0.3)
		await snap(nm + "_start")
		var acts := parse(BONUS[r])
		for i in acts.size() - 1:
			await act(acts[i])
		await act_last_and_snap(acts[acts.size() - 1], nm + "_geloest")
		cleanup_ui()

func _wege(raum: String, file: String, voll: bool) -> void:
	var lvl := raum.substr(0, raum.rfind("_"))
	var idx := int(raum.substr(raum.rfind("_") + 1)) - 1
	var f := FileAccess.open(file, FileAccess.READ)
	if f == null:
		printerr("Wegedatei nicht lesbar: ", file)
		return
	var lines := f.get_as_text().split("\n", false)
	var first := true
	for line in lines:
		if line.strip_edges() == "" or line.begins_with("#") or line.find(":") < 0:
			continue
		var nm := line.get_slice(":", 0).strip_edges()
		var acts := parse(line.get_slice(":", 1))
		await open_level(lvl, idx)
		print("Raum ", scene.data.id, " Weg ", nm, " (", acts.size(), " Aktionen)")
		if scene.data.id != raum:
			printerr("FALSCHER RAUM: ", scene.data.id)
		if first:
			await snap("%s_start" % raum)
			first = false
		var n := acts.size() if voll else acts.size() - 1
		for i in n:
			await act(acts[i])
			if scene.state.dead:
				printerr("Weg ", nm, ": tot nach Aktion ", i + 1)
				break
		await wait(0.4)
		await snap("%s_%s" % [raum, nm])

func _run() -> void:
	await process_frame
	var bonus := false
	var raum := ""
	var wege := ""
	var voll := false
	for a: String in OS.get_cmdline_user_args():
		if a == "--bonus": bonus = true
		elif a == "--voll": voll = true
		elif a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--raum="): raum = a.substr(7)
		elif a.begins_with("--wege="): wege = a.substr(7)
	if out == "":
		printerr("--out=<absoluter Ordner> fehlt")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	gs = root.get_node("GameState")
	gs.save_path = "user://n14-d-shot.save"
	gs.wipe()
	gs.settings["reduce_motion"] = false
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(1080, 1920)
	if bonus:
		await _bonus()
	if raum != "" and wege != "":
		await _wege(raum, wege, voll)
	gs.wipe()
	quit(0)
