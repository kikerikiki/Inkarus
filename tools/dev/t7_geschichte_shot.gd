extends SceneTree

## Lauf T7, Strang G: Belege und Messungen für die Geschichte (kein Test).
## Braucht ein Fenster (nicht --headless) und `--fixed-fps` NICHT.
##   export APPDATA="C:\dev\Inkarus\build\t7\g\appdata"
##   godot --path game --script res://../tools/dev/t7_geschichte_shot.gd -- <modus> [ausgabe]
## Modi:
##   sheets   Kontaktbogen je Folge, drei Seitenverhältnisse  -> docs/screenshots/t7/a1/
##   fade     Bilder einer Überblendung (für das GIF)          -> <ausgabe>/fade/
##   loop     Messung des Schleifenpunkts + Bilder fürs GIF    -> <ausgabe>/loop/ + loop.txt
##   mess     Dekodierzeit, Speicher, Ladezeit                 -> <ausgabe>/mess.txt
##   galerie  Reiter Geschichte mit Galerie                    -> a1/galerie.png
##   fetzen   alle 30 Fetzen, so wie im Reiter                 -> a2/
##   skins    Skin-Auswahl oben und unten gescrollt            -> e/
##   alles    sheets, galerie, fetzen, skins

const ASPECTS := {"9-16": Vector2i(450, 800), "9-22": Vector2i(360, 880), "3-4": Vector2i(600, 800)}
const FOLGEN := ["intro", "welt1", "welt2", "welt3", "welt4", "finale"]

var SEQ: GDScript
var SA: GDScript
var story: GDScript
var gs: Node
var out := ""
var shots := ""

func _init() -> void:
	_run()

func now() -> float:
	return Time.get_ticks_msec() / 1000.0

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func until(cond: Callable, limit: float) -> bool:
	var t0 := now()
	while now() - t0 < limit:
		if cond.call():
			return true
		await process_frame
	return cond.call()

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "user://t7_shot.save"
	gs.progress = {}
	gs.notes = {}
	gs.skins_shown = {}
	gs.settings["reduce_motion"] = false
	SEQ = load("res://scripts/ui/story_sequence.gd")
	SA = load("res://scripts/ui/safe_area.gd")
	story = load("res://scripts/universally/story.gd")
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "alles"
	shots = ProjectSettings.globalize_path("res://../docs/screenshots/t7")
	out = args[1] if args.size() > 1 else ProjectSettings.globalize_path("res://../build/t7_g")
	for d in [shots + "/a1", shots + "/a2", shots + "/e", out]:
		DirAccess.make_dir_recursive_absolute(d)
	print("Modus ", mode, " -> ", out)
	match mode:
		"sheets": await _sheets(args[2] if args.size() > 2 else "")
		"fade": await _fade()
		"loop": await _loop()
		"mess": await _mess()
		"prepare": await _prepare()
		"galerie": await _galerie()
		"fetzen": await _fetzen()
		"skins": await _skins()
		"reveal": await _reveal()
		"alles":
			await _galerie()
			await _fetzen()
			await _skins()
			await _reveal()
			await _sheets("")
	gs.wipe()
	print("fertig")
	quit()

func shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)

func new_host() -> Control:
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	return host

# ---------------------------------------------------------------- Kontaktbögen

func _sheets(only: String) -> void:
	for folge: String in FOLGEN:
		if only != "" and folge != only:
			continue
		var rows: Array = []   # je Seitenverhältnis zwei Zeilen: bald nach dem Start, später
		for key: String in ASPECTS:
			root.size = ASPECTS[key]
			await process_frame
			var host := new_host()
			var seq = SEQ.play(host, folge)
			var early: Array = []
			var late: Array = []
			var n: int = story.frame_count(folge)
			for i in n:
				await until(func() -> bool: return seq.index == i and not seq._busy, 8.0)
				await until(func() -> bool: return seq._clock - seq._shown_at >= 1.3, 4.0)
				await RenderingServer.frame_post_draw
				early.append(root.get_texture().get_image())
				await wait(3.2)
				await RenderingServer.frame_post_draw
				late.append(root.get_texture().get_image())
				if i < n - 1:
					# Einmal-Video: der erste Tipp springt ans Ende, der zweite blättert.
					var cur = seq.current_slot()
					if cur.can_jump():
						seq.tap_screen()
						await wait(0.5)
						seq._last_tap = -100.0
					seq.tap_screen()
			rows.append(early)
			rows.append(late)
			(seq.find_child("Skip", true, false) as Button).pressed.emit()
			await wait(0.7)
			host.queue_free()
			await process_frame
		_compose_sheet(folge, rows)
	root.size = Vector2i(360, 640)

