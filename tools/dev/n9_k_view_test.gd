extends SceneTree

## Lauf N9, Strang K: Erklärkarten im neuen Stil.
##   export APPDATA="C:\dev\Inkarus\build\n9\k\appdata" INKARUS_LANG=de
##   godot --headless --path game --script res://../tools/dev/n9_k_view_test.gd
## Geprüft: jede Karte aus notes.json hat im Katalog (tools/dev/n9_karten.json) genau einen Eintrag und
## ein Bild, 480 x 300, das lädt; die Heimatwelten in n7_stil.json stimmen mit dem Katalog; Raum und
## Fixtures des Katalogs gibt es. Der Zettel im Raum und im Notizen-Bildschirm trägt die Fläche
## #fcf6e6 (0,93), den Rand in ui_tinte der Welt (Raumoptik / Heimatwelt der Karte), Schrift in
## ui_tinte, Klebestreifen in ui_tinte. Größe und Lage der Karten gegenüber N8 (Basis 97e4f3d8,
## Zeilen BEFORE_* unten, gemessen mit `-- geom` auf dem Stand vor Strang K). Mit Fenster (nicht
## headless) zusätzlich echte Bildpunkte: Rand und Papier des Zettels im Raum.
## Ausgabe mit `-- geom`: nur die Maße (zum Messen "vorher").

## Bis Phase 2 des Strangs K hat nur diese Karte noch kein Bild (kam bisher nur als Symbol vor).
const OHNE_BILD_BIS_PHASE_2: Array[String] = ["falt_verkehrt"]

const KATALOG := "res://../tools/dev/n9_karten.json"
const ROOMS := "res://levels/rooms/"
## Raum, dessen Karte wir im Raum zeigen, je Welt: [Raum, Welt, Karten].
const ROOM_CARDS := [
	["w01_01_01", 1, ["laufen", "werfen"]],
	["w02_01_01", 2, ["sand"]],
	["w03_01_01", 3, ["faltboden"]],
	["w04_01_01", 4, ["regen"]],
	["w05_01_01", 5, ["pinsel"]],
]
## Karten für den Maßvergleich im Notizen-Bildschirm.
const PANEL_IDS := ["laufen", "fallen", "sand", "faltboden", "regen", "pinsel", "koi"]

## Maße vor Strang K (N8, 97e4f3d8), je Raum: [card_box global (x, y, w, h), Karte (w, h), Streifen (x, y, w, h)]
## bei 720 x 1280. Ausgabe von `-- geom` auf dem Stand vor Strang K.
const BEFORE_ROOM := {
	"w01_01_01": [[210.0, 266.0, 300.0, 286.0], [300.0, 286.0], [300.0, 248.8, 120.0, 38.4]],
	"w02_01_01": [[210.0, 266.0, 300.0, 286.0], [300.0, 286.0], [300.0, 248.8, 120.0, 38.4]],
	"w03_01_01": [[210.0, 266.0, 300.0, 311.0], [300.0, 311.0], [300.0, 248.8, 120.0, 38.4]],
	"w04_01_01": [[210.0, 266.0, 300.0, 311.0], [300.0, 311.0], [300.0, 248.8, 120.0, 38.4]],
	"w05_01_01": [[210.0, 266.0, 300.0, 311.0], [300.0, 311.0], [300.0, 248.8, 120.0, 38.4]],
}
## Notizen-Bildschirm: Rechtecke der ersten Karten (global) und Größe der Platzhalterkarte, 720 x 1280.
const BEFORE_PANEL := [
	["laufen", [60.0, 284.0, 612.0, 134.0]], ["fallen", [60.0, 432.0, 612.0, 134.0]],
	["sand", [60.0, 580.0, 612.0, 134.0]], ["faltboden", [60.0, 728.0, 612.0, 134.0]],
	["regen", [60.0, 876.0, 612.0, 134.0]], ["pinsel", [60.0, 1024.0, 612.0, 134.0]],
	["koi", [60.0, 1172.0, 612.0, 134.0]], ["", [60.0, 1320.0, 612.0, 134.0]],
]

