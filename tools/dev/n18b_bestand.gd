extends SceneTree

## Lauf N18b: jedes Einzelbild jeder Animation jedes Skins auf Papier (Material des Skins, Maßstab 1,5), ein PNG je
## Animation, Raster 6 breit, Feld 180 x 180. Ausgewertet von n18b_bogen.py (Bewegen sich die Bilder?).
##   godot --path <leer> --main-pack <pck> --fixed-fps 60 --audio-driver Dummy --script <ABS>/n18b_bestand.gd -- --out=<Ordner>

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var gs := root.get_node("GameState")
	var skins: GDScript = load("res://scripts/universally/skins.gd")
	var inky: GDScript = load("res://scripts/ui/inky_sprite.gd")
	var echo: GDScript = load("res://scripts/puzzle/echo_sprite.gd")
	var stil: GDScript = load("res://scripts/puzzle/echo_skin.gd")
	skins.set("all_free", true)
	gs.settings["reduce_motion"] = true
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	var papier := ColorRect.new()
	papier.color = Color(0.957, 0.933, 0.867)
	papier.size = Vector2(4000, 4000)
	layer.add_child(papier)
	var feld := Node2D.new()
	layer.add_child(feld)
	var liste := {}
	for id: String in skins.call("ids"):
		gs.settings["skin"] = id
		stil.call("warm")
		for i in 40:
			await process_frame
		var sf := SpriteFrames.new()
		inky.call("fill_frames", sf, id)
		var teile := [[sf, skins.call("body_material", id), ""], [echo.call("drawn_frames"), null, "echo:"]]
		liste[id] = {}
		for t: Array in teile:
			var sfr: SpriteFrames = t[0]
			for anim: String in sfr.get_animation_names():
				if anim == "default" or (t[2] == "" and (anim.begins_with("echo_") or anim == "ink_shot")):
					continue
				var n := sfr.get_frame_count(anim)
				for c: Node in feld.get_children():
					c.free()
				for i in n:
					var s := Sprite2D.new()
					s.texture = sfr.get_frame_texture(anim, i)
					var mat: Material = t[1]
					if t[2] != "" and not bool(stil.call("active")):
						mat = skins.call("echo_material", id, float(stil.call("wetness", _strip(anim), i + int({"echo_wet": 6, "echo_drying": 7}.get(anim, 0)))))
					s.material = mat
					s.scale = Vector2(1.5, 1.5) / root.get_final_transform().get_scale()
					s.position = Vector2(90 + 180 * (i % 6), 90 + 180 * (i / 6)) / root.get_final_transform().get_scale()
					feld.add_child(s)
				await process_frame
				await RenderingServer.frame_post_draw
				var name: String = (str(t[2]) + anim).replace(":", "_")
				root.get_texture().get_image().get_region(Rect2i(0, 0, 1080, 180 * ((n + 5) / 6))).save_png("%s/%s__%s.png" % [out, id, name])
				liste[id][name] = [n, sfr.get_animation_speed(anim)]
		print("SKIN ", id, " ", liste[id].size())
	var f := FileAccess.open(out + "/liste.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(liste, " "))
	f.close()
	print("FERTIG")
	quit()

func _strip(anim: String) -> String:
	return {"echo_dry": "echo_dry", "echo_dissolve": "echo_dissolve", "ink_shot": "ink_shot"}.get(anim, "echo_spawn")
