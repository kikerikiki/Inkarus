shader_type canvas_item;

// Schein des Skins Morgenlicht (Lauf S1, Strang 3): weiches Leuchten #ffd6a0 (0,4) um den
// Körper, auf einer Kopie von Inkys Bild hinter ihm (morgenlicht_fx.gd). Gezeichnet wird
// nur außerhalb des Körpers; der Schein läuft zur Bildgrenze hin auf 0 aus, damit er dort
// nie hart abschneidet.
#include "res://shaders/skins/skin_base.gdshaderinc"

const float GLOW_ALPHA = 0.4;
// Zwei Ringe mit je acht Proben (16 Lesezugriffe je freiem Pixel; vorher 64) bei 3 und 7,5 px:
// der innere Ring gibt den nahen Rand, der äußere das Auslaufen. Körperpixel selbst werden
// nicht abgetastet.
const float R1 = 3.0;
const float R2 = 7.5;

void vertex() {
	sk_mod = COLOR;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	float g = 0.0;
	if (c.tex.a < 0.9) {
		float c1 = 0.0;
		float c2 = 0.0;
		for (int i = 0; i < 8; i++) {
			c1 += sk_a(TEXTURE, c, SK_DIR[i] * R1);
			c2 += sk_a(TEXTURE, c, SK_DIR[i] * R2);
		}
		g = clamp((c1 * 0.075 + c2 * 0.05) * 3.4, 0.0, 1.0) * 1.0;
		g = g * g * (3.0 - 2.0 * g);
	}
	// Auslaufen zur Bildgrenze (6 px).
	float bd = min(min(c.px.x, 96.0 - c.px.x), min(c.px.y, 96.0 - c.px.y));
	g *= smoothstep(0.0, 6.0, bd);
	// Unter dem Körper selbst nichts (er deckt ohnehin); am Rand leicht überlappen.
	g *= 1.0 - smoothstep(0.4, 0.9, c.tex.a);
	COLOR = vec4(1.0, 0.839, 0.627, g * GLOW_ALPHA * c.md.a);
}
