extends "res://../tools/dev/n12_w_base.gd"

## Lauf N12, Strang W: Belegbilder. 9:16, ganze Bildschirme als JPG q88, Phasen als ein Bild (3 x 540 x 960).
##   export APPDATA="C:\dev\Inkarus\build\n12\w\appdata" INKARUS_LANG=de
##   godot --path game --resolution 1080x1920 --script res://../tools/dev/n12_w_shot.gd -- --out=<ABSOLUTER Ordner> [teil ...]
## Teile: exit, wasser, tuer, falt, faecher, schiff, frosch, koi

func _init() -> void:
	_run()

func parts() -> Array:
	var p: Array = []
	for a: String in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			p.append(a)
	return p

func want(name: String) -> bool:
	var p := parts()
	return p.is_empty() or p.has(name)

## Spielt die Lösung bis auf die letzte Aktion, löst die letzte aus und nimmt das Raumwechsel-Bild zu den Zeiten `at` (s).
func exit_phases(rid: String, at: Array, name: String, near := true) -> void:
	await open_in_level(rid)
	var actions: Array = solutions[rid]["actions"]
	for i in actions.size() - 1:
		await act(actions[i])
	scene.hud.hide_notes()
	var a: Array = actions[actions.size() - 1]
	match a[0]:
		"m": scene.act_step(int(a[1]))
		"t": scene.act_throw(cell_of(a[1]))
		"s": scene.act_suck(cell_of(a[1]))
	var guard := 0
	while not scene._transitioning and guard < 600:
		await process_frame
		guard += 1
	# verlangsamt, damit die Aufnahmen auf die Spielzeit fallen
	var k := 0.1
	Engine.time_scale = k
	var t0 := Time.get_ticks_msec()
	var imgs: Array = []
	for t: float in at:
		while float(Time.get_ticks_msec() - t0) / 1000.0 * k < t:
			await process_frame
		imgs.append(await grab())
	Engine.time_scale = 1.0
	strip(imgs, name)
	if near and room().exit_node != null:
		near_strip(imgs, room().exit_node.position + Vector2(CS, CS) * 0.5, 2.6, name + "_nah")

## Aktion `a` auslösen, ohne auf ihr Ende zu warten.
func fire(a: Array) -> void:
	match a[0]:
		"m": scene.act_step(int(a[1]))
		"t": scene.act_throw(cell_of(a[1]))
		"s": scene.act_suck(cell_of(a[1]))
		"c": scene.act_walk([["c", int(a[1])]])
	played.append(a)

## Spielt die Lösung von `rid` Aktion für Aktion; sobald `cond` während einer Aktion gilt, werden die Aufnahmen zu den
## Spielzeiten `at` gemacht (verlangsamt). `focus` gibt die Stelle für die Nahaufnahme (Raumkoordinaten).
func capture_when(rid: String, cond: Callable, at: Array, name: String, focus: Callable, cells := 2.6) -> bool:
	await open_in_level(rid)
	var actions: Array = solutions[rid]["actions"]
	for i in actions.size():
		scene.hud.hide_notes()
		fire(actions[i])
		var guard := 0
		while guard < 400:
			await process_frame
			guard += 1
			if cond.call():
				var k := 0.1
				Engine.time_scale = k
				var t0 := Time.get_ticks_msec()
				var imgs: Array = []
				for t: float in at:
					while float(Time.get_ticks_msec() - t0) / 1000.0 * k < t:
						await process_frame
					imgs.append(await grab())
				Engine.time_scale = 1.0
				strip(imgs, name)
				near_strip(imgs, focus.call(), cells, name + "_nah")
				return true
			if not scene._busy and guard > 40:
				break
		await settle()
	printerr("Bedingung trat nie ein: ", rid, " ", name)
	return false

func cell_pos(c: Vector2i) -> Vector2:
	return room().grid.cell_center(c)

