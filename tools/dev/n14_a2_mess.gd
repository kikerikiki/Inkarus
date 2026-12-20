extends SceneTree

## Lauf N14, Strang a2 (A3): Wie groß ist die sichtbare Figur eines Echos trocken, nass und nass im Regenraum?
##   godot --resolution 1080x1920 --path game --script res://../tools/dev/n14_a2_mess.gd
## Gemessen wird der nicht durchsichtige Teil (FigureBounds.echo) in Raumpixeln (Zelle = 72).

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var Skins: GDScript = load("res://scripts/universally/skins.gd")
	var EchoSprite: GDScript = load("res://scripts/puzzle/echo_sprite.gd")
	var FigureBounds: GDScript = load("res://scripts/puzzle/figure_bounds.gd")
	var gs := root.get_node("GameState")
	gs.save_path = "res://../build/n14/a2/mess.save"
	gs.wipe()
	Skins.all_free = true
	for id: String in Skins.ids():
		Skins.select(id)
		var row := "%-14s" % id
		for mode in ["trocken", "nass", "regen"]:
			var e = EchoSprite.make(1)
			root.add_child(e)
			e.position = Vector2(360, 600)
			if mode == "regen":
				e.set_rain(3)
			e.settle(mode != "trocken")
			for i in 6:
				await process_frame
			await RenderingServer.frame_post_draw
			var r: Rect2 = FigureBounds.echo(e, Transform2D.IDENTITY)
			row += "  %s: B %.1f H %.1f unten %.1f" % [mode, r.size.x, r.size.y, r.end.y - e.position.y]
			e.queue_free()
		print(row)
	quit()
