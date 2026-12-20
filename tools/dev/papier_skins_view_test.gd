extends SceneTree

## Lauf S1, Strang 3: Origami, Brief, Tusche, Morgenlicht.
## Prüft Brustanker (Briefmarke folgt dem Körper in jedem Bild), Lage des Auges je Bild im
## Material, Shader-Regeln (keine Bewegung über TIME: nichts flimmert, „Bewegung reduzieren“
## ist damit erfüllt), Schein des Morgenlichts (reach, Kopie hinter Inky) und dass der
## Effekt ein getauschtes Material (Welt 5) wieder aufgreift.
## Shader-Fehler zeigt nur ein Lauf mit Fenster (tools/dev/papier_skins_shot.gd).
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"   (immer davor)
##   godot --headless --path game --script res://../tools/dev/papier_skins_view_test.gd

const SAVE := "res://../build/s1/papier_view_test.save"
## Lauf N14: Gefaltete Hoffnung (origami) ist kein Shader-Skin mehr (fertige Bilder, n14_b_view_test).
const SKINS := ["brief", "tusche", "morgenlicht"]
const ANIMS := ["idle", "run", "jump", "fall", "land", "death", "throw", "suck"]

var failures := 0
var gs: Node
var skins: GDScript
var inky: GDScript
var fx_cls: GDScript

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
	inky = load("res://scripts/ui/inky_sprite.gd")
	fx_cls = load("res://scripts/ui/skin_fx.gd")
	root.size = Vector2i(720, 1280)
	create_timer(120).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	_anchors()
	_shader_rules()
	await _eye_and_marke()
	await _glow()
	await _material_swap()
	gs.wipe()
	skins.set("all_free", false)
	print("\nFehler: %d" % failures)
	quit(1 if failures > 0 else 0)

## Brustanker: jedes Bild hat einen, und er liegt im Körper (Alpha des Bildes).
func _anchors() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/inky_brust.json"))
	check(parsed is Dictionary, "inky_brust.json lesbar")
	var data: Dictionary = parsed
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textures/player/anim/meta.json"))
	var total := 0
	var missing := 0
	var outside := 0
	var far_jump := 0
	for an: String in ANIMS:
		var arr: Array = data.get(an, [])
		var frames := int((meta["anims"] as Dictionary)[an]["frames"])
		check(arr.size() == frames, "Brustanker %s: %d Bilder" % [an, frames])
		var img: Image = (load("res://textures/player/anim/%s.png" % an) as Texture2D).get_image()
		var prev := Vector2.ZERO
		for i in arr.size():
			if an == "land" and i == 0:
				continue    # beschädigtes Bild, wird übersprungen
			total += 1
			if arr[i] == null:
				missing += 1
				continue
			var p := Vector2(float(arr[i][0]), float(arr[i][1]))
			var px := Vector2i(roundi(p.x) + i * 96, roundi(p.y))
			if p.x < 0 or p.x >= 96 or p.y < 0 or p.y >= 96 or img.get_pixelv(px).a < 0.5:
				outside += 1
			if i > 0 and prev != Vector2.ZERO and p.distance_to(prev) > 16.0 and an != "death":
				far_jump += 1
				print("     Sprung: %s Bild %d: %s" % [an, i, str(p.distance_to(prev))])
			prev = p
	check(missing == 0, "kein Bild ohne Brustanker (%d von %d)" % [missing, total])
	check(outside == 0, "alle Brustanker liegen im Körper (%d außerhalb)" % outside)
	check(far_jump == 0, "der Anker springt zwischen Bildern nie weiter als 16 px (throw 4 auf 5 ruckt das Auge selbst um 14 px) (%d Sprünge)" % far_jump)

## Kein TIME in den vier Shadern: Das Muster steht in der Figur und flimmert nicht,
## und „Bewegung reduzieren“ braucht nichts abzuschalten.
func _shader_rules() -> void:
	for id: String in SKINS:
		var src := FileAccess.get_file_as_string("res://shaders/skins/%s.gdshader" % id)
		check(src.find("TIME") < 0, "Shader %s: keine Bewegung über TIME" % id)
		check((src.find("c.fp") >= 0 or src.find("c.fig") >= 0), "Shader %s: Muster in Figurkoordinaten" % id)
		check(src.find("sk_ctx(") >= 0, "Shader %s: baut auf der Basis auf" % id)
	var schein := FileAccess.get_file_as_string("res://shaders/skins/morgenlicht_schein.gdshader")
	check(schein.find("TIME") < 0, "Schein: keine Bewegung über TIME")

