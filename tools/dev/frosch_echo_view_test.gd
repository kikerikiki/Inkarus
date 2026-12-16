extends SceneTree

## Lauf S2, A4: Echos beim Skin Frosch (Froschkopf statt Kapuze).
## Prüft: Halsdaten der Echo-Streifen in data/frosch_hals.json, Frosch-Streifen (gleiche Bildzahl und -größe wie
## die Quellen), Auswahl der Streifen je Skin (andere Skins behalten die alten Bilder), Echo in jedem Zustand
## (spawn, wet, drying, dry, dissolve, altes Echo, Regenform) mit Frosch-Bildern, Spiegelung, Höhe des Kopfes
## (head_drop), Zelle und Regeln unverändert. Shader-Fehler und Bilder: tools/dev/frosch_echo_shot.gd (Fenster).
##   export APPDATA="C:\dev\Inkarus\build\s2\appdata_b"
##   godot --headless --path game --script res://../tools/dev/frosch_echo_view_test.gd

const SAVE := "res://../build/s2/frosch_echo_view_test.save"
## Schlüssel -> Bilder im Streifen (96er Streifen: Breite 96; Objekt-Streifen: 144)
const STRIPS := {"echo_spawn": 12, "echo_dry": 1, "echo_dissolve": 8, "echo_nass_form": 4, "echo_verlaeuft": 6, "altes_echo": 1}
const HEAD_FRAMES := {"echo_spawn": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], "echo_dry": [0], "echo_dissolve": [0, 1, 2, 3, 4],
		"echo_nass_form": [0, 1, 2, 3], "echo_verlaeuft": [0, 1, 2], "altes_echo": [0]}

var failures := 0
var gs: Node
var ES: GDScript
var FE: GDScript
var skins: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = SAVE
	gs.progress = {}
	gs.notes = {}
	skins = load("res://scripts/universally/skins.gd")
	skins.set("all_free", true)
	ES = load("res://scripts/puzzle/echo_sprite.gd")
	FE = load("res://scripts/puzzle/frosch_echo.gd")
	create_timer(120).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	_data()
	_strips()
	_selection()
	_states()
	gs.wipe()
	skins.set("all_free", false)
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

func _set_skin(id: String) -> void:
	gs.set_setting("skin", id)

# ---------------------------------------------------------------- Daten

func _data() -> void:
	print("== Echo-Halsdaten ==")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/frosch_hals.json"))
	for key: String in STRIPS:
		var arr: Array = d.get(key, [])
		check(arr.size() == STRIPS[key], "%s: %d Einträge" % [key, arr.size()])
		var ok := true
		for i in arr.size():
			var want: bool = (HEAD_FRAMES[key] as Array).has(i)
			if want != (arr[i] != null):
				ok = false
			elif arr[i] != null:
				var r: Array = arr[i]
				if r.size() != 10 or int(r[6]) != 1 or float(r[5]) <= 0.0 or float(r[5]) > 1.1:
					ok = false
		check(ok, "%s: Kopf in den richtigen Bildern, Einträge mit 10 Feldern" % key)
	for an: String in ["idle", "run", "jump", "fall", "land", "throw", "suck", "death"]:
		check(d.has(an), "Inky-Eintrag %s bleibt" % an)

func _strips() -> void:
	print("== Frosch-Streifen ==")
	for key: String in STRIPS:
		var is_anim: bool = (FE.get("ANIM_STRIPS") as Array).has(key)
		var src := "res://textures/player/anim/%s.png" % key if is_anim else "res://textures/objects/%s.png" % key
		var dst := "%s/%s.png" % [FE.get("DIR"), key] if is_anim else "res://textures/objects/%s_frosch.png" % key
		var a := load(src) as Texture2D
		var b := load(dst) as Texture2D
		check(a != null and b != null, "%s: Quelle und Frosch-Streifen laden" % key)
		if a != null and b != null:
			check(a.get_size() == b.get_size(), "%s: gleiche Größe %s" % [key, str(b.get_size())])
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/object_strips.json"))["anims"]
	for key: String in ["echo_nass_form", "echo_verlaeuft", "altes_echo"]:
		check(meta.has(key + "_frosch") and meta[key + "_frosch"] == meta[key], "%s_frosch hat dieselben Daten wie %s" % [key, key])

# ---------------------------------------------------------------- Auswahl je Skin

func _tex_path(e: Node) -> String:
	# Lauf N3: gezeichnet wird mit Skin ein gebackenes Bild (EchoSkin); die Vorlage liefert frames()
	var at := ES.frames().get_frame_texture(ES.A_DRY, 0) as AtlasTexture
	return at.atlas.resource_path

