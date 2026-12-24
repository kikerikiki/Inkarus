class_name PuzzleLevelScene
extends Node2D

## Die Level-Szene (Runde 4): ein Level ist eine Strecke aus Räumen.
## Dieses Script hält den Ablauf zusammen — welcher Raum, welcher Zustand,
## Undo-Stapel, Checkpoints, Sterne des Durchgangs. Alles andere liegt in
## eigenen Scripts:
##   RoomView       Darstellung eines Raums (room_view.gd)
##   LevelInput     Gesten, Vorschau, Input-Puffer (level_input.gd)
##   LevelAnimator  Ereignisliste -> Tweens, Raumwechsel (level_animator.gd)
##   LevelHud       Titel, Punkte, Buttons, Level-Ende (level_hud.gd)
##
## Die Regeln bleiben pur in PuzzleRules. Jede Aktion verändert den Zustand
## sofort; die Animation läuft danach und darf jederzeit abgebrochen werden.

const COLOR_PAPER := Color(0.965, 0.945, 0.905)
const COLOR_PAPER_LINE := Color(0.72, 0.78, 0.86, 0.35)
const COLOR_INK := Color(0.10, 0.09, 0.08)
const COLOR_ACCENT := Color(0.16, 0.30, 0.62)
const COLOR_DANGER := Color(0.72, 0.15, 0.12)
## Lauf R1, B7: der Blitz beim Ablehnen ist grau; Rot heißt nur tödlich.
const COLOR_REJECT := Color(0.42, 0.42, 0.44)
const COLOR_WATER := Color(0.45, 0.62, 0.78)

const PLAYER_TEX := "res://textures/player/inky_idle.png"
const ANIM_DIR := "res://textures/player/anim"
## Abstand der Räume zusätzlich zur Bildschirmbreite: Nachbarräume samt
## Papierrand sind nie gleichzeitig sichtbar, außer während der Kamerafahrt.
const ROOM_GAP := 240.0   # Lauf N15: auch bei kleinem Maßstab bleibt der Nachbarraum außer Sicht

## Wird von der Karte gesetzt, bevor die Szene gewechselt wird: ein
## `.level`-Manifest oder (Testlevel) eine einzelne Raumdatei.
static var next_level_path: String = ""
## Nur für Dev-Screenshots (tools/dev): erzwingt einen Weltstil (0 = aus).
static var theme_override_world: int = 0
@export_file("*.txt", "*.level") var fallback_level_path: String = "res://levels/test_basic.txt"

signal level_finished(flags: Array)
signal room_entered(index: int)

var manifest: LevelManifest
var rooms: Array[RoomView] = []
var room_index := 0
var theme_res: WorldTheme
var backdrop: LevelBackdrop
## Lauf T3, B2: Räume mit `look: n` zeichnen mit dem Thema von Welt n, auch
## ihr Hintergrund (Welt n -> LevelBackdrop, beim Betreten sichtbar).
var look_backdrops: Dictionary = {}
## Welt 3: die Knitterfalten dieses Raums (null in den anderen Welten) und wie
## viele Versuche der Spieler im Raum schon verbraucht hat.
var crumple: Crumple.CrumpleLayer
var attempts := 0

# Aktueller Raum — `data`/`grid`/`state` zeigen immer auf ihn.
var data: PuzzleLevelData
var grid: PuzzleGrid
var state: PuzzleState

var world: Node2D
var effects: Node2D
var _effects: Node2D:
	get: return effects
var fx: LevelFx
var wipe: InkWipe
var player_node: Node2D
var player_sprite: AnimatedSprite2D
var player_scale := Vector2.ONE
var hud: LevelHud
var anim: LevelAnimator
var input: LevelInput
var gesture: InkGesture:
	get: return input.gesture
var win_overlay: Control:
	get: return hud.win_overlay

var level_done := false
## Sterne dieses Durchgangs: sparsam bleibt nur wahr, solange JEDER Raum mit
## Peak <= par verlassen wurde; der Tropfen zählt, sobald sein Raum mit ihm
## verlassen wurde.
var run_thrifty := true
var run_drop := false
var run_secret := false

var _busy := false
var _transitioning := false
var _facing := 1
var _has_drop := false
var _initial_key := ""
# Undo (E3): Zustands-Schnappschüsse vor jeder Aktion, bis zum Raumanfang.
var _undo: Array[PuzzleState] = []
## Lauf Playtest: Die Regelaktionen, die den jetzigen Zustand seit Raumbeginn
## erzeugt haben, im Format der Nachspiel-Werkzeuge: ["m", dx], ["c", dy],
## ["t", Vector2i], ["s", Vector2i]. Reine Mitschrift (nur Ablesen, die Regeln
## kennen sie nicht). Jeder Undo-Schnappschuss trägt die Folge seines Zustands
## mit (Meta "mv"); Undo stellt sie zurück, Neustart und Tod leeren sie, und ein
## Undo danach bringt sie wieder.
var _moves: Array = []
var _stars_before: Array = [false, false, false]

var _announced_rules: PackedStringArray = PackedStringArray()
var _secret_new := false
## Lauf N5, Teil 2: Der letzte Raum ging über den geheimen Ausgang `X` zu Ende.
var _left_via_secret := false

## Höhe der Figur in Zellen (Echos stehen entsprechend auf einem Sockel).
const INKY_HEIGHT := 0.8

func _ready() -> void:
	arcs = ArcPrefetch.new(self)
	var path := next_level_path if next_level_path != "" else fallback_level_path
	manifest = LevelManifest.load_from_file(path)
	if manifest.error != "":
		push_error("Levelfehler in %s: %s" % [path, manifest.error])
		return
	var room_data: Array[PuzzleLevelData] = []
	for room_path in manifest.room_paths:
		var d := PuzzleLevelData.load_from_file(room_path)
		if d.error != "":
			push_error("Raumfehler in %s: %s" % [room_path, d.error])
			return
		room_data.append(d)
		_has_drop = _has_drop or d.drop_cell.x >= 0
	# Erklärkarten tragen in Welt 3 und 4 den Namen der Einkleidung.
	Notes.world = theme_override_world if theme_override_world > 0 \
		else (LevelCatalog.world_of(manifest.id) if manifest.id.begins_with("w") else 0)
	# Ton: Welt-Klänge und Musik der Welt. Raumwechsel lässt die Musik laufen
	# (dieselbe Szene); ein neues Level derselben Welt startet sie nicht neu.
	SoundBank.set_world(Notes.world)
	if Notes.world > 0:
		Music.play_world(Notes.world)
	_build_scene(room_data)
	# Wiedereinstieg: Das Level öffnet beim höchsten erreichten Raum.
	var run := GameState.get_run(manifest.id)
	var start := clampi(int(run["room"]), 0, rooms.size() - 1)
	if start > 0:
		run_thrifty = run["thrifty"]
		run_drop = run["drop"]
	apply_camera(start)
	_enter_room(start)
	_place_player()
	SilentScene.on_enter(self)   # Lauf T6, B7: stumme Szene beim Betreten
	# iOS meldet den sicheren Bereich mitunter erst kurz nach dem Start.
	SafeArea.watch(self, func() -> void:
		apply_camera(room_index))

## Lauf W1, Strang D: Die Ausweichbögen aller möglichen Würfe, Rückflüge und Froschflüge werden im
## Voraus geplant (ArcPrefetch, ArcPlans), je Bild höchstens ArcPlans.BUDGET_US. Beim Wurf wird nur
## nachgeschlagen. Aufrufe von `arcs.mark()` melden jeden neuen Zustand.
var arcs: ArcPrefetch

func is_transitioning() -> bool:
	return _transitioning

func _exit_tree() -> void:
	if arcs != null:
		arcs.clear()
	Notes.world = 0
	SoundBank.hush = false
	Music.silence(false)   # Lauf T6, B8: Stille endet mit der Szene
	if Ink.changed.is_connected(_on_ink_changed):
		Ink.changed.disconnect(_on_ink_changed)
	if GameState.changed.is_connected(_update_tremble):
		GameState.changed.disconnect(_update_tremble)

# ---------------------------------------------------------------- Abfragen

func current_room() -> RoomView:
	return rooms[room_index]

func is_busy() -> bool:
	return _busy

func _process(_delta: float) -> void:
	# Lauf N12 (A6): Der Hinweis „Kein Zug mehr“ unten im Raum ist weg (und damit seine Prüfung).
	if arcs != null:
		arcs.tick()

## Kamera (Runde 5, F4): Der Raum-Container wird um die Bildschirmmitte
## vergrößert, sodass der aktuelle Raum den Bildschirm nutzt. `zoom` ist die
## Vergrößerung des aktuellen Raums; Eingaben werden über `to_field`
## zurückgerechnet, Raumkoordinaten bleiben, wie sie waren.
var zoom := 1.0

## Der Raum sitzt mittig zwischen Kopfzeile und Knöpfen (sicherer Bereich). Lauf N15: je Raum
## (RoomView.frame), damit keine Zelle unter der Oberfläche liegt.
var _shift := 0.0

func _room_shift() -> Vector2:
	return Vector2(0.0, _shift)

func camera_pos(index: int) -> Vector2:
	var z := rooms[index].zoom
	var center := get_viewport_rect().size * 0.5
	return center * (1.0 - z) - rooms[index].position * z + Vector2(0.0, rooms[index].shift)

