extends SceneTree

## Lauf N14, Strang C: Schriftrolle (Welt 2), Auge des Ra (Welt 2, Abschluss-Level), Optik je Raum (`# skin: n`).
## Läuft mit Fenster (Bildpunkte werden gemessen), auf dem Export-Paket:
##   export APPDATA="C:\dev\Inkarus\build\n14\c\appdata"; export INKARUS_LANG=de
##   godot --resolution 1080x1920 --main-pack <pck> --script <ABS>/tools/dev/n14_c_view_test.gd -- --out=<Ordner> [--tag=vorher]
## Ohne Fenster (--headless) laufen nur die Prüfungen ohne Bildpunkte. Exit 0 = alles grün.
## `--tag=vorher` nennt die Bilder anders (Ist-Zustand vor der Reparatur); die Zahl wird nur ausgegeben, nicht geprüft.

const MAX_DIFF := 2           # größter Kanalunterschied (0..255) im Bereich der Rolle
var out := "C:/dev/Inkarus/build/n14/c/shots"
var tag := ""
var failures := 0
var checks := 0
var headless := DisplayServer.get_name() == "headless"
var gs: Node
var cls: GDScript
var LC: GDScript
var scene: Node

func _init() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--tag="):
			tag = a.substr(6)
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("OK   " if ok else "FAIL ", message)
	if not ok and tag == "":
		failures += 1

func wait(t: float) -> void:
	await create_timer(t).timeout

func grab() -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img

func save_jpg(img: Image, name: String, q := 0.9) -> void:
	var rgb := img.duplicate()
	rgb.convert(Image.FORMAT_RGB8)
	rgb.save_jpg("%s/%s.jpg" % [out, name], q)
	print("Bild ", name, " ", rgb.get_size())

func settle() -> void:
	for i in 900:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			break
	await wait(0.25)

## Öffnet das ganze Level (wie das Spiel) und geht zu Raum `idx` (0-basiert).
func open_level(lid: String, idx := 0) -> void:
	gs.notes = {}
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

## Größter Kanalunterschied zweier Bilder im Rechteck `r` (Bildpunkte) und der Ort.
func max_diff(a: Image, b: Image, r: Rect2i) -> Array:
	return max_diff_masked(a, b, r, null)

## Wie `max_diff`, ohne die Bildpunkte der Maske (Ruhebilder, die sich von allein ändern: Funken im Hintergrund).
func max_diff_masked(a: Image, b: Image, r: Rect2i, mask: Image) -> Array:
	var worst := 0
	var at := Vector2i.ZERO
	var sum := 0.0
	var n := 0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if mask != null and mask.get_pixel(x, y).r > 0.5:
				continue
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			var d := maxf(maxf(absf(ca.r - cb.r), absf(ca.g - cb.g)), maxf(absf(ca.b - cb.b), absf(ca.a - cb.a)))
			var di := int(roundf(d * 255.0))
			sum += di
			n += 1
			if di > worst:
				worst = di
				at = Vector2i(x, y)
	return [worst, at, sum / maxf(n, 1.0)]

## Rolle des gezeigten Raums in Bildpunkten.
func roll_px(img: Image) -> Rect2i:
	var nat: Rect2 = scene.wipe._natural()
	var k := float(img.get_width()) / root.get_visible_rect().size.x
	var r := Rect2i(Rect2(nat.position * k, nat.size * k))
	return r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))

## Unterschiedsbild (x 16) zur Ansicht.
func diff_image(a: Image, b: Image, r: Rect2i) -> Image:
	var m := Image.create(r.size.x, r.size.y, false, Image.FORMAT_RGB8)
	for y in r.size.y:
		for x in r.size.x:
			var ca := a.get_pixel(r.position.x + x, r.position.y + y)
			var cb := b.get_pixel(r.position.x + x, r.position.y + y)
			var d := maxf(maxf(absf(ca.r - cb.r), absf(ca.g - cb.g)), absf(ca.b - cb.b)) * 16.0
			m.set_pixel(x, y, Color(d, d, d))
	return m