var failures := 0
var gs: Node
var print_geom := false
var windowed := false

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func near(a: Color, b: Color, tol := 0.06) -> bool:
	return absf(a.r - b.r) <= tol and absf(a.g - b.g) <= tol and absf(a.b - b.b) <= tol

func wait(t: float) -> void:
	await create_timer(t).timeout

func stil() -> GDScript:
	return load("res://scripts/puzzle/n7_stil.gd")

func open_room(room: String, world: int) -> Node:
	root.size = Vector2i(720, 1280)
	gs.notes = {}
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.set("theme_override_world", world)
	cls.set("next_level_path", ROOMS + room + ".txt")
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	return current_scene

func r2a(r: Rect2) -> Array:
	return [snappedf(r.position.x, 0.01), snappedf(r.position.y, 0.01), snappedf(r.size.x, 0.01), snappedf(r.size.y, 0.01)]

func label_colors(card: Node) -> Array[Color]:
	var out: Array[Color] = []
	for c: Node in card.get_children():
		if c is Label and c.name != "Page":
			out.append((c as Label).get_theme_color("font_color"))
	return out

func _run() -> void:
	await process_frame
	create_timer(240).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	print_geom = OS.get_cmdline_user_args().has("geom")
	windowed = DisplayServer.get_name() != "headless"
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n9-k-view.save"
	gs.progress = {}
	gs.notes = {}
	gs.map_pos = {}
	gs.settings["reduce_motion"] = true

	if not print_geom:
		_katalog_und_bilder()

	# ---------------------------------------------------------------- Zettel im Raum
	print("== Zettel im Raum ==")
	var geom_room := {}
	for entry: Array in ROOM_CARDS:
		var room := str(entry[0])
		var world := int(entry[1])
		var ids := PackedStringArray(entry[2])
		var lv := await open_room(room, world)
		var hud: Node = lv.hud
		hud.show_notes(ids)
		await wait(0.5)
		var card = hud.card_box.get_child(0)
		var tape: Control = card.get_node("Tape")
		var cr: Rect2 = hud.card_box.get_global_rect()
		var tr: Rect2 = tape.get_global_rect()
		geom_room[room] = [r2a(cr), [snappedf(card.size.x, 0.01), snappedf(card.size.y, 0.01)], r2a(tr)]
		if print_geom:
			continue
		var tinte: Color = stil().call("ui_tinte", world)
		check(int(hud.world) == world, "%s: Welt der Raumoptik = %d" % [room, world])
		check(int(card.call("tinte_welt")) == world, "%s: Zettel trägt die Welt der Raumoptik" % room)
		var sb: StyleBoxFlat = stil().call("zettel_style", world, 1.0)
		check(sb.bg_color.to_html(false) == "fcf6e6" and is_equal_approx(sb.bg_color.a, 0.93),
			"%s: Fläche #fcf6e6 mit 0,93" % room)
		check(near(sb.border_color, tinte, 0.002), "%s: Rand in ui_tinte der Welt %d (%s)" % [room, world, tinte.to_html(false)])
		check(sb.get_border_width(SIDE_LEFT) == roundi(float(stil().call("karte_randbreite")))
			and sb.get_corner_radius(CORNER_TOP_LEFT) == roundi(float(stil().call("karte_eckenradius"))),
			"%s: Randbreite und Ecken wie die Levelkarte" % room)
		var cols := label_colors(card)
		var all_tinte := not cols.is_empty()
		for c in cols:
			all_tinte = all_tinte and near(Color(c.r, c.g, c.b), tinte, 0.002)
		check(all_tinte and cols.size() >= 2, "%s: Titel und Text in ui_tinte (%d Zeilen)" % [room, cols.size()])
		check(tape is Control and not (tape is TextureRect), "%s: Klebestreifen ist ein gezeichneter Streifen (kein gelbliches Bild)" % room)
		var fill: Color = stil().call("zettel_streifen_fuellung", world)
		check(near(Color(fill.r, fill.g, fill.b), tinte, 0.002) and fill.a > 0.1 and fill.a < 0.6,
			"%s: Streifenfarbe in ui_tinte, durchscheinend (%.2f)" % [room, fill.a])
		check(card.tall and card.has_art() == ResourceLoader.exists("res://textures/notes/%s.png" % ids[0]),
			"%s: hohe Karte mit Bild" % room)
		if windowed:
			await _pixels(room, card, sb, tinte)

	# ---------------------------------------------------------------- Notizen-Bildschirm
	print("== Notizen-Bildschirm ==")
	var geom_panel: Array = []
	gs.notes = {}
	for id: String in PANEL_IDS:
		gs.notes[id] = true
	root.size = Vector2i(720, 1280)
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	var scn: Node = (load("res://scripts/ui/notes_panel.gd") as GDScript).new()
	current_scene.queue_free()
	await process_frame
	root.add_child(holder)
	holder.add_child(scn)
	await wait(0.6)
	var cards: Array[Node] = []
	for n: Node in scn.get("_box").get_children():
		if "note_id" in n:   # NoteCard
			cards.append(n)
	for c: Node in cards:
		var nc = c
		geom_panel.append([nc.note_id, r2a(nc.get_global_rect())])
	if print_geom:
		print("GEOM_ROOM ", JSON.stringify(geom_room))
		print("GEOM_PANEL ", JSON.stringify(geom_panel))
		quit(0)
		return
	check(cards.size() == PANEL_IDS.size() + 1, "Notizen-Bildschirm: %d gesehene Karten und ein Platzhalter" % PANEL_IDS.size())
	for c: Node in cards:
		var nc = c
		var home: int = int(stil().call("karten_welt", nc.note_id)) if not nc.unknown else 1
		var tinte: Color = stil().call("ui_tinte", home)
		check(nc.tinte_welt() == home, "Notizen: %s trägt die Heimatwelt %d" % [nc.note_id if not nc.unknown else "???", home])
		var cols := label_colors(nc)
		var ok := not cols.is_empty()
		for col in cols:
			ok = ok and near(Color(col.r, col.g, col.b), tinte, 0.002)
		check(ok, "Notizen: Schrift von %s in ui_tinte der Welt %d" % [nc.note_id if not nc.unknown else "???", home])
		check(nc.unknown or nc.has_art(), "Notizen: %s hat ein Bild" % nc.note_id)
	# Maße gegen N8
	var by_id := {}
	for e: Array in geom_panel:
		by_id[e[0]] = e[1]
	for e: Array in BEFORE_PANEL:
		check(by_id.has(e[0]) and _same(by_id[e[0]], e[1]), "Notizen-Bildschirm: Karte %s unverändert (Größe/Lage) %s" % [e[0], by_id.get(e[0])])
	check(not BEFORE_PANEL.is_empty(), "Maße des Notizen-Bildschirms vor Strang K liegen vor (%d Karten)" % BEFORE_PANEL.size())
	for room: String in BEFORE_ROOM:
		var b: Array = BEFORE_ROOM[room]
		var a: Array = geom_room[room]
		check(_same(a[0], b[0]) and _same(a[1], b[1]) and _same(a[2], b[2]),
			"%s: Kartenkasten, Karte und Streifen unverändert (Größe/Lage)" % room)
	check(not BEFORE_ROOM.is_empty(), "Maße im Raum vor Strang K liegen vor (%d Räume)" % BEFORE_ROOM.size())

	print("\nErgebnis: %d Fehler" % failures)
	quit(1 if failures > 0 else 0)