func apply_camera(index: int) -> void:
	_frame_room(rooms[index])
	zoom = rooms[index].zoom
	_shift = rooms[index].shift
	world.scale = Vector2(zoom, zoom)
	world.position = camera_pos(index)

## Lauf N15: Maßstab und Lage des Raums, mit Platz für den Tipp, den er zeigen kann. Der Platz bleibt
## auch, wenn der Tipp schon gesehen ist: Ein Raum liegt immer gleich.
func _frame_room(room: RoomView) -> void:
	var view := get_viewport_rect().size
	var ids := PackedStringArray(room.data.notes)
	ids.append_array(rule_notes(room.data))
	var tip_bottom := 0.0
	for id in ids:
		if Notes.tip(id) != "":
			tip_bottom = maxf(tip_bottom, hud.tip_bottom(view, Notes.tip(id)))
	room.frame(view, tip_bottom)

## Bildschirmposition -> Feldkoordinate (die Koordinaten von `grid`).
func to_field(screen: Vector2) -> Vector2:
	var center := get_viewport_rect().size * 0.5
	return center + (screen - _room_shift() - center) / zoom

## Feldkoordinate -> Bildschirmposition.
func to_screen(field: Vector2) -> Vector2:
	var center := get_viewport_rect().size * 0.5
	return center + (field - center) * zoom + _room_shift()

## Bildschirmposition der Mitte einer Zelle des aktuellen Raums (für Tests).
func cell_screen(cell: Vector2i) -> Vector2:
	return to_screen(grid.cell_center(cell))

## Lauf R1, A16: Die Zelle, die unter einem Feldpunkt zu SEHEN ist. Auf einem
## Koi (44 px), einem Schiff, einem Frosch und am Haken sind Inky und alles in
## der Säule tiefer gezeichnet als ihre Zelle (cargo_drop): Auf dem Koi liegt
## schon die Bildmitte in der Zelle des Koi darunter. Getippt wird auf das
## Bild. Sonst, und über den Figuren, gilt die Zelle des Rasters.
func cell_under(field: Vector2) -> Vector2i:
	var cell := grid.world_to_cell(field)
	if state == null:
		return cell
	for c: Vector2i in [cell, cell + Vector2i.UP]:
		if c != state.player and PuzzleRules.obj_at(state, c) == "":
			continue
		var r := grid.cell_rect(c)
		r.position.y += cargo_drop(c)
		if r.has_point(field):
			return c
	return cell

## Die Figur, die JETZT unter einem Feldpunkt zu sehen ist, auch mitten in
## einer Bewegung: {"kind": "inky"}, {"kind": "echo", "node": EchoSprite} oder
## {}. Liegen zwei übereinander, zählt die nähere.
func figure_at(field: Vector2) -> Dictionary:
	var out: Dictionary = {}
	if state == null or rooms.is_empty():
		return out
	var best := PuzzleGrid.CELL_SIZE * 0.5
	var room := current_room()
	for n: EchoSprite in room.echo_sprites():
		if not room.holds_echo(n):
			continue  # zerfließt gerade
		var off := field - n.position - Vector2(0, float(n.get_meta("sink", 0.0)) + float(n.get_meta("ride", 0.0)))
		var d := maxf(absf(off.x), absf(off.y))
		if d < best:
			best = d
			out = {"kind": "echo", "node": n}
	var me := field - (player_drawn() - room.position)   # sinkt während der Fahrt noch ein
	if player_node.visible and maxf(absf(me.x), absf(me.y)) < best:
		out = {"kind": "inky"}
	return out

## Weltposition einer Zelle des aktuellen Raums (für Player und Effekte).
func cell_pos(cell: Vector2i) -> Vector2:
	return current_room().cell_center(cell)

func level_name() -> String:
	if manifest.display_name != "":
		return Lang.t_or("LEVEL_" + manifest.id.to_upper(), manifest.display_name)
	if rooms.size() == 1 and rooms[0].data.display_name != "":
		return rooms[0].data.display_name
	return manifest.id

# ---------------------------------------------------------------- Aufbau

func _build_scene(room_data: Array[PuzzleLevelData]) -> void:
	if theme_override_world > 0:
		theme_res = WorldTheme.for_level("w%02d_01" % theme_override_world)
	else:
		theme_res = WorldTheme.for_level(manifest.id)
	_build_background()

	# Alle Räume nebeneinander; die "Kamera" ist die Verschiebung von `world`.
	world = Node2D.new()
	world.name = "World"
	add_child(world)
	var view := get_viewport_rect().size
	var pitch := view.x + ROOM_GAP
	for i in room_data.size():
		var room := RoomView.new()
		room.name = "Room%d" % i
		room.position = Vector2(pitch * float(i), 0.0)
		world.add_child(room)
		room.setup(self, i, room_data[i], theme_for_look(room_data[i].appearance()), view)
		rooms.append(room)
		var lk := room_data[i].appearance()
		if lk > 0 and not look_backdrops.has(lk):
			look_backdrops[lk] = _add_backdrop(theme_for_look(lk), true)
			(look_backdrops[lk] as LevelBackdrop).visible = false
	# Welt 3 (Lauf T4 B3): Knitterfalten je Versuch, über allen Hintergründen,
	# unter den Räumen.
	var _has_fold_skin := false
	for d in room_data:
		_has_fold_skin = _has_fold_skin or d.skin == Crumple.LOOK
	if theme_res.look == Crumple.LOOK or _has_fold_skin:
		crumple = Crumple.CrumpleLayer.new()
		crumple.scene = self
		add_child(crumple)
		if room_data.size() > 1:
			Crumple.warm()

	fx = LevelFx.new()
	fx.setup(self, world)
	add_child(fx)
	player_node = PlayerBody.new()
	player_sprite = _build_player_sprite()
	player_scale = player_sprite.scale
	_sprite_rest = player_sprite.position
	player_node.add_child(player_sprite)
	world.add_child(player_node)
	(player_node as PlayerBody).scene = self
	effects = Node2D.new()
	effects.name = "Effects"
	world.add_child(effects)
	world.move_child(fx.air, -1)
	if theme_res.scroll_wipe:
		wipe = ScrollWipe.new()
		(wipe as ScrollWipe).scene = self
	elif theme_res.rain_wipe:
		wipe = RainWipe.new()   # Welt 4: Regenvorhang von oben
	elif theme_res.fold_wipe:
		wipe = FoldWipe.new()   # Welt 3: das Blatt klappt zerknittert auf und zu
		(wipe as FoldWipe).scene = self
	else:
		wipe = InkWipe.new()
	wipe.name = "Wipe"
	add_child(wipe)
	# Lauf N14 (C): Räume mit `skin` (andere Optik) wechseln mit dem Wischer ihrer Welt.
	_skin_rooms = false
	for d in room_data:
		_skin_rooms = _skin_rooms or (d.skin > 0 and d.skin != N7Stil.welt_of(theme_res))
	if _skin_rooms:
		var sw := WipeSwitch.new()
		sw.scene = self
		sw.own = wipe
		sw.own_world = N7Stil.welt_of(theme_res)
		wipe.ink_world = sw.own_world
		sw.name = "WipeSwitch"
		add_child(sw)
		wipe = sw

	anim = LevelAnimator.new()
	anim.scene = self
	add_child(anim)
	input = LevelInput.new()
	input.scene = self
	add_child(input)

	hud = LevelHud.new()
	hud.layer = 2   # über der Schriftrolle (ScrollWipe, 1)
	add_child(hud)
	hud.build(level_name(), rooms.size(), _has_drop)
	hud.set_world(_hud_world(room_data[0] if not room_data.is_empty() else null))
	hud.menu_pressed.connect(hud.open_pause)
	hud.leave_pressed.connect(_leave_to_map)
	hud.note_pressed.connect(func() -> void:
		if TestMode.available() and state != null:
			hud.open_note(PlaytestNotes.snapshot(self)))
	hud.help_pressed.connect(_toggle_notes)
	hud.continue_pressed.connect(_continue)
	hud.map_pressed.connect(_continue_to_map)
	hud.undo_pressed.connect(undo)
	hud.restart_pressed.connect(restart_level)
	hud.again_pressed.connect(replay_level)
	hud.solution_pressed.connect(show_solution)
	hud.demo_tapped.connect(end_solution)
	hud.skin_worn.connect(sync_player_skin)
	Ink.changed.connect(_on_ink_changed)
	GameState.changed.connect(_update_tremble)   # „Bewegung reduzieren“ umgestellt

## Welt-Hintergrund (Ebenen, Boss-Ebene, Parallaxe): LevelBackdrop.
func _build_background() -> void:
	backdrop = _add_backdrop(theme_res, false)

func _add_backdrop(t: WorldTheme, plain: bool) -> LevelBackdrop:
	var b := LevelBackdrop.new()
	b.name = "Backdrop" if not plain else "BackdropLook"
	b.scene = self
	b.theme_res = t
	b.plain = plain
	add_child(b)
	return b

## Thema eines Raums: `look: n` (Lauf T3, B2) und `skin: n` (Lauf T4 B, das
## Bonuslevel von Welt 3 in der Optik von Welt 2) zeichnen ihn wie Welt n. Das
## Gefühl von Welt 2 (`WorldTheme.wut`) hängt am Thema des Raums: Es kommt mit.
func theme_for_look(look: int) -> WorldTheme:
	if look <= 0:
		return theme_res
	return WorldTheme.for_level("w%02d_01" % look)

