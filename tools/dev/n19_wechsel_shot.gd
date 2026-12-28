extends SceneTree

## Lauf N19: die Bilder rund um jeden Filmwechsel (10 davor, 20 danach) und um das Ende der Folge, im echten Ablauf.
##   godot --path <leer> --main-pack <pck> --screen 1 --fixed-fps 30 --script <ABS>/n19_wechsel_shot.gd -- <folge> <zielordner> <BxH>
## Dazu eine Zeile je Bild: Filmzeit und Deckkraft. Eigenes APPDATA je Instanz.
const VOR := 10
const NACH := 20

func _init() -> void:
	_run()

func bild() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func _run() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var folge := a[0]
	var m := a[2].split("x")
	for i in 5:
		root.size = Vector2i(int(m[0]), int(m[1]))
		await process_frame
	var gs := root.get_node("GameState")
	gs.save_path = "user://n19_wechsel.save"
	gs.wipe()
	gs.set("dev_unlock", true)
	gs.set_map_pos(1, "w01_12")
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	for i in 30:
		await process_frame
	var seq: Control = load("res://scripts/ui/story_sequence.gd").play(current_scene, folge)
	var ende := {"da": false}
	seq.finished.connect(func() -> void: ende.da = true)
	var ring: Array = []
	var film := -1
	var nach := 0
	var name := ""
	var n := 0
	while true:
		await process_frame
		var img := await bild()
		var lebt: bool = not ende.da and is_instance_valid(seq)
		var s: Control = seq._cur if lebt else null
		var idx: int = s.seq_index if s != null and is_instance_valid(s) else -1
		var schluss: bool = lebt and seq._finishing
		if film != 99 and ((idx >= 0 and idx != film) or schluss):
			var neu := "ende" if schluss else "nach%02d" % film if film > 0 else "start"
			film = 99 if schluss else idx + 0
			name = "ende" if schluss else ("start" if idx == 0 else "w%d%d" % [idx, idx + 1])
			for i in ring.size():
				(ring[i] as Image).save_png("%s/%s_%s_a%02d.png" % [a[1], folge, name, i])
			nach = NACH
			n = 0
			print("WECHSEL ", folge, " ", name, " t=", Engine.get_process_frames(), " ", neu)
		if nach > 0:
			img.save_png("%s/%s_%s_b%02d.png" % [a[1], folge, name, n])
			n += 1
			nach -= 1
		elif film == 99:
			break
		ring.append(img)
		if ring.size() > VOR:
			ring.pop_front()
	print("FERTIG ", folge)
	quit()