func _selection() -> void:
	print("== Auswahl der Streifen je Skin ==")
	_set_skin("frosch")
	check(FE.call("active"), "Frosch: aktiv")
	var e = ES.make(1)
	root.add_child(e)
	check(_tex_path(e).contains("skins/frosch/echo"), "Frosch: echo_dry aus skins/frosch/echo (%s)" % _tex_path(e))
	var at := ES.frames().get_frame_texture(ES.A_SPAWN, 3) as AtlasTexture
	check(at.atlas.resource_path.contains("skins/frosch/echo"), "Frosch: echo_spawn aus skins/frosch/echo")
	check(str(e.wet_form.strip).get_slice("@", 0) == "echo_nass_form_frosch", "Frosch: Regenform echo_nass_form_frosch")
	check(str(e.old_art.strip).get_slice("@", 0) == "altes_echo_frosch", "Frosch: altes_echo_frosch")
	var drop_frog: float = ES.head_drop()
	var old_frog: float = FE.call("old_drop")
	e.queue_free()
	for id in ["schwarz", "regen", "asche", "papier", "origami", "tusche"]:
		if not skins.call("ids").has(id):
			continue
		_set_skin(id)
		check(not FE.call("active"), "%s: Frosch-Echos aus" % id)
		var o = ES.make(1)
		root.add_child(o)
		check(_tex_path(o) == "res://textures/player/anim/echo_dry.png", "%s: echo_dry unverändert (%s)" % [id, _tex_path(o)])
		check(str(o.wet_form.strip).get_slice("@", 0) == "echo_nass_form" and str(o.old_art.strip).get_slice("@", 0) == "altes_echo", "%s: Regenform und altes Echo unverändert" % id)
		check(is_equal_approx(float(FE.call("head_rows")), 0.0) and is_equal_approx(float(FE.call("old_drop")), 0.0), "%s: kein Versatz für Inky auf dem Echo" % id)
		o.queue_free()
	_set_skin("schwarz")
	var drop_def: float = ES.head_drop()
	check(drop_frog > drop_def, "head_drop: Frosch %.1f px, sonst %.1f px (Kopf %.1f px tiefer)" % [drop_frog, drop_def, drop_frog - drop_def])
	check(absf((drop_frog - drop_def) - 11.0 * float(ES.art_scale())) < 0.01, "head_drop-Versatz = 11 Zeilen")
	check(old_frog > 9.0 and old_frog < 11.0, "altes Echo: Inky steht %.1f px tiefer" % old_frog)

# ---------------------------------------------------------------- Zustände

func _states() -> void:
	print("== Echo-Zustände beim Frosch ==")
	_set_skin("frosch")
	for facing in [1, -1]:
		var e = ES.make(facing)
		root.add_child(e)
		check(e.fig.scale.x * float(facing) > 0.0, "Spiegelung %d: Sprite dreht" % facing)
		e.settle(false)
		check(e.phase == "dry" and e.fig.animation == ES.A_DRY, "trocken (statue) %d" % facing)
		e.settle(true)
		check(e.phase == "wet" and e.fig.animation == ES.A_WET and e.drops.visible, "nass %d" % facing)
		e.set_rain(2)
		check(e.rain_wet() and e.wet_form.visible and not e.fig.visible, "Regenform %d" % facing)
		e.set_rain(0)
		e.spawn(true)
		check(e.phase == "spawn" and e.fig.animation == ES.A_SPAWN, "entsteht %d" % facing)
		e.settle(true)
		e.set_wet(false, true)
		check(e.phase == "drying" and e.fig.animation == ES.A_DRYING, "trocknet %d" % facing)
		e.set_old(true)
		check(e.old_art.visible and not e.fig.visible, "altes Echo %d" % facing)
		e.set_old(false)
		var n := 0
		for an: StringName in [ES.A_SPAWN, ES.A_DRYING, ES.A_DRY, ES.A_DISSOLVE]:
			n += e.fig.sprite_frames.get_frame_count(an)
		check(n == 7 + 5 + 1 + 8, "Bilder von spawn, drying, dry, dissolve: %d" % n)
		e.dissolve()
		check(e.phase == "dissolve", "zerfließt %d" % facing)
		e.queue_free()
	# Zelle, Treffer und Regeln bleiben: gleiche Größe und Lage wie bei jedem Skin
	var pos_frog: Vector2 = ES.art_offset()
	_set_skin("schwarz")
	check(pos_frog == ES.art_offset(), "Lage in der Zelle gleich wie bei Inky")
