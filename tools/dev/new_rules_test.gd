extends SceneTree
## Lauf A, A2 und Lauf B, Teil 0: die Mechaniken von Welt 3 und 4 im SPIEL.
## Teil 1 prüft, was die Regeln der Darstellung (A3) liefern: die Ereignisse
## (frog, ship_step, stroke, stroke_gone, koi_move, koi_turn, bamboo_grow,
## fold), die Wurfvorschau (flings, stroke) und die Abfragen (fold_solid,
## bamboo_grows_next, is_ladder). Teil 2 lädt Räume mit den neuen Zellen in die
## echte Szene und spielt sie über Touch-Ereignisse: Die heutige Darstellung
## kennt die Zellen noch nicht, darf aber nicht abstürzen, und der Zustand muss
## stimmen. Die Regeln selbst beweisen tools/solver/test_new_rules.py und der
## Paritätscheck.
##   godot --headless --path game --script res://../tools/dev/new_rules_test.gd

const LevelData := preload("res://scripts/puzzle/puzzle_level_data.gd")
const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")
const DIR := "res://../build/new_rule_rooms/"

const FROG := "##########\n#........#\n#S......E#\n##)#######"
const SHIP := "##########\n#S......E#\n##b~~~~###\n##########"
const BRIDGE := "##########\n#........#\n#S......E#\n##e~~~~###\n##########"
const KOI := "##########\n#S......E#\n##C~~~~###\n##########"
const BAMBOO := "#########\n#.......#\n#.......#\n#.......#\n#S..Y..E#\n#########"
const FOLD := "#########\n#.......#\n#S.P...E#\n#####U###\n#####x###\n#########"
const LADDER := "#########\n#....#E##\n#....####\n#....####\n#S.n.####\n#########"

var failures := 0
var scene: Node

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func room(text: String, ink := 3, extra := "") -> PuzzleLevelData:
	var d := LevelData.parse("# par: 0\n# ink: %d\n%s%s\n" % [ink, extra, text], "t")
	if d.error != "":
		check(false, "Raum parst: " + d.error)
	return d

func first(events: Array, type: String) -> Dictionary:
	for e: Dictionary in events:
		if e["t"] == type:
			return e
	return {}

func count_of(events: Array, type: String) -> int:
	var n := 0
	for e: Dictionary in events:
		if e["t"] == type:
			n += 1
	return n

# ---------------------------------------------------------------- Teil 1

