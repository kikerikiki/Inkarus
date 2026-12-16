extends SceneTree

## Lauf N5, Strang S (Teil 4.1): Bilder der Regen-Bildfolge (welt4) im Spiel: Uebergang 14 -> 15, das neue
## Bild 15 (15 s, einmal) zu mehreren Zeiten, Standbild am Ende, Uebergang 15 -> 16. Nur mit Fenster:
##   export APPDATA="C:\dev\Inkarus\build\n5\s\appdata"
##   godot --path game --script res://../tools/dev/n5_s_story_shot.gd
## Ergebnis: docs/screenshots/n5/s/story/<name>.png

const OUT := "res://../docs/screenshots/n5/s/story/"

func _init() -> void:
	_run()

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")

func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.size = Vector2i(540, 960)
	var gs := root.get_node("GameState")
	gs.save_path = "user://n5_s_story_shot.save"
	gs.progress = {}
	gs.notes = {}
	(load("res://scripts/ui/title_screen.gd") as GDScript).set("intro_played", true)
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(0.8).timeout
	var cls: GDScript = load("res://scripts/ui/story_sequence.gd")
	var seq: Control = cls.new()
	seq.sequence = "welt4"
	seq.z_index = 50
	current_scene.add_child(seq)
	await create_timer(3.0).timeout
	await snap("14_laeuft")
	seq.advance()
	await create_timer(0.12).timeout
	await snap("14_zu_15_ueberblendung_1")
	await create_timer(0.2).timeout
	await snap("14_zu_15_ueberblendung_2")
	await create_timer(0.6).timeout
	await snap("15_t0_7s")
	for t: Array in [[2.3, "15_t3s"], [3.0, "15_t6s"], [3.0, "15_t9s"], [3.0, "15_t12s"]]:
		await create_timer(float(t[0])).timeout
		await snap(str(t[1]))
	await create_timer(4.0).timeout
	await snap("15_standbild_ende")
	seq.advance()
	await create_timer(0.12).timeout
	await snap("15_zu_16_ueberblendung_1")
	await create_timer(0.2).timeout
	await snap("15_zu_16_ueberblendung_2")
	await create_timer(2.0).timeout
	await snap("16_laeuft")
	seq.queue_free()
	await process_frame
	quit(0)
