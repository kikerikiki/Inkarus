extends SceneTree

## Lauf N18b: Wurf und Einsaugen im Spiel (Welt 1, w01_02_02) je Skin, mit Movie Maker und Protokoll.
##   godot --path <leer> --main-pack <pck> --fixed-fps 60 --write-movie <x.avi> --audio-driver Dummy \
##     --script <ABS>/tools/dev/n18b_shot.gd -- --out=<protokoll.json> --skins=schwarz,katze
## Eigenes APPDATA je Instanz. Das Protokoll nennt je Skin das Filmbild, in dem der Wurf (das Einsaugen) beginnt, und
## in Bildern ab dort: Geschoss sichtbar, Echo da, Echo weg, `suck` beginnt, Ruhepose wieder erreicht.

const RAUM := "w01_02"
const ZIEL := Vector2i(4, 4)
var scene: Node
var gs: Node
var skins: PackedStringArray
var out := ""
var log := {}

func _init() -> void:
	_run()

func frames(n: int) -> void:
	for i in n:
		await process_frame

func settle() -> void:
	for i in 900:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy() and scene.player_sprite.animation == &"idle":
			break
	await frames(30)

func shot_visible() -> bool:
	for c: Node in scene.effects.get_children():
		if c.has_method("windup") and (c as CanvasItem).visible:
			return true
	return false

func echos(n: Node) -> int:
	var k := 0
	for c: Node in n.get_children():
		if c.has_method("dissolve_progress") and (c as CanvasItem).visible and not c.is_queued_for_deletion():
			k += 1
		k += echos(c)
	return k

## Eine Handlung verfolgen, 110 Bilder lang.
func track(anim: StringName) -> Dictionary:
	var d := {"start": Engine.get_process_frames()}
	var e0 := echos(scene.current_room())
	var seq := []
	for i in 110:
		await process_frame
		var s: AnimatedSprite2D = scene.player_sprite
		if s.animation == anim:
			if not d.has("anim_ab"):
				d["anim_ab"] = i
			if seq.is_empty() or seq[-1][0] != s.frame:
				seq.append([s.frame, i])
		elif d.has("anim_ab") and not d.has("ruhe_ab") and s.animation == &"idle":
			d["ruhe_ab"] = i
		if shot_visible():
			if not d.has("geschoss_ab"):
				d["geschoss_ab"] = i
			d["geschoss_bis"] = i
		var e := echos(scene.current_room())
		if e > e0 and not d.has("echo_da"):
			d["echo_da"] = i
		if e < e0 and not d.has("echo_weg"):
			d["echo_weg"] = i
	d["bilder"] = seq
	d["am_ende"] = str(scene.player_sprite.animation)
	return d

func _run() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--skins="):
			skins = a.trim_prefix("--skins=").split(",")
	gs = root.get_node("GameState")
	load("res://scripts/universally/skins.gd").set("all_free", true)
	for id: String in skins:
		seed(20261228)
		gs.settings["skin"] = id
		gs.notes = {}
		gs.save_run(RAUM, 1, true, false)
		var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
		cls.set("next_level_path", load("res://scripts/puzzle/level_catalog.gd").path_for(RAUM))
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await frames(3)
		while current_scene == null or current_scene.get("player_sprite") == null:
			await process_frame
		scene = current_scene
		scene.hud.hide_notes()
		scene.hud.set_tip("")
		await frames(60)
		scene.act_step(-1)
		await settle()
		scene.act_step(-1)
		await settle()
		scene.set_facing(1)
		await frames(5)
		scene.player_sprite.set_frame_and_progress(0, 0.0)
		var d := {"skin": scene.player_sprite.sprite_frames.get_frame_texture("idle", 0).get_size().x, "steht": str(scene.state.player)}
		scene.act_throw(ZIEL)
		d["wurf"] = await track(&"throw")
		await settle()
		scene.player_sprite.set_frame_and_progress(0, 0.0)
		scene.act_suck(ZIEL)
		d["saugen"] = await track(&"suck")
		log[id] = d
		print("SKIN ", id, " ", JSON.stringify(d))
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(log, " "))
	f.close()
	print("FERTIG")
	quit()
