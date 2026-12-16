class_name SkinSelect
extends Control

## Skins für Inky (Daten: res://data/skins.json, Reihenfolge wie dort), frei über
## Gesamtsterne oder, beim Frosch, mit dem Ende von Welt 3. Jede Karte zeigt einen
## echten Inky im Stand (InkySprite.build: Skin-Shader, Effekte, Träne), den Namen
## und, solange sie gesperrt ist, was fehlt. Lauf S1: keine Vorschaubilder mehr.
## Lauf S1, Strang 4: Oben steht der getragene Inky groß (`hero`, ein SkinChange);
## wählt der Spieler einen anderen freien Skin, wird der alte wegradiert und der
## neue gezeichnet. Die Wahl gilt und wird sofort gespeichert (nicht erst nach der
## Animation); wer schnell mehrere Karten antippt, bekommt den zuletzt gewählten
## (ein laufender Wechsel springt zu seinem Ende, dann beginnt der nächste). Ein
## Tipp irgendwo überspringt den Wechsel.
##
## Lauf S2, A6: Keine halben Namen am Listenrand. Jede Karte blendet sich ganz aus
## (Figur, Name, Rahmen, Rauch), bevor ihr Inhalt den Rand erreicht; die Liste
## rastet nach dem Scrollen auf ganze Reihen und lässt in der Ruhelage nur ganze
## Karten stehen. Der Ausschnitt der Liste ist oben und unten etwas größer als der
## Bereich, in dem Karten sichtbar sind, damit Rauch nicht hart abgeschnitten wird.

## Höhe des Inky oben (Figur) in Pixeln.
const HERO_H := 155.0

## Maße der Karten und der Liste (Pixel).
const CARD_H := 290.0
const GAP := 20.0
const PITCH := CARD_H + GAP              # Abstand von Reihe zu Reihe
const CONTENT_TOP := 60.0                # Oberkante der Figur in der Karte
const CONTENT_BOTTOM := 284.0            # Unterkante von Namen, Bedingung, Haken
## Breite des weichen Übergangs (Karte voll sichtbar bis ganz weg).
const RAMP := 30.0
## Der Ausschnitt der Liste ragt über den Sichtbereich hinaus (Rauch, Wolke).
const HEAD := 110.0
const TAIL := 4.0
## Abstand des Sichtbereichs unten vom Bildrand (über dem Knopf „Zurück“).
const LIST_BOTTOM := 156.0
## Wartezeit nach dem letzten Scrollen, dann rastet die Liste ein.
const SNAP_DELAY := 0.18

## Rastet die Liste nach dem Scrollen auf ganze Reihen ein (Werkzeuge schalten es ab).
var snap := true
var _margin: MarginContainer
var _sig := ""
var _last_h := -1
var _idle := 0.0
var _drag := false
var _snapping := false

var grid: GridContainer
var info: Label
var hero: SkinChange
var hero_box: Control
var list: ScrollContainer

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Music.play_menu()
	add_child(UiKit.menu_background())

	var title := Label.new()
	title.text = Lang.t("SKIN_TITLE")
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", UiKit.COLOR_INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 150
	add_child(title)

	info = Label.new()
	info.name = "Info"
	info.text = Lang.n("SKIN_YOU_HAVE", GameState.total_stars())
	info.add_theme_font_size_override("font_size", 22)
	info.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, 0.7))
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.set_anchors_preset(Control.PRESET_TOP_WIDE)
	info.offset_top = 206
	UiKit.star_before(info)
	add_child(info)

	# Der getragene Inky groß, darunter die Karten.
	hero_box = Control.new()
	hero_box.name = "Hero"
	# Nicht beschneiden: Wolke und Rauch ragen über die Figur hinaus (hinter der Überschrift).
	hero_box.clip_contents = false
	hero_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hero = SkinChange.new()
	hero.name = "Wechsel"
	hero.height = HERO_H
	var hero_top := 250.0
	hero_box.offset_top = hero_top
	hero_box.offset_bottom = hero_top + hero.box_height()
	hero_box.add_child(hero)
	hero_box.resized.connect(_place_hero)
	add_child(hero_box)
	move_child(hero_box, title.get_index())
	_place_hero()
	hero.hold(Skins.current_id())

	# In der Reihenfolge der Daten. Die Liste scrollt, es dürfen beliebig viele werden.
	list = ScrollContainer.new()
	list.name = "List"
	list.set_anchors_preset(Control.PRESET_FULL_RECT)
	list.offset_top = hero_top + hero.box_height() + 6.0 - HEAD
	list.offset_bottom = -LIST_BOTTOM + TAIL   # Sichtbereich endet über dem Knopf
	list.scroll_started.connect(func() -> void: _drag = true)
	list.scroll_ended.connect(func() -> void: _drag = false)
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(list)
	_margin = MarginContainer.new()
	_margin.name = "Rand"
	_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_margin.mouse_filter = Control.MOUSE_FILTER_PASS
	_margin.add_theme_constant_override("margin_top", int(HEAD))
	list.add_child(_margin)
	var wrap := CenterContainer.new()
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.mouse_filter = Control.MOUSE_FILTER_PASS
	_margin.add_child(wrap)
	grid = GridContainer.new()
	grid.name = "Grid"
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", int(GAP))
	wrap.add_child(grid)
	for skin: Dictionary in Skins.all():
		var card := SkinCard.new()
		card.skin_id = str(skin["id"])
		card.custom_minimum_size = Vector2(280, CARD_H)
		card.chosen.connect(_on_chosen)
		grid.add_child(card)

	var back := UiKit.button("BTN_BACK", Vector2(276, 96), 30)   # Umriss: daneben liegt Tinte
	back.anchor_left = 0.5
	back.anchor_right = 0.5
	back.anchor_top = 1.0
	back.anchor_bottom = 1.0
	back.offset_left = -138
	back.offset_right = 138
	back.offset_top = -152
	back.offset_bottom = -56
	back.pressed.connect(func() -> void: SceneFade.change_scene(WorldMap.SCENE))
	add_child(back)
	SafeArea.watch(self, func() -> void:
		SafeArea.fit([title, info, hero_box, list, back], SafeArea.push(SafeArea.view_of(self), Vector4(130, 56, 40, 40))))

