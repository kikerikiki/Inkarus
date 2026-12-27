extends SceneTree

## Lauf N17, Strang b: lädt im Paket ALLE Szenen und Ressourcen und prüft die zusammengebauten Pfade.
##   godot --path <leerer Ordner> --fixed-fps 30 --audio-driver Dummy --main-pack <pck> \
##     --script <ABSOLUTER Pfad>/tools/dev/n17_szenen_test.gd -- --out=<Datei.txt>
## Schreibt eine sortierte Liste (vorher und nachher mit diff vergleichen) und daneben <Datei>.masse.txt
## (Pixelmaße, Tonlängen: dürfen sich ändern). Die Quelltexte für die zusammengebauten Pfade liest er aus
## dem Repo, in dem dieses Werkzeug liegt (im Paket sind die Skripte nur binär).
## Ende mit Fehler 1, wenn etwas im Paket nicht lädt. Fehlende Pfade stehen als FEHLT in der Liste.

const RESSOURCEN := ["tscn", "scn", "res", "tres", "gd", "gdshader", "gdshaderinc", "png", "jpg", "jpeg", "webp",
	"svg", "ogg", "wav", "mp3", "ogv", "ttf", "otf", "translation", "theme", "material"]

class Fang extends Logger:
	var meldungen: Array[String] = []
	var mutex := Mutex.new()
	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		mutex.lock()
		meldungen.append("%s %s" % ["WARNUNG" if error_type == ERROR_TYPE_WARNING else "FEHLER",
			rationale if rationale != "" else code])
		mutex.unlock()

var zeilen: Array[String] = []
var masse: Array[String] = []
var dateien: Array[String] = []
var fang := Fang.new()
var kaputt := 0
var fehlt := 0

func _init() -> void:
	_run()

func _sammle(ordner: String) -> void:
	var d := DirAccess.open(ordner)
	if d == null:
		return
	d.include_hidden = true
	for unter in d.get_directories():
		_sammle(ordner.path_join(unter))
	for name in d.get_files():
		var p := ordner.path_join(name)
		dateien.append(p)

func _run() -> void:
	await process_frame
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	# Der eigene Spielstand dieser Prüfung, nie ein echter.
	var gs := root.get_node("GameState")
	gs.save_path = "user://n17_laden.save"
	gs.wipe()
	_sammle("res://")
	OS.add_logger(fang)
	var quellen := {}
	var importiert := {}
	for p in dateien:
		if p.begins_with("res://.godot/"):
			importiert[p] = true
			continue
		var q := p.trim_suffix(".remap").trim_suffix(".import")
		if q.ends_with(".gdc"):
			q = q.trim_suffix("c")
		if q.ends_with(".uid"):
			continue
		quellen[q] = true
	var liste: Array = quellen.keys()
	liste.sort()
	for p: String in liste:
		await _pruefe(p)
	_erwartet()
	_muster(liste)
	OS.remove_logger(fang)
	zeilen.sort()
	masse.sort()
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("\n".join(zeilen) + "\n")
	f.close()
	f = FileAccess.open(out + ".masse.txt", FileAccess.WRITE)
	f.store_string("\n".join(masse) + "\n")
	f.close()
	print("ERGEBNIS %d Dateien (ohne .godot), %d Ressourcen/Dateien laden nicht, %d Pfade fehlen, %d Zeilen in %s" % [
		liste.size(), kaputt, fehlt, zeilen.size(), out])
	quit(1 if kaputt > 0 else 0)

func _melde(art: String, pfad: String, info: String) -> void:
	zeilen.append("%s %s %s" % [art, pfad, info])

