extends Node

## Autoload "SoundBank": benannte Ton-Slots pro Ereignistyp (Runde 4, E3;
## Ton-Auftrag Dez. 2026).
##
## Das Spiel ruft nur `SoundBank.play("<slot>")`, `event(...)` (Regelereignis)
## oder `cue(...)` (Mechanik, von der Darstellung erkannt) auf. Ein Slot wird
## zuerst unter `res://audio/sfx/w<Welt>/<slot>.ogg` gesucht, dann unter
## `res://audio/sfx/<slot>.ogg` (oder .wav). Fehlt beides, bleibt er stumm.
## Welt: `world` (setzt der Level und die Karte über `set_world`). Liste und
## Momente: docs/SOUND_SLOTS.md.
##
## Haptik hängt am selben Einhängepunkt: ein Ereignis, ein Ton, ein Puls.
##
## Vorrang (Auftrag Ton): `death` vor `echo_lost` vor `echo_land` vor Mechanik
## vor Schritt. Umgesetzt so (siehe build/ton/decisions.md):
##   1. Was im selben Bild (Frame) angefordert wird, sammelt `cue`/`event` und
##      spielt am Ende des Bilds nur die höchste Stufe; gleiche Slots einmal.
##   2. Ist in einer Aktion `death` gefallen, bleibt jeder Ton mit Stufe für
##      den Rest der Aktion stumm (der Raum setzt ohnehin sofort zurück).
##   3. Sind alle 6 Stimmen belegt, verdrängt ein Ton die Stimme mit der
##      niedrigsten Stufe (bei Gleichstand die älteste), nie eine höhere.
## Töne ohne Stufe (Wurf, Einsaugen, Menü, Raum geschafft ...) spielen sofort.

const SFX_DIR := "res://audio/sfx"
const VOICES := 6
const BUS := "Effekte"
## Höchstzahl der Welten, für die ein eigener Ordner gesucht wird.
const WORLDS := 5

## Slot -> kurze Beschreibung (Quelle für docs/SOUND_SLOTS.md).
const SLOTS := {
	"step": "Ein Schritt (sehr kurz, wird oft hintereinander gespielt)",
	"step_up": "Stufe hinauf",
	"land": "Inky landet nach einem Fall",
	"throw": "Tinte löst sich von Inky (Wurfbeginn)",
	"echo_land": "Ein Echo setzt auf und wird fest",
	"fill": "Tinte füllt eine Pfütze oder Sand",
	"suck": "Ein Echo fließt zurück in Inky",
	"push": "Block, Boulder oder nasses Echo wird geschoben",
	"echo_lost": "Ein Echo wird zerstört (Presse, Magnet, Spikes, Fresser)",
	"dried": "Ein nasses Echo trocknet",
	"reject": "Abgelehnte Eingabe",
	"undo": "Letzte Aktion zurückgenommen",
	"restart": "Raum neu gestartet",
	"death": "Inky stirbt",
	"drop": "Tintentropfen eingesammelt",
	"room_clear": "Raum geschafft (unter 0,5 s)",
	"scroll_meet": "Welt 2, Raumwechsel: die Schriftrollen stoßen in der Mitte aneinander",
	"level_clear": "Level geschafft",
	"star": "Ein Stern erscheint im Level-Ende",
	"secret": "Geheimer Ausgang gefunden",
	"ui_tap": "Button in Menüs",
	"world_done": "Abschlusslevel einer Welt zum ersten Mal geschafft",
	"title_drop": "Titel: der Tintentropfen fällt von oben herein (0,5 s bis zum Einschlag)",
	"title_burst": "Titel: der Tropfen schlägt ein, der Klecks platzt auf",
	"title_land": "Titel: Inky landet aus dem Klecks in der Lache",
	"title_drip": "Titel: ein Tropfen fällt im Ruhezustand in die Lache (alle 4 bis 7 s)",
	# Mechaniken (Ton-Auftrag). Erkannt in der Darstellung, nicht in den Regeln.
	"plate": "Eine Platte wird gedrückt oder frei (auch Waage)",
	"door": "Tür oder Falltür geht auf oder zu",
	"press": "Presse oder Siegel schlägt zu",
	"frog": "Frosch schleudert etwas",
	"frog_bonk": "Ein Froschflug endet am Hindernis",
	"frog_quak": "Levelkarte Welt 5: Antippen des glücklichen Frosches, leises Quaken (Lauf N6: eigene Datei frog_quak.ogg)",
	"scissors": "Schere schnappt (jede ungerade Aktion), höchstens einmal je Aktion",
	"fold": "Faltboden faltet auf oder zu",
	"ship": "Schiff fährt los",
	"paper_rip": "Seidenpapier (dünnes Papier) reißt",
	"brush": "Ein Pinselstrich wird gezogen (waagerecht und Leiter)",
	"koi": "Etwas landet auf dem Koi oder wird abgestreift",
	"bamboo": "Bambus wächst um eine Zelle, höchstens einmal je Aktion",
	"dissolve": "Block oder Brocken löst sich im Wasser auf",
	# Welt 4 „Regen“ (Lauf T2). Noch ohne Datei, also stumm.
	"wash_out": "Welt 4: Ein Echo verläuft im Regen (Zähler abgelaufen)",
	"soft_tear": "Welt 4: Weichpapier reißt",
	"blot": "Welt 4: Das Löschblatt saugt ein Echo fest",
	"dark_step": "Welt 4: Die Dunkelheit nimmt Zellen (ihr Schritt)",
	# Welt 2 „Wüste“ als Wut (Lauf T3). Noch ohne Datei, also stumm.
	"ember": "Welt 2: Die Glut frisst sich weiter (alle zwei Aktionen)",
	"crack": "Welt 2: Eine rissige Wand bricht unter einem Brocken",
	# Welt 3 „Origami“ als Verhandeln (Lauf T4 B). Noch ohne Datei, also stumm.
	"frog_dive": "Welt 3: Der Frosch taucht ab (sein letzter Wurf)",
	"crumple": "Welt 3: Papier knittert (neue Falte nach einem Neustart, Raumwechsel)",
	# Welt 5 „Pinsel“ und das Ende (Lauf T5). Noch ohne Datei, also stumm.
	# `reject` gibt es schon; es spielt auch beim Kopfschütteln vor einem alten Echo.
	"brush_end": "Ende: Der erste Strich auf dem leeren Blatt ist fertig (letztes Bild von erster_strich)",
	"credits": "Ende: Der Abspann beginnt (das fertige Bild fährt von unten nach oben)",
	# Stumme Szenen (Lauf T6, B7). Noch ohne Datei, also stumm.
	"kick": "Stumme Szene Welt 2: Inky tritt einen Kiesel weg",
	# Skin-Wechsel (Lauf S1, Strang 4). Noch ohne Datei, also stumm.
	"erase": "Skin-Wechsel: Der Radiergummi fährt über Inky und radiert ihn weg (0,8 s)",
	"draw": "Skin-Wechsel: Der Bleistift zieht den Umriss und schraffiert die Figur (je 0,7 bis 0,8 s)",
	# Heftseiten (Lauf N1, Strang H; Lauf N2: Datei page.ogg, 0,75 s, SLOT_DB -6 dB).
	"page": "Heftseite: Zettel gleitet groß in die Mitte, blättert oder gleitet zurück (leises Papierrascheln)",
}

