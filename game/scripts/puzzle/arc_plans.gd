class_name ArcPlans
extends RefCounted

## Lauf W1, Strang D: Die Ausweichbögen (ShotArc) werden nicht mehr beim Wurf gerechnet, sondern
## vorher, in kleinen Schritten, und hier gespeichert. Beim Wurf wird nur nachgeschlagen; ist der Plan
## noch nicht fertig, fliegt der alte Bogen (nie warten, nie rechnen).
##
## Warum Schritte im Hauptfaden und kein Thread: Die Planung liest Sprites (Texturen, Frames), Szene
## und Raumdaten, die der Hauptfaden zugleich verändert (Tween, Zustand). Ein Thread bräuchte
## Kopien von allem, und die Masken (ArcMask) und der Zwischenspeicher von ShotArc sind statische
## Wörterbücher ohne Sperre. `ShotArc.PlanJob` zerlegt den Plan dafür in Schritte von je einigen
## hundert Mikrosekunden; so hält jedes Bild sein Budget ein, auch auf dem Handy mit einem Kern.
##
## Schlüssel: Art, Raum, Ursprung, Zustand (PuzzleState.key), Ziel (Gestalt, Ausnahmen, Hub). Dazu
## die Zahlen der Bahn (Start, Ziel, Hub oder die Punkte des Froschflugs); gleich heißt: jede Zahl
## höchstens TOL Pixel entfernt. Ein Plan gilt nur für seinen Zustand: Wechselt der Raum, geht ein
## Neustart oder ein Tod voraus, ist `clear()` gerufen; sonst behält der Speicher nur die letzten
## drei Zustände (der Flug der gerade begonnenen Aktion braucht noch die Pläne des Zustands davor).

## Zeit je Bild für Vorplanung samt Bau der Masken (us).
const BUDGET_US := 2000
## So weit dürfen Zahlen abweichen, damit ein Plan noch derselbe Bogen ist (Pixel).
const TOL := 0.05
## So lange gilt eine Vorschau als "zuletzt gezeigt" (ms): der Flug bleibt dann bei ihr.
const SHOWN_MS := 1500
const KEEP_GROUPS := 3

class Entry:
	extends RefCounted
	var prefix := ""
	var inputs := PackedFloat64Array()
	var group := ""
	var tag := ""
	var data: PuzzleLevelData
	var state: PuzzleState
	var origin := Vector2.ZERO
	## Callable(cx: ShotArc.Ctx) -> ShotArc.PlanJob
	var make: Callable
	## Optional: Callable() -> Job mit step()/done (Masken, die `make` braucht), oder leer.
	var prep: Callable
	var pjob: RefCounted
	var prep_done := false
	var cxjob: ShotArc.CtxJob
	var job: ShotArc.PlanJob
	var result: Dictionary = {}
	var ready := false
	var dead := false
	var queued_us := 0
	var ready_us := 0
	## Rechenzeit insgesamt (Szene, Gestalt, Plan) und längster Schritt.
	var spent_us := 0
	var worst_step_us := 0

static var enabled := true
## Tests: Eingaben der fertigen Aufträge behalten, damit sie nachgerechnet werden können.
static var keep_inputs := false
static var _by_prefix: Dictionary = {}
static var _queue: Array = []
static var _groups: Array = []
static var _shown: Dictionary = {}
## Zähler je Art: lookups, hit, late (Plan in Arbeit), unknown (nicht vorgeplant), pinned (Vorschau zeigte alt).
static var stats: Dictionary = {}
## Mit `log_on` merkt sich jeder Nachschlag Art, Ausgang und das Alter des Plans (Messung).
static var log_on := false
static var log: Array = []
## Rechenzeit je `tick` (us): größter Wert, Summe, Aufrufe mit Arbeit.
static var tick_worst_us := 0
static var tick_total_us := 0
static var tick_calls := 0
static var step_worst_us := 0
## Längste Arbeit je Art (szene, bauen, plan), Messung.
static var work_worst_us: Dictionary = {}

static func reset_stats() -> void:
	stats = {}
	log = []
	tick_worst_us = 0
	tick_total_us = 0
	tick_calls = 0
	step_worst_us = 0

static func _count(tag: String, what: String) -> void:
	var d: Dictionary = stats.get(tag, {})
	d[what] = int(d.get(what, 0)) + 1
	stats[tag] = d