## Bildpunkte, die sich zwischen Ruhebildern ändern (±3 Punkte Umgebung): Maske als Bild (rot = ausgenommen).
func noise_mask(a: Image, others: Array, r: Rect2i) -> Image:
	var m := Image.create(a.get_width(), a.get_height(), false, Image.FORMAT_R8)
	for o: Image in others:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var ca := a.get_pixel(x, y)
				var cb := o.get_pixel(x, y)
				if absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b) > 0.004:
					for dy in range(-3, 4):
						for dx in range(-3, 4):
							var px := x + dx
							var py := y + dy
							if px >= 0 and py >= 0 and px < m.get_width() and py < m.get_height():
								m.set_pixel(px, py, Color(1, 0, 0))
	return m

## Ausschnitt, zweifach vergrößert, mehrere nebeneinander (vorher | nachher o. ä.).
func zoom_strip(imgs: Array, r: Rect2i, name: String) -> void:
	var sheet := Image.create(r.size.x * 2 * imgs.size() + 8 * (imgs.size() - 1), r.size.y * 2, false, Image.FORMAT_RGB8)
	sheet.fill(Color(1, 0, 1))
	for i in imgs.size():
		var im: Image = (imgs[i] as Image).get_region(r)
		im.resize(r.size.x * 2, r.size.y * 2, Image.INTERPOLATE_NEAREST)
		im.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(i * (r.size.x * 2 + 8), 0))
	save_jpg(sheet, name)

func _run() -> void:
	await process_frame
	create_timer(600).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	root.size = Vector2i(1080, 1920)
	gs = root.get_node("GameState")
	gs.save_path = "user://n14-c-test.save"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.save_path))
	gs.wipe()
	gs.settings["reduce_motion"] = false
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	LC = load("res://scripts/puzzle/level_catalog.gd")
	DirAccess.make_dir_recursive_absolute(out)
	await _rolle()
	await _auge()
	print("Ergebnis: ", "OK" if failures == 0 else "%d FAIL" % failures, " (", checks, " Prüfungen)")
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- Schriftrolle

