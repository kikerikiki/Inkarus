extends Node

## Autoload "SoundBank": benannte Ton-Slots pro Ereignistyp (Runde 4, E3).
##
## Das Spiel ruft nur `SoundBank.play("<slot>")` bzw. `event(...)` auf. Liegt
## für einen Slot eine Datei `res://audio/sfx/<slot>.ogg` (oder .wav) vor, wird
## sie gespielt, sonst passiert nichts. Slots dürfen leer bleiben — es gibt
## bewusst noch keine Audio-Assets. Welche fehlen: docs/SOUND_SLOTS.md.
##
## Haptik hängt am selben Einhängepunkt: ein Ereignis, ein Ton, ein Puls.

const SFX_DIR := "res://audio/sfx"
const VOICES := 6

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
}

## Regel-Ereignis -> Slot. Alles andere bleibt stumm.
const EVENT_SLOTS := {
	"step": "step", "step_up": "step_up", "climb": "step", "fall": "land",
	"throw": "throw", "statue": "echo_land", "fill": "fill", "suck": "suck",
	"push": "push", "obj_gone": "echo_lost", "eaten": "echo_lost",
	"dried": "dried", "death": "death", "drop": "drop",
}

## Haptik in Millisekunden pro Slot (nur die im Auftrag genannten Momente).
const HAPTICS := {
	"echo_land": 12, "fill": 12, "suck": 10, "death": 45, "star": 18,
	"drop": 22, "room_clear": 16, "world_done": 40,
}

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0

func _ready() -> void:
	for slot: String in SLOTS:
		for ext in ["ogg", "wav"]:
			var path := "%s/%s.%s" % [SFX_DIR, slot, ext]
			if ResourceLoader.exists(path):
				_streams[slot] = load(path)
				break
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)

func has_sound(slot: String) -> bool:
	return _streams.has(slot)

## Spielt den Slot (falls belegt) und löst seine Haptik aus.
func play(slot: String) -> void:
	if HAPTICS.has(slot) and bool(GameState.setting("haptics")):
		Input.vibrate_handheld(int(HAPTICS[slot]))
	var stream: AudioStream = _streams.get(slot)
	var volume := float(GameState.setting("volume"))
	if stream == null or volume <= 0.001:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.volume_db = linear_to_db(volume)
	p.play()

## Einhängepunkt an der Ereignisliste der Regeln.
func event(type: String) -> void:
	var slot: String = EVENT_SLOTS.get(type, "")
	if slot != "":
		play(slot)
