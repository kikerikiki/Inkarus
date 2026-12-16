extends SceneTree

## Lauf N1, Strang K: neue Weltkarte (Übersicht der fünf Welten).
##   export APPDATA="C:\dev\Inkarus\build\n1\k\appdata"
##   godot --headless --path game --script res://../tools/dev/n1_weltkarte_view_test.gd
## Geprüft:
##   - Lage auf 9:16, 9:22 und 3:4: Icons (Tippkreis), Namen, Weg, Inky liegen im Bild und im
##     Scrollbereich; 9:16 füllt, 9:22 beschneidet die Seiten gleich, 3:4 scrollt und startet mit der
##     aktuellen Welt in der Mitte; Kopfzeile und Leiste verdecken nichts
##   - Tippfläche: Kreis r = 150 Bildpunkte
##   - Bildfolgen: nur freie Welten laufen (15 B/s, Schleife, zugeschnittene Größe je Welt laut icons.json, keine Atlanten), gesperrte
##     zeigen die Skizze; beim Verlassen sind alle Bilder frei; „Bewegung reduzieren“ lädt nichts
##   - Freischalten: altes Bild, dann Überblendung; Icon Skizze -> gemalt, Weg blass -> Tinte;
##     nur einmal je Welt (Spielstand merkt es)
##   - Weg: Tupfer (Tinte) bzw. Bleistiftkreise, Inky läuft auf dem Weg (nicht gerade) und schaut
##     in Laufrichtung

const ASPECTS := [["9:16", Vector2i(360, 640)], ["9:22", Vector2i(360, 880)], ["3:4", Vector2i(480, 640)]]
const IMG := Vector2(1080.0, 1920.0)

var failures := 0
var checks := 0
var gs: Node
var LC: GDScript
var WM: GDScript
var map: Node
var IS: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

## Spielstand: Welten 1 bis n-1 geschafft; `seen`: bis zu welcher Welt die Freischaltung gesehen ist.
func state(n: int, seen: int, world := -1, calm := false) -> void:
	gs.progress = {}
	gs.unlocks_seen = {}
	gs.settings["reduce_motion"] = calm
	for w in range(1, n):
		for id: String in LC.ids_for_world(w):
			gs.progress[id] = {"done": true, "thrifty": true, "drop": true}
	for w in range(1, seen + 1):
		gs.unlocks_seen[str(w)] = true
	gs.map_pos = {"world": n if world < 0 else world, "level": ""}

func open_map(wait_s := 0.6) -> Node:
	WM.set("open_overview", true)
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(wait_s).timeout
	map = current_scene
	return map

func in_rect(inner: Rect2, outer: Rect2, slack := 0.6) -> bool:
	return inner.position.x >= outer.position.x - slack and inner.position.y >= outer.position.y - slack \
		and inner.end.x <= outer.end.x + slack and inner.end.y <= outer.end.y + slack

