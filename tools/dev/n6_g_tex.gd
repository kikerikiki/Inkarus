extends SceneTree

## Lauf N6, Strang G: speichert Texturen, so wie Godot sie nach dem Import liefert, als PNG (Vergleich vorher/nachher).
##   godot --headless --path game --script res://../tools/dev/n6_g_tex.gd -- <Ausgabeordner> <res://Pfad> [...]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var out := ProjectSettings.globalize_path(a[0])
	DirAccess.make_dir_recursive_absolute(out)
	for i in range(1, a.size()):
		var t := load(a[i]) as Texture2D
		var img := t.get_image()
		if img.is_compressed():
			img.decompress()
		img.save_png("%s/%s" % [out, String(a[i]).get_file()])
		print("%s %dx%d mips=%s" % [a[i], img.get_width(), img.get_height(), str(t.has_mipmaps() if t.has_method("has_mipmaps") else "?")])
	quit(0)
