extends SceneTree

## Lauf T1-Trailer: Spielaufnahmen mit Godots Movie Maker. Liegt außerhalb von `res://` (game/) und kann deshalb in
## keinen Export geraten; das Spiel selbst kennt keinen Aufnahme-Schalter. Aufruf über tools/dev/trailer.py:
##   godot --path game --resolution 1080x1920 --fixed-fps 30 --write-movie <ordner>/f.png \
##     --script res://../tools/dev/trailer_aufnahme.gd -- <aufnahme> <hud|rein>
## Schreibt „MARK <von> <bis>“ (Bildnummern des Films; mehrere = Schnittstücke) und „EREIGNIS <Bild> <Text>“.
## `rein`: ohne Oberfläche (HUD-Ebene, Kopfzeilen, Knöpfe der Karten, Text und Zahnrad des Titels).

const FPS := 30.0
const SIZE := Vector2i(1080, 1920)

## Räume mit der gespeicherten Lösung oder eigener Zugfolge (`zuege`: R L U D, T x,y = Wurf, S x,y = Zurückholen,
## Z = Rückgängig, W s = Warten). `weiter` = Sekunden nach dem Ausgang.
const RAEUME := {
	"01_w1_wasser": {"raum": "w01_09_02"},
	"02_w1_radierer": {"raum": "w01_06_01", "zuege": "T6,2 W0.5 Z W0.3 L L L L L T2,2 L T3,2 R R R"},
	"03_w2_stein": {"raum": "w02_12_02"},
	"04_w2_rolle": {"raum": "w02_12_03", "ab": -2, "weiter": 2.6},
	"05_w2_finale": {"raum": "w02_12_05", "szene": "w2_brand"},
	"06_w3_falten": {"raum": "w03_09_03"},
	"07_w3_boot_frosch": {"raum": "w03_12_04"},
	"08_w4_regen": {"raum": "w04_08_02", "zuege": "T4,2 L R L R T4,2 R R S4,6 T6,2 R R R R"},
	"09_w4_dunkel": {"raum": "w04_12_01"},
	"10_w4_traene": {"raum": "w04_12_05"},
	"11_w5_ranke": {"raum": "w05_03_01", "zuege": "T2,1 W1.7 R R R L W0.2 T4,1 S2,2 W0.4 T4,3 R R R"},
	"12_w5_bambus": {"raum": "w05_10_03"},
	"13_w5_koi": {"raum": "w05_06_01", "zuege": "R R R R T7,4 S7,5 T7,4 S7,5 T7,4 R R"},
	"14_w5_offenes_blatt": {"raum": "w05_12_05", "zuege": "R R T2,9 T3,7 L R L L S2,10 T2,8 R R R R T6,7 R R R R"},
	"17_tod": {"raum": "w01_07_02", "zuege": "R R R R", "tod": true},
}
const SKINS := ["origami", "regen", "frosch", "asche", "morgenlicht"]

var gs: Node
var scene: Node
var rein := false
var take := ""
var sol: Dictionary = {}
var marks: Array = []

func _init() -> void:
	_run()

## Koi (und nur er) liest die Wanduhr statt der Spielzeit. Beim Filmen läuft die nicht im Takt der Bilder, also
## bekommt das geladene Skript für diese eine Aufnahme die Filmzeit. Die Datei bleibt, wie sie ist.
func _uhr() -> void:
	var sc: GDScript = load("res://scripts/puzzle/paper_art.gd")
	var src := sc.source_code
	var neu := src.replace("Time.get_ticks_msec()", "(Engine.get_process_frames() * 1000.0 / %.1f)" % FPS)
	if neu == src:
		printerr("Uhr des Koi nicht gefunden")
		return
	sc.source_code = neu
	print("Uhr: ", error_string(sc.reload(true)))
	if rein:
		# Die Tropfen-Schildchen im Regen gehören zur Anzeige: In der reinen Fassung zeichnet sie niemand.
		var ra: GDScript = load("res://scripts/puzzle/rain_art.gd")
		var kopf := "alpha: float = 1.0, shift: Vector2 = Vector2.ZERO) -> void:\n"
		var alt := ra.source_code.replace("\r\n", "\n")
		if not alt.contains(kopf):
			printerr("Schildchen nicht gefunden")
			return
		ra.source_code = alt.replace(kopf, kopf + "\tif ci != null:\n\t\treturn\n")
		print("Schildchen: ", error_string(ra.reload(true)))

