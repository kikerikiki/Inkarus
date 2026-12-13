extends SceneTree

## Lauf S1, Strang 2: Bilder von Asche, Regen und Frosch aus der echten Level-Szene (mit Fenster).
##   godot --path game --script res://../tools/dev/s1_strang2_shot.gd -- <id[,id]> [Optionen]
## Optionen:
##   --welt=1,2,..   Welt(en) des Raums (Optik und Merkmale); je Welt ein Bild
##   --serie=a,b     Kacheln nebeneinander: stand | stand:<sek> | <anim>:<bild> | blink | tod:<bild> | reduziert
##   --zoom=N        Vergrößerung (Standard 4; 1 = Spielgröße)
##   --tile=BxH      Kachelgröße in Pixeln (Standard 420x520)
##   --raum=eng      enger Raum (Wand über Inky, Block daneben) statt des freien Raums
##   --hide=Name     ein Kind des Effekts ausblenden (Fehlersuche)
##   --vorschau      die Vorschau der Regie vorn anfügen
##   --out=PFAD      Zieldatei (Standard build/s1_2/shots/<id>_w<welt>.png)
## Kikis Spielstand bleibt unberührt (eigener save_path, eigenes APPDATA beim Aufruf).

const FREE := "# name: S1\n# par: 1\n# ink: 3\n##########\n#........#\n#........#\n#S......E#\n##########\n"
const TIGHT := "# name: S1\n# par: 1\n# ink: 3\n##########\n##########\n#.BS....E#\n##########\n"
const PREVIEW := "res://../docs/screenshots/s1/vorschau/%s.jpg"
const DEFAULT_OUT := "res://../build/s1_2/shots/%s_w%d.png"
const FOOT := Vector2(360, 760)

var gs: Node
var cls: GDScript
var skins_cls: GDScript
var zoom := 4.0
var tile := Vector2i(420, 520)
var room_kind := "frei"
var series: Array = ["stand", "run:4", "jump:4"]
var worlds: Array = [1]
var with_preview := false
var out_path := ""
var reduced := false
var hide_name := ""
var dump_it := false

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/s1-strang2-progress.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	skins_cls = load("res://scripts/universally/skins.gd")
	skins_cls.set("all_free", true)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(720, 1280)
	var ids: Array = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--welt="):
			worlds = []
			for w in a.substr(7).split(","):
				worlds.append(int(w))
		elif a.begins_with("--serie="):
			series = Array(a.substr(8).split(","))
		elif a.begins_with("--zoom="):
			zoom = float(a.substr(7))
		elif a.begins_with("--tile="):
			var p := a.substr(7).split("x")
			tile = Vector2i(int(p[0]), int(p[1]))
		elif a.begins_with("--raum="):
			room_kind = a.substr(7)
		elif a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--hide="):
			hide_name = a.substr(7)
		elif a == "--dump":
			dump_it = true
		elif a == "--vorschau":
			with_preview = true
		elif not a.begins_with("--"):
			ids = Array(a.split(","))
	for id: String in ids:
		for w: int in worlds:
			await shoot(id, w)
	quit(0)

func open_level(id: String, world: int) -> void:
	gs.settings["skin"] = id
	gs.settings["reduce_motion"] = false
	var path := ProjectSettings.globalize_path("res://../build/s1-strang2-room.txt")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(TIGHT if room_kind == "eng" else FREE)
	f.close()
	cls.set("theme_override_world", world)
	cls.set("next_level_path", path)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(1.2).timeout
	var scene: Node = current_scene
	scene.hud.visible = false
	scene.world.scale = Vector2(zoom, zoom)
	var spr: AnimatedSprite2D = scene.player_sprite
	var foot: Vector2 = spr.to_global(Vector2(0, 46))
	scene.world.position += FOOT - foot

func grab() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var r := Rect2i(int(FOOT.x) - tile.x / 2, int(FOOT.y) - tile.y + int(10.0 * zoom), tile.x, tile.y)
	return img.get_region(r)

func freeze(anim: String, frame: int) -> void:
	var spr: AnimatedSprite2D = current_scene.player_sprite
	current_scene.play_anim(anim)
	spr.set_frame_and_progress(frame, 0.0)
	spr.speed_scale = 0.0

