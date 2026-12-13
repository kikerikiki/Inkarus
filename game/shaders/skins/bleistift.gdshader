shader_type canvas_item;

// Skin Bleistift (Lauf S1, Gerüst): erster Stand, nur die drei Töne. Rezept: Körper durchsichtig, Umriss doppelt #46444c, Schraffur; der Umriss bleibt trotz Blässe voll (keep = 1).
// Gehört dem Strang 1; Gemeinsames steht in skin_base.gdshaderinc.
#include "res://shaders/skins/skin_base.gdshaderinc"

// Muster: Der Name der Uniform ist der Dateiname; Skins bindet sie selbst aus
// textures/player/skins/<id>/ oder .../gemeinsam/. Kacheln über repeat_enable,
// gelesen mit c.fp / Kachelgröße (Inky-lokal).
uniform sampler2D schraffur_eng : filter_linear_mipmap, repeat_enable;
uniform sampler2D schraffur_kreuz : filter_linear_mipmap, repeat_enable;

void vertex() {
	sk_mod = COLOR;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	float line = max(sk_outline(TEXTURE, c, 1.0, vec2(0.0)), 0.5 * sk_outline(TEXTURE, c, 1.0, vec2(2.0, 1.0)));
	vec3 rgb = sk_tones(c, vec3(0.275, 0.267, 0.298), vec3(0.275, 0.267, 0.298), vec3(0.275, 0.267, 0.298));
	COLOR = sk_out(TEXTURE, c, rgb, c.a * 0.25, vec3(0.275, 0.267, 0.298), line, 1.0);
}