func _run() -> void:
	await process_frame
	var t_start := Time.get_ticks_msec()
	create_timer(150).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n1-weltkarte-view.save"
	LC = load("res://scripts/puzzle/level_catalog.gd")
	WM = load("res://scripts/ui/world_map.gd")
	var OC: GDScript = load("res://scripts/ui/overview_canvas.gd")
	var WI: GDScript = load("res://scripts/ui/world_icon.gd")
	var WIR: GDScript = load("res://scripts/ui/world_icon_runs.gd")
	IS = load("res://scripts/ui/inky_sprite.gd")

	print("== Dateien und Tabellen ==")
	var counts_ok := true
	var files_ok := true
	var max_px := 0
	for w in range(1, 6):
		counts_ok = counts_ok and WI.frame_count(w) == int(WI.COUNT[w])
		for f: int in WI.files_of(w):
			files_ok = files_ok and ResourceLoader.exists(WI.frame_path(w, f))
			if f == WI.files_of(w)[0]:
				var t := load(WI.frame_path(w, f)) as Texture2D
				files_ok = files_ok and t.get_size() == (WIR.SIZE[w] as Vector2)
				max_px = maxi(max_px, int(maxf(t.get_width(), t.get_height())))
		files_ok = files_ok and (load(WI.sketch_path(w)) as Texture2D).get_size() == (WIR.SKETCH_SIZE[w] as Vector2)
		files_ok = files_ok and ResourceLoader.exists(WI.sketch_path(w)) and ResourceLoader.exists("res://textures/map/weltkarte/weltkarte_%d.webp" % w)
	check(counts_ok, "Bilder je Welt: 135, 45, 135, 30, 120 (Läufe der Tabelle ergeben dieselbe Zahl)")
	check(files_ok, "alle Bilddateien, Skizzen und Hintergründe sind da; Größe je Folge und Skizze wie in icons.json (219x251, 240x233, 254x344, 245x232, 242x284)")
	check(max_px <= 4096, "kein Bild größer als 4096 px (kein Atlas)")
	var bg := load("res://textures/map/weltkarte/weltkarte_1.webp") as Texture2D
	check(bg.get_size() == Vector2(1080, 1920), "Hintergrund 1080x1920")
	check(not ResourceLoader.exists("res://textures/map/welt_1.png"), "das alte Weltbild textures/map/welt_1.png wird nicht mehr mitgeliefert (liegt im Archiv)")

	print("== Lage auf drei Seitenverhältnissen ==")
	var rows: PackedStringArray = []
	for asp: Array in ASPECTS:
		root.size = asp[1]
		for i in 3:
			await process_frame
		state(5, 5, 3)
		await open_map()
		var wc: Control = map.world_canvas
		var view := root.get_visible_rect().size
		var what: String = asp[0]
		var s: float = wc.s
		var img_w := IMG.x * s
		var limit: float = map.scroll.limit()
		check(absf(wc.view.x - view.x) < 0.5 and absf(wc.view.y - view.y) < 0.5, "%s: Ansicht %s" % [what, view])
		match what:
			"9:16":
				check(limit < 1.0 and absf(wc.ox) < 0.5 and absf(img_w - view.x) < 0.5, "%s: Bild füllt den Schirm genau (s %.4f, Scrollbereich %.1f)" % [what, s, limit])
			"9:22":
				var left: float = -wc.ox
				var right: float = img_w + wc.ox - view.x
				check(limit < 1.0 and absf(wc.size.y - view.y) < 1.0 and absf(left - right) < 0.5 and left > 10.0,
					"%s: Bild füllt die Höhe, Seiten gleich beschnitten (je %.1f, s %.4f)" % [what, left, s])
			"3:4":
				check(limit > 100.0 and absf(wc.ox) < 0.5 and absf(wc.size.y - IMG.y * s) < 1.0 and absf(limit - (IMG.y * s - view.y)) < 1.0,
					"%s: Bild füllt die Breite, Inhalt höher als der Schirm (Scrollbereich %.1f, s %.4f)" % [what, limit, s])
		rows.append("| %s | %d x %d | %.4f | %.1f | %.1f | %.1f |" % [what, view.x, view.y, s, wc.ox, wc.size.y, limit])
		var canvas_rect := Rect2(Vector2.ZERO, wc.size)
		var image_rect := Rect2(Vector2(wc.ox, 0.0), IMG * s)
		var circles := true
		var labels := true
		var frac := true
		var stand := true
		for w in range(1, 6):
			var c: Vector2 = wc.center_of(w)
			var r: float = wc.tap_radius()
			var circle := Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
			circles = circles and in_rect(circle, canvas_rect) and in_rect(circle, image_rect) \
				and in_rect(wc.body_rect(w), canvas_rect) and in_rect(wc.body_rect(w), image_rect)
			var lab: Rect2 = wc.label_rect(w)
			labels = labels and in_rect(lab, canvas_rect)
			var fr: Vector2 = ((c - Vector2(wc.ox, 0.0)) / s) / IMG
			frac = frac and fr.distance_to(OC.FRAC[w]) < 0.0005 and absf(r - 150.0 * s) < 0.01
			var sp: Vector2 = wc.stand_point(w)
			var d: Vector2 = (sp - c) / s
			var want_x := 150.0 if (OC.FRAC[w] as Vector2).x < 0.5 else -150.0
			stand = stand and absf(d.x - want_x) < 0.5 and absf(d.y - 150.0) < 0.5 and canvas_rect.has_point(sp)
		check(circles, "%s: alle fünf Tippkreise (r = 150 Bildpunkte) und die sichtbaren Icons liegen im Bild und im Inhalt" % what)
		check(labels, "%s: Name und Sterne aller fünf Welten liegen ganz im Schirm (links/rechts) und im Inhalt" % what)
		check(frac, "%s: Icon-Mitten an den Bildkoordinaten der Tabelle (Anteile von 1080x1920)" % what)
		check(stand, "%s: Standplätze 150 Bildpunkte zur Bildmitte hin und 150 tiefer, im Bild" % what)
		var wl: Rect2 = wc.label_rect(1)
		var c1: Vector2 = wc.center_of(1)
		check(absf(wl.position.y + 26.0 - (c1.y + 150.0 * s)) < 0.5, "%s: Name bei +150 Bildpunkten unter der Icon-Mitte" % what)
		var dots_ok := true
		var dot_n := 0
		var route_ok := true
		var clear_ok := true
		for w in range(2, 6):
			for p: Vector2 in wc._dots[w]:
				dot_n += 1
				var inside_dot: bool = canvas_rect.has_point(p) and image_rect.has_point(p)
				if not inside_dot:
					print("    Tupfer außerhalb: Welt ", w, " ", p, " Inhalt ", canvas_rect, " Bild ", image_rect)
				dots_ok = dots_ok and inside_dot
				for v in range(1, 6):
					clear_ok = clear_ok and p.distance_to(wc.center_of(v)) >= 150.0 * s and not wc.label_rect(v).has_point(p)
			for p: Vector2 in wc._routes[w]:
				route_ok = route_ok and canvas_rect.has_point(p)
			route_ok = route_ok and (wc._routes[w] as PackedVector2Array)[0].distance_to(wc.stand_point(w - 1)) < 0.5 \
				and (wc._routes[w] as PackedVector2Array)[(wc._routes[w] as PackedVector2Array).size() - 1].distance_to(wc.stand_point(w)) < 0.5
		check(dots_ok and dot_n >= 20, "%s: alle %d Wegtupfer im Bild und im Inhalt" % [what, dot_n])
		check(route_ok, "%s: der Weg läuft von Standplatz zu Standplatz, ganz im Inhalt" % what)
		check(clear_ok, "%s: kein Tupfer liegt auf einem Icon oder einem Namen" % what)
		check(canvas_rect.has_point(map.inky.position) and map.inky.position.distance_to(wc.stand_point(3)) < 0.5,
			"%s: Inky steht am Standplatz der aktuellen Welt (3), im Inhalt" % what)
		# Scrollen: Start mit der aktuellen Welt in der Mitte, Kopfzeile und Leiste verdecken nichts
		var sv: float = map.scroll.scroll_vertical
		var want: float = wc.scroll_for(3)
		var mid: float = wc.center_of(3).y - sv
		check(absf(sv - want) < 1.0, "%s: Start-Scrollstand %.1f (Soll %.1f)" % [what, sv, want])
		if what == "3:4":
			check(absf(mid - view.y * 0.5) < 1.0, "%s: Welt 3 liegt beim Start in der Schirmmitte (y %.1f von %.1f)" % [what, mid, view.y])
		map.scroll.scroll_vertical = 0.0
		var head_end: float = map.head_paper.get_global_rect().end.y
		var body_top: float = wc.body_rect(5).position.y
		var lab5: Rect2 = wc.label_rect(5)
		var route5: PackedVector2Array = wc._routes[5]
		check(body_top >= head_end and wc.center_of(5).y >= head_end + 20.0,
			"%s: ganz oben liegt nichts von Welt 5 unter der Kopfzeile (sichtbarer Teil ab %.1f, Kopfzeile bis %.1f, Abstand %.1f)" % [what, body_top, head_end, body_top - head_end])
		check(absf(((wc.center_of(5).y) / s) / IMG.y - 0.195) < 0.0005 and absf(lab5.position.y + 26.0 - (wc.center_of(5).y + 150.0 * s)) < 0.5,
			"%s: Welt 5 bei y = 0,195, Name 150 Bildpunkte darunter (wandert mit)" % what)
		check(route5[route5.size() - 1].distance_to(wc.stand_point(5)) < 0.5 and wc.stand_point(5).y - wc.center_of(5).y > 149.0 * s,
			"%s: der Weg 4 -> 5 endet am Standplatz von Welt 5 (mitgewandert)" % what)
		map.scroll.scroll_vertical = limit
		var bar_top: float = (map.bar as Control).get_global_rect().position.y
		var low: Rect2 = wc.label_rect(1)
		check(low.end.y - limit <= bar_top + 0.5, "%s: ganz unten liegt die Zeile unter Welt 1 über der Leiste (%.0f <= %.0f)" % [what,
			low.end.y - limit, bar_top])
		# Tippen: Kreis r = 150
		var taps: Array = []
		wc.world_tapped.connect(func(w: int) -> void: taps.append(w))
		wc.tap(wc.center_of(2))
		wc.tap(wc.center_of(4) + Vector2(wc.tap_radius() * 0.95, 0.0))
		wc.tap(wc.center_of(4) + Vector2(wc.tap_radius() * 1.05, 0.0))
		wc.tap(wc.center_of(5) + Vector2(0.0, -wc.tap_radius() * 1.05))
		check(taps == [2, 4], "%s: Tipp im Kreis meldet die Welt, außerhalb nicht (%s)" % [what, str(taps)])
	print("  Lage-Tabelle (Ansicht in Bühneneinheiten):")
	print("  | Format | Ansicht | s | Versatz x | Inhaltshöhe | Scrollbereich |")
	for r in rows:
		print("  " + r)

	print("== Bildfolgen: nur freie Welten, Freigabe beim Verlassen ==")
	root.size = Vector2i(360, 640)
	for i in 3:
		await process_frame
	state(2, 2, 2)
	await open_map(1.0)
	var wc2: Control = map.world_canvas
	var ic: Dictionary = wc2.icons
	check(ic[1].live != null and ic[2].live != null and ic[3].live == null and ic[4].live == null and ic[5].live == null,
		"Fortschritt 2: nur Welt 1 und 2 haben eine Bildfolge, 3 bis 5 nicht")
	check(ic[3].sketch != null and ic[4].sketch != null and ic[5].sketch != null and ic[1].sketch == null and ic[2].sketch == null,
		"gesperrte Welten zeigen die Skizze, freie nicht")
	check(ic[3].sketch.texture.resource_path.ends_with("gesperrt/welt3_skizze.webp"), "Skizze von Welt 3: icons/gesperrt/welt3_skizze.webp")
	var sprites_ok := true
	var all_playing := true
	for w in [1, 2]:
		var live: AnimatedSprite2D = ic[w].live
		var sf: SpriteFrames = live.sprite_frames
		var total := 0.0
		for i in sf.get_frame_count("default"):
			total += sf.get_frame_duration("default", i)
		sprites_ok = sprites_ok and sf.get_animation_speed("default") == 15.0 and sf.get_animation_loop("default") \
			and int(round(total)) == int(WI.COUNT[w]) and live.offset == -(WIR.ORIGIN[w] as Vector2) and not live.centered
		all_playing = all_playing and live.is_playing() and ic[w].is_complete()
	check(sprites_ok, "Welt 1 und 2: 15 Bilder/s, Schleife, Länge 135 und 45 Bilder, Mitte laut icons.json")
	check(all_playing, "Welt 1 und 2 laufen (geladen und gespielt)")
	var scale_ok := true
	for w in [1, 2]:   # Lauf N6: halbe Auflösung, im Spiel mit im_spiel_skalieren gezeichnet
		scale_ok = scale_ok and (ic[w].live as AnimatedSprite2D).scale == Vector2(2, 2) and WI.scale_of(w, true) == 2.0
	for w in [3, 4, 5]:
		scale_ok = scale_ok and (ic[w].sketch as Sprite2D).scale == Vector2(2, 2)
	check(scale_ok, "Bildfolgen und Skizzen: im_spiel_skalieren 2,0 (Dateien in halber Auflösung)")
	check(not ic[3].playing and not ic[4].playing and not ic[5].playing, "gesperrte Welten laufen nicht")
	var pos_ok: bool = true
	for w in range(1, 6):
		pos_ok = pos_ok and (ic[w] as Node2D).position.distance_to(wc2.center_of(w)) < 0.01 and absf((ic[w] as Node2D).scale.x - wc2.s) < 0.0001
	check(pos_ok, "Icons sitzen mit ihrer Mitte (icons.json) auf den Bildkoordinaten, im Maßstab des Bilds")
	var probe: Texture2D = (ic[1].live.sprite_frames as SpriteFrames).get_frame_texture("default", 40)
	var probe_ref: WeakRef = weakref(probe)
	var probe_path: String = WI.frame_path(1, int(WI.files_of(1)[10]))
	probe = null
	check(ResourceLoader.has_cached(probe_path), "während die Weltkarte offen ist, liegen die Bilder im Speicher")
	var icon_nodes: Array = []
	for w in range(1, 6):
		icon_nodes.append(weakref(ic[w]))
	map._show_world(1)
	for i in 6:
		await process_frame
	var gone := true
	for r: WeakRef in icon_nodes:
		gone = gone and r.get_ref() == null
	check(gone, "beim Verlassen sind alle fünf Icon-Knoten freigegeben")
	check(probe_ref.get_ref() == null and not ResourceLoader.has_cached(probe_path), "beim Verlassen sind die Bilder der Bildfolgen frei (nicht mehr im Speicher)")
	map._show_overview(true)
	for i in 4:
		await process_frame
	map._show_overview(true)
	for i in 4:
		await process_frame
	check(map.world_canvas.icons[1].live != null, "die Weltkarte lässt sich nach dem Verlassen wieder öffnen")
	# Bewegung reduzieren
	state(5, 5, 3, true)
	await open_map(0.8)
	var calm_ok := true
	for w in range(1, 6):
		var live2: AnimatedSprite2D = map.world_canvas.icons[w].live
		calm_ok = calm_ok and live2 != null and live2.sprite_frames.get_frame_count("default") == 1 \
			and not map.world_canvas.icons[w].playing and map.world_canvas.icons[w].loaded == 1
	check(calm_ok, "„Bewegung reduzieren“: nur das erste Bild jeder Welt, nichts wird nachgeladen")

	print("== Freischalten: einmal je Welt ==")
	state(3, 2, 2)
	await open_map(0.25)
	var wc3: Control = map.world_canvas
	check(wc3.fresh == [3] and wc3.blend == 0.0, "Welt 3 frisch frei: Übersicht startet beim alten Bild (Überblendung 0)")
	check(wc3._bg_old != null and wc3._bg_old.texture.resource_path.ends_with("weltkarte_2.webp")
		and wc3._bg_new.texture.resource_path.ends_with("weltkarte_3.webp") and wc3._bg_new.modulate.a < 0.01,
		"altes Bild weltkarte_2, darüber weltkarte_3 noch unsichtbar")
	check(wc3.icons[3].sketch != null and wc3.icons[3].live != null and wc3.icons[3].sketch.modulate.a > 0.99 and wc3.icons[3].live.modulate.a < 0.01,
		"Icon von Welt 3: erst Skizze")
	check(wc3.ink_alpha(3) == 0.0 and wc3.ink_alpha(2) == 1.0 and wc3.sub_of(3).begins_with("nach Abschluss"),
		"Weg nach Welt 3 noch blass (Bleistift), Weg 1 nach 2 Tinte, Welt 3 noch mit Bedingung")
	check(not gs.unlock_seen(3), "noch nicht als gesehen gemerkt, solange das alte Bild steht")
	await create_timer(1.3).timeout
	var mid_blend: float = wc3.blend
	check(mid_blend > 0.15 and mid_blend < 0.9 and wc3._bg_new.modulate.a > 0.1 and wc3._bg_new.modulate.a < 0.95,
		"mitten in der Überblendung (Blende %.2f)" % mid_blend)
	check(gs.unlock_seen(3), "mit der Überblendung als gesehen gemerkt")
	await create_timer(1.4).timeout
	check(wc3.unlock_done and wc3.blend == 1.0 and wc3._bg_new.modulate.a > 0.999
		and wc3.icons[3].live.modulate.a > 0.999 and wc3.icons[3].sketch.modulate.a < 0.001 and wc3.ink_alpha(3) == 1.0
		and wc3.sub_of(3).contains("Sternen"),
		"nach 1,4 s: neues Bild, Welt 3 gemalt, Weg Tinte")
	await open_map(0.4)
	check(map.world_canvas.fresh.is_empty() and map.world_canvas.blend == 1.0 and map.world_canvas._bg_old == null
		and map.world_canvas._bg_new.texture.resource_path.ends_with("weltkarte_3.webp") and map.world_canvas._bg_new.modulate.a == 1.0,
		"zweites Öffnen: direkt das neue Bild, keine Überblendung mehr")
	# alter Spielstand: alle freien Welten gelten als gesehen
	state(4, 0, 4)
	gs.unlocks_seen = {}
	for w in range(1, 5):
		if LC.world_unlocked(w):
			gs.unlocks_seen[str(w)] = true
	await open_map(0.3)
	check(map.world_canvas.fresh.is_empty(), "Spielstand mit allen freien Welten als gesehen: keine Überblendung")
	state(1, 0, 1)
	await open_map(0.3)
	check(map.world_canvas.fresh.is_empty() and map.world_canvas.progress == 1, "Welt 1 überblendet nie (Fortschritt 1)")
	state(4, 3, 3, true)
	await open_map(0.2)
	check(map.world_canvas.fresh == [4], "Fortschritt 4 mit Welt 3 gesehen: Welt 4 frisch")
	await create_timer(1.3).timeout
	check(map.world_canvas.unlock_done and gs.unlock_seen(4), "„Bewegung reduzieren“: kurze Blende, fertig nach 1,3 s")
	for w in range(1, 6):
		var bgs := ResourceLoader.exists("res://textures/map/weltkarte/weltkarte_%d.webp" % w)
		if not bgs:
			check(false, "Hintergrund %d fehlt" % w)

	print("== Weg und Inky ==")
	state(3, 3, 1)
	await open_map(0.8)
	var wc4: Control = map.world_canvas
	check(wc4.ink_alpha(2) == 1.0 and wc4.ink_alpha(3) == 1.0 and wc4.ink_alpha(4) == 0.0 and wc4.ink_alpha(5) == 0.0,
		"Weg zwischen freien Welten Tinte, zu gesperrten Bleistift")
	check(map.inky.position.distance_to(wc4.stand_point(1)) < 0.5, "Inky steht neben dem Icon von Welt 1")
	check(map.inky.get_child_count() >= 2 and map.inky.get_node_or_null("Rim") != null, "Inky hat Papierrand und Schatten")
	var from_pt: Vector2 = wc4.stand_point(1)
	var to_pt: Vector2 = wc4.stand_point(3)
	var samples: Array = []
	map._on_world_tapped(3)
	var t0 := Time.get_ticks_msec()
	while map.is_walking() and Time.get_ticks_msec() - t0 < 3000:
		samples.append([map.inky.position, IS.facing_of(map.inky), map.inky.animation])
		await process_frame
	var secs := float(Time.get_ticks_msec() - t0) / 1000.0
	check(samples.size() > 10 and absf(secs - 1.0) < 0.35, "Inky läuft in %.2f s von Welt 1 zu Welt 3 (bisher: 0,5 s je Welt)" % secs)
	var max_dev := 0.0
	var inside := true
	var runs := true
	var face_ok := 0
	var face_n := 0
	var line := (to_pt - from_pt)
	for i in samples.size():
		var p: Vector2 = samples[i][0]
		max_dev = maxf(max_dev, absf((p - from_pt).cross(line.normalized())))
		inside = inside and Rect2(Vector2.ZERO, wc4.size).has_point(p)
		runs = runs and String(samples[i][2]) == "run"
		if i > 0:
			var dx: float = p.x - (samples[i - 1][0] as Vector2).x
			if absf(dx) > 0.4:
				face_n += 1
				if (1 if dx > 0.0 else -1) == int(samples[i][1]):
					face_ok += 1
	check(max_dev > 12.0 / 0.667 * wc4.s * 0.5, "Inky läuft nicht auf der Geraden, sondern auf dem Weg (größte Abweichung %.0f px)" % max_dev)
	check(inside and runs, "Inky bleibt im Inhalt und zeigt die Lauf-Animation")
	check(face_n > 5 and float(face_ok) / float(face_n) > 0.9, "Inky schaut in Laufrichtung (%d von %d Schritten)" % [face_ok, face_n])
	var near_stand2 := false
	for sm in samples:
		near_stand2 = near_stand2 or (sm[0] as Vector2).distance_to(wc4.stand_point(2)) < 14.0 * wc4.s
	check(near_stand2, "Der Weg von Welt 1 nach 3 führt über den Standplatz von Welt 2")
	await create_timer(0.8).timeout
	check(not map.overview and map.world == 3 and map.canvas != null, "danach öffnet sich die Levelkarte von Welt 3")

	print("== Nichts vom Alten ==")
	state(5, 5, 3)
	await open_map(0.5)
	var old_found := false
	var stack: Array = [map.world_canvas]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		var tex: Texture2D = null
		if n is TextureRect:
			tex = (n as TextureRect).texture
		elif n is Sprite2D:
			tex = (n as Sprite2D).texture
		if tex != null and (tex.resource_path.contains("map/welt_") or tex.resource_path.contains("w1_1_hinten")):
			old_found = true
	check(not old_found and map.world_canvas.get("_glow") == null, "kein altes Weltbild, kein alter Hintergrund, kein gezeichneter Sonnenschein in der Übersicht")
	check(map.get_node("Background") is ColorRect, "Der Grund hinter der Übersicht ist einfarbig (das Bild liegt im Inhalt)")

	gs.progress = {}
	gs.unlocks_seen = {}
	gs.map_pos = {}
	print("\n%d Prüfungen, %d Fehler, %.1f s" % [checks, failures, float(Time.get_ticks_msec() - t_start) / 1000.0])
	quit(1 if failures > 0 else 0)