func _run() -> void:
	await process_frame
	prepare_w("n12_w_shot")
	if out == "":
		printerr("--out=<absoluter Pfad> fehlt")
		quit(1)
		return
	if want("exit"):
		for e: Array in [["w01_01_01", "welt1_notizbuch"], ["w02_01_01", "welt2_wueste"], ["w03_01_01", "welt3_origami"],
				["w04_01_01", "welt4_regen"], ["w05_01_01", "welt5_tusche"]]:
			await exit_phases(e[0], [0.08, 0.22, 0.38], "a4_raum_verlassen_" + e[1])
	if want("tuer"):
		# Welt 1 (Blatt schiebt sich in die Wand), Welt 3 (faltet sich)
		for e: Array in [["w01_04_01", "welt1"], ["w03_02_01", "welt3"]]:
			var dc := {"c": Vector2i(-1, -1)}
			await capture_when(e[0], func() -> bool:
				for c: Vector2i in room()._doors:
					if room().door_at(c).moving():
						dc["c"] = c
						return true
				return false, [0.02, 0.1, 0.28], "a2_tuer_" + e[1], func() -> Vector2: return cell_pos(dc["c"]))
	if want("falt"):
		var fc := {"c": Vector2i(-1, -1)}
		await capture_when("w03_01_01", func() -> bool:
			for c: Vector2i in room()._folds:
				if room().fold_at(c).folding():
					fc["c"] = c
					return true
			return false, [0.03, 0.15, 0.28], "c1_faltboden", func() -> Vector2: return cell_pos(fc["c"]))
	if want("frosch"):
		var gc := {"c": Vector2i(-1, -1)}
		await capture_when("w03_12_04", func() -> bool:
			for c: Vector2i in room()._papers:
				var f = room().paper_at(c)
				if f != null and f.has_method("diving") and f.diving():
					gc["c"] = c
					return true
			return false, [0.05, 0.2, 0.42], "c4_frosch_geht", func() -> Vector2: return cell_pos(gc["c"]) - Vector2(0, CS * 1.0), 4.0)
	if want("wasser"):
		for e: Array in [["w01_07_03", "welt1"], ["w05_07_01", "welt5"], ["w03_12_05", "welt3"]]:
			await open_in_level(e[0])
			await wait(0.8)
			await shot("a3_wasser_steg_" + e[1])
		for e: Array in [["w01_09_02", "welt1"], ["w05_03_01", "welt5"], ["w03_03_01", "welt3"], ["w02_01_02", "welt2"]]:
			await open_in_level(e[0])
			var n := await play_until(e[0], func(st) -> bool: return not st.filled.is_empty())
			await wait(0.6)
			print("Tinte ", e[0], " nach Aktion ", n)
			if n >= 0:
				var img := await shot("a3_wasser_tinte_" + e[1] + "_" + e[0])
	if want("koi"):
		await open_in_level("w05_06_01")
		await wait(0.3)
		var imgs: Array = []
		Engine.time_scale = 0.1
		var t0 := Time.get_ticks_msec()
		for k in 8:
			var tt := float(k) * 0.12
			while float(Time.get_ticks_msec() - t0) / 1000.0 * 0.1 < tt:
				await process_frame
			imgs.append(await grab())
		Engine.time_scale = 1.0
		strip(imgs.slice(0, 3), "d3_koi")
		var kc: Vector2i = room().koi_nodes()[0].cell
		near_strip(imgs, cell_pos(kc), 1.8, "d3_koi_nah")
	if want("fan"):
		await open_in_level("w03_09_01")
		await wait(0.5)
		var imgs: Array = []
		var t0 := Time.get_ticks_msec()
		for t: float in [0.0, 0.3, 0.6]:
			while float(Time.get_ticks_msec() - t0) / 1000.0 < t:
				await process_frame
			imgs.append(await grab())
		strip(imgs, "c2_faecher")
		near_strip(imgs, room().fan.position, 3.4, "c2_faecher_nah")
	if want("schiff"):
		await open_in_level("w03_10_02")
		await wait(0.8)
		var img := await shot("c3_schiffchen_ohne_pflaster")
		for c: Vector2i in room()._ship_nodes:
			near_strip([img], cell_pos(c), 2.6, "c3_schiffchen_nah")
			break
	quit()
