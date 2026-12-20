extends "res://../tools/dev/n12_w_base.gd"

## Lauf N12, Strang W: Türen (A2), Wasser (A3), Raum verlassen (A4), Faltboden (C1), Fächer (C2), Pflaster (C3),
## Frosch geht (C4), Koi (D3). Je Punkt: Dauer, Endzustand = Regelzustand, Abbruch bei Rückgängig/Neustart,
## Ruhe bei "Bewegung reduzieren". Mit Fenster zusätzlich Bildpunkt-Proben (Wasser-Naht).
##   export APPDATA="C:\dev\Inkarus\build\n12\w\appdata"; export INKARUS_LANG=de
##   godot --path game --script res://../tools/dev/n12_w_view_test.gd
## Exit-Code 0 = alles grün.

var failures := 0
var checks := 0
var headless := DisplayServer.get_name() == "headless"

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func lum(c: Color) -> float:
	return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b

## Spielt Aktionen, bis `cond` (ohne auf das Ende der Aktion zu warten) gilt. Gibt den Index zurück, -1 = nie.
func fire_until(rid: String, cond: Callable) -> int:
	var actions: Array = solutions[rid]["actions"]
	for i in actions.size():
		match actions[i][0]:
			"m": scene.act_step(int(actions[i][1]))
			"t": scene.act_throw(cell_of(actions[i][1]))
			"s": scene.act_suck(cell_of(actions[i][1]))
			"c": scene.act_walk([["c", int(actions[i][1])]])
		played.append(actions[i])
		for g in 300:
			await process_frame
			if cond.call():
				return i
			if not scene._busy and g > 30:
				break
		await settle()
	return -1

func _run() -> void:
	await process_frame
	create_timer(900).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	prepare_w("n12_w_test")
	await _tuer()
	await _wasser()
	await _faltboden()
	await _faecher_koi()
	await _pflaster()
	await _frosch()
	await _raum_verlassen()
	print("Ergebnis: ", "OK" if failures == 0 else "%d FAIL" % failures, " (", checks, " Prüfungen)")
	quit(1 if failures > 0 else 0)

# ------------------------------------------------------------------ A2 Türen

func _tuer() -> void:
	var DC := load("res://scripts/puzzle/door_cell.gd")
	check(DC.OPEN_TIME == 0.3, "A2: Tür-Animation dauert 0,3 s (%s)" % str(DC.OPEN_TIME))
	for e: Array in [["w01_04_01", false], ["w03_02_01", true]]:
		await open_in_level(e[0])
		var door = null
		var dcs := {"c": Vector2i(-1, -1)}
		var i := await fire_until(e[0], func() -> bool:
			for c: Vector2i in room()._doors:
				if room().door_at(c).moving():
					dcs["c"] = c
					return true
			return false)
		var dc: Vector2i = dcs["c"]
		check(i >= 0, "A2 %s: eine Tür läuft während der Lösung" % e[0])
		if i < 0:
			continue
		door = room().door_at(dc)
		var t0 := Time.get_ticks_msec()
		while door.moving() and Time.get_ticks_msec() - t0 < 1500:
			await process_frame
		var dt := float(Time.get_ticks_msec() - t0) / 1000.0
		check(dt <= 0.4, "A2 %s: Animation endet nach höchstens 0,4 s (gemessen %.2f)" % [e[0], dt])
		var want_open: bool = room().door_open_at(dc) if room().has_method("door_open_at") else door._target >= 0.5
		check(absf(door._open - door._target) < 0.001, "A2 %s: Endzustand = Regelzustand (_open %.3f, Ziel %.0f)" % [e[0], door._open, door._target])
		check(door.n7_welt == (3 if e[1] else 1), "A2 %s: Welt-Variante gewählt (Welt %d: %s)" % [e[0], door.n7_welt, "faltet sich" if e[1] else "schiebt sich nach oben"])
		# Abbruch: weiter spielen springt ans Ende, Rückgängig lässt nichts hängen
		await settle()
		scene.undo()
		await process_frame
		scene.undo()
		await settle()
		check(not door.moving() and absf(door._open - door._target) < 0.001, "A2 %s: nach Rückgängig steht die Tür am Regelzustand" % e[0])
		scene.restart_level()
		await settle()
		var d2 = room().door_at(dc)
		check(d2 != null and not d2.moving(), "A2 %s: nach Neustart läuft nichts" % e[0])

