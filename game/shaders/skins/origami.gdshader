shader_type canvas_item;

// Skin Origami (Lauf S1, Strang 3; Farben seit Lauf N12 die von Welt 3, siehe fragment). Papier bis #f6f0fa nach origami_flaechen
// (Facetten), origami_falz als helle Linie (Weiß, 0,6), origami_punkte in #a896c4 (0,5),
// Umriss #1e4050 (N12), Auge #1e4050. Gehört dem Strang 3; Gemeinsames: skin_base.gdshaderinc.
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
	// Lauf N12 (A5): die Farben von Welt 3. Papier #f6f0fa, Schatten #a082b8, Linien #1e4050, Akzent #38747e.
	vec3 hi = vec3(0.965, 0.941, 0.980);
	vec3 lo = mix(hi, vec3(0.627, 0.510, 0.722), 0.24);
	// Facetten: der Grauwert der Textur wählt zwischen den beiden Papierfarben.
	float facet = texture(origami_flaechen, c.fp / FACET_TILE).r;
	vec3 paper = mix(lo, hi, smoothstep(0.12, 0.92, facet));
	// Glanz und Falten des Körpers: ein Hauch dunkler, Lichter (Braue, Schulter): Schatten des Papiers.
	vec3 shade = vec3(0.627, 0.510, 0.722);
	vec3 rgb = sk_tones(c, paper, mix(paper, shade, 0.12), mix(paper, shade, 0.8));
	// Auge: nur die hellen Pixel um die gemessene Lage.
	float de = length(c.px - eye.xy);
	float is_eye = c.w.z * (1.0 - smoothstep(eye.z + 0.7, eye.z + 1.5, de));
	rgb = mix(rgb, vec3(0.118, 0.251, 0.314), is_eye);
	// Falz (weiße Linie, 0,6) und Punkte (#a896c4, 0,5) nur auf dem Papier, nicht auf dem Auge.
	float falz = texture(origami_falz, c.fp / FACET_TILE).r;
	float dots = texture(origami_punkte, c.fp / DOT_TILE).r;
	float on_paper = 1.0 - is_eye;
	rgb = mix(rgb, vec3(1.0), falz * 0.6 * on_paper);
	rgb = mix(rgb, vec3(0.220, 0.455, 0.494), dots * 0.5 * on_paper);
	float line = sk_outline(TEXTURE, c, 1.0, vec2(0.0));
	COLOR = sk_out(TEXTURE, c, rgb, c.a, vec3(0.118, 0.251, 0.314), line, 1.0);
}
