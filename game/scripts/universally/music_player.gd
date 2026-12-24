extends Node

## Autoload "Music": eine Schleife je Welt auf dem eigenen Bus "Musik"
## (Ton-Auftrag, Dez. 2026). Dateien: res://audio/musik/musik_w<N>.ogg,
## importiert mit loop = true.
##
## Wer was ruft:
##   Raum, Levelkarte einer Welt  -> play_world(w)         (volle Lautstärke)
##   Titel, Weltkarte, Einstellungen, Skins -> play_menu()  (zuletzt gespielte
##                                   Welt, -6 dB; neuer Spielstand: Welt 1)
##   Abspann                      -> hold_quiet(node)       (-6 dB, solange der
##                                   Node lebt)
##   Bildfolgen (Lauf T8, A)      -> story_begin / story_start / story_end
##                                   (eigene Stücke, siehe unten)
##   level_clear, world_done      -> duck(Länge)            (SoundBank)
##   Stille (Lauf T6, B8)         -> silence(true/false)     (SilenceSpots:
##                                   0,5 s aus, nach dem Ereignis 0,5 s ein)
## Weltwechsel: 0,8 s überblenden. Dieselbe Welt: läuft durch, kein Neustart.
## Eine Welt ohne eigene Datei ist still: In ihren Räumen und ihrer Levelkarte
## blendet die Musik aus. Die Menüs spielen weiter die zuletzt gespielte Welt MIT
## Musik. Seit Lauf N15 haben alle fünf Welten eine Datei (Welt 4: musik_w4.ogg).
## App im Hintergrund: pausiert.
##
## Bildfolgen (Lauf T8, Teil A): Jede Folge hat ihr Stück
## (res://audio/geschichte/<folge>.ogg, Schleife ab `loop_offset` laut .import).
##   story_begin   die Folge öffnet: Stück laden (Hintergrundthread), Weltmusik
##                 in 0,3 s ganz aus. Ab jetzt halten play_world/play_menu/
##                 _silence nur fest, was gelten soll, und tun nichts.
##   story_start   das erste Bild steht (Video oder Standbild): Stück startet,
##                 bei der Galerie an der Stelle, an der das Bild bei normaler
##                 Dauer beginnt. Tipps, Überspringen, Sprung ans Ende ändern
##                 nichts an der Musik.
##   story_end     Folge zu: Stück blendet in 1,5 s aus, DANN gilt wieder, was
##                 zuletzt für Karte, Level, Menü oder Abspann verlangt wurde
##                 (Abspann: hold_quiet). Der Tween gehört diesem Autoload: Ein
##                 Szenenwechsel schneidet die Ausblendung nicht ab. Beginnt
##                 währenddessen eine neue Folge, geht das alte Stück in 0,15 s
##                 aus (zweiter Spieler).
## Das Stück liegt auf dem Bus „Musik“ (Regler, Stummschaltung, Ducken gelten),
## ignoriert aber die Stille der Räume (`silence`): Sie gehört dem Raum, der
## unter der Folge liegt.
##
## Mischung: Bus "Musik" = linear_to_db(settings.music_volume) + MIX_DB
## (+ Ducken). Bei den Vorgaben (Effekte 0,8, Musik 0,6) steht die Musik so
## 8 dB unter den Effekten: 20·log10(0,6/0,8) = -2,5 dB, dazu MIX_DB -5,5 dB.

const DIR := "res://audio/musik"
const BUS := "Musik"
const CROSSFADE := 0.8
const QUIET_DB := -6.0
const DUCK_DB := -6.0
const MIX_DB := -5.5
const LEVEL_FADE := 0.4
const SILENT_DB := -60.0
## Lauf T6, B8: So schnell blendet die Stille die Musik aus und wieder ein.
const SILENCE_FADE := 0.5
## Lauf T8, A: Bildfolgen.
const STORY_DIR := "res://audio/geschichte"
const STORY_OUT := 1.5          ## Ausblendung am Ende der Folge
const STORY_WORLD_OUT := 0.3    ## Weltmusik aus, wenn die Folge öffnet
const STORY_WORLD_CUT := 0.04   ## Rest der Weltmusik, wenn das Stück startet
const STORY_CUT := 0.15         ## altes Stück, wenn eine neue Folge beginnt
enum StoryState { IDLE, LOADING, PLAYING, FADING }