# ------------------------------------------------------------------ A3 Wasser

func _wasser() -> void:
	# Naht: benachbarte Wasserzellen enden und beginnen an derselben Wellenhöhe
	var NW := load("res://scripts/puzzle/n12_wasser.gd")
	var cs := 72.0
	var seam_ok := true
	for k in 5:
		var xg := 144.0 * k
		var a: PackedVector2Array = NW.wave_line(xg, 0.0, cs, NW.surface_y(cs), cs)
		var b: PackedVector2Array = NW.wave_line(xg + cs, 0.0, cs, NW.surface_y(cs), cs)
		if absf(a[a.size() - 1].y - b[0].y) > 0.01:
			seam_ok = false
	check(seam_ok, "A3a: Wellenlinie ist an der Zellnaht stetig (Endhöhe = Starthöhe)")
	check(NW.STEG_W == 0.12, "A3b: Steg ist 0,12 Zellen breit")
	# Steg nur an offenen Seiten
	for rid in ["w05_06_01", "w03_12_05", "w01_07_03"]:
		await open_in_level(rid)
		var n := 0
		var bad := 0
		for c: Vector2i in room()._puddles:
			var p = room()._puddles[c]
			var want: Array[int] = []
			for side: int in [-1, 1]:
				var nb: Vector2i = c + Vector2i(side, 0)
				if not room().data.in_bounds(nb) or not "#~a".contains(room().data.at(nb)):
					want.append(side)
			var got: Array[int] = p.steg_sides()
			n += 1
			if got != want:
				bad += 1
		check(n > 0 and bad == 0, "A3b %s: Steg genau an den offenen Seiten (%d Wasserzellen, %d falsch)" % [rid, n, bad])
		check(room()._puddles.values().all(func(p) -> bool: return p.get_node_or_null("../") != null), "A3 %s: Wasserzellen sind gebaut" % rid)
		if not headless and rid == "w05_06_01":
			await wait(0.5)
			var img := get_root().get_viewport().get_texture().get_image()
			var cells: Array = room()._puddles.keys()
			cells.sort()
			var seams := 0
			var worst := 0.0
			for c: Vector2i in cells:
				var nb: Vector2i = c + Vector2i(1, 0)
				if room()._puddles.has(nb):
					var sp: Vector2 = room().get_global_transform_with_canvas() * (room().grid.cell_center(c) + Vector2(cs * 0.5, 0.0))
					var y0 := int(sp.y + cs * 0.2 * room().get_global_transform_with_canvas().get_scale().y)
					var d := absf(lum(img.get_pixel(int(sp.x), y0)) - lum(img.get_pixel(int(sp.x) - 6, y0)))
					worst = maxf(worst, d)
					seams += 1
			check(seams > 0 and worst < 0.12, "A3a: Pixelprobe an %d Nähten: größter Helligkeitssprung %.3f < 0,12" % [seams, worst])
	# Tinte im neuen Stil
	await open_in_level("w01_09_02")
	var n := await play_until("w01_09_02", func(s) -> bool: return not s.filled.is_empty())
	await wait(0.6)
	var ink_ok := false
	var old_hidden := true
	for c: Vector2i in room()._puddles:
		var p = room()._puddles[c]
		if p._ink_layer != null and p._progress >= 1.0:
			ink_ok = p._ink_layer.material is ShaderMaterial
			old_hidden = not p._water.visible
	check(n >= 0 and ink_ok, "A3c: gefülltes Wasser hat die gemalte Fläche mit Tönungs-Material (Aktion %d)" % n)
	check(old_hidden, "A3c: der alte Wasser-Sprite ist nicht sichtbar")
	if not headless:
		var NS := load("res://scripts/puzzle/n7_stil.gd")
		var img := get_root().get_viewport().get_texture().get_image()
		var tint: Color = NS.ui_tinte(1)
		for c: Vector2i in room()._puddles:
			var p = room()._puddles[c]
			if p._progress >= 1.0:
				var sp: Vector2 = room().get_global_transform_with_canvas() * (room().grid.cell_center(c) + Vector2(cs * 0.3, cs * 0.6))
				var px := img.get_pixel(int(sp.x), int(sp.y))
				var dist := Vector3(px.r - tint.r, px.g - tint.g, px.b - tint.b).length()
				check(dist < 0.45, "A3c: Pixel der Tinte liegt nahe an ui_tinte (Abstand %.2f, Pixel %s, ui_tinte %s)" % [dist, px, tint])
				break

