class_name FilmTakt
extends RefCounted

## Lauf N19: der Bildtakt der Filme (Bildfolgen, Titel, Abspann).
##
## Godot zählt für einen Theora-Film die gemessenen Bildabstände der Anzeige zusammen und zeigt das nächste Filmbild,
## sobald die Summe dessen Zeit erreicht. Bei 30 Filmbildern auf 60 Hz fällt diese Grenze genau auf ein Bild der Anzeige:
## Schon ein Zittern von Bruchteilen einer Millisekunde entscheidet, ob ein Filmbild 1, 2 oder 3 Bilder lang steht. Das
## sieht man als Ruckeln, obwohl kein Bild fehlt.
##
## FilmTakt führt den Film deshalb selbst: Es rundet jeden Abstand auf ganze Bilder der Anzeige und hält die Filmzeit eine
## Viertelbreite neben der Grenze. Den Film stellt es über `speed_scale` genau auf diese Zeit. So steht jedes Filmbild gleich
## lang (60 Hz: 2-2-2, 120 Hz: 4-4-4; der Abspann mit 24 Bildern auf 60 Hz: regelmäßig 3-2-3-2).
##
##   schritt()   einmal je `_process`, VOR dem Film (der Player muss im Baum nach dem Aufrufer kommen, also Kind sein)
##   zeit        Filmzeit in Sekunden; sie läuft auch weiter, wenn der Film auf seinem letzten Bild steht
##   schleife    der Film beginnt nach `laenge` von vorn, im Takt und ohne Lücke; `gesamt()` zählt durch

const PHASE := 0.25           ## Abstand von der Bildgrenze, in Bildern der Anzeige
const NACH_AB := 0.05         ## ab so viel Abweichung holt der Film Bild für Bild auf (oder wartet)
const NACH_PAUSE := 10        ## so viele Bilder der Anzeige zwischen zwei solchen Schritten
const AUFGEBEN := 0.4         ## mehr holt er nicht auf: Dann gilt die Zeit, die er hat (ohne Vorgabe von außen)
const HOECHSTENS := 4         ## nach einem Hänger geht er höchstens so viele Bilder der Anzeige auf einmal weiter

var zeit := 0.0
var bild := 1.0 / 60.0        ## Dauer eines Bildes der Anzeige
var fps := 30.0
var laenge := 0.0             ## Filmlänge in Sekunden, 0 = unbekannt
var schleife := false
var runden := 0
var nachgefuehrt := 0         ## Messprotokoll: so oft hat er um ein Bild korrigiert
var spruenge := 0             ## Messprotokoll: so oft musste er im Film springen (nur bei großer Abweichung von `soll`)
var _uhr := 0.0
var _rest := 0.0
var _seit := 0
var _fehler := 0.0

func _init(film_fps := 30.0, hz := 0.0) -> void:
	fps = film_fps
	bild = bilddauer(hz if hz > 0.0 else anzeige_hz(), film_fps)

## Bildrate der Anzeige, auf der das Fenster liegt (iPhone mit ProMotion: 120).
static func anzeige_hz() -> float:
	var hz := DisplayServer.screen_get_refresh_rate(DisplayServer.window_get_current_screen())
	return hz if hz >= 20.0 else 60.0

## 59,94 oder 60,02 Hz gelten als 60, wenn das ein Vielfaches der Filmrate ist: Sonst wanderte die Grenze langsam durch die
## Bilder. Der Unterschied macht in einer ganzen Folge höchstens 0,04 s aus und wird von `NACH_AB` begrenzt.
static func bilddauer(hz: float, film_fps: float) -> float:
	for basis: float in [film_fps, 60.0]:
		var k := roundf(hz / basis)
		if k >= 1.0 and absf(hz - k * basis) < 0.01 * hz:
			return 1.0 / (k * basis)
	return 1.0 / hz

func beginnen(ab := 0.0) -> void:
	zeit = ab
	runden = 0
	_uhr = ab
	_rest = 0.0
	_seit = 0
	_fehler = 0.0

## Filmzeit über alle Runden einer Schleife.
func gesamt() -> float:
	return zeit + float(runden) * laenge

## Die Filmzeit um dieses Bild der Anzeige weiterstellen. `soll` >= 0: Zeit, der der Film folgt (die Musik), sonst die Uhr.
func weiter(delta: float, soll := -1.0) -> float:
	_uhr += delta
	var n := clampi(roundi((delta + _rest) / bild), 1, maxi(HOECHSTENS, ceili(2.0 / (fps * bild))))
	_rest = clampf((_rest + delta - float(n) * bild) * 0.95, -bild, bild)
	_seit += 1
	var ziel := soll if soll >= 0.0 else _uhr
	var ab := ziel - (zeit + float(n) * bild)
	if schleife and laenge > 0.0:
		ab = fposmod(ab + laenge * 0.5, laenge) - laenge * 0.5
	_fehler = lerpf(_fehler, ab, 0.2)
	if soll < 0.0 and _fehler > AUFGEBEN:
		_uhr = zeit + float(n) * bild
		_fehler = 0.0
	elif absf(_fehler) > NACH_AB and _seit >= NACH_PAUSE:
		n = maxi(0, n + (1 if _fehler > 0.0 else -1))
		_seit = 0
		nachgefuehrt += 1
	zeit += float(n) * bild
	return zeit

## Den Film auf `zeit` stellen. Auf dem letzten Bild wird er angehalten: Godot beendet ihn sonst schon einen Schritt nach
## dessen Erscheinen und spult zurück. Eine Schleife bliebe dort hängen und verlöre ihr erstes Bild.
func stellen(p: VideoStreamPlayer, delta: float) -> void:
	if p == null or not p.is_playing():
		return
	if schleife and laenge > 0.0 and zeit >= laenge - 0.5 * bild:
		# Neue Runde: Beim Setzen der Stelle zeichnet Godot Bild 0 sofort.
		zeit -= laenge
		_uhr -= laenge
		runden += 1
		p.paused = false
		p.stream_position = 0.0
		return
	var pos := p.stream_position
	if laenge > 0.0 and pos >= laenge - 1.0 / fps - 0.0005:
		p.paused = true
		return
	var t := zeit + PHASE * bild
	# Godot zeigt Bild 0 sofort und Bild 1 beim nächsten Schritt, egal wann: Bis Bild 1 dran ist, bleibt der Film angehalten.
	# Losgelassen wird er ein Bild der Anzeige vorher, denn er läuft erst im nächsten wieder mit.
	if pos <= 0.0 and t < 1.0 / fps and p.paused:
		p.paused = t + bild < 1.0 / fps
		p.speed_scale = 1.0
		return
	if laenge > 0.0:
		t = minf(t, laenge - 0.5 / fps)
	p.paused = false
	p.speed_scale = maxf(0.0, t - pos) / maxf(delta, 0.0001)

func schritt(p: VideoStreamPlayer, delta: float, soll := -1.0) -> float:
	weiter(delta, soll)
	if soll >= 0.0 and absf(_fehler) > AUFGEBEN and p != null and p.is_playing():
		spruenge += 1
		beginnen(soll)
		p.paused = false
		p.stream_position = soll
		return zeit
	stellen(p, delta)
	return zeit
