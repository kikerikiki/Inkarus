extends SceneTree

## Lauf S1, Strang 2: Effekte der Skins Asche, Regen, Frosch.
## Prüft: Halsdaten des Frosches für jedes Bild jeder Animation, Kopf und Schnitt je Bild,
## Spiegelung, Verhalten bei „Bewegung reduzieren“ (kein Rauch, kein Regen, keine Tropfen,
## kein Blinzeln), Pfütze nur im Stand, Reichweite (reach) der Effekte.
## Shader-Fehler zeigt der Test nicht (headless übersetzt nichts): die Bilder tun es
## (tools/dev/s1_strang2_shot.gd, mit Fenster).
##   export APPDATA="C:\dev\Inkarus\build\s1\appdata_strang2"   (immer davor)
##   godot --headless --path game --script res://../tools/dev/effekt_skins_view_test.gd

const SAVE := "res://../build/s1/effekt_skins_view_test.save"
const FRAMES := {"idle": 10, "run": 10, "jump": 8, "fall": 8, "land": 6, "throw": 10, "suck": 8, "death": 8}

var failures := 0
var gs: Node
var skins: GDScript
var inky: GDScript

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
	root.size = Vector2i(720, 1280)
	create_timer(120).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	_hals_data()
	await _frog()
	await _asche()
	await _regen()
	gs.wipe()
	skins.set("all_free", false)
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

func _build(id: String) -> AnimatedSprite2D:
	gs.set_setting("reduce_motion", false)
	var spr: AnimatedSprite2D = inky.build(120.0, id)
	root.add_child(spr)
	return spr

func _fx(spr: AnimatedSprite2D) -> Node:
	return spr.get_meta("skin_fx") if spr.has_meta("skin_fx") else null

func _wait(n: int) -> void:
	for i in n:
		await process_frame

# ---------------------------------------------------------------- Frosch: Daten

func _hals_data() -> void:
	print("== Frosch: Halsdaten ==")
	var f := FileAccess.open("res://data/frosch_hals.json", FileAccess.READ)
	check(f != null, "data/frosch_hals.json vorhanden")
	if f == null:
		return
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	var all_ok := true
	var bad := ""
	for an: String in FRAMES:
		var arr: Array = d.get(an, [])
		if arr.size() != FRAMES[an]:
			all_ok = false
			bad += " %s:%d/%d" % [an, arr.size(), FRAMES[an]]
			continue
		for i in arr.size():
			var r: Variant = arr[i]
			if r == null:
				# nur das beschädigte Bild 0 von land darf fehlen (wird übersprungen)
				if not (an == "land" and i == 0):
					all_ok = false
					bad += " %s[%d]=null" % [an, i]
				continue
			var a: Array = r
			var ok: bool = a.size() >= 7 and float(a[0]) > 0.0 and float(a[1]) > 0.0 and float(a[1]) < 96.0 \
				and absf(float(a[2])) <= 90.0 and float(a[3]) < 0.0 and float(a[4]) > 0.0 and float(a[5]) > 0.3 and (a.size() < 10 or float(a[9]) >= 0.5)
			if not ok:
				all_ok = false
				bad += " %s[%d]" % [an, i]
	check(all_ok, "Halslinie für jedes Bild jeder Animation (idle 10, run 10, jump 8, fall 8, land 6, throw 10, suck 8, death 8)%s" % bad)
	check(d.has("kopf_anker") and d.has("kopf_s"), "Kopfanker und Kopfmaßstab stehen in der Datei")

# ---------------------------------------------------------------- Frosch: Aufbau