# ---------------------------------------------------------------- Schlüssel

static func _nums(a: Array) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for v: Variant in a:
		if v is Vector2:
			out.append((v as Vector2).x)
			out.append((v as Vector2).y)
		else:
			out.append(float(v))
	return out

## Wurf und Rückflug: das Geschoss auf dem Bogen von `a` nach `b`.
static func shot_key(data: PuzzleLevelData, before: PuzzleState, origin: Vector2, exempt: Array) -> String:
	return "S|%s|%s" % [ShotArc.ctx_key(data, before, origin), str(exempt)]

static func shot_nums(a: Vector2, b: Vector2, lift: float) -> PackedFloat64Array:
	return _nums([a, b, lift])

## Froschflug entlang `pts`, verkürzt auf `cut`, Gestalt `fig_tag` (shot, box, inky:<gespiegelt>:<Skin>).
static func frog_key(data: PuzzleLevelData, before: PuzzleState, origin: Vector2, fig_tag: String,
		exempt: Array, rot: bool) -> String:
	return "F|%s|%s|%s|%s|%s" % [ShotArc.ctx_key(data, before, origin), fig_tag, str(exempt), rot,
		before.player]

static func frog_nums(pts: Array, cut: float) -> PackedFloat64Array:
	return _nums([cut] + pts)

static func group_of(data: PuzzleLevelData, s: PuzzleState) -> String:
	return "%d|%s" % [data.get_instance_id(), s.key()]

# ---------------------------------------------------------------- Aufträge

static func find(prefix: String, nums: PackedFloat64Array) -> Entry:
	var list: Array = _by_prefix.get(prefix, [])
	for e: Entry in list:
		if e.inputs.size() != nums.size():
			continue
		var same := true
		for i in nums.size():
			if absf(e.inputs[i] - nums[i]) > TOL:
				same = false
				break
		if same:
			return e
	return null

## Legt einen Auftrag an (oder findet den alten). `front`: vor allen anderen (ein Spieler zeigt gerade
## darauf). `before` muss eine eigene Kopie sein, die nicht mehr verändert wird.
static func request(prefix: String, nums: PackedFloat64Array, tag: String, data: PuzzleLevelData,
		before: PuzzleState, origin: Vector2, make: Callable, front: bool = false, prep: Callable = Callable()) -> Entry:
	var found := find(prefix, nums)
	if found != null:
		if front and not found.ready and _queue.has(found):
			_queue.erase(found)
			_queue.push_front(found)
		return found
	var e := Entry.new()
	e.prefix = prefix
	e.inputs = nums
	e.tag = tag
	e.data = data
	e.state = before
	e.origin = origin
	e.make = make
	e.prep = prep
	e.group = group_of(data, before)
	e.queued_us = Time.get_ticks_usec()
	if not _by_prefix.has(prefix):
		_by_prefix[prefix] = []
	(_by_prefix[prefix] as Array).append(e)
	if front:
		_queue.push_front(e)
	else:
		_queue.append(e)
	return e

## Das fertige Ergebnis ({} = noch nicht fertig oder nicht vorgeplant). `pin`: Hat die Vorschau für
## diesen Bogen (Schlüssel `pin_key`) zuletzt den alten gezeigt, bleibt der Flug beim alten.
static func fetch(prefix: String, nums: PackedFloat64Array, tag: String, pin: String = "") -> Dictionary:
	if not ShotArc.enabled:
		return {"status": "frei"}
	_count(tag, "lookups")
	var e := find(prefix, nums)
	if e == null:
		_count(tag, "unknown")
		if log_on:
			log.append([tag, "unknown", 0])
		return {}
	if not e.ready:
		_count(tag, "late")
		if log_on:
			log.append([tag, "late", Time.get_ticks_usec() - e.queued_us])
		return {}
	if pin != "" and shown_old(pin):
		_count(tag, "pinned")
		if log_on:
			log.append([tag, "pinned", Time.get_ticks_usec() - e.queued_us])
		return {}
	_count(tag, "hit")
	if log_on:
		log.append([tag, "hit", Time.get_ticks_usec() - e.ready_us])
	return e.result

## Ohne Zählen (Tests): ist der Plan da?
static func peek(prefix: String, nums: PackedFloat64Array) -> Dictionary:
	var e := find(prefix, nums)
	if e != null and e.ready:
		return e.result
	return {}

