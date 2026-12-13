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
// Briefmarke (brief_marke, 140 x 150): Teil A = Marke mit Stempelkreis und Wellen (Mitte der
// Marke bei 83/36), Teil B = Siegel (Mitte 29,5/119,5). Maße und Lage nach der Vorschau:
// Marke ein Fünftel der Figurbreite (12 px), Siegel 9 px groß, 16,7 px links und 15,5 px unter der Marke.
const float MARKE_SCALE = 0.236;           // Pixel des 96er-Bilds je Pixel der Grafik (Marke)
const float SIEGEL_SCALE = 0.29;           // dasselbe fürs Siegel
const vec2 MARKE_PIVOT = vec2(83.0, 36.0);
const vec2 SIEGEL_PIVOT = vec2(29.5, 119.5);
const vec2 SIEGEL_OFFSET = vec2(-16.7, 15.5);   // Siegel relativ zur Marke, im Körper des Stands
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
	// Bei kleiner Figur (viele Texturpixel je Bildschirmpixel) geht die Schrift in ihren Mittelwert
	// über: kein Moiré beim Laufen. fw = Figurpixel je Bildschirmpixel.
	vec2 suv = c.fp / SCHRIFT_TILE;
	float fw = max(length(dFdx(c.fp)), length(dFdy(c.fp)));
	float detail = 1.0 - smoothstep(0.55, 1.1, fw);
	vec4 s = mix(textureLod(brief_schrift, suv, 8.0), texture(brief_schrift, suv), detail);
	vec3 ink = mix(s.rgb, vec3(0.38, 0.42, 0.58), 0.5);
	vec3 body = mix(paper, ink, s.a * 0.62);
	// Lichter (Braue, Schulterglanz) und Glanz: Schatten des Papiers.
	vec3 shade = vec3(0.431, 0.361, 0.290);
	vec3 rgb = sk_tones(c, body, mix(body, shade, 0.10), mix(body, shade, 0.55));
	// Auge: nur die hellen Pixel um die gemessene Lage.
	float de = length(c.px - eye.xy);
	float is_eye = c.w.z * (1.0 - smoothstep(eye.z + 0.7, eye.z + 1.5, de));
	rgb = mix(rgb, vec3(0.102, 0.094, 0.157), is_eye);
	// Briefmarke und Siegel: Punkt im Körper -> Punkt der Grafik (gedreht um den Anker der Marke).
	vec2 d = c.px - marke_pos.xy;
	float cs = cos(marke_pos.z);
	float sn = sin(marke_pos.z);
	vec2 dA = vec2(cs * d.x + sn * d.y, -sn * d.x + cs * d.y);
	vec2 qA = dA / MARKE_SCALE + MARKE_PIVOT;
	vec2 qB = (dA - SIEGEL_OFFSET) / SIEGEL_SCALE + SIEGEL_PIVOT;
	vec4 mA = texture(brief_marke, qA / MARKE_SIZE);
	vec4 mB = texture(brief_marke, qB / MARKE_SIZE);
	float inA = step(36.0, qA.x) * step(qA.x, 140.0) * step(0.0, qA.y) * step(qA.y, 80.0);
	float inB = step(10.0, qB.x) * step(qB.x, 50.0) * step(100.0, qB.y) * step(qB.y, 140.0);
	float ow = marke_pos.w * (1.0 - is_eye);
	rgb = mix(rgb, mA.rgb, mA.a * inA * ow);
	rgb = mix(rgb, mB.rgb, mB.a * inB * ow);
	float line = sk_outline(TEXTURE, c, 1.0, vec2(0.0));
	COLOR = sk_out(TEXTURE, c, rgb, c.a, vec3(0.361, 0.282, 0.204), line, 1.0);
}
