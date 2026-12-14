extends SceneTree

## Lauf T8, B5: Standbilder PNG gegen importiertes WebP (Qualität 0,9).
## Je Bild PSNR (RGB, 8 Bit) und größte Abweichung; die zwei schlechtesten
## schreibt der Lauf als PNG nach build/t8/m/b5/ (Import).
##   godot --headless --path game --script res://../tools/dev/t8_webp_check.gd

func _init() -> void:
	var rows: Array = []
	for seq in ["intro", "welt1", "welt2", "welt3", "welt4", "finale"]:
		var dir := "res://textures/geschichte/%s" % seq
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".png"):
				continue
			var path := "%s/%s" % [dir, f]
			var src := Image.load_from_file(ProjectSettings.globalize_path(path))
			var tex := load(path) as Texture2D
			var imp := tex.get_image()
			if imp.is_compressed():
				imp.decompress()
			src.convert(Image.FORMAT_RGBA8)
			imp.convert(Image.FORMAT_RGBA8)
			var a := src.get_data()
			var b := imp.get_data()
			var se := 0.0
			var mx := 0
			var n := 0
			var i := 0
			while i < a.size():
				for c in 3:
					var d := absi(int(a[i + c]) - int(b[i + c]))
					se += d * d
					mx = maxi(mx, d)
					n += 1
				i += 4
			var mse := se / n
			var psnr := 99.0 if mse == 0.0 else 10.0 * log(255.0 * 255.0 / mse) / log(10.0)
			rows.append({"file": path, "psnr": psnr, "max": mx, "size": [src.get_width(), src.get_height()],
				"same_size": src.get_size() == imp.get_size()})
	rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.psnr < y.psnr)
	for r: Dictionary in rows:
		print("%s  PSNR %.2f dB  max %d  %s %s" % [r.file, r.psnr, r.max, r.size, r.same_size])
	# Die zwei schlechtesten Bilder in voller Größe: der Import als PNG (Vergleichsbild).
	var shown := 0
	for r: Dictionary in rows:
		if r.size[0] == 900 and shown < 2:
			shown += 1
			var tex := load(r.file) as Texture2D
			var imp := tex.get_image()
			if imp.is_compressed():
				imp.decompress()
			var tag := str(r.file).trim_prefix("res://textures/geschichte/").replace("/", "_")
			DirAccess.make_dir_recursive_absolute("C:/dev/Inkarus/build/t8/m/b5")
			imp.save_png("C:/dev/Inkarus/build/t8/m/b5/webp_%s" % tag)
	var out := FileAccess.open("C:/dev/Inkarus/build/t8/m/webp_psnr.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(rows, "  "))
	quit(0)
