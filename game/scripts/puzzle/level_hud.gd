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

const STAR_LABELS := ["Geschafft", "Sparsam", "Tropfen"]
const STAR_PX := 150.0

var title: Label
var head_paper: HeadPaper
var budget_label: Label
var feedback: Label
var dots: RoomDots
var undo_button: UiKit.IconButton
var restart_button: UiKit.IconButton
var win_overlay: Control
var _feedback_tween: Tween
var help_button: UiKit.IconButton
var card_box: VBoxContainer
var rules_label: Label
var ink_row: InkRow
var pause_overlay: Control
var _card_tween: Tween

func build(level_name: String, room_count: int, has_drop: bool) -> void:
	# Heller Zettel hinter Titel, Ziel, Punkten und Tinte: Der Hintergrund darf
	# dahinter voll (Welt 1) oder dunkel (Welt 3) sein.
	head_paper = HeadPaper.new()
	head_paper.name = "HeadPaper"
	head_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	head_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_paper.hud = self
	add_child(head_paper)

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
	ink_row.offset_top = 190
	ink_row.offset_bottom = 232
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

	var back := UiKit.IconButton.new("menu", 84.0)
	back.custom_minimum_size = Vector2(84, 84)
	back.halo = true
	back.position = Vector2(16, 48)
	back.pressed.connect(func() -> void: menu_pressed.emit())
	add_child(back)

	# Fragezeichen: holt die Erklärkarte des Raums jederzeit zurück.
	help_button = UiKit.IconButton.new("help", 84.0)
	help_button.custom_minimum_size = Vector2(84, 84)
	help_button.halo = true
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

func _bottom_button(glyph: String, left: float) -> UiKit.IconButton:
	var b := UiKit.IconButton.new(glyph, 104.0)
	b.custom_minimum_size = Vector2(104, 104)
	b.halo = true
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
	head_paper.queue_redraw()

func set_undo_available(available: bool) -> void:
	undo_button.dimmed = not available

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

func set_ink(spent: int, budget: int, bound: int) -> void:
	if ink_row != null:
		ink_row.set_ink(spent, budget, bound)
		head_paper.budget = budget
		head_paper.queue_redraw()