func now() -> int:
	return Engine.get_frames_drawn()

func wait(t: float) -> void:
	for i in roundi(t * FPS):
		await process_frame

func ereignis(text: String) -> void:
	print("EREIGNIS %d %s" % [now(), text])

func mark(a: int, b: int) -> void:
	print("MARK %d %d" % [a, b])

## Der Movie Maker gibt Takt und Ton vor, schreibt seine eigenen Bilder aber nur in der Fenstergröße der
## Projektdatei (360 x 640). Die Bilder in 1080 x 1920 kommen deshalb von hier: jedes gezeichnete Bild ab `filmen`.
var filmen := false
var _jobs: Array[int] = []

func _bild() -> void:
	if not filmen:
		return
	var img := root.get_texture().get_image()
	var pfad := "%s/b%06d.png" % [OS.get_cmdline_user_args()[2], Engine.get_frames_drawn()]
	_jobs.append(WorkerThreadPool.add_task(func() -> void:
		img.convert(Image.FORMAT_RGB8)
		img.save_png(pfad)))
	while _jobs.size() > 12:
		WorkerThreadPool.wait_for_task_completion(_jobs.pop_front())

func _run() -> void:
	await process_frame
	# Das Fenster ist größer als der Bildschirm: ohne Rahmen lässt Windows das zu.
	root.borderless = true
	root.size = SIZE
	DisplayServer.window_set_position(Vector2i.ZERO)
	await process_frame
	var a := OS.get_cmdline_user_args()
	take = a[0]
	rein = a[1] == "rein"
	_uhr()
	seed(20261227)
	gs = root.get_node("GameState")
	gs.save_path = "user://trailer_%s_%s.save" % [take, a[1]]
	gs.wipe()
	gs.settings["reduce_motion"] = false
	RenderingServer.frame_pre_draw.connect(_decke_weg)
	RenderingServer.frame_post_draw.connect(_bild)
	print("Fenster ", root.size, " Bildschirm ", DisplayServer.screen_get_size())
	sol = JSON.parse_string(FileAccess.get_file_as_string("res://../tools/dev/solutions.json"))
	_alles_gesehen()
	create_timer(75.0).timeout.connect(func() -> void:
		printerr("ABBRUCH: länger als 75 s Film")
		quit(1))
	if RAEUME.has(take):
		await _raum(RAEUME[take])
	elif take == "15_bonus_welten":
		await _bonus()
	elif take == "16_skins":
		await _skins()
	elif take == "18_weltkarte":
		await _weltkarte()
	elif take == "19_auswahl_w5":
		await _auswahl()
	elif take.begins_with("20_titel"):
		await _titel(take == "20_titel")
	filmen = false
	for j in _jobs:
		WorkerThreadPool.wait_for_task_completion(j)
	quit()

## Alle Welten geschafft; Karten, Tipps und stumme Szenen gelten als gesehen.
func _alles_gesehen(offen := "") -> void:
	var LC: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	for w in range(1, 6):
		for id: String in LC.ids_for_world(w):
			gs.progress[id] = {"done": true, "thrifty": true, "drop": true, "room": 0}
		gs.unlocks_seen[str(w)] = true
		gs.secrets[str(w)] = true
	var alle: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/notes.json"))
	var ids: Array = []
	_schluessel(alle, ids)
	for id: String in ids:
		gs.notes[id] = true
		gs.notes["_tipp_" + id] = true
	for id: String in ["_aufgeloest", "berg:offen", "berg:gemalt"]:
		gs.notes[id] = true
	var SS: GDScript = load("res://scripts/puzzle/silent_scene.gd")
	for d: Dictionary in SS.defs():
		if str(d["id"]) != offen:
			gs.scenes[str(d["id"])] = true

func _schluessel(v: Variant, out: Array) -> void:
	if v is Dictionary:
		for k: String in v:
			out.append(k)
			_schluessel(v[k], out)
	elif v is Array:
		for x: Variant in v:
			if x is Dictionary and x.has("id"):
				out.append(str(x["id"]))
			_schluessel(x, out)

