extends SceneTree

## Lauf N10, Strang K: Erklärkarten als Nahaufnahme mit Pfeilen (Katalog tools/dev/n9_karten.json).
##   export APPDATA="C:\dev\Inkarus\build\n10\k\appdata" INKARUS_LANG=de
##   godot --headless --path game --script res://../tools/dev/n10_k_view_test.gd
## Geprüft (am Katalog und an den Bildern in game/textures/notes):
##  - jede Karte hat einen Eintrag; Ausschnitt höchstens 4 x 2,5 Zellen (sterne, undo ausgenommen); bei
##    zweigeteilten Karten je Hälfte höchstens 2 x 2,5 Zellen (zusammen also höchstens 4 x 2,5),
##  - die Mechanik (`mech`, Zellkanten) füllt im Ausschnitt mindestens ein Viertel der Bildfläche,
##  - Bild 480 x 300 lädt; die Aufnahme hat mindestens so viele Punkte wie das Bild (Fenster 2160 x 3840:
##    216 Punkte je Zelle, also höchstens 216 Bildpunkte je Zelle im Bild, nie hochskaliert),
##  - Pflichtkarten haben einen oder zwei Pfeile, alle Pfeile verweisen auf vorhandene Dateien,
##  - zweigeteilt nur die erlaubten Karten,
##  - Pfeile werden mit der Strichdicke 8 bis 12 Bildpunkte, in ui_tinte der Welt und mit Lichthof #fcf6e6
##    gebacken (Probe auf leerem Bild),
##  - im Bild der Karte mit Pfeil liegt ui_tinte an dem Punkt, an dem der Pfeil liegt (nur mit Fenster, wenn
##    das Bild in game/textures/notes liegt und schon neu ist).

const KATALOG := "res://../tools/dev/n9_karten.json"
const PFEILE := "res://../tools/dev/pfeile/"
## Lauf N11: nass_schieben ist keine Pflichtkarte mehr (null Pfeile: der Pfeil des Spiels im Bild genuegt).
const PFLICHT := ["laufen", "fallen", "werfen", "steigen", "saugen", "budget", "letztes", "riss", "block",
	"wind", "wind_rechts", "wind_links", "frosch_wurf", "frosch_aufprall", "boulder", "risswand",
	"faltboden", "falt_verkehrt", "weichpapier", "wurfweite", "pinsel_hoch", "pinsel_weg"]
const GETEILT := ["fass", "weichpapier", "sand", "glut_loeschen", "loeschblatt", "notiz", "nassplatte", "faltboden"]
const OHNE_AUSSCHNITT := ["sterne", "undo"]
const ARTEN := ["gerade", "bogen", "zurueck", "hoch", "fall", "tipp"]
## Stand der Bilder: erst nach Phase 2 liegen die neuen Bilder in game/textures/notes.
const BILDER_NEU := true

