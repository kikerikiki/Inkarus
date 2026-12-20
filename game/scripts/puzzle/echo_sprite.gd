class_name EchoSprite
extends Node2D

## Ein Echo im Raum (Auftrag Wurf/Echo, Fassung 3). Es gibt nur noch die
## Bilder aus textures/player/anim:
##   echo_spawn    Bild 1 bis 7: wächst aus der Lache und wackelt aus (nass,
##                 in Skin-Farbe); Bild 8 bis 12: trocknet und reißt auf
##   echo_dry      das stehende Echo: hell, rissig, starr, im gedeckten Ton
##                 des Skins (Tusche: grau)
##   echo_dissolve wird wieder nass und zerfließt (Zurückholen, Verlust)
## Lauf N3: Mit einem Skin (nicht Standard-Inky) zeichnet der Shader des Skins auch die Echos; die Bilder werden
## einmal je Skin gebacken (EchoSkin) und hier als gewöhnliche Texturen ohne Material benutzt (`drawn_frames`).
## `frames()` bleibt die Vorlage (Maße, Masken).
## Ein NASSES Echo (Welt 3) bleibt auf dem letzten nassen Bild stehen (Bild 7)
## und trocknet erst, wenn die Regeln es trocknen. Seine Tropfen (`Drops`)
## zeigen die Restaktionen: Das ist eine Regelanzeige, kein Schmuck (seit
## Lauf E das Schildchen `nass_anzeige` über dem Kopf).
##
## Das trockene Echo hat höchstens ein festes Material (Skins.echo_material),
## Modulate Weiß, keinen Tween und keinen laufenden _process: Es ist ein
## Standbild. Rein darstellend.

## Namen der Animationen im SpriteFrames (auch für Tests).
const A_SPAWN := &"echo_spawn"      # Bild 1 bis 7
const A_WET := &"echo_wet"          # Bild 7, steht
const A_DRYING := &"echo_drying"    # Bild 8 bis 12
const A_DRY := &"echo_dry"
const A_DISSOLVE := &"echo_dissolve"
const A_SHOT := &"ink_shot"

## Letztes nasses Bild von echo_spawn (0-basiert; Bild 8 hat schon Risse) und
## erstes Bild, auf dem die Figur steht (davor ist es eine Lache).
const WET_FRAME := 6
const GROWN_FRAME := 4
## Wie nass die Bilder gezeichnet sind: beim Trocknen (Bild 8 bis 12) und
## beim Wieder-nass-Werden (echo_dissolve: Bild 1 trocken, ab 3 nass).
const DRYING_WET := [0.8, 0.6, 0.4, 0.2, 0.0]
const DISSOLVE_WET := [0.0, 0.5]
## Ein nasses Echo zerfließt ab hier (die grauen Bilder davor entfallen).
const DISSOLVE_WET_START := 2

## Tempo aller laufenden Echo-Animationen (der Animator setzt es hoch,
## solange eine Eingabe wartet).
static var rush := 1.0

static var _frames_cache: Dictionary = {}
static var _metrics: Dictionary = {}
static var _head_cache: Dictionary = {}

var fig: AnimatedSprite2D
var drops: Drops
## Welt 4 (Lauf T3, A3): Das stehende nasse Echo eines Regenraums ist nicht
## mehr das Skin-Bild mit einer Auflage, sondern eine eigene Gestalt.
## `wet_form` (Streifen `echo_nass_form`, weiß gezeichnet, durchscheinend,
## Schleife) ersetzt `fig` und trägt die Farbe des Skins (wet_tone); darüber
## liegt `gloss` (Streifen `echo_nass_auflage`: Tropfen, Lache, Glanz), das
## dem Skin nicht folgt. So ist es von Inky und vom trockenen Echo zu
## unterscheiden. Die alte Auflage `echo_nass` gibt es nicht mehr.
var wet_form: StripSprite
var gloss: StripSprite
## Lauf T5: das alte Echo (Streifen `altes_echo`, blass, rissig, matt). Es folgt
## dem Skin nicht und ersetzt `fig`, solange `old` gilt (PuzzleRules.is_old_echo).
var old_art: StripSprite
var old := false
## Sollzustand laut Regeln.
var wet := false
var facing := 1
## "spawn", "wet", "drying", "dry", "dissolve"
var phase := "dry"
## Zusätzliches Tempo nur für das Wachsen (wenn schon der nächste Zug läuft).
var boost := 1.0

