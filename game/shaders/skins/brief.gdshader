shader_type canvas_item;

// Skin Brief (Lauf S1, Gerüst): erster Stand, nur die drei Töne. Rezept: Papier #f4ecd8, zum Rand #d6c4a0, Schrift darüber, Umriss #5c4834, Auge #1a1828.
// Gehört dem Strang 3; Gemeinsames steht in skin_base.gdshaderinc.
#include "res://shaders/skins/skin_base.gdshaderinc"

// Muster: Der Name der Uniform ist der Dateiname; Skins bindet sie selbst aus
// textures/player/skins/<id>/ oder .../gemeinsam/. Kacheln über repeat_enable,
// gelesen mit c.fp / Kachelgröße (Inky-lokal).
uniform sampler2D brief_schrift : source_color, filter_linear_mipmap, repeat_enable;

void vertex() {
	sk_mod = COLOR;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	vec3 paper = vec3(0.957, 0.925, 0.847);
	vec3 rgb = sk_tones(c, paper, paper, vec3(0.102, 0.094, 0.157));
	float line = sk_outline(TEXTURE, c, 1.0, vec2(0.0));
	COLOR = sk_out(TEXTURE, c, rgb, c.a, vec3(0.361, 0.282, 0.204), line, 0.0);
}