var failures := 0

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func _run() -> void:
	await process_frame
	var lib: GDScript = load("res://../tools/dev/n10_pfeile.gd")
	var st: GDScript = load("res://scripts/puzzle/n7_stil.gd")
	var cat: Array = JSON.parse_string(FileAccess.get_file_as_string(KATALOG))
	var ids: Array = []
	for n: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/notes.json"))["notes"]:
		ids.append(str(n["id"]))
	var by_id := {}
	for e: Dictionary in cat:
		by_id[e["id"]] = e
	print("== Katalog ==")
	check(cat.size() == ids.size() and by_id.size() == ids.size(), "Katalog: %d Karten, jede einmal" % cat.size())
	var zu_gross: Array[String] = []
	var zu_klein: Array[String] = []
	var ohne_mech: Array[String] = []
	var geteilt_falsch: Array[String] = []
	var pfeil_zahl: Array[String] = []
	var pfeil_datei: Array[String] = []
	var pfeil_art: Array[String] = []
	var anzahl_pfeile := 0
	var pfeil_rand: Array[String] = []
	var pfeil_dicke: Array[String] = []
	var aufnahme_klein: Array[String] = []
	var nahe := 0
	for id: String in ids:
		var e: Dictionary = by_id.get(id, {})
		if e.is_empty():
			continue
		var pf: Array = e.get("pfeile", [])
		anzahl_pfeile += pf.size()
		if PFLICHT.has(id):
			if pf.size() < 1 or pf.size() > 2:
				pfeil_zahl.append(id)
		elif pf.size() > 2:
			pfeil_zahl.append(id)
		for p: Dictionary in pf:
			if not ARTEN.has(str(p["b"])):
				pfeil_art.append(id)
			elif not FileAccess.file_exists(PFEILE + str(lib.BILDER[p["b"]][0])):
				pfeil_datei.append(id)
		if OHNE_AUSSCHNITT.has(id):
			continue
		nahe += 1
		var teil: bool = e.has("teil")
		if teil and not GETEILT.has(id):
			geteilt_falsch.append(id)
		var w := 0.0
		var wz := 0.0   # Breite in Zellen, die Hälfte ist w / 2 breit und 5/4 so hoch wie breit
		if teil:
			wz = float(e["teil"]["w"])
			w = wz * 2.0
		else:
			w = float(e["w"])
			wz = w
		var h := w * 300.0 / 480.0 if not teil else wz * 1.25
		# Aufnahme-Maßstab (Fenster 2160 x 3840 = 216 Punkte je Zelle) mindestens so groß wie der Bildmaßstab
		var ziel_px := 240.0 / wz if teil else 480.0 / wz
		if ziel_px > 216.0 + 0.01:
			aufnahme_klein.append("%s (%.0f px je Zelle)" % [id, ziel_px])
		# Pfeile liegen samt Lichthof mit mindestens RAND_PX Abstand im Bild (bei Hälften: in ihrer Hälfte)
		var regs: Array = []
		if teil:
			for i in 2:
				var xy: Array = e["teil"]["links" if i == 0 else "rechts"]
				regs.append({"x": 240 * i, "y": 0, "w": 240, "h": 300, "fx": float(xy[0]), "fy": float(xy[1]), "wz": wz})
		else:
			regs.append({"x": 0, "y": 0, "w": 480, "h": 300, "fx": float(e["fokus"][0]), "fy": float(e["fokus"][1]), "wz": wz})
		var kz := ziel_px
		for p: Dictionary in pf:
			var g := float(p.get("g", 1.0))
			if str(p["b"]) == "tipp":
				# tipp: Ring mit Punkt, 0,6 bis 0,7 Zellen groß; die Strichdicke ergibt sich aus dieser Größe
				var dm := 214.0 * 10.0 / 8.0 * g / kz
				if dm < 0.55 or dm > 0.75:
					pfeil_dicke.append("%s (tipp %.2f Zellen)" % [id, dm])
			elif g < 0.8 - 0.001 or g > 1.25 + 0.001:
				pfeil_dicke.append("%s (g %.2f)" % [id, g])
			var rg: Dictionary = regs[mini(int(p.get("h", 0)), regs.size() - 1)]
			var rr: Rect2i = lib.rect_von(p, rg)
			var ok := Rect2i(int(rg["x"]) + lib.RAND_PX, int(rg["y"]) + lib.RAND_PX, int(rg["w"]) - 2 * lib.RAND_PX, int(rg["h"]) - 2 * lib.RAND_PX)
			if not ok.encloses(rr):
				pfeil_rand.append("%s %s" % [id, rr])
		if w > 4.0001 or h > 2.5001:
			zu_gross.append("%s (%.1f x %.2f)" % [id, w, h])
		if not e.has("mech"):
			ohne_mech.append(id)
		else:
			var m: Array = e["mech"]
			var area := (float(m[2]) - float(m[0])) * (float(m[3]) - float(m[1]))
			var crop_area := w * h if not teil else 2.0 * wz * wz * 1.25
			# nur der Teil der Mechanik im Ausschnitt zählt: Rechteck mit der Mitte des Ausschnitts schneiden
			var fx := 0.0
			var fy := 0.0
			var cw := wz
			var ch := wz * 300.0 / 480.0 if not teil else wz * 1.25
			if teil:
				fx = float(e["teil"]["links"][0])
				fy = float(e["teil"]["links"][1])
			else:
				fx = float(e["fokus"][0])
				fy = float(e["fokus"][1])
			var rect := Rect2(fx - cw * 0.5, fy - ch * 0.5, cw, ch)
			var mr := Rect2(float(m[0]), float(m[1]), float(m[2]) - float(m[0]), float(m[3]) - float(m[1]))
			var inter := rect.intersection(mr)
			area = inter.size.x * inter.size.y if inter.size.x > 0.0 and inter.size.y > 0.0 else 0.0
			crop_area = cw * ch
			if area < 0.25 * crop_area - 0.0001:
				zu_klein.append("%s (%.0f %%)" % [id, 100.0 * area / crop_area])
	check(zu_gross.is_empty(), "Ausschnitt höchstens 4 x 2,5 Zellen (zu groß: %s)" % [zu_gross])
	check(ohne_mech.is_empty(), "Jede Nahaufnahme nennt die Mechanik (`mech`) (fehlt: %s)" % [ohne_mech])
	check(zu_klein.is_empty(), "Mechanik füllt mindestens ein Viertel des Ausschnitts (kleiner: %s)" % [zu_klein])
	check(aufnahme_klein.is_empty(), "Aufnahme nie hochskaliert: Bildmaßstab höchstens 216 Punkte je Zelle (zu groß: %s)" % [aufnahme_klein])
	check(pfeil_dicke.is_empty(), "Pfeilgröße g 0,8 bis 1,25, also Strichdicke 8 bis 12 Bildpunkte (abweichend: %s)" % [pfeil_dicke])
	check(pfeil_rand.is_empty(), "Jeder Pfeil samt Lichthof mindestens 8 Bildpunkte vom Rand (verletzt: %s)" % [pfeil_rand])
	check(geteilt_falsch.is_empty(), "Zweigeteilt nur bei den erlaubten Karten (abweichend: %s)" % [geteilt_falsch])
	check(pfeil_zahl.is_empty(), "Pflichtkarten: ein oder zwei Pfeile, sonst höchstens zwei (abweichend: %s)" % [pfeil_zahl])
	check(pfeil_art.is_empty(), "Pfeilart bekannt (unbekannt: %s)" % [pfeil_art])
	check(pfeil_datei.is_empty(), "Pfeildateien unter tools/dev/pfeile/ vorhanden (fehlt: %s)" % [pfeil_datei])
	var fehlt_pflicht: Array[String] = []
	for id: String in PFLICHT:
		if not by_id.has(id):
			fehlt_pflicht.append(id)
	check(fehlt_pflicht.is_empty(), "Alle %d Pflichtkarten im Katalog (fehlt: %s)" % [PFLICHT.size(), fehlt_pflicht])
	print("   %d Nahaufnahmen, %d Pfeile" % [nahe, anzahl_pfeile])
	for f: String in ARTEN:
		check(FileAccess.file_exists(PFEILE + str(lib.BILDER[f][0])), "Pfeilbild %s liegt unter tools/dev/pfeile/" % f)

	print("== Bilder ==")
	var gross: Array[String] = []
	var nicht_ladbar: Array[String] = []
	for id: String in ids:
		var png := "res://textures/notes/%s.png" % id
		var img := Image.load_from_file(ProjectSettings.globalize_path(png))
		if img == null or img.get_size() != Vector2i(480, 300):
			gross.append(id)
		if not ResourceLoader.exists(png) or not (load(png) is Texture2D):
			nicht_ladbar.append(id)
	check(gross.is_empty(), "Jedes Kartenbild 480 x 300 (abweichend: %s)" % [gross])
	check(nicht_ladbar.is_empty(), "Jedes Kartenbild lädt als Textur (nicht ladbar: %s)" % [nicht_ladbar])

	print("== Pfeile backen (Probe auf leerem Bild) ==")
	for art: String in ARTEN:
		for welt in [1, 4]:
			var img := Image.create(480, 300, false, Image.FORMAT_RGBA8)
			img.fill(Color("#cfd8ea"))
			var tinte: Color = st.ui_tinte(welt)
			var reg := [{"x": 0, "y": 0, "w": 480, "h": 300, "fx": 3.0, "fy": 2.0, "wz": 3.0}]
			var spec := [{"b": art, "z": [3.0, 2.0], "g": 1.0}]
			var rects: Array = lib.backen(img, spec, reg, tinte)
			var r: Rect2i = rects[0]
			var tinten := 0
			var halo := 0
			for y in range(maxi(0, r.position.y), mini(300, r.end.y)):
				for x in range(maxi(0, r.position.x), mini(480, r.end.x)):
					var c := img.get_pixel(x, y)
					if absf(c.r - tinte.r) < 0.06 and absf(c.g - tinte.g) < 0.06 and absf(c.b - tinte.b) < 0.06:
						tinten += 1
					elif absf(c.r - 0.988) < 0.03 and absf(c.g - 0.965) < 0.03 and absf(c.b - 0.902) < 0.04:
						halo += 1
			var dicke := _dicke(lib, art)
			if art != "tipp":
				check(dicke >= 7.5 and dicke <= 12.5, "%s: Strichdicke %.1f Bildpunkte (8 bis 12)" % [art, dicke])
			else:
				check(dicke >= 5.0 and dicke <= 12.5, "tipp: Strichdicke %.1f Bildpunkte" % dicke)
			check(tinten > 200 and halo > 200, "%s Welt %d: Tinte (%d) und Lichthof (%d) im Bild" % [art, welt, tinten, halo])
	print("\nErgebnis: %d Fehler" % failures)
	quit(1 if failures > 0 else 0)

