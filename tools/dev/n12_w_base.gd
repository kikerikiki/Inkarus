extends "res://../tools/dev/n9_e_base.gd"

## Lauf N12, Strang W: gemeinsame Hilfen für `n12_w_view_test.gd` und `n12_w_shot.gd` (kein eigener Test).
## Räume über das ganze Level öffnen (wie das Spiel), Bilder 1080 x 1920 als JPG q88, Phasen als ein Bild.

const SIZE := Vector2i(1080, 1920)
var out := ""
var LC: GDScript

func save_jpg(img: Image, name: String, q := 0.88) -> void:
	var rgb := img.duplicate()
	rgb.convert(Image.FORMAT_RGB8)
	rgb.save_jpg("%s/%s.jpg" % [out, name], q)

func grab() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func shot(name: String) -> Image:
	var img := await grab()
	save_jpg(img, name)
	print("Bild ", name, " ", img.get_size())
	return img

## Mehrere Aufnahmen nebeneinander, je auf 540 x 960 verkleinert (drei Phasen = 1620 x 960).
func strip(imgs: Array, name: String) -> void:
	var w := 540
	var h := 960
	var sheet := Image.create(w * imgs.size(), h, false, Image.FORMAT_RGB8)
	for i in imgs.size():
		var im: Image = (imgs[i] as Image).duplicate()
		im.convert(Image.FORMAT_RGB8)
		im.resize(w, h, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(im, Rect2i(0, 0, w, h), Vector2i(i * w, 0))
	save_jpg(sheet, name)
	print("Streifen ", name, " ", sheet.get_size())

func prepare_w(save_name: String) -> void:
	prepare(save_name)
	root.size = SIZE
	LC = load("res://scripts/puzzle/level_catalog.gd")
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)

## Raum `rid` (w05_06_01) über das ganze Level öffnen und betreten.
func open_in_level(rid: String) -> void:
	gs.notes = {}
	played = []
	var lid := rid.substr(0, 6)
	var idx := int(rid.substr(7, 2)) - 1
	cls.set("theme_override_world", 0)
	cls.set("next_level_path", LC.path_for(lid))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	if idx > 0:
		scene._enter_room(idx)
		scene.apply_camera(idx)
		scene.backdrop.jump()
		scene._place_player()
	await wait(1.2)
	scene.hud.hide_notes()
	await settle()

## Nahaufnahmen: Ausschnitt von `cells` Zellen um die Bildschirmstelle `center` (Raumkoordinaten des Raums), je Bild
## auf 540 x 540 gebracht, nebeneinander.
func near_strip(imgs: Array, center: Vector2, cells: float, name: String) -> void:
	var rm: Node2D = room()
	var k := float(SIZE.x) / 720.0
	var c: Vector2 = rm.get_global_transform() * center * k
	var half := cells * 0.5 * CS * k
	var r := Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0)
	r.position.x = clampf(r.position.x, 0.0, float(SIZE.x) - r.size.x)
	r.position.y = clampf(r.position.y, 0.0, float(SIZE.y) - r.size.y)
	var sheet := Image.create(540 * imgs.size(), 540, false, Image.FORMAT_RGB8)
	for i in imgs.size():
		var im: Image = (imgs[i] as Image).duplicate()
		im.convert(Image.FORMAT_RGB8)
		var cr := im.get_region(Rect2i(r))
		cr.resize(540, 540, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(cr, Rect2i(0, 0, 540, 540), Vector2i(i * 540, 0))
	save_jpg(sheet, name)
