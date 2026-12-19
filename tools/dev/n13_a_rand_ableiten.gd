extends SceneTree
## Lauf N13 A: leitet `NN_rand.png` (54x94, weichgezeichneter Rand) aus einem Standbild ab. Die
## Rechnung ist wörtlich `StorySequence.Slot.blurred` (game/scripts/ui/story_sequence.gd), hier
## kopiert, weil das Skript ohne Autoloads läuft. Aufruf:
##   godot --headless --path game --script res://../tools/dev/n13_a_rand_ableiten.gd -- <quelle.png> <ziel.png>
## Gegenprobe: auf dem alten 04.png ergibt sie das alte 04_rand.png.
const BLUR_W := 54

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var img := Image.load_from_file(a[0])
	img.convert(Image.FORMAT_RGB8)
	img.resize(160, 277, Image.INTERPOLATE_BILINEAR)
	img.resize(BLUR_W, 94, Image.INTERPOLATE_BILINEAR)
	for pass_i in 3:
		img = _box_blur(img, true)
		img = _box_blur(img, false)
	img.save_png(a[1])
	print("rand: ", img.get_size())
	quit()

func _box_blur(src: Image, horizontal: bool) -> Image:
	var w := src.get_width()
	var h := src.get_height()
	var dst := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var c := Color(0, 0, 0)
			for k in range(-2, 3):
				var px := clampi(x + (k if horizontal else 0), 0, w - 1)
				var py := clampi(y + (0 if horizontal else k), 0, h - 1)
				c += src.get_pixel(px, py)
			dst.set_pixel(x, y, c / 5.0)
	return dst
