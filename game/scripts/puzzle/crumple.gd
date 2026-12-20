class_name Crumple
extends RefCounted

## Welt 3 „Origami“ (Lauf T4 B3): Knitterfalten. Zwölf Ebenen (`knitter_01` bis
## `knitter_12`), fast ganz durchsichtig: Faltlinien und weicher Schatten.
##
##   CrumpleLayer  Jeder Neustart oder Tod in einem Raum legt die nächste Ebene
##                 über den Raumhintergrund, höchstens zwölf, unter dem
##                 Spielfeld. Beim Verlassen des Raums wieder weg.
##   FoldWipe      Der Raumwechsel: Das Blatt klappt auf und liegt flach und
##                 zerknittert da, alle zwölf Ebenen sichtbar (fold_wipe.gd).
##
## Die Bilder des Pakets sind 1290 × 2796; für das Hochformat auf 540 × 1171
## verkleinert (zwölf Ebenen wären sonst gut 170 MB im Speicher, jetzt etwa
## 30 MB). Sie werden erst gebraucht geladen und beim Verlassen von Welt 3
## wieder losgelassen.

const COUNT := 12
const DIR := "res://textures/knitter/knitter_%02d.png"
## Die Einkleidung (WorldTheme.look), in der es Knitterfalten gibt.
const LOOK := 3

static var _tex: Dictionary = {}

## Ebene `i` (1 bis COUNT).
static func tex(i: int) -> Texture2D:
	var n := clampi(i, 1, COUNT)
	if not _tex.has(n):
		_tex[n] = load(DIR % n) as Texture2D
	return _tex[n]

## Alle Ebenen vorab laden (im Hintergrund), damit der erste Raumwechsel nicht stockt.
static func warm() -> void:
	for i in range(1, COUNT + 1):
		if not _tex.has(i):
			ResourceLoader.load_threaded_request(DIR % i)

static func loaded() -> int:
	return _tex.size()

static func release() -> void:
	_tex.clear()

## Die Ebene deckt den Schirm, mittig (wie der Hintergrund, `cover`).
static func cover_rect(t: Texture2D, view: Vector2) -> Rect2:
	var ts := t.get_size()
	var k := maxf(view.x / ts.x, view.y / ts.y)
	var size := ts * k
	return Rect2((view - size) * 0.5, size)

## Gilt für den gezeigten Raum (Welt 3, nicht in einem Raum mit fremder Optik; Lauf N14 C: auch ein Raum
## mit `skin: 3` in einem Level einer anderen Welt)?
static func applies(scene: PuzzleLevelScene) -> bool:
	if scene == null or scene.data == null:
		return false
	if scene.data.skin == LOOK:
		return true
	return scene.theme_res != null and scene.theme_res.look == LOOK and scene.data.appearance() == 0

## Die Ebenen über dem Raumhintergrund (CanvasLayer -1 hinter den Räumen, nach
## den Hintergründen eingehängt, also über ihnen).
class CrumpleLayer:
	extends CanvasLayer

	const FADE := 0.28
	var scene: PuzzleLevelScene
	## Wie viele Ebenen liegen (0 bis COUNT).
	var shown := 0
	var _sprites: Array[Sprite2D] = []
	var _tw: Tween
	## Wie oft eine Ebene dazukam (Tests).
	var laid := 0

	func _ready() -> void:
		layer = -1
		name = "Crumple"
		get_viewport().size_changed.connect(_layout)

	func _exit_tree() -> void:
		var vp := get_viewport()
		if vp != null and vp.size_changed.is_connected(_layout):
			vp.size_changed.disconnect(_layout)
		Crumple.release()

	func count() -> int:
		return shown

	## Sichtbare Ebenen (nicht ganz durchsichtig; Tests).
	func visible_layers() -> int:
		var n := 0
		for s in _sprites:
			if s.visible and s.modulate.a > 0.0:
				n += 1
		return n

	## `animate`: Die neue Ebene blendet ein (nicht bei „Bewegung reduzieren“).
	func set_count(n: int, animate: bool = false) -> void:
		n = clampi(n, 0, Crumple.COUNT)
		if _tw != null:
			_tw.kill()
			_tw = null
		var before := shown
		shown = n
		while _sprites.size() < n:
			var s := Sprite2D.new()
			s.texture = Crumple.tex(_sprites.size() + 1)
			s.centered = false
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			_sprites.append(s)
			add_child(s)
		for i in _sprites.size():
			_sprites[i].visible = i < n
			_sprites[i].modulate.a = 1.0
		_layout()
		if n > before:
			laid += n - before
			if animate and not ObjectArt.reduced():
				var fresh := _sprites[n - 1]
				fresh.modulate.a = 0.0
				_tw = create_tween()
				_tw.tween_property(fresh, "modulate:a", 1.0, FADE)

	## Der Raum zeigt die Falten nicht (fremde Optik): ausgeblendet, Zahl bleibt.
	func set_shown(on: bool) -> void:
		visible = on

	func _layout() -> void:
		if not is_inside_tree():
			return
		var view := get_viewport().get_visible_rect().size
		for s in _sprites:
			var r := Crumple.cover_rect(s.texture, view)
			s.position = r.position
			s.scale = r.size / s.texture.get_size()
