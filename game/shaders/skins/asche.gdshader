shader_type canvas_item;

// Skin Asche (Lauf S1, Gerüst): erster Stand, nur die drei Töne. Rezept: Töne #181618 / #403c3c / #ece4d6, Glut im Inneren (glut_hitze, glut_risse, Puls 1,5 Hz über sk_time).
// Gehört dem Strang 2; Gemeinsames steht in skin_base.gdshaderinc.
#include "res://shaders/skins/skin_base.gdshaderinc"

// Muster: Der Name der Uniform ist der Dateiname; Skins bindet sie selbst aus
// textures/player/skins/<id>/ oder .../gemeinsam/. Kacheln über repeat_enable,
// gelesen mit c.fp / Kachelgröße (Inky-lokal).
uniform sampler2D glut_hitze : filter_linear_mipmap, repeat_enable;
uniform sampler2D glut_risse : filter_linear_mipmap, repeat_enable;

void vertex() {
	sk_mod = COLOR;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	vec3 rgb = sk_tones(c, vec3(0.094, 0.086, 0.094), vec3(0.251, 0.235, 0.235), vec3(0.925, 0.894, 0.839));
	COLOR = sk_out_fill(TEXTURE, c, rgb);
}
