shader_type canvas_item;

// Lauf N12 C (C6): Die Dunkelheit als EINE zusammenhängende Fläche. Die Maske (`mask`, 4 Bildpunkte je Zelle, vorgebacken
// von DarkField) trägt in R, wie dunkel eine Zelle ist (Wandzellen neben dunklen zählen mit, damit der Rand an der Wand
// nicht ausblutet), in G, wo gespielt wird (Wand = 0). Der Shader weicht die Maske auf (neun Abtastungen), verschiebt
// die Abtastung mit langsam ziehendem Rauschen (der Rand wabert) und schneidet mit einer weichen Schwelle aus. Im
// Inneren ziehen dunkle Schlieren entlang der Richtung nach innen (Gefälle der Maske). Zellgrenzen gibt es nicht.
// `dissolve_*` löst die Dunkelheit im Kreis auf (Szene im letzten Raum von Welt 4).
uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 mask_origin = vec2(0.0);
uniform vec2 mask_size = vec2(100.0);
uniform float cell = 72.0;
uniform vec4 base_col : source_color = vec4(0.063, 0.055, 0.094, 1.0);
uniform vec4 rim_col : source_color = vec4(0.16, 0.18, 0.32, 1.0);
uniform vec4 streak_col : source_color = vec4(0.20, 0.17, 0.30, 1.0);
uniform float anim_t = 0.0;      // Zeit der Bewegung, vom Skript gezählt (ruhig = steht)
uniform float fade = 1.0;
uniform vec2 dissolve_c = vec2(0.0);
uniform float dissolve_r = -1.0;

varying vec2 wp;

void vertex() {
	wp = VERTEX;
}

float fld(vec2 q) {
	return texture(mask, q).r;
}

void fragment() {
	float t = anim_t;
	vec2 p = wp;
	// der Rand wabert: zwei langsam ziehende Rauschfelder verschieben die Abtastung
	vec2 nc = p / (cell * 4.0);
	vec2 w1 = texture(noise, nc + vec2(t * 0.020, t * 0.013)).gb;
	vec2 w2 = texture(noise, nc * 1.7 + vec2(-t * 0.016, t * 0.022)).rg;
	vec2 wob = (w1 + w2 - vec2(1.0)) * cell * 0.24;
	vec2 q = (p + wob - mask_origin) / mask_size;
	vec2 d1 = vec2(0.30 * cell) / mask_size;
	vec2 d2 = vec2(0.22 * cell) / mask_size;
	float c = fld(q);
	float r = fld(q + vec2(d1.x, 0.0));
	float l = fld(q - vec2(d1.x, 0.0));
	float dn = fld(q + vec2(0.0, d1.y));
	float up = fld(q - vec2(0.0, d1.y));
	float dg = fld(q + d2) + fld(q - d2) + fld(q + vec2(d2.x, -d2.y)) + fld(q + vec2(-d2.x, d2.y));
	float f = c * 0.2 + (r + l + dn + up) * 0.12 + dg * 0.08;
	float fine = texture(noise, p / (cell * 0.9) + vec2(t * 0.05, -t * 0.03)).r;
	float a = smoothstep(0.30, 0.66, f + (fine - 0.5) * 0.22);
	// nur dort, wo gespielt wird (nicht über der Wand)
	a *= smoothstep(0.35, 0.65, texture(mask, (p - mask_origin) / mask_size).g);

	// Schlieren: ziehen nach innen, also zu wachsendem f
	vec2 g = vec2(r - l, dn - up);
	float gl = length(g);
	vec2 inward = normalize(mix(vec2(0.0, 1.0), g / max(gl, 0.0001), smoothstep(0.02, 0.10, gl)));
	vec2 perp = vec2(-inward.y, inward.x);
	float along = dot(p, inward);
	float across = dot(p, perp);
	vec2 su = vec2(across / (cell * 0.55), (along - t * cell * 0.28) / (cell * 2.4));
	float s = texture(noise, su).g * 0.6 + texture(noise, su * 2.3 + vec2(0.37)).r * 0.4;
	float depth = smoothstep(0.55, 0.95, f);
	vec3 col = mix(rim_col.rgb, base_col.rgb, depth);
	float streak = smoothstep(0.48, 0.76, s) * 0.85 * (1.0 - depth * 0.55);
	col = mix(col, streak_col.rgb, streak);
	// tiefe, ruhige Mitte etwas dunkler
	col *= 1.0 - 0.18 * smoothstep(0.85, 1.0, f);

	if (dissolve_r >= 0.0) {
		float dist = length(p - dissolve_c);
		a *= smoothstep(dissolve_r - cell * 0.7, dissolve_r, dist);
	}
	COLOR = vec4(col, a * fade);
}