var _players: Array[AudioStreamPlayer] = []
var _active := -1                 # Index des Spielers, der die Welt trägt
var _streams: Dictionary = {}     # Welt -> AudioStream
var _tweens: Array = [null, null]
var _target_db: Array[float] = [SILENT_DB, SILENT_DB]
var _menu_quiet := false
var _quiet_holders: Array[Node] = []
var _duck_db := 0.0
var _duck_tween: Tween
var _paused := false
## Lauf T6, B8: Stille. Solange sie gilt, steht die Musik auf SILENT_DB; sie
## läuft weiter und kommt an derselben Stelle zurück.
var _silenced := false

## Welt, die gerade läuft (0 = keine), und die zuletzt im Spiel gespielte.
var world := 0
var last_world := 0
## Wie oft eine Schleife von vorn gestartet wurde (Tests).
var starts := 0
## Lauf T8, A: Bildfolgen-Spieler (zwei, damit ein neues Stück das ausklingende
## nicht abschneidet), Zustand, Besitzer, Name der Folge.
var _story_players: Array[AudioStreamPlayer] = []
var _story_tweens: Array = [null, null]
var _story_i := -1
var _story_state := StoryState.IDLE
var _story_owner: Object = null
var _story_name := ""
var _story_path := ""
## Was zuletzt für die Weltmusik verlangt wurde: [] | ["world", w] | ["menu"].
var _ctx: Array = []
## Zähler (Tests): Stücke der Folgen gestartet, Weltmusik nach der Folge zurück.
var story_starts := 0
## Messprotokoll des letzten Starts (Messung): Zeit des Aufrufs (µs), Zeit bis zum
## nächsten Mischen und Ausgabelatenz des Audiotreibers (s).
var story_log := {}
var story_resumes := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for w in range(1, 10):
		var path := "%s/musik_w%d.ogg" % [DIR, w]
		if ResourceLoader.exists(path):
			_streams[w] = load(path)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.name = "Musik%d" % i
		p.bus = BUS if AudioServer.get_bus_index(BUS) >= 0 else &"Master"
		p.volume_db = SILENT_DB
		add_child(p)
		_players.append(p)
	for i in 2:
		var sp := AudioStreamPlayer.new()
		sp.name = "Folge%d" % i
		sp.bus = BUS if AudioServer.get_bus_index(BUS) >= 0 else &"Master"
		sp.volume_db = SILENT_DB
		add_child(sp)
		_story_players.append(sp)
	GameState.changed.connect(apply_volume)
	apply_volume()

func has_world(w: int) -> bool:
	return _streams.has(w)

func stream_path(w: int) -> String:
	return (_streams[w] as AudioStream).resource_path if _streams.has(w) else ""

## Der Spieler, der gerade die Welt trägt (Tests).
func active_player() -> AudioStreamPlayer:
	return _players[_active] if _active >= 0 else null

func players() -> Array[AudioStreamPlayer]:
	return _players

# ---------------------------------------------------------------- Kontext

## Raum oder Levelkarte der Welt `w`: volle Lautstärke. Hat die Welt keine
## Musik, wird es still.
func play_world(w: int) -> void:
	_ctx = ["world", w]
	if _story_state != StoryState.IDLE:
		return   # Bildfolge: kommt nach der Ausblendung (story_end)
	_menu_quiet = false
	if w > 0 and not _streams.has(w):
		_silence()
		return
	_switch(w)

