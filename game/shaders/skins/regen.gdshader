shader_type canvas_item;

// Skin Regen (Lauf S1, Gerüst): erster Stand, nur die drei Töne. Rezept: Töne #2c3e64 / #6880aa / #e2eaf6, Schultern heller, Rand ausgewaschen.
// Gehört dem Strang 2; Gemeinsames steht in skin_base.gdshaderinc.
#include "res://shaders/skins/skin_base.gdshaderinc"

void vertex() {
	sk_mod = COLOR;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	vec3 rgb = sk_tones(c, vec3(0.173, 0.243, 0.392), vec3(0.408, 0.502, 0.667), vec3(0.886, 0.918, 0.965));
	COLOR = sk_out_fill(TEXTURE, c, rgb);
}