## Sichtbarer Bereich der Karten (ohne den Überstand oben und unten).
func view_height() -> float:
	return list.size.y - HEAD - TAIL

## Wie viele ganze Reihen in den Sichtbereich passen (mindestens eine).
func rows_fit() -> int:
	var rows := ceili(float(grid.get_child_count()) / float(grid.columns))
	var fit := int(floor((view_height() - RAMP - CONTENT_BOTTOM) / PITCH)) + 1
	return clampi(fit, 1, maxi(rows, 1))

## Unten so viel Luft, dass der größte Scrollwert genau eine Reihenstellung ist:
## die letzte Ruhelage zeigt die letzten ganzen Reihen.
func _layout_list() -> void:
	var pad := maxf(0.0, view_height() + TAIL + GAP - float(rows_fit()) * PITCH)
	_margin.add_theme_constant_override("margin_bottom", int(pad))

## Sichtbarkeit einer Karte (0..1) bei der Lage `top` ihrer Oberkante im Sichtbereich:
## voll, solange Figur und Name ganz drin sind, weg, bevor der Inhalt den Rand berührt.
func card_alpha(top: float) -> float:
	var near_top := (top + CONTENT_TOP) / RAMP
	var near_bottom := (view_height() - (top + CONTENT_BOTTOM)) / RAMP
	return smoothstep(0.0, 1.0, clampf(minf(near_top, near_bottom), 0.0, 1.0))

## Blendet jede Karte nach ihrer Lage aus. Was ganz weg ist, wird nicht gezeichnet
## und nicht gerechnet (keine Bewegung) (elf bewegte Figuren: nur die sichtbaren laufen).
func update_fades() -> void:
	var origin := list.global_position.y + HEAD
	for card: Control in grid.get_children():
		var a := card_alpha(card.global_position.y - origin)
		card.modulate.a = a
		# Nicht `visible`: das Raster ließe die Karte aus und würde schrumpfen.
		var mode := Node.PROCESS_MODE_INHERIT if a > 0.0 else Node.PROCESS_MODE_DISABLED
		if card.process_mode != mode:
			card.process_mode = mode

func _process(delta: float) -> void:
	if list == null or grid.get_child_count() == 0:
		return
	var first: Control = grid.get_child(0)
	var sig := "%d|%d|%d" % [int(list.scroll_vertical), int(list.size.y), int(first.global_position.y)]
	if sig == _sig:
		if snap and not _drag and not _snapping and _idle >= 0.0:
			_idle += delta
			if _idle >= SNAP_DELAY:
				_idle = -1.0
				_snap_to_row()
		return
	if int(list.size.y) != _last_h:
		_last_h = int(list.size.y)
		_layout_list()
	_sig = sig
	_idle = 0.0
	update_fades()