func _frog() -> void:
	print("== Frosch: Kopf, Schnitt, Spiegelung ==")
	var spr := _build("frosch")
	await _wait(4)
	var fx := _fx(spr)
	check(fx != null and fx.get_script().resource_path.ends_with("frosch_fx.gd"), "Effekt frosch_fx hängt an Inky")
	var head: AnimatedSprite2D = fx.get("head")
	check(head != null and head.visible and head.sprite_frames.get_frame_count("a") == 4, "Froschkopf mit 4 Bildern, sichtbar im Stand")
	check(fx.has_method("still_part") and fx.call("still_part") == head and head.get_parent() == fx,
		"still_part() gibt den Kopf zurück, der Kopf ist Kind des Effekts (InkyStill, Skin-Wechsel)")
	var mat: ShaderMaterial = spr.material
	check(mat.get_shader_parameter("hals_an") == 1.0, "Halsschnitt im Stand an")
	# jedes Bild jeder Animation: Schnitt und Kopf werden gesetzt (kein Bild ohne Kopf außer land 0)
	var every := true
	var bad := ""
	for an: String in FRAMES:
		for i in FRAMES[an]:
			fx.call("_apply", StringName(an), i)
			var rec: Variant = fx.get_script().call("record", StringName(an), i)
			var cut_on: bool = float(mat.get_shader_parameter("hals_an")) == 1.0
			if rec != null and not (cut_on and head.visible):
				every = false
				bad += " %s[%d]" % [an, i]
	check(every, "Kopf sichtbar und Schnitt an in jedem Bild jeder Animation%s" % bad)
	# Spiegelung: Kopf ist Kind des Effekts, der die Spiegelung von Inky übernimmt
	inky.face(spr, -1)
	await _wait(3)
	var hp: Vector2 = head.get_global_position()
	var anchor: Vector2 = spr.to_global(fx.call("at96", Vector2(float(fx.get_script().call("record", &"idle", 0)[0]), float(fx.get_script().call("record", &"idle", 0)[1]))))
	check(spr.scale.x < 0.0 and hp.distance_to(anchor) < 3.0,
		"Spiegelung: Inky nach links, der Kopf sitzt weiter am Hals (%.1f Pixel Abstand)" % hp.distance_to(anchor))
	inky.face(spr, 1)
	# Blinzeln
	fx.set("_next_blink", 0.01)
	var saw_closed := false
	for i in 40:
		await process_frame
		if head.frame > 0:
			saw_closed = true
	check(saw_closed, "Kopf blinzelt (Bild 1 bis 3), wenn die Zeit um ist")
	# Träne
	var tear: Variant = fx.call("tear_point", &"idle", 0)
	check(tear is Vector3 and tear != Vector3.INF, "Träne sitzt unter dem Froschauge: %s" % [tear])
	# Bewegung reduzieren
	gs.set_setting("reduce_motion", true)
	await _wait(4)
	fx.set("_next_blink", 0.0)
	var blink_reduced := false
	for i in 30:
		await process_frame
		if head.frame != 0:
			blink_reduced = true
	check(fx.is_reduced() and not blink_reduced and head.frame == 0 and head.visible,
		"reduziert: Kopf bleibt stehen (Bild 0, offene Augen), kein Blinzeln, Schnitt bleibt")
	gs.set_setting("reduce_motion", false)
	# Merkmale-Ebene bekommt in Frosch den gleichen Schnitt
	var ebene: Node = spr.get_node_or_null("Merkmale/Ebene")
	if ebene != null:
		check(ebene.material is ShaderMaterial and (ebene.material as ShaderMaterial).shader.resource_path.ends_with("frosch_ebene.gdshader"),
			"Merkmal-Ebene trägt den Halsschnitt (frosch_ebene)")
	spr.queue_free()
	await process_frame

# ---------------------------------------------------------------- Asche

