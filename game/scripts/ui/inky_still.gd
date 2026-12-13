class_name InkyStill
extends RefCounted

## Lauf S1: Standbild von Inky in einem beliebigen Skin, samt Effekten und Träne.
## Für alles, was Inkys Umriss oder Bild als Bild braucht (Skin-Wechsel: die
## Kontur des Skins, Siegbildschirm). Die Figur selbst baut InkySprite.build.
##
##   var img: Image = await InkyStill.render(self, "regen")          # RGBA, durchsichtiger Grund
##   var img: Image = await InkyStill.render(self, "asche", 240.0, Vector2i(480, 640), 0.8)
##
## `host`: ein Knoten im Baum (der Viewport hängt kurz daran). `height`: Höhe der
## Figur in Pixeln. `box`: Größe des Bildes; Inky steht mit den Füßen unten mittig
## (`feet` = Abstand der Füße vom unteren Rand), Effekte, die darüber hinausragen
## (Rauch, Wolke), haben darüber Platz. `wait`: Sekunden, die die Effekte vorher
## laufen (Rauch muss erst aufsteigen); 0 = ein paar Bilder. Der Skin muss frei
## sein oder `Skins.all_free` gelten (Werkzeuge).
## Ohne Fenster (headless) kommt ein leeres Bild zurück.

const DEFAULT_BOX := Vector2i(480, 640)

static func render(host: Node, skin_id: String, height := 240.0, box := DEFAULT_BOX,
		wait := 0.0, feet := 40.0) -> Image:
	var vp := SubViewport.new()
	vp.size = box
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.disable_3d = true
	host.add_child(vp)
	var inky := InkySprite.build(height, skin_id)
	inky.position = Vector2(float(box.x) * 0.5, float(box.y) - feet)
	vp.add_child(inky)
	var tree := host.get_tree()
	await tree.process_frame
	await tree.process_frame
	if wait > 0.0:
		await tree.create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null:
		img = Image.create(box.x, box.y, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	return img