## Stille: Was läuft, blendet aus. `last_world` bleibt, die Menüs finden
## danach zur zuletzt gespielten Welt mit Musik zurück.
func _silence() -> void:
	if _active >= 0:
		_fade(_active, SILENT_DB, CROSSFADE, true)
	_active = -1
	world = 0

## Titel, Weltkarte, Einstellungen: die zuletzt gespielte Welt, leiser.
func play_menu() -> void:
	_ctx = ["menu"]
	if _story_state != StoryState.IDLE:
		return
	_menu_quiet = true
	_switch(menu_world())

## Welt für die Menüs: die zuletzt gespielte, sonst die gemerkte Kartenposition,
## sonst Welt 1.
func menu_world() -> int:
	if last_world > 0 and _streams.has(last_world):
		return last_world
	var w := int(GameState.map_pos.get("world", 1))
	return w if _streams.has(w) else 1

## Solange `node` lebt, läuft die Musik 6 dB leiser (Bildfolgen, Abspann).
func hold_quiet(node: Node) -> void:
	if node == null or _quiet_holders.has(node):
		return
	_quiet_holders.append(node)
	node.tree_exiting.connect(func() -> void:
		_quiet_holders.erase(node)
		_refresh_level(), CONNECT_ONE_SHOT)
	_refresh_level()

func is_quiet() -> bool:
	_quiet_holders = _quiet_holders.filter(func(n: Node) -> bool: return is_instance_valid(n))
	return _menu_quiet or not _quiet_holders.is_empty()

func _level_db() -> float:
	if _silenced:
		return SILENT_DB
	return QUIET_DB if is_quiet() else 0.0

## Lauf T6, B8: die Stille. `on`: Die Musik blendet in 0,5 s aus und läuft
## lautlos weiter; `false` (nach dem Ereignis, beim Verlassen der Szene): in
## 0,5 s wieder ein, an der Stelle, an der sie gerade ist. Wer ruft:
## SilenceSpots (fünf Stellen, je Welt eine).
func silence(on: bool) -> void:
	if on == _silenced:
		return
	_silenced = on
	if _active >= 0:
		_fade(_active, _level_db(), SILENCE_FADE)

func is_silenced() -> bool:
	return _silenced

# ---------------------------------------------------------------- Bildfolgen

## Pfad des Stücks einer Folge ("" = keins).
static func story_music_path(sequence: String) -> String:
	var p := "%s/%s.ogg" % [STORY_DIR, sequence]
	return p if ResourceLoader.exists(p) else ""

## Die Folge `sequence` öffnet (`owner` ist ihr Knoten): Stück laden, Weltmusik
## aus. Ein neuer Aufruf löst einen alten ab.
func story_begin(owner_node: Object, sequence: String) -> void:
	if _story_state == StoryState.PLAYING or _story_state == StoryState.FADING:
		_story_cut_current()
	_story_owner = owner_node
	_story_name = sequence
	_story_path = story_music_path(sequence)
	if _story_path != "":
		ResourceLoader.load_threaded_request(_story_path)
	_story_state = StoryState.LOADING
	# Was jetzt gilt, kommt nach der Folge wieder (spätere Rufe überschreiben es).
	if _ctx.is_empty() and _active >= 0:
		_ctx = ["world", world]
	if _active >= 0:
		_fade(_active, SILENT_DB, STORY_WORLD_OUT, true)
	_active = -1
	world = 0

