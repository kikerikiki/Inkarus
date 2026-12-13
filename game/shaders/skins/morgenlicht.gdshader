shader_type canvas_item;

// Skin Morgenlicht (Lauf S1, Strang 3). Körperfarbe aus morgen_verlauf (oben Kapuzenspitze,
// unten Füße), Umriss #121018, Auge #fffaec. Der weiche Schein #ffd6a0 (0,4) um den Körper
// liegt NICHT hier: Er braucht Platz außerhalb des 96er-Bilds und die Regel "über Wänden
// halb durchsichtig" (reach); er steht in morgenlicht_schein.gdshader / morgenlicht_fx.gd.
// Gehört dem Strang 3; Gemeinsames: skin_base.gdshaderinc.
#include "res://shaders/skins/skin_base.gdshaderinc"

uniform sampler2D morgen_verlauf : source_color, filter_linear, repeat_disable;

void vertex() {
	sk_mod = COLOR;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	// Der Verlauf liegt über der ganzen Figur (x, y: 0..1 in der Figur), die Kanten bleiben stehen.
	vec3 sky = texture(morgen_verlauf, clamp(c.fig, vec2(0.0), vec2(1.0))).rgb;
	vec3 light = vec3(1.0, 0.980, 0.925);
	// Lichter (Braue, Schulterglanz) und Auge: das helle Morgenweiß, Glanz leicht aufgehellt.
	vec3 rgb = sk_tones(c, sky, mix(sky, light, 0.12), mix(sky, light, 0.92));
	float line = sk_outline(TEXTURE, c, 1.0, vec2(0.0));
	COLOR = sk_out(TEXTURE, c, rgb, c.a, vec3(0.071, 0.063, 0.094), line, 1.0);
}
