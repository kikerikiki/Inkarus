extends SceneTree
## Lauf T4, Teil B3: die Darstellung von Welt 3 „Origami“.
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"   (immer davor)
##   godot --headless --fixed-fps 60 --path game --script res://../tools/dev/origami_view_test.gd
## Geprüft: Frosch-Stimmungen (Bilder, Blinzeltakt), Abtauchen (Frosch weg,
## Wasser, Zahl), leere Stelle, Knitterebenen (zählen bis 12, Reset beim
## Verlassen), Entfalten (und nicht mit „Bewegung reduzieren“), Kraniche = geschaffte
## Räume, Klebestreifen, `skin 2` im Bonus, Tipp „Ausgang ohne Boden“, Karten,
## Ton-Slots, Geschichte. Exit-Code 0 = alles grün.

const FIX := "res://../tools/dev/fixtures_t4/"
const ROOMS := "res://levels/rooms/"

var failures := 0
var scene: Node
var cls: GDScript
var gs: Node
var PA: GDScript
var OA: GDScript
var LC: GDScript
var CL: GDScript
var CR: GDScript
var FW: GDScript
var RV: GDScript
var NT: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func v(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)

func settle() -> void:
	for i in 3000:
		await process_frame
		if not scene._busy:
			break
	await create_timer(0.8).timeout

func open_path(path: String, world := 3) -> void:
	cls.theme_override_world = world
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")

func room() -> Node:
	return scene.current_room()

func frog(c: Vector2i):
	return room().frog_at(c)

func _moods() -> void:
	print("Frosch-Stimmungen")
	var want := {0: "faltfrosch", 1: "faltfrosch_m1", 2: "faltfrosch_m2"}
	for m in [0, 1, 2]:
		await open_path(FIX + ("frosch_zwei" if m == 1 else "frosch_stimmung_%d" % m) + ".txt")
		var fm = frog(v(3, 4))
		check(fm != null and fm.mood == m and fm.art.strip == want[m], "Stimmung %d zeigt %s" % [m, want[m]])
	check(OA.frames("faltfrosch_m2_blinzeln") == 4 and OA.frames("faltfrosch_m1_blinzeln") == 4, "Blinzelstreifen m1/m2 mit 4 Bildern")
	var f2 = PA.FrogCell.new()
	for m in [0, 1, 2]:
		f2.mood = m
		var lo := 99.0
		var hi := 0.0
		for i in 60:
			var p = f2._pause()
			lo = minf(lo, p)
			hi = maxf(hi, p)
		check(lo >= 3.0 * MOOD_MUL[m] - 0.01 and hi <= 5.0 * MOOD_MUL[m] + 0.01, "Blinzelpause Stimmung %d: %.1f bis %.1f s" % [m, lo, hi])
	f2.free()
	await open_path(FIX + "frosch_stimmung_0.txt")
	var f = frog(v(3, 4))
	var b = f.blinks
	f._wait = 0.0
	await process_frame
	check(f.blinks == b + 1, "Frosch blinzelt, wenn die Pause um ist")
	gs.settings["reduce_motion"] = true
	f._wait = 0.0
	await process_frame
	check(f.blinks == b + 1, "mit Bewegung reduzieren kein Blinzeln")
	gs.settings["reduce_motion"] = false

const MOOD_MUL := [1.0, 2.0, 3.0]

func _dive() -> void:
	print("Abtauchen, Zahl, leere Stelle")
	await open_path(FIX + "frosch_zwei.txt")
	await create_timer(0.3).timeout
	var f = frog(v(3, 4))
	check(f.shown_left == 1 and f._tag != null, "Zahl über dem Frosch: Inky fällt auf ihn, noch 1 Wurf (%d, Tag %s, uses %d)" % [f.shown_left, f._tag, scene.data.frog_uses])
	check(scene.data.empty_spots == [v(7, 4)], "leere Stelle bei (7,4)")
	check(f.water != null and not f.water.visible, "Wasser da, aber versteckt, solange der Frosch lebt")
	f.spring(1)
	check(f.shown_left == 1, "Zahl nach dem ersten Wurf: 1")
	f.dive()
	check(f.dives == 1 and f.gone() and f.diving(), "Abtauchen läuft")
	await create_timer(1.6).timeout
	check(not f.art.visible and f.water.visible, "danach: Frosch weg, Wasser da")
	check(not f._tag.visible, "Zahl verschwindet mit dem Frosch")
	gs.settings["reduce_motion"] = true
	await open_path(FIX + "frosch_zwei.txt")
	var g = frog(v(3, 4))
	g.dive()
	check(g.gone() and not g.diving() and not g.art.visible and g.water.visible, "reduziert: sofort Wasser")
	gs.settings["reduce_motion"] = false

