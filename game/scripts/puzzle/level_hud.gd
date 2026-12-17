class_name LevelHud
extends CanvasLayer

## HUD der Level-Szene (E4-Aufteilung): Titel, Ziel, Raum-Fortschritt, Menü,
## Undo, Restart, Rückmeldungstext und der Level-Ende-Bildschirm.
## Kennt keine Regeln — die Szene sagt, was anzuzeigen ist.

signal menu_pressed
## Ein Skin-Wechsel auf dem Siegbildschirm ist zu Ende: Inky im Raum zieht nach.
signal skin_worn
signal undo_pressed
signal restart_pressed
signal again_pressed
signal continue_pressed
## Lauf N5: der Knopf „Zur Karte“ im Level-Ende (anders als „Weiter“ immer auf die Karte).
signal map_pressed
signal help_pressed
signal leave_pressed
## Lauf Playtest: der Notiz-Knopf im Pausenmenü (nur Debug-Build).
signal note_pressed
## Lauf N5, Teil 3: „Lösung zeigen“ im Pausenmenü; ein Tipp während des Vorspielens.
signal solution_pressed
signal demo_tapped

const STAR_LABELS := ["END_STAR_DONE", "END_STAR_THRIFTY", "END_STAR_DROP"]
const STAR_PX := 150.0
## Level-Ende: Beginn des ersten Plopps und Abstand der nächsten.
const PLOPP_START := 0.12
const PLOPP_GAP := 0.25
## Unterkante des Zettels hinter der Kopfzeile (HeadPaper).
const HEAD_BOTTOM := 236.0
## Oberkante der Erklärkarten unter der Kopfzeile. Lauf F, 2.5: so tief, dass
## über dem Klebestreifen (ragt 17 px über die Karte, siehe _tape) mindestens
## 10 px frei bleiben: 236 + 12 + 17 ≈ 266. Die Karte klebt am Raum.
const CARD_TOP := 266.0
## Mehrere Karten (Lauf D, 4.3): so lange liegt eine, bevor die nächste kommt.
const CARD_NEXT := 4.0
## Lauf E, 6: Einfallen der Karte und Klebestreifen.
const CARD_DROP := 0.12
const CARD_DROP_SCALE := 1.06
const TAPE_IN := 0.05
const TAPE_TEX := "res://textures/ui/tixo_%d.png"
## Breite des Streifens im Verhältnis zur Karte (Vorschau karte_mit_tixo).
const TAPE_WIDTH := 0.4
## Unterkante, über den Knöpfen (Abstand zum unteren Rand).
const CARD_BOTTOM := 208.0