## Slots ohne eigene Datei nehmen vorerst den Klang eines vorhandenen (nur wenn der Slot selbst
## keine hat). Seit Lauf N2 hat `page` seine eigene Datei, ALIASES ist leer (auch `frog_quak` hat seit Lauf N6 seine Datei). SLOT_DB: Pegel-Abzug je Slot
## (page: Spitze -6,7 dBFS wie ein Wurf, aber Effektivpegel 4,7 dB leiser; mit -6 dB liegt es 6,3 dB
## (Spitze) und 10,7 dB (Effektiv) unter `throw`).
## Lauf N6, E: `frog_quak` hat seine Datei (0,6 s, Effektivpegel -26,3 dB gegen -17,9 dB bei `frog`); -3 dB
## machen es 11 dB leiser als den Froschwurf.
const ALIASES := {}
const SLOT_DB := {"page": -6.0, "frog_quak": -3.0}

## Regel-Ereignis -> Slot. Alles andere bleibt stumm. `obj_gone` eines Blocks
## oder Brockens spielt der Animator nicht als `echo_lost` (er löst sich auf).
const EVENT_SLOTS := {
	"step": "step", "step_up": "step_up", "climb": "step", "fall": "land",
	"throw": "throw", "statue": "echo_land", "fill": "fill", "suck": "suck",
	"push": "push", "obj_gone": "echo_lost", "eaten": "echo_lost",
	"echo_lost": "echo_lost", "dried": "dried", "death": "death", "drop": "drop",
	"bamboo_grow": "bamboo",
	"washed": "wash_out", "soft_tear": "soft_tear", "dark": "dark_step",
	"ember": "ember", "crack": "crack", "quench": "echo_lost",
	"frog_dive": "frog_dive",
}