# ---------------------------------------------------------------- Bilder

## SpriteFrames mit den Echo-Animationen und dem Geschoss (Strips im
## Standardordner; die Farbe des Skins kommt über das Material).
static func frames() -> SpriteFrames:
	return _frames(false)

## Die Bilder, die gezeichnet werden (Lauf N3): mit einem Skin die gebackenen Bilder im Stil des Skins
## (EchoSkin), sonst die Vorlagen. `frames()` bleibt für alles, was die Vorlagen braucht (Maße, Masken, Bahnen).
static func drawn_frames() -> SpriteFrames:
	return _frames(EchoSkin.active())

static func _frames(styled: bool) -> SpriteFrames:
	var dir := Skins.DEFAULT_ANIM_DIR
	# Lauf N6: Neun Leben hat eigene Echo-Streifen (IDLE-Bild 1 als Figur, Ordner des Skins, meta.json „echo“).
	var own := Skins.strips_dir(Skins.current_id())
	var key := dir + ("#" + FroschEcho.ID if FroschEcho.active() else "") + ("@" + Skins.current_id() if styled else "") \
		+ ("#" + own if own != "" else "")
	if _frames_cache.has(key):
		return _frames_cache[key]
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	var meta := _meta(Skins.DEFAULT_ANIM_DIR)
	var fw := int(meta.get("frame_w", 96))
	var fh := int(meta.get("frame_h", 96))
	_metrics = {"frame_w": fw, "frame_h": fh, "char_h": float(meta.get("char_h", fh))}
	var anims: Dictionary = meta.get("anims", {})
	var own_meta: Dictionary = _meta(own) if own != "" else {}
	var own_echo: Dictionary = own_meta.get("echo", {})
	# [Name, Strip, erstes Bild, letztes Bild (-1 = alle), Schleife]
	for spec: Array in [
			[A_SPAWN, "echo_spawn", 0, WET_FRAME, false],
			[A_WET, "echo_spawn", WET_FRAME, WET_FRAME, false],
			[A_DRYING, "echo_spawn", WET_FRAME + 1, -1, false],
			[A_DRY, "echo_dry", 0, 0, false],
			[A_DISSOLVE, "echo_dissolve", 0, -1, false],
			[A_SHOT, "ink_shot", 0, -1, true]]:
		var strip: String = spec[1]
		var path := "%s/%s.png" % [FroschEcho.anim_dir(strip, dir), strip]   # Frosch: mit Froschkopf (S2, A4)
		var cell_w := fw
		var cell_h := fh
		var info: Dictionary = anims.get(strip, {})
		if own_echo.has(strip):
			path = "%s/%s.png" % [own, strip]
			info = own_echo[strip]
			cell_w = int(own_meta.get("cell_w", fw))
			cell_h = int(own_meta.get("cell_h", fh))
		var tex := load(path) as Texture2D
		var id := Skins.current_id()
		sf.add_animation(spec[0])
		sf.set_animation_speed(spec[0], float(info.get("fps", 16)))
		sf.set_animation_loop(spec[0], spec[4])
		if tex == null:
			continue
		var count := int(info.get("frames", tex.get_width() / cell_w))
		var last: int = count - 1 if int(spec[3]) < 0 else int(spec[3])
		for i in range(int(spec[2]), last + 1):
			if styled:
				var baked := EchoSkin.cell(id, strip, i)   # gleiche Größe wie die Vorlage
				if baked != null:
					sf.add_frame(spec[0], baked)
					continue
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * cell_w, 0, cell_w, cell_h)
			sf.add_frame(spec[0], at)
	_frames_cache[key] = sf
	return sf