var title: Label
var head_paper: HeadPaper
var budget_label: Label
## Lauf S2, B2: Hat das Level einen Stern „sparsam“? Wenn nicht (das offene
## Blatt), entfallen „Ziel: N“ und der zweite Platz im Level-Ende.
var has_thrifty_star := true
var _title_lift := 0.0
## Lauf N7, Teil 5: Welt, deren Optik der Raum zeigt (1 bis 5); bestimmt `ui_tinte` von
## Karte und runden Knöpfen. Die Szene setzt sie je Raum (`set_world`).
var world := 1
## So weit rückt der Titel nach unten, wenn „Ziel: N“ fehlt.
const TITLE_DROP := 16.0
var feedback: Label
var dots: RoomDots
var undo_button: UiKit.IconButton
var restart_button: UiKit.IconButton
var back_button: UiKit.IconButton
var win_overlay: Control
var _feedback_tween: Tween
## Lauf T3, A2.1: der Tipp eines Raums, oben in der Mitte unter der
## Kopfzeile (dort, wo sonst die Erklärkarte liegt). Solange eine Karte
## liegt, ist er weg; geht sie, steht er da, bis die Szene ihn nimmt.
var tip_slip: TipSlip
var _tip := ""
var _tip_tween: Tween
var help_button: UiKit.IconButton
var card_box: VBoxContainer
## Die Karten des Raums; gezeigt wird immer nur eine (`_note_index`).
var _note_ids := PackedStringArray()
var _note_index := 0
var _card_next: Tween
var rules_label: Label
## Lauf R1, B7: der ruhige Hinweis, wenn kein Zug mehr geht (Neustart oder zurück).
var stuck_label: Label
var _stuck_tween: Tween
const STUCK_KEY := "HUD_STUCK"
var ink_row: InkRow
var pause_overlay: Control
## Lauf N5, Teil 3: Gibt es für den Raum eine Lösung (Knopf im Pausenmenü)? Die Szene setzt es je Raum.
var solution_ok := false
## „Lösung“ klein oben und die Schutzschicht, die beim Vorspielen jede Eingabe schluckt.
var demo_badge: Label
var demo_shield: Control
var _card_tween: Tween
## Ob Karten liegen, unabhängig davon, wie weit sie schon eingeblendet sind.
var _notes_shown := false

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
	title.add_theme_color_override("font_color", N7Stil.ui_tinte(world))
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.offset_top = 58
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)

	budget_label = Label.new()
	budget_label.add_theme_font_size_override("font_size", 22)
	budget_label.add_theme_color_override("font_color", Color(N7Stil.ui_tinte(world), 0.75))
	budget_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	budget_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	budget_label.offset_top = 98
	budget_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(budget_label)

	# Tinte als Tropfenreihe, Inky selbst als letztes Zeichen (Runde 6, R2).
	ink_row = InkRow.new()
	ink_row.name = "InkRow"
	ink_row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	ink_row.offset_top = 184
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
	dots.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(dots)

	back_button = UiKit.IconButton.new("menu", 84.0)
	back_button.custom_minimum_size = Vector2(84, 84)
	back_button.halo = true
	back_button.n7_welt = world
	back_button.position = Vector2(16, 48)
	back_button.pressed.connect(func() -> void: menu_pressed.emit())
	add_child(back_button)

	# Fragezeichen: holt die Erklärkarte des Raums jederzeit zurück.
	help_button = UiKit.IconButton.new("help", 84.0)
	help_button.custom_minimum_size = Vector2(84, 84)
	help_button.halo = true
	help_button.n7_welt = world
	help_button.anchor_left = 1.0
	help_button.anchor_right = 1.0
	help_button.offset_left = -100
	help_button.offset_right = -16
	help_button.offset_top = 48
	help_button.offset_bottom = 132
	help_button.visible = false
	help_button.pressed.connect(func() -> void: help_pressed.emit())
	add_child(help_button)

	# Erklärkarten (Lauf D, 4.3): immer oben mittig unter der Kopfzeile, in
	# jeder Welt gleich. Mehrere kommen nacheinander an derselben Stelle: nach
	# CARD_NEXT Sekunden oder mit der nächsten Aktion. Sie fressen keine Taps.
	card_box = VBoxContainer.new()
	card_box.name = "Cards"
	card_box.add_theme_constant_override("separation", 4)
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

	stuck_label = Label.new()
	stuck_label.name = "Stuck"
	stuck_label.text = Lang.t(STUCK_KEY)
	stuck_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stuck_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stuck_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	stuck_label.offset_top = -254
	stuck_label.offset_bottom = -208
	stuck_label.add_theme_font_size_override("font_size", 24)
	stuck_label.add_theme_color_override("font_color", Color(PuzzleLevelScene.COLOR_INK, 0.8))
	stuck_label.add_theme_color_override("font_outline_color", PuzzleLevelScene.COLOR_PAPER)
	stuck_label.add_theme_constant_override("outline_size", 8)
	stuck_label.modulate.a = 0.0
	stuck_label.visible = false
	add_child(stuck_label)

	demo_badge = Label.new()
	demo_badge.name = "DemoBadge"
	demo_badge.text = Lang.t("HUD_SOLUTION")
	demo_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	demo_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	demo_badge.set_anchors_preset(Control.PRESET_TOP_WIDE)
	demo_badge.offset_top = 14
	demo_badge.offset_bottom = 48
	demo_badge.add_theme_font_size_override("font_size", 22)
	demo_badge.add_theme_color_override("font_color", Color(PuzzleLevelScene.COLOR_INK, 0.8))
	demo_badge.visible = false
	add_child(demo_badge)

	tip_slip = TipSlip.new()
	tip_slip.name = "Tip"
	tip_slip.modulate.a = 0.0
	add_child(tip_slip)
	SafeArea.watch(self, _apply_safe_area)