func _rules() -> void:
	print("Ereignisse und Vorschau")
	# Frosch
	var d := room(FROG)
	var s := Rules.initial_state(d)
	var ev := Rules.apply_move(d, s, 1)
	var fr := first(ev, "frog")
	check(s.player == Vector2i(5, 2) and fr.get("who") == "player"
		and fr.get("from") == Vector2i(2, 2) and fr.get("to") == Vector2i(5, 2)
		and fr.get("path") == [Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 2)]
		and fr.get("frog") == Vector2i(2, 3) and fr.get("n") == 1,
		"frog (Inky): von, nach, Bogen, Froschzelle, Sprungnummer")
	s = Rules.initial_state(d)
	var out := Rules.throw_outcome(d, s, Vector2i(2, 2))
	check(out.get("kind") == "rest" and out.get("cell") == Vector2i(5, 2)
		and (out.get("flings") as Array).size() == 1
		and out["flings"][0]["from"] == Vector2i(2, 2) and out["flings"][0]["to"] == Vector2i(5, 2),
		"Wurfvorschau: Endzelle nach dem Froschsprung und der Sprung selbst")
	ev = Rules.apply_throw(d, s, Vector2i(2, 2))
	fr = first(ev, "frog")
	check(s.statues.has(Vector2i(5, 2)) and fr.get("who") == "obj" and fr.get("kind") == "s"
		and first(ev, "statue").get("at") == Vector2i(5, 2),
		"frog (Echo): das Ereignis steht zwischen throw und statue")
	d = room("##########\n#........#\n#S......E#\n##)##~####")
	s = Rules.initial_state(d)
	ev = Rules.apply_throw(d, s, Vector2i(2, 2))
	check(count_of(ev, "frog") == 1 and first(ev, "fill").get("at") == Vector2i(5, 3),
		"frog steht auch dann in der Liste, wenn das Echo danach eine Pfütze füllt")
	# Lauf D, 1.2: Der Frosch wirft immer; der Flug endet am Hindernis.
	d = room("##########\n#...#....#\n#S......E#\n##)#######")
	s = Rules.initial_state(d)
	ev = Rules.apply_move(d, s, 1)
	fr = first(ev, "frog")
	check(s.player == Vector2i(3, 2) and fr.get("to") == Vector2i(3, 1)
		and fr.get("path") == [Vector2i(3, 1)] and fr.get("hit") == Vector2i(4, 1)
		and first(ev, "fall").get("from") == Vector2i(3, 1),
		"Lauf D 1.2: verkürzter Flug (Inky): Bahn bis vor die Wand, Aufprallzelle, dann fall")
	s = Rules.initial_state(d)
	out = Rules.throw_outcome(d, s, Vector2i(2, 2))
	check(out.get("cell") == Vector2i(3, 2) and (out["flings"] as Array).size() == 1
		and out["flings"][0]["to"] == Vector2i(3, 1) and out["flings"][0]["hit"] == Vector2i(4, 1),
		"Lauf D 1.2: Wurfvorschau zeigt den verkürzten Flug mit Aufprall")
	d = room("##########\n#..#.....#\n#S......E#\n##)#######")
	s = Rules.initial_state(d)
	ev = Rules.apply_move(d, s, 1)
	fr = first(ev, "frog")
	check(s.player == Vector2i(2, 2) and count_of(ev, "frog") == 1
		and fr.get("to") == Vector2i(2, 2) and (fr.get("path") as Array).is_empty()
		and fr.get("hit") == Vector2i(3, 1),
		"Lauf D 1.2: erste Bahnzelle belegt: ein Hüpfer (leere Bahn), Inky bleibt auf dem Frosch")
	d = room(FROG)
	s = Rules.initial_state(d)
	ev = Rules.apply_move(d, s, 1)
	check(first(ev, "frog").get("hit") == Vector2i(-1, -1), "Lauf D 1.2: voller Flug: kein Aufprall")
	# Lauf D, 1.1: Sichtlinie nicht durch eine geschlossene Ecke
	d = room("#######\n#.....#\n#..#..#\n#.#S.E#\n#..#..#\n#.....#\n#######")
	s = Rules.initial_state(d)
	check(s.player == Vector2i(3, 3) and not Rules.line_of_sight(d, s, s.player, Vector2i(2, 2))
		and Rules.throw_outcome(d, s, Vector2i(2, 2)).is_empty()
		and not Rules.valid_throw_targets(d, s).has(Vector2i(2, 2))
		and Rules.valid_throw_targets(d, s).has(Vector2i(4, 2)),
		"Lauf D 1.1: geschlossene Ecke ist kein Wurfziel, eine halb offene schon")
	# Schiff
	d = room(SHIP)
	s = Rules.initial_state(d)
	ev = Rules.apply_move(d, s, 1)
	var st := first(ev, "ship_step")
	check(count_of(ev, "ship_step") == 4 and st.get("from") == Vector2i(2, 2)
		and st.get("to") == Vector2i(3, 2) and st.get("player_to") == Vector2i(3, 1)
		and st.get("dir") == 1 and s.ships.has(Vector2i(6, 2)) and s.player == Vector2i(6, 1),
		"ship_step: je überfahrener Zelle eines, mit Schiff- und Inky-Zelle")
	check(Rules.pathfind(d, Rules.initial_state(d), Vector2i(2, 1)) == [["m", 1]],
		"Wegsuche: die Zelle über dem Schiff antippen gilt als Ziel (Inky fährt von dort weiter)")
	check(Rules.pathfind(room(FROG), Rules.initial_state(room(FROG)), Vector2i(2, 2)) == [["m", 1]],
		"Wegsuche: die Zelle über dem Frosch antippen gilt als Ziel")
	# Pinsel
	d = room(BRIDGE)
	s = Rules.initial_state(d)
	out = Rules.throw_outcome(d, s, Vector2i(2, 3))
	var want: Array = [Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(6, 3)]
	check(out.get("stroke") == want and out.get("stroke_wet") == false,
		"Wurfvorschau: der Strich, der entstehen würde")
	ev = Rules.apply_throw(d, s, Vector2i(2, 3))
	var sk := first(ev, "stroke")
	check(sk.get("owner") == Vector2i(2, 3) and sk.get("cells") == want
		and sk.get("dir") == Vector2i(1, 0) and sk.get("ladder") == false
		and Rules.stroke_at(d, s, Vector2i(4, 3)) == 1,
		"stroke: Pinsel-Echo, Zellen von der Quelle her, Richtung")
	ev = Rules.apply_suck(d, s, Vector2i(2, 3))
	check(first(ev, "stroke_gone").get("cells") == want and s.strokes.is_empty(),
		"stroke_gone: beim Zurücksaugen, mit den Zellen")
	d = room(BRIDGE, 3, "# wet: on\n")
	s = Rules.initial_state(d)
	out = Rules.throw_outcome(d, s, Vector2i(2, 3))
	ev = Rules.apply_throw(d, s, Vector2i(2, 3))
	check(out.get("stroke_wet") == true and count_of(ev, "stroke") == 0,
		"nasser Raum: Vorschau sagt 'beim Trocknen', beim Wurf noch kein stroke")
	ev = Rules.apply_move(d, s, 1)
	ev = Rules.apply_move(d, s, -1)
	check(count_of(ev, "stroke") == 1 and count_of(ev, "dried") == 1,
		"nasser Raum: stroke kommt in der Aktion, in der das Echo trocknet")
	d = room(LADDER)
	s = Rules.initial_state(d)
	ev = Rules.apply_throw(d, s, Vector2i(3, 4))
	check(first(ev, "stroke").get("ladder") == true and Rules.is_ladder(d, s, Vector2i(3, 2))
		and Rules.stroke_at(d, s, Vector2i(3, 2)) == 2 and not Rules.is_solid(d, s, Vector2i(3, 2)),
		"senkrechter Strich: ladder, is_ladder, nicht fest")
	# Koi
	d = room(KOI)
	s = Rules.initial_state(d)
	ev = Rules.apply_move(d, s, 1)
	var km := first(ev, "koi_move")
	check(km.get("from") == Vector2i(2, 2) and km.get("to") == Vector2i(3, 2) and km.get("dir") == 1
		and km.get("turned") == false and km.get("player") == true and s.player == Vector2i(3, 1)
		and km.get("carried") == [{"kind": "player", "from": Vector2i(2, 1), "to": Vector2i(3, 1)}]
		and km.get("shed") == [],
		"koi_move: von, nach, Richtung, getragene Säule")
	check(Rules.pathfind(d, Rules.initial_state(d), Vector2i(2, 1)) == [["m", 1]],
		"Wegsuche: die Zelle über dem Koi antippen gilt als Ziel")
	d = room("##########\n#S......E#\n###C######\n##########")
	s = Rules.initial_state(d)
	ev = Rules.apply_move(d, s, 1)
	check(first(ev, "koi_turn").get("at") == Vector2i(3, 2) and first(ev, "koi_turn").get("dir") == -1,
		"koi_turn: eingeklemmt, dreht nur um")
	d = room("##########\n#S...#..E#\n##C~~~~###\n##########")
	s = Rules.initial_state(d)
	Rules.apply_move(d, s, 1)
	Rules.apply_throw(d, s, Vector2i(1, 1))
	ev = Rules.apply_throw(d, s, Vector2i(2, 1))
	km = first(ev, "koi_move")
	check(km.get("player") == false and km.get("carried") == [] and (km.get("shed") as Array).size() == 1
		and km["shed"][0]["kind"] == "player" and s.dead and s.cause == "puddle",
		"koi_move.shed: an der Decke abgestreift, Inky ertrinkt (Todesart puddle)")
	# Koi: Fall auf ihn, Säule
	d = room("##########\n#S.......#\n##......E#\n##C~~~~###\n##########")
	s = Rules.initial_state(d)
	ev = Rules.apply_move(d, s, 1)
	var order: Array = []
	for e: Dictionary in ev:
		order.append(e["t"])
	check(order == ["step", "fall", "koi_move"] and s.player == Vector2i(3, 2) and not s.dead,
		"Sprung auf den Koi: step, fall, dann koi_move mit Inky (war %s)" % [order])
	check(Rules.pathfind(d, Rules.initial_state(d), Vector2i(2, 1)) == [["m", 1]],
		"Wegsuche: die Zelle, von der Inky auf den Koi fällt, gilt als Ziel")
	d = room("##########\n#........#\n#........#\n#.S.....E#\n###C~~~###\n##########")
	s = Rules.initial_state(d)
	Rules.apply_throw(d, s, Vector2i(3, 3))
	ev = Rules.apply_throw(d, s, Vector2i(4, 2))
	km = first(ev, "koi_move")
	check(km.get("carried") == [{"kind": "s", "from": Vector2i(4, 3), "to": Vector2i(5, 3)},
		{"kind": "s", "from": Vector2i(4, 2), "to": Vector2i(5, 2)}],
		"koi_move.carried: der Stapel von unten nach oben")
	# Schiff mit Fracht
	d = room("##########\n#........#\n#S......E#\n##b~~~~###\n##########")
	s = Rules.initial_state(d)
	Rules.apply_throw(d, s, Vector2i(2, 2))
	check(Rules.pathfind(d, s, Vector2i(2, 1)) == [["m", 1]],
		"Wegsuche: auf die Fracht getippt gilt als Ziel (das Schiff fährt von dort weiter)")
	ev = Rules.apply_move(d, s, 1)
	st = first(ev, "ship_step")
	check(count_of(ev, "ship_step") == 4 and st.get("cargo") == [{"kind": "s", "from": Vector2i(2, 2), "to": Vector2i(3, 2)}]
		and st.get("player_to") == Vector2i(3, 1) and s.player == Vector2i(6, 1) and s.statues.has(Vector2i(6, 2)),
		"ship_step.cargo: die Fracht fährt je Zelle mit")
	# Schere
	d = room("#######\n#S.L.E#\n#######")
	s = Rules.initial_state(d)
	check(Rules.pathfind(d, s, Vector2i(5, 1)).size() == 4 and not Rules.is_solid(d, s, Vector2i(3, 1)),
		"Schere: nie fest, im richtigen Takt führt die Wegsuche hindurch")
	d = room("########\n#S..L.E#\n########")
	s = Rules.initial_state(d)
	check(Rules.pathfind(d, s, Vector2i(6, 1)).is_empty(),
		"Schere: im falschen Takt geht die Wegsuche nie durch den Tod")
	check(Rules.pathfind(d, s, Vector2i(4, 1)).size() == 3, "Schere: direkt angetippt geht Inky in den Tod (R1)")
	Rules.apply_move(d, s, 1)
	Rules.apply_move(d, s, 1)
	ev = Rules.apply_move(d, s, 1)
	check(s.dead and s.cause == "light" and first(ev, "death").get("at") == Vector2i(4, 1) and count_of(ev, "death") == 1,
		"Schere: Tod am Ende der ungeraden Aktion, Todesart light")
	# Bambus
	d = room(BAMBOO)
	s = Rules.initial_state(d)
	check(not Rules.bamboo_grows_next(d, s, Vector2i(4, 4)) and Rules.takt_strikes_next(s) and s.awake.is_empty(),
		"Bambus schläft: er kündigt kein Wachsen an")
	ev = Rules.apply_move(d, s, 1)
	check(count_of(ev, "bamboo_wake") == 0 and count_of(ev, "bamboo_grow") == 0, "Inky zwei Zellen entfernt: er schläft weiter")
	ev = Rules.apply_move(d, s, 1)
	check(first(ev, "bamboo_wake").get("sprout") == Vector2i(4, 4) and first(ev, "bamboo_wake").get("by") == "near"
		and s.awake.has(Vector2i(4, 4)) and Rules.bamboo_grows_next(d, s, Vector2i(4, 4)),
		"bamboo_wake: Inky daneben; jetzt kündigt er das Wachsen an")
	ev = Rules.apply_move(d, s, -1)
	var bg := first(ev, "bamboo_grow")
	check(bg.get("sprout") == Vector2i(4, 4) and bg.get("at") == Vector2i(4, 3) and bg.get("height") == 1
		and not Rules.bamboo_grows_next(d, s, Vector2i(4, 4)),
		"bamboo_grow: Spross, neue Zelle, Höhe; danach eine Aktion Pause")
	s = Rules.initial_state(d)
	Rules.apply_move(d, s, 1)
	Rules.apply_throw(d, s, Vector2i(4, 3))
	ev = Rules.apply_suck(d, s, Vector2i(4, 3))
	check(first(ev, "bamboo_wake").get("by") == "left", "bamboo_wake: das Echo auf ihm zurückgeholt")
	# Platte über ihrem Faltboden
	d = room("#########\n#.......#\n#S......#\n###P...E#\n###U#####\n###x#####\n#########")
	s = Rules.initial_state(d)
	out = Rules.throw_outcome(d, s, Vector2i(3, 2))
	ev = Rules.apply_throw(d, s, Vector2i(3, 2))
	check(out.get("cell") == Vector2i(3, 3) and s.statues.has(Vector2i(3, 3)) and first(ev, "fold").get("solid") == true,
		"Platte über ihrem Faltboden: das Echo landet, der Boden faltet sich auf (fold)")
	# Faltboden
	d = room(FOLD)
	s = Rules.initial_state(d)
	Rules.apply_move(d, s, 1)
	ev = Rules.apply_move(d, s, 1)
	var fo := first(ev, "fold")
	check(fo.get("at") == Vector2i(5, 3) and fo.get("solid") == true and Rules.fold_solid(d, s, Vector2i(5, 3)),
		"fold: der Faltboden faltet sich auf")
	ev = Rules.apply_move(d, s, 1)
	check(first(ev, "fold").get("solid") == false and not Rules.fold_solid(d, s, Vector2i(5, 3)),
		"fold: der Faltboden klappt weg")
	# Zustand: Kopie und Schlüssel
	d = room("##########\n#........#\n#S.e...E.#\n##bC~~~Y##\n##########")
	s = Rules.initial_state(d)
	Rules.apply_throw(d, s, Vector2i(3, 2))
	var c := s.clone()
	check(c.key() == s.key() and c.ships == s.ships and c.koi == s.koi and c.strokes == s.strokes
		and c.bamboo == s.bamboo and c.awake == s.awake, "clone() kopiert Schiffe, Koi, Bambus und Striche; gleicher Schlüssel")
	Rules.apply_move(d, c, 1)
	check(c.key() != s.key() and s.koi[0][0] != c.koi[0][0], "die Kopie ist unabhängig (Undo)")
	# Lauf T4 B: frog_uses, frog_mood, leere Stelle, skin
	d = room("##########\n#........#\n#S.......#\n##)~~~~#E#\n##########", 4,
		"# frog_uses: 3\n# frog_mood: 2\n")
	s = Rules.initial_state(d)
	check(d.frog_mood == 2 and Rules.frog_left(d, s, Vector2i(2, 3)) == 3,
		"frog_uses: frog_mood gelesen, 3 Würfe beim Start")
	ev = Rules.apply_throw(d, s, Vector2i(2, 2))
	check(first(ev, "frog").get("left") == 2 and count_of(ev, "frog_dive") == 0
		and Rules.frog_left(d, s, Vector2i(2, 3)) == 2,
		"frog_uses: ein Wurf ins Wasser zählt (Ereignis frog mit left 2)")
	Rules.apply_throw(d, s, Vector2i(2, 2))
	ev = Rules.apply_throw(d, s, Vector2i(2, 2))
	check(first(ev, "frog_dive").get("at") == Vector2i(2, 3) and first(ev, "frog").get("left") == 0
		and Rules.frog_gone(d, s, Vector2i(2, 3)) and Rules.cell_at(d, s, Vector2i(2, 3)) == "~"
		and not Rules.is_solid(d, s, Vector2i(2, 3)),
		"frog_uses: nach dem dritten Wurf Ereignis frog_dive an der Froschzelle, die Zelle ist Wasser")
	d = room(FROG)
	s = Rules.initial_state(d)
	check(Rules.frog_left(d, s, Vector2i(2, 3)) == -1 and d.frog_mood == -1,
		"ohne frog_uses: -1 (keine Zahl), frog_mood fehlt")
	d = room("##########\n#........#\n#S.._...E#\n##########", 3, "# skin: 2\n")
	check(d.empty_spots == [Vector2i(4, 2)] and d.at(Vector2i(4, 2)) == "." and d.appearance() == 2,
		"leere Stelle: Luft, in empty_spots; skin: appearance() 2")
	d = room(FROG, 3, "# look: 1\n")
	check(d.appearance() == 1 and room(FROG).appearance() == 0, "appearance(): look, sonst 0")
	_t5_rules()