## Vorrang-Stufen (höher gewinnt). Slots ohne Eintrag haben keine Stufe.
const TIER := {
	"death": 4, "echo_lost": 3, "echo_land": 2,
	"plate": 1, "door": 1, "press": 1, "frog": 1, "frog_bonk": 1,
	"scissors": 1, "fold": 1, "ship": 1, "paper_rip": 1, "brush": 1,
	"koi": 1, "bamboo": 1, "dissolve": 1, "push": 1, "fill": 1, "dried": 1,
	"wash_out": 1, "soft_tear": 1, "blot": 1, "dark_step": 1, "ember": 1, "crack": 1,
	"frog_dive": 1, "crumple": 1,
	"step": 0, "step_up": 0, "land": 0,
}

## Töne, die jede Aktion kommen können: höchstens einmal je Aktion, leiser.
const ONCE_PER_ACTION := ["scissors", "bamboo"]
const QUIET_DB := -6.0
## Schritte: Tonhöhe je Schritt zufällig um ±6 %.
const PITCH_JITTER := {"step": 0.06, "step_up": 0.06}
## Echo landet auf einer Platte: die Platte so lange nach echo_land.
const PLATE_AFTER_ECHO := 0.09
## Während dieser Klänge duckt die Musik (Music.duck).
const DUCK_SLOTS := ["level_clear", "world_done"]

## Haptik in Millisekunden pro Slot (nur die im Auftrag genannten Momente).
const HAPTICS := {
	"echo_land": 12, "fill": 12, "suck": 10, "death": 45, "star": 18,
	"drop": 22, "room_clear": 16, "world_done": 40,
}

## Welt für die Welt-Ordner (0 = nur der allgemeine Ordner).
var world := 0

var _general: Dictionary = {}          # Slot -> AudioStream
var _by_world: Dictionary = {}         # Welt -> {Slot -> AudioStream}
var _players: Array[AudioStreamPlayer] = []
var _voice_tier: Array[int] = []       # Stufe der Stimme (-1 ohne)
var _voice_age: Array[int] = []        # wann sie gestartet ist (Zähler)
var _age := 0
var _pending: Array[String] = []       # gesammelte Töne dieses Bilds
var _flush_queued := false
var _rng := RandomNumberGenerator.new()

## Aktion (LevelAnimator.action_seq): Stummschaltung nach dem Tod und
## einmal-je-Aktion gelten bis zur nächsten `begin_action`.
var _action := 0
var _action_dead := false
var _once_done: Dictionary = {}

## Protokoll für Tests: jedes gespielte {"slot", "db", "pitch", "path"}.
var log_enabled := false
var played: Array[Dictionary] = []

## Stille (Lauf T2): Im Abschlussraum der Trauer (`end: dark`) klingt nichts,
## auch kein Schritt und kein Knopf. Die Level-Szene setzt und löscht es.
## Haptik bleibt. `hushed`: was deshalb nicht gespielt wurde (Tests).
var hush := false
var hushed: Array[String] = []
## Jeder angeforderte Slot, auch die ohne Datei (Tests; nur mit log_enabled).
var asked: Array[String] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	for slot: String in SLOTS:
		var s := _load_slot(SFX_DIR, slot)
		if s != null:
			_general[slot] = s
	for w in range(1, WORLDS + 1):
		var own: Dictionary = {}
		for slot: String in SLOTS:
			var s := _load_slot("%s/w%d" % [SFX_DIR, w], slot)
			if s != null:
				own[slot] = s
		_by_world[w] = own
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = BUS if AudioServer.get_bus_index(BUS) >= 0 else &"Master"
		add_child(p)
		_players.append(p)
		_voice_tier.append(-1)
		_voice_age.append(0)

static func _load_slot(dir: String, slot: String) -> AudioStream:
	for ext in ["ogg", "wav"]:
		var path := "%s/%s.%s" % [dir, slot, ext]
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	return null

## Welt der Welt-Ordner. Unbekannte Welten (Testräume) nehmen nur den
## allgemeinen Ordner.
func set_world(w: int) -> void:
	world = w if _by_world.has(w) else 0

## Datei des Slots in der aktuellen Welt: erst der Welt-Ordner, dann der
## allgemeine. null, wenn es keine gibt.
func stream_for(slot: String, w: int = -1) -> AudioStream:
	var at := world if w < 0 else w
	var own: Dictionary = _by_world.get(at, {})
	if own.has(slot):
		return own[slot]
	var general: AudioStream = _general.get(slot)
	if general == null and ALIASES.has(slot):
		return stream_for(str(ALIASES[slot]), w)
	return general

func path_for(slot: String, w: int = -1) -> String:
	var s := stream_for(slot, w)
	return s.resource_path if s != null else ""

func has_sound(slot: String) -> bool:
	return stream_for(slot) != null

func tier_of(slot: String) -> int:
	return int(TIER.get(slot, -1))

# ---------------------------------------------------------------- Aktionen