## Das erste Bild steht: Stück ab `offset` Sekunden starten. Ohne Stück (oder
## für eine andere Folge als die offene) tut es nichts.
func story_start(owner_node: Object, offset: float = 0.0) -> void:
	if owner_node != _story_owner or _story_state != StoryState.LOADING:
		return
	var stream: AudioStream = null
	if _story_path != "":
		stream = ResourceLoader.load_threaded_get(_story_path) as AudioStream
	if stream == null:
		return   # kein Stück: bleibt still, Zustand LOADING bis story_end
	# Falls die Weltmusik noch hörbar ausklingt: schnell zu Ende, nie zwei Stücke.
	for i in _players.size():
		var wp := _players[i]
		if wp.playing and wp.volume_db > -45.0:
			_fade(i, SILENT_DB, STORY_WORLD_CUT, true)
	_story_i = 0 if _story_i != 0 else 1
	var sp := _story_players[_story_i]
	_story_kill_tween(_story_i)
	sp.stream = stream
	sp.volume_db = 0.0
	story_log = {"us": Time.get_ticks_usec(), "next_mix": AudioServer.get_time_to_next_mix(),
		"latency": AudioServer.get_output_latency()}
	sp.play(clampf(offset, 0.0, maxf(0.0, stream.get_length() - 0.1)))
	sp.stream_paused = _paused
	story_starts += 1
	_story_state = StoryState.PLAYING

## Die Folge ist zu (auch „Überspringen“, auch wenn sie vorher aus dem Baum
## fällt): in 1,5 s ausblenden, danach die Weltmusik zurück.
func story_end(owner_node: Object, fade: float = STORY_OUT) -> void:
	if owner_node != _story_owner:
		return
	_story_owner = null
	if _story_state == StoryState.LOADING:
		_story_finish()   # nie gestartet: nichts auszublenden
		return
	if _story_state != StoryState.PLAYING:
		return
	_story_state = StoryState.FADING
	var i := _story_i
	var sp := _story_players[i]
	_story_kill_tween(i)
	var tw := create_tween()
	var from := db_to_linear(sp.volume_db)
	tw.tween_method(func(v: float) -> void: sp.volume_db = linear_to_db(maxf(v, 0.001)),
		from, 0.001, fade)
	tw.tween_callback(func() -> void:
		sp.stop()
		_story_finish())
	_story_tweens[i] = tw

## Lauf N1 (Titel): Zeit des Stücks in Sekunden, so wie sie jetzt zu hören ist
## (Abspielstand plus Zeit seit dem letzten Mischen minus Ausgabelatenz). -1 = läuft nicht.
func story_time() -> float:
	if _story_state != StoryState.PLAYING or _story_i < 0:
		return -1.0
	var sp := _story_players[_story_i]
	if not sp.playing:
		return -1.0
	var t := sp.get_playback_position()
	if not sp.stream_paused:
		t += AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	return t

## Lauf N1 (Titel): springt im laufenden Stück an die Stelle `pos`. `fade_in` > 0:
## danach blendet es in dieser Zeit aus der Stille wieder ein.
func story_seek(owner_node: Object, pos: float, fade_in: float = 0.0) -> void:
	if owner_node != _story_owner or _story_state != StoryState.PLAYING or _story_i < 0:
		return
	var i := _story_i
	var sp := _story_players[i]
	_story_kill_tween(i)
	sp.seek(pos)
	if fade_in <= 0.0:
		return
	sp.volume_db = SILENT_DB
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: sp.volume_db = linear_to_db(maxf(v, 0.001)),
		0.001, 1.0, fade_in)
	_story_tweens[i] = tw

func _story_finish() -> void:
	_story_state = StoryState.IDLE
	_story_name = ""
	var c := _ctx
	if c.is_empty():
		return
	story_resumes += 1
	if c[0] == "menu":
		play_menu()
	else:
		play_world(int(c[1]))

## Ein neues Stück beginnt, das alte klingt noch: es geht schnell aus.
func _story_cut_current() -> void:
	if _story_i < 0:
		return
	var i := _story_i
	var sp := _story_players[i]
	_story_kill_tween(i)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: sp.volume_db = linear_to_db(maxf(v, 0.001)),
		db_to_linear(sp.volume_db), 0.001, STORY_CUT)
	tw.tween_callback(sp.stop)
	_story_tweens[i] = tw
	_story_state = StoryState.LOADING

func _story_kill_tween(i: int) -> void:
	if _story_tweens[i] != null and (_story_tweens[i] as Tween).is_valid():
		(_story_tweens[i] as Tween).kill()
	_story_tweens[i] = null