## Lauf N7, Teil 5: Welt, deren Farben Levelkarte und runde Knöpfe tragen: die Optik des
## Raums (`skin`, `look`), sonst die eigene Welt des Levels.
func _hud_world(d: PuzzleLevelData) -> int:
	var lk := d.appearance() if d != null else 0
	if lk > 0:
		return lk
	return clampi(Notes.world, 1, 5)

## Der Hintergrund des aktuellen Raums ist sichtbar, die anderen nicht.
func _show_backdrop() -> void:
	if look_backdrops.is_empty():
		return
	var lk := data.appearance() if data != null else 0
	backdrop.visible = not look_backdrops.has(lk)
	for k: int in look_backdrops:
		var b: LevelBackdrop = look_backdrops[k]
		b.visible = k == lk
		b.jump()
	backdrop.jump()

## Player als AnimatedSprite2D aus den A3-Strips (tools/dev/make_player_anim.py).
## Die Animationen sind rein kosmetisch: Aktionen tweenen die Node-Position mit
## fester Dauer, eine längere Animation wird schlicht abgeschnitten — niemals
## verzögert eine Animation die Aktion. Ohne Strips: ein Frame inky_idle.
func _build_player_sprite() -> AnimatedSprite2D:
	var spr := AnimatedSprite2D.new()
	# Lauf N6: Neun Leben hat eigene Streifen (InkySprite.fill_frames); Figur, Fußlinie und Maßstab bleiben die von Inky.
	spr.sprite_frames = SpriteFrames.new()
	var meta := InkySprite.fill_frames(spr.sprite_frames, Skins.current_id())
	spr.set_meta("pad", int(meta.get("pad", 0)))
	var frame_h := float(meta.get("frame_h", 0))
	var char_h := float(meta.get("char_h", frame_h))
	if frame_h == 0.0 or not spr.sprite_frames.has_animation("idle"):
		# Fallback ohne Anim-Strips: ein Frame inky_idle
		var sf2 := SpriteFrames.new()
		sf2.add_animation("idle")
		var ptex := load(PLAYER_TEX) as Texture2D
		sf2.add_frame("idle", ptex)
		spr.sprite_frames = sf2
		frame_h = float(ptex.get_height()) if ptex != null else PuzzleGrid.CELL_SIZE
	if char_h <= 0.0:
		char_h = frame_h
	# Die FIGUR (nicht der Frame samt Splatter-Rand) nimmt rund eine volle
	# Zellhöhe ein — sie ist das einzige, was der Spieler verfolgt.
	# Runde 5, F3: Die Figur ist 80 % einer Zelle hoch und steht auf dem
	# Boden. Eine volle Zelle ist damit sichtbar größer als Inky.
	var sc := PuzzleGrid.CELL_SIZE * INKY_HEIGHT / char_h * Skins.height_k(Skins.current_id())   # N12: Alter Gefährte ist größer gezogen
	spr.scale = Vector2(sc, sc)
	spr.position = Vector2(0, PuzzleGrid.CELL_SIZE * 0.5 - frame_h * sc * 0.5)
	# Einmal-Animationen (jump/land) laufen in den Idle zurück; der Tod wird
	# vom Sofort-Reset beendet, Loops (idle/run/fall) feuern das Signal nicht.
	spr.animation_finished.connect(func() -> void:
		if spr.animation != "death":
			spr.speed_scale = 1.0
			play_anim("idle"))
	spr.play("idle")
	_dress_player(spr)
	return spr

## Zieht Inky im Raum den gewählten Skin an: Material, Merkmale dieser Welt (Ebene
## über dem Skin) und Effekte des Skins (Rauch, Wolke ...), in dieser Reihenfolge.
func _dress_player(spr: AnimatedSprite2D) -> void:
	var id := Skins.current_id()
	InkySprite.dress(spr, id)
	InkyTraits.attach(spr, _world_number(),
		LevelCatalog.number_of(manifest.id) if manifest != null and manifest.id.begins_with("w") else 0)
	SkinFx.attach(spr, id, self)
	spr.set_meta("skin_id", id)
	EchoSkin.warm()   # Lauf N3: die Echos im Stil des Skins rechnen, bevor das erste geworfen wird

## Lauf S2, A2: Wechselt der Skin im laufenden Level (Siegbildschirm), zieht Inky im
## Raum nach: altes Material, Merkmale und Effekt weg, neue dran. Nichts, wenn gleich.
func sync_player_skin() -> void:
	if player_sprite == null or not is_instance_valid(player_sprite):
		return
	var id := Skins.current_id()
	if str(player_sprite.get_meta("skin_id", "")) == id:
		return
	for child_name: String in ["Effekt", "Merkmale"]:
		var old := player_sprite.get_node_or_null(child_name)
		if old != null:
			player_sprite.remove_child(old)
			old.queue_free()
	player_sprite.remove_meta("skin_fx")
	# Lauf N6: Eigene Streifen (Neun Leben) kommen und gehen mit dem Skin; Mittelpunkt, Fußlinie und Maßstab bleiben.
	var was := str(player_sprite.get_meta("skin_id", ""))
	if Skins.strips_dir(was) != Skins.strips_dir(id):
		var frames := SpriteFrames.new()
		var meta := InkySprite.fill_frames(frames, id)
		player_sprite.sprite_frames = frames
		player_sprite.set_meta("pad", int(meta.get("pad", 0)))
		player_sprite.play("idle")
	_dress_player(player_sprite)

## Kosmetik-Umschalter — existiert die Animation nicht, bleibt die aktuelle.
func play_anim(anim_name: String) -> void:
	if not player_sprite.sprite_frames.has_animation(anim_name) \
			or player_sprite.animation == anim_name:
		return
	# Gesten-Animationen (Wurf, Auffangen) laufen zu Ende, auch wenn die
	# Aktion längst fertig ist: Ein bloßes "zurück in den Idle" bricht sie
	# nicht ab. Jede andere Animation (Laufen, Springen, Fallen) tut es sofort.
	if anim_name == "idle" and player_sprite.is_playing() \
			and GESTURE_ANIMS.has(player_sprite.animation):
		return
	player_sprite.speed_scale = 1.0
	player_sprite.play(anim_name)

const GESTURE_ANIMS := [&"throw", &"suck"]

## Spielt eine Einmal-Animation von `from_frame` an, auch wenn sie schon
## läuft (zwei Würfe hintereinander). Rückgabe false: Der Skin hat sie nicht.
func play_once(anim_name: String, from_frame: int = 0, speed: float = 1.0) -> bool:
	if not player_sprite.sprite_frames.has_animation(anim_name):
		return false
	player_sprite.speed_scale = speed
	player_sprite.play(anim_name)
	player_sprite.set_frame_and_progress(from_frame, 0.0)
	return true

## Punkt (x, y) im 96er-Bild von Inkys Strip als Weltposition, gespiegelt,
## wenn Inky nach links schaut (Abwurfpunkt, Auffangpunkt).
func player_art_point(px: Vector2) -> Vector2:
	var off := (px - Vector2(48, 48)) * player_sprite.scale
	return player_node.position + player_sprite.position + off

## Lauf W1, D: Wo `player_art_point(px)` liegt, wenn Inky in `cell` im Stand `s` ruht und nach `dir`
## schaut (Vorplanung: gleiche Rechnung, ohne die laufende Animation abzuwarten).
func rest_art_point(px: Vector2, cell: Vector2i, s: PuzzleState, dir: int) -> Vector2:
	var at := cell_pos(cell)
	var sink := _sink_goal(0.0, at, s)
	var sc := Vector2(absf(player_scale.x) * InkySprite.scale_sign(dir), player_scale.y)
	var off := (px - Vector2(48, 48)) * sc
	return at + (_sprite_rest + Vector2(0, sink) + Vector2.ZERO) + off

## Inky schaut in Richtung `dir` (+1 rechts, -1 links; 0 = bleibt). Wie
## herum die Quellgrafik steht, weiß nur InkySprite.
func set_facing(dir: int) -> void:
	if dir != 0:
		_facing = dir
	InkySprite.face(player_sprite, _facing)

## Wohin Inky gerade sichtbar schaut (+1 rechts, -1 links) — abgelesen am
## Sprite, nicht an der Absicht. Nur lesend (Tests).
func facing() -> int:
	return InkySprite.facing_of(player_sprite)

# ---------------------------------------------------------------- Räume

## Lauf N14 (C): Räume mit `skin` spielen die Musik und die Klänge der Welt, deren Optik sie tragen; Räume ohne
## `skin` die der eigenen Welt (nur in Levels, die überhaupt einen fremden `skin` haben, sonst bleibt alles wie vor N14).
var _skin_rooms := false
func _play_room_music() -> void:
	if not _skin_rooms or data == null or Notes.world <= 0:
		return
	var w := data.skin if data.skin > 0 else Notes.world
	SoundBank.set_world(w)
	Music.play_world(w)

