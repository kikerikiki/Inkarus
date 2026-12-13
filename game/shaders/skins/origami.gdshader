shader_type canvas_item;

// Skin Origami (Lauf S1, Gerüst): erster Stand, nur die drei Töne. Rezept: Papier #d8cee8 bis #f6f2fa, Falten, Punkte, Umriss #463a60, Auge #28203c.
// Gehört dem Strang 3; Gemeinsames steht in skin_base.gdshaderinc.
#include "res://shaders/skins/skin_base.gdshaderinc"

// Muster: Der Name der Uniform ist der Dateiname; Skins bindet sie selbst aus
// textures/player/skins/<id>/ oder .../gemeinsam/. Kacheln über repeat_enable,
// gelesen mit c.fp / Kachelgröße (Inky-lokal).
uniform sampler2D origami_flaechen : filter_linear_mipmap, repeat_enable;
uniform sampler2D origami_falz : filter_linear_mipmap, repeat_enable;
uniform sampler2D origami_punkte : filter_linear_mipmap, repeat_enable;

void vertex() {
	sk_mod = COLOR;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	vec3 paper = mix(vec3(0.847, 0.808, 0.910), vec3(0.965, 0.949, 0.980), c.fig.y);
	vec3 rgb = sk_tones(c, paper, paper, vec3(0.157, 0.125, 0.235));
	float line = sk_outline(TEXTURE, c, 1.0, vec2(0.0));
	COLOR = sk_out(TEXTURE, c, rgb, c.a, vec3(0.275, 0.227, 0.376), line, 0.0);
}
