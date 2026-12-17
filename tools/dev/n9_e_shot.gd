extends "res://../tools/dev/n9_e_base.gd"

## Lauf N9, Strang E: Belegbilder der sechs Zustände, je im ECHTEN Raum (Lösung vorgespielt), 9:16.
##   export APPDATA="C:\dev\Inkarus\build\n9\e\appdata" INKARUS_LANG=de
##   godot --path game --script res://../tools/dev/n9_e_shot.gd -- --out=<ABSOLUTER Pfad>
## Ausgabe: ganze Räume als JPG (1080 x 1920, Qualität 0,88), dazu `zustaende_2x_streifen.png`
## (2-fach vergrößerte Ausschnitte von 3 x 3 Zellen: Sand fest, Glut gelöscht, Tintenfass leer,
## Weichpapier gerissen, Presse oben, Presse unten, Löschblatt vollgesogen) und je Zustand ein
## Ausschnitt-PNG. Der Raumname steht im Dateinamen.

const ROOM_SAND := "w02_11_01"
const ROOM_GLUT := "w02_12_04"
const ROOM_FASS := "w01_11_01"
const ROOM_WEICH := "w04_05_01"
const ROOM_PRESSE := "w05_09_01"
const ROOM_BLATT := "w04_08_03"
const CROP_CELLS := 3.0
const SIZE := Vector2i(1080, 1920)

var out := ""
var tiles: Array = []
var names: Array = []

func _init() -> void:
	_run()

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
	var rm: Node2D = room()
	var k := float(SIZE.x) / 720.0
	var c: Vector2 = rm.get_global_transform() * rm.grid.cell_center(cell) * k
	var half := cells * 0.5 * CS * k
	var r := Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0)
	r.position.x = clampf(r.position.x, 0.0, float(SIZE.x) - r.size.x)
	r.position.y = clampf(r.position.y, 0.0, float(SIZE.y) - r.size.y)
	return img.get_region(Rect2i(r))

## Ausschnitt in doppelter Größe als PNG und für den Streifen merken.
func keep(img: Image, cell: Vector2i, name: String) -> void:
	var c := crop_of(img, cell, CROP_CELLS)
	c.resize(c.get_width() * 2, c.get_height() * 2, Image.INTERPOLATE_LANCZOS)
	c.convert(Image.FORMAT_RGBA8)
	c.save_png("%s/%s_2x.png" % [out, name])
	tiles.append(c)
	names.append(name)

## Spielt weitere Aktionen der Lösung (nie die letzte), bis Inky nicht mehr in `cell` steht, damit
## er das Bild nicht verdeckt.
func step_off(rid: String, cell: Vector2i) -> void:
	var actions: Array = solutions[rid]["actions"]
	while scene.state.player == cell and played.size() < actions.size() - 1:
		await act(actions[played.size()])

func charred_cell() -> Vector2i:
	for c: Vector2i in find_all("g"):
		if room().ember_layer.shown(c) == 3:
			return c
	return Vector2i(-1, -1)

func _run() -> void:
	await process_frame
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	if out == "":
		printerr("--out=<absoluter Pfad> fehlt")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	prepare("shot")
	root.size = SIZE
	# 1. Sand mit Tinte
	await open_real(ROOM_SAND)
	await play_until(ROOM_SAND, func(s): return not s.filled.is_empty())
	var cell := Vector2i(-1, -1)
	for c: Vector2i in find_all("a"):
		if scene.state.filled.has(c):
			cell = c
	await wait(0.4)
	var img := await shot("sand_fest_" + ROOM_SAND)
	keep(img, cell, "sand_fest_" + ROOM_SAND)
	# 2. Gelöschte Glut
	await open_real(ROOM_GLUT)
	await play_until(ROOM_GLUT, func(s): return has_used(s, "gc"))
	await wait(0.9)
	cell = charred_cell()
	img = await shot("glut_geloescht_" + ROOM_GLUT)
	keep(img, cell, "glut_geloescht_" + ROOM_GLUT)
	# 3. Tintenfass leer
	await open_real(ROOM_FASS)
	cell = find_all("i")[0]
	await play_until(ROOM_FASS, func(s): return has_used(s, "i"))
	await step_off(ROOM_FASS, cell)
	await wait(0.4)
	img = await shot("tintenfass_leer_" + ROOM_FASS)
	keep(img, cell, "tintenfass_leer_" + ROOM_FASS)
	# 4. Weichpapier gerissen
	await open_real(ROOM_WEICH)
	await play_until(ROOM_WEICH, func(s): return has_used(s, "ug"))
	for c: Vector2i in find_all("u"):
		if scene.state.used.has(load("res://scripts/puzzle/puzzle_state.gd").used_key(c, "ug")):
			cell = c
	await wait(0.8)
	img = await shot("weichpapier_gerissen_" + ROOM_WEICH)
	keep(img, cell, "weichpapier_gerissen_" + ROOM_WEICH)
	# 5. Presse oben (Anfang, Takt gerade) und unten (nach der ersten Aktion)
	await open_real(ROOM_PRESSE)
	cell = find_all("z")[0]
	await wait(0.3)
	img = await shot("presse_oben_" + ROOM_PRESSE)
	keep(img, cell, "presse_oben_" + ROOM_PRESSE)
	await play_until(ROOM_PRESSE, func(s): return s.tick % 2 == 1)
	await wait(0.4)
	img = await shot("presse_unten_" + ROOM_PRESSE)
	keep(img, cell, "presse_unten_" + ROOM_PRESSE)
	# 6. Löschblatt vollgesogen
	await open_real(ROOM_BLATT)
	cell = find_all("v")[0]
	await play_until(ROOM_BLATT, func(s): return s.statues.has(cell) or s.wet.has(cell))
	await step_off(ROOM_BLATT, cell)
	await wait(0.6)
	img = await shot("loeschblatt_voll_" + ROOM_BLATT)
	keep(img, cell, "loeschblatt_voll_" + ROOM_BLATT)
	# Streifen
	var tile: int = (tiles[0] as Image).get_width()
	var strip := Image.create(tile * tiles.size(), tile, false, Image.FORMAT_RGBA8)
	for i in tiles.size():
		strip.blit_rect(tiles[i], Rect2i(Vector2i.ZERO, tile * Vector2i.ONE), Vector2i(i * tile, 0))
	strip.save_png("%s/zustaende_2x_streifen.png" % out)
	print("Streifen: ", ", ".join(names))
	quit()
