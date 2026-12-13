extends SceneTree

## Lauf S1: Bilder der Skins aus der echten Level-Szene (nur mit Fenster).
##   godot --path game --script res://../tools/dev/s1_shot.gd -- [<skin-id> ...] [--zoom=N]
## Ohne Id: alle Skins. Je Skin entsteht docs/screenshots/s1/skins/<id>.png mit vier
## Kacheln nebeneinander: Vorschau der Regie (docs/screenshots/s1/vorschau/<id>.jpg),
## Stand, Laufen (Bild 4 von run), Springen (Bild 4 von jump). Die Level-Szene wird
## vergrößert (world.scale), Inky steht in der Mitte; das HUD ist aus.
## `--zoom=N`: Vergrößerung (Standard 3). Weitere Aufrufe:
##   -- --auswahl [--skin=asche] [--out=res://../docs/screenshots/s2/a6/]
##                  die Skin-Auswahl (elf echte Inkys): oben, Zwischenstellung (eine halbe Reihe
##                  tiefer), unten -> skin_auswahl_oben/_mitte/_unten.png
##   -- --still       InkyStill.render für jeden Skin nebeneinander -> stand.png
## Der Skin gilt ohne Sterne als frei (Skins.all_free); Kikis Spielstand wird nicht angefasst
## (eigener save_path, eigenes APPDATA beim Aufruf).
##   Beispiel: export APPDATA="C:\dev\Inkarus\build\s1\appdata_<strang>"
## Die gemeinsame Hilfsfunktion `shoot_skin(id)` benutzen auch andere Werkzeuge.

const OUT := "res://../docs/screenshots/s1/skins/"
const PREVIEW := "res://../docs/screenshots/s1/vorschau/%s.jpg"
const ROOM := "# name: S1\n# par: 1\n# ink: 3\n##########\n#........#\n#........#\n#S......E#\n##########\n"
const TILE := 420

var gs: Node
var skins_cls: GDScript
var cls: GDScript
var zoom := 3.0
var worn := "regen"    # getragener Skin in der Auswahl
var select_out := "res://../docs/screenshots/s1/"   # `--out=<Ordner>`: Ziel der Auswahlbilder (Lauf S2: s2/a6/)

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/s1-shot-progress.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	skins_cls = load("res://scripts/universally/skins.gd")
	skins_cls.set("all_free", true)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(720, 1280)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var ids: Array = []
	var mode := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--zoom="):
			zoom = float(a.substr(7))
		elif a.begins_with("--out="):
			select_out = a.substr(6)
		elif a.begins_with("--skin="):
			worn = a.substr(7)
		elif a == "--auswahl" or a == "--still":
			mode = a
		else:
			ids.append(a)
	if mode == "--auswahl":
		await shoot_select()
		quit(0)
		return
	if mode == "--still":
		await shoot_still()
		quit(0)
		return
	if ids.is_empty():
		ids = Array(skins_cls.call("ids"))
	for id: String in ids:
		await shoot_skin(id)
	quit(0)

## Lädt die Level-Szene im Skin `id`, zoomt auf Inky. Danach liegt alles bereit.
func open_level(id: String) -> void:
	gs.settings["skin"] = id
	var path := ProjectSettings.globalize_path("res://../build/s1-shot-room.txt")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(ROOM)
	f.close()
	cls.set("theme_override_world", 1)
	cls.set("next_level_path", path)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(1.0).timeout
	var scene: Node = current_scene
	scene.hud.visible = false
	var spr: AnimatedSprite2D = scene.player_sprite
	scene.world.scale = Vector2(zoom, zoom)
	var foot: Vector2 = spr.to_global(Vector2(0, 46))
	scene.world.position += Vector2(360, 700) - foot

## Eine Kachel (TILE x TILE) mit Inky in der Mitte.
func grab() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var r := Rect2i(360 - TILE / 2, 700 - TILE + 80, TILE, TILE)
	return img.get_region(r)

func freeze(anim: String, frame: int) -> void:
	var spr: AnimatedSprite2D = current_scene.player_sprite
	current_scene.play_anim(anim)
	spr.set_frame_and_progress(frame, 0.0)
	spr.speed_scale = 0.0

## Skin-Auswahl: erste und letzte Karten (Scroll), 120 Sterne, Frosch gesperrt.
func shoot_select() -> void:
	gs.progress = {}
	for i in 40:
		gs.progress["x%02d" % i] = {"done": true, "thrifty": true, "drop": true}
	skins_cls.set("all_free", false)
	gs.settings["skin"] = worn
	change_scene_to_file("res://scenes/ui/skin_select.tscn")
	await create_timer(1.5).timeout
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(select_out))
	var scene: Node = current_scene
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(select_out + "skin_auswahl_oben.png"))
	var list: ScrollContainer = scene.get_node("List")
	# Zwischenstellungen ohne Einrasten: unten (Karten der dritten Reihe im Übergang) und
	# oben (Karten der zweiten Reihe im Übergang).
	scene.snap = false
	for step: Array in [["mitte", 293.0], ["mitte_oben", 355.0]]:
		list.scroll_vertical = int(step[1])
		await create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(select_out + "skin_auswahl_%s.png" % step[0]))
	scene.snap = true
	list.scroll_vertical = 100000
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(select_out + "skin_auswahl_unten.png"))
	print("Bild: Skin-Auswahl")

## Standbild je Skin über InkyStill (auch die Hilfsfunktion für Strang 4).
func shoot_still() -> void:
	var still: GDScript = load("res://scripts/ui/inky_still.gd")
	var imgs: Array = []
	for id: String in Array(skins_cls.call("ids")):
		var img: Image = await still.render(root, id, 200.0, Vector2i(300, 420), 1.2)
		imgs.append(img)
	var sheet := Image.create(300 * imgs.size(), 420, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.96, 0.94, 0.89))
	for i in imgs.size():
		sheet.blend_rect(imgs[i], Rect2i(0, 0, 300, 420), Vector2i(i * 300, 0))
	sheet.save_png(ProjectSettings.globalize_path(OUT + "../stand.png"))
	print("Bild: Standbilder")

func shoot_skin(id: String) -> void:
	var tiles: Array[Image] = []
	var prev: Image = null
	if FileAccess.file_exists(PREVIEW % id):
		prev = Image.load_from_file(ProjectSettings.globalize_path(PREVIEW % id))
	if prev == null:
		prev = Image.create(TILE, TILE, false, Image.FORMAT_RGB8)
		prev.fill(Color(0.9, 0.9, 0.9))
	prev.convert(Image.FORMAT_RGBA8)
	prev.resize(TILE, TILE, Image.INTERPOLATE_LANCZOS)
	tiles.append(prev)
	await open_level(id)
	await create_timer(1.3).timeout          # Effekte laufen an
	tiles.append(await grab())
	freeze("run", 4)
	await create_timer(0.3).timeout
	tiles.append(await grab())
	freeze("jump", 4)
	await create_timer(0.3).timeout
	tiles.append(await grab())
	var sheet := Image.create(TILE * tiles.size(), TILE, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.96, 0.94, 0.89))
	for i in tiles.size():
		var t := tiles[i]
		t.convert(Image.FORMAT_RGBA8)
		sheet.blend_rect(t, Rect2i(0, 0, TILE, TILE), Vector2i(i * TILE, 0))
	sheet.save_png(OUT + id + ".png")
	print("Bild: ", id)