func _pruefe(p: String) -> void:
	var ext := p.get_extension().to_lower()
	var vorher := fang.meldungen.size()
	var ok := true
	var art := "Datei"
	if ext in RESSOURCEN:
		var r: Resource = ResourceLoader.load(p)
		ok = r != null
		if ok:
			art = r.get_class()
			if r is PackedScene:
				var n: Node = (r as PackedScene).instantiate()
				ok = n != null
				if ok:
					n.free()
			elif r is Texture2D and not r is PlaceholderTexture2D:
				var t := r as Texture2D
				ok = t.get_width() > 0 and t.get_height() > 0
				masse.append("%s %dx%d" % [p, t.get_width(), t.get_height()])
			elif r is AudioStream:
				var laenge := (r as AudioStream).get_length()
				ok = laenge > 0.0
				masse.append("%s %.3f s" % [p, laenge])
			elif r is VideoStream:
				ok = await _film(r as VideoStream, p)
	elif not FileAccess.file_exists(p):
		art = "nur-Import"   # z. B. texte.csv: im Paket liegt nur, was der Import daraus gemacht hat
	else:
		var inhalt := FileAccess.get_file_as_bytes(p)
		ok = not inhalt.is_empty()
		if ok and ext == "json":
			ok = JSON.parse_string(inhalt.get_string_from_utf8()) != null
	var meldungen := fang.meldungen.slice(vorher)
	if not ok:
		kaputt += 1
		print("FEHLER lädt nicht: ", p, " ", meldungen)
	_melde("DATEI", p, "%s %s" % ["ok" if ok else "LAEDT_NICHT", art])
	for m: String in meldungen:
		_melde("MELDUNG", p, m)
		print("FEHLER Meldung bei ", p, ": ", m)

## Ein Film lädt erst wirklich, wenn ein Bild herauskommt.
func _film(s: VideoStream, p: String) -> bool:
	var pl := VideoStreamPlayer.new()
	pl.stream = s
	root.add_child(pl)
	pl.play()
	var ok := false
	for i in 30:
		await process_frame
		var t := pl.get_video_texture()
		if t != null and t.get_width() > 0 and pl.stream_position > 0.0:
			masse.append("%s %dx%d %.3f s" % [p, t.get_width(), t.get_height(), pl.get_stream_length()])
			ok = true
			break
	pl.free()
	return ok

func _da(p: String) -> bool:
	return ResourceLoader.exists(p) or FileAccess.file_exists(p)

func _soll(wer: String, p: String) -> void:
	if p == "":
		return
	var ok := _da(p)
	if not ok:
		fehlt += 1
	_melde("SOLL", p, "%s (%s)" % ["ok" if ok else "FEHLT", wer])

## Die Pfade, die das Spiel aus Daten zusammensetzt, über seine eigenen Funktionen.
func _erwartet() -> void:
	var Story: GDScript = load("res://scripts/universally/story.gd")
	for seq: String in Story.SEQUENCES:
		for fr: Dictionary in Story.frames(seq):
			for k: String in ["image", "video", "end"]:
				_soll("Bildfolge " + seq, str(fr.get(k, "")))
			var bild := str(fr.get("image", ""))
			if bild != "":
				_soll("Bildfolge Rand", bild.get_basename() + "_rand.png")
				_soll("Bildfolge klein", bild.get_basename() + "_klein.png")
	var PS: GDScript = load("res://scripts/ui/picture_sheet.gd")
	for id: String in PS.piece_order():
		_soll("Bildstück", PS.piece_path(id))
	var Notes: GDScript = load("res://scripts/universally/notes.gd")
	for id: String in Notes.ids():
		_soll("Karte", "res://textures/notes/%s.png" % id)
	var Skins: GDScript = load("res://scripts/universally/skins.gd")
	for s: Dictionary in Skins.all():
		var id := str(s["id"])
		var streifen := str(s.get("streifen", ""))
		if streifen != "":
			_soll("Skin " + id, streifen + "/meta.json")
			var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(streifen + "/meta.json"))
			if meta is Dictionary:
				for anim: String in meta["anims"]:
					_soll("Skin " + id, "%s/%s.png" % [streifen, anim])
		elif id != "schwarz":
			_soll("Skin " + id, "res://shaders/skins/%s.gdshader" % id)
			_soll("Skin-Effekt " + id, "res://scripts/ui/skins/%s_fx.gd" % id)
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://textures/player/anim/meta.json"))
	for anim: String in meta["anims"]:
		_soll("Inky", "res://textures/player/anim/%s.png" % anim)
	var LC: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	for w in range(1, 6):
		for id: String in LC.ids_for_world(w):
			_soll("Level", LC.path_for(id))
		for n in range(0, 21):
			# Karten-Dateien je Welt; welche es geben muss, sagt der Vergleich mit dem Vorher-Paket.
			for muster: String in ["res://textures/map/knoten_boss_%d.png", "res://textures/map/knoten_bonus_%d.png"]:
				if n == w:
					_melde("GIBT", muster % n, "ja" if _da(muster % n) else "nein")