static func _meta(dir: String) -> Dictionary:
	var f := FileAccess.open(dir + "/meta.json", FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}

## Maßstab der Strips: derselbe wie Inky (Figur 80 % der Zelle).
static func art_scale() -> float:
	frames()
	return PuzzleGrid.CELL_SIZE * PuzzleLevelScene.INKY_HEIGHT / float(_metrics["char_h"])

## Wie viele Pixel unter der Zelloberkante der Kopf des Echos liegt, auf dem
## Inky steht (meta.json des Skins, `echo_head`: Zeile im 96er-Bild, in der
## Inkys Fußlinie aufsitzt).
static func head_drop() -> float:
	var dir := Skins.DEFAULT_ANIM_DIR
	if not _head_cache.has(dir):
		_head_cache[dir] = float(_meta(dir).get("echo_head", 17.0))
	return art_point(Vector2(0, float(_head_cache[dir]) + FroschEcho.head_rows()), 1).y + PuzzleGrid.CELL_SIZE * 0.5

## Lage des Sprite-Mittelpunkts in der Zelle: Füße auf dem Zellboden, wie Inky.
static func art_offset() -> Vector2:
	var sc := art_scale()
	return Vector2(0, PuzzleGrid.CELL_SIZE * 0.5 - float(_metrics["frame_h"]) * sc * 0.5)

## Punkt (x, y) im 96er-Bild als Versatz zum Zellmittelpunkt; `dir` = -1
## spiegelt ihn.
static func art_point(px: Vector2, dir: int) -> Vector2:
	var sc := art_scale()
	var c := Vector2(float(_metrics["frame_w"]), float(_metrics["frame_h"])) * 0.5
	var off := (px - c) * sc
	off.x *= float(dir)
	return art_offset() + off

# ---------------------------------------------------------------- Aufbau

static func make(p_facing: int = 1) -> EchoSprite:
	var e := EchoSprite.new()
	e.facing = p_facing if p_facing != 0 else 1
	e._build()
	return e

func _build() -> void:
	fig = AnimatedSprite2D.new()
	fig.name = "Fig"
	fig.sprite_frames = drawn_frames()
	var sc := art_scale()
	fig.scale = Vector2(sc * float(facing), sc)
	fig.position = art_offset()
	add_child(fig)
	drops = Drops.new()
	drops.name = "Mark"
	drops.visible = false
	_place_mark(drops)
	add_child(drops)
	wet_form = StripSprite.make(EchoSkin.object_strip("echo_nass_form"))
	wet_form.name = "NassForm"
	wet_form.scale.x = float(facing)
	wet_form.visible = false
	wet_form.modulate = wet_tone()
	wet_form.loop(0)
	add_child(wet_form)
	move_child(wet_form, drops.get_index())   # unter dem Schildchen
	gloss = StripSprite.make("echo_nass_auflage")
	gloss.name = "Nass"
	gloss.scale.x = float(facing)
	gloss.visible = false
	gloss.loop(0)
	add_child(gloss)
	old_art = StripSprite.make(EchoSkin.object_strip("altes_echo"))
	old_art.name = "Alt"
	old_art.visible = false
	old_art.still(0)
	add_child(old_art)
	move_child(old_art, drops.get_index())
	_fit_wet()
	fig.animation_finished.connect(_on_finished)
	fig.frame_changed.connect(_apply_tint)
	fig.frame_changed.connect(_on_unfold_frame)
	_stand(false)

func set_facing(dir: int) -> void:
	if dir == 0:
		return
	facing = dir
	fig.scale.x = absf(fig.scale.x) * float(dir)
	gloss.scale.x = float(dir) * _wet_k
	wet_form.scale.x = float(dir) * _wet_k
	_place_mark(drops)

