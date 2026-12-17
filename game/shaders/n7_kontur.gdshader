shader_type canvas_item;

// Lauf N7 E: dunkle Kontur um alte Elemente (Schalter in N7Stil.KONTUR). Breite in Textur-Pixeln.
uniform vec4 kontur_farbe : source_color = vec4(0.1, 0.1, 0.1, 1.0);
uniform float breite = 2.1;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE * breite;
	float a = 0.0;
	for (int i = 0; i < 8; i++) {
		float ang = float(i) * 0.785398;
		a = max(a, texture(TEXTURE, UV + vec2(cos(ang), sin(ang)) * px).a);
	}
	vec4 k = vec4(kontur_farbe.rgb, kontur_farbe.a * a);
	COLOR = mix(k, c, c.a);
}