# ---------------------------------------------------------------- Vorschau und Flug zeigen dieselbe Bahn

## Schlüssel, unter dem Vorschau und Flug einander finden: Zustand, Ausnahmen, Verkürzung (nicht der
## Ursprung, die Vorschau rechnet in Feldkoordinaten, der Flug in Weltkoordinaten).
static func pin_key(data: PuzzleLevelData, s: PuzzleState, exempt: Array, cut: float) -> String:
	return "%s|%s|%s" % [group_of(data, s), str(exempt), cut]

## Die Vorschau hat diesen Bogen gezeichnet: `used` = der geplante (sonst der alte, weil er noch
## nicht fertig war).
static func note_shown(pin: String, used: bool) -> void:
	_shown[pin] = [used, Time.get_ticks_msec()]
	if _shown.size() > 64:
		_shown.clear()

static func shown_old(pin: String) -> bool:
	if not _shown.has(pin):
		return false
	var v: Array = _shown[pin]
	if Time.get_ticks_msec() - int(v[1]) > SHOWN_MS:
		_shown.erase(pin)
		return false
	return not bool(v[0])

# ---------------------------------------------------------------- Bauanleitungen

## Wurf und Rückflug: der Plan für den Bogen a -> b mit Hub `lift` (wie ShotArc.plan_shot).
static func shot_make(a: Vector2, b: Vector2, lift: float, exempt: Array) -> Callable:
	return func(cx: ShotArc.Ctx) -> ShotArc.PlanJob:
		if cx.danger.is_empty():
			return null
		return ShotArc.PlanJob.new(cx, func(u: float, d: Dictionary) -> Vector2:
			return ShotArc.throw_point(a, b, lift, d, u), ShotArc.shot_fig(), true, exempt, 1, true)

## Froschflug entlang `pts` (wie ShotArc.plan_frog). `fig_make`: Callable() -> Gestalt (erst beim
## Rechnen gebaut, damit Sprites nicht früher als nötig gelesen werden).
static func frog_make(fig_make: Callable, pts: Array, cut: float, exempt: Array, rot: bool) -> Callable:
	return func(cx: ShotArc.Ctx) -> ShotArc.PlanJob:
		if cx.danger.is_empty():
			return null
		var fig: Callable = fig_make.call()
		var job := ShotArc.PlanJob.new(cx, func(u: float, d: Dictionary) -> Vector2:
			var dd := d.duplicate()
			dd["cut"] = cut
			return ShotArc.frog_point(pts, u * cut, dd), fig, true, exempt, 0, rot)
		job.extra = {"cut": cut}
		return job

## Für den Wurf: Plan nachschlagen. Ist keiner da und keiner vorgesehen, wird er angelegt (für das
## nächste Mal, mit einer Kopie des Zustands); gerechnet wird nie beim Aufruf.
static func shot_get(data: PuzzleLevelData, before: PuzzleState, origin: Vector2, a: Vector2, b: Vector2,
		lift: float, exempt: Array, tag: String) -> Dictionary:
	var prefix := shot_key(data, before, origin, exempt)
	var nums := shot_nums(a, b, lift)
	var res := fetch(prefix, nums, tag)
	if res.is_empty() and ShotArc.enabled and find(prefix, nums) == null:
		request(prefix, nums, tag, data, before.clone(), origin, shot_make(a, b, lift, exempt))
	return res

static func frog_get(data: PuzzleLevelData, before: PuzzleState, origin: Vector2, fig_tag: String,
		fig_make: Callable, pts: Array, cut: float, exempt: Array, rot: bool, tag: String,
		pin: String = "", prep: Callable = Callable()) -> Dictionary:
	var prefix := frog_key(data, before, origin, fig_tag, exempt, rot)
	var nums := frog_nums(pts, cut)
	var res := fetch(prefix, nums, tag, pin)
	if res.is_empty() and ShotArc.enabled and find(prefix, nums) == null:
		request(prefix, nums, tag, data, before.clone(), origin, frog_make(fig_make, pts, cut, exempt, rot),
			false, prep)
	return res

# ---------------------------------------------------------------- Arbeit

static func pending() -> int:
	return _queue.size()

static func busy() -> bool:
	return not _queue.is_empty()