func _apply_safe_area() -> void:
	SafeArea.fit([head_paper, title, budget_label, ink_row, rules_label, dots, back_button, help_button,
		undo_button, restart_button, feedback, stuck_label, demo_badge], SafeArea.level_push(SafeArea.view_of(self)))
	_place_tip()

## Überlagerungen (Pause, Levelende): die Mitte des sicheren Bereichs.
func _fit_center(center: Control) -> void:
	SafeArea.watch(center, func() -> void:
		SafeArea.fit([center], SafeArea.insets(SafeArea.view_of(center))))

## Platz für die Erklärkarten: unter der Kopfzeile bis über die Knöpfe.
static func card_top(view: Vector2) -> float:
	return CARD_TOP + SafeArea.level_push(view).x

static func card_bottom(view: Vector2) -> float:
	return view.y - CARD_BOTTOM - SafeArea.level_push(view).y

func _bottom_button(glyph: String, left: float) -> UiKit.IconButton:
	var b := UiKit.IconButton.new(glyph, 104.0)
	b.custom_minimum_size = Vector2(104, 104)
	b.halo = true
	b.n7_welt = world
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

## „Ziel: N“ in der Kopfzeile. Ein Level ohne Stern „sparsam“ (`thrifty_star`
## false, Lauf S2, B2: das offene Blatt) hat kein Ziel: Die Zeile entfällt, und
## der Titel rückt in die Mitte des Zettels, damit keine Lücke bleibt.
func set_par(par: int, thrifty_star: bool = true) -> void:
	has_thrifty_star = thrifty_star
	budget_label.visible = thrifty_star
	budget_label.text = Lang.t("HUD_GOAL") % par if thrifty_star else ""
	var lift := 0.0 if thrifty_star else TITLE_DROP
	title.offset_top += lift - _title_lift
	_title_lift = lift
	head_paper.queue_redraw()

## Lauf N7, Teil 5: Die Optik des Raums (Welt 1 bis 5) färbt Karte und runde Knöpfe.
func set_world(n: int) -> void:
	world = clampi(n, 1, 5)
	if title == null:
		return
	title.add_theme_color_override("font_color", N7Stil.ui_tinte(world))
	budget_label.add_theme_color_override("font_color", Color(N7Stil.ui_tinte(world), 0.75))
	for b: UiKit.IconButton in [back_button, help_button, undo_button, restart_button]:
		if b != null:
			b.n7_welt = world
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

## Lauf R1, B7: Hinweis „kein Zug mehr“ ein- oder ausblenden. Ruhig: weich ein
## (bei „Bewegung reduzieren“ sofort), nie rot, ohne Ton.
func set_stuck(on: bool) -> void:
	if stuck_label == null:
		return
	if _stuck_tween != null:
		_stuck_tween.kill()
		_stuck_tween = null
	if on:
		stuck_label.visible = true
		if bool(GameState.setting("reduce_motion")):
			stuck_label.modulate.a = 1.0
		else:
			_stuck_tween = create_tween()
			_stuck_tween.tween_property(stuck_label, "modulate:a", 1.0, 0.5)
	else:
		stuck_label.modulate.a = 0.0
		stuck_label.visible = false

func stuck_shown() -> bool:
	return stuck_label != null and stuck_label.visible

func clear_message() -> void:
	if feedback != null:
		feedback.text = ""

# ---------------------------------------------------------------- Tipp

## Der Tipp des Raums ("" = keiner). Er bleibt stehen, bis er leer gesetzt
## wird; Meldungen (`message`) schreiben woanders (unten) und stören ihn nicht.
func set_tip(text: String) -> void:
	_tip = text
	if text != "":
		tip_slip.set_text(text)
		_place_tip()
	_sync_tip()

func tip_text() -> String:
	return _tip

## Steht der Tipp gerade sichtbar da (keine Karte liegt darüber)?
func tip_visible() -> bool:
	return _tip != "" and not _notes_shown

