class_name N12Anim
extends RefCounted

## Lauf N12, Strang W: gemeinsame Hilfen der neuen Animationen (Koi, Fächer). Reine Darstellung.
## Dauerschleifen laufen im Shader über TIME: kein `_process`, kein Neuzeichnen.

const KOI_SHADER := "res://shaders/n12_koi.gdshader"
const FAECHER_SHADER := "res://shaders/n12_faecher.gdshader"
## Schwanzflosse +-12 Grad in 0,9 s; Fächer +-8 Grad in 1,2 s.
const KOI_TAIL_DEG := 12.0
const KOI_TAIL_PERIOD := 0.9
const FAN_DEG := 8.0
const FAN_PERIOD := 1.2

static func reduced() -> bool:
	return ObjectArt.reduced()

## Eigenes Material je Koi (Phase aus der Zelle, damit nicht alle im Takt schwimmen).
static func koi_material(cell: Vector2i) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(KOI_SHADER)
	m.set_shader_parameter("phase", float(posmod(cell.x * 7 + cell.y * 13, 10)) / 10.0)
	m.set_shader_parameter("tail_deg", KOI_TAIL_DEG)
	m.set_shader_parameter("tail_period", KOI_TAIL_PERIOD)
	m.set_shader_parameter("ruhe", 1.0 if reduced() else 0.0)
	return m

static func fan_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(FAECHER_SHADER)
	m.set_shader_parameter("amp_deg", FAN_DEG)
	m.set_shader_parameter("periode", FAN_PERIOD)
	m.set_shader_parameter("ruhe", 1.0 if reduced() else 0.0)
	return m

## "Bewegung reduzieren" kann sich ändern, ohne dass der Raum neu gebaut wird: Material nachziehen.
static func sync_motion(m: Material) -> void:
	if m is ShaderMaterial:
		(m as ShaderMaterial).set_shader_parameter("ruhe", 1.0 if reduced() else 0.0)