func _oeffne(rid: String) -> void:
	var lid := rid.substr(0, 6)
	gs.save_run(lid, int(rid.substr(7, 2)) - 1, true, false)
	var LC: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	load("res://scripts/puzzle/puzzle_level.gd").set("next_level_path", LC.path_for(lid))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	_hud()
	# Erklärkarten und Tipps eines neuen Raums bleiben zu (im Spiel sieht man sie nur beim ersten Mal).
	scene.room_entered.connect(func(_i: int) -> void:
		scene.hud.hide_notes()
		scene.hud.set_tip("")
		_hud.call_deferred())
	await wait(1.6)

func _hud() -> void:
	scene.hud.visible = not rein
	if rein and scene.current_room().hint != null:
		scene.current_room().hint.visible = false

func _zuege(rid: String, text: String) -> Array:
	if text == "":
		return sol[rid]["actions"]
	var out: Array = []
	for z in text.split(" ", false):
		match z[0]:
			"R": out.append(["m", 1])
			"L": out.append(["m", -1])
			"U": out.append(["c", -1])
			"D": out.append(["c", 1])
			"T", "S":
				var p := z.substr(1).split(",")
				out.append([z[0].to_lower(), [int(p[0]), int(p[1])]])
			"Z": out.append(["z"])
			"W": out.append(["w", float(z.substr(1))])
	return out

func _frei() -> void:
	while scene._busy and not scene._transitioning and not scene.level_done and not scene.state.dead:
		await process_frame

## Spielt die Züge wie ein Spieler: Schritte hintereinander sind ein Tipp (ein Lauf), dazwischen keine Pause.
func _spiele(acts: Array) -> void:
	var i := 0
	while i < acts.size():
		var a: Array = acts[i]
		var k := str(a[0])
		if k == "m" or k == "c":
			var lauf: Array = []
			while i < acts.size() and str(acts[i][0]) in ["m", "c"]:
				lauf.append([str(acts[i][0]), int(acts[i][1])])
				i += 1
			scene.act_walk(lauf)
		else:
			i += 1
			if k == "z":
				scene.undo()
				ereignis("Rueckgaengig")
			elif k == "w":
				await wait(float(a[1]))
			else:
				var c := Vector2i(int(a[1][0]), int(a[1][1]))
				ereignis(("Wurf " if k == "t" else "Zurueckholen ") + str(c))
				if k == "t":
					scene.act_throw(c)
				else:
					scene.act_suck(c)
		await _frei()
		if scene._transitioning or scene.level_done or scene.state.dead:
			return

func _raum(r: Dictionary) -> void:
	var rid := str(r["raum"])
	if r.has("szene"):
		gs.scenes.erase(str(r["szene"]))
	await _oeffne(rid)
	var acts := _zuege(rid, str(r.get("zuege", "")))
	if r.has("ab"):
		# Nur das Ende des Raums ist im Bild: die ersten Züge laufen vor der Marke.
		var n := acts.size() + int(r["ab"])
		await _spiele(acts.slice(0, n))
		await wait(1.0)
		acts = acts.slice(n)
	filmen = true
	var von := now()
	await wait(0.5)
	await _spiele(acts)
	if r.get("tod", false):
		ereignis("Tod")
		await wait(1.7)
	else:
		while not scene._transitioning and not scene.level_done:
			await process_frame
		ereignis("Ausgang")
		await _ohne_auswertung(float(r.get("weiter", 1.0)))
	mark(von, now())

## Der letzte Raum eines Levels: Die Auswertung (oder die Schluss-Bildfolge) deckt sonst sofort die Ausgangs-Animation zu.
func _ohne_auswertung(t: float) -> void:
	await wait(t)

## Hängt an frame_pre_draw, damit auch das erste Bild der Auswertung nicht in den Film kommt.
func _decke_weg() -> void:
	if not is_instance_valid(scene) or not ("level_done" in scene):
		return
	if rein and not scene.rooms.is_empty():
		var pfeil: Node = scene.current_room().get_node_or_null("PushHint")
		if pfeil != null:
			pfeil.visible = false
	if not scene.level_done:
		return
	if scene.hud.win_overlay != null:
		scene.hud.win_overlay.visible = false
	var fin: Node = scene.hud.get_node_or_null("Finale")
	if fin != null:
		fin.visible = false

