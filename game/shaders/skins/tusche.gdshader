shader_type canvas_item;

// Skin Tusche (Lauf S1, Strang 3). Töne #0e0c12 / #403e48 / #96949c (halb), senkrechte
// tusche_bahnen (helle Bahnen #403e48), tusche_borsten (Deckkraft 0,6) und ein paar
// Spritzer außerhalb des Randes. Gehört dem Strang 3; Gemeinsames: skin_base.gdshaderinc.
// Alles in Figurkoordinaten (c.fp): Bahnen, Borsten und Spritzer laufen mit Inky und
// flimmern nicht. Die Spritzer stehen fest in der Figur (Liste aus der Vorschau),
// keine Zeit im Shader; sie zeigen sich nur auf freien Pixeln nahe am Körper.
#include "res://shaders/skins/skin_base.gdshaderinc"

uniform sampler2D tusche_bahnen : filter_linear_mipmap, repeat_enable;
uniform sampler2D tusche_borsten : filter_linear_mipmap, repeat_enable;

const float BAHN_TILE = 90.0;
const float BORST_TILE = 52.0;

void vertex() {
	sk_mod = COLOR;
}

// Spritzer (Mitte x, y in Figurpixeln, Radius), aus der Vorschau der Regie abgelesen: links eine
// Gruppe größerer Kleckse, rechts einzelne. Sie stehen fest in der Figur, nicht am Umriss des
// jeweiligen Bildes: sonst gingen sie beim Laufen von Bild zu Bild an und aus (Flackern).
// Gezeichnet werden sie nur auf freien Pixeln, liegen also unter dem Körper.
const int SPLATS = 12;
const vec3 SPLAT[12] = vec3[12](
	vec3(-8.1, 33.8, 1.82),
	vec3(-7.2, 39.9, 1.82),
	vec3(-8.4, 36.5, 1.21),
	vec3(-4.5, 36.5, 0.76),
	vec3(1.3, 33.8, 0.61),
	vec3(2.8, 35.9, 0.76),
	vec3(7.4, 35.9, 0.91),
	vec3(5.8, 23.2, 1.52),
	vec3(11.3, 23.2, 0.61),
	vec3(52.2, 30.8, 0.91),
	vec3(51.6, 37.8, 1.52),
	vec3(62.5, 39.6, 0.91)
);

float splat_at(vec2 fp) {
	float best = 0.0;
	for (int i = 0; i < SPLATS; i++) {
		vec3 s = SPLAT[i];
		best = max(best, 1.0 - smoothstep(s.z - 0.35, s.z + 0.2, length(fp - s.xy)));
	}
	return best;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	vec3 ink = vec3(0.055, 0.047, 0.071);
	vec3 mid = vec3(0.251, 0.243, 0.282);
	vec3 pale = vec3(0.588, 0.580, 0.612);
	// Senkrechte Bahnen heller (#403e48), Borsten (Deckkraft 0,6) in der Lichtfarbe, nur auf dem Körperton.
	// Bahnen: senkrecht (die Textur wird in der Höhe gedehnt, damit die Wellen nicht schräg laufen),
	// Kanten mit feinem Rauschen ausgefranst; etwa ein Drittel der Fläche in #403e48, sonst Schwarz.
	float bahn = texture(tusche_bahnen, vec2(c.fp.x / BAHN_TILE, c.fp.y / (BAHN_TILE * 5.0))).r;
	float fray = sk_noise(vec2(c.fp.x * 1.3, c.fp.y * 0.22));
	float patch = sk_noise(vec2(c.fp.x * 0.09, c.fp.y * 0.035));
	float lane = smoothstep(0.45, 0.6, bahn) * smoothstep(0.45, 0.61, 0.6 * patch + 0.4 * fray);
	float borst = texture(tusche_borsten, c.fp / BORST_TILE).r;
	vec3 body = mix(ink, mid, lane);
	// Viele feine helle Borstenstriche darüber (Deckkraft 0,6).
	body = mix(body, pale, borst * 0.6);
	vec3 rgb = sk_tones(c, body, mix(body, mid, 0.8), mix(body, pale, 0.75));
	// Trockener Pinselrand: Am Rand frisst eine Borstenspur einzelne Pixel weg.
	float ed = sk_edge_dist(TEXTURE, c, 2.0);
	float bite = step(0.3, texture(tusche_borsten, c.fp / 40.0 + vec2(0.37, 0.11)).r);
	float edge_a = c.a * mix(bite, 1.0, smoothstep(0.9, 1.9, ed));
	vec4 col = sk_out(TEXTURE, c, rgb, edge_a, vec3(0.0), 0.0, 0.0);
	// Spritzer: nur außerhalb des Körpers.
	if (c.tex.a < 0.5 && echo < 0.5) {   // Echos haben keine Spritzer (N3)
		float sp = splat_at(c.fp);
		if (sp > 0.0) {
			col = vec4(ink * c.md.rgb, sp * c.md.a);
		}
	}
	COLOR = col;
}