## Eine neue Aktion beginnt (LevelAnimator.play): einmal-je-Aktion und die
## Stille nach dem Tod gelten ab jetzt neu.
func begin_action(seq: int = -1) -> void:
	_action = seq if seq >= 0 else _action + 1
	_action_dead = false
	_once_done.clear()

## Einhängepunkt an der Ereignisliste der Regeln.
func event(type: String) -> void:
	var slot: String = EVENT_SLOTS.get(type, "")
	if slot != "":
		cue(slot)

## Ein Ton aus dem Spielgeschehen. Mit Stufe: gesammelt und am Ende des Bilds
## nach Vorrang gespielt. Ohne Stufe: sofort.
func cue(slot: String) -> void:
	if tier_of(slot) < 0:
		play(slot)
		return
	if _action_dead:
		return
	if ONCE_PER_ACTION.has(slot):
		if _once_done.has(slot):
			return
		_once_done[slot] = true
	if slot == "death":
		_action_dead = true
	if not _pending.has(slot):
		_pending.append(slot)
	if not _flush_queued:
		_flush_queued = true
		flush.call_deferred()

## Spielt, was in diesem Bild gesammelt wurde: nur die höchste Stufe.
## Öffentlich, damit Tests nicht auf das Bildende warten müssen.
func flush() -> void:
	_flush_queued = false
	if _pending.is_empty():
		return
	var top := -1
	for slot in _pending:
		top = maxi(top, tier_of(slot))
	var batch := _pending.duplicate()
	_pending.clear()
	for slot: String in batch:
		if tier_of(slot) == top:
			play(slot)
	# Ton-Korrektur: Landet ein Echo auf einer Platte, ist die Platte die
	# Nachricht für den Spieler. Nur in diesem Fall klingt sie nach echo_land,
	# PLATE_AFTER_ECHO später (stumm, wenn die Aktion inzwischen tödlich war).
	if top == tier_of("echo_land") and batch.has("echo_land") and batch.has("plate"):
		var action := _action
		get_tree().create_timer(PLATE_AFTER_ECHO, true, false, true).timeout.connect(func() -> void:
			if not (_action_dead and action == _action):
				play("plate"))

## Was gerade gesammelt ist (Tests).
func pending() -> Array[String]:
	return _pending.duplicate()

## Spielt den Slot (falls belegt) und löst seine Haptik aus.
func play(slot: String) -> void:
	if slot == "undo" or slot == "restart":
		_action_dead = false   # der Raum steht wieder, Mechaniken dürfen klingen
	if HAPTICS.has(slot) and bool(GameState.setting("haptics")):
		Input.vibrate_handheld(int(HAPTICS[slot]))
	if log_enabled:
		asked.append(slot)
	if hush:
		if log_enabled:
			hushed.append(slot)
		return
	var stream := stream_for(slot)
	var volume := float(GameState.setting("volume"))
	if stream == null or volume <= 0.001:
		return
	var tier := tier_of(slot)
	var voice := _pick_voice(tier)
	if voice < 0:
		return
	var p := _players[voice]
	var db := linear_to_db(volume)
	if ONCE_PER_ACTION.has(slot):
		db += QUIET_DB
	db += float(SLOT_DB.get(slot, 0.0))
	var pitch := 1.0
	if PITCH_JITTER.has(slot):
		var j: float = PITCH_JITTER[slot]
		pitch = _rng.randf_range(1.0 - j, 1.0 + j)
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()
	_age += 1
	_voice_tier[voice] = tier
	_voice_age[voice] = _age
	if log_enabled:
		played.append({"slot": slot, "db": db, "pitch": pitch, "path": stream.resource_path,
			"voice": voice, "ms": Time.get_ticks_msec(), "action": _action})
	if DUCK_SLOTS.has(slot):
		var music := get_node_or_null(^"/root/Music")
		if music != null:
			music.duck(stream.get_length())

## Freie Stimme, sonst die mit der niedrigsten Stufe (die älteste bei
## Gleichstand), wenn sie nicht höher ist als der neue Ton. -1: keine.
func _pick_voice(tier: int) -> int:
	var best := -1
	for i in _players.size():
		if not _players[i].playing:
			return i
		if best < 0 or _voice_tier[i] < _voice_tier[best] \
				or (_voice_tier[i] == _voice_tier[best] and _voice_age[i] < _voice_age[best]):
			best = i
	if best >= 0 and _voice_tier[best] > tier:
		return -1
	return best

## Stimmen, die gerade klingen (Tests).
func busy_voices() -> int:
	var n := 0
	for p in _players:
		if p.playing:
			n += 1
	return n

## Alles verstummt (Tests).
func stop_all() -> void:
	for p in _players:
		p.stop()
	_pending.clear()
