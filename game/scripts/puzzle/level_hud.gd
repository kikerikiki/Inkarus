class_name LevelHud
extends CanvasLayer

## HUD der Level-Szene (E4-Aufteilung): Titel, Ziel, Raum-Fortschritt, Menü,
## Undo, Restart, Rückmeldungstext und der Level-Ende-Bildschirm.
## Kennt keine Regeln — die Szene sagt, was anzuzeigen ist.

signal menu_pressed
signal undo_pressed
signal restart_pressed
signal again_pressed
signal continue_pressed
signal feedback_pressed
signal help_pressed
signal leave_pressed

const STAR_GOALS := [
	"Level geschafft",
	"Sparsam: in keinem Raum mehr Echos als das Ziel",
	"Fetzen der letzten Seite gefunden",
]

var title: Label
var budget_label: Label
var feedback: Label
var dots: RoomDots
var undo_button: GlyphButton
var restart_button: GlyphButton
var win_overlay: Control
var _feedback_tween: Tween
var help_button: GlyphButton
var card_box: VBoxContainer
var rules_label: Label
var ink_row: InkRow
var pause_overlay: Control
var _card_tween: Tween

func build(level_name: String, room_count: int, has_drop: bool) -> void:
	title = Label.new()
	title.text = level_name
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", PuzzleLevelScene.COLOR_INK)
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.offset_top = 58
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)

	budget_label = Label.new()
	budget_label.add_theme_font_size_override("font_size", 22)
	budget_label.add_theme_color_override("font_color", Color(PuzzleLevelScene.COLOR_INK, 0.55))
	budget_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	budget_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	budget_label.offset_top = 98
	budget_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(budget_label)

	# Tinte als Tropfenreihe, Inky selbst als letztes Zeichen (Runde 6, R2).
	ink_row = InkRow.new()
	ink_row.name = "InkRow"
	ink_row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	ink_row.offset_top = 196
	ink_row.offset_bottom = 226
	ink_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ink_row)

	# Abweichende Raumregeln (Wurfweite, Wind, Dauernass) stehen dauerhaft da.
	rules_label = Label.new()
	rules_label.name = "Rules"
	rules_label.add_theme_font_size_override("font_size", 22)
	rules_label.add_theme_color_override("font_color", PuzzleLevelScene.COLOR_ACCENT)
	rules_label.add_theme_color_override("font_outline_color", PuzzleLevelScene.COLOR_PAPER)
	rules_label.add_theme_constant_override("outline_size", 8)
	rules_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	rules_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rules_label.offset_top = 164
	rules_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rules_label)

	# Schmale Fortschrittsanzeige: Räume als Punkte, daneben der Tropfen (E2).
	dots = RoomDots.new()
	dots.room_count = room_count
	dots.has_drop = has_drop
	dots.visible = room_count > 1 or has_drop
	dots.set_anchors_preset(Control.PRESET_TOP_WIDE)
	dots.offset_top = 132
	dots.offset_bottom = 160
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dots)

	var back := GlyphButton.new("menu")
	back.custom_minimum_size = Vector2(84, 84)
	back.position = Vector2(16, 48)
	back.pressed.connect(func() -> void: menu_pressed.emit())
	add_child(back)

	# Fragezeichen: holt die Erklärkarte des Raums jederzeit zurück.
	help_button = GlyphButton.new("help")
	help_button.custom_minimum_size = Vector2(84, 84)
	help_button.anchor_left = 1.0
	help_button.anchor_right = 1.0
	help_button.offset_left = -100
	help_button.offset_right = -16
	help_button.offset_top = 48
	help_button.offset_bottom = 132
	help_button.visible = false
	help_button.pressed.connect(func() -> void: help_pressed.emit())
	add_child(help_button)

	# Erklärkarten liegen am oberen Rand über dem Raum und fressen keine Taps.
	card_box = VBoxContainer.new()
	card_box.name = "Cards"
	card_box.anchor_left = 0.5
	card_box.anchor_right = 0.5
	card_box.offset_left = -NoteCard.CARD_SIZE.x * 0.5
	card_box.offset_right = NoteCard.CARD_SIZE.x * 0.5
	card_box.offset_top = 236
	card_box.add_theme_constant_override("separation", 8)
	card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_box.modulate.a = 0.0
	add_child(card_box)

	# Undo links, Restart rechts von der Mitte — beide im Daumenbogen.
	undo_button = _bottom_button("undo", -116.0)
	undo_button.pressed.connect(func() -> void: undo_pressed.emit())
	restart_button = _bottom_button("restart", 12.0)
	restart_button.pressed.connect(func() -> void: restart_pressed.emit())

	feedback = Label.new()
	feedback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feedback.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	feedback.offset_top = -202
	feedback.offset_bottom = -158
	feedback.add_theme_font_size_override("font_size", 26)
	feedback.add_theme_color_override("font_color", PuzzleLevelScene.COLOR_INK)
	feedback.add_theme_color_override("font_outline_color", PuzzleLevelScene.COLOR_PAPER)
	feedback.add_theme_constant_override("outline_size", 8)
	add_child(feedback)