## Macht Raum `index` zum aktuellen und setzt seinen frischen Zustand.
## Bricht keine Animation ab und stellt den Player nicht um — das macht der
## Aufrufer (Start, Reset oder Kamerafahrt).
func _enter_room(index: int) -> void:
	room_index = index
	var room := rooms[index]
	data = room.data
	grid = room.grid
	_undo.clear()
	_moves = []
	state = PuzzleRules.initial_state(data)
	_initial_key = state.key()
	if arcs != null:
		arcs.clear()
	room.clear_objects()
	_show_backdrop()
	_play_room_music()
	# Ein anderer Raum: Die Knitterfalten sind weg.
	attempts = 0
	if crumple != null:
		crumple.set_count(0)
		crumple.set_shown(Crumple.applies(self))
	# Lauf T2: Im Abschlussraum der Trauer (`end: dark`) ist es still.
	SoundBank.hush = data.end_dark
	Ink.set_budget(data.ink)
	hud.set_par(data.par, LevelCatalog.has_thrifty(manifest.id))
	hud.set_world(_hud_world(data))
	hud.solution_ok = SolutionPlayer.has(data.id)
	sync_board()
	_update_hud()
	_introduce_room()
	# Lauf N3 (B, Teil 4): Die Heftseite des Levels ist gefunden, sobald sein erster Raum geöffnet ist.
	if MapPages.applies_to(manifest.id):
		GameState.mark_page(manifest.id)
	room_entered.emit(index)

# ---------------------------------------------------------------- Tutorial

## Erklärkarten des Raums: beim ERSTEN Betreten erscheinen sie von selbst
## (und der Raum führt, wenn er eine `demo`-Zelle hat, seine Sache vor). Sie
## verschwinden mit der ersten Aktion und sind über das Fragezeichen
## jederzeit wieder da.
func _introduce_room() -> void:
	_offer_tip()
	var rules := rule_notes(data)
	hud.set_rules(rule_labels(data))
	hud.help_button.visible = not (data.notes.is_empty() and rules.is_empty())
	var fresh := rules != _announced_rules
	_announced_rules = rules
	for id in data.notes:
		fresh = fresh or not GameState.note_seen(id)
	if not fresh or (data.notes.is_empty() and rules.is_empty()):
		hud.show_notes(PackedStringArray())
		return
	_show_notes()
	if data.demo_cell.x >= 0:
		anim.demo_fall(current_room(), data.demo_cell)

## Lauf T3, A2.1: der Tipp oben in der Mitte. Hat eine Karte des Raums in
## notes.json ein Feld `tip`, steht der Text beim ersten Betreten des Raums
## da (je Spielstand einmal, Merker TIP_FLAG), bis der Spieler den Raum
## verlässt oder das Verlangte getan hat (`tip_done`, siehe _tip_events).
## Ein Neustart des Levels, der wieder in denselben Raum führt, nimmt ihn
## nicht weg.
const TIP_FLAG := "_tipp_%s"
var _tip_id := ""
var _tip_room := -1

func _offer_tip() -> void:
	if _tip_id == "" or _tip_room != room_index:
		_tip_id = ""
		_tip_room = room_index
		var ids := PackedStringArray(data.notes)
		for id in rule_notes(data):
			if not ids.has(id):
				ids.append(id)
		for id in ids:
			if Notes.tip(id) != "" and not GameState.note_seen(TIP_FLAG % id):
				GameState.mark_note(TIP_FLAG % id)
				_tip_id = id
				break
	hud.set_tip(Notes.tip(_tip_id) if _tip_id != "" else "")

## Welcher Tipp gerade steht ("" = keiner; Tests).
func tip_id() -> String:
	return _tip_id

## Die Ereignisse einer Aktion: Hat der Spieler getan, was der Tipp verlangt,
## ist er weg. `tip_done` der Karte: "push_wet" = ein nasses Echo geschoben.
## Ohne `tip_done` bleibt der Tipp, bis der Raum verlassen ist.
func _tip_events(events: Array) -> void:
	SilentScene.note_events(self, events)   # Lauf T6, B7: Auslöser „ereignis:…“
	if _tip_id == "":
		return
	var want := Notes.tip_done(_tip_id)
	for e: Dictionary in events:
		if want == "push_wet" and str(e["t"]) == "push" and str(e.get("kind", "")) == "w":
			_tip_id = ""
			hud.set_tip("")
			return

## Karten für Raumregeln, die vom Standard abweichen. Sie hängen an den
## Header-Werten, nicht an `note:`: kein Raum kann sie vergessen.
static func rule_notes(d: PuzzleLevelData) -> PackedStringArray:
	var out := PackedStringArray()
	if d.radius != 3:
		out.append("wurfweite")
	if d.wind > 0:
		out.append("wind_rechts")
	elif d.wind < 0:
		out.append("wind_links")
	if d.wet_forever:
		out.append("dauernass")
	# Lauf T4 B3: Der Ausgang hängt in der Luft (A2.3), er trägt trotzdem.
	if exit_floorless(d):
		out.append("ausgang_luft")
	# Lauf T4 B3: Der Frosch taucht nach seinen Würfen ab (`frog_uses`).
	if d.frog_uses > 0:
		out.append("frosch_muede")
	return out

## Lauf T4 B3 (Regel A2.3): Hängt der Ausgang in der Luft, steht also darunter
## nichts Festes und nichts, was von selbst fest wird (Faltboden, Tür, Leiter)?
## Dann zählt er, wenn Inkys eigene Bewegung darin endet; das sieht der
## Spieler nicht von selbst. Gilt für den normalen Ausgang `E`.
static func exit_floorless(d: PuzzleLevelData) -> bool:
	if d.exit_cell.x < 0:
		return false
	var below := d.exit_cell + Vector2i.DOWN
	if not d.in_bounds(below):
		return false
	var ch := d.at(below)
	# Faltboden und Seidenpapier tragen vielleicht jetzt, aber nicht sicher am Ende
	# (die Platte lässt los, das Papier reißt): Dort hilft der Tipp auch.
	if "UWpu".contains(ch):
		return true
	return not "DFH".contains(ch) and not PuzzleRules.is_solid(d, PuzzleRules.initial_state(d), below)

static func rule_labels(d: PuzzleLevelData) -> PackedStringArray:
	var out := PackedStringArray()
	if d.radius != 3:
		out.append(Lang.t("RULE_RANGE") % d.radius)
	# Lauf E: keine Windpfeile mehr, auch nicht in der Regelzeile
	if d.wind > 0:
		out.append(Lang.t("RULE_WIND_R"))
	elif d.wind < 0:
		out.append(Lang.t("RULE_WIND_L"))
	if d.wet_forever:
		out.append(Lang.t("RULE_WET_FOREVER"))
	elif d.wet_on and d.wet_actions != 2:
		out.append(Lang.t("RULE_DRIES") % d.wet_actions)
	return out

## Merker im Spielstand: Inky hat sich schon einmal aufgelöst.
const DISSOLVED_FLAG := "_aufgeloest"

func _show_notes(extra := PackedStringArray()) -> void:
	var ids := PackedStringArray(data.notes)
	for id in extra:
		if not ids.has(id):
			ids.append(id)
	for id in rule_notes(data):
		if not ids.has(id):
			ids.append(id)
	hud.show_notes(ids)
	for id in ids:
		GameState.mark_note(id)

func _toggle_notes() -> void:
	if hud.notes_visible():
		hud.hide_notes()
		return
	_show_notes()
	if data.demo_cell.x >= 0 and not _busy:
		anim.demo_fall(current_room(), data.demo_cell)

func _place_player() -> void:
	player_node.position = cell_pos(state.player)
	player_node.scale = Vector2.ONE
	player_node.visible = true
	player_sprite.modulate = Color(1, 1, 1, _ink_alpha())
	player_sprite.scale = player_scale
	player_sprite.speed_scale = 1.0
	player_sprite.play("idle")
	_snap_stand()
	_update_tremble()

## Deterministischer Raum-Reset ohne Szenenreload: Zustand neu aus den
## Raumdaten, dynamische Nodes weg, fertig. Der Undo-Stapel bleibt, damit
## auch ein Reset (oder ein Tod) nur einen Tipp kostet.
func _reset_room() -> void:
	PinselArt.finish_reform(self)
	input.clear()
	anim.cancel()
	_busy = false
	current_room().clear_objects()
	state = PuzzleRules.initial_state(data)
	arcs.clear()
	_moves = []
	_facing = 1
	Ink.set_budget(data.ink)
	_place_player()
	set_facing(1)
	sync_board()
	_update_hud()
	PinselArt.reform(self)   # Welt 5: Inky formt sich neu (`tod_tusche` rückwärts)

## Restart-Button: der aktuelle Raum beginnt neu. Nach dem Level-Ende
## beginnt das ganze Level neu.
func restart_level() -> void:
	if _transitioning or demo_active:
		return
	if level_done:
		replay_level()
		return
	if state == null:
		return
	if not state.dead and not state.won and state.key() != _initial_key:
		_push_undo(state.clone())
	SoundBank.play("restart")
	if EmberArt.wut(self):
		_burn_restart()
	if state.dead or state.key() != _initial_key:
		_new_attempt()
	_reset_room()

## Welt 2 (Lauf T3, B3): Das alte Bild brennt vom Rand her weg, darunter
## steht der frische Raum sofort (EmberArt.BurnWipe). Ohne Fenster (headless)
## gibt es kein Bild des letzten Frames; dann brennt ein leeres Blatt weg.
var burn_wipes := 0

