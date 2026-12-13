shader_type canvas_item;

// Skin Brief (Lauf S1, Strang 3). Papier #f4ecd8, zum Rand hin #d6c4a0, brief_schrift
// über dem Körper, Umriss #5c4834, Auge #1a1828. brief_marke (Briefmarke mit Kranich,
// Stempel, Siegel) liegt auf der Brust: Der Anker je Bild kommt von brief_fx.gd
// (`marke_pos`: x, y im 96er-Bild, Drehung). Weil die Marke hier im Körper gezeichnet
// wird, bleibt sie innerhalb des Umrisses und spiegelt mit Inky (siehe brief_fx.gd).
// Gehört dem Strang 3; Gemeinsames: skin_base.gdshaderinc.
#include "res://shaders/skins/skin_base.gdshaderinc"

uniform sampler2D brief_schrift : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D brief_marke : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D papier_korn : source_color, filter_linear_mipmap, repeat_enable;

// Auge im 96er-Bild: x, y, Radius (Stand als Vorgabe, z.B. großer Inky im Titelbild).
uniform vec3 eye = vec3(44.5, 38.0, 3.2);
// Brustanker: x, y, Drehung (Bogenmaß), w = 1 wenn gemessen. Vorgabe: Stand.
uniform vec4 marke_pos = vec4(45.7, 47.5, 0.0, 1.0);

const float SCHRIFT_TILE = 84.0;
const float MARKE_SCALE = 0.22;           // Pixel des 96er-Bilds je Pixel der Marken-Grafik
const vec2 MARKE_PIVOT = vec2(70.0, 45.0); // Punkt der Grafik auf dem Anker: zwischen Briefmarke (oben rechts) und Siegel (unten links)
const vec2 MARKE_SIZE = vec2(140.0, 150.0);

void vertex() {
	sk_mod = COLOR;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	// Papier: mitte hell, zum Rand dunkler (Abstand zum Rand, bis 4 px).
	float ed = sk_edge_dist(TEXTURE, c, 4.0) / 4.0;
	vec3 paper = mix(vec3(0.839, 0.769, 0.627), vec3(0.957, 0.925, 0.847), smoothstep(0.0, 1.0, ed));
	float korn = texture(papier_korn, c.fp / 64.0).r;
	paper *= 0.95 + 0.08 * korn;
	// Schrift über dem Körper.
	vec4 s = texture(brief_schrift, c.fp / SCHRIFT_TILE);
	vec3 body = mix(paper, s.rgb, s.a * 0.9);
	// Lichter (Braue, Schulterglanz) und Glanz: Schatten des Papiers.
	vec3 shade = vec3(0.431, 0.361, 0.290);
	vec3 rgb = sk_tones(c, body, mix(body, shade, 0.10), mix(body, shade, 0.55));
	// Auge: nur die hellen Pixel um die gemessene Lage.
	float de = length(c.px - eye.xy);
	float is_eye = c.w.z * (1.0 - smoothstep(eye.z + 0.7, eye.z + 1.5, de));
	rgb = mix(rgb, vec3(0.102, 0.094, 0.157), is_eye);
	// Briefmarke: Punkt im Körper -> Punkt der Grafik (gedreht um den Anker).
	vec2 d = c.px - marke_pos.xy;
	float cs = cos(marke_pos.z);
	float sn = sin(marke_pos.z);
	vec2 q = vec2(cs * d.x + sn * d.y, -sn * d.x + cs * d.y) / MARKE_SCALE + MARKE_PIVOT;
	vec2 muv = q / MARKE_SIZE;
	vec4 m = texture(brief_marke, muv);
	float inside = step(0.0, muv.x) * step(muv.x, 1.0) * step(0.0, muv.y) * step(muv.y, 1.0);
	float ma = m.a * inside * marke_pos.w * (1.0 - is_eye);
	rgb = mix(rgb, m.rgb, ma);
	float line = sk_outline(TEXTURE, c, 1.0, vec2(0.0));
	COLOR = sk_out(TEXTURE, c, rgb, c.a, vec3(0.361, 0.282, 0.204), line, 1.0);
}
