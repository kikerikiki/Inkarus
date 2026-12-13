shader_type canvas_item;

// Skin Frosch (Lauf S1, Strang 2). Körper #1e3e2e / #4c8462. Inkys Kopf ist weg: Alles
// über der Halslinie wird ausgeblendet; den Kopf zeichnet scripts/ui/skins/frosch_fx.gd
// (frosch_kopf). Die Halslinie je Bild kommt aus data/frosch_hals.json (Werkzeug
// tools/dev/make_frosch_hals.py); der Effekt setzt die Uniforms über own_material().
// Gehört dem Strang 2; Gemeinsames steht in skin_base.gdshaderinc.
#include "res://shaders/skins/skin_base.gdshaderinc"

// Halspunkt im 96er-Bild (Texturkoordinaten, Blick nach rechts; Spiegelung steckt im Sprite)
uniform vec2 hals_p = vec2(40.0, 58.0);
// Richtung zum Kopf (Einheitsvektor), senkrecht zur Halslinie
uniform vec2 hals_n = vec2(0.0, -1.0);
// wie weit die Linie links/rechts vom Halspunkt gilt (Pixel entlang der Linie)
uniform vec2 hals_t = vec2(-60.0, 60.0);
uniform vec2 hals_k = vec2(0.0, 0.0);
// 1 = Kopf ausblenden, 0 = Körper ganz (Menü ohne Effekt, Bilder ohne Kopf)
uniform float hals_an = 1.0;

void vertex() {
	sk_mod = COLOR;
}

// 1 oberhalb der Halslinie (im Gültigkeitsbereich), 0 darunter; ein halbes Pixel weich
float frosch_cut(vec2 px) {
	vec2 d = px - hals_p;
	float above = dot(d, hals_n);
	float t = dot(d, vec2(-hals_n.y, hals_n.x));
	// Links von hals_t.x und rechts von hals_t.y: Steigung k >= 0 laesst den Schnitt dort mit
	// dieser Steigung unter die Linie abfallen (0 = flach weiter, es bleibt keine Kapuze stehen),
	// k < 0 = Wand (dahinter bleibt alles stehen: Geschossflaeche beim Wurf, nur dort)
	float lim = 0.0;
	float on = 1.0;
	if (t < hals_t.x) {
		on = hals_k.x < 0.0 ? 0.0 : 1.0;
		lim = -(hals_t.x - t) * max(hals_k.x, 0.0);
	}
	if (t > hals_t.y) {
		on = hals_k.y < 0.0 ? 0.0 : 1.0;
		lim = -(t - hals_t.y) * max(hals_k.y, 0.0);
	}
	return smoothstep(lim - 0.3, lim + 0.3, above) * on * hals_an;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	c.a *= 1.0 - frosch_cut(c.px);
	vec3 rgb = sk_tones(c, vec3(0.118, 0.243, 0.180), vec3(0.298, 0.518, 0.384), vec3(0.612, 0.769, 0.667));
	COLOR = sk_out_fill(TEXTURE, c, rgb);
}