func _burn_restart() -> void:
	var old := get_node_or_null("BurnWipe")
	if old != null:
		old.name = "BurnWipeAlt"
		old.queue_free()
	var img: Image = null
	if DisplayServer.get_name() != "headless":
		var tex := get_viewport().get_texture()
		if tex != null:
			img = tex.get_image()
	var w := EmberArt.BurnWipe.new()
	add_child(w)
	w.start(img, get_viewport_rect().size)
	burn_wipes += 1

## Ein Versuch ist zu Ende (Neustart nach einem Zug, Tod): In Welt 3 legt sich
## die nächste Knitterebene über den Hintergrund, höchstens zwölf.
func _new_attempt() -> void:
	attempts = mini(attempts + 1, Crumple.COUNT)
	if crumple != null and attempts > crumple.count():
		crumple.set_count(attempts, true)
		SoundBank.play("crumple")

## Level von vorn (nach dem Level-Ende): Raum 1, frische Sterne-Zählung.
func replay_level() -> void:
	hud.close_win_overlay()
	sync_player_skin()
	level_done = false
	_transitioning = false
	run_thrifty = true
	run_drop = false
	run_secret = false
	_left_via_secret = false
	GameState.clear_run(manifest.id)
	anim.cancel()
	apply_camera(0)
	_enter_room(0)
	_reset_room()

## Lauf Playtest: Die Mitschrift der Aktionen seit Raumbeginn (nur lesen).
func move_log() -> Array:
	return _moves.duplicate()

## Nimmt die letzte Aktion zurück — beliebig oft, bis zum Raumanfang. Auch
## mitten in einer Animation, nach einem Tod oder nach einem Restart.
## Sterne beeinflusst das nicht: der Peak gehört zum Zustand.
func undo() -> void:
	if _transitioning or level_done or state == null or demo_active:
		return
	if _undo.is_empty():
		return
	PinselArt.finish_reform(self)
	input.clear()
	anim.cancel()
	_busy = false
	state = _undo.pop_back()
	arcs.mark()
	_moves = (state.get_meta("mv", []) as Array).duplicate()
	SoundBank.play("undo")
	current_room().sync_objects(state, false)
	Ink.budget = PuzzleRules.budget_of(data, state)
	Ink.report(state.spent)
	_place_player()
	set_facing(_facing)
	sync_board()
	_update_hud()

# ---------------------------------------------------------------- Lösung zeigen (Lauf N5, Teil 3)

## Lauf N15, C: Die Züge laufen mit den normalen Animationen im Tempo des Spiels. Ruhe vor dem ersten Zug,
## Pause nach jedem Zug, vor Wurf und Einsaugen zusätzlich eine Pause mit Ring auf dem Ziel; am Ende steht
## der gelöste Raum noch kurz.
const DEMO_REST := 1.0
const DEMO_PAUSE := 0.6
const DEMO_CAST := 0.4
const DEMO_END := 0.9
var demo_active := false
var _demo_id := 0

## Pausenmenü „Lösung zeigen“: Der Raum startet neu, dann spielt Inky die gespeicherte Lösung Zug für
## Zug vor. Eingaben sind gesperrt, ein Tipp beendet es. Gespeichert wird nichts: Weder Sterne, Fortschritt,
## Merker noch Statistik; eingesammelte Tropfen und Fetzen gelten nur für das Vorspielen. Danach steht der
## Raum wieder am Anfang. `_room_won` und `_finish_action` laufen dabei nie.
func show_solution() -> void:
	if demo_active or _transitioning or level_done or state == null or data == null:
		return
	var acts := SolutionPlayer.actions(data.id)
	if acts.is_empty():
		return
	hud.close_pause()
	_run_demo(acts)

func _run_demo(acts: Array) -> void:
	demo_active = true
	_demo_id += 1
	var my := _demo_id
	hud.set_demo(true)
	input.clear()
	_undo.clear()
	_reset_room()
	_busy = true
	anim.relax()
	await _demo_wait(DEMO_REST, my)
	var i := 0
	var ok := true
	while ok and i < acts.size() and my == _demo_id:
		if i > 0:
			await _demo_wait(DEMO_PAUSE, my)
		if my != _demo_id:
			return
		var action: Array = acts[i]
		if str(action[0]) == "m" or str(action[0]) == "c":
			ok = await _demo_step(action, my)
		else:
			_demo_ring(Vector2i(int(action[1][0]), int(action[1][1])))
			await _demo_wait(DEMO_CAST, my)
			if my != _demo_id:
				return
			ok = await _demo_cast(action, my)
		i += 1
		if my == _demo_id and (state.won or state.dead):
			break
	if my != _demo_id:
		return
	if state.won:
		await _demo_wait(DEMO_END, my)
	if my == _demo_id:
		end_solution()

func _demo_wait(seconds: float, my: int) -> void:
	if my != _demo_id:
		return
	await get_tree().create_timer(seconds).timeout

## Das Ziel des nächsten Wurfs (oder Einsaugens) leuchtet kurz auf. Liegt bei den Effekten: Abbrechen
## (`anim.cancel`) räumt ihn mit weg.
func _demo_ring(cell: Vector2i) -> void:
	var ring := DemoRing.new()
	ring.name = "DemoRing"
	ring.time = DEMO_CAST
	ring.position = current_room().cell_center(cell)
	effects.add_child(ring)

## Ein Schritt oder eine Sprosse, wie ein Tipp auf das Nachbarfeld.
func _demo_step(action: Array, my: int) -> bool:
	var before := state.clone()
	var ev: Array
	if str(action[0]) == "m":
		ev = PuzzleRules.apply_move(data, state, int(action[1]))
		if not ev.is_empty():
			set_facing(int(action[1]))
	else:
		ev = PuzzleRules.apply_climb(data, state, int(action[1]))
	if ev.is_empty():
		return false
	arcs.mark()
	anim.before_state = before
	await anim.play(ev)
	if my != _demo_id:
		return false
	if not state.dead:
		play_anim("idle")
	sync_board()
	_update_hud()
	anim.relax()
	return not state.dead

func _demo_cast(action: Array, my: int) -> bool:
	var cell := Vector2i(int(action[1][0]), int(action[1][1]))
	var snapshot := state.clone()
	var events: Array
	if str(action[0]) == "t":
		events = PuzzleRules.apply_throw(data, state, cell)
	else:
		set_facing(signi(cell.x - state.player.x))
		events = PuzzleRules.apply_suck(data, state, cell)
	if events.is_empty():
		return false
	arcs.mark()
	anim.before_state = snapshot
	await anim.play(events)
	if my != _demo_id:
		return false
	if not state.dead:
		play_anim("idle")
	sync_board()
	_update_hud()
	anim.relax()
	return not state.dead

## Ende des Vorspielens (am Ende der Lösung oder durch einen Tipp): Der Raum steht wieder am Anfang.
func end_solution() -> void:
	if not demo_active:
		return
	demo_active = false
	_demo_id += 1
	hud.set_demo(false)
	_undo.clear()
	_reset_room()
	_busy = false
	anim.relax()
	input.on_idle()

## Vom Animator nach der Todesanimation: nur der aktuelle Raum beginnt neu.
func on_death() -> void:
	_new_attempt()
	fx.keep_death = true
	_reset_room()
	fx.keep_death = false
	# Das erste Auflösen überhaupt: Die Karte „Das letzte Stück“ kommt noch
	# einmal, egal in welchem Raum (Regie zu Runde 6, Phase 1).
	if anim.last_death == "dissolve" and not GameState.note_seen(DISSOLVED_FLAG):
		GameState.mark_note(DISSOLVED_FLAG)
		_show_notes(PackedStringArray(["letztes"]))
		return
	# Im Einführungsraum einer Sache gestorben: die Karte kommt noch einmal.
	if not (data.notes.is_empty() and rule_notes(data).is_empty()):
		_show_notes()

func on_drop_collected() -> void:
	_update_hud()

func _update_hud() -> void:
	# Nach dem Level-Ende sind alle Räume gefüllt.
	hud.dots.set_state(rooms.size() if level_done else room_index,
		run_drop or (state != null and state.drop))
	hud.set_undo_available(not _undo.is_empty())
	_show_ink()

# ---------------------------------------------------------------- Aktionen

## Tap auf eine Bildschirmposition (Tests und Dev-Werkzeuge).
func _on_tap(screen_pos: Vector2) -> void:
	input.tap(screen_pos)

## Lauf T5, 1.1: Ein Tipp (oder eine Sauggeste) auf ein altes Echo. Inky
## schüttelt den Kopf, Ton `reject`; kein Zug, kein Takt, kein Undo-Schritt,
## der Zustand bleibt (PuzzleRules.old_echo_reject). Kein roter Fleck: Rot heißt
## tödlich. Rückgabe: Es war ein altes Echo.
func old_echo_no(cell: Vector2i) -> bool:
	if state == null:
		return false
	var events := PuzzleRules.old_echo_reject(data, state, cell)
	for e: Dictionary in events:
		if str(e["t"]) == "reject":
			SoundBank.play("reject")
			if not _busy:
				anim.shake_head(signi(int(e["at"].x) - state.player.x))
	return not events.is_empty()

