class_name PuzzleLevelData
extends RefCounted

## Geparste Level-Textdatei (game/levels/*.txt).
## Header: "# key: value"-Zeilen, danach das Grid, ein Zeichen pro Zelle.
## Zeichenlegende: siehe game/levels/LEGEND.md — die Datei dort ist verbindlich.

const MAX_COLS := 10
const MAX_ROWS := 14
## Lauf R1, A3: Karten, die ein Ereignis zeigt und kein Raum beim Betreten (Header `note:`
## nennt sie vielleicht noch; geladen werden sie nicht). „Das letzte Stück“ kommt
## beim ersten Auflösen (puzzle_level.gd, on_death).
const EVENT_NOTES := ["letztes"]
## Lauf N12 (D4): Karten, die der Spieler nie sieht (siehe Notes.HIDDEN); der Raum nennt sie weiter, die Anzeige nicht.
const HIDDEN_NOTES := ["offenes_blatt"]

var id: String = ""
var display_name: String = ""
var par: int = 0
var ink: int = 0
var radius: int = 3
var wet_on: bool = false
## wet: forever — nasse Echos trocknen nur im Lampenlicht (Abschlusslevel Welt 3).
var wet_forever: bool = false
var wet_actions: int = 2
var wind: int = 0
var mechanics: PackedStringArray = PackedStringArray()
## Textloser Gesten-Hinweis für Lehrräume: "throw" | "suck" | "tap" und die
## Zielzelle (Header `hint: throw 4,4`). Reine Darstellung, keine Regel.
var hint_kind: String = ""
var hint_cell: Vector2i = Vector2i(-1, -1)
## Erklärkarten dieses Raums (Header `note: pfuetze` oder `note: a, b`), IDs
## aus res://data/notes.json. Reine Darstellung.
var notes: PackedStringArray = PackedStringArray()
## Zeigen vor Sagen (Header `demo: x,y`): ein Probe-Klecks fällt beim Betreten
## sichtbar von dieser Zelle. Reine Darstellung, verändert keinen Zustand.
var demo_cell: Vector2i = Vector2i(-1, -1)
var cols: int = 0
var rows: int = 0
var spawn: Vector2i = Vector2i(-1, -1)
var exit_cell: Vector2i = Vector2i(-1, -1)
## Geheimer Ausgang 'X' (optional) und Tintentropfen '*' (optional).
var secret_cell: Vector2i = Vector2i(-1, -1)
var drop_cell: Vector2i = Vector2i(-1, -1)
var has_placement_points: bool = false
var rifts: Array[Vector2i] = []
var lamps: Array[Vector2i] = []
var magnets: Array[Vector2i] = []
var scale_l: Vector2i = Vector2i(-1, -1)
var scale_r: Vector2i = Vector2i(-1, -1)
var start_blocks: Array[Vector2i] = []
var start_boulders: Array[Vector2i] = []
var start_eaters: Array[Vector2i] = []
## Welt 3 / Welt 4 (Lauf A, A2). Header `fold: inverse`: Faltböden sind fest
## und klappen WEG, solange ihre Platte gedrückt ist. Header `bamboo: n`:
## höchste Bambushöhe über dem Spross (Default 3).
var fold_inverse: bool = false
var bamboo_max: int = 3
var start_ships: Array[Vector2i] = []   # Papierschiff 'b' (die Zelle ist Wasser)
var start_koi: Array[Vector2i] = []     # Koi 'C' (die Zelle ist Wasser), nach (y, x)
var sprouts: Array[Vector2i] = []       # Bambus-Sprosse 'Y', nach (y, x)
var scissors: Array[Vector2i] = []      # Scheren (Lichtfallen) 'L', zeilenweise
var has_frog: bool = false
var has_brush: bool = false
var has_fold: bool = false
## Irgendeine Zelle der Welten 3/4 im Raum? Sonst überspringt is_solid die
## neuen Abfragen (reine Beschleunigung, keine Regel).
var has_new: bool = false
## Welt 4 "Regen" (Lauf T1). Header `rain: n` (Vorgabe 3, 0 = kein Regen),
## `dark: k` (Vorgabe 3, 0 = keine Dunkelheit).
var rain: int = 0
var dark_k: int = 0
var cloud: Vector2i = Vector2i(-1, -1)  # Wolke 'K': Startzelle ihrer Mitte
var soft: Array[Vector2i] = []          # Weichpapier 'u', zeilenweise
var start_dark: Array[Vector2i] = []    # dunkle Zellen 'd'
## Lauf T2, 2.5: Header `end: dark`, der Abschlussraum ohne Ausgang.
var end_dark: bool = false
var has_w4: bool = false                # Regen oder Dunkelheit: Zusatz im Zustand
## Welt 2 als Wut (Lauf T3, B1): Glut 'g' beim Start (zeilenweise), rissige
## Wand '%'.
## Lauf T3, B2: Header `look: n`. Der Raum sieht aus wie ein Raum von Welt n
## (Rückfall im Bonuslevel von Welt 2). Reine Darstellung, keine Regel.
var look: int = 0
var embers: Array[Vector2i] = []
var has_ember: bool = false
var has_crack: bool = false
## Lauf T4 B, Welt 3: der Frosch als Figur.
## Header `frog_uses: n`: Jeder Frosch des Raums wirft n-mal, dann taucht er ab
## und seine Zelle ist Wasser (Regel, PuzzleRules.frog_left). 0 = unbegrenzt.
var frog_uses: int = 0
## Header `frog_mood: 0|1|2` (wach, müde, sehr müde). Reine Darstellung,
## -1 = fehlt.
var frog_mood: int = -1
## Header `fold_of: w01_LL_RR`: der Raum ist der nachgefaltete Raum aus Welt 1
## (check_rooms L3). Reine Prüfangabe, keine Darstellung, keine Regel.
var fold_of: String = ""
## Header `skin: n`: Der Raum trägt die Optik von Welt n, ohne Grundriss-
## Pflicht (anders als `look`). Reine Darstellung, siehe appearance().
var skin: int = 0
## Leere Stelle '_' (Lauf T4 B): Deko ohne Regel, der nasse Fleck mit dem
## blassen Umriss des Froschs. Die Zelle ist Luft wie '.'; der Fleck liegt auf
## der Zelle darunter.
var empty_spots: Array[Vector2i] = []
## Lauf T5, 1.1: alte Echos 'A' beim Start (vorgesetzte trockene Echos; die
## Zelle ist Luft, im Zustand sind sie Statuen mit der Marke "A").
var start_old: Array[Vector2i] = []
## Lauf T5, 1.2: Header `free: true`, der letzte Raum (das offene Blatt). Er darf
## mehrere Lösungen haben; Inky wirft dort sein letztes Stück nicht.
var free: bool = false
var error: String = ""