func _rolle() -> void:
	await open_level("w02_01", 0)
	var wipe: Node = scene.wipe
	check(wipe != null and wipe.get_script() != null and wipe.get_script().get_global_name() == &"ScrollWipe",
		"Welt 2 hat die Schriftrolle als Raumwechsel")
	scene.player_node.visible = false
	# Die Funken des Raums (Hintergrund-Glimmen, ändern sich von allein) würden jeden Vergleich stören.
	if scene.current_room().sparks != null:
		scene.current_room().sparks.visible = false
	await wait(0.3)
	if headless:
		return
	var rest_a := await grab()
	var rest_b := await grab()
	await wait(0.2)
	var rest_e := await grab()
	var r := roll_px(rest_a)
	var mask := noise_mask(rest_a, [rest_b, rest_e], r)   # Sicherung: sollte leer sein
	var nmask := 0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if mask.get_pixel(x, y).r > 0.5:
				nmask += 1
	check(nmask == 0, "Ruhebild ändert sich von allein nicht (ohne Funken)")
	print("Rauschmaske: ", nmask, " von ", r.size.x * r.size.y, " Bildpunkten")
	var base := max_diff_masked(rest_a, rest_b, r, mask)
	print("Ruhe gegen Ruhe ohne Maske: größter Unterschied ", base[0])
	save_jpg(rest_a, "rolle_%s1_letztes_bild_vor_dem_start" % tag)

	# Erstes Bild der Animation: die Rolle geht zu, Stand 0 (steht noch), wie `cover` es setzt.
	var tw := create_tween()
	tw.pause()
	wipe.cover(tw)
	var first := await grab()
	var d_close := max_diff_masked(rest_a, first, r, mask)
	print("ZAHL Zugehen, erstes Bild gegen letztes Bild davor: größter Unterschied ", d_close[0], " (von 255) bei ",
		d_close[1], ", Mittel ", snappedf(d_close[2], 0.001))
	check(d_close[0] <= MAX_DIFF, "Zugehen: erstes Bild = letztes Bild davor (höchstens %d, ist %d)" % [MAX_DIFF, d_close[0]])
	save_jpg(diff_image(rest_a, first, r), "rolle_%sdiff_zugehen_x16" % tag)
	save_jpg(first, "rolle_%s2_erstes_bild_der_animation" % tag)
	var edge := Rect2i(r.position.x, r.position.y, r.size.x, 260)
	zoom_strip([rest_a, first], Rect2i(r.position.x, r.position.y, 360, 300), "rand_oben_%svorher_nachher" % tag)

	# Mitte: Farbe des Holzstabs bleibt (Mittelwert über den oberen Stab, kein Sprung)
	wipe._set_roll(0.5)
	var mid := await grab()
	save_jpg(mid, "rolle_%s3_mitte" % tag)
	var mid_bar := _bar_mean(mid, wipe, true)
	wipe._set_roll(0.0)
	var first_bar := _bar_mean(first, wipe, true)
	wipe._set_roll(0.5)
	var dm := maxf(maxf(absf(mid_bar.r - first_bar.r), absf(mid_bar.g - first_bar.g)), absf(mid_bar.b - first_bar.b)) * 255.0
	print("ZAHL Stab oben: Mittelwert-Unterschied erstes Bild gegen Mitte ", snappedf(dm, 0.01))
	check(dm <= MAX_DIFF, "Stab oben ändert in der Mitte keine Farbe (%.2f)" % dm)
	wipe._set_roll(0.9)
	var late := await grab()
	var late_bar := _bar_mean(late, wipe, true)
	var dl := maxf(maxf(absf(late_bar.r - first_bar.r), absf(late_bar.g - first_bar.g)), absf(late_bar.b - first_bar.b)) * 255.0
	print("ZAHL Stab oben: Mittelwert-Unterschied erstes Bild gegen 90 %: ", snappedf(dl, 0.01))
	check(dl <= MAX_DIFF, "Stab oben ändert bei 90 %% keine Farbe (%.2f)" % dl)
	wipe._set_roll(1.0)
	var closed := await grab()
	save_jpg(closed, "rolle_%s4_zu" % tag)

	# Aufgehen rückwärts: letztes Bild der Animation (Stand 0, Rolle noch gezeichnet) gegen Ruhe danach
	wipe._set_roll(0.0)
	var last := await grab()
	wipe._stop()
	var rest_c := await grab()
	var d_open := max_diff_masked(last, rest_c, r, mask)
	print("ZAHL Aufgehen, letztes Bild gegen Ruhebild danach: größter Unterschied ", d_open[0], " (von 255) bei ", d_open[1])
	check(d_open[0] <= MAX_DIFF, "Aufgehen: letztes Bild = Ruhebild danach (höchstens %d, ist %d)" % [MAX_DIFF, d_open[0]])
	save_jpg(diff_image(last, rest_c, r), "rolle_%sdiff_aufgehen_x16" % tag)
	save_jpg(last, "rolle_%s5_aufgehen_letztes_bild" % tag)
	zoom_strip([last, rest_c], Rect2i(r.position.x, r.position.y, 360, 300), "rand_oben_%saufgehen_vorher_nachher" % tag)
	var rest_d := rest_c.duplicate()
	var d_rest := max_diff_masked(rest_a, rest_d, r, mask)
	print("Ruhe vor dem Wechsel gegen Ruhe danach: ", d_rest[0])

## Mittelwert der Farbe in der Mitte des oberen Stabs (Bildpunkte).
func _bar_mean(img: Image, wipe: Node, top: bool) -> Color:
	var e: Array = wipe._edges()
	var k := float(img.get_width()) / root.get_visible_rect().size.x
	var y0 := int((e[0] if top else e[1] - e[2]) * k + e[2] * k * 0.3)
	var h := int(e[2] * k * 0.35)
	var w := img.get_width()
	var s := Color(0, 0, 0, 0)
	var n := 0
	for y in range(maxi(y0, 0), mini(y0 + h, img.get_height()), 3):
		for x in range(w / 4, w * 3 / 4, 3):
			s += img.get_pixel(x, y)
			n += 1
	return s / maxf(n, 1.0)

# ---------------------------------------------------------------- Auge des Ra

func _auge() -> void:
	var lid := "w02_12"
	await open_level(lid, 0)
	check(scene.backdrop.boss == null, "letztes Level von Welt 2: keine Boss-Ebene (Auge) im Hintergrund")
	var th: Resource = load("res://themes/world_2.tres")
	check(String(th.boss_layer) == "", "world_2.tres: boss_layer leer")
	if not headless:
		var img := await grab()
		save_jpg(img, "w02_12_ohne_auge" if tag == "" else "w02_12_%sauge" % tag)