func _place_tip() -> void:
	if tip_slip == null or not is_inside_tree():
		return
	var view := get_viewport().get_visible_rect().size
	var safe := SafeArea.rect(view)
	tip_slip.fit(safe.size.x - 2.0 * TipSlip.MARGIN)
	tip_slip.position = Vector2(roundf(safe.position.x + (safe.size.x - tip_slip.size.x) * 0.5),
		card_top(view) + TipSlip.GAP)

func _sync_tip() -> void:
	if tip_slip == null:
		return
	if _tip_tween != null:
		_tip_tween.kill()
	_tip_tween = create_tween()
	_tip_tween.tween_property(tip_slip, "modulate:a", 1.0 if tip_visible() else 0.0, 0.2)

## Der Zettel mit dem Tipp: Papier mit Tintenrand wie die Schildchen im Raum,
## ein Satz, mittig. Frisst keine Eingaben.
class TipSlip:
	extends Control
	const FONT_SIZE := 24
	const PAD := Vector2(16, 9)
	const MARGIN := 28.0
	const GAP := 8.0
	const MAX_WIDTH := 560.0
	var label: Label
	var _text := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		label = Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", FONT_SIZE)
		label.add_theme_constant_override("line_spacing", 0)
		label.add_theme_color_override("font_color", PuzzleLevelScene.COLOR_INK)
		add_child(label)

	func set_text(text: String) -> void:
		_text = text
		label.text = text

	## So breit wie der Satz, höchstens `room` (und MAX_WIDTH); dann bricht er um.
	func fit(room: float) -> void:
		var font := label.get_theme_font("font")
		var wide := minf(MAX_WIDTH, room) - 2.0 * PAD.x
		var one := font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
		var w := minf(ceilf(one.x) + 2.0, wide)
		var h := font.get_multiline_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, w, FONT_SIZE).y
		label.position = PAD
		label.size = Vector2(w, h)
		size = Vector2(w, h) + 2.0 * PAD
		queue_redraw()

	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = PuzzleLevelScene.COLOR_PAPER
		sb.border_color = PuzzleLevelScene.COLOR_INK
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(7)
		sb.anti_aliasing = true
		draw_style_box(sb, Rect2(Vector2.ZERO, size))

# ---------------------------------------------------------------- Erklärkarten

## Die einzige Tintenanzeige im Raum (seit Lauf C): frei, in Echos (davon
## nass), verbraucht, Inky selbst.
func set_ink(spent: int, budget: int, bound: int, wet: int = 0, blotted: int = 0) -> void:
	if ink_row != null:
		ink_row.set_ink(spent, budget, bound, wet, blotted)
		head_paper.budget = budget
		head_paper.queue_redraw()

## Dauerhafte Ansage abweichender Raumregeln; leer = Standard.
func set_rules(parts: PackedStringArray) -> void:
	rules_label.text = "  ·  ".join(parts)
	head_paper.queue_redraw()

func notes_visible() -> bool:
	return _notes_shown

## Legt die Karten des Raums oben in die Mitte, eine nach der anderen.
## Blockiert nichts.
func show_notes(ids: PackedStringArray) -> void:
	_note_ids = PackedStringArray()
	for id in ids:
		if Notes.has(id) and not _note_ids.has(id):
			_note_ids.append(id)
	_note_index = 0
	_stop_card_tweens()
	_notes_shown = not _note_ids.is_empty()
	_sync_tip()
	_clear_cards()
	card_box.modulate.a = 0.0
	if not _notes_shown:
		return
	_put_card(true)

## Wie viele Karten der Raum gerade hat, und welche liegt (Tests).
func note_count() -> int:
	return _note_ids.size()

func note_index() -> int:
	return _note_index

## Eine Aktion ist gespielt: Liegt noch eine Karte bereit, kommt sie, sonst
## verschwinden die Karten.
func advance_notes() -> void:
	if _notes_shown and _note_index + 1 < _note_ids.size():
		next_note()
	else:
		hide_notes()

