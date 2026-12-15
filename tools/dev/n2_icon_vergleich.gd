extends SceneTree

## Lauf N2, Strang K: Vergleich der Kompression der Welt-Icons.
##   export APPDATA="C:\dev\Inkarus\build\n2\k\appdata"
##   godot --headless --path game --script res://../tools/dev/n2_icon_vergleich.gd -- <Ausgabeordner> [Beschriftung des gewählten Verfahrens]
## Je Welt ein Bild (Datei_NNN der Folge): links Original (WebP), Mitte ASTC 4x4 (Stand N1; mit astcenc zur
## Laufzeit gepackt und wieder entpackt, wie es am Handy ankommt), rechts das Importierte (so, wie Godot es am PC
## lädt: Basis Universal -> BPTC; am Handy ginge es nach ASTC). Alles auf die Weltkarte gelegt (1080 breit,
## 1 Bildpunkt = 1 Pixel, 9:16), 2fach vergrößert (nächster Nachbar). Dazu Zahlen: PSNR gegen das Original
## (nur sichtbare Pixel) über die ganze Folge.

const FRAC := {1: Vector2(0.30, 0.800), 2: Vector2(0.70, 0.645), 3: Vector2(0.30, 0.490),
	4: Vector2(0.70, 0.335), 5: Vector2(0.32, 0.195)}

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0] as String
	var label := a[1] if a.size() > 1 else "gewählt"
	DirAccess.make_dir_recursive_absolute(out)
	var show := {1: 40, 2: 20, 3: 70, 4: 12, 5: 60}   # Bild je Welt
	var psnr_sum := {}
	for w in range(1, 6):
		var dir: String = WorldIcon.DIRS[w]
		var files := WorldIcon.files_of(w)
		var o := WorldIconRuns.ORIGIN[w] as Vector2
		var sz := WorldIconRuns.SIZE[w] as Vector2
		var p4 := 0.0
		var pc := 0.0
		var n := 0
		var pick: Image = null
		var k4: Image = null
		var kc: Image = null
		for fi in files.size():
			var idx := int(files[fi])
			var path := WorldIcon.frame_path(w, idx)
			var src := Image.load_from_file(path)
			src.convert(Image.FORMAT_RGBA8)
			var a4 := src.duplicate() as Image
			a4.compress(Image.COMPRESS_ASTC, Image.COMPRESS_SOURCE_SRGB, Image.ASTC_FORMAT_4x4)
			a4.decompress()
			a4.convert(Image.FORMAT_RGBA8)
			if a4.get_size() != src.get_size():
				print("  ASTC-Größe ", a4.get_size(), " statt ", src.get_size())
				a4 = a4.get_region(Rect2i(Vector2i.ZERO, src.get_size()))
			var ci := (load(path) as Texture2D).get_image()
			if ci.is_compressed():
				ci.decompress()
			ci.convert(Image.FORMAT_RGBA8)
			if ci.get_size() != src.get_size():
				ci = ci.get_region(Rect2i(Vector2i.ZERO, src.get_size()))
			p4 += _psnr(src, a4)
			pc += _psnr(src, ci)
			n += 1
			if idx == (show[w] if files.has(show[w]) else files[files.size() / 2]):
				pick = src; k4 = a4; kc = ci
		print("Welt %d: %d Bilder, PSNR %s: %.2f dB (ASTC-Probe zur Laufzeit: %.2f dB)" % [w, n, label, pc / n, p4 / n])
		var bg := Image.load_from_file("res://textures/map/weltkarte/weltkarte_%d.webp" % w)
		bg.convert(Image.FORMAT_RGBA8)
		var ctr := ((FRAC[w] as Vector2) * Vector2(1080, 1920)).round()
		var pos := Vector2i(ctr - o)
		var margin := 10
		var crop := Rect2i(pos - Vector2i(margin, margin), Vector2i(sz) + Vector2i(margin, margin) * 2)
		var tiles: Array = []
		for im: Image in [pick, k4, kc]:
			var t := Image.create(crop.size.x, crop.size.y, false, Image.FORMAT_RGBA8)
			t.blit_rect(bg, crop, Vector2i.ZERO)
			t.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(margin, margin))
			t.resize(crop.size.x * 2, crop.size.y * 2, Image.INTERPOLATE_NEAREST)
			tiles.append(t)
		var W := (tiles[0] as Image).get_width()
		var H := (tiles[0] as Image).get_height()
		var sheet := Image.create(W * 3 + 8, H, false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0.1, 0.1, 0.1))
		for i in 3:
			sheet.blit_rect(tiles[i], Rect2i(0, 0, W, H), Vector2i(i * (W + 4), 0))
		sheet.save_png("%s/vergleich_welt%d.png" % [out, w])
	quit(0)

## PSNR (dB) über die sichtbaren Pixel (Alpha des Originals >= 16), RGB auf Alpha-Gewicht und Alpha selbst.
func _psnr(a: Image, b: Image) -> float:
	var da := a.get_data()
	var db := b.get_data()
	var se := 0.0
	var cnt := 0
	for i in range(0, da.size(), 4):
		var al := float(da[i + 3]) / 255.0
		if da[i + 3] < 16 and db[i + 3] < 16:
			continue
		var bl := float(db[i + 3]) / 255.0
		for c in 3:
			var d := float(da[i + c]) * al - float(db[i + c]) * bl
			se += d * d
		var dal := float(da[i + 3]) - float(db[i + 3])
		se += dal * dal
		cnt += 4
	if cnt == 0 or se == 0.0:
		return 99.0
	return 10.0 * log(255.0 * 255.0 / (se / cnt)) / log(10.0)