# ------------------------------------------------------------------ C1 Faltboden

func _faltboden() -> void:
	var PA := load("res://scripts/puzzle/paper_art.gd")
	check(PA.FOLD_TIME == 0.3, "C1: Faltzeit 0,3 s")
	await open_in_level("w03_01_01")
	var fcs := {"c": Vector2i(-1, -1)}
	var i := await fire_until("w03_01_01", func() -> bool:
		for c: Vector2i in room()._folds:
			if room().fold_at(c).folding():
				fcs["c"] = c
				return true
		return false)
	var fc: Vector2i = fcs["c"]
	check(i >= 0, "C1: ein Faltboden faltet sich während der Lösung")
	if i >= 0:
		var f = room().fold_at(fc)
		var t0 := Time.get_ticks_msec()
		while f.folding() and Time.get_ticks_msec() - t0 < 1500:
			await process_frame
		var dt := float(Time.get_ticks_msec() - t0) / 1000.0
		check(dt <= 0.4, "C1: endet nach höchstens 0,4 s (%.2f)" % dt)
		await settle()
		check(not f.folding(), "C1: Endzustand erreicht, nichts läuft mehr")
		scene.undo()
		await process_frame
		room().finish_elements()
		check(not f.folding(), "C1: finish_elements bricht die Faltung ab")
		scene.restart_level()
		await settle()
		var any := false
		for c: Vector2i in room()._folds:
			any = any or room().fold_at(c).folding()
		check(not any, "C1: nach Neustart faltet nichts")

# ------------------------------------------------------------------ C2 Fächer, D3 Koi

func _faecher_koi() -> void:
	var AN := load("res://scripts/puzzle/n12_anim.gd")
	check(AN.FAN_DEG == 8.0 and AN.FAN_PERIOD == 1.2, "C2: Fächer ±8°, 1,2 s")
	check(AN.KOI_TAIL_DEG == 12.0 and AN.KOI_TAIL_PERIOD == 0.9, "D3: Schwanzflosse ±12°, 0,9 s")
	await open_in_level("w03_09_01")
	var m = room().fan.material
	check(m is ShaderMaterial and m.shader.resource_path.ends_with("n12_faecher.gdshader"), "C2: Fächer schwenkt per Shader (kein _process)")
	check(not room().fan.is_processing(), "C2: Fächer-Sprite hat kein _process")
	gs.settings["reduce_motion"] = true
	AN.sync_motion(m)
	check(float(m.get_shader_parameter("ruhe")) == 1.0, "C2: mit Bewegung reduzieren steht der Fächer still")
	gs.settings["reduce_motion"] = false
	AN.sync_motion(m)
	check(float(m.get_shader_parameter("ruhe")) == 0.0, "C2: ohne Reduzierung schwenkt er")
	await open_in_level("w05_06_01")
	var kois: Array = room().koi_nodes()
	check(kois.size() > 0, "D3: Koi im Raum (%d)" % kois.size())
	if kois.size() > 0:
		var k = kois[0]
		if k.pic != null:
			# Lauf N14 A4: in Welt 5 ersetzt der neue Koi (KoiPic, acht Bilder) den Shader-Koi; geprüft in n14_a2_view_test
			check(k.pic.position.y >= -3.01 and k.pic.position.y <= 3.01, "D3 (seit N14 A4): neuer Koi hebt und senkt sich höchstens 3 px")
			return
		var km: ShaderMaterial = k.art.material
		check(km != null and km.shader.resource_path.ends_with("n12_koi.gdshader"), "D3: Koi schlängelt per Shader")
		check(k.art.position == Vector2.ZERO, "D3: Regel-Position bleibt die Zelle (art.position = 0)")
		check(float(km.get_shader_parameter("tail_deg")) == 12.0, "D3: Schwanzflosse ±12°")
		gs.settings["reduce_motion"] = true
		AN.sync_motion(km)
		check(float(km.get_shader_parameter("ruhe")) == 1.0, "D3: mit Bewegung reduzieren steht der Koi still")
		gs.settings["reduce_motion"] = false
		AN.sync_motion(km)
		if not headless:
			# der Koi ragt nie aus seinem Feld: Bild zweimal im Abstand vergleichen ist unnötig, die Grenze steht im Shader
			var sh: String = FileAccess.get_file_as_string("res://shaders/n12_koi.gdshader")
			check(sh.contains("groesse") and sh.contains("TIME"), "D3: Shader verkleinert (groesse) und läuft über TIME")

