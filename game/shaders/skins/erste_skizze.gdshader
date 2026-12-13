shader_type canvas_item;

// Skin Erste Skizze (Lauf S1, Gerüst): erster Stand, nur die drei Töne. Rezept: Papier #faf8f2, Mitteltöne grau (0,35), Hilfslinien nur im Körper, Umriss #2c2a34, Auge #28283a (keep = 1).
// Gehört dem Strang 1; Gemeinsames steht in skin_base.gdshaderinc.
#include "res://shaders/skins/skin_base.gdshaderinc"

// Muster: Der Name der Uniform ist der Dateiname; Skins bindet sie selbst aus
// textures/player/skins/<id>/ oder .../gemeinsam/. Kacheln über repeat_enable,
// gelesen mit c.fp / Kachelgröße (Inky-lokal).
uniform sampler2D skizze_hilfslinien : filter_linear_mipmap, repeat_enable;
uniform sampler2D papier_korn : filter_linear_mipmap, repeat_enable;

void vertex() {
	sk_mod = COLOR;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	vec3 paper = vec3(0.980, 0.973, 0.949);
	vec3 rgb = sk_tones(c, paper, mix(paper, vec3(0.5), 0.35), vec3(0.157, 0.157, 0.227));
	float line = sk_outline(TEXTURE, c, 1.0, vec2(0.0));
	COLOR = sk_out(TEXTURE, c, rgb, c.a, vec3(0.173, 0.165, 0.204), line, 1.0);
}
