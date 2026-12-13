shader_type canvas_item;

// Skin Tusche (Lauf S1, Gerüst): erster Stand, nur die drei Töne. Rezept: Töne #0e0c12 / #403e48 / #96949c, Bahnen und Borsten, Spritzer am Rand.
// Gehört dem Strang 3; Gemeinsames steht in skin_base.gdshaderinc.
#include "res://shaders/skins/skin_base.gdshaderinc"

// Muster: Der Name der Uniform ist der Dateiname; Skins bindet sie selbst aus
// textures/player/skins/<id>/ oder .../gemeinsam/. Kacheln über repeat_enable,
// gelesen mit c.fp / Kachelgröße (Inky-lokal).
uniform sampler2D tusche_bahnen : filter_linear_mipmap, repeat_enable;
uniform sampler2D tusche_borsten : filter_linear_mipmap, repeat_enable;

void vertex() {
	sk_mod = COLOR;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	vec3 rgb = sk_tones(c, vec3(0.055, 0.047, 0.071), vec3(0.251, 0.243, 0.282), vec3(0.588, 0.580, 0.612));
	COLOR = sk_out_fill(TEXTURE, c, rgb);
}
