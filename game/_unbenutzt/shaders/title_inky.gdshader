shader_type canvas_item;

// Inky auf dem Titelscreen: Skin-Farbe wie shaders/ink_tint.gdshader, dazu
// ein schmaler Rand in Papierfarbe, damit er sich von der dunklen Welt abhebt.
// Die Figur ist hier stark vergrößert; die Kante wird deshalb nachgeschärft.

uniform vec4 ink : source_color = vec4(0.10, 0.09, 0.08, 1.0);
uniform vec4 rim : source_color = vec4(0.957, 0.933, 0.867, 1.0);
// 0 = Grafik unverändert (Stil-Skins sind schon eingefärbt).
uniform float tint = 1.0;
uniform float rim_px = 0.85;   // Randbreite in Texeln der Figur

varying vec4 vertex_color;

void vertex() {
	vertex_color = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 tinted = mix(tex.rgb, mix(ink.rgb, vec3(1.0), lum), tint);
	vec2 lo = REGION_RECT.xy + TEXTURE_PIXEL_SIZE * 0.5;
	vec2 hi = REGION_RECT.xy + REGION_RECT.zw - TEXTURE_PIXEL_SIZE * 0.5;
	float around = 0.0;
	for (int i = 0; i < 8; i++) {
		float ang = float(i) * 0.7853982;
		vec2 q = UV + vec2(cos(ang), sin(ang)) * rim_px * TEXTURE_PIXEL_SIZE;
		around = max(around, texture(TEXTURE, clamp(q, lo, hi)).a);
	}
	float inside = smoothstep(0.30, 0.70, tex.a);
	float outline = smoothstep(0.30, 0.55, around);
	if (tint < 0.5 && tex.a < 0.7) {
		// Stil-Skins haben Löcher (Stempel): mit Papier füllen, sonst scheint
		// die dunkle Welt durch. Loch = nach allen Seiten von Figur umgeben.
		float enclosed = 1.0;
		for (int i = 0; i < 8; i++) {
			float ang = float(i) * 0.7853982;
			vec2 d = vec2(cos(ang), sin(ang)) * TEXTURE_PIXEL_SIZE;
			float side = 0.0;
			for (int r = 1; r <= 6; r++) {
				side = max(side, texture(TEXTURE, clamp(UV + d * 1.5 * float(r), lo, hi)).a);
			}
			enclosed = min(enclosed, side);
		}
		outline = max(outline, smoothstep(0.30, 0.55, enclosed));
	}
	COLOR = vec4(mix(rim.rgb, tinted, inside), max(inside, outline)) * vertex_color;
}
