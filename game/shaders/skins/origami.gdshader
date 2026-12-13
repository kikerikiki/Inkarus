shader_type canvas_item;

// Skin Origami (Lauf S1, Strang 3). Papier #d8cee8 bis #f6f2fa nach origami_flaechen
// (Facetten), origami_falz als helle Linie (Weiß, 0,6), origami_punkte in #a896c4 (0,5),
// Umriss #463a60, Auge #28203c. Gehört dem Strang 3; Gemeinsames: skin_base.gdshaderinc.
// Muster in Figurkoordinaten (c.fp / Kachel): Sie laufen mit Inky und flimmern nicht.
// Das Auge ist hell wie die Lichter; die Lage des Auges je Bild setzt origami_fx.gd (`eye`).
#include "res://shaders/skins/skin_base.gdshaderinc"

uniform sampler2D origami_flaechen : filter_linear_mipmap, repeat_enable;
uniform sampler2D origami_falz : filter_linear_mipmap, repeat_enable;
uniform sampler2D origami_punkte : filter_linear_mipmap, repeat_enable;

// Auge im 96er-Bild: x, y, Radius (Stand als Vorgabe, z.B. großer Inky im Titelbild).
uniform vec3 eye = vec3(44.5, 38.0, 3.2);

const float FACET_TILE = 60.0;
const float DOT_TILE = 96.0;

void vertex() {
	sk_mod = COLOR;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	vec3 lo = vec3(0.847, 0.808, 0.910);
	vec3 hi = vec3(0.965, 0.949, 0.980);
	// Facetten: der Grauwert der Textur wählt zwischen den beiden Papierfarben.
	float facet = texture(origami_flaechen, c.fp / FACET_TILE).r;
	vec3 paper = mix(lo, hi, smoothstep(0.12, 0.92, facet));
	// Glanz und Falten des Körpers: ein Hauch dunkler, Lichter (Braue, Schulter): Schatten des Papiers.
	vec3 shade = vec3(0.486, 0.455, 0.565);
	vec3 rgb = sk_tones(c, paper, mix(paper, shade, 0.12), mix(paper, shade, 0.8));
	// Auge: nur die hellen Pixel um die gemessene Lage.
	float de = length(c.px - eye.xy);
	float is_eye = c.w.z * (1.0 - smoothstep(eye.z + 0.7, eye.z + 1.5, de));
	rgb = mix(rgb, vec3(0.157, 0.125, 0.235), is_eye);
	// Falz (weiße Linie, 0,6) und Punkte (#a896c4, 0,5) nur auf dem Papier, nicht auf dem Auge.
	float falz = texture(origami_falz, c.fp / FACET_TILE).r;
	float dots = texture(origami_punkte, c.fp / DOT_TILE).r;
	float on_paper = 1.0 - is_eye;
	rgb = mix(rgb, vec3(1.0), falz * 0.6 * on_paper);
	rgb = mix(rgb, vec3(0.659, 0.588, 0.769), dots * 0.5 * on_paper);
	float line = sk_outline(TEXTURE, c, 1.0, vec2(0.0));
	COLOR = sk_out(TEXTURE, c, rgb, c.a, vec3(0.275, 0.227, 0.376), line, 1.0);
}
