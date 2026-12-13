extends SceneTree
## Lauf R1, Teil C: misst Texturspeicher und Ladezeit des Bildes von Welt 5 (mit Fenster).
##   export APPDATA="C:\dev\Inkarus\build\r1b\appdata"
##   godot --path game --script res://../tools/dev/bild_speicher.gd
## Lädt Vorzeichnung und alle 41 Stücke (gleich nacheinander, ohne Cache) und zeichnet sie
## einmal; meldet Video-Speicher (TEXTURE_MEM_USED) und Zeit je Stück und gesamt.

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	await process_frame
	var base_mem := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
	var PS: GDScript = load("res://scripts/ui/picture_sheet.gd")
	var holder := Node2D.new()
	root.add_child(holder)
	var t0 := Time.get_ticks_usec()
	var texs: Array = []
	var worst := 0.0
	var per: Array = []
	var vz := load(PS.PAPER_TEX) as Texture2D
	texs.append(vz)
	var s := Sprite2D.new()
	s.texture = vz
	s.centered = false
	holder.add_child(s)
	for id in PS.piece_order():
		var a := Time.get_ticks_usec()
		var t := load(PS.piece_path(id)) as Texture2D
		var d := float(Time.get_ticks_usec() - a) / 1000.0
		worst = maxf(worst, d)
		per.append(d)
		texs.append(t)
		var sp := Sprite2D.new()
		sp.texture = t
		sp.centered = false
		sp.position = PS.piece_rect(id).position
		holder.add_child(sp)
	var total_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var mem := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
	print("Texturspeicher (Video): %.1f MB für Vorzeichnung + 41 Stücke (Grundlast %.1f MB)" % [float(mem - base_mem) / 1048576.0, float(base_mem) / 1048576.0])
	print("Laden gesamt: %.0f ms, langsamstes Stück: %.0f ms, Mittel: %.1f ms" % [total_ms, worst, total_ms / 42.0])
	var fmt := {}
	for t in texs:
		var k := "%s" % (t as Texture2D).get_class()
		fmt[k] = int(fmt.get(k, 0)) + 1
	print("Klassen: ", fmt)
	# Bilddauer beim Zeichnen des vollen Blatts (Mittel über 120 Bilder, Fenster)
	var a := Time.get_ticks_usec()
	for i in 120:
		await process_frame
	print("Mittlere Bildzeit mit dem ganzen Bild im Szenenbaum: %.2f ms (an die Anzeigerate gebunden)" % (float(Time.get_ticks_usec() - a) / 120000.0))
	quit(0)
