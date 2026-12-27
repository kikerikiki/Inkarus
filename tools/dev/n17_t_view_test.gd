extends SceneTree

## Lauf N17, Strang t: Import-Einstellungen der Bilder. Braucht das Projekt (liest die
## .import-Dateien), nicht den Export.
##   godot --headless --path game --script res://../tools/dev/n17_t_view_test.gd
## Prüft: jede Textur lädt, hat die Pixelmaße ihrer Quelle (bis auf size_limit) und
## Mipmaps wie eingestellt; Inky und alle Masken, deren Pixel gelesen werden, sind lossless.

const LOSSLESS := [
	"textures/player/anim/*", "textures/player/traits/*", "textures/player/skins/katze/*",
	"textures/player/skins/origami/*", "textures/player/skins/frosch/echo/*",
	"textures/effects/wisch_karte.png", "textures/knitter/*", "textures/map/w2_brandloecher.png",
	"textures/n7/rand/rand_rauschen.png", "textures/n7/striche/rand.png",
	"textures/n7/welt2_rolle/brandloch_maske*", "textures/n7/elemente/alle/papierfetzen.png",
]

var failures := 0

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	if not ok:
		print("  FAIL ", message)
		failures += 1

func files(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".import"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		files(dir.path_join(d), out)

func _run() -> void:
	await process_frame
	var all: Array[String] = []
	files("res://textures", all)
	var textures := 0
	var lossless := 0
	var lossy := 0
	for imp in all:
		var cfg := ConfigFile.new()
		check(cfg.load(imp) == OK, imp + ": .import lesbar")
		if cfg.get_value("remap", "importer", "") != "texture":
			continue
		var path := imp.trim_suffix(".import")
		# Archiv (nicht im Export) und verwaiste .import-Dateien ohne Quelle (schon vor N17 so)
		if path.begins_with("res://textures/_archive/") or not FileAccess.file_exists(path):
			continue
		var rel := path.trim_prefix("res://")
		var tex := load(path) as Texture2D
		check(tex != null, rel + ": lädt")
		if tex == null:
			continue
		textures += 1
		var mode := int(cfg.get_value("params", "compress/mode", 0))
		lossless += int(mode == 0)
		lossy += int(mode == 1)
		for pattern: String in LOSSLESS:
			if rel.match(pattern):
				check(mode == 0, rel + ": muss lossless sein")
		var src := Image.load_from_file(ProjectSettings.globalize_path(path))
		if src != null:
			var want := Vector2(src.get_size())
			var limit := float(cfg.get_value("params", "process/size_limit", 0))
			if limit > 0.0 and maxf(want.x, want.y) > limit:
				want = (want * limit / maxf(want.x, want.y)).round()
			check((tex.get_size() - want).abs().length() <= 1.5,
				"%s: Größe %s statt %s" % [rel, tex.get_size(), want])
		var img := tex.get_image()
		if img != null:
			check(img.has_mipmaps() == bool(cfg.get_value("params", "mipmaps/generate", false)),
				rel + ": Mipmaps wie eingestellt")
	check(textures > 700, "Texturen gefunden: %d" % textures)
	check(int(ProjectSettings.get_setting("rendering/textures/webp_compression/compression_method")) == 6,
		"WebP-Packer: Methode 6")
	print("  OK   %d Texturen geprüft (lossless %d, lossy %d)" % [textures, lossless, lossy])
	print("n17_t_view_test: %d Fehler" % failures)
	quit(1 if failures > 0 else 0)