## Lauf N5, K: ungültiges Ziel beim Werfen/Zurückholen: kein Text. Der Bogen bleibt kurz blass
## grau gestrichelt stehen, seine Spitze zittert leicht (bei „Bewegung reduzieren“ nicht).
func reject_aim(cell: Vector2i, source: Vector2i, tip: Vector2) -> void:
	current_room().board.flash_invalid(source, tip, cargo_drop(source))
	reject(cell)

func reject(cell: Vector2i) -> void:
	current_room().board.flash_reject(cell)
	# Steht Inky vor einer Wand, die zwei Zellen hoch ist, streckt er sich
	# kurz und gibt auf: Man sieht, dass es an der Höhe liegt.
	if state != null and not _busy and cell.x != state.player.x:
		var dir := 1 if cell.x > state.player.x else -1
		var side := state.player + Vector2i(dir, 0)
		if PuzzleRules.is_solid(data, state, side) \
				and PuzzleRules.is_solid(data, state, side + Vector2i(0, -1)):
			anim.strain(dir)
	SoundBank.play("reject")

func act_step(dx: int) -> void:
	if _busy or state.dead or state.won or level_done:
		return
	if state.boulders.has(state.player + Vector2i(dx, 0)) \
			and PuzzleRules.apply_move(data, state.clone(), dx).is_empty():
		slip(dx)
		return
	act_walk([["m", dx]])

## Auf einen Brocken kommt Inky nicht (Korrektur C6): Er greift hinauf und
## rutscht ab. Keine Aktion: kein Zug, kein Undo, kein Takt, hält nichts auf.
func slip(dir: int) -> void:
	SoundBank.play("reject")
	anim.slip(dir)

## Führt die Aktionsliste des Pathfindings aus: ["m", dx] oder ["c", dy].
## Ein Tap ist EINE rücknehmbare Aktion, egal wie viele Schritte er auslöst.
func _hint_done(kind: String) -> void:
	hud.advance_notes()
	var room := current_room()
	if room.hint != null:
		room.hint.mark_done(kind)

## `slip_dir`: Nach dem Weg rutscht Inky an dem Brocken auf dieser Seite ab.
func act_walk(moves: Array, slip_dir: int = 0) -> void:
	_hint_done("tap")
	_push_undo(state.clone())
	_busy = true
	_walk_async(moves, slip_dir)

func _walk_async(moves: Array, slip_dir: int = 0) -> void:
	var my_run := anim.run_id
	var won: Dictionary = {}
	var acted := false
	for action: Array in moves:
		var ev: Array
		var before := state.clone()
		if action[0] == "m":
			ev = PuzzleRules.apply_move(data, state, action[1])
			if not ev.is_empty():
				set_facing(action[1])
		else:
			ev = PuzzleRules.apply_climb(data, state, action[1])
		if ev.is_empty():
			break
		acted = true
		arcs.mark()
		_moves.append(action.duplicate())
		_tip_events(ev)
		anim.before_state = before
		var w: Dictionary = await anim.play(ev)
		if my_run != anim.run_id:
			return
		if not w.is_empty():
			won = w
		if state.dead or state.won:
			break
	if not acted:
		_undo.pop_back()
	_finish_action(won)
	# Läuft schon die vorgemerkte nächste Aktion, entfällt das Abrutschen.
	if slip_dir != 0 and acted and not _busy and not level_done \
			and state.boulders.has(state.player + Vector2i(slip_dir, 0)):
		slip(slip_dir)

func act_throw(cell: Vector2i) -> void:
	var snapshot := state.clone()
	var events := PuzzleRules.apply_throw(data, state, cell)
	if not events.is_empty():
		arcs.mark()
		_hint_done("throw")
	_run_events(snapshot, events, ["t", cell])

func act_suck(cell: Vector2i) -> void:
	var snapshot := state.clone()
	set_facing(signi(cell.x - state.player.x))
	var events := PuzzleRules.apply_suck(data, state, cell)
	if not events.is_empty():
		arcs.mark()
		_hint_done("suck")
	_run_events(snapshot, events, ["s", cell])

func _run_events(snapshot: PuzzleState, events: Array, move: Array = []) -> void:
	if events.is_empty():
		return
	_push_undo(snapshot)
	if not move.is_empty():
		_moves.append(move)
	_busy = true
	_tip_events(events)
	_run_events_async(events, snapshot)

func _run_events_async(events: Array, before: PuzzleState = null) -> void:
	var my_run := anim.run_id
	anim.before_state = before
	var won: Dictionary = await anim.play(events)
	if my_run != anim.run_id:
		return
	_finish_action(won)

func _finish_action(won: Dictionary) -> void:
	# Lauf T6, B7: Hat die Aktion eine stumme Szene ausgelöst, kommt sie jetzt,
	# vor dem Sieg (Welt 4: als Teil des Siegs).
	if SilentScene.has_pending(self):
		await SilentScene.play_pending(self)
	if state != null and not state.dead:
		play_anim("idle")
	sync_board()
	_update_hud()
	if not won.is_empty():
		_room_won(won)
		return
	_busy = false
	anim.relax()
	input.on_idle()

# ---------------------------------------------------------------- Raum geschafft

## Raum geschafft: Sterne des Durchgangs fortschreiben, Checkpoint setzen und
## zum nächsten Raum fahren — ein kurzer Moment, kein Overlay (E3).
func _room_won(event: Dictionary) -> void:
	var room := current_room()
	_save_picture()
	run_thrifty = run_thrifty and state.peak <= data.par
	run_drop = run_drop or state.drop
	_left_via_secret = bool(event.get("secret", false))
	if event.get("secret", false):
		run_secret = true
		SoundBank.play("secret")
		if manifest.id.begins_with("w"):
			_secret_new = not GameState.has_secret(LevelCatalog.world_of(manifest.id))
			GameState.mark_secret(LevelCatalog.world_of(manifest.id))
	if room_index + 1 >= rooms.size():
		_finish_level()
		return
	SoundBank.play("room_clear")
	# Jeder Raumübergang ist ein Checkpoint — auch über einen App-Neustart.
	GameState.save_run(manifest.id, room_index + 1, run_thrifty, run_drop)
	_transitioning = true
	var next_index := room_index + 1
	var echoes := room.echo_cells(state)
	var done: bool = await anim.room_transition(room, rooms[next_index], echoes,
		func() -> void: _enter_room(next_index))
	_transitioning = false
	if not done:
		return
	_place_player()
	set_facing(1)
	SilentScene.on_enter(self)   # Lauf T6, B7
	_busy = false
	anim.relax()
	input.on_idle()

## Legt einen Undo-Schritt an und merkt die Zugfolge dazu (Notiz-Knopf).
func _push_undo(snapshot: PuzzleState) -> void:
	snapshot.set_meta("mv", _moves.duplicate())
	_undo.append(snapshot)

## Lauf R1, Teil C: Beim ersten Sieg in einem Raum von Welt 5 (`w05_LL_RR`)
## kommt sein festes Stück ins Bild (die Levelauswahl malt es beim Zurückkehren
## ein). Nochmal spielen ändert nichts.
func _save_picture() -> void:
	if data == null or not data.id.begins_with("w%02d_" % PictureSheet.WORLD):
		return
	GameState.mark_piece(data.id)

func _finish_level() -> void:
	level_done = true
	_busy = false
	anim.relax()
	input.clear()
	var room := current_room()
	if room.exit_node != null:
		room.exit_node.pulse()
	var ending := is_final_room()
	if not ending:
		var leave := N12Exit.start(self, room.n7_welt)   # Lauf N12 W (A4): Inky geht, die Karte kommt gleichzeitig
		if leave != null:
			leave.play_alone()
	if not ending:
		SoundBank.play("level_clear")
	var kept := GameState.star_flags(manifest.id)
	_stars_before = kept
	var flags := GameState.complete_level(manifest.id, run_thrifty, run_drop, _left_via_secret)
	level_finished.emit(flags)
	_update_hud()
	if ending:
		_play_end()   # Lauf T5, 4.3: kein Ende-Bildschirm
		return
	hud.show_level_end(level_name(), flags, kept, _has_drop, run_secret,
		Story.scrap_text(manifest.id), manifest.type == "bonus", _left_via_secret and not flags[0])

## Das Ende des Spiels (Lauf N13): der Abspann-Film (AbspannFilm, 90 s, Text und Musik); danach
## die Weltkarte (Übersicht), wohin der Abspann auch vorher geführt hat. Die Musik gehört in
## dieser Zeit dem Film, danach gilt wieder, was für die Karte üblich ist.
var end_scroll: AbspannFilm

func _play_end() -> void:
	# Lauf N15, B: Die Levelauswahl von Welt 5 malt ihr Bild beim nächsten Öffnen fertig (einmal).
	if not _stars_before.is_empty() and not bool(_stars_before[0]) and LevelCatalog.world_of(manifest.id) == MapBerg.WORLD:
		GameState.mark_note(MapBerg.NOTE_OPEN)
	# Lauf T6, B6: Beim ersten Mal kommt vorher die Bildfolge `finale` (Ende von
	# Welt 5).
	if not Story.seen("finale") and not Story.frames("finale").is_empty():
		var seq := StorySequence.play(hud, "finale")
		seq.name = "Finale"
		await seq.finished
	end_scroll = AbspannFilm.play(self, get_viewport_rect().size)
	end_scroll.finished.connect(func(_ok: bool) -> void: _end_done())

