class_name PictureBake
extends RefCounted

## Lauf T6, C3: Rechnet das Bild von Welt 5 einmal in Texturen (Streifen von
## 1024 Blatteinheiten Höhe), nicht in jedem Bild neu. Je Streifen vier
## SubViewports (drei Ebenen und das Ganze, siehe PictureBrush), ein paar Bilder
## Geduld, dann ein Bild je Streifen. Ohne Fenster (headless) gibt es keine
## Bilder; dann bleibt `tiles` leer und `skipped` ist wahr.

signal finished

const TILE_H := 1024
const WAIT_FRAMES := 3

var tiles: Array[Texture2D] = []
var busy := false
var skipped := false
var done := false
var signature := 0
## Wie viele Streifen gerechnet wurden (Tests).
var tiles_done := 0

## Prüfsumme der Einträge: ändert sich, wenn sich im Bild etwas ändert.
static func signature_of(entries: Dictionary) -> int:
	var ids: Array = entries.keys()
	ids.sort()
	var parts: Array = []
	for id: String in ids:
		parts.append(id)
		parts.append(var_to_str(entries[id]))
	return hash("|".join(PackedStringArray(parts)))

func run(entries: Dictionary, layout: Dictionary, sheet: Vector2) -> void:
	busy = true
	done = false
	tiles = []
	tiles_done = 0
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or DisplayServer.get_name() == "headless":
		skipped = true
		busy = false
		done = true
		finished.emit()
		return
	skipped = false
	var ty := 0
	while ty < int(sheet.y):
		var h := mini(TILE_H, int(sheet.y) - ty)
		var size := Vector2i(int(sheet.x), h)
		var nodes: Array[Node] = []
		var layer_tex: Array[Texture2D] = []
		for m in 3:
			var vp := _viewport(size)
			var pb := _painter(entries, layout, Vector2(0, ty), size, m)
			vp.add_child(pb)
			tree.root.add_child(vp)
			nodes.append(vp)
			layer_tex.append(vp.get_texture())
		var fin := _viewport(size)
		var pf := _painter(entries, layout, Vector2(0, ty), size, PictureBrush.Mode.FERTIG)
		pf.layers = layer_tex
		fin.add_child(pf)
		tree.root.add_child(fin)
		nodes.append(fin)
		for _i in WAIT_FRAMES:
			await RenderingServer.frame_post_draw
		var img := fin.get_texture().get_image()
		for n in nodes:
			n.queue_free()
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			tiles.append(ImageTexture.create_from_image(img))
		tiles_done += 1
		ty += TILE_H
	busy = false
	done = true
	finished.emit()

func _viewport(size: Vector2i) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size
	vp.transparent_bg = true
	vp.msaa_2d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.disable_3d = true
	return vp

func _painter(entries: Dictionary, layout: Dictionary, origin: Vector2, size: Vector2i, m: int) -> PictureBrush:
	var pb := PictureBrush.new()
	pb.mode = m as PictureBrush.Mode
	pb.origin = origin
	pb.view_size = Vector2(size)
	pb.entries = entries
	pb.layout = layout
	return pb