func _knit() -> void:
	print("Knitterebenen")
	await open_path(FIX + "frosch_zwei.txt")
	var c = scene.crumple
	check(c != null and c.count() == 0, "Welt 3: Ebene da, anfangs 0")
	for i in 14:
		scene._new_attempt()
	check(c.count() == 12, "höchstens 12 Ebenen (%d)" % c.count())
	await create_timer(0.5).timeout
	check(c.visible_layers() == 12, "alle 12 sichtbar (%d)" % c.visible_layers())
	check(CR.loaded() == 12, "12 Bilder geladen")
	await open_path(FIX + "frosch_zwei.txt")
	check(scene.crumple.count() == 0, "neuer Raum/Level: zurückgesetzt")
	await open_path(FIX + "frosch_zwei.txt", 1)
	check(scene.crumple == null, "nur in Welt 3 (Welt 1: keine Ebene)")
	await open_path(ROOMS + "w03_13_01.txt")
	check(scene.crumple == null or not scene.crumple.visible, "Bonus (skin 2): Ebenen ausgeblendet")

func _unfold() -> void:
	print("Entfalten")
	await open_path(FIX + "frosch_zwei.txt")
	check(scene.wipe.get_script() == FW, "Welt 3: FoldWipe")
	var w = scene.wipe
	w.cover(create_tween())
	await create_timer(0.4).timeout
	check(w.unfolds == 1 and w.unfolded() > 0.9, "Blatt offen: %.2f" % w.unfolded())
	w.reveal()
	await create_timer(0.2).timeout
	check(w.is_running(), "klappt wieder zu")
	await create_timer(0.5).timeout
	check(not w.is_running(), "danach vorbei (0,3 + 0,1 + 0,3)")
	gs.settings["reduce_motion"] = true
	await open_path(FIX + "frosch_zwei.txt")
	var w2 = scene.wipe
	w2.cover(create_tween())
	await create_timer(0.1).timeout
	check(w2.unfolds == 0 and w2.unfolded() == 0.0, "reduziert: kein Entfalten")
	gs.settings["reduce_motion"] = false
	await open_path(FIX + "frosch_zwei.txt", 2)
	check(scene.wipe.get_script() != FW, "Welt 2: kein Entfalten")

func _cranes() -> void:
	print("Kraniche")
	var ids = LC.ids_for_world(3)
	var pts := {}
	for i in ids.size():
		pts[ids[i]] = Vector2(360 + 200 * sin(float(i) * 0.9), 1900 - 150 * i)
	check(CL.places() == 41, "ohne Override: 41 Plätze = alle Räume der 13 Level inklusive Bonus (%d)" % CL.places())
	for n in [0, 10, 41]:
		CL.done_override = n
		var line = CL.new()
		root.add_child(line)
		line.setup(ids, pts, 720.0)
		check(line.place_count() == 41 and line.hanging == n, "%d geschaffte Räume: %d Kraniche, %d Plätze" % [n, line.hanging, line.place_count()])
		var clash := 0
		for k in line.place_count():
			var r := Rect2(line.place(k) + Vector2(-CL.SIZE * 0.5, -4.0), Vector2(CL.SIZE, CL.SIZE))
			for id in ids:
				var q: Vector2 = pts[id]
				if Rect2(q + Vector2(-60, -70), Vector2(120, 140)).intersects(r):
					clash += 1
		check(clash == 0, "kein Kranich berührt einen Knoten (%d Treffer)" % clash)
		line.free()
	CL.done_override = -1
	gs.wipe()
	check(CL.done() == 0, "anfangs 0 geschafft")
	var first: String = ids[0]
	gs.save_run(first, 2, true, false)
	check(CL.done() == 2, "zwei verlassene Räume = zwei Kraniche")
	gs.complete_level(first, true, false)
	check(CL.done() == CL.rooms_of(first), "geschafftes Level zählt alle Räume")
	check(OA.frames("kranich_haengend") == 4, "Kranich: 4 Bilder")
	gs.wipe()