# ---------------------------------------------------------------- Lauf T5

const OLD_ROOM := "#########\n#.......#\n#S..A..E#\n#########"
const OLD_BRUSH := "#########\n#.A.....#\n#S.....E#\n##e~~~###\n#########"
const OLD_FOLD := "#########\n#.......#\n#S.P.A.E#\n#####U###\n#####.###\n#########"
const LADDERS := "##########\n#...E....#\n#........#\n#........#\n#........#\n#S.n.n.n.#\n##########"
const BONUS := "#.........\n#.....A...\n#S.P......\n###U~~C~E#\n###.#e####\n##########"

func _t5_rules() -> void:
	print("Lauf T5: altes Echo, free, strokes(), Regen im Bonus")
	var d := room(OLD_ROOM)
	var s := Rules.initial_state(d)
	var cell := Vector2i(4, 2)
	check(d.start_old == [cell] and d.at(cell) == "." and s.statues.has(cell)
		and Rules.is_old_echo(d, s, cell) and Rules.obj_at(s, cell) == "A" and s.spent == 0,
		"altes Echo: geparst, im Zustand eine Statue mit Marke, obj_at A, keine Tinte")
	check(not Rules.can_suck(d, s, cell), "altes Echo: can_suck nein")
	var key := s.key()
	var ev := Rules.apply_suck(d, s, cell)
	check(ev.is_empty() and s.key() == key and s.tick == 0, "altes Echo: apply_suck tut nichts (kein Zug)")
	ev = Rules.old_echo_reject(d, s, cell)
	check(ev.size() == 1 and ev[0]["t"] == "reject" and ev[0]["at"] == cell and s.key() == key
		and s.tick == 0, "Tipp auf ein altes Echo: Ereignis reject, Zustand unverändert")
	check(Rules.old_echo_reject(d, s, Vector2i(3, 2)).is_empty() and not Rules.is_old_echo(d, s, Vector2i(3, 2)),
		"woanders: kein reject")
	Rules.apply_move(d, s, 1)
	Rules.apply_move(d, s, 1)
	Rules.apply_move(d, s, 1)
	check(s.player == Vector2i(4, 1) and s.spent == 0, "altes Echo: Inky steigt hinauf")
	d = room(OLD_BRUSH)
	s = Rules.initial_state(d)
	check(Rules.is_old_echo(d, s, Vector2i(2, 3)) and s.strokes.is_empty() and Rules.strokes(d, s).is_empty(),
		"altes Echo auf dem Pinselpunkt: kein Strich, strokes() leer")
	d = room(OLD_FOLD, 3, "# fold: inverse\n")
	s = Rules.initial_state(d)
	Rules.apply_move(d, s, 1)
	ev = Rules.apply_move(d, s, 1)
	var fall := first(ev, "obj_fall")
	check(Rules.is_old_echo(d, s, Vector2i(5, 4)) and fall.get("kind") == "A"
		and fall.get("to") == Vector2i(5, 4), "altes Echo fällt (Ereignis obj_fall, kind A) und bleibt alt")
	# strokes()
	d = room(BRIDGE)
	s = Rules.initial_state(d)
	Rules.apply_throw(d, s, Vector2i(2, 3))
	var st := Rules.strokes(d, s)
	check(st.size() == 1 and st[0]["start"] == Vector2i(3, 3) and st[0]["dir"] == Vector2i(1, 0)
		and st[0]["len"] == 4 and st[0]["kind"] == "waagerecht" and st[0]["owner"] == Vector2i(2, 3),
		"strokes(): waagerechter Strich mit Start, Richtung, Länge, Art, Pinselpunkt")
	d = room(LADDER)
	s = Rules.initial_state(d)
	Rules.apply_throw(d, s, Vector2i(3, 4))
	st = Rules.strokes(d, s)
	check(st.size() == 1 and st[0]["start"] == Vector2i(3, 3) and st[0]["dir"] == Vector2i(0, -1)
		and st[0]["kind"] == "leiter", "strokes(): Leiter nach oben")
	# free
	d = room(LADDERS, 2, "# free: true\n# radius: 6\n")
	s = Rules.initial_state(d)
	check(d.free and not room(LADDERS).free, "free: true wird gelesen")
	Rules.apply_throw(d, s, Vector2i(5, 5))
	Rules.apply_throw(d, s, Vector2i(3, 5))
	check(s.spent == 2 and Rules.strokes(d, s).size() == 2, "free: zwei Leitern")
	var plain := room(LADDERS, 2, "# radius: 6\n")
	var ps := s.clone()
	check(Rules.throw_outcome(d, s, Vector2i(2, 5)).is_empty() and Rules.apply_throw(d, s, Vector2i(2, 5)).is_empty()
		and not s.dead and bool(Rules.throw_outcome(plain, ps, Vector2i(2, 5)).get("dissolve", false)),
		"free: das letzte Stück wirft Inky nicht (ohne free wäre es der Tod)")
	# Bonus Welt 5 mit Regen
	d = room(BONUS, 2, "# rain: 3\n# skin: 4\n# fold: inverse\n")
	check(d.error == "" and d.rain == 3 and d.appearance() == 4 and d.fold_inverse and d.has_brush,
		"Bonus Welt 5: rain 3, skin 4, fold inverse parsen zusammen")
	s = Rules.initial_state(d)
	Rules.apply_move(d, s, 1)
	Rules.apply_move(d, s, -1)
	var alive := not s.dead
	Rules.apply_move(d, s, 1)
	check(alive and s.dead, "Bonus Welt 5: nach drei Zügen im Regen zerfließt Inky")