## Rastet auf die nächste Reihenstellung ein.
func _snap_to_row() -> void:
	var vbar := list.get_v_scroll_bar()
	var maxv := maxf(0.0, vbar.max_value - vbar.page)
	var target := clampf(roundf(float(list.scroll_vertical) / PITCH) * PITCH, 0.0, maxv)
	if absf(target - float(list.scroll_vertical)) < 1.0:
		return
	if ObjectArt.reduced():
		list.scroll_vertical = int(target)
		return
	_snapping = true
	var tw := create_tween()
	tw.tween_property(list, "scroll_vertical", int(target), 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.finished.connect(func() -> void: _snapping = false)

func _place_hero() -> void:
	hero.position = Vector2(hero_box.size.x * 0.5, hero_box.size.y - SkinChange.RESERVE_DOWN * HERO_H)

## Ein Tipp irgendwo überspringt den laufenden Wechsel. Der Tipp bleibt unberührt:
## eine Karte darunter wählt trotzdem, und der nächste Wechsel beginnt vom Ende.
func _input(event: InputEvent) -> void:
	var press := false
	if event is InputEventScreenTouch:
		press = (event as InputEventScreenTouch).pressed
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		press = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	if press and hero != null and hero.is_running():
		hero.skip()

func _on_chosen(id: String) -> void:
	if not Skins.select(id):
		if Skins.stars_needed(id) < 0:
			info.text = Lang.t("SKIN_LOCKED_WORLD") % [Skins.display_name(id), Skins.missing_text(id)]
		else:
			info.text = Lang.t("SKIN_LOCKED_STARS") % [Skins.missing_text(id), Skins.display_name(id)]
		SoundBank.play("reject")
		return
	info.text = Lang.t("SKIN_CHOSEN") % Skins.display_name(id)
	SoundBank.play("ui_tap")
	hero.change_to(id)
	for card in grid.get_children():
		card.queue_redraw()

## Ein Skin: Inky im Stand mit Skin und Effekten, Name, darunter die Bedingung
## (gesperrt) oder der Haken (gewählt). Gesperrt: Inky blass, Schloss davor.
class SkinCard:
	extends Control

	signal chosen(id: String)

	const FIGURE := 128.0           # Höhe der Figur
	const FEET := Vector2(0.5, 205.0)   # Fußpunkt: Anteil der Breite, y in Pixeln
	var skin_id := ""
	var inky: AnimatedSprite2D
	var _press := Vector2.ZERO
	var _pressed := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		# Nicht beschneiden: Der Rauch der Asche läuft über die Karte hinaus weich aus.
		clip_contents = false
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		inky = InkySprite.build(FIGURE, skin_id)
		inky.position = Vector2(custom_minimum_size.x * FEET.x, FEET.y)
		inky.show_behind_parent = true
		add_child(inky)
		_dim()

	## Gesperrt: Inky blass und grau. (Skins.all_free: Werkzeuge zeigen alles.)
	func _dim() -> void:
		inky.modulate = Color.WHITE if Skins.is_unlocked(skin_id) else Color(0.55, 0.55, 0.6, 0.55)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			if event.pressed:
				_press = event.position
				_pressed = true
			elif _pressed:
				_pressed = false
				if _press.distance_to(event.position) < 24.0:
					chosen.emit(skin_id)

	func _draw() -> void:
		var ink := UiKit.COLOR_INK
		var open := Skins.is_unlocked(skin_id)
		var active := str(Skins.current()["id"]) == skin_id
		_dim()
		if not open:
			var lock := UiKit.menu_tex("skins/skin_gesperrt_auflage")
			draw_texture_rect(lock, Rect2(Vector2(size.x * 0.5 + 18.0, 98.0), Vector2(120, 120)), false)
		var font := load(UiKit.BUTTON_FONT) as Font
		var name := Skins.display_name(skin_id)
		_text(font, name, 26, 236.0, Color(ink, 1.0 if open else 0.7))
		if active:
			draw_texture_rect(UiKit.icon("haken", false), Rect2(size.x * 0.5 - 22, 242, 44, 44), false)
			draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), UiKit.COLOR_ACCENT, false, 4.0)
		elif not open:
			var cost := Skins.condition_text(skin_id)
			_text(font, cost, 21, 266.0, Color(ink, 0.75))
			if Skins.stars_needed(skin_id) >= 0:
				var w := font.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
				draw_texture_rect(WorldMap.star_tex(1, true), Rect2((size.x - w) * 0.5 - 38.0, 240.0, 36, 36), false)

	## Passt der Name in Schrift `fs` ganz auf die Karte (mit Rand)? Der längste
	## Name (Gefaltete Hoffnung) ist bei 26 etwa 248 breit, die Karte 280.
	func name_fits(fs: int) -> bool:
		var font := load(UiKit.BUTTON_FONT) as Font
		var w := font.get_string_size(Skins.display_name(skin_id), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		return w <= custom_minimum_size.x - 12.0

	func _text(font: Font, text: String, fs: int, y: float, color: Color) -> void:
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2((size.x - w) * 0.5, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