## Je Seitenverhältnis zwei Zeilen (1,3 s nach dem Start des Bildes / 4,5 s), Höhe 330.
func _compose_sheet(folge: String, rows: Array) -> void:
	var th := 330
	var gap := 8
	var widths: Array = []
	var total_w := 0
	var n: int = (rows[0] as Array).size()
	var heights := 0
	for r: Array in rows:
		var w := 0
		for img: Image in r:
			w += int(round(float(img.get_width()) * th / img.get_height())) + gap
		widths.append(w)
		total_w = maxi(total_w, w)
		heights += th + gap
	var sheet := Image.create(total_w, heights, false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.93, 0.92, 0.9))
	var y := 0
	for r: Array in rows:
		var x := 0
		for img: Image in r:
			var im := img.duplicate() as Image
			im.convert(Image.FORMAT_RGB8)
			var tw := int(round(float(im.get_width()) * th / im.get_height()))
			im.resize(tw, th, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(im, Rect2i(0, 0, tw, th), Vector2i(x, y))
			x += tw + gap
		y += th + gap
	var path := "%s/a1/kontakt_%s.png" % [shots, folge]
	sheet.save_png(path)
	print("Kontaktbogen ", path, " ", sheet.get_size(), " (Zeilen: 9:16 früh/spät, 9:22 früh/spät, 3:4 früh/spät)")

# ---------------------------------------------------------------- Überblendung (GIF)

func _fade() -> void:
	root.size = Vector2i(270, 480)
	await process_frame
	var dir := out + "/fade"
	DirAccess.make_dir_recursive_absolute(dir)
	var host := new_host()
	var seq = SEQ.play(host, "welt2")
	await until(func() -> bool: return seq.index == 0 and not seq._busy, 8.0)
	await wait(1.5)
	await until(func() -> bool: return seq._clock - seq._shown_at >= 1.1, 4.0)
	var t0 := now()
	seq.tap_screen()
	var n := 0
	var lums: Array = []
	while now() - t0 < 1.1:
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png("%s/%04d.png" % [dir, n])
		lums.append(_luma(img))
		n += 1
	print("Überblendung: %d Bilder in %.2f s; Helligkeit min %.3f max %.3f" % [n, now() - t0, lums.min(), lums.max()])
	var f := FileAccess.open(out + "/fade.txt", FileAccess.WRITE)
	f.store_string("bilder %d\nhelligkeit %s\n" % [n, str(lums)])
	(seq.find_child("Skip", true, false) as Button).pressed.emit()
	await wait(0.7)
	host.queue_free()

func _luma(img: Image) -> float:
	var small := img.duplicate() as Image
	small.resize(27, 48, Image.INTERPOLATE_BILINEAR)
	var s := 0.0
	for y in 48:
		for x in 27:
			var c := small.get_pixel(x, y)
			s += 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
	return s / (27.0 * 48.0)

func _hash(img: Image) -> int:
	# grobe, aber verlässliche Prüfsumme: 40×70 Stützpunkte
	var h := 7
	var w := img.get_width()
	var ht := img.get_height()
	for y in range(0, ht, maxi(ht / 70, 1)):
		for x in range(0, w, maxi(w / 40, 1)):
			var c := img.get_pixel(x, y)
			h = (h * 31 + int(c.r * 255.0) * 3 + int(c.g * 255.0) * 5 + int(c.b * 255.0) * 7) & 0x7fffffff
	return h

func _diff(a: Image, b: Image) -> float:
	var s := 0.0
	var cnt := 0
	for y in range(0, a.get_height(), maxi(a.get_height() / 80, 1)):
		for x in range(0, a.get_width(), maxi(a.get_width() / 45, 1)):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			s += absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)
			cnt += 3
	return s / float(cnt)

