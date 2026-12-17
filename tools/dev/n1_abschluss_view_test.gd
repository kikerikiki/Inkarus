extends SceneTree

## Lauf N1, Strang T, Teil 5: Abschlussraum von Welt 1 (w01_12) mit eigenem Grund (Tintenfresser).
##   godot --headless --path game --script res://../tools/dev/n1_abschluss_view_test.gd
## Geprüft: das Bild (1080x1920) nur im Abschluss-Level von Welt 1, in allen seinen Räumen,
## Einpassung (Lauf N2: cover, aber oben bündig, ohne Parallaxe; die Augen des Tintenfressers sind auf
## 9:16, 9:22 und 3:4 im Bild und frei von Kopfzeile und Knöpfen); alle anderen Level nehmen den normalen
## Grund; Kopfzeile (Pause, Levelkarte) und Knöpfe unten liegen auf 9:16, 9:22, 3:4 nicht
## auf dem dunklen Bereich des Tintenfressers (Messung am Bild, Deckung wie im Spiel).

var failures := 0
var gs: Node

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func wait(t: float) -> void:
	await create_timer(t).timeout

## Anteil dunkler Bildpunkte (Helligkeit < 0,3) des Bildes unter dem Rechteck `r` (Schirmpunkte),
## bei Einpassung "cover", oben bündig (Lauf N2), auf einem Schirm der Größe `view`.
const EYES := Rect2(848, 124, 174, 46)          # beide Augen im Bild (1080 x 1920)

## Lage des Bildes auf dem Schirm: Maßstab und linke obere Ecke (oben bündig, waagerecht mittig).
static func place_of(img: Image, view: Vector2) -> Array:
	var k := maxf(view.x / img.get_width(), view.y / img.get_height())
	return [k, Vector2((view.x - img.get_width() * k) * 0.5, 0.0)]

static func dark_share(img: Image, view: Vector2, r: Rect2) -> float:
	var pl := place_of(img, view)
	var k: float = pl[0]
	var off: Vector2 = pl[1]
	var dark := 0
	var n := 0
	for y in range(int(r.position.y), int(r.end.y), 3):
		for x in range(int(r.position.x), int(r.end.x), 3):
			var p := (Vector2(x, y) - off) / k
			if p.x < 0 or p.y < 0 or p.x >= img.get_width() or p.y >= img.get_height():
				continue
			var c := img.get_pixel(int(p.x), int(p.y))
			n += 1
			if 0.299 * c.r + 0.587 * c.g + 0.114 * c.b < 0.3:
				dark += 1
	return float(dark) / maxf(n, 1.0)

## Das Papier der Levelkarte oben in der Mitte, gerechnet wie `HeadPaper._draw`.
func _card_rect(hud: Node) -> Rect2:
	var hp = hud.head_paper
	var w := maxf(hp._width_of(hud.title), hp._width_of(hud.rules_label))
	w = maxf(w, (float(hp.budget) * 22.0 + 26.0))
	w = maxf(w, float(hud.dots.room_count) * 30.0 + 40.0)
	w = clampf(w + 56.0, 260.0, hp.size.x - 236.0)
	var x: float = hp.global_position.x + (hp.size.x - w) * 0.5
	return Rect2(x, hp.global_position.y + 54.0, w, float(hud.HEAD_BOTTOM) - 54.0)