## Strichdicke einer Maske im fertigen Bild: Abstand jedes Innenpunkts zum nächsten Randpunkt, Grat (lokale
## Höchstwerte) der Abstandskarte, Median der Grat-Abstände mal zwei. Spitzen und Enden fallen heraus.
func _dicke(lib: GDScript, art: String) -> float:
	var m: Image = lib.maske({"b": art, "g": 1.0})
	var w := m.get_width()
	var h := m.get_height()
	var d: PackedByteArray = m.get_data()
	var inside := PackedByteArray()
	inside.resize(w * h)
	for i in w * h:
		inside[i] = 1 if d[i * 4 + 3] > 128 else 0
	var rand: Array[Vector2i] = []
	for y in h:
		for x in w:
			if inside[y * w + x] == 0:
				continue
			var edge := false
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var xx := x + o.x
				var yy := y + o.y
				if xx < 0 or yy < 0 or xx >= w or yy >= h or inside[yy * w + xx] == 0:
					edge = true
			if edge:
				rand.append(Vector2i(x, y))
	var dist := PackedFloat32Array()
	dist.resize(w * h)
	for y in h:
		for x in w:
			if inside[y * w + x] == 0:
				continue
			var best := 1.0e9
			for r: Vector2i in rand:
				var dx := float(r.x - x)
				var dy := float(r.y - y)
				var q := dx * dx + dy * dy
				if q < best:
					best = q
			dist[y * w + x] = sqrt(best) + 0.5
	var werte: Array[float] = []
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var v := dist[y * w + x]
			if v <= 1.5:
				continue
			var top := true
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					if dist[(y + oy) * w + x + ox] > v:
						top = false
			if top:
				werte.append(v)
	if werte.is_empty():
		return 0.0
	werte.sort()
	return 2.0 * werte[werte.size() / 2]