# ---------------------------------------------------------------- Schleifenpunkt

## Misst am Videobild selbst (Textur des Players, jedes Bild des Spiels) und am
## Bildschirm um den Schleifenpunkt: Lücke zwischen zwei neuen Videobildern, Leer-
## oder Schwarzbild, Sprung im Inhalt.
func _loop() -> void:
	root.size = Vector2i(270, 480)
	await process_frame
	var report := FileAccess.open(out + "/loop.txt", FileAccess.WRITE)
	for pair: Array in [["intro", 4], ["welt3", 2], ["welt2", 1]]:
		var folge: String = pair[0]
		var nr: int = pair[1]
		var host := new_host()
		var seq = SEQ.play(host, folge)
		await until(func() -> bool: return seq.index == 0 and not seq._busy, 8.0)
		# zu Bild nr weiterblättern
		for k in nr - 1:
			await until(func() -> bool: return seq._clock - seq._shown_at >= 1.1, 4.0)
			var cur = seq.current_slot()
			if cur.can_jump():
				seq.tap_screen()
				await wait(0.5)
				seq._last_tap = -100.0
			seq.tap_screen()
			await until(func() -> bool: return seq.index == k + 1 and not seq._busy, 8.0)
		var slot = seq.current_slot()
		var player: VideoStreamPlayer = slot._player
		var length := player.get_stream_length()
		print("%s %d: Länge %.2f s" % [folge, nr, length])
		# Drei Durchläufe aufzeichnen: pro Spielbild Position, Prüfsumme der Textur, Helligkeit
		var rec: Array = []    # [t, pos, hash, luma]
		var t_start := now()
		var last_pos := 0.0
		var wraps: Array = []
		var screen_dir := "%s/loop_%s_%d" % [out, folge, nr]
		DirAccess.make_dir_recursive_absolute(screen_dir)
		var shot_n := 0
		var prev_img: Image = null
		var seam_diffs: Array = []
		var prev_hash := 0
		var gaps: Array = []        # Zeit zwischen zwei verschiedenen Videobildern (ms)
		var last_change := now()
		var wrap_at := -1.0
		var seam_pending := false
		while now() - t_start < length * 2.0 + 1.5:
			await process_frame
			var pos: float = player.stream_position
			var tex := player.get_video_texture()
			if tex == null:
				continue
			var img := tex.get_image()
			var h := _hash(img)
			var lu := _luma(img)
			var tnow := now()
			if pos < last_pos - 0.5:
				wraps.append(tnow - t_start)
				wrap_at = tnow
				seam_pending = true
			if h != prev_hash:
				gaps.append([tnow - last_change, tnow - wrap_at < 0.2 and wrap_at > 0.0])
				if prev_img != null:
					seam_diffs.append([_diff(prev_img, img), seam_pending])
				seam_pending = false
				last_change = tnow
				prev_hash = h
				prev_img = img
			rec.append([tnow - t_start, pos, h, lu])
			last_pos = pos
			# Bilder des Bildschirms rund um den Schleifenpunkt fürs GIF
			if wrap_at > 0.0 and tnow - wrap_at < 0.7 or (not wraps.is_empty() and false):
				pass
		# Auswertung
		var blank := 0
		var min_lu := 1.0
		for r: Array in rec:
			min_lu = minf(min_lu, r[3])
			if r[3] < 0.01:
				blank += 1
		var gap_normal: Array = []
		var gap_seam: Array = []
		for g: Array in gaps:
			(gap_seam if g[1] else gap_normal).append(g[0] * 1000.0)
		var nm: float = gap_normal.max() if not gap_normal.is_empty() else 0.0
		var avg := 0.0
		for g in gap_normal:
			avg += g
		avg /= maxf(gap_normal.size(), 1)
		var normal_d: Array = []
		var seam_d: Array = []
		for sd: Array in seam_diffs:
			(seam_d if sd[1] else normal_d).append(sd[0])
		var nd_avg := 0.0
		for v in normal_d:
			nd_avg += v
		nd_avg /= maxf(normal_d.size(), 1)
		var line := "%s %d: Länge %.2f s, %d Schleifenpunkte bei %s s; Spielbilder %d; Videobild-Abstand Mittel %.1f ms, größter außerhalb der Naht %.1f ms, an der Naht %s ms; Leerbilder (Helligkeit<0,01): %d, kleinste Helligkeit %.3f; Inhaltssprung Nachbarbild Mittel %.4f, an der Naht %s" % [
			folge, nr, length, wraps.size(), str(wraps.map(func(w): return snappedf(w, 0.01))), rec.size(), avg, nm, str(gap_seam.map(func(g): return snappedf(g, 0.1))), blank, min_lu, nd_avg, str(seam_d.map(func(v): return snappedf(v, 0.0001)))]
		print(line)
		report.store_line(line)
		(seq.find_child("Skip", true, false) as Button).pressed.emit()
		await wait(0.7)
		host.queue_free()
		await process_frame
	# Bilder des Bildschirms um die Naht von intro 4 fürs GIF
	await _loop_gif()