func _run() -> void:
	await process_frame
	create_timer(120).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n1-t-abschluss.save"
	gs.progress = {}
	gs.notes = {}
	gs.map_pos = {}
	var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var level_cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var backdrop_cls: GDScript = load("res://scripts/puzzle/level_backdrop.gd")

	print("== Thema (Lauf N7: der Grund ist der neue Hintergrund, der gemalte Tintenfresser liegt darüber) ==")
	var t1 := load("res://themes/world_1.tres") as WorldTheme
	# Das alte Bild bleibt im Projekt (Messgrundlage), wird aber nicht mehr geladen und nicht mehr exportiert.
	var boss_tex := load("res://textures/worlds/w1_raum_abschluss.webp") as Texture2D
	check(boss_tex != null and boss_tex.get_size() == Vector2(1080, 1920), "alter Abschluss-Grund 1080x1920 als Messbild")
	check(t1.room_background == null and t1.room_background_boss == null, "world_1.tres verweist nicht mehr auf alte Raumgründe")
	var eater_tex := load(N7Stil.TINTENFRESSER) as Texture2D
	check(eater_tex != null and eater_tex.get_size() == Vector2(1080, 900), "Tintenfresser gemalt (Lauf N8), 1080x900")
	var boss_id: String = cat.boss_of(1)
	check(boss_id == "w01_12", "Abschluss von Welt 1 ist w01_12")
	check(backdrop_cls.call("has_eater", "w01_12") and not backdrop_cls.call("has_eater", "w01_11")
		and not backdrop_cls.call("has_eater", "w02_12"), "Nur w01_12 hat den Tintenfresser")
	for w in range(2, 6):
		var tw := load("res://themes/world_%d.tres" % w) as WorldTheme
		check(tw.room_background_boss == null, "Welt %d hat keinen eigenen Abschluss-Grund" % w)

	print("== Räume ==")
	var rooms := 0
	var d := DirAccess.open("res://levels/rooms")
	for f in d.get_files():
		if f.begins_with("w01_12_") and f.ends_with(".txt"):
			rooms += 1
	check(rooms >= 1, "w01_12 hat %d Räume (alle teilen den Grund des Levels)" % rooms)
	var img: Image = boss_tex.get_image()
	root.size = Vector2i(720, 1280)
	for id: String in [boss_id, "w01_11", "w01_01", cat.bonus_of(1)]:
		gs.save_run(id, 0, true, false)
		level_cls.set("next_level_path", cat.path_for(id))
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await wait(1.2)
		var sc: Node = current_scene
		var b = sc.backdrop.back
		check(b != null and b.tex.resource_path.ends_with("hintergrund/welt1.webp"), "%s: Grund ist der neue Hintergrund von Welt 1" % id)
		check(b != null and b.fit == "cover" and b.scale_f == 1.0 and b.factor == 0.0, "%s: cover, mittig, ohne Parallaxe" % id)
		var e = sc.backdrop.eater
		if id == boss_id:
			check(e != null and e.tex == eater_tex and e.fit == "breite_oben" and e.factor == 0.0,
				"%s: Tintenfresser oben und rechts bündig auf voller Breite, ohne Parallaxe (Lauf N8)" % id)
		else:
			check(e == null, "%s: kein Tintenfresser" % id)
		check(sc.backdrop.middle == null and sc.backdrop.boss == null, "%s: keine Mittel- und Boss-Ebene" % id)

	print("== Lesbarkeit (Messung am Bild) ==")
	for a: Array in [["9:16", Vector2i(720, 1280)], ["9:22", Vector2i(720, 1760)], ["3:4", Vector2i(960, 1280)]]:
		root.size = a[1]
		gs.save_run(boss_id, 0, true, false)
		level_cls.set("next_level_path", cat.path_for(boss_id))
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await wait(1.2)
		var hud = current_scene.hud
		var view := Vector2(a[1])
		var zones := {"Pause": hud.back_button.get_global_rect(), "Levelkarte": _card_rect(hud),
			"Rückgängig": hud.undo_button.get_global_rect(), "Neustart": hud.restart_button.get_global_rect()}
		for z: String in zones:
			var r: Rect2 = zones[z]
			var share := dark_share(img, view, r)
			var limit := 0.1 if z == "Levelkarte" else 0.15
			check(share <= limit, "%s %s: %.0f %% dunkler Grund darunter (Grenze %.0f %%, Rechteck %s)" % [a[0], z, share * 100.0, limit * 100.0, r])
		check(Rect2(Vector2.ZERO, view).encloses(_card_rect(hud)), "%s: Levelkarte im Bild" % a[0])
		# Augen: im Bild, nicht von Kopfzeile oder Knöpfen bedeckt; das Bild sitzt wirklich oben bündig
		var pl := place_of(img, view)
		var ek: float = pl[0]
		var er := Rect2((pl[1] as Vector2) + EYES.position * ek, EYES.size * ek)
		if a[0] == "9:22":
			# unverändert (der Auftrag lässt 9:22 wie es ist): cover beschneidet links und rechts je 135 px; das
			# linke Auge (x 848..900 im Bild) bleibt im Bild, das rechte (x 967..1022) liegt zum Teil draußen.
			var left_eye := Rect2((pl[1] as Vector2) + Vector2(848, 124) * ek, Vector2(54, 46) * ek)
			check(Rect2(Vector2.ZERO, view).encloses(left_eye), "9:22: linkes Auge im Bild; das rechte wird wie bisher seitlich beschnitten (Augen-Rechteck %s)" % er)
		else:
			check(Rect2(Vector2.ZERO, view).encloses(er), "%s: beide Augen im Bild (Rechteck %s)" % [a[0], er])
		var free_eyes := true
		for z: String in zones:
			free_eyes = free_eyes and not er.intersects(zones[z])
		check(free_eyes, "%s: Augen frei von Pause, Levelkarte, Rückgängig, Neustart" % a[0])
		var lay = current_scene.backdrop.eater
		# Lauf N8: das gemalte Bild (1080 x 900) füllt die Bildschirmbreite, oben und rechts bündig.
		# (Die Augen-Rechtecke oben messen noch am alten Abschlussgrund und sind nur Altmaß.)
		check(lay != null and absf(lay._k() - view.x / 1080.0) < 0.0001 and absf(lay.position.y) < 0.01,
			"%s: Tintenfresser auf voller Breite: Maßstab %.3f, oben bündig (Versatz y %.1f)" % [a[0], view.x / 1080.0, lay.position.y])
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
