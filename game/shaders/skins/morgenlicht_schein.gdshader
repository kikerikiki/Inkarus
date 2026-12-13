shader_type canvas_item;

// Schein des Skins Morgenlicht (Lauf S1, Strang 3): weiches Leuchten #ffd6a0 (0,4) um den
// Körper, auf einer Kopie von Inkys Bild hinter ihm (morgenlicht_fx.gd). Gezeichnet wird
// nur außerhalb des Körpers; der Schein läuft zur Bildgrenze hin auf 0 aus, damit er dort
// nie hart abschneidet.
#include "res://shaders/skins/skin_base.gdshaderinc"

const float GLOW_ALPHA = 0.4;
// Radien (px im 96er-Bild) und Gewichte der Abtastung um das Pixel.
const float R[6] = float[6](1.5, 3.0, 4.5, 6.0, 8.0, 10.0);
const float W[6] = float[6](1.0, 0.9, 0.75, 0.55, 0.35, 0.18);

void vertex() {
	sk_mod = COLOR;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	float sum = 0.0;
	float wsum = 0.0;
	for (int r = 0; r < 6; r++) {
		float cov = 0.0;
		for (int i = 0; i < 8; i++) {
			cov += sk_a(TEXTURE, c, SK_DIR[i] * R[r]);
		}
		sum += W[r] * cov / 8.0;
		wsum += W[r];
	}
	float g = clamp(sum / wsum * 3.2, 0.0, 1.0);
	g = g * g * (3.0 - 2.0 * g);
	// Auslaufen zur Bildgrenze (6 px).
	float bd = min(min(c.px.x, 96.0 - c.px.x), min(c.px.y, 96.0 - c.px.y));
	g *= smoothstep(0.0, 6.0, bd);
	// Unter dem Körper selbst nichts (er deckt ohnehin); am Rand leicht überlappen.
	g *= 1.0 - smoothstep(0.4, 0.9, c.tex.a);
	COLOR = vec4(1.0, 0.839, 0.627, g * GLOW_ALPHA * c.md.a);
}
