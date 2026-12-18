shader_type canvas_item;

// Lauf N12 C (C7): Der warme Lichtkreis, der vom Aufschlag der goldenen Träne über den ganzen Raum wächst.
// Mitte und Radius in Raumkoordinaten (VERTEX), `strength` blendet den ganzen Kreis ein und aus.
uniform vec2 center = vec2(0.0);
uniform float radius = 1.0;
uniform float strength = 1.0;
uniform vec4 room_rect = vec4(0.0, 0.0, 100.0, 100.0);   // x, y, Breite, Höhe des Rasters: außerhalb läuft das Licht weich aus
uniform float cell = 72.0;
uniform vec4 warm : source_color = vec4(1.0, 0.80, 0.42, 1.0);

varying vec2 wp;

void vertex() {
	wp = VERTEX;
}

void fragment() {
	float d = length(wp - center);
	float body = 1.0 - smoothstep(radius * 0.30, radius, d);
	float core = exp(-pow(d / max(radius * 0.38, 1.0), 2.0));
	float front = exp(-pow((d - radius * 0.94) / max(radius * 0.06, 1.0), 2.0)) * step(0.5, radius);
	vec2 q = abs(wp - (room_rect.xy + room_rect.zw * 0.5)) - room_rect.zw * 0.5;
	float out_d = length(max(q, vec2(0.0)));
	float inside = 1.0 - smoothstep(0.0, cell * 1.4, out_d);
	float a = (body * 0.30 + core * 0.30 + front * 0.22) * strength * inside;
	COLOR = vec4(mix(warm.rgb, vec3(1.0, 0.95, 0.78), core * 0.5), clamp(a, 0.0, 0.85));
}