## Alle res://-Pfade aus den Quelltexten und Daten; Muster (%s, %d) gegen das Paket gehalten.
func _muster(liste: Array) -> void:
	var spiel: String = (get_script() as Script).resource_path.get_base_dir().path_join("../../game").simplify_path()
	var texte: Array[String] = []
	_quellen(spiel + "/scripts", texte)
	_quellen(spiel + "/data", texte)
	_quellen(spiel + "/scenes", texte)
	for extra: String in ["/project.godot", "/game_theme.tres", "/default_bus_layout.tres"]:
		texte.append(spiel + extra)
	if texte.size() < 100:
		printerr("Quelltexte nicht gefunden unter ", spiel)
		kaputt += 1
	var re := RegEx.create_from_string("res://[A-Za-z0-9_%./\\-]*")
	var re_const := RegEx.create_from_string("(?m)^(?:static )?(?:const|var) (\\w+)(?: *: *\\w+)? *:?= *\"(res://[^\"]*)\"")
	var re_plus := RegEx.create_from_string("\\b(\\w+) *\\+ *\"([A-Za-z0-9_%./\\-]+\\.[a-z0-9]+)\"")
	var gefunden := {}
	for t in texte:
		var code := ""
		for z in FileAccess.get_file_as_string(t).split("\n"):
			if not z.strip_edges().begins_with("#"):
				code += z + "\n"
		for m in re.search_all(code):
			gefunden[m.get_string().trim_suffix(".")] = true
		var konstanten := {}
		for m in re_const.search_all(code):
			konstanten[m.get_string(1)] = m.get_string(2)
		for m in re_plus.search_all(code):
			if konstanten.has(m.get_string(1)):
				gefunden[str(konstanten[m.get_string(1)]) + m.get_string(2)] = true
	var alle: Array = gefunden.keys()
	alle.sort()
	for p: String in alle:
		if p == "res://" or p.begins_with("res://../"):
			continue
		if "%" in p:
			var ausdruck := p.replace(".", "\\.")
			ausdruck = RegEx.create_from_string("%0?\\d*d").sub(ausdruck, "\\d+", true)
			ausdruck = ausdruck.replace("%s", "[^/]+")
			var r := RegEx.create_from_string("^" + ausdruck + "$")
			var treffer: Array = liste.filter(func(q: String) -> bool: return r.search(q) != null)
			_melde("MUSTER", p, "%d Treffer" % treffer.size())
			for q: String in treffer:
				_melde("MUSTER_TREFFER", p, q)
		elif p.get_extension() != "" and not p.ends_with("/"):
			var ok := _da(p)
			if not ok:
				fehlt += 1
			_melde("PFAD", p, "ok" if ok else "FEHLT")
		else:
			var praefix := p if p.ends_with("/") else p + "/"
			var n := liste.filter(func(q: String) -> bool: return q.begins_with(praefix) or q.begins_with(p)).size()
			_melde("ORDNER", p, "%d Dateien" % n)

func _quellen(ordner: String, out: Array[String]) -> void:
	var d := DirAccess.open(ordner)
	if d == null:
		return
	for unter in d.get_directories():
		_quellen(ordner.path_join(unter), out)
	for name in d.get_files():
		if name.get_extension() in ["gd", "json", "tscn", "tres", "gdshader"]:
			out.append(ordner.path_join(name))