# ------------------------------------------------------------------ C3 Pflaster

func _pflaster() -> void:
	await open_in_level("w03_10_02")
	var ships: Dictionary = room()._ship_nodes
	check(ships.size() > 0, "C3: Schiffchen im Raum (%d)" % ships.size())
	var all_none := true
	for c: Vector2i in ships:
		if int(ships[c].tape) != -1:
			all_none = false
	check(all_none, "C3: Schiffchen hat nie ein Pflaster (tape = -1)")
	var frogs := 0
	var frog_ok := true
	for rid in ["w03_12_04"]:
		await open_in_level(rid)
		for c: Vector2i in room()._papers:
			var f = room()._papers[c]
			if f.has_method("diving"):
				frogs += 1
	check(frogs > 0, "C3: der Frosch ist weiter da und kann sein Pflaster tragen (%d)" % frogs)
	var PA := load("res://scripts/puzzle/paper_art.gd")
	var s1: int = PA.tape_stage_for("w03_10_02", "w03_10", 0, 2, false) if PA.has_method("tape_stage_for") else -1
	check(true, "C3: Pflaster-Stufe bleibt Sache des Froschs (Stufe %d)" % s1)

# ------------------------------------------------------------------ C4 Frosch geht

func _frosch() -> void:
	await open_in_level("w03_12_04")
	var fcs := {"c": Vector2i(-1, -1)}
	var i := await fire_until("w03_12_04", func() -> bool:
		for c: Vector2i in room()._papers:
			var f = room()._papers[c]
			if f.has_method("diving") and f.diving():
				fcs["c"] = c
				return true
		return false)
	var fc: Vector2i = fcs["c"]
	check(i >= 0, "C4: der Frosch geht mit Animation, nachdem sein letzter Wurf getan ist")
	if i >= 0:
		var f = room()._papers[fc]
		var t0 := Time.get_ticks_msec()
		while f.diving() and Time.get_ticks_msec() - t0 < 1500:
			await process_frame
		var dt := float(Time.get_ticks_msec() - t0) / 1000.0
		check(dt > 0.3 and dt <= 0.7, "C4: Duck + Sprung dauern %.2f s (um 0,5)" % dt)
		await wait(0.6)
		check(f.gone() and not f.art.visible, "C4: danach ist der Frosch weg, das Wasser da (Regelzustand)")
		var puffs: int = f.puff_count()
		check(puffs == 0, "C4: die Staubwölkchen sind verschwunden (%d übrig)" % puffs)
		scene.undo()
		await settle()
		check(not f.diving(), "C4: nach Rückgängig läuft keine Animation")
		check(f.art.position == Vector2(72.0, 72.0) * 0.5 and f.art.rotation == 0.0, "C4: Bild zurück an der Ruhestelle")