func _same(a: Variant, b: Variant, tol := 0.51) -> bool:
	var x: Array = a
	var y: Array = b
	if x.size() != y.size():
		return false
	for i in x.size():
		if typeof(x[i]) == TYPE_ARRAY:
			if not _same(x[i], y[i], tol):
				return false
		elif absf(float(x[i]) - float(y[i])) > tol:
			return false
	return true

func _katalog_und_bilder() -> void:
	print("== Katalog und Bilder ==")
	var cat: Array = JSON.parse_string(FileAccess.get_file_as_string(KATALOG))
	var ids: Array = []
	for n: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/notes.json"))["notes"]:
		ids.append(str(n["id"]))
	var seen := {}
	var dup := 0
	for e: Dictionary in cat:
		if seen.has(e["id"]):
			dup += 1
		seen[e["id"]] = e
	check(dup == 0, "Katalog: keine Karte doppelt")
	check(cat.size() == ids.size(), "Katalog hat %d Einträge, notes.json %d Karten" % [cat.size(), ids.size()])
	var bad_world: Array[String] = []
	var no_room: Array[String] = []
	var no_img: Array[String] = []
	var wrong_size: Array[String] = []
	var no_load: Array[String] = []
	var missing: Array[String] = []
	for id: String in ids:
		if not seen.has(id):
			missing.append(id)
			continue
		var e: Dictionary = seen[id]
		if int(e["welt"]) != int(stil().call("karten_welt", id)):
			bad_world.append(id)
		var raum := str(e["raum"])
		var path := ("res://../tools/dev/" + raum.substr(4) + ".txt") if raum.begins_with("fix:") else (ROOMS + raum + ".txt")
		if not FileAccess.file_exists(path):
			no_room.append(id)
		var png := "res://textures/notes/%s.png" % id
		if OHNE_BILD_BIS_PHASE_2.has(id):
			continue
		if not FileAccess.file_exists(png):
			no_img.append(id)
			continue
		var img := Image.load_from_file(ProjectSettings.globalize_path(png))
		if img == null or img.get_size() != Vector2i(480, 300):
			wrong_size.append(id)
		if not ResourceLoader.exists(png) or not (load(png) is Texture2D):
			no_load.append(id)
	check(missing.is_empty(), "Jede Karte aus notes.json steht im Katalog (fehlt: %s)" % [missing])
	check(bad_world.is_empty(), "karten_welt in n7_stil.json = Welt im Katalog (abweichend: %s)" % [bad_world])
	check(no_room.is_empty(), "Raum bzw. Fixture jeder Katalogkarte existiert (fehlt: %s)" % [no_room])
	check(no_img.is_empty(), "Jede Karte hat ein Bild (fehlt: %s)" % [no_img])
	check(wrong_size.is_empty(), "Jedes Kartenbild ist 480 x 300 (abweichend: %s)" % [wrong_size])
	check(no_load.is_empty(), "Jedes Kartenbild lädt als Textur (nicht ladbar: %s)" % [no_load])
	var extra: Array[String] = []
	var d := DirAccess.open("res://textures/notes")
	for f in d.get_files():
		if f.ends_with(".png") and not ids.has(f.trim_suffix(".png")):
			extra.append(f)
	check(extra.is_empty(), "Kein Kartenbild ohne Karte in textures/notes (übrig: %s)" % [extra])

## Echte Bildpunkte (nur mit Fenster): Rand des Zettels in ui_tinte, Papier hell.
func _pixels(room: String, card: Control, sb: StyleBoxFlat, tinte: Color) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var k := float(img.get_width()) / float(root.size.x)
	var r := card.get_global_rect()
	var mid := r.position.y + r.size.y * 0.5
	# linker Rand der gezeichneten Fläche liegt 4 px innen, 4 px breit: Mitte bei x + 6
	var edge := img.get_pixel(int((r.position.x + 6.0) * k), int(mid * k))
	var paper := img.get_pixel(int((r.position.x + 11.0) * k), int(mid * k))
	check(near(edge, tinte, 0.12), "%s: Rand im Bild in ui_tinte (%s statt %s)" % [room, edge.to_html(false), tinte.to_html(false)])
	check(paper.r > 0.88 and paper.g > 0.86 and paper.b > 0.74,
		"%s: Papier im Bild hell (%s)" % [room, paper.to_html(false)])