# Grid als Array von Strings (eine Zeile pro Reihe); 'S' ist bereits zu '.'
# normalisiert, spawn separat. Zugriff nur über at().
var _lines: PackedStringArray = PackedStringArray()

static func load_from_file(path: String) -> PuzzleLevelData:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		var d := PuzzleLevelData.new()
		d.error = "Datei nicht lesbar: " + path
		return d
	var data := parse(f.get_as_text(), path.get_file().get_basename())
	return data

static func parse(text: String, p_id: String) -> PuzzleLevelData:
	var d := PuzzleLevelData.new()
	d.id = p_id
	var grid_lines: Array[String] = []
	for raw_line in text.split("\n"):
		var line := raw_line.strip_edges(false, true)  # rechts trimmen, links Grid erhalten
		if line.begins_with("#") and line.contains(":") and grid_lines.is_empty():
			var body := line.trim_prefix("#").strip_edges()
			var idx := body.find(":")
			var key := body.substr(0, idx).strip_edges()
			var value := body.substr(idx + 1).strip_edges()
			match key:
				"name": d.display_name = value
				"par": d.par = int(value)
				"ink": d.ink = int(value)
				"radius": d.radius = int(value)
				"wet":
					d.wet_on = value == "on" or value == "forever"
					d.wet_forever = value == "forever"
				"wet_actions": d.wet_actions = int(value)
				"wind": d.wind = int(value)
				"fold": d.fold_inverse = value == "inverse"
				"bamboo": d.bamboo_max = int(value)
				"rain": d.rain = int(value) if value != "" else 3
				"dark": d.dark_k = int(value) if value != "" else 3
				"end": d.end_dark = value == "dark"
				"look": d.look = int(value)
				"frog_uses": d.frog_uses = int(value)
				"frog_mood": d.frog_mood = int(value)
				"fold_of": d.fold_of = value
				"skin": d.skin = int(value)
				"free": d.free = value == "true" or value == ""
				"note":
					for n in value.split(","):
						# Lauf R1, A3: Ereigniskarten kommen nicht beim Betreten (nur bei dem Ereignis)
						if n.strip_edges() != "" and not EVENT_NOTES.has(n.strip_edges()) and not HIDDEN_NOTES.has(n.strip_edges()):
							d.notes.append(n.strip_edges())
				"demo":
					var dxy := value.split(",")
					if dxy.size() == 2:
						d.demo_cell = Vector2i(int(dxy[0]), int(dxy[1]))
				"hint":
					var parts := value.split(" ", false)
					if parts.size() == 2 and parts[1].contains(","):
						d.hint_kind = parts[0]
						var xy := parts[1].split(",")
						d.hint_cell = Vector2i(int(xy[0]), int(xy[1]))
				"mechanics":
					for m in value.split(","):
						d.mechanics.append(m.strip_edges())
				_: pass  # unbekannte Keys sind erlaubt (z. B. trap — nur Solver)
		elif line.strip_edges().is_empty():
			continue
		else:
			grid_lines.append(line)
	if grid_lines.is_empty():
		d.error = "Kein Grid gefunden"
		return d
	d.rows = grid_lines.size()
	d.cols = grid_lines[0].length()
	if d.rows > MAX_ROWS or d.cols > MAX_COLS:
		d.error = "Grid zu groß: %dx%d (max %dx%d)" % [d.cols, d.rows, MAX_COLS, MAX_ROWS]
		return d
	for r in d.rows:
		var line := grid_lines[r]
		if line.length() != d.cols:
			d.error = "Zeile %d hat Länge %d, erwartet %d" % [r, line.length(), d.cols]
			return d
		for c in d.cols:
			var ch := line[c]
			var cell := Vector2i(c, r)
			match ch:
				"S":
					if d.spawn.x >= 0:
						d.error = "Mehr als ein Spawnpunkt"
						return d
					d.spawn = cell
					line[c] = "."
				"E":
					if d.exit_cell.x >= 0:
						d.error = "Mehr als ein Ausgang"
						return d
					d.exit_cell = cell
				"X":
					if d.secret_cell.x >= 0:
						d.error = "Mehr als ein geheimer Ausgang"
						return d
					d.secret_cell = cell
				"*":
					if d.drop_cell.x >= 0:
						d.error = "Mehr als ein Tintentropfen"
						return d
					d.drop_cell = cell
				"o":
					d.has_placement_points = true
				"R":
					d.rifts.append(cell)
				"l":
					d.lamps.append(cell)
				"m":
					d.magnets.append(cell)
				"<":
					d.scale_l = cell
				">":
					d.scale_r = cell
				"B":
					d.start_blocks.append(cell)
					line[c] = "."
				"O":
					d.start_boulders.append(cell)
					line[c] = "."
				"k":
					d.start_eaters.append(cell)
					line[c] = "."
				"b":
					d.start_ships.append(cell)
					line[c] = "~"
				"C":
					d.start_koi.append(cell)
					line[c] = "~"
				"Y":
					d.sprouts.append(cell)
				"(", ")":
					d.has_frog = true
				"e", "w", "n":
					d.has_brush = true
				"U", "W":
					d.has_fold = true
				"L":
					d.scissors.append(cell)
				"K":
					if d.cloud.x >= 0:
						d.error = "Mehr als eine Wolke"
						return d
					d.cloud = cell
					line[c] = "."
				"u":
					d.soft.append(cell)
				"d":
					d.start_dark.append(cell)
					line[c] = "."
				"g":
					d.embers.append(cell)
				"%":
					d.has_crack = true
				"_":
					d.empty_spots.append(cell)  # leere Stelle: Deko, die Zelle ist Luft
					line[c] = "."
				"A":
					d.start_old.append(cell)  # altes Echo (Lauf T5): eine Statue, die Zelle ist Luft
					line[c] = "."
				".", "#", "x", "P", "Q", "D", "F", "~", "i", "V", "H", \
				"N", "a", "^", "c", "z", "p", "f", "G", "j", "h", "t", "[", "]", \
				"I", "v", "J":
					pass
				_:
					d.error = "Unbekanntes Zeichen '%s' bei %d,%d" % [ch, c, r]
					return d
		d._lines.append(line)
	d.has_new = d.has_frog or d.has_brush or d.has_fold or not d.start_ships.is_empty() \
		or not d.start_koi.is_empty() or not d.sprouts.is_empty()
	d.has_w4 = d.rain != 0 or d.dark_k != 0
	d.has_ember = not d.embers.is_empty()
	if d.rifts.size() != 0 and d.rifts.size() != 2:
		d.error = "Rift braucht genau 2 Zellen"
	elif d.rain < 0 or d.dark_k < 0:
		d.error = "rain und dark dürfen nicht negativ sein"
	elif d.rain > 0 and d.wet_on:
		d.error = "rain und wet schließen sich aus"
	elif d.cloud.x >= 0 and d.rain == 0:
		d.error = "Wolke (K) braucht rain im Raumkopf"
	elif d.cloud.x >= 0 and (d.cloud.x < 1 or d.cloud.x > d.cols - 2):
		d.error = "Wolke (K) braucht links und rechts eine Zelle im Raum"
	elif not d.start_dark.is_empty() and d.dark_k == 0:
		d.error = "Dunkelheit (d) braucht dark im Raumkopf"
	elif (d.scale_l.x >= 0) != (d.scale_r.x >= 0):
		d.error = "Waage braucht beide Schalen (< und >)"
	elif d.spawn.x < 0:
		d.error = "Kein Spawnpunkt (S)"
	elif d.frog_mood != -1 and (d.frog_mood < 0 or d.frog_mood > 2):
		d.error = "frog_mood gilt nur 0, 1 oder 2"
	elif d.frog_uses < 0 or (d.frog_uses > 0 and not d.has_frog):
		d.error = "frog_uses braucht einen Frosch und einen Wert ab 1"
	elif d.end_dark:
		# Lauf T2, 2.5: kein Ausgang, kein Regen, nichts Tödliches außer dem
		# Dunkel, das hier nicht tötet.
		if d.exit_cell.x >= 0 or d.secret_cell.x >= 0:
			d.error = "end: dark verträgt keinen Ausgang"
		elif d.rain > 0:
			d.error = "end: dark verträgt keinen Regen"
		elif d.start_dark.is_empty() or d.dark_k == 0:
			d.error = "end: dark braucht Dunkelheit (d) und dark im Raumkopf"
		elif d._has_lethal():
			d.error = "end: dark verträgt keine tödliche Zelle"
	elif d.exit_cell.x < 0:
		d.error = "Kein Ausgang (E)"
	elif d.ink <= 0 and d.par > 0:
		d.error = "ink-Budget fehlt"
	return d

