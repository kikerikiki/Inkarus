shader_type canvas_item;

// Skin Morgenlicht (Lauf S1, Gerüst): erster Stand, nur die drei Töne. Rezept: Körperfarbe aus morgen_verlauf (oben Kapuzenspitze, unten Füße), Umriss #121018, Auge #fffaec, Schein #ffd6a0.
// Gehört dem Strang 3; Gemeinsames steht in skin_base.gdshaderinc.
#include "res://shaders/skins/skin_base.gdshaderinc"

// Muster: Der Name der Uniform ist der Dateiname; Skins bindet sie selbst aus
// textures/player/skins/<id>/ oder .../gemeinsam/. Kacheln über repeat_enable,
// gelesen mit c.fp / Kachelgröße (Inky-lokal).
uniform sampler2D morgen_verlauf : source_color, filter_linear_mipmap, repeat_enable;

void vertex() {
	sk_mod = COLOR;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	vec3 sky = mix(vec3(0.36, 0.38, 0.62), vec3(1.0, 0.84, 0.62), c.fig.y);
	vec3 rgb = sk_tones(c, sky, sky, vec3(1.0, 0.980, 0.925));
	float line = sk_outline(TEXTURE, c, 1.0, vec2(0.0));
	COLOR = sk_out(TEXTURE, c, rgb, c.a, vec3(0.071, 0.063, 0.094), line, 0.0);
}