## Die nächste Karte an dieselbe Stelle; nach der letzten verschwinden sie.
func next_note() -> void:
	if not _notes_shown:
		return
	if _note_index + 1 >= _note_ids.size():
		hide_notes()
		return
	_note_index += 1
	_put_card(false)

## Wo die Karte liegt: waagrecht in der Mitte des sicheren Bereichs, oben
## direkt unter der Kopfzeile.
func card_spot(card_size: Vector2) -> Vector2:
	var view := get_viewport().get_visible_rect().size
	var safe := SafeArea.rect(view)
	return Vector2(roundf(safe.position.x + (safe.size.x - card_size.x) * 0.5), card_top(view))

func _clear_cards() -> void:
	for child in card_box.get_children():
		card_box.remove_child(child)
		child.queue_free()

func _stop_card_tweens() -> void:
	if _card_tween != null:
		_card_tween.kill()
	_card_tween = null
	if _card_next != null:
		_card_next.kill()
	_card_next = null

func _put_card(_first: bool) -> void:
	_stop_card_tweens()
	_clear_cards()
	var card := NoteCard.new(_note_ids[_note_index], false, true, NoteCard.TALL_WIDTH)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card_box.add_child(card)
	if _note_ids.size() > 1:
		# Seitenzahl oben links auf der Karte: Es kommt noch eine.
		var page := Label.new()
		page.name = "Page"
		page.text = "%d / %d" % [_note_index + 1, _note_ids.size()]
		page.add_theme_font_size_override("font_size", 18)
		page.add_theme_color_override("font_color", Color(PuzzleLevelScene.COLOR_INK, 0.6))
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.position = Vector2(12, 6)
		card.add_child(page)
	var tape := _tape(card)
	var card_size := card_box.get_combined_minimum_size()
	card_box.size = card_size
	var spot := card_spot(card_size)
	# Lauf E, 6: Die Karte klebt fest. Sie fällt 0,12 s leicht ein (Maßstab
	# 1,06 auf 1), der Klebestreifen kommt in den letzten 0,05 s dazu.
	card_box.position = spot
	card_box.pivot_offset = card_size * 0.5
	card_box.scale = Vector2.ONE * CARD_DROP_SCALE
	card_box.modulate.a = 0.0
	tape.modulate.a = 0.0
	_card_tween = create_tween().set_parallel(true)
	_card_tween.tween_property(card_box, "modulate:a", 1.0, 0.04)
	_card_tween.tween_property(card_box, "scale", Vector2.ONE, CARD_DROP) 		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_card_tween.tween_property(tape, "modulate:a", 1.0, TAPE_IN).set_delay(CARD_DROP - TAPE_IN)
	if _note_index + 1 < _note_ids.size():
		_card_next = create_tween()
		_card_next.tween_interval(CARD_NEXT)
		_card_next.tween_callback(next_note)

## Lauf E, 6: ein Klebestreifen (tixo_1 bis 3, zufällig) mittig an der
## Oberkante, halb über dem Kartenrand.
func _tape(card: Control) -> TextureRect:
	var tape := TextureRect.new()
	tape.name = "Tape"
	tape.texture = load(TAPE_TEX % randi_range(1, 3)) as Texture2D
	tape.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tape.stretch_mode = TextureRect.STRETCH_SCALE
	tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tape.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var w := NoteCard.TALL_WIDTH * TAPE_WIDTH
	tape.size = Vector2(w, w * 64.0 / 200.0)
	# Der Papierrand der Karte liegt 2 px unter ihrer Oberkante (NoteCard._draw).
	tape.position = Vector2((NoteCard.TALL_WIDTH - w) * 0.5, 2.0 - tape.size.y * 0.5)
	card.add_child(tape)
	return tape

func hide_notes() -> void:
	if not _notes_shown:
		return
	_notes_shown = false
	_sync_tip()
	_stop_card_tweens()
	_card_tween = create_tween()
	_card_tween.tween_property(card_box, "modulate:a", 0.0, 0.2)

# ---------------------------------------------------------------- Pause

func pause_open() -> bool:
	return pause_overlay != null

## Lauf N3 (B): Den Zettel mit der Heftseite im Raum gibt es nicht mehr. Die Zeichnung der Seite liegt
## auf dem großen Blatt des Hintergrunds (SheetDrawing, LevelBackdrop), ohne Antippen.