# ---------------------------------------------------------------- Zustände

## `rain` des Raums (0 = kein Regenraum): Zähler als Regentropfen und die
## nasse Gestalt (`echo_nass_form` mit `echo_nass_auflage`).
func set_rain(n: int) -> void:
	drops.rain = n
	_sync_gloss()

## Farbe der nassen Gestalt: die Tinte des gewählten Skins. Das Bild ist weiß
## und halb durchsichtig; eingefärbt wird es über die Modulation (der
## Tinten-Shader der Skins färbt Dunkles und ließe Weiß weiß).
static func wet_tone() -> Color:
	if EchoSkin.active():
		return Color.WHITE   # die Form ist schon im Stil des Skins gebacken (EchoSkin)
	var ink := Skins.color()
	return Color(ink.r, ink.g, ink.b, 1.0)

## Steht das Echo gerade als nasse Gestalt da (Regenraum, nass, in Ruhe)?
func rain_wet() -> bool:
	return phase == "wet" and drops.rain > 0

## Die nasse Gestalt ersetzt das Bild des stehenden nassen Echos eines
## Regenraums; solange es wächst, trocknet oder zerfließt, gilt `fig`.
func _sync_gloss() -> void:
	var on := rain_wet()
	gloss.visible = on
	wet_form.visible = on and not old
	wet_form.modulate = wet_tone()
	fig.visible = not on and not old

## Lauf N14 A3: Die nasse Gestalt (Regenraum) war etwa ein Fünftel kleiner als das normale Echo. Sie wird
## so vergrößert, dass die sichtbare Figur (Bild 1 der Schleife) so hoch ist wie die des trockenen Echos
## (Bild 1 von echo_dry), und sitzt mit den Füßen auf derselben Linie wie dieses.
var _wet_k := 1.0

func _fit_wet() -> void:
	# Gemessen an den Vorlagen: Die gebackenen Bilder der Skins gibt es erst nach dem ersten Bild.
	var dry_tex := frames().get_frame_texture(A_DRY, 0)
	var dry := FigureBounds.used_rect(dry_tex)
	var wr := FigureBounds.strip_local(StripSprite.make(FroschEcho.strip("echo_nass_form")))
	if dry.size.y <= 0.0 or wr.size.y <= 0.0:
		return
	var sc := art_scale()
	var dry_h := dry.size.y * sc
	var dry_bottom := art_offset().y + (dry.end.y - dry_tex.get_size().y * 0.5) * sc
	_wet_k = clampf(dry_h / wr.size.y, 1.0, 1.6)
	for n: StripSprite in [wet_form, gloss]:
		n.scale = Vector2(float(facing) * _wet_k, _wet_k)
		n.position.y = dry_bottom - wr.end.y * _wet_k

## Altes Echo oder nicht (nach dem Zustand): zeigt `altes_echo` statt der
## Skin-Figur. Ein altes Echo ist nie nass.
func set_old(p_old: bool) -> void:
	if old == p_old:
		return
	old = p_old
	old_art.visible = old
	old_art.modulate.a = 1.0
	_sync_gloss()

## Steht ohne Animation im Zustand (Aufbau, Undo, Neustart).
func settle(p_wet: bool) -> void:
	wet = p_wet
	boost = 1.0
	_stand(p_wet)

## Entsteht aus der Lache. Danach steht es nass oder trocknet, je nach `wet`.
func spawn(p_wet: bool, p_boost: float = 1.0) -> void:
	wet = p_wet
	boost = p_boost
	phase = "spawn"
	drops.visible = false
	_sync_gloss()
	fig.play(A_SPAWN)
	fig.set_frame_and_progress(0, 0.0)
	_fold_wait = Skins.folds(Skins.current_id()) and not ObjectArt.reduced()
	_run()