func _end_done() -> void:
	WorldMap.open_overview = true
	# Lauf N14: Der Film ist nach Schwarz ausgeblendet, die Karte blendet in 0,8 s auf.
	SceneFade.change_scene_from_black(WorldMap.SCENE, 0.8)

func _leave_to_map() -> void:
	SceneFade.change_scene(WorldMap.SCENE)

## Nach dem Level-Ende: zurück auf die Karte, die die neuen Sterne anfliegen
## lässt und Inky weiterschickt.
func _continue_to_map() -> void:
	WorldMap.pending_result = {"id": manifest.id, "before": _stars_before,
		"secret_new": _secret_new}
	SceneFade.change_scene(WorldMap.SCENE)

## Lauf N5, Teil 2: „Weiter“. Wer das Level über den geheimen Ausgang verlassen hat, kommt
## direkt in das geheime Level seiner Welt; die Karte holt die neuen Sterne nach, wenn er
## von dort zurückkehrt. Sonst wie bisher auf die Karte.
func _continue() -> void:
	var target := secret_target()
	if target == "":
		_continue_to_map()
		return
	WorldMap.pending_result = {"id": manifest.id, "before": _stars_before,
		"secret_new": _secret_new}
	GameState.set_map_pos(LevelCatalog.world_of(target), target)
	next_level_path = LevelCatalog.path_for(target)
	SceneFade.change_scene("res://scenes/puzzle/puzzle_level.tscn")

## Das geheime Level, zu dem „Weiter“ jetzt führt ("" = keines).
func secret_target() -> String:
	if not _left_via_secret or not manifest.id.begins_with("w"):
		return ""
	var bonus := LevelCatalog.bonus_of(LevelCatalog.world_of(manifest.id))
	if bonus == "" or bonus == manifest.id or not LevelCatalog.is_unlocked(bonus):
		return ""
	return bonus

# ---------------------------------------------------------------- Darstellung

## Ein Aufruf für "Zustand hat sich geändert".
func sync_board() -> void:
	if state == null or rooms.is_empty():
		return
	current_room().sync(state, true)
	SilenceSpots.update(self)   # Lauf T6, B8: die Stille hängt am Zustand
	RainArt.sync_inky(self)   # Welt 4: Inkys Regenzähler
	RainArt.sync_push(self)   # Lauf T3: Pfeil am nassen Echo neben Inky

func sync_objects() -> void:
	current_room().sync_objects(state)

func redraw_board() -> void:
	if not rooms.is_empty():
		current_room().board.queue_redraw()

func update_budget_ui() -> void:
	# Tintenfässer können das Budget zur Laufzeit erhöhen
	Ink.budget = PuzzleRules.budget_of(data, state)
	Ink.report(state.spent)

func _ink_alpha() -> float:
	return _ink_alpha_base()

## Lauf T6, A3 / Lauf R1, A8, A12, A14: Blässe. Inky wird heller, je mehr Tinte
## er geworfen hat, in allen Welten wie in Welt 1: bis zur Deckkraft 0,4 (Lauf T6
## hatte Welt 2 bis 5 bei 0,85). Welt 4 hat eine eigene Konstante: Dort muss ein
## blasser Inky vom nassen Echo zu unterscheiden bleiben. Der Raum-Prüfer hat auf
## 0,6 entschieden: Bei 0,4 steht das Echo kräftiger da als Inky.
const PALLOR := 0.4
const PALLOR_W4 := 0.6

static func pallor_floor(world: int) -> float:
	return PALLOR_W4 if world == 4 else PALLOR

func _world_number() -> int:
	if theme_override_world > 0:
		return theme_override_world
	return LevelCatalog.world_of(manifest.id) if manifest != null and manifest.id.begins_with("w") else 0

func _ink_alpha_base() -> float:
	var frac := 0.0 if Ink.budget <= 0 else float(Ink.spent) / float(Ink.budget)
	return lerpf(1.0, pallor_floor(_world_number()), clampf(frac, 0.0, 1.0))

## Von der hergegebenen Tinte der Teil, der als Echo noch dasteht und sich
## zurückholen lässt (festgeklebte Echos nicht: PuzzleRules.can_suck).
func bound_ink() -> int:
	if state == null:
		return 0
	var n := 0
	for group: Dictionary in [state.statues, state.wet]:
		for cell: Vector2i in group:
			if PuzzleRules.is_old_echo(data, state, cell):
				continue   # Lauf T5: ein altes Echo ist keine Tinte und kommt nie zurück
			if data.at(cell) != "t" and data.at(cell) != "v":   # 'v': Löschblatt bindet
				n += 1
	return mini(n, Ink.spent)

## Davon nass: Echos, die noch nicht getrocknet sind (nur sie, nicht die
## festgeklebten; reine Darstellung).
func wet_ink() -> int:
	if state == null:
		return 0
	var n := 0
	for cell: Vector2i in state.wet:
		if data.at(cell) != "t":
			n += 1
	return mini(n, bound_ink())

## Lauf T2: Tinte, die als Echo auf einem Löschblatt 'v' liegt. Sie steht
## noch da, kommt aber nie zurück: eigenes Zeichen in der Kopfzeile.
func blot_ink() -> int:
	if state == null:
		return 0
	var n := 0
	for group: Dictionary in [state.statues, state.wet]:
		for cell: Vector2i in group:
			if data.at(cell) == "v" and not PuzzleRules.is_old_echo(data, state, cell):
				n += 1
	return mini(n, Ink.spent - bound_ink())

## Lauf C, Teil 2: Die Kopfzeile ist die einzige Tintenanzeige im Raum.
func _show_ink() -> void:
	if state == null or hud == null:
		return
	hud.set_ink(Ink.spent, Ink.budget, bound_ink(), wet_ink(), blot_ink())

## Nur noch Inky selbst übrig: der nächste Wurf löst ihn auf.
func last_piece() -> bool:
	return state != null and not state.dead and state.spent >= PuzzleRules.budget_of(data, state)

var _tremble: Tween

func stop_tremble() -> void:
	if _tremble != null:
		_tremble.kill()
		_tremble = null
	if player_sprite != null:
		player_sprite.offset.x = 0.0

func _update_tremble() -> void:
	var want := last_piece() and not ObjectArt.reduced()
	if want and _tremble == null:
		_tremble = create_tween().set_loops()
		_tremble.tween_property(player_sprite, "offset:x", 5.0, 0.05)
		_tremble.tween_property(player_sprite, "offset:x", -5.0, 0.07)
		_tremble.tween_property(player_sprite, "offset:x", 0.0, 0.05)
		_tremble.tween_interval(0.5)
	elif not want:
		stop_tremble()

func is_final_room() -> bool:
	# Der letzte Raum des Abschlusslevels der LETZTEN Welt („Das letzte Stück“).
	return (manifest != null and LevelCatalog.is_finale(manifest.id)
		and room_index == rooms.size() - 1)

## Vom Ink-Signal getrieben (Pillar: Budget am Player selbst — er wird blasser
## und leicht schmaler, je mehr von ihm in der Welt steckt). Die exakte
## Restmenge zeigt die Tropfenreihe in der Kopfzeile (die kleine Leiste unter
## Inky ist seit Lauf C weg). Alpha 1.0..0.35, nie darunter; Tween 0.15 s.
func _on_ink_changed(spent: int, budget: int) -> void:
	_show_ink()
	_update_tremble()
	var frac := 0.0 if budget <= 0 else float(spent) / float(budget)
	var squeeze := lerpf(1.0, 0.88, frac)
	var tw := anim.tween()
	tw.set_parallel(true)
	tw.tween_property(player_sprite, "modulate:a", _ink_alpha(), 0.15)
	# Die Breite läuft über eine Methode, die bei jedem Schritt die AKTUELLE
	# Blickrichtung nimmt: Ein fester Zielwert würde Inky zurückdrehen, wenn
	# er sich während der 0.15 s umdreht (zurückholen, dann sofort loslaufen).
	tw.tween_method(_set_squeeze, absf(player_sprite.scale.x) / absf(player_scale.x), squeeze, 0.15)

func _set_squeeze(v: float) -> void:
	player_sprite.scale.x = absf(player_scale.x) * v * InkySprite.scale_sign(_facing)

# ---------------------------------------------------------------- Stand auf Echo, Brocken, Block

## Ein Echo ist kleiner als seine Zelle (Brocken und Block auch). Damit Inky nicht darüber schwebt, wird
## er auf ihm tiefer GEZEICHNET: Nur das Sprite rückt, der Node
## (Logik, Tipps, Kamera) bleibt auf der Zellmitte.
##
## Der Versatz hängt nur daran, wo Inky gerade gezeichnet ist. Steht er genau
## auf einer Fläche, gilt ihr Versatz. Ist er um `h` Pixel davon entfernt
## (Fall, Klettern), darf der Versatz um h/2 abweichen: So läuft jeder Übergang
## weich mit der Bewegung, und wer vom zerfließenden Echo fällt, sinkt nicht
## erst zurück. Zwischen zwei Spalten wird gemischt.
## Ändert sich der Untergrund unter dem stehenden Inky (px/s).
const SINK_RATE := 400.0

