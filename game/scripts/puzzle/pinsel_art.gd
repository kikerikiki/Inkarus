class_name PinselArt
extends RefCounted

## Welt 5 „Pinsel“, Darstellung des Gefühls (Lauf T5, Teil 4.2). Alles hier ist
## reine Darstellung; Regeln und Räume kennen es nicht. Das Thema der Welt trägt
## die Kennung `pinsel` (WorldTheme): Ein Raum mit fremdem `skin` hat das nur,
## wenn das fremde Thema es hat.
##
## - Helligkeit: Die Wandfüllung wird von Level 1 (fast schwarz) bis zum
##   Abschluss (hellgrau) heller, in elf Stufen (zwölf Level, elf Schritte).
##   Umrisse, Inky und Striche bleiben schwarz. Das Bonuslevel fällt zurück
##   auf die dunkelste Stufe (Rückfall in die Depression).
## - Wurf: 15 Prozent langsamer. Landung: weich, ohne Stauchen und Wackeln.
## - Tod und Neustart: `tod_tusche` (Inky zerfließt zu einem Strich), beim
##   Neustart rückwärts (er formt sich neu), eingefärbt wie Inky.
## - Tropfen: die Träne (`traene`).
## Mit „Bewegung reduzieren“ bleibt von allem nur das Ruhende: Wandfarbe, Träne
## als Standbild, Tod als ein Bild, kein Neuformen.

const WORLD := 5
## Level 1 bis 12 (Abschluss) in elf Schritten; 0 = erste Stufe.
const STEPS := 11
## Faktor auf die Wandfüllung (Tusche-Kachel, mittleres Grau 0,10): 1,4 gibt
## fast Schwarz, 7,0 ein helles Grau.
const FILL_DARK := 1.4
const FILL_LIGHT := 7.0
## Ausgleich des Farbstichs von w5_tusche_voll (Mittel 25,1 / 23,1 / 27,1).
const TEXTURE_G := 25.1 / 23.1
const TEXTURE_B := 25.1 / 27.1
## Der Wurf läuft mit diesem Faktor auf der Zeit: 1 / 1,15.
const THROW_PACE := 1.0 / 1.15
## Neuformen beim Neustart: `tod_tusche` rückwärts in rund 0,4 s.
const REFORM_SPEED := 2.0
const DEATH_HOLD := 0.0   # Lauf T6: kein Halten, der Tod bleibt unter 0,4 s
## Das alte Echo: Oberkante der Kapuze im Bild (Zeile 41 von 144), Inky steht
## darauf wie auf einem trockenen Echo.
const OLD_TOP := 41.0 / 144.0

## Hat der aktuelle Raum der Szene die Optik von Welt 5?
static func active(scene: PuzzleLevelScene) -> bool:
	if scene == null or scene.rooms.is_empty():
		return false
	var room := scene.current_room()
	return room != null and room.theme_res != null and room.theme_res.pinsel

## Stufe 0 bis 11 eines Levels: Nummer 1 bis 12 -> 0 bis 11; das Bonuslevel
## und alles ohne Nummer 0. Der letzte Raum des Spiels (`free`) ist der hellste.
static func step_of(level_id: String, free: bool = false) -> int:
	if free:
		return STEPS
	var n := LevelCatalog.number_of(level_id) if level_id.begins_with("w") and level_id.contains("_") else 0
	if n < 1 or n > LevelCatalog.BONUS_NUMBER - 1:
		return 0
	return clampi(n - 1, 0, STEPS)

## Modulation der Wandfüllung für eine Stufe.
static func fill_tint(step: int) -> Color:
	var f := lerpf(FILL_DARK, FILL_LIGHT, float(clampi(step, 0, STEPS)) / float(STEPS))
	# Die Wandtextur hat einen leichten Violettstich (R 25, G 23, B 27); die Faktoren
	# gleichen ihn aus, damit die hellen Stufen grau werden und nicht lila.
	return Color(f, f * TEXTURE_G, f * TEXTURE_B, 1.0)

## Der Wurf läuft in diesem Tempo (Faktor auf die Geschwindigkeit): 1 = wie
## überall.
static func throw_pace(scene: PuzzleLevelScene) -> float:
	return THROW_PACE if active(scene) else 1.0

## Landet Inky weich (kein Stauchen)?
static func soft_landing(scene: PuzzleLevelScene) -> bool:
	return active(scene)

## Inky zerfließt (jeder Tod in Welt 5): `tod_tusche` an seiner Stelle, sein
## eigenes Bild ist weg. Rückgabe: Dauer in Sekunden.
static func death(room: RoomView, field_pos: Vector2, facing: int) -> float:
	var fx := StripSprite.make("tod_tusche", field_pos)
	fx.name = "TodTusche"
	fx.scale.x = float(facing)
	fx.material = Skins.material()   # in der Farbe des Skins, wie Inky
	fx.set_meta("dissolving", true)
	room._objects.add_child(fx)
	var n := ObjectArt.frames("tod_tusche")
	if ObjectArt.reduced():
		fx.still(n - 1)
		return 0.25
	# Lauf T6, B3: jeder Tod unter 0,4 s (DeathArt): der Streifen läuft schneller.
	var sp := DeathArt.strip_speed("tod_tusche", n)
	fx.once(PackedInt32Array(range(n)), func() -> void:
		var tw := fx.create_tween()
		tw.tween_property(fx, "modulate:a", 0.0, 0.1)
		tw.tween_callback(fx.queue_free), sp)
	return float(n) / ObjectArt.fps("tod_tusche") / sp

## Neustart: Inky formt sich neu, `tod_tusche` rückwärts (nicht bei „Bewegung
## reduzieren“). Er selbst ist so lange unsichtbar; jede Aktion, die vorher
## beginnt, beendet es sofort (`finish_reform`).
static func reform(scene: PuzzleLevelScene) -> void:
	finish_reform(scene)
	if ObjectArt.reduced() or not active(scene) or scene.player_node == null:
		return
	var room := scene.current_room()
	var fx := StripSprite.make("tod_tusche", scene.player_drawn() - room.position)
	fx.name = "FormTusche"
	fx.scale.x = float(scene.facing())
	fx.material = Skins.material()
	room._objects.add_child(fx)
	scene.player_node.visible = false
	scene.set_meta("reform_fx", fx)
	var n := ObjectArt.frames("tod_tusche")
	fx.once(PackedInt32Array(range(n - 1, -1, -1)), func() -> void:
		finish_reform(scene), REFORM_SPEED)

static func reforming(scene: PuzzleLevelScene) -> bool:
	return scene != null and scene.has_meta("reform_fx") \
		and is_instance_valid(scene.get_meta("reform_fx"))

static func finish_reform(scene: PuzzleLevelScene) -> void:
	if scene == null or not scene.has_meta("reform_fx"):
		return
	var fx: Variant = scene.get_meta("reform_fx")
	scene.remove_meta("reform_fx")
	if fx != null and is_instance_valid(fx):
		(fx as Node).queue_free()
	if scene.player_node != null:
		scene.player_node.visible = true