## Lauf N14 (B2): Das Echo des Origami-Skins entfaltet sich beim Landen: Sobald die Figur aus der Lache
## kommt (Bild 3), wächst ihre Breite in 0,2 s von 60 auf 100 %. „Bewegung reduzieren“: nichts.
const UNFOLD_FROM := 0.6
const UNFOLD_TIME := 0.2
const UNFOLD_FRAME := 2
var _fold_wait := false
var _unfold: Tween

func _on_unfold_frame() -> void:
	if not _fold_wait or fig.animation != A_SPAWN or fig.frame < UNFOLD_FRAME:
		return
	_fold_wait = false
	if _unfold != null and _unfold.is_valid():
		_unfold.kill()
	var sx := absf(fig.scale.x)
	fig.scale.x = sx * UNFOLD_FROM * float(facing)
	_unfold = create_tween()
	_unfold.tween_property(fig, "scale:x", sx * float(facing), UNFOLD_TIME)

## Die Regeln sagen nass oder trocken. Ein stehendes nasses Echo trocknet
## sichtbar (Bild 8 bis 12); ohne `animate` steht es sofort richtig.
func set_wet(p_wet: bool, animate: bool) -> void:
	if phase == "dissolve":
		return
	if not animate:
		if p_wet != wet or not is_settled():
			settle(p_wet)
		return
	wet = p_wet
	match phase:
		"wet":
			if not p_wet:
				_dry_out()
		"dry", "drying":
			if p_wet:
				_stand(true)
		_:
			pass  # "spawn": entscheidet am Ende des Auswackelns

## Wird wieder nass und zerfließt zur Lache, dann ist der Node weg.
func dissolve(p_boost: float = 1.0) -> void:
	if phase == "dissolve":
		return
	var was_dry := phase == "dry"
	phase = "dissolve"
	if old:
		# das alte Echo blendet aus (es ist matt, kein nasses Bild)
		create_tween().tween_property(old_art, "modulate:a", 0.0, 0.22)
	boost = p_boost
	drops.visible = false
	_sync_gloss()
	fig.play(A_DISSOLVE)
	fig.set_frame_and_progress(0 if was_dry else DISSOLVE_WET_START, 0.0)
	_run()

func is_settled() -> bool:
	return phase == "dry" or phase == "wet"

## Wie weit das Zerfließen ist (0 bis 1), für den Start des Rückflugs.
func dissolve_progress() -> float:
	if phase != "dissolve":
		return 0.0
	var n := fig.sprite_frames.get_frame_count(A_DISSOLVE)
	return float(fig.frame) / float(maxi(1, n - 1))

## Restaktionen eines nassen Echos (1 bis 3).
func set_drops(n: int) -> void:
	if drops.count != n:
		drops.count = n
		drops.queue_redraw()

func _stand(p_wet: bool) -> void:
	phase = "wet" if p_wet else "dry"
	_fold_wait = false
	if _unfold != null and _unfold.is_valid():
		_unfold.kill()
		fig.scale.x = absf(fig.scale.x) * float(facing)   # Lauf N14: das Entfalten ist zu Ende (auch abgebrochen)
	fig.stop()
	fig.speed_scale = 1.0
	fig.animation = A_WET if p_wet else A_DRY
	fig.frame = 0
	drops.visible = p_wet
	if p_wet:
		drops.refresh()   # Lauf S2, B3: schon im ersten Bild in der richtigen Lage
	_sync_gloss()
	_apply_tint()
	set_process(false)

func _dry_out() -> void:
	phase = "drying"
	drops.visible = false
	_sync_gloss()
	_flash_dry()
	fig.play(A_DRYING)
	fig.set_frame_and_progress(0, 0.0)
	_run()

func _run() -> void:
	_apply_tint()
	fig.speed_scale = _speed()
	set_process(true)

func _speed() -> float:
	var growing := phase == "dissolve" or (phase == "spawn" and fig.frame < GROWN_FRAME)
	return maxf(rush, boost if growing else 1.0)