func _spawn(id: String) -> AnimatedSprite2D:
	var spr: AnimatedSprite2D = inky.call("build", 96.0, id)
	spr.position = Vector2(300, 600)
	root.add_child(spr)
	return spr

func _eye_and_marke() -> void:
	var eyes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/inky_eye.json"))
	var brust: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/inky_brust.json"))
	for id: String in ["brief"]:
		var spr := _spawn(id)
		await process_frame
		await process_frame
		var fx: Variant = fx_cls.call("of", spr)
		check(fx != null, "%s: Effekt hängt am Sprite" % id)
		var mat := spr.material as ShaderMaterial
		check(mat != null and mat != skins.call("body_material", id), "%s: eigenes Material (gemeinsames bleibt unberührt)" % id)
		var shared: ShaderMaterial = skins.call("body_material", id)
		check(shared.get_shader_parameter("eye") == null, "%s: gemeinsames Material ohne Auge" % id)
		var ok_eye := true
		var ok_marke := true
		for an: String in ["idle", "run", "jump", "throw", "death"]:
			spr.play(an)
			spr.pause()
			for fr in [0, 3, 5]:
				if an == "land" and fr == 0:
					continue
				spr.set_frame_and_progress(fr, 0.0)
				await process_frame
				await process_frame
				var e: Variant = mat.get_shader_parameter("eye")
				var want: Array = eyes[an][fr] if eyes[an][fr] != null else [-100.0, -100.0, 0.0]
				if not (e is Vector3) or absf((e as Vector3).x - float(want[0])) > 0.01 or absf((e as Vector3).y - float(want[1])) > 0.01:
					ok_eye = false
				if id == "brief":
					var m: Variant = mat.get_shader_parameter("marke_pos")
					var wb: Array = brust[an][fr]
					if not (m is Vector4) or wb == null or absf((m as Vector4).x - float(wb[0])) > 0.01 \
							or absf((m as Vector4).y - float(wb[1])) > 0.01 or (m as Vector4).w != 1.0:
						ok_marke = false
		check(ok_eye, "%s: Auge im Material folgt dem Bild (idle, run, jump, throw, death)" % id)
		if id == "brief":
			check(ok_marke, "brief: Brustanker im Material folgt dem Bild")
		# „Bewegung reduzieren“ wird an das eigene Material weitergegeben.
		gs.settings["reduce_motion"] = true
		gs.changed.emit()
		await process_frame
		check(float(mat.get_shader_parameter("reduced")) == 1.0, "%s: reduced im eigenen Material" % id)
		gs.settings["reduce_motion"] = false
		gs.changed.emit()
		spr.queue_free()
		await process_frame

func _glow() -> void:
	var spr := _spawn("morgenlicht")
	await process_frame
	await process_frame
	var fx: Variant = fx_cls.call("of", spr)
	check(fx != null, "morgenlicht: Effekt hängt am Sprite")
	var copy := fx.get_node_or_null("Schein") as AnimatedSprite2D
	check(copy != null and copy.material is ShaderMaterial, "morgenlicht: Schein als Kopie mit eigenem Shader")
	check(fx.behind, "morgenlicht: Schein liegt hinter Inky")
	check(fx.reach.size != Vector2.ZERO, "morgenlicht: reach gesetzt (halb durchsichtig über Wänden)")
	spr.play("run")
	spr.pause()
	spr.set_frame_and_progress(4, 0.0)
	await process_frame
	await process_frame
	check(copy.animation == &"run" and copy.frame == 4, "morgenlicht: Schein zeigt dasselbe Bild wie Inky")
	check(spr.material == skins.call("body_material", "morgenlicht"), "morgenlicht: Körper nutzt das gemeinsame Material")
	spr.queue_free()
	await process_frame

## Welt 5 tauscht das Material gegen die weiche Ausführung: Der Effekt nimmt das neue wieder auf.
func _material_swap() -> void:
	var spr := _spawn("brief")
	await process_frame
	await process_frame
	inky.call("dress", spr, "brief", true)
	await process_frame
	await process_frame
	var mat := spr.material as ShaderMaterial
	check(mat != skins.call("body_material", "brief", true), "brief: nach dem Tausch wieder ein eigenes Material")
	check(float(mat.get_shader_parameter("soft")) == 1.5, "brief: weicher Rand bleibt erhalten")
	check(mat.get_shader_parameter("eye") is Vector3, "brief: Auge nach dem Tausch gesetzt")
	spr.queue_free()
	await process_frame
