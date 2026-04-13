## Contains static helper functions for frequently used scenarios.
class_name Geometry
extends Object


## Gets a normalized sine wave which starts at 0 and runs 0..1..0.[br]
## This function uses degrees (0..360).
static func sin_zero_deg(value:float) -> float:
	return (1.0 - cos(deg_to_rad(value))) * 0.5


## Gets a normalized cosine wave which starts at 1 and runs 1..0..1.[br]
## This function uses degrees (0..360).
static func cos_zero_deg(value:float) -> float:
	return (cos(deg_to_rad(value)) + 1.0) * 0.5


## Gets a normalized sine wave which starts at 0 and runs 0..1..0.[br]
## This function uses radians (PI based)
static func sin_zero_rad(value:float) -> float:
	return (1.0 - cos(value)) * 0.5


## Gets a normalized cosine wave which starts at 1 and runs 1..0..1.[br]
## This function uses radians (PI based)
static func cos_zero_rad(value:float) -> float:
	return (cos(value) + 1.0) * 0.5


## Generates a wave in the range 0..1..0.[br]
## [param value]: Mostly 'time' or a distance.[br]
## [param freq]: How many full cycles per unit (e.g. 1.0 = one wave per second).[br]
## [param phase]: Starting point offset (see it as radial lerp).
static func wave_sin(value:float, freq:float = 1.0, phase:float = 0.0) -> float:
	# TAU is 2 * PI. (value * freq + phase) is a "radial lerp" (0.0 to 1.0).
	var angle:float = (value * freq + phase) * TAU
	var rv:float = (1.0 - cos(angle)) * 0.5
	return rv


## Generates a wave in the range 1..0..1.
## [param value]: Mostly 'time' or a distance.[br]
## [param freq]: How many full cycles per unit (e.g. 1.0 = one wave per second).[br]
## [param phase]: Starting point offset (see it as radial lerp).
static func wave_cos(value:float, freq:float = 1.0, phase:float = 0.0) -> float:
	var angle:float = (value * freq + phase) * TAU
	var rv:float = (cos(angle) + 1.0) * 0.5
	return rv


## Converts angle (degrees) and length into a Vector2.[br]
## Useful for: "In which direction should the projectile fly?"
static func deg_to_vector(angle_deg:float, length:float = 1.0) -> Vector2:
	var rv:Vector2 = Vector2.from_angle(deg_to_rad(angle_deg)) * length
	return rv


## Calculates the angle (in degrees) from one point to another.[br]
## Useful for: "UI arrow should point to enemy."
static func angle_to_target(from:Vector2, to:Vector2) -> float:
	var rv:float = rad_to_deg(from.angle_to_point(to))
	return rv


## Performant distance check (without square root calculation).[br]
## Checks if the distance is less than [param radius].
static func is_in_range(p1:Vector2, p2:Vector2, radius:float) -> bool:
	var rv:bool = p1.distance_squared_to(p2) < (radius * radius)
	return rv


## Calculates the height (opposite) based on hypotenuse and angle.
static func get_height(hypotenuse:float, angle_deg:float) -> float:
	var rv:float = sin(deg_to_rad(angle_deg)) * hypotenuse
	return rv


## Calculates the base (adjacent) based on hypotenuse and angle.
static func get_width(hypotenuse:float, angle_deg:float) -> float:
	var rv:float = cos(deg_to_rad(angle_deg)) * hypotenuse
	return rv