func _bottom_button(glyph: String, left: float) -> GlyphButton:
	var b := GlyphButton.new(glyph)
	b.custom_minimum_size = Vector2(104, 104)
	b.anchor_left = 0.5
	b.anchor_right = 0.5
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = left
	b.offset_right = left + 104.0
	b.offset_top = -152
	b.offset_bottom = -48
	add_child(b)
	return b

func set_par(par: int) -> void:
	budget_label.text = "Ziel: %d" % par

func set_undo_available(available: bool) -> void:
	undo_button.dimmed = not available
	undo_button.queue_redraw()

# ---------------------------------------------------------------- Meldungen

func message(text: String, fade: bool = true) -> void:
	if _feedback_tween != null:
		_feedback_tween.kill()
	feedback.text = text
	feedback.modulate.a = 1.0
	if fade:
		_feedback_tween = create_tween()
		_feedback_tween.tween_interval(1.8)
		_feedback_tween.tween_property(feedback, "modulate:a", 0.0, 0.25)

func clear_message() -> void:
	if feedback != null:
		feedback.text = ""

# ---------------------------------------------------------------- Erklärkarten

func set_ink(spent: int, budget: int) -> void:
	if ink_row != null:
		ink_row.spent = spent
		ink_row.budget = budget
		ink_row.queue_redraw()

## Dauerhafte Ansage abweichender Raumregeln; leer = Standard.
func set_rules(parts: PackedStringArray) -> void:
	rules_label.text = "  ·  ".join(parts)

func notes_visible() -> bool:
	return card_box.get_child_count() > 0 and card_box.modulate.a > 0.5

## Legt die Karten des Raums an den Rand. Blockiert nichts.
func show_notes(ids: PackedStringArray) -> void:
	for child in card_box.get_children():
		card_box.remove_child(child)
		child.queue_free()
	for id in ids:
		if Notes.has(id):
			card_box.add_child(NoteCard.new(id))
	if _card_tween != null:
		_card_tween.kill()
	if card_box.get_child_count() == 0:
		card_box.modulate.a = 0.0
		return
	card_box.modulate.a = 0.0
	card_box.position.y = 236 - 16
	_card_tween = create_tween().set_parallel(true)
	_card_tween.tween_property(card_box, "modulate:a", 1.0, 0.18)
	_card_tween.tween_property(card_box, "position:y", 236.0, 0.22) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func hide_notes() -> void:
	if card_box.get_child_count() == 0 or card_box.modulate.a == 0.0:
		return
	if _card_tween != null:
		_card_tween.kill()
	_card_tween = create_tween()
	_card_tween.tween_property(card_box, "modulate:a", 0.0, 0.2)

# ---------------------------------------------------------------- Pause

func pause_open() -> bool:
	return pause_overlay != null

func close_pause() -> void:
	if pause_overlay != null:
		pause_overlay.queue_free()
		pause_overlay = null

## Pausemenü: Weiter, Notizen, Zur Karte. Der Raumzustand bleibt stehen —
## das Spiel hat keine Zeit, die weiterlaufen könnte.
func open_pause() -> void:
	if pause_overlay != null:
		return
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.07, 0.06, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_overlay = dim
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	center.add_child(box)
	var head := Label.new()
	head.text = "Pause"
	head.add_theme_font_size_override("font_size", 40)
	head.add_theme_color_override("font_color", PuzzleLevelScene.COLOR_PAPER)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var resume := UiKit.button("Weiter", Vector2(360, 104), 28, true)
	resume.pressed.connect(close_pause)
	box.add_child(resume)
	var notes := UiKit.button("Notizen", Vector2(360, 96), 24)
	notes.pressed.connect(func() -> void: add_child(NotesPanel.new()))
	box.add_child(notes)
	var leave := UiKit.button("Zur Karte", Vector2(360, 96), 24)
	leave.pressed.connect(func() -> void: leave_pressed.emit())
	box.add_child(leave)

# ---------------------------------------------------------------- Level-Ende

func close_win_overlay() -> void:
	if win_overlay != null:
		win_overlay.queue_free()
		win_overlay = null