## Fehlersuche: --hide=Name blendet ein Kind des Effekts aus, --hide=cut schaltet die Halslinie ab.
func _hide() -> void:
	var spx: AnimatedSprite2D = current_scene.player_sprite
	var fxn: Node = spx.get_meta("skin_fx") if spx.has_meta("skin_fx") else null
	if fxn == null:
		return
	if hide_name == "cut":
		spx.material.set_shader_parameter("hals_an", 0.0)
	elif hide_name == "fx":
		(fxn as CanvasItem).visible = false
	elif hide_name == "body":
		spx.self_modulate.a = 0.0
	elif hide_name == "traits":
		spx.get_node("Merkmale").visible = false
	elif fxn.has_node(hide_name):
		fxn.get_node(hide_name).visible = false
	await process_frame

func dump(n: Node, ind := "") -> void:
	var extra := ""
	if n is CanvasItem:
		extra = " vis=%s z=%d mat=%s" % [str((n as CanvasItem).visible), (n as CanvasItem).z_index, str((n as CanvasItem).material)]
	if n is Node2D:
		extra += " pos=%s" % str((n as Node2D).global_position)
	print(ind, n.name, " [", n.get_class(), "]", extra)
	for c in n.get_children():
		dump(c, ind + "  ")

func set_reduced(on: bool) -> void:
	gs.settings["reduce_motion"] = on
	gs.changed.emit()

func shoot(id: String, world: int) -> void:
	var tiles: Array[Image] = []
	if with_preview and FileAccess.file_exists(PREVIEW % id):
		var prev := Image.load_from_file(ProjectSettings.globalize_path(PREVIEW % id))
		prev.convert(Image.FORMAT_RGBA8)
		prev.resize(tile.x, tile.x, Image.INTERPOLATE_LANCZOS)
		var pad := Image.create(tile.x, tile.y, false, Image.FORMAT_RGBA8)
		pad.fill(Color(0.96, 0.94, 0.89))
		pad.blit_rect(prev, Rect2i(0, 0, tile.x, tile.x), Vector2i(0, maxi(0, tile.y - tile.x)))
		tiles.append(pad)
	await open_level(id, world)
	await create_timer(1.2).timeout
	if dump_it:
		dump(current_scene.player_sprite)
		dump(current_scene.player_sprite.get_parent())
	for s: String in series:
		var parts := s.split(":")
		match parts[0]:
			"stand":
				if parts.size() > 1:
					await create_timer(float(parts[1])).timeout
				tiles.append(await grab())
			"blink":
				# wartet, bis der Kopf blinzelt (frame != 0), und macht dann ein Bild
				var sp: AnimatedSprite2D = current_scene.player_sprite
				var fx: Node = sp.get_meta("skin_fx") if sp.has_meta("skin_fx") else null
				var t := 0.0
				while fx != null and fx.get("head").frame == 0 and t < 6.0:
					await create_timer(0.03).timeout
					t += 0.03
				tiles.append(await grab())
			"reduziert":
				set_reduced(true)
				await create_timer(0.6).timeout
				tiles.append(await grab())
				set_reduced(false)
				await create_timer(0.3).timeout
			_:
				var spr: AnimatedSprite2D = current_scene.player_sprite
				spr.speed_scale = 1.0
				freeze(parts[0], int(parts[1]) if parts.size() > 1 else 0)
				await create_timer(0.35).timeout
				if hide_name != "":
					await _hide()
				tiles.append(await grab())
				spr.speed_scale = 1.0
				current_scene.play_anim("idle")
				await create_timer(0.4).timeout
	var sheet := Image.create(tile.x * tiles.size(), tile.y, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.96, 0.94, 0.89))
	for i in tiles.size():
		var t := tiles[i]
		t.convert(Image.FORMAT_RGBA8)
		sheet.blend_rect(t, Rect2i(0, 0, tile.x, tile.y), Vector2i(i * tile.x, 0))
	var path := out_path if out_path != "" else DEFAULT_OUT % [id, world]
	if worlds.size() > 1 and out_path != "":
		path = out_path.replace(".png", "_w%d.png" % world)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path).get_base_dir())
	sheet.save_png(ProjectSettings.globalize_path(path))
	print("Bild: ", path)
