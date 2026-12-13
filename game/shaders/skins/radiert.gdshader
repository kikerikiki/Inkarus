shader_type canvas_item;

// Skin Radiert (Lauf S1, Strang 1). Rezept: Töne #0c0c10 / #282830 / #dcdce0. Ab etwa der
// halben Breite, mit Welle, ist Inky wegradiert: Deckkraft runter auf 0 bis 0,25 nach
// radier_streifen, dort grau #96949c. Der Umriss bleibt dort als blasse Linie und
// bleibt auch bei Blässe voll sichtbar (keep = 1). Die Kante liegt in Figurkoordinaten:
// sie läuft mit Inky und spiegelt mit ihm.
#include "res://shaders/skins/skin_base.gdshaderinc"

uniform sampler2D radier_streifen : filter_linear_mipmap, repeat_enable;

// Kachelgröße der Streifen in Pixeln der Figur.
const float TILE = 44.0;
const vec3 GREY = vec3(0.588, 0.580, 0.612);
// Die blasse Linie: etwas dunkler als das Grau des Rezepts (#96949c), damit sie auf dem
// hellgrauen Hintergrund von Welt 4 noch trägt (Kontrast gut 2,8 statt 2).
const vec3 PALE_LINE = vec3(0.455, 0.447, 0.486);

void vertex() {
	sk_mod = COLOR;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	vec3 rgb = sk_tones(c, vec3(0.047, 0.047, 0.063), vec3(0.157, 0.157, 0.188), vec3(0.863, 0.863, 0.878));

	// Die Kante der Radierung: von oben links nach unten rechts geneigt, mit Welle.
	float xcut = 0.50 + 0.20 * c.fig.y + 0.04 * sin(c.fig.y * 7.0 + 1.0);
	float cut = smoothstep(-0.13, 0.13, c.fig.x - xcut);

	// Radiert: Deckkraft 0,07 bis 0,25 nach den Streifen (die Lücken zwischen den Streifen
	// bleiben ein Hauch Grau, sonst fehlt die Figur), grau.
	float streak = texture(radier_streifen, c.fp / TILE).r;
	// Deutlichere Streifen; Reste von Falten und Auge als graue Schlieren.
	float ghost = 0.12 * (c.w.y + c.w.z);
	float body = mix(1.0, clamp(mix(0.03, 0.25, streak) + ghost, 0.0, 0.35), cut);

	// Blasse Linie nur dort, wo radiert ist.
	float line = sk_outline(TEXTURE, c, 1.2, vec2(0.0)) * cut * 0.9;
	COLOR = sk_out(TEXTURE, c, mix(rgb, GREY, cut), c.a * body, PALE_LINE, line, 1.0);
}
