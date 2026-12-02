shader_type canvas_item;

// Tintenwisch beim Raumwechsel: Tinte, wo der Kartenwert unter dem Schwellwert
// liegt. Beim Aufziehen liegt dieselbe Karte auf dem Kopf (mirror).
uniform sampler2D map : filter_linear, repeat_disable;
uniform float amount : hint_range(0.0, 1.0) = 0.0;   // 0 frei, 1 ganz zu
uniform bool mirror = false;
uniform float soft = 0.03;

void fragment() {
	// Über ein paar Zeilen gemittelt: Die Karte hat waagerechte Riffel von
	// etwa 8 Zeilen, die sonst als Streifen in der Tinte stehen.
	vec2 at = vec2(UV.x, mirror ? 1.0 - UV.y : UV.y);
	float v = 0.0;
	for (int i = -3; i <= 3; i++) {
		v += texture(map, at + vec2(0.0, float(i) * 2.5 / 1398.0)).r;
	}
	v /= 7.0;
	float th = amount * (1.0 + 2.0 * soft) - soft;
	COLOR.a *= 1.0 - smoothstep(th - soft, th + soft, v);
}
