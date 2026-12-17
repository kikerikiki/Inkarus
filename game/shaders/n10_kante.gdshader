shader_type canvas_item;

// Lauf N10 R: Kante in `ui_tinte` um ein Elementbild (Weichpapier in Welt 4). Das Bild bleibt unverändert; die Kante
// entsteht aus seiner Maske, erweitert um `breite` Bildpunkte (Alpha-Dilatation, 16 Richtungen auf zwei Ringen), und liegt
// unter dem Bild. Anders als `n7_kontur` zählt die erweiterte Maske hart (Schwelle statt Alpha-Gewicht), damit der weiche
// Rand der verlustbehaftet gespeicherten Bilder die Kante nicht ausdünnt.
uniform vec4 kante_farbe : source_color = vec4(0.06, 0.05, 0.11, 1.0);
uniform float breite = 2.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;
	float a = 0.0;
	for (int i = 0; i < 16; i++) {
		float ang = float(i) * 0.392699;
		vec2 d = vec2(cos(ang), sin(ang));
		a = max(a, texture(TEXTURE, UV + d * px * breite).a);
		a = max(a, texture(TEXTURE, UV + d * px * breite * 0.5).a);
	}
	float e = smoothstep(0.02, 0.3, a) * kante_farbe.a;
	float oa = c.a + e * (1.0 - c.a);
	vec3 rgb = oa > 0.0 ? (c.rgb * c.a + kante_farbe.rgb * e * (1.0 - c.a)) / oa : c.rgb;
	COLOR = vec4(rgb, oa);
}