## Level geschafft: die drei Sterne einzeln mit ihrem Ziel (E3), dann weiter.
## `flags` = [geschafft, sparsam, Tropfen] DIESES Durchgangs, `kept` = was
## aus früheren Durchgängen schon gespeichert ist.
func show_level_end(level_name: String, flags: Array[bool], kept: Array[bool],
		has_drop: bool, secret_found: bool, scrap: String = "", scrap_big: bool = false) -> void:
	if win_overlay != null:
		return
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.07, 0.06, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	win_overlay = dim
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)

	var panel := PanelContainer.new()
	var panel_tex := load("res://textures/ui/EndOfLvlUI.png") as Texture2D
	if panel_tex != null:
		panel.add_theme_stylebox_override("panel",
			UiKit.stylebox(panel_tex, Rect2(1, 4, 686, 441), 46.0, 40.0, 52.0))
	panel.custom_minimum_size = Vector2(600, 0)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 34)
	panel.add_child(margin)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)

	var head := Label.new()
	head.text = level_name
	head.add_theme_font_size_override("font_size", 38)
	head.add_theme_color_override("font_color", PuzzleLevelScene.COLOR_PAPER)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(head)

	var pokal := load("res://textures/ui/pokal fin.png") as Texture2D
	var rows: Array[Control] = []
	for i in 3:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		var cup := TextureRect.new()
		cup.texture = pokal
		cup.custom_minimum_size = Vector2(64, 64)
		cup.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cup.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cup.pivot_offset = Vector2(32, 32)
		var earned: bool = flags[i]
		var before: bool = kept[i]
		if not earned:
			# früher verdient: blass golden; nie verdient: dunkle Silhouette
			cup.modulate = Color(1, 1, 1, 0.45) if before else Color(0.28, 0.28, 0.30, 0.8)
		row.add_child(cup)
		var goal := Label.new()
		goal.text = STAR_GOALS[i]
		if i == 2 and not has_drop:
			goal.text = "Kein Fetzen in diesem Level"
		elif i == 2 and (earned or before) and scrap != "":
			# Der dritte Stern trägt den Text des Fetzens (Runde 5, B1).
			goal.name = "ScrapText"
			goal.text = "„%s“" % scrap
			goal.add_theme_font_size_override("font_size", 28 if scrap_big else 22)
		elif not earned and before:
			goal.text += " (schon geschafft)"
		goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not goal.has_theme_font_size_override("font_size"):
			goal.add_theme_font_size_override("font_size", 22)
		goal.add_theme_color_override("font_color",
			Color(PuzzleLevelScene.COLOR_PAPER, 1.0 if earned else 0.6))
		goal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(goal)
		vbox.add_child(row)
		rows.append(row)
		# Sterne erscheinen nacheinander, jeder mit eigenem kleinen Moment.
		row.modulate.a = 0.0
		var tw := row.create_tween()
		tw.tween_interval(0.12 + 0.16 * float(i))
		tw.tween_property(row, "modulate:a", 1.0, 0.1)
		if earned:
			cup.scale = Vector2(0.4, 0.4)
			tw.parallel().tween_property(cup, "scale", Vector2.ONE, 0.2) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_callback(func() -> void: SoundBank.play("star"))

	if secret_found:
		var secret := Label.new()
		secret.text = "Geheimen Weg entdeckt!"
		secret.add_theme_font_size_override("font_size", 22)
		secret.add_theme_color_override("font_color", Color(0.62, 0.78, 1.0))
		secret.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(secret)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 24)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(buttons)

	var again := UiKit.button("Nochmal", Vector2(180, 92), 26)
	again.pressed.connect(func() -> void: again_pressed.emit())
	buttons.add_child(again)

	var next_btn := UiKit.button("Weiter", Vector2(180, 92), 26)
	next_btn.pressed.connect(func() -> void: continue_pressed.emit())
	buttons.add_child(next_btn)

	# Kikis Playtest-Werkzeug: Feedback direkt vom Erfolgserlebnis aus.
	var fb := Button.new()
	fb.text = "Feedback geben"
	fb.flat = true
	fb.add_theme_font_size_override("font_size", 20)
	fb.add_theme_color_override("font_color", Color(PuzzleLevelScene.COLOR_PAPER, 0.7))
	fb.custom_minimum_size = Vector2(0, 56)
	fb.focus_mode = Control.FOCUS_NONE
	fb.pressed.connect(func() -> void:
		fb.disabled = true
		feedback_pressed.emit())
	vbox.add_child(fb)

# ---------------------------------------------------------------- Bausteine

