extends SceneTree

## Lauf N16, Strang a: die coldrock-Addons und die Schrift „Stone-Age-DE“ sind weg (A1, A2), das Theme der App
## hat noch seine Werte, und das Lizenzblatt nennt alle Schriften der App in fließendem Text (A3).
##   export APPDATA="C:\dev\Inkarus\build\n16\a\appdata" INKARUS_LANG=de
##   godot --headless --path game --script res://../tools/dev/n16_a_view_test.gd
## (auch mit `--main-pack <export.pck> --script <absoluter Pfad>`; dann wird der Inhalt des Pakets geprüft.)

const SRC := "C:/dev/Inkarus/build/n16/auftrag/lizenzen/"

var failures := 0
var checks := 0

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func files_under(dir: String, out: PackedStringArray) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	d.include_hidden = true
	for sub: String in d.get_directories():
		files_under(dir.path_join(sub), out)
	for f: String in d.get_files():
		out.append(dir.path_join(f))

func _run() -> void:
	await process_frame
	print("== A1 / A2: nichts mehr aus den Addons ==")
	var all := PackedStringArray()
	files_under("res://", all)
	var bad := PackedStringArray()
	var fonts := PackedStringArray()
	for f: String in all:
		var low := f.to_lower()
		if low.begins_with("res://addons") or "company.ttf" in low or "coldrock" in low or "common_words" in low:
			bad.append(f)
		if f.ends_with(".fontdata"):
			# Im Editorstand liegen in .godot noch Reste alter Importe; im Paket darf keiner liegen.
			var font := load(f) as Font
			if font != null:
				fonts.append(font.get_font_name())
	var packed := not FileAccess.file_exists("res://fonts/Quicksand-Medium.ttf")
	print("  %d Dateien, %s" % [all.size(), "Export-Paket" if packed else "Projektordner"])
	if not packed:
		bad = PackedStringArray(Array(bad).filter(func(p: String) -> bool: return not p.begins_with("res://.godot")))
	check(bad.is_empty(), "keine Datei aus addons / coldrock / company.ttf (%s)" % ", ".join(bad.slice(0, 5)))
	if packed:
		fonts.sort()
		check(", ".join(fonts) == "Caveat Brush, Chewy, Quicksand, Quicksand Medium, Reenie Beanie",
			"Schriften im Paket: %s" % ", ".join(fonts))
	for s: String in ["editor_plugins/enabled", "coldrock/theme/use_coldrock_default_theme"]:
		check(not ProjectSettings.has_setting(s) or PackedStringArray(ProjectSettings.get_setting(s)).is_empty(), "Einstellung %s ist leer" % s)
	for t: String in ProjectSettings.get_setting("internationalization/locale/translations"):
		check(t.begins_with("res://i18n/"), "Übersetzung " + t)

	print("== Theme ==")
	var theme := load("res://game_theme.tres") as Theme
	check(theme != null and theme.default_font.get_font_name() == "Quicksand Medium" and theme.default_font_size == 22,
		"Grundschrift Quicksand Medium 22")
	check(ThemeDB.fallback_font.get_font_name() == "Quicksand Medium", "Ersatzschrift der Engine: %s" % ThemeDB.fallback_font.get_font_name())
	var ui: GDScript = load("res://scripts/ui/ui_kit.gd")
	var bold := load(str(ui.get_script_constant_map()["BUTTON_FONT"])) as Font
	check(bold != null and bold.get_font_name() == "Quicksand" and bold.get_font_style_name() == "Bold", "Knöpfe: Quicksand Bold")
	var title: GDScript = load("res://scripts/ui/title_screen.gd")
	check(title.has_title_font() and ResourceLoader.exists(str(title.get_script_constant_map()["FONT_FALLBACK"])),
		"Titelschrift und ihre Ersatzschrift sind da")
	for item: Array in [["Button", ["normal", "hover", "pressed", "disabled", "focus"]], ["HSlider", ["slider", "grabber_area", "grabber_area_highlight"]]]:
		for n: String in item[1]:
			check(theme.has_stylebox(n, item[0]), "%s/%s" % [item[0], n])
	check(theme.get_color("font_color", "Label").is_equal_approx(Color(0.1, 0.09, 0.08))
		and theme.get_constant("outline_size", "Label") == 7, "Label: Farbe und Umriss")

	print("== A3: Lizenzblatt ==")
	for f: String in ["OFL_Quicksand.txt", "Apache_Chewy.txt"]:
		var mine := FileAccess.get_file_as_bytes("res://fonts/" + f)
		var theirs := FileAccess.get_file_as_bytes(SRC + f)
		check(not mine.is_empty() and (theirs.is_empty() or mine == theirs), "%s liegt in der App, byte-gleich (%d Byte)" % [f, mine.size()])
	var cls: GDScript = load("res://scripts/ui/license_sheet.gd")
	var raw: String = cls.read_text()
	var at: Array = []
	for name: String in ["Godot Engine\n\n", "Caveat Brush\n\n", "Chewy\n\n", "Quicksand\n\n", "Reenie Beanie\n\n", "FreeType"]:
		at.append(raw.find(name))
	var sorted := at.duplicate()
	sorted.sort()
	check(at[0] == 0 and at == sorted and not -1 in at, "Reihenfolge Godot, Caveat Brush, Chewy, Quicksand, Reenie Beanie, Bibliotheken %s" % str(at))
	check("Chewy\n\nChewy, Copyright Sideshow. Licensed under the Apache License, Version 2.0.\n\n" in raw, "Zeile vor dem Text von Chewy")
	check(not "Lilita" in raw and not "Monaspace" in raw, "keine Lizenz zu entfernten Schriften")
	var t0 := Time.get_ticks_usec()
	var text: String = cls.flow(raw)
	print("  Umbrüche zusammengezogen in %.1f ms (%d -> %d Zeilen)" % [(Time.get_ticks_usec() - t0) / 1000.0, raw.count("\n"), text.count("\n")])
	var words := func(s: String) -> PackedStringArray: return s.replace("\n", " ").replace("\t", " ").split(" ", false)
	check(words.call(text) == words.call(raw), "kein Wort fehlt und keines ist neu")
	check("fonts, including any derivative works, can be bundled, embedded, redistributed" in text, "ein Absatz läuft als Fließtext")
	for line: String in ["\n1) Neither the Font Software", "\n2) Original or Modified", "\n(a) You must give", "\n(b) You must cause",
			"\n* Redistributions of source code", "\n* Redistributions in binary", "\nhttp://scripts.sil.org/OFL\n",
			"\nCopyright (c) 2014-present Godot Engine contributors (see AUTHORS.md).\nCopyright (c) 2007-2014",
			"\n-----------------------------------------------------------\nSIL OPEN FONT LICENSE Version 1.1 - 26 February 2007\n-----------",
			"\nPREAMBLE\n", "\nDEFINITIONS\n"]:
		check(line in text, "eigene Zeile bleibt: %s" % line.strip_edges().left(40).replace("\n", " / "))
	var joined_copyright := 0
	for l: String in text.split("\n"):
		if l.find("© ", 3) > 0 and l.begins_with("© "):
			joined_copyright += 1
	check(joined_copyright == 0, "keine Copyright-Zeilen aneinandergehängt")
	cls.set("_text", "")
	t0 = Time.get_ticks_usec()
	var sheet: Control = cls.new()
	root.add_child(sheet)
	var built := (Time.get_ticks_usec() - t0) / 1000.0
	check(built < 300.0, "Blatt geht schnell auf (Aufbau %.0f ms)" % built)
	var n := 0
	while not sheet.complete() and n < 2000:
		await process_frame
		n += 1
	var parts := PackedStringArray()
	for l: Label in sheet.body.get_children():
		parts.append(l.text)
	check("\n".join(parts) == text, "das Blatt zeigt den ganzen Text (%d Stücke)" % parts.size())
	sheet.free()

	print("\n%d Prüfungen, %d Fehler" % [checks, failures])
	quit(1 if failures > 0 else 0)