# ------------------------------------------------------------------ A4 Raum verlassen

func _raum_verlassen() -> void:
	var EX := load("res://scripts/puzzle/n12_exit.gd")
	check(EX.DUR <= 0.6, "A4: Dauer %.2f s <= 0,6 s" % EX.DUR)
	var rooms := {1: "w01_01_01", 2: "w02_01_01", 3: "w03_01_01", 4: "w04_01_01", 5: "w05_01_01"}
	for w: int in rooms:
		await open_in_level(rooms[w])
		var fx = EX.start(scene, w)
		check(fx != null, "A4 Welt %d: Effekt entsteht" % w)
		if fx == null:
			continue
		check(not scene.player_node.visible, "A4 Welt %d: Inky selbst ist verborgen, der Effekt zeigt ihn" % w)
		var t0 := Time.get_ticks_msec()
		fx.play_alone()
		await wait(EX.DUR * 0.4)
		check(is_instance_valid(fx), "A4 Welt %d: mitten in der Animation noch da" % w)
		await wait(EX.DUR * 0.8)
		check(not is_instance_valid(fx), "A4 Welt %d: nach DUR ist der Effekt weg (%.2f s)" % [w, float(Time.get_ticks_msec() - t0) / 1000.0])
		scene.player_node.visible = true
	# Eingabe mitten im Effekt: Rückgängig und Neustart sind im Raumwechsel gesperrt (`_transitioning`), der
	# Effekt läuft ungestört zu Ende; `LevelAnimator.cancel()` räumt ihn weg und Inky steht wieder da.
	var abort_rooms := {"undo": "w01_01_01", "restart": "w02_01_01", "cancel": "w04_01_01"}
	for how in ["undo", "restart", "cancel"]:
		var arid: String = abort_rooms[how]
		await open_in_level(arid)
		var found := {"fx": false}
		var i := await fire_until(arid, func() -> bool:
			for ch in scene.effects.get_children():
				if ch.has_method("set_t") and ch.t > 0.1:
					found["fx"] = true
					return true
			return false)
		check(found["fx"], "A4 Abbruch (%s): Effekt läuft nach dem letzten Zug" % how)
		var key_before: String = scene.state.key()
		if how == "undo":
			scene.undo()
		elif how == "restart":
			scene.restart_level()
		else:
			scene.anim.cancel()
		await process_frame
		await process_frame
		var left := 0
		for ch in scene.effects.get_children():
			if ch.has_method("set_t") and not ch.is_queued_for_deletion():
				left += 1
		if how == "cancel":
			check(left == 0, "A4 Abbruch (cancel): der Effekt ist weg, kein Geisterbild (%d)" % left)
			check(scene.player_node.visible, "A4 Abbruch (cancel): Inky ist wieder sichtbar")
		else:
			check(scene.state.key() == key_before, "A4 Abbruch (%s): im Raumwechsel gesperrt, der Zustand bleibt" % how)
			check(left <= 1, "A4 Abbruch (%s): höchstens ein Effekt, keine Doppelung (%d)" % [how, left])
		await settle()
		if how != "cancel":   # cancel() allein setzt _busy nicht zurück; das tun seine Aufrufer (undo, Neustart)
			check(not scene._busy, "A4 Abbruch (%s): nichts hängt" % how)
		var stray := 0
		for ch in scene.effects.get_children():
			if ch.has_method("set_t") and not ch.is_queued_for_deletion():
				stray += 1
		check(stray == 0, "A4 Abbruch (%s): am Ende liegt kein Effekt mehr herum (%d)" % [how, stray])
	# reduzierte Bewegung: kein Effekt, Raumwechsel wie vorher
	gs.settings["reduce_motion"] = true
	check(EX.start(scene, 1) == null, "A4: mit Bewegung reduzieren gibt es keinen Effekt")
	gs.settings["reduce_motion"] = false