## Welche Welt der Raum zeigt (Lauf T4 B): `skin`, sonst `look`, sonst 0 =
## die eigene Welt des Levels. Für die Darstellung (Theme, Hintergrund).
func appearance() -> int:
	if skin > 0:
		return skin
	return look if look > 0 else 0

func rift_partner(cell: Vector2i) -> Vector2i:
	if rifts.size() != 2:
		return Vector2i(-1, -1)
	return rifts[1] if cell == rifts[0] else rifts[0]

func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < cols and cell.y >= 0 and cell.y < rows

## Statisches Zellzeichen ('S' ist bereits '.'), außerhalb des Grids: '#'.
func at(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= rows or cell.x < 0 or cell.x >= cols:
		return "#"
	return _lines[cell.y][cell.x]

func plate_cells(group: int) -> Array[Vector2i]:
	return _find_all("P" if group == 0 else "Q")

## Faltboden-Zellen einer Gruppe ('U' = 0, 'W' = 1).
func fold_cells(group: int) -> Array[Vector2i]:
	return _find_all("U" if group == 0 else "W")

func door_cells(group: int) -> Array[Vector2i]:
	return _find_all("D" if group == 0 else "F")

func _find_all(ch: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r in rows:
		for c in cols:
			if _lines[r][c] == ch:
				out.append(Vector2i(c, r))
	return out

## Für `end: dark`: Gibt es im Raum eine tödliche Zelle oder ein tödliches Tier?
func _has_lethal() -> bool:
	if not start_eaters.is_empty() or not start_ships.is_empty() or not start_koi.is_empty():
		return true
	for line in _lines:
		for ch in line:
			if "~x^zfLV".contains(ch):
				return true
	return false
