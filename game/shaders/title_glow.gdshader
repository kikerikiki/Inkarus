shader_type canvas_item;

// Leuchten hinter dem Schriftzug aus vorberechneten Unschärfen
// (titel_schein.png: R = enger Saum, G = weicher Schein, B = weiter Schein).
// Der Saum steht fest, der Schein atmet in Reichweite und Stärke.

uniform float strength = 0.0;   // 0 .. 1: Einblenden, sobald der Schriftzug steht
uniform float breath = 0.5;     // 0 .. 1: ein Atemzug
uniform vec3 warm : source_color = vec3(1.0, 0.66, 0.16);
uniform vec3 hot : source_color = vec3(1.0, 0.84, 0.46);

void fragment() {
	vec3 t = texture(TEXTURE, UV).rgb;
	float halo = t.r * 0.62;
	float glow = mix(t.g * 0.34, t.g * 0.52 + t.b * 0.20, breath);
	float a = clamp(max(halo, glow) + halo * glow * 0.5, 0.0, 1.0);
	COLOR = vec4(mix(warm, hot, t.r), a * strength);
}
