extends SceneTree

## Lauf N4, Strang M: Bilder der neuen (720x1248) Story-Videos im Spiel: Bild laeuft, Ueberblendung
## (Tinten-Uebergang, 0,5 s), Sprung ans Ende (0,3 s), Standbild am Ende eines Einmal-Videos, Rand-Ausblendung
## (Fenster 540x1200 hat links/rechts Rand). Nur mit Fenster:
##   godot --path game --script res://../tools/dev/n4_story_shot.gd
## Ergebnis: build/n4/m/shots/<name>.png

const OUT := "res://../build/n4/m/shots/"

func _init() -> void:
	_run()

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")

func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.size = Vector2i(540, 1200)
	var gs := root.get_node("GameState")
	gs.save_path = "res://../build/n4/m/story-shot.save"
	gs.progress = {}
	gs.notes = {}
	(load("res://scripts/ui/title_screen.gd") as GDScript).set("intro_played", true)
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(0.8).timeout
	var cls: GDScript = load("res://scripts/ui/story_sequence.gd")
	# intro: drei Einmal-Videos, Tipp = Sprung ans Ende
	var seq: Control = cls.new()
	seq.sequence = "intro"
	seq.z_index = 50
	current_scene.add_child(seq)
	await create_timer(2.0).timeout
	await snap("intro_01_laeuft")
	seq.tap_screen()
	await create_timer(0.15).timeout
	await snap("intro_01_sprung_mitte")
	await create_timer(0.8).timeout
	await snap("intro_01_standbild_ende")
	seq.advance()
	await create_timer(0.25).timeout
	await snap("intro_01_zu_02_ueberblendung")
	await create_timer(1.5).timeout
	await snap("intro_02_laeuft")
	seq.queue_free()
	await process_frame
	# welt1: Schleife, Schleife, Einmal (10 s, laeuft ganz durch)
	seq = cls.new()
	seq.sequence = "welt1"
	seq.z_index = 50
	current_scene.add_child(seq)
	await create_timer(2.0).timeout
	await snap("welt1_01_laeuft")
	seq.advance()
	await create_timer(0.25).timeout
	await snap("welt1_ueberblendung_01_02")
	await create_timer(1.0).timeout
	seq.advance()
	await create_timer(2.0).timeout
	await snap("welt1_03_laeuft")
	await create_timer(9.0).timeout
	await snap("welt1_03_standbild_ende_nach_ablauf")
	seq.queue_free()
	await process_frame
	# finale 04: 14 s, laeuft ganz durch (nur Folge 4 per `only`)
	seq = cls.new()
	seq.sequence = "finale"
	seq.only = 3
	seq.z_index = 50
	current_scene.add_child(seq)
	await create_timer(2.0).timeout
	await snap("finale_04_laeuft")
	await create_timer(13.0).timeout
	await snap("finale_04_standbild_ende_nach_ablauf")
	seq.queue_free()
	await process_frame
	quit(0)