func story_state() -> int:
	return _story_state

func story_player() -> AudioStreamPlayer:
	return _story_players[_story_i] if _story_i >= 0 else null

func story_players() -> Array[AudioStreamPlayer]:
	return _story_players

func _switch(w: int) -> void:
	if not _streams.has(w):
		_refresh_level()
		return
	last_world = w
	if w == world and _active >= 0 and _players[_active].playing:
		_refresh_level()   # Raumwechsel in derselben Welt: läuft durch
		return
	var old := _active
	var nxt := 0 if old != 0 else 1
	world = w
	_active = nxt
	var p := _players[nxt]
	p.stream = _streams[w]
	p.volume_db = SILENT_DB
	p.play()
	p.stream_paused = _paused
	starts += 1
	_fade(nxt, _level_db(), CROSSFADE)
	if old >= 0:
		_fade(old, SILENT_DB, CROSSFADE, true)

func _refresh_level() -> void:
	if _active >= 0:
		_fade(_active, _level_db(), LEVEL_FADE)

## Lautstärke des Spielers `i` gleitet nach `db`; `stop_after`: danach aus.
func _fade(i: int, db: float, time: float, stop_after: bool = false) -> void:
	if _tweens[i] != null and (_tweens[i] as Tween).is_valid():
		(_tweens[i] as Tween).kill()
	_target_db[i] = db
	var p := _players[i]
	var tw := create_tween()
	# Linear in der Amplitude überblenden: kein Loch in der Mitte.
	var from := db_to_linear(p.volume_db)
	var to := db_to_linear(db)
	tw.tween_method(func(v: float) -> void: p.volume_db = linear_to_db(maxf(v, 0.001)),
		from, to, time)
	if stop_after:
		tw.tween_callback(p.stop)
	_tweens[i] = tw

## Zielpegel des Spielers (Tests).
func target_db(i: int) -> float:
	return _target_db[i]

# ---------------------------------------------------------------- Bus

## Bus "Musik" nach Einstellung, Mischung und Ducken.
func apply_volume() -> void:
	var bus := AudioServer.get_bus_index(BUS)
	if bus < 0:
		return
	var v := float(GameState.setting("music_volume"))
	AudioServer.set_bus_mute(bus, v <= 0.001)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(v, 0.001)) + MIX_DB + _duck_db)

## Probeton des Musikreglers: der Regler zieht live am Bus, ohne zu speichern.
func preview_volume(v: float) -> void:
	var bus := AudioServer.get_bus_index(BUS)
	if bus < 0:
		return
	AudioServer.set_bus_mute(bus, v <= 0.001)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(v, 0.001)) + MIX_DB + _duck_db)

## Die Musik duckt für `seconds` um 6 dB (level_clear, world_done).
func duck(seconds: float) -> void:
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_method(_set_duck, _duck_db, DUCK_DB, 0.06)
	_duck_tween.tween_interval(maxf(0.0, seconds - 0.06))
	_duck_tween.tween_method(_set_duck, DUCK_DB, 0.0, 0.35)

func _set_duck(v: float) -> void:
	_duck_db = v
	apply_volume()

func duck_db() -> float:
	return _duck_db

# ---------------------------------------------------------------- Hintergrund

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			set_paused(true)
		NOTIFICATION_APPLICATION_RESUMED:
			set_paused(false)
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			if OS.has_feature("mobile"):
				set_paused(true)
		NOTIFICATION_APPLICATION_FOCUS_IN:
			if OS.has_feature("mobile"):
				set_paused(false)

## App im Hintergrund: Musik hält an und läuft danach an derselben Stelle weiter.
func set_paused(on: bool) -> void:
	_paused = on
	for p in _players:
		p.stream_paused = on
	for p in _story_players:
		p.stream_paused = on

func is_paused() -> bool:
	return _paused