## Macht Schritte, bis `budget_us` um ist. Rückgabe: tatsächlich gebrauchte Zeit (us).
static func tick(budget_us: int = BUDGET_US) -> int:
	if _queue.is_empty():
		return 0
	var t0 := Time.get_ticks_usec()
	var steps := 0
	ArcMask.allow_thread = true
	while not _queue.is_empty():
		var used := Time.get_ticks_usec() - t0
		if used >= budget_us:
			break
		var e: Entry = _queue[0]
		if e.dead or not e.make.is_valid():
			_drop(e)
			continue
		var s0 := Time.get_ticks_usec()
		_work(e, budget_us - used, steps == 0)
		var cost := Time.get_ticks_usec() - s0
		e.spent_us += cost
		e.worst_step_us = maxi(e.worst_step_us, cost)
		step_worst_us = maxi(step_worst_us, cost)
		steps += 1
	ArcMask.allow_thread = false
	var total := Time.get_ticks_usec() - t0
	if steps > 0:
		tick_calls += 1
		tick_total_us += total
		tick_worst_us = maxi(tick_worst_us, total)
	return total

## `force`: Dies ist die erste Arbeit dieses Bildes. Sie macht mindestens einen Schritt, auch wenn er
## länger dauert als das Budget (sonst käme ein langer Schritt nie an die Reihe).
static func _work(e: Entry, remaining_us: int, force: bool) -> void:
	var t0 := Time.get_ticks_usec()
	var what := "plan"
	if e.cxjob == null:
		e.cxjob = ShotArc.CtxJob.new(e.data, e.state, e.origin)
	if not e.cxjob.done:
		what = "szene"
		e.cxjob.run(remaining_us, force)
	elif not e.prep_done:
		what = "masken"
		if e.pjob == null:
			e.pjob = e.prep.call() if e.prep.is_valid() else null
			if e.pjob == null:
				e.prep_done = true
		else:
			e.pjob.step()
			if e.pjob.done:
				e.prep_done = true
				e.pjob = null
	elif e.job == null:
		what = "bauen"
		e.job = e.make.call(e.cxjob.cx)
		if e.job == null:
			e.result = {"status": "frei"}
			_finish(e)
	elif e.job.run(remaining_us, force):
		e.result = e.job.result
		_finish(e)
	work_worst_us[what] = maxi(int(work_worst_us.get(what, 0)), Time.get_ticks_usec() - t0)

static func _finish(e: Entry) -> void:
	e.ready = true
	e.ready_us = Time.get_ticks_usec()
	e.cxjob = null
	e.job = null
	e.pjob = null
	if not keep_inputs:
		e.make = Callable()
		e.prep = Callable()
		e.state = null
		e.data = null
	_queue.erase(e)

static func _drop(e: Entry) -> void:
	e.dead = true
	_queue.erase(e)
	var list: Array = _by_prefix.get(e.prefix, [])
	list.erase(e)
	if list.is_empty():
		_by_prefix.erase(e.prefix)

# ---------------------------------------------------------------- Aufräumen

## Alles weg (Raumwechsel, Neustart, Tod, Level verlassen).
static func clear() -> void:
	for e: Entry in _queue:
		e.dead = true
	_queue.clear()
	_by_prefix.clear()
	_groups.clear()
	_shown.clear()
	ArcMask.drain_tasks()

## Der Zustand hat gewechselt: Aufträge, die noch nicht fertig sind und zu einem anderen als dem
## neuen Zustand gehören, entfallen (nichts zu holen, der Spieler ist weiter). Fertige Pläne der
## letzten KEEP_GROUPS Zustände bleiben, ältere gehen.
static func note_group(group: String) -> void:
	_groups.erase(group)
	_groups.append(group)
	while _groups.size() > KEEP_GROUPS:
		_groups.remove_at(0)
	for e: Entry in _queue.duplicate():
		if e.group != group:
			_drop(e)
	for prefix: String in _by_prefix.keys():
		for e: Entry in (_by_prefix[prefix] as Array).duplicate():
			if not _groups.has(e.group):
				_drop(e)

## Alle Aufträge (Tests).
static func all_entries() -> Array:
	var out: Array = []
	for prefix: String in _by_prefix:
		out.append_array(_by_prefix[prefix])
	return out

static func entries() -> int:
	var n := 0
	for prefix: String in _by_prefix:
		n += (_by_prefix[prefix] as Array).size()
	return n
