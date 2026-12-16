shader_type canvas_item;

// Skin Regen (Lauf S1, Strang 2). Töne #2c3e64 / #6880aa / #e2eaf6.
// Die Schultern sind etwas heller (Band um die Mitte der Figur), der Rand ist leicht
// ausgewaschen (heller, weniger gesättigt, ein Pixel breit auch durchscheinend), so als
// liefe das Wasser an der Kante ab. Wolke, Pfütze und Tropfen: scripts/ui/skins/regen_fx.gd.
// Gehört dem Strang 2; Gemeinsames steht in skin_base.gdshaderinc.
#include "res://shaders/skins/skin_base.gdshaderinc"

uniform vec3 schulter_rgb : source_color = vec3(0.62, 0.72, 0.88);
uniform float schulter_stark = 0.12;
uniform vec3 wasch_rgb : source_color = vec3(0.56, 0.66, 0.82);
uniform float wasch_stark = 0.42;

void vertex() {
	sk_mod = COLOR;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	vec3 rgb = sk_tones(c, vec3(0.173, 0.243, 0.392), vec3(0.408, 0.502, 0.667), vec3(0.886, 0.918, 0.965));
	// Schultern: Band zwischen 36 und 64 % der Figurhöhe (Kragen und Umhang oben)
	float band = smoothstep(0.22, 0.46, c.fig.y) * (1.0 - smoothstep(0.54, 0.80, c.fig.y));
	rgb = mix(rgb, schulter_rgb, band * schulter_stark * (1.0 - c.w.z));
	// Rand ausgewaschen
	float ed = sk_edge_dist(TEXTURE, c, 3.0);
	float wash = 1.0 - smoothstep(0.0, 2.6, ed);
	rgb = mix(rgb, wasch_rgb, wash * wasch_stark * (1.0 - c.w.z));
	float body_a = c.a * mix(1.0, 0.90, wash);
	if (echo > 0.5) {
		// Echo (N3): wolkig. Helle Wolkenballen im Körper, ein weicher, ausgewaschener Rand, teils durchscheinend.
		float puff = smoothstep(0.30, 0.72, sk_noise(c.fp * 0.22 + vec2(5.0, 2.0)));
		rgb = mix(rgb, vec3(0.80, 0.86, 0.94), (0.08 + 0.27 * puff));
		rgb = mix(rgb, wasch_rgb, wash * 0.35);
		body_a *= mix(0.80, 1.0, puff) * mix(1.0, 0.8, wash);
	}
	COLOR = sk_out(TEXTURE, c, rgb, body_a, vec3(0.0), 0.0, 0.0);
}