var _sprite_rest := Vector2.ZERO
var _sink := 0.0
## Lauf N16 E: Heben, Senken und Rückenlinie des Koi, auf dem Inky (oder sein Stapel) steht.
var _ride := 0.0
const RIDE_RATE := 40.0

## Versatz, mit dem Inky gerade gezeichnet ist.
func stand_drop() -> float:
	return _sink

## Wo Inky gezeichnet ist (seine Zellmitte samt Versatz).
func player_drawn() -> Vector2:
	return player_node.position + Vector2(0, _sink + _ride)

## Oberkante von Brocken und Schiebeblock unter der Zelloberkante (gemessen an
## den Streifen: Zeile 17 (tools/dev/make_boulder.py) und 12 von 144).
const BOULDER_DROP := PuzzleGrid.CELL_SIZE * 17.0 / 144.0
const BLOCK_DROP := PuzzleGrid.CELL_SIZE * 12.0 / 144.0

## Versatz für jemanden, der auf der Zelle `cell` steht.
func support_drop(cell: Vector2i, as_state: PuzzleState = null) -> float:
	var state := as_state if as_state != null else self.state
	if state == null:
		return 0.0
	if PuzzleRules.is_old_echo(data, state, cell):
		return PinselArt.OLD_TOP * PuzzleGrid.CELL_SIZE + 2.0 + FroschEcho.old_drop() + cargo_drop(cell, as_state)
	if state.statues.has(cell) or state.wet.has(cell):
		return EchoSprite.head_drop() + cargo_drop(cell, as_state)
	if state.boulders.has(cell):
		return BOULDER_DROP + cargo_drop(cell, as_state)
	if state.blocks.has(cell):
		return BLOCK_DROP + cargo_drop(cell, as_state)
	return _carrier_drop(cell, as_state)

## Um so viel tiefer ist das Objekt auf `cell` gezeichnet (Lauf B, Teil 1): so
## viel, wie Schiff, Koi oder Frosch unter seinem Stapel kleiner sind als ihre
## Zelle. Sonst schwebte Fracht über dem Deck.
func cargo_drop(cell: Vector2i, as_state: PuzzleState = null) -> float:
	var state := as_state if as_state != null else self.state
	if state == null:
		return 0.0
	# Lauf T2, 2.1: Ein Echo am Haken hängt 6 px (im 144er-Bild) tiefer, und
	# mit ihm, was darauf steht.
	if not rooms.is_empty() and current_room().has_hook:
		var hook := cell
		while PuzzleRules.obj_at(state, hook) != "":
			if data.at(hook) == "J" and (state.statues.has(hook) or state.wet.has(hook)):
				return RainArt.HOOK_DROP
			hook += Vector2i.DOWN
	if not data.has_new:
		return 0.0
	# Lauf E: Im Pinselpunkt steht das Echo auf dem Sockelstrich seines Bildes,
	# auch über Luft; was darauf steht, steht mit ihm höher.
	if PuzzleRules.is_brush(data.at(cell)):
		return PaperArt.BRUSH_DROP
	var at := cell + Vector2i.DOWN
	while PuzzleRules.obj_at(state, at) != "":
		if PuzzleRules.is_brush(data.at(at)):
			return PaperArt.BRUSH_DROP
		at += Vector2i.DOWN
	return _carrier_drop(at, as_state)

func _carrier_drop(cell: Vector2i, as_state: PuzzleState = null) -> float:
	var state := as_state if as_state != null else self.state
	# Welt 3 und 4: Schiff, Koi und Frosch sind kleiner als ihre Zelle
	# (gemessen an den Streifen, PaperArt). Faltboden, Strich und Bambus
	# sind oben bündig mit der Zelle.
	if data.has_new:
		# Lauf N15 A3: Auf einer waagerechten Ranke steht man auf ihrer Oberkante, nicht auf der Feldoberkante.
		if not state.strokes.is_empty() and PuzzleRules.stroke_at(data, state, cell) == 1:
			return PaperArt.STROKE_DROP
		if state.ships.has(cell):
			return PaperArt.SHIP_DROP
		if not state.koi.is_empty() and PuzzleRules.koi_at(state, cell):
			return PaperArt.koi_drop(current_room().n7_welt if not rooms.is_empty() else 0)
		if PuzzleRules.frog_dir(PuzzleRules.cell_at(data, state, cell)) != 0:
			return PaperArt.FROG_DROP
	return 0.0

## Erlaubter Versatz [von, bis] über der Spalte `col`, wenn Inky auf `pos`
## (Feldkoordinate) ist.
func _sink_window(col: int, pos: Vector2, as_state: PuzzleState = null) -> Vector2:
	var state := as_state if as_state != null else self.state
	var cs := PuzzleGrid.CELL_SIZE
	var cell := Vector2i(col, grid.world_to_cell(pos).y)
	var stand_y := INF
	var drop := 0.0
	while data.in_bounds(cell):
		if PuzzleRules.is_solid(data, state, cell):
			stand_y = grid.cell_center(cell).y - cs
			drop = support_drop(cell, as_state)
			break
		if PuzzleRules.is_ladder(data, state, cell) and support_drop(cell + Vector2i.DOWN, as_state) == 0.0:
			stand_y = grid.cell_center(cell).y   # an der Leiter steht er überall
			break
		cell.y += 1
	if stand_y == INF:
		return Vector2(-cs, cs)
	var slack := absf(stand_y - pos.y) * 0.5
	return Vector2(drop - slack, drop + slack)

func _sink_goal(from: float, at: Vector2 = Vector2.INF, as_state: PuzzleState = null) -> float:
	var pos := (player_node.position if at.x == INF else at) - current_room().position
	var x := (pos.x - grid.origin.x) / PuzzleGrid.CELL_SIZE - 0.5
	var col := floori(x + 0.001)
	var part := x - float(col)
	var win := _sink_window(col, pos, as_state)
	if part > 0.002:
		win = win.lerp(_sink_window(col + 1, pos, as_state), part)
	return clampf(from, win.x, win.y)

## Inky hat sich bewegt (PlayerBody) oder steht (`delta` > 0: gemächlich).
func follow_stand(delta: float = 0.0) -> void:
	if state == null or not player_node.visible:
		return
	var goal := _sink_goal(_sink)
	_set_sink(goal if delta <= 0.0 else move_toward(_sink, goal, SINK_RATE * delta))

func _snap_stand() -> void:
	_set_sink(_sink_goal(0.0))
	follow_ride(-1.0)

func _ride_goal() -> float:
	if state == null or rooms.is_empty() or state.koi.is_empty():
		return 0.0
	var below := state.player + Vector2i.DOWN
	while PuzzleRules.obj_at(state, below) != "":
		if PuzzleRules.is_brush(data.at(below)):
			return 0.0   # der Stapel steht auf dem Sockel eines Pinselpunkts
		below += Vector2i.DOWN
	for koi in current_room().koi_nodes():
		if koi.cell == below:
			return koi.rise()
	return 0.0

## `delta` < 0: ohne Übergang.
func follow_ride(delta: float) -> void:
	var goal := _ride_goal()
	var v := goal if delta < 0.0 else move_toward(_ride, goal, RIDE_RATE * delta)
	if v == _ride:
		return
	_ride = v
	player_sprite.position = _sprite_rest + Vector2(0, _sink + _ride) + _slip

## Versatz des Sprites beim Abrutschen; der Node bleibt stehen.
var _slip := Vector2.ZERO

func set_slip(off: Vector2, tilt: float) -> void:
	_slip = off
	player_sprite.position = _sprite_rest + Vector2(0, _sink + _ride) + off
	player_sprite.rotation = tilt

func _set_sink(v: float) -> void:
	if v == _sink:
		return
	_sink = v
	player_sprite.position = _sprite_rest + Vector2(0, v + _ride) + _slip

## Inkys Node. Meldet jede Bewegung sofort, noch im selben Bild (auch vom Tween),
## damit der Versatz nie ein Bild nachhängt.
class PlayerBody:
	extends Node2D
	var scene: PuzzleLevelScene
	var _moved_to := Vector2.INF

	func _ready() -> void:
		set_notify_local_transform(true)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and scene != null and position != _moved_to:
			_moved_to = position
			scene.follow_stand()

	func _process(delta: float) -> void:
		if scene != null:
			scene.follow_stand(delta)
		scene.follow_ride(delta)

## Tintentropfen-Form (Raum, HUD, Level-Ende): Spitze oben, runder Bauch.
static func draw_drop(ci: CanvasItem, center: Vector2, r: float, color: Color,
		filled: bool) -> void:
	var pts := PackedVector2Array()
	var belly := center + Vector2(0, r * 0.25)
	pts.append(center + Vector2(0, -r * 1.2))
	var a0 := -PI * 0.5 + 0.95
	var a1 := -PI * 0.5 - 0.95 + TAU
	var steps := 16
	for i in steps + 1:
		var a := lerpf(a0, a1, float(i) / float(steps))
		pts.append(belly + Vector2.from_angle(a) * r * 0.78)
	if filled:
		ci.draw_colored_polygon(pts, color)
		ci.draw_arc(belly + Vector2(-r * 0.18, 0), r * 0.4, PI * 0.55, PI * 1.05, 8,
			Color(1, 1, 1, 0.6), maxf(1.5, r * 0.14), true)
	else:
		pts.append(pts[0])
		ci.draw_polyline(pts, color, maxf(1.6, r * 0.2), true)