# ---------------------------------------------------------------- Teil 2

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.index = 0
	Input.parse_input_event(e)
	await process_frame

func tap(cell: Vector2i) -> void:
	var at: Vector2 = scene.cell_screen(cell)
	await touch(at, true)
	await touch(at, false)

func drag_to(cell: Vector2i) -> void:
	var from: Vector2 = scene.cell_screen(scene.state.player)
	var to: Vector2 = scene.cell_screen(cell)
	await touch(from, true)
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * to
	e.index = 0
	Input.parse_input_event(e)
	await process_frame
	await touch(to, false)

func idle() -> void:
	for i in 900:
		await process_frame
		if not scene._busy:
			return
	check(false, "Aktion endet")

func load_room(name: String, text: String, ink: int, extra := "") -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := DIR + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 0\n# ink: %d\n%s%s\n" % [name, ink, extra, text])
	f.close()
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene

func _scene() -> void:
	print("Die Szene mit den neuen Zellen (Darstellung noch ohne Platzhalter)")
	await load_room("frosch", FROG, 2)
	await tap(Vector2i(2, 2))
	await idle()
	check(scene.state.player == Vector2i(5, 2) and not scene.state.dead,
		"Frosch: Tipp auf die Zelle über dem Frosch, Inky fliegt (Zustand)")
	await load_room("frosch_wurf", FROG, 2)
	await drag_to(Vector2i(2, 2))
	await idle()
	check(scene.state.statues.has(Vector2i(5, 2)), "Frosch: Wurf auf den Frosch, das Echo landet drei weiter")
	scene.undo()
	await idle()
	check(scene.state.statues.is_empty() and scene.state.spent == 0, "Undo nimmt den Froschwurf zurück")
	await load_room("schiff", SHIP, 1)
	await tap(Vector2i(2, 1))
	await idle()
	check(scene.state.player == Vector2i(6, 1) and scene.state.ships.has(Vector2i(6, 2)),
		"Schiff: Tipp auf die Zelle über dem Schiff, die Fahrt läuft (Zustand)")
	scene.undo()
	await idle()
	check(scene.state.player == Vector2i(1, 1) and scene.state.ships.has(Vector2i(2, 2)),
		"Undo stellt Inky und das Schiff zurück")
	await tap(Vector2i(8, 1))
	await idle()
	check(scene.state.won or scene.level_done or scene.state.player == Vector2i(8, 1),
		"Schiff: Tipp auf den Ausgang am anderen Ufer findet den Weg über das Schiff")
	await load_room("pinsel", BRIDGE, 1)
	await drag_to(Vector2i(2, 3))
	await idle()
	check(scene.state.strokes.has(Vector2i(2, 3)) and (scene.state.strokes[Vector2i(2, 3)] as Array).size() == 4,
		"Pinsel: Wurf auf den Pinselpunkt zieht den Strich")
	await tap(Vector2i(6, 2))
	await idle()
	check(scene.state.player == Vector2i(6, 2) and not scene.state.dead, "Pinsel: Inky geht über die Brücke")
	await load_room("leiter", LADDER, 1)
	await drag_to(Vector2i(3, 4))
	await idle()
	await tap(Vector2i(3, 1))
	await idle()
	check(scene.state.player == Vector2i(3, 1), "Pinsel: Inky klettert die Tuscheleiter hinauf")
	await load_room("koi", KOI, 1)
	await tap(Vector2i(2, 1))
	await idle()
	check(scene.state.player == Vector2i(3, 1) and scene.state.koi[0][0] == Vector2i(3, 2),
		"Koi: Inky steigt auf und wird getragen (Zustand)")
	await load_room("bambus", BAMBOO, 1)
	await tap(Vector2i(3, 4))
	await idle()
	check(scene.state.awake.has(Vector2i(4, 4)), "Bambus: Inky daneben, er wacht auf")
	await tap(Vector2i(2, 4))
	await idle()
	check(scene.state.bamboo.get(Vector2i(4, 4), 0) == 1, "Bambus: wach wächst er mit der nächsten ungeraden Aktion")
	await load_room("faltboden", FOLD, 1)
	await tap(Vector2i(3, 2))
	await idle()
	check(Rules.fold_solid(scene.data, scene.state, Vector2i(5, 3)), "Faltboden: Inky auf der Platte, Boden fest")
	scene.anim.last_death = ""
	await tap(Vector2i(5, 2))
	await idle()
	# Lauf D, 2.1: Ein Tipp ist ein Auftrag. Der Weg hinter die Platte gibt
	# sie frei, der Faltboden klappt weg, Inky fällt in die Stacheln.
	check(scene.anim.last_death != "",
		"Faltboden: der Tipp hinter die Platte ist ein Auftrag, Inky geht ihn und stirbt")
	await load_room("schere", "##########\n#S..L...E#\n##b~~~~###\n##########", 1)
	await tap(Vector2i(2, 1))
	await idle()
	check(scene.state.player == Vector2i(6, 1), "Schere über dem Wasser: die Fahrt geht hindurch")
	# Lauf T5: altes Echo, das offene Blatt, Regen im Bonus von Welt 5 in der Szene
	await load_room("altes_echo", OLD_ROOM, 1)
	var before: String = scene.state.key()
	var from: Vector2 = scene.cell_screen(Vector2i(4, 2))
	var to: Vector2 = scene.cell_screen(scene.state.player)
	await touch(from, true)
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * to
	e.index = 0
	Input.parse_input_event(e)
	await process_frame
	await touch(to, false)
	await idle()
	check(scene.state.key() == before and scene.state.tick == 0,
		"altes Echo: die Sauggeste holt es nicht zurück, kein Zug")
	await tap(Vector2i(7, 2))
	await idle()
	check(scene.state.won or scene.level_done, "altes Echo: Inky geht darüber zum Ausgang")
	await load_room("offenes_blatt", LADDERS, 2, "# free: true\n")
	await drag_to(Vector2i(3, 5))
	await idle()
	check(Rules.strokes(scene.data, scene.state).size() == 1, "offenes Blatt: Wurf auf den Pinselpunkt zieht die Leiter")
	await load_room("bonus_regen", BONUS, 2, "# rain: 3\n# skin: 4\n# fold: inverse\n")
	await tap(Vector2i(2, 2))
	await idle()
	check(scene.state.player == Vector2i(2, 2) and scene.state.rain_inky == 2 and not scene.state.dead,
		"Bonus Welt 5 mit Regen und skin 4: die Szene läuft, der Regen zählt")

func _run() -> void:
	await process_frame
	root.get_node("GameState").save_path = "res://../build/new-rules-progress.save"
	create_timer(300).timeout.connect(func() -> void: quit(1))
	root.get_node("GameState").wipe()
	root.size = Vector2i(360, 800)
	await process_frame
	_rules()
	await _scene()
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
