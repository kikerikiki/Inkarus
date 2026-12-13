shader_type canvas_item;

// Skin Frosch (Lauf S1, Gerüst): erster Stand, nur die drei Töne. Rezept: Töne #1e3e2e / #4c8462, alles über der Halslinie ausgeblendet (Hals je Bild aus der Tabelle, SkinFx.own_material).
// Gehört dem Strang 2; Gemeinsames steht in skin_base.gdshaderinc.
#include "res://shaders/skins/skin_base.gdshaderinc"

void vertex() {
	sk_mod = COLOR;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	vec3 rgb = sk_tones(c, vec3(0.118, 0.243, 0.180), vec3(0.298, 0.518, 0.384), vec3(0.88, 0.95, 0.90));
	COLOR = sk_out_fill(TEXTURE, c, rgb);
}