func _loop_gif() -> void:
	var dir := out + "/loop"
	DirAccess.make_dir_recursive_absolute(dir)
	var host := new_host()
	var seq = SEQ.play(host, "intro")
	await until(func() -> bool: return seq.index == 0 and not seq._busy, 8.0)
	for k in 3:
		await until(func() -> bool: return seq._clock - seq._shown_at >= 1.1, 4.0)
		var cur = seq.current_slot()
		if cur.can_jump():
			seq.tap_screen()
			await wait(0.5)
			seq._last_tap = -100.0
		seq.tap_screen()
		await until(func() -> bool: return seq.index == k + 1 and not seq._busy, 8.0)
	var player: VideoStreamPlayer = seq.current_slot()._player
	var n := 0
	var last_pos := 0.0
	var wrapped := false
	var t_wrap := 0.0
	var started := false
	while true:
		await process_frame
		var pos: float = player.stream_position
		if not started and pos > 7.1:
			started = true
		if started:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%04d.png" % [dir, n])
			n += 1
		if pos < last_pos - 0.5 and not wrapped:
			wrapped = true
			t_wrap = now()
		last_pos = pos
		if wrapped and now() - t_wrap > 0.8:
			break
		if n > 400:
			break
	print("Schleifenpunkt: %d Bilder aufgezeichnet" % n)
	(seq.find_child("Skip", true, false) as Button).pressed.emit()
	await wait(0.7)
	host.queue_free()

# ---------------------------------------------------------------- Messung

func ps(cmd: String) -> String:
	var o: Array = []
	OS.execute("powershell", ["-NoProfile", "-Command", cmd], o)
	return "".join(o).strip_edges()

func proc() -> Dictionary:
	var s := ps("$p=Get-Process -Id %d; '{0} {1} {2}' -f $p.CPU, $p.WorkingSet64, $p.PrivateMemorySize64" % OS.get_process_id()).split(" ")
	return {"cpu": float(s[0].replace(",", ".")), "ws": float(s[1]) / 1048576.0, "priv": float(s[2]) / 1048576.0}

func load_info() -> String:
	var s := ps("$c=(Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average; $m=(Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1024; $g=(Get-Process | Where-Object {$_.ProcessName -like 'Godot*'}).Count; '{0}% CPU gesamt, {1:N0} MB frei, {2} Godot-Prozesse' -f $c,$m,$g")
	return s