## Lauf Playtest: das Notizfeld (null, wenn zu).
var note_panel: PlaytestPanel

func note_open() -> bool:
	return note_panel != null and is_instance_valid(note_panel)

## Öffnet das Notizfeld mit dem Zug-Stand `snap` (PlaytestNotes.snapshot).
func open_note(snap: Dictionary) -> PlaytestPanel:
	if note_open():
		return note_panel
	note_panel = PlaytestPanel.new()
	note_panel.setup(snap)
	add_child(note_panel)
	return note_panel

## Lauf N5, Teil 3: Vorspielen an/aus. Solange es läuft, liegt eine unsichtbare Schicht über allem
## (auch über den Knöpfen): jede Eingabe kommt als `demo_tapped` an und beendet das Vorspielen.
func set_demo(on: bool) -> void:
	if demo_badge != null:
		demo_badge.text = Lang.t("HUD_SOLUTION")
		demo_badge.visible = on
	if on and demo_shield == null:
		demo_shield = Control.new()
		demo_shield.name = "DemoShield"
		demo_shield.set_anchors_preset(Control.PRESET_FULL_RECT)
		demo_shield.mouse_filter = Control.MOUSE_FILTER_STOP
		demo_shield.gui_input.connect(func(ev: InputEvent) -> void:
			if (ev is InputEventMouseButton or ev is InputEventScreenTouch) and ev.pressed:
				demo_tapped.emit())
		add_child(demo_shield)
	elif not on and demo_shield != null:
		demo_shield.queue_free()
		demo_shield = null

