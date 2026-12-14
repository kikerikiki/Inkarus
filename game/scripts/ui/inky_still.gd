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
##
## Lauf S1, Strang 4 (Skin-Wechsel): `effects` = false lässt alles weg, was nicht
## Inkys Form ist (Träne und Merkmale, Rauch, Wolke, Pfütze, Krümel, Briefmarke):
## daraus berechnet SkinChange die Kontur. Was zur Form gehört (der Froschkopf),
## nennt der Effekt über die optionale Methode `still_part() -> Node` (ein Kind
## des Effekts); alles andere am Effekt wird dann ausgeblendet. Hat der Effekt
## die Methode nicht (oder gibt sie null), fällt er ganz weg. `frame` >= 0 hält
## die Animation `idle` auf diesem Bild an (gleiche Pose in Standbild und Figur).

const DEFAULT_BOX := Vector2i(480, 640)

static func render(host: Node, skin_id: String, height := 240.0, box := DEFAULT_BOX,
		wait := 0.0, feet := 40.0, effects := true, frame := -1) -> Image:
	var vp := SubViewport.new()
	vp.size = box
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.disable_3d = true
	host.add_child(vp)
	var inky := InkySprite.build(height, skin_id)
	inky.position = Vector2(float(box.x) * 0.5, float(box.y) - feet)
	vp.add_child(inky)
	if frame >= 0:
		inky.pause()
		inky.frame = frame
	if not effects:
		strip_effects(inky)
	var tree := host.get_tree()
	await tree.process_frame
	await tree.process_frame
	if wait > 0.0:
		await tree.create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	if not is_instance_valid(vp):
		# Der Bildschirm ist inzwischen zu (samt Wirt): ein leeres Bild.
		return Image.create(box.x, box.y, false, Image.FORMAT_RGBA8)
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null:
		img = Image.create(box.x, box.y, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	return img

## Entfernt von `inky` alles, was nicht Inkys Form ist (siehe `render`). Der
## Sprite muss im Baum hängen: Effekte bauen ihre Teile erst in `_ready`.
static func strip_effects(inky: AnimatedSprite2D) -> void:
	var traits := inky.get_node_or_null("Merkmale")
	if traits is CanvasItem:
		(traits as CanvasItem).hide()
	var fx := SkinFx.of(inky)
	if fx == null:
		return
	var keep: Node = fx.call("still_part") as Node if fx.has_method("still_part") else null
	if keep == null or not fx.is_ancestor_of(keep):
		fx.hide()
		return
	_hide_except(fx, keep)

static func _hide_except(node: Node, keep: Node) -> void:
	for c: Node in node.get_children():
		if c == keep or c.is_ancestor_of(keep):
			if c != keep:
				_hide_except(c, keep)
		elif c is CanvasItem:
			(c as CanvasItem).hide()