## Dauerhafte Ansage abweichender Raumregeln; leer = Standard.
func set_rules(parts: PackedStringArray) -> void:
	rules_label.text = "  ·  ".join(parts)
	head_paper.queue_redraw()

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
	var card := UiKit.PaperCard.new("dialog", 600.0)
	card.name = "PauseCard"
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	card.add_child(box)
	var head := Label.new()
	head.text = "Pause"
	head.add_theme_font_override("font", load(UiKit.BUTTON_FONT) as Font)
	head.add_theme_font_size_override("font_size", 44)
	head.add_theme_color_override("font_color", UiKit.COLOR_INK)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var resume := UiKit.button("Weiter", Vector2(400, 106), 34, true)
	resume.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	resume.pressed.connect(close_pause)
	box.add_child(resume)
	# Luft für die Tropfen unter der gefüllten Pille
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	box.add_child(gap)
	var notes := UiKit.button("Notizen", Vector2(364, 96), 28)
	notes.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	notes.pressed.connect(func() -> void: add_child(NotesPanel.new()))
	box.add_child(notes)
	var leave := UiKit.button("Zur Karte", Vector2(364, 96), 28)
	leave.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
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

	var panel := UiKit.PaperCard.new("levelende", 630.0)
	panel.name = "EndCard"
	center.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)

	var head := Label.new()
	head.text = level_name
	head.add_theme_font_override("font", load(UiKit.BUTTON_FONT) as Font)
	head.add_theme_font_size_override("font_size", 46)
	head.add_theme_color_override("font_color", UiKit.COLOR_INK)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(head)

	# Drei Sterne nebeneinander, jeder mit seinem Ziel darunter. Der dritte
	# (Tropfen) ist blau.
	var star_row := HBoxContainer.new()
	star_row.name = "Stars"
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	star_row.add_theme_constant_override("separation", 8)
	vbox.add_child(star_row)
	for i in 3:
		var earned: bool = flags[i]
		var before: bool = kept[i]
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.custom_minimum_size = Vector2(162, 0)
		star_row.add_child(col)
		var slot := UiKit.picture(load(UiKit.EFFECT_TEX + "stern_leer.png"), STAR_PX)
		slot.name = "Slot%d" % i
		slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(slot)
		var star := UiKit.picture(load(UiKit.EFFECT_TEX
			+ ("stern_voll_blau.png" if i == 2 else "stern_voll.png")), STAR_PX)
		star.name = "Star%d" % i
		star.size = Vector2(STAR_PX, STAR_PX)
		star.pivot_offset = star.size * 0.5
		star.visible = earned or before
		slot.add_child(star)
		if not earned:
			star.modulate.a = 0.4          # früher verdient: blass
		var label := Label.new()
		label.text = STAR_LABELS[i]
		label.add_theme_font_override("font", load(UiKit.BUTTON_FONT) as Font)
		label.add_theme_font_size_override("font_size", 24)
		label.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, 1.0 if earned else 0.6))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(label)
		var sub := Label.new()
		sub.text = ""
		if i == 2 and not has_drop:
			sub.text = "hier keiner"
		elif not earned and before:
			sub.text = "schon geschafft"
		elif i == 1 and not earned:
			sub.text = "nie mehr Echos\nals das Ziel"
		sub.add_theme_font_size_override("font_size", 18)
		sub.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, 0.65))
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(sub)
		# Sterne erscheinen nacheinander, jeder mit eigenem kleinen Moment.
		if earned:
			star.modulate.a = 0.0
			var tw := star.create_tween()
			tw.tween_interval(0.12 + 0.16 * float(i))
			tw.tween_property(star, "modulate:a", 1.0, 0.1)
			star.scale = Vector2(0.4, 0.4)
			tw.parallel().tween_property(star, "scale", Vector2.ONE, 0.2) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_callback(func() -> void: SoundBank.play("star"))

	# Der Text des Fetzens gehört zum dritten Stern (Runde 5, B1).
	if has_drop and (flags[2] or kept[2]) and scrap != "":
		var quote := Label.new()
		quote.name = "ScrapText"
		quote.text = "„%s“" % scrap
		quote.custom_minimum_size = Vector2(430, 0)
		quote.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		quote.add_theme_font_size_override("font_size", 30 if scrap_big else 24)
		quote.add_theme_color_override("font_color", UiKit.COLOR_INK)
		vbox.add_child(quote)

	if secret_found:
		var secret := Label.new()
		secret.text = "Geheimen Weg entdeckt!"
		secret.add_theme_font_size_override("font_size", 24)
		secret.add_theme_color_override("font_color", UiKit.COLOR_ACCENT)
		secret.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(secret)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(buttons)

	var again := UiKit.IconButton.new("restart", 92.0)
	again.name = "Again"
	again.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	again.pressed.connect(func() -> void: again_pressed.emit())
	buttons.add_child(again)

	var next_btn := UiKit.button("Weiter", Vector2(310, 92), 36, true)
	next_btn.name = "Continue"
	next_btn.pressed.connect(func() -> void: continue_pressed.emit())
	buttons.add_child(next_btn)

	# Zur Karte führt derselbe Weg wie "Weiter": Nur er bringt die neuen Sterne
	# und nach einem Abschlusslevel die Bildfolge mit.
	var map_btn := UiKit.IconButton.new("map", 92.0)
	map_btn.name = "ToMap"
	map_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	map_btn.pressed.connect(func() -> void: continue_pressed.emit())
	buttons.add_child(map_btn)

	# Kikis Playtest-Werkzeug: Feedback direkt vom Erfolgserlebnis aus.
	var fb := Button.new()
	fb.text = "Feedback geben"
	UiKit._strip(fb)
	fb.add_theme_font_size_override("font_size", 20)
	for st in ["font_color", "font_hover_color", "font_pressed_color"]:
		fb.add_theme_color_override(st, Color(UiKit.COLOR_INK, 0.7))
	fb.custom_minimum_size = Vector2(0, 56)
	fb.focus_mode = Control.FOCUS_NONE
	fb.pressed.connect(func() -> void:
		fb.disabled = true
		feedback_pressed.emit())
	vbox.add_child(fb)

# ---------------------------------------------------------------- Bausteine

## Der helle Zettel hinter der Kopfzeile, so breit wie sein Inhalt.
class HeadPaper:
	extends Control
	var hud: LevelHud
	var budget := 0

	func _width_of(l: Label) -> float:
		return l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			l.get_theme_font_size("font_size")).x

	func _draw() -> void:
		var w := maxf(_width_of(hud.title), _width_of(hud.rules_label))
		w = maxf(w, (float(budget) * InkDrops.STEP + 26.0) * 1.7)
		w = maxf(w, float(hud.dots.room_count) * 30.0 + 40.0)
		# zwischen die beiden runden Knöpfe
		w = clampf(w + 56.0, 260.0, size.x - 236.0)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.972, 0.952, 0.905, 0.88)
		sb.set_corner_radius_all(22)
		sb.shadow_color = Color(0, 0, 0, 0.16)
		sb.shadow_size = 5
		draw_style_box(sb, Rect2((size.x - w) * 0.5, 54.0, w, 182.0))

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
	var drops := InkDrops.new(1.7)
	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		drops.attach(self)
	func set_ink(spent: int, budget: int, bound: int) -> void:
		drops.set_ink(spent, budget, bound)
	func _draw() -> void:
		drops.draw(size * 0.5)