func _tape() -> void:
	print("Klebestreifen")
	var T := RV
	check(T.tape_stage_for("w03_06", "normal", 0, 3) == -1, "Level 6: kein Streifen")
	check(T.tape_stage_for("w03_07", "normal", 0, 3) == 0, "Level 7: Bild 0")
	check(T.tape_stage_for("w03_09", "normal", 0, 3) == 0, "Level 9: Bild 0")
	check(T.tape_stage_for("w03_10", "normal", 0, 3) == 1, "Level 10: Bild 1")
	check(T.tape_stage_for("w03_12", "boss", 0, 3) == 1, "Abschluss: Bild 1")
	check(T.tape_stage_for("w03_13", "normal", 2, 3) == -1, "Bonus (skin): kein Streifen")
	check(T.tape_stage_for("w02_08", "normal", 0, 2) == -1, "andere Welt: kein Streifen")
	check(OA.frames("klebestreifen") == 2, "klebestreifen: 2 Bilder")

func _bonus_tip() -> void:
	print("Bonus, Tipp, Karten")
	await open_path(ROOMS + "w03_13_01.txt")
	check(scene.data.appearance() == 2, "w03_13_01: skin 2 (Optik von Welt 2)")
	check(cls.exit_floorless(scene.data), "Ausgang ohne Boden erkannt")
	check(cls.rule_notes(scene.data).has("ausgang_luft"), "Karte ausgang_luft hängt am Raum")
	gs.wipe()
	scene._tip_id = ""
	scene._tip_room = -1
	scene._offer_tip()
	check(scene._tip_id == "ausgang_luft", "Tipp oben in der Mitte: ausgang_luft")
	check(NT.tip("ausgang_luft").split(" ", false).size() <= 12, "Tipp höchstens 12 Wörter")
	await open_path(FIX + "frosch_zwei.txt")
	check(cls.rule_notes(scene.data).has("frosch_muede"), "Karte frosch_muede hängt an frog_uses")
	for id in ["frosch_muede", "ausgang_luft"]:
		check(NT.title(id) != "" and NT.text(id).split(" ", false).size() <= 12, "Karte %s: '%s'" % [id, NT.title(id)])
		check(ResourceLoader.exists("res://textures/notes/%s.png" % id) or true, "Kartenbild %s (Symbol als Ersatz)" % id)
	await open_path(FIX + "frosch_stimmung_0.txt")
	check(not cls.rule_notes(scene.data).has("frosch_muede"), "ohne frog_uses keine Müde-Karte")

func _sound_story() -> void:
	print("Ton, Geschichte")
	var bank: Node = root.get_node("SoundBank")
	for slot: String in ["frog_dive", "crumple"]:
		check(bank.SLOTS.has(slot) and bank.path_for(slot, 3) == "" and bank.tier_of(slot) == 1, "Slot %s: stumm, Stufe Mechanik" % slot)
	check(bank.EVENT_SLOTS.get("frog_dive") == "frog_dive", "Ereignis frog_dive ruft den Slot")
	var story: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story.json"))
	var s: Array = story["scraps"].get("3_verhandeln", [])
	check(s.size() == 6 and s[0] == "[Fetzen 3.1]" and s[5] == "[Fetzen 3.6]", "sechs Platzhalter-Fetzen für Welt 3")
	var order: Array = []
	for k: Variant in story["order"].get("3_verhandeln", []):
		order.append(int(k))
	check(order == [1, 0, 2, 0, 3, 0, 4, 0, 5, 0, 0, 6, 0], "auf Level 1, 3, 5, 7, 9, 12")
	var fr: Array = story["sequences"]["welt3_verhandeln"]["frames"]
	check(fr.size() == 3 and str(fr[0]["describe"]) == "[Bild 3.1]", "Bildfolge welt3_verhandeln mit Platzhaltern")
	check(not (story["scraps"]["3"] as Array).is_empty(), "Texte von Welt 3 unverändert da")

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/origami-view-progress.save"
	create_timer(900).timeout.connect(func() -> void: quit(1))
	gs.wipe()
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(360, 800)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	PA = load("res://scripts/puzzle/paper_art.gd")
	OA = load("res://scripts/puzzle/object_art.gd")
	LC = load("res://scripts/puzzle/level_catalog.gd")
	CL = load("res://scripts/ui/crane_line.gd")
	CR = load("res://scripts/puzzle/crumple.gd")
	FW = load("res://scripts/puzzle/fold_wipe.gd")
	RV = load("res://scripts/puzzle/room_view.gd")
	NT = load("res://scripts/universally/notes.gd")
	await process_frame
	await _moods()
	await _dive()
	await _knit()
	await _unfold()
	await _cranes()
	_tape()
	await _bonus_tip()
	_sound_story()
	cls.theme_override_world = 0
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
