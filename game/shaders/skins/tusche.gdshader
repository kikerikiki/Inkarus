shader_type canvas_item;

// Skin Tusche (Lauf S1, Strang 3). Töne #0e0c12 / #403e48 / #96949c (halb), senkrechte
// tusche_bahnen (helle Bahnen #403e48), tusche_borsten (Deckkraft 0,6) und ein paar
// Spritzer außerhalb des Randes. Gehört dem Strang 3; Gemeinsames: skin_base.gdshaderinc.
// Alles in Figurkoordinaten (c.fp): Bahnen, Borsten und Spritzer laufen mit Inky und
// flimmern nicht. Die Spritzer sitzen fest im Bild (Zellen von 9 px, deterministisch),
// keine Zeit im Shader; sie zeigen sich nur auf freien Pixeln nahe am Körper.
#include "res://shaders/skins/skin_base.gdshaderinc"

uniform sampler2D tusche_bahnen : filter_linear_mipmap, repeat_enable;
uniform sampler2D tusche_borsten : filter_linear_mipmap, repeat_enable;

const float BAHN_TILE = 52.0;
const float BORST_TILE = 64.0;
const float SPLAT_CELL = 9.0;

void vertex() {
	sk_mod = COLOR;
}

// Spritzer an dieser Stelle (Pixel in der Figur): 1 im Tropfen, sonst 0. Tropfen sitzen
// in einem Ring um die Figur (Ellipse um die Mitte des Stands), NICHT nach dem Umriss des
// jeweiligen Bildes: Sonst würde ein Tropfen von Bild zu Bild an- und ausgehen (Flackern).
// Sie werden nur auf freien Pixeln gezeichnet und liegen damit unter dem Körper.
float splat_at(vec2 fp) {
	vec2 cell = floor(fp / SPLAT_CELL);
	float best = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 cc = cell + vec2(float(i), float(j));
			if (sk_hash(cc + 7.3) > 0.30) {
				continue;
			}
			vec2 ctr = (cc + vec2(sk_hash(cc + 1.7), sk_hash(cc + 4.1))) * SPLAT_CELL;
			float ring = length((ctr - vec2(26.0, 40.0)) / vec2(26.0, 42.0));
			if (ring < 1.05 || ring > 1.32) {
				continue;
			}
			float r = 0.6 + 1.5 * sk_hash(cc + 9.9);
			best = max(best, 1.0 - smoothstep(r - 0.5, r + 0.3, length(fp - ctr)));
		}
	}
	return best;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	vec3 ink = vec3(0.055, 0.047, 0.071);
	vec3 mid = vec3(0.251, 0.243, 0.282);
	vec3 pale = vec3(0.588, 0.580, 0.612);
	// Senkrechte Bahnen heller (#403e48), Borsten (Deckkraft 0,6) in der Lichtfarbe, nur auf dem Körperton.
	float bahn = texture(tusche_bahnen, c.fp / BAHN_TILE).r;
	float borst = texture(tusche_borsten, c.fp / BORST_TILE).r;
	vec3 body = mix(ink, mid, smoothstep(0.35, 0.65, bahn) * 0.8);
	body = mix(body, mid * 1.5, borst * 0.6);
	// Lichter und Glanz: der halbe Lichtton (96949c, halb) und der Mittelton.
	vec3 rgb = sk_tones(c, body, mix(body, mid, 0.8), mix(body, pale, 0.9));
	// Trockener Pinselrand: Am Rand frisst eine Borstenspur einzelne Pixel weg.
	float ed = sk_edge_dist(TEXTURE, c, 2.0);
	float bite = step(0.3, texture(tusche_borsten, c.fp / 40.0 + vec2(0.37, 0.11)).r);
	float edge_a = c.a * mix(bite, 1.0, smoothstep(0.9, 1.9, ed));
	vec4 col = sk_out(TEXTURE, c, rgb, edge_a, vec3(0.0), 0.0, 0.0);
	// Spritzer: nur außerhalb des Körpers.
	if (c.tex.a < 0.5) {
		float sp = splat_at(c.fp);
		if (sp > 0.0) {
			col = vec4(ink * c.md.rgb, sp * c.md.a);
		}
	}
	COLOR = col;
}