func _process(_delta: float) -> void:
	fig.speed_scale = _speed()

func _on_finished() -> void:
	match phase:
		"spawn":
			if wet:
				_stand(true)
			else:
				_dry_out()
		"drying":
			_stand(false)
		"dissolve":
			queue_free()

## Das Material zum Bild: nass, trocken oder dazwischen.
func _apply_tint() -> void:
	if EchoSkin.active():
		fig.material = null   # Bilder sind im Stil des Skins gebacken, ohne Material
		return
	var w := 1.0
	match fig.animation:
		A_DRY:
			w = 0.0
		A_DRYING:
			w = DRYING_WET[mini(fig.frame, DRYING_WET.size() - 1)]
		A_DISSOLVE:
			w = DISSOLVE_WET[fig.frame] if fig.frame < DISSOLVE_WET.size() else 1.0
	fig.material = Skins.echo_material(str(Skins.current()["id"]), w)

# ---------------------------------------------------------------- Tropfen

## Lauf E, 5: die Nass-Anzeige (Streifen `nass_anzeige`) sitzt als
## Schildchen mittig über dem Kopf, ohne ihn zu verdecken. Kopfmitte und
## Scheitel im 96er-Bild von echo_spawn Bild 7 gemessen; die Spitze des
## Schildchens (Zeile 61 von 144) liegt MARK_GAP px über dem Scheitel.
const HEAD_PX := Vector2(42, 13)
const MARK_PX := PuzzleGrid.CELL_SIZE
const MARK_TIP := 61.0
const MARK_GAP := 2.0
## Bild 3 der Anzeige steht so lange, wenn das Echo trocknet.
const DRY_FLASH := 0.3

func _place_mark(m: Node2D) -> void:
	m.position = art_point(HEAD_PX, facing)

## Das Echo trocknet: Bild 3 der Anzeige 0,3 s lang, dann weg. Ein eigener
## Node, damit `drops` die Regelanzeige bleibt (sichtbar = nass).
func _flash_dry() -> void:
	if not is_inside_tree():
		return
	var f := Drops.new()
	f.name = "DryMark"
	f.flash = true
	_place_mark(f)
	f.place = drops.place.copy()
	add_child(f)
	f.create_tween().tween_callback(f.queue_free).set_delay(DRY_FLASH)

## Zeitzünder eines nassen Echos (Runde 6, F; Lauf E, 5): Bild 1 = noch zwei
## Aktionen nass, Bild 2 = noch eine. Bei anderen `wet_actions` so viele
## Tropfen voll, wie Aktionen bleiben, höchstens zwei.
class Drops:
	extends Node2D
	var count := 3
	var flash := false
	## Welt 4 (Lauf T1): `rain` des Raums. Größer 0: der Zähler als
	## Regentropfen (`regen_anzeige`), `count` von `rain` voll.
	var rain := 0
	## Lauf S2, B3: Lage des Schildchens, wenn jemand im Weg steht (MarkSpot).
	var place := MarkSpot.new()
	func _process(delta: float) -> void:
		if not flash:
			MarkPlace.tick(self, place, delta, body_size())
	func refresh() -> void:
		if not flash and is_inside_tree():
			MarkPlace.tick(self, place, 0.0, body_size())
	## Größe des Schildchens ohne Zeiger.
	func body_size() -> Vector2:
		if rain > 0 and not flash:
			return RainArt.counter_size(count, rain)
		return Vector2(46.0, MarkPlace.BODY_H)
	func _draw() -> void:
		var tip := Vector2(0.0, -EchoSprite.MARK_GAP) + place.tip
		var shift := place.body - place.tip
		if rain > 0 and not flash:
			RainArt.draw_counter(self, tip, count, rain, 1.0, shift)
			return
		var f := 2 if flash else (0 if count >= 2 else 1)
		MarkPlace.draw_nass(self, tip, f, shift)