func _mess() -> void:
	root.size = Vector2i(360, 640)
	await process_frame
	var f := FileAccess.open(out + "/mess.txt", FileAccess.WRITE)
	f.store_line("Messung %s, %s, Prozessor/Last unten je Lauf" % [Time.get_datetime_string_from_system(), OS.get_name()])
	f.store_line("Gerät: %s, %d Kerne, %s" % [RenderingServer.get_video_adapter_name(), OS.get_processor_count(), OS.get_processor_name()])
	f.store_line("Lauf | Fall | CPU-s je Videosekunde (Prozess, mehrere Kerne) | Frame-Zeit Mittel/p99/max ms | Hauptthread-Zeit Median/max ms | Arbeitsspeicher Δ MB (WS) | Textur-MB | Ladezeit bis erstes Bild ms | Last")
	var cases := [
		["Ruhe (Standbild, kein Video)", "", 0],
		["1 Video intro/04 (1,5 MB)", "intro", 4],
		["1 Video welt3/02 (5,8 MB, größtes)", "welt3", 2],
		["1 Video welt1/03 (3,2 MB)", "welt1", 3],
		["2 Player (Überblendung dauert an) welt3/02 + welt2/01", "welt3|welt2", 2],
	]
	for rep in 3:
		for c: Array in cases:
			var res := await _run_case(c)
			f.store_line("%d | %s | %s" % [rep + 1, c[0], res])
			print("%d | %s | %s" % [rep + 1, c[0], res])
	f.close()