func _asche() -> void:
	print("== Asche: Rauch an der Kapuzenspitze ==")
	var spr := _build("asche")
	await _wait(4)
	var fx := _fx(spr)
	var smoke: AnimatedSprite2D = fx.get("smoke")
	check(smoke != null and smoke.visible and smoke.sprite_frames.get_frame_count("a") == 8, "Rauch: 8 Bilder, sichtbar")
	check(fx.behind and fx.animates, "Rauch liegt hinter Inky, läuft über die Zeit")
	for an in ["idle", "run", "jump", "fall", "land", "throw", "suck", "death"]:
		spr.play(an)
		await _wait(6)
		check(smoke.visible and smoke.global_position.distance_to(spr.to_global(fx.call("hood_tip"))) < 200.0,
			"Rauch in %s: sichtbar, in der Nähe der Kapuzenspitze" % an)
	check(not fx.reach.has_area() == false, "Reichweite des Rauchs gesetzt (%s)" % fx.reach)
	gs.set_setting("reduce_motion", true)
	await _wait(4)
	check(not smoke.visible and not smoke.is_playing(), "reduziert: kein Rauch")
	check(fx.reach.size == Vector2.ZERO or not smoke.visible, "reduziert: keine Reichweite nötig")
	gs.set_setting("reduce_motion", false)
	spr.queue_free()
	await process_frame

# ---------------------------------------------------------------- Regen

func _regen() -> void:
	print("== Regen: Wolke, Pfütze, Tropfen ==")
	var spr := _build("regen")
	await _wait(4)
	var fx := _fx(spr)
	var cloud: AnimatedSprite2D = fx.get("cloud")
	var puddle: AnimatedSprite2D = fx.get("puddle")
	check(cloud.visible and cloud.sprite_frames.get_frame_count("a") == 8, "Wolke: 8 Bilder, sichtbar")
	check(puddle.sprite_frames.get_frame_count("a") == 8, "Pfütze: 8 Bilder")
	# Pfütze nur im Stand
	spr.play("idle")
	await create_timer(0.6).timeout
	check(puddle.modulate.a > 0.95, "Pfütze im Stand sichtbar (%.2f)" % puddle.modulate.a)
	spr.play("run")
	await create_timer(0.8).timeout
	check(puddle.modulate.a < 0.05, "Pfütze beim Laufen weg (%.2f)" % puddle.modulate.a)
	spr.play("jump")
	await create_timer(0.6).timeout
	check(puddle.modulate.a < 0.05, "Pfütze im Sprung weg (%.2f)" % puddle.modulate.a)
	check(cloud.visible, "Wolke bleibt in jeder Bewegung")
	spr.play("idle")
	await create_timer(0.8).timeout
	check(puddle.modulate.a > 0.95, "Pfütze nach der Landung wieder da")
	check(fx.reach.size.x > 0.0 and fx.reach.size.y > 0.0, "Reichweite gesetzt (%s)" % fx.reach)
	# Tropfen: alle 1 bis 2 s
	fx.set("_next_drop", 100.0)
	await create_timer(0.6).timeout      # alte Tropfen sind fertig
	var before := _count_drops(fx)
	fx.set("_next_drop", 0.01)
	var dropped := false
	var t_end := Time.get_ticks_msec() + 1500
	while Time.get_ticks_msec() < t_end:
		await process_frame
		if _count_drops(fx) > before:
			dropped = true
			break
	check(dropped, "ein Tropfen löst sich vom Saum")
	# reduziert
	gs.set_setting("reduce_motion", true)
	await create_timer(0.6).timeout
	var still: Sprite2D = fx.get("cloud_still")
	check(fx.is_reduced() and not cloud.visible and still.visible, "reduziert: Wolke steht still (ohne Regen)")
	check(not cloud.is_playing() and not puddle.is_playing(), "reduziert: Wolke und Pfütze animieren nicht")
	fx.set("_next_drop", 0.0)
	var drops := _count_drops(fx)
	await create_timer(0.5).timeout
	check(_count_drops(fx) == drops, "reduziert: keine Tropfen")
	spr.play("idle")
	await _wait(4)
	check(puddle.modulate.a > 0.95, "reduziert: Pfütze (Bild 0) im Stand")
	spr.play("run")
	await _wait(4)
	check(puddle.modulate.a < 0.05, "reduziert: Pfütze auch hier nur im Stand")
	gs.set_setting("reduce_motion", false)
	spr.queue_free()
	await process_frame

func _count_drops(fx: Node) -> int:
	var n := 0
	for c in fx.get_children():
		if c.name.begins_with("Tropfen"):
			n += 1
	return n