## Gezeichnete Tusche-Glyphen (Menü ≡, Restart ↺, Undo ↶) statt Font-Zeichen.
class GlyphButton:
	extends Button
	var glyph := "menu"
	var dimmed := false

	func _init(p_glyph: String) -> void:
		glyph = p_glyph
		focus_mode = Control.FOCUS_NONE
		var empty := StyleBoxEmpty.new()
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(st, empty)

	func _draw() -> void:
		var ink := PuzzleLevelScene.COLOR_ACCENT if is_pressed() else PuzzleLevelScene.COLOR_INK
		if dimmed:
			ink = Color(ink, 0.28)
		var c := size * 0.5
		match glyph:
			"menu":
				for i in 3:
					var y := c.y + (float(i) - 1.0) * 11.0
					var wob := WallPainter._hs(i, 3, 5) * 1.5
					draw_line(Vector2(c.x - 15.0, y + wob), Vector2(c.x + 15.0, y - wob),
						ink, 4.0, true)
			"restart":
				var r := 16.0
				draw_arc(c, r, -PI * 0.35, PI * 1.25, 20, ink, 4.0, true)
				_arrow_head(c + Vector2.from_angle(-PI * 0.35) * r,
					Vector2.from_angle(-PI * 0.35 + PI * 0.5), ink)
			"help":
				draw_arc(c, 22.0, 0.0, TAU, 28, ink, 3.0, true)
				var font := get_theme_default_font()
				var fs := 34
				var tsize := font.get_string_size("?", HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
				draw_string(font, c + Vector2(-tsize.x * 0.5, tsize.y * 0.32), "?",
					HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
			"undo":
				# Bogen, der oben nach links zurückführt: "einen Schritt zurück"
				var r := 15.0
				var mid := c + Vector2(2.0, 3.0)
				draw_arc(mid, r, -PI * 0.5, PI * 0.5, 14, ink, 4.0, true)
				draw_line(mid + Vector2(0, -r), mid + Vector2(-13.0, -r), ink, 4.0, true)
				draw_line(mid + Vector2(0, r), mid + Vector2(-8.0, r), ink, 4.0, true)
				_arrow_head(mid + Vector2(-13.0, -r), Vector2.LEFT, ink)

	func _arrow_head(tip: Vector2, dir: Vector2, ink: Color) -> void:
		draw_colored_polygon(PackedVector2Array([
			tip + dir * 7.0,
			tip - dir * 5.0 + dir.orthogonal() * 6.0,
			tip - dir * 5.0 - dir.orthogonal() * 6.0,
		]), ink)

## Räume des Levels als Punkte: geschafft = gefüllt, aktuell = Akzentring,
## offen = blasser Ring. Rechts daneben der Tropfen (Umriss / gefüllt).
class RoomDots:
	extends Control
	var room_count := 1
	var current := 0
	var has_drop := false
	var drop_found := false
	var _pop := 1.0

	func set_state(p_current: int, p_drop_found: bool) -> void:
		var advanced := p_current != current
		var found_now := p_drop_found and not drop_found
		current = p_current
		drop_found = p_drop_found
		if advanced or found_now:
			_pop = 0.0
			var tw := create_tween()
			tw.tween_method(func(v: float) -> void:
				_pop = v
				queue_redraw(), 0.0, 1.0, 0.25) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		queue_redraw()

	func _draw() -> void:
		var ink := PuzzleLevelScene.COLOR_INK
		var accent := PuzzleLevelScene.COLOR_ACCENT
		var gap := 30.0
		var n := room_count if room_count > 1 else 0
		var total := float(maxi(n - 1, 0)) * gap + (38.0 if has_drop else 0.0)
		var x := size.x * 0.5 - total * 0.5
		var y := size.y * 0.5
		for i in n:
			var p := Vector2(x + float(i) * gap, y)
			if i < current:
				var r := 7.0 * (lerpf(1.5, 1.0, _pop) if i == current - 1 else 1.0)
				draw_circle(p, r, ink)
			elif i == current:
				draw_arc(p, 8.0, 0.0, TAU, 20, accent, 3.0, true)
				draw_circle(p, 3.0, accent)
			else:
				draw_arc(p, 6.5, 0.0, TAU, 18, Color(ink, 0.35), 2.0, true)
		if has_drop:
			var dp := Vector2(x + total, y)
			var scale_f := lerpf(1.6, 1.0, _pop) if drop_found else 1.0
			PuzzleLevelScene.draw_drop(self, dp, 10.0 * scale_f,
				accent if drop_found else Color(ink, 0.4), drop_found)

## Tintenreihe im HUD: Tropfen, am Ende Inky selbst.
class InkRow:
	extends Control
	var spent := 0
	var budget := 1
	func _draw() -> void:
		PuzzleLevelScene.draw_ink_row(self, size * 0.5, spent, budget, 1.7)