func _run_case(c: Array) -> String:
	var folge: String = c[1]
	var host := new_host()
	var frame_ms: Array = []
	var proc_ms: Array = []
	var p0 := proc()
	var load_before := load_info()
	var t_load := 0.0
	var players: Array = []
	var video_s := 8.0
	if folge == "":
		var rect := ColorRect.new()
		rect.color = Color(0.5, 0.5, 0.5)
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		host.add_child(rect)
	elif "|" in folge:
		var names := folge.split("|")
		for k in names.size():
			var nr := 2 if k == 0 else 1
			var pl := VideoStreamPlayer.new()
			var t1 := now()
			pl.stream = load("res://textures/geschichte/%s/%02d.ogv" % [names[k], nr])
			pl.expand = true
			pl.loop = true
			pl.size = Vector2(360, 640) * 2.0
			pl.scale = Vector2(0.5, 0.5)
			host.add_child(pl)
			pl.play()
			players.append(pl)
			if k == 0:
				t_load = (await _first_frame(pl, t1))
	else:
		var pl := VideoStreamPlayer.new()
		var t1 := now()
		pl.stream = load("res://textures/geschichte/%s/%02d.ogv" % [folge, int(c[2])])
		pl.expand = true
		pl.loop = true
		pl.size = Vector2(720, 1280)
		host.add_child(pl)
		pl.play()
		players.append(pl)
		t_load = (await _first_frame(pl, t1))
	var m0 := proc()
	var tex_mem0 := float(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / 1048576.0
	var t_start := now()
	var last := now()
	var skip_frames := 10   # das erste Bild enthält noch den Messaufruf (PowerShell)
	while now() - t_start < video_s:
		await process_frame
		var tn := now()
		if skip_frames > 0:
			skip_frames -= 1
			last = tn
			continue
		frame_ms.append((tn - last) * 1000.0)
		last = tn
		proc_ms.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	var m1 := proc()
	var el := now() - t_start
	var tex_mem := float(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / 1048576.0
	frame_ms.sort()
	var fm := 0.0
	for v in frame_ms:
		fm += v
	fm /= frame_ms.size()
	var pmax_at := 0
	for pi in proc_ms.size():
		if proc_ms[pi] > proc_ms[pmax_at]:
			pmax_at = pi
	var wall_max := 0.0
	for v in frame_ms:
		wall_max = maxf(wall_max, v)
	proc_ms.sort()
	var pm: float = proc_ms[proc_ms.size() / 2]   # Median
	var pmax: float = proc_ms[proc_ms.size() - 1]
	var res := "%.2f | %.1f/%.1f/%.1f | %.2f/%.2f (Höchstwert bei Bild %d von %d) | %+.0f (WS %.0f) | %.0f | %.0f | %s" % [
		(m1["cpu"] - m0["cpu"]) / el, fm, frame_ms[int(frame_ms.size() * 0.99)], frame_ms[frame_ms.size() - 1], pm, pmax, pmax_at, proc_ms.size(),
		m1["ws"] - p0["ws"], m1["ws"], tex_mem, t_load * 1000.0, load_info()]
	for pl: VideoStreamPlayer in players:
		pl.stop()
	host.queue_free()
	await wait(0.5)
	return res

func _first_frame(pl: VideoStreamPlayer, t1: float) -> float:
	while true:
		await process_frame
		var tex := pl.get_video_texture()
		if tex != null and tex.get_width() > 0:
			return now() - t1
		if now() - t1 > 5.0:
			return 5.0
	return 0.0

# ---------------------------------------------------------------- Galerie, Fetzen, Skins

## Wie lange blockiert prepare() des nächsten Bildes den Hauptthread? Alle 20 Bilder,
## je 3 Durchläufe; die Folge läuft durch (Tipps), das nächste Bild wird 0,6 s nach
## dem aktuellen vorbereitet.
func _prepare() -> void:
	root.size = Vector2i(360, 640)
	await process_frame
	var per: Dictionary = {}
	var worst_frame := 0.0
	for rep in 3:
		SEQ.prepare_log.clear()
		for folge: String in FOLGEN:
			var host := new_host()
			var seq = SEQ.play(host, folge)
			var n: int = story.frame_count(folge)
			var last := now()
			for i in n:
				await until(func() -> bool: return seq.index == i and not seq._busy, 10.0)
				# 1,8 s zuschauen und dabei die größte Lücke zwischen zwei Bildern messen
				var t0 := now()
				last = now()
				while now() - t0 < 2.0:
					await process_frame
					var tn := now()
					worst_frame = maxf(worst_frame, (tn - last) * 1000.0)
					last = tn
				if i < n - 1:
					var cur = seq.current_slot()
					if cur.can_jump():
						seq.tap_screen()
						await wait(0.5)
						seq._last_tap = -100.0
					seq.tap_screen()
			(seq.find_child("Skip", true, false) as Button).pressed.emit()
			await wait(0.7)
			host.queue_free()
			await process_frame
		for e: Array in SEQ.prepare_log:
			var k := "%s/%02d" % [e[0], e[1]]
			if not per.has(k):
				per[k] = []
			per[k].append(e[2])
	var f := FileAccess.open(out + "/prepare.txt", FileAccess.WRITE)
	var all: Array = []
	f.store_line("Bild | prepare() ms je Lauf | Median")
	for k: String in per:
		var a: Array = per[k]
		a.sort()
		all.append_array(a)
		f.store_line("%s | %s | %.1f" % [k, ", ".join(a.map(func(v: float) -> String: return "%.1f" % v)), a[a.size() / 2]])
	all.sort()
	f.store_line("alle Bilder: Median %.1f ms, schlechtester %.1f ms (n=%d); größte Lücke zwischen zwei Bildern beim Zuschauen %.1f ms" % [all[all.size() / 2], all[all.size() - 1], all.size(), worst_frame])
	f.close()
	print(FileAccess.get_file_as_string(out + "/prepare.txt"))

func _galerie() -> void:
	root.size = Vector2i(360, 640)
	await process_frame
	root.size = Vector2i(450, 800)
	gs.notes = {}
	for s: String in FOLGEN:
		story.mark_seen(s)
	var host := new_host()
	var panel: Control = (load("res://scripts/ui/notes_panel.gd") as GDScript).new()
	panel.tab = "geschichte"
	host.add_child(panel)
	await wait(0.6)
	var scroll: ScrollContainer = panel.find_child("Scroll", true, false)
	var box: Control = panel.find_child("Story", true, false)
	await _scroll_to(scroll, box, "Seq_intro")
	await shot(shots + "/a1/galerie_oben.png")
	await _scroll_to(scroll, box, "Seq_finale")
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await wait(0.3)
	await shot(shots + "/a1/galerie_unten.png")
	host.queue_free()
	await process_frame

func _scroll_to(scroll: ScrollContainer, box: Control, node_name: String) -> void:
	var n: Control = box.find_child(node_name, true, false)
	if n != null:
		scroll.scroll_vertical = int(n.position.y) - 10
	await wait(0.3)

func _fetzen() -> void:
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	for w in range(1, catalog.WORLD_COUNT + 1):
		for id: String in catalog.ids_for_world(w):
			gs.complete_level(id, false, true)
	for key: String in ASPECTS:
		root.size = ASPECTS[key]
		await process_frame
		var host := new_host()
		var panel: Control = (load("res://scripts/ui/notes_panel.gd") as GDScript).new()
		panel.tab = "geschichte"
		host.add_child(panel)
		await wait(0.6)
		var scroll: ScrollContainer = panel.find_child("Scroll", true, false)
		var box: Control = panel.find_child("Story", true, false)
		# Eine Seite je Welt, soweit sie auf den Bildschirm passen; die Bögen folgen untereinander.
		var k := 0
		for w in range(1, 6):
			var page: Control = box.find_child("Page%d" % w, true, false)
			scroll.scroll_vertical = int(page.position.y) - 6
			await wait(0.25)
			await shot("%s/a2/fetzen_%s_welt%d.png" % [shots, key, w])
			k += 1
		host.queue_free()
		await process_frame
	# Ein Bogen mit allen 30 Fetzen: der Reiter in voller Höhe (Fenster hoch genug)
	root.size = Vector2i(450, 3000)
	await process_frame
	var host2 := new_host()
	var panel2: Control = (load("res://scripts/ui/notes_panel.gd") as GDScript).new()
	panel2.tab = "geschichte"
	host2.add_child(panel2)
	await wait(0.8)
	var box2: Control = panel2.find_child("Story", true, false)
	var need: float = box2.get_combined_minimum_size().y + 284 + 176
	print("Reiter braucht ", need, " Bühnen-Einheiten Höhe")
	await shot(shots + "/a2/fetzen_alle_30_hoch.png")
	host2.queue_free()
	root.size = Vector2i(360, 640)

func _skins() -> void:
	var skins: GDScript = load("res://scripts/universally/skins.gd")
	skins.set("all_free", true)
	for key: String in ["9-16", "9-22", "3-4"]:
		root.size = ASPECTS[key]
		change_scene_to_file("res://scenes/ui/skin_select.tscn")
		await wait(1.5)
		var sel: Node = current_scene
		var list: ScrollContainer = sel.list
		var maxv := int(list.get_v_scroll_bar().max_value - list.get_v_scroll_bar().page)
		# so viele Bilder, dass jede Karte mindestens einmal sichtbar ist
		var steps := maxi(2, int(ceil(float(maxv) / (list.size.y * 0.7))) + 1)
		for k in steps:
			list.scroll_vertical = int(float(maxv) * float(k) / float(steps - 1))
			await wait(1.0)
			var nm := "oben" if k == 0 else ("unten" if k == steps - 1 else "mitte" if steps == 3 else "mitte%d" % k)
			await shot("%s/e/skins_%s_%s.png" % [shots, key, nm])
	skins.set("all_free", false)
	root.size = Vector2i(360, 640)

## Skin-Wechsel mit „Neuer Skin: Name“ (Siegbildschirm-Karte) für die langen Namen.
func _reveal() -> void:
	var SR: GDScript = load("res://scripts/ui/skin_reveal.gd")
	var UI: GDScript = load("res://scripts/ui/ui_kit.gd")
	gs.settings["skin"] = "schwarz"
	for key: String in ["9-16", "3-4"]:
		root.size = ASPECTS[key]
		await process_frame
		for id: String in ["origami", "brief", "frosch"]:
			var host := Control.new()
			host.set_anchors_preset(Control.PRESET_FULL_RECT)
			root.add_child(host)
			host.add_child(UI.menu_background())
			var cc := CenterContainer.new()
			cc.set_anchors_preset(Control.PRESET_FULL_RECT)
			host.add_child(cc)
			var rv = SR.new()
			rv.setup([id] as Array[String], "schwarz")
			cc.add_child(rv)
			rv.run(0.2)
			await wait(3.6)
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.save_png("%s/e/wechsel_%s_%s.png" % [shots, key, id])
			print("Wechsel %s %s: %s" % [key, id, rv.name_label.text.replace("\n", " / ")])
			host.queue_free()
			await process_frame
	root.size = Vector2i(360, 640)