func demo_on() -> bool:
	return demo_shield != null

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
	_fit_center(center)
	var card := UiKit.PaperCard.new("dialog", 600.0)
	card.name = "PauseCard"
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 30)   # Luft für die Rinner
	card.add_child(box)
	var head := Label.new()
	head.text = Lang.t("HUD_PAUSE")
	head.add_theme_font_override("font", load(UiKit.BUTTON_FONT) as Font)
	head.add_theme_font_size_override("font_size", 44)
	head.add_theme_color_override("font_color", UiKit.COLOR_INK)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var resume := UiKit.button("BTN_CONTINUE", Vector2(400, 106), 34, true)
	resume.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	resume.pressed.connect(close_pause)
	box.add_child(resume)
	# Luft für die Tropfen unter der gefüllten Pille
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	box.add_child(gap)
	if solution_ok:
		var show := UiKit.button("BTN_SHOW_SOLUTION", Vector2(364, 96), 28)
		show.name = "SolutionButton"
		show.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		show.pressed.connect(func() -> void: solution_pressed.emit())
		box.add_child(show)
	var notes := UiKit.button("BTN_NOTES", Vector2(364, 96), 28)
	notes.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	notes.pressed.connect(func() -> void: add_child(NotesPanel.new()))
	box.add_child(notes)
	if TestMode.available():
		var note := UiKit.button("Notiz", Vector2(364, 96), 28)
		note.name = "NoteButton"
		note.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		note.pressed.connect(func() -> void: note_pressed.emit())
		box.add_child(note)
	var leave := UiKit.button("BTN_TO_MAP", Vector2(364, 96), 28)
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
		has_drop: bool, secret_found: bool, scrap: String = "", scrap_big: bool = false,
		secret_only: bool = false) -> void:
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
	_fit_center(center)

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
	var plopps := 0
	for i in 3:
		if i == 1 and not has_thrifty_star:
			continue            # das offene Blatt: zwei Plätze statt drei
		var earned: bool = flags[i]
		var before: bool = kept[i]
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.custom_minimum_size = Vector2(162, 0)
		star_row.add_child(col)
		var slot := UiKit.picture(WorldMap.star_tex(i, false), STAR_PX)
		slot.name = "Slot%d" % i
		slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(slot)
		var star := UiKit.picture(WorldMap.star_tex(i, true), STAR_PX)
		star.name = "Star%d" % i
		star.size = Vector2(STAR_PX, STAR_PX)
		star.pivot_offset = star.size * 0.5
		star.visible = earned or before
		slot.add_child(star)
		if not earned:
			star.modulate.a = 0.4          # früher verdient: blass
		var label := Label.new()
		label.text = Lang.t(STAR_LABELS[i])
		label.add_theme_font_override("font", load(UiKit.BUTTON_FONT) as Font)
		label.add_theme_font_size_override("font_size", 24)
		label.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, 1.0 if earned else 0.6))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(label)
		var sub := Label.new()
		sub.text = ""
		if i == 2 and not has_drop:
			sub.text = Lang.t("END_NONE_HERE")
		elif not earned and before:
			sub.text = Lang.t("END_ALREADY")
		elif i == 1 and not earned:
			sub.text = Lang.t("END_FEWER_ECHOES")
		sub.add_theme_font_size_override("font_size", 18)
		sub.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, 0.65))
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(sub)
		# Sterne erscheinen nacheinander, jeder mit eigenem kleinen Moment.
		if earned:
			_plopp(slot, star, i, PLOPP_START + PLOPP_GAP * float(plopps))
			plopps += 1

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
		secret.text = Lang.t("END_SECRET")
		secret.add_theme_font_size_override("font_size", 24)
		secret.add_theme_color_override("font_color", UiKit.COLOR_ACCENT)
		secret.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(secret)
	# Lauf N5, Teil 2: Wer nur über den geheimen Ausgang kam, sagt es der Karte nicht weiter:
	# Das nächste Level öffnet erst mit dem normalen Ausgang.
	if secret_only:
		var open := Label.new()
		open.name = "SecretOpen"
		open.text = Lang.t("END_SECRET_OPEN")
		open.custom_minimum_size = Vector2(430, 0)
		open.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		open.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		open.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		open.add_theme_font_size_override("font_size", 20)
		open.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, 0.7))
		vbox.add_child(open)

	# Lauf S1, Strang 4 / S2, A2: Ist ein Skin frei geworden, trägt Inky ihn schon
	# jetzt (gezeigt gemerkt, gespeichert, egal wie der Spieler den Bildschirm
	# verlässt). Die Vorführung (nach den Sternen) wechselt vom bisherigen zum neuen
	# Skin und hält nichts auf: die Knöpfe gelten sofort.
	var fresh := SkinReveal.pending_for_win()
	if not fresh.is_empty():
		var from := SkinReveal.claim(fresh)
		var reveal := SkinReveal.new()
		reveal.name = "SkinReveal"
		reveal.hero_height = 120.0
		reveal.setup(fresh, from)
		reveal.worn.connect(func(_id: String) -> void: skin_worn.emit())
		vbox.add_child(reveal)
		reveal.run(PLOPP_START + PLOPP_GAP * float(plopps) + 0.8)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 26)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(buttons)

	var again := UiKit.IconButton.new("restart", 92.0)
	again.name = "Again"
	again.n7_welt = world
	again.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	again.pressed.connect(func() -> void: again_pressed.emit())
	buttons.add_child(again)

	var next_btn := UiKit.button("BTN_CONTINUE", Vector2(290, 92), 36, true)
	next_btn.name = "Continue"
	next_btn.pressed.connect(func() -> void: continue_pressed.emit())
	buttons.add_child(next_btn)

	# Zur Karte führt derselbe Weg wie "Weiter": Nur er bringt die neuen Sterne
	# und nach einem Abschlusslevel die Bildfolge mit.
	var map_btn := UiKit.IconButton.new("map", 92.0)
	map_btn.name = "ToMap"
	map_btn.n7_welt = world
	map_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	map_btn.pressed.connect(func() -> void: map_pressed.emit())
	buttons.add_child(map_btn)