## Der ganze Bonus läuft durch; je Raum bleiben die letzten 3 s samt Raumwechsel.
func _bonus() -> void:
	await _oeffne("w05_13_01")
	filmen = true
	for n in 5:
		var rid := "w05_13_%02d" % (n + 1)
		await wait(0.5)
		var start := now()
		await _spiele(sol[rid]["actions"])
		while not scene._transitioning and not scene.level_done:
			await process_frame
		var sieg := now()
		ereignis("Ausgang %s" % rid)
		if n < 4:
			while scene._transitioning:
				await process_frame
			_hud()
			mark(maxi(start - 10, sieg - 90), now() + 4)
		else:
			await _ohne_auswertung(1.0)
			mark(maxi(start - 10, sieg - 90), now())

func _skins() -> void:
	for id: String in SKINS:
		gs.skins_shown[id] = true
		gs.settings["skin"] = id
		await _oeffne("w01_02_02")
		await wait(0.4)
		print("Skin ", scene.player_sprite.get_meta("skin_id"))
		ereignis("Skin " + id)
		filmen = true
		var von := now()
		await wait(0.9)
		_spiele(sol["w01_02_02"]["actions"])
		while now() < von + 90:
			await process_frame
		mark(von, now())
		await wait(1.5)

func _karte_ui(an: bool) -> void:
	for n: String in ["head", "bar", "start_panel", "hint"]:
		(scene.get(n) as CanvasItem).modulate.a = 1.0 if an else 0.0

func _karte(w: int, level: String, uebersicht: bool) -> void:
	gs.map_pos = {"world": w, "level": level}
	load("res://scripts/ui/world_map.gd").set("open_overview", uebersicht)
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	_karte_ui(not rein)

func _weltkarte() -> void:
	await _karte(5, "w05_12", false)   # das Bild von Welt 5 einmal rechnen lassen, sonst fehlt der Berg kurz
	while scene.canvas == null or scene.canvas.berg == null or scene.canvas.berg.is_composing():
		await process_frame
	await wait(1.0)
	await _karte(1, "", true)
	await wait(1.5)
	filmen = true
	var von := now()
	await wait(2.5)
	ereignis("Inky laeuft los")
	scene._on_world_tapped(5)
	while scene.overview:
		await process_frame
	ereignis("Levelauswahl Welt 5")
	while scene.canvas == null or (scene.canvas.berg != null and scene.canvas.berg.is_composing()):
		await process_frame
	await wait(1.5)
	mark(von, now())

func _auswahl() -> void:
	await _karte(5, "w05_13", false)
	while scene.canvas == null or scene.canvas.berg == null or scene.canvas.berg.is_composing() \
			or scene.canvas.berg.reveal_running() or scene._busy_intro:
		await process_frame
	await wait(1.0)
	var sc: Control = scene.scroll
	sc.scroll_vertical = 1.0e6
	await wait(0.3)
	var unten: float = sc.scroll_vertical
	print("Scroll unten ", unten)
	scene.canvas.berg.birds.clock = 2.5
	filmen = true
	var von := now()
	await wait(1.0)
	var n := int(13.0 * FPS)
	for i in n:
		var x := float(i + 1) / float(n)
		sc.scroll_vertical = unten * (1.0 - x * x * (3.0 - 2.0 * x))
		await process_frame
	ereignis("oben angekommen")
	await wait(5.8)
	mark(von, now())

func _titel(kurz: bool) -> void:
	change_scene_to_file("res://scenes/ui/title_screen.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.track_enabled = false   # Bild und Ton laufen beim Filmen im selben Takt; das Nachführen misst Echtzeit
	if rein:
		scene.label.visible = false
		scene.gear.visible = false
	while not scene._intro_ok:
		await process_frame
	filmen = true
	var von := now()
	if kurz:
		await wait(15.5)
		ereignis("Sprung in die Schleife")
		scene.tap()
	while scene.state != 1:
		await process_frame
	ereignis("Schleife")
	await wait(3.0)
	print("Nachfuehrungen ", scene.reseeks, " Abweichung ", scene.max_drift, " Bild ", scene.video_time(), " Musik ", scene._music_time())
	mark(von, now())