## Ein verdienter Stern ploppt nach `delay` in seinen Platz (stern_N_plopp), mit
## Ton; danach steht das volle Bild. "Bewegung reduzieren": nur das volle Bild.
func _plopp(slot: Control, star: Control, i: int, delay: float) -> void:
	var tw := star.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func() -> void: SoundBank.play("star"))
	if ObjectArt.reduced():
		return
	var strip := "stern_%d_plopp%s" % [i + 1, "_blau" if i == 2 else ""]
	var tex := load(UiKit.EFFECT_TEX + strip + ".png") as Texture2D
	var meta := LevelFx.info(strip)
	var n := int(meta.get("frames", 8))
	var side := float(tex.get_height())
	var art := AtlasTexture.new()
	art.atlas = tex
	art.region = Rect2(0, 0, side, side)
	# Im Streifen ist der Stern größer gemalt: In STAR_PX liegt er genau auf
	# dem vollen Bild.
	var pop := UiKit.picture(art, STAR_PX)
	pop.name = "Plopp%d" % i
	pop.size = Vector2(STAR_PX, STAR_PX)
	slot.add_child(pop)
	star.modulate.a = 0.0
	tw.tween_method(func(v: float) -> void:
		art.region.position.x = side * float(mini(int(v), n - 1)),
		0.0, float(n), float(n) / float(meta.get("fps", 18.0)))
	tw.tween_callback(func() -> void:
		star.modulate.a = 1.0
		pop.hide())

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
		w = maxf(w, (float(budget) * InkDrops.STEP + 26.0) * InkRow.SCALE)
		w = maxf(w, float(hud.dots.room_count) * 30.0 + 40.0)
		# zwischen die beiden runden Knöpfe
		w = clampf(w + 56.0, 260.0, size.x - 236.0)
		draw_style_box(style(), Rect2((size.x - w) * 0.5, 54.0, w, LevelHud.HEAD_BOTTOM - 54.0))

	## Lauf N7, Teil 5: Fläche, Rahmen und Ecken laut stil.json, Rahmen in ui_tinte der Welt.
	func style() -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = N7Stil.karte_flaeche()
		sb.border_color = N7Stil.ui_tinte(hud.world)
		sb.set_border_width_all(roundi(N7Stil.karte_randbreite()))
		sb.set_corner_radius_all(roundi(N7Stil.karte_eckenradius()))
		sb.anti_aliasing = true
		return sb

## Räume des Levels als Punkte: geschafft = gefüllt, aktuell = Akzentring,
## offen = blass. Rechts daneben der Fetzen (blass / gefunden).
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
		var accent := PuzzleLevelScene.COLOR_ACCENT
		var gap := 30.0
		var n := room_count if room_count > 1 else 0
		var total := float(maxi(n - 1, 0)) * gap + (38.0 if has_drop else 0.0)
		var x := size.x * 0.5 - total * 0.5
		var y := size.y * 0.5
		for i in n:
			var p := Vector2(x + float(i) * gap, y)
			# Kleckse der Karte (pfad_punkt): voll, umringt, blass.
			var px := 30.0
			var a := 1.0
			if i < current:
				px *= lerpf(1.5, 1.0, _pop) if i == current - 1 else 1.0
			elif i == current:
				draw_arc(p, 11.0, 0.0, TAU, 24, accent, 3.0, true)
				px = 24.0
			else:
				a = 0.25
			draw_texture_rect(WorldMap.dot_tex(i), Rect2(p - Vector2(px, px) * 0.5, Vector2(px, px)), false, Color(1, 1, 1, a))
		if has_drop:
			var dp := Vector2(x + total, y)
			var scale_f := lerpf(1.6, 1.0, _pop) if drop_found else 1.0
			var s := 50.0 * scale_f
			ObjectArt.draw(self, "fetzen", 0, Rect2(dp - Vector2(s, s) * 0.5, Vector2(s, s)),
				ObjectArt.FULL, Color(1, 1, 1, 1.0 if drop_found else 0.32))

## Tintenreihe im HUD: Tropfen, am Ende Inky selbst. Seit Lauf C die einzige
## Tintenanzeige im Raum, darum etwas größer (2,0 statt 1,7).
class InkRow:
	extends Control
	const SCALE := 2.0
	var drops := InkDrops.new(SCALE)
	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		drops.attach(self)
	func set_ink(spent: int, budget: int, bound: int, wet: int = 0, blotted: int = 0) -> void:
		drops.set_ink(spent, budget, bound, wet, blotted)
	func _draw() -> void:
		drops.draw(size * 0.5)
