shader_type canvas_item;

// Skin Bleistift (Lauf S1, Strang 1). Rezept: Körper durchsichtig; Umriss doppelt
// (zweite Linie 2 px versetzt, halbe Deckkraft) in #46444c; Füllung aus Schraffur:
// schraffur_eng oben, schraffur_kreuz ab der Mitte (Deckkraft 0,75), dunklere Stellen
// dichter; leichter Grafitschatten neben dem Körper. Der Umriss bleibt trotz Blässe
// voll sichtbar (keep = 1): er ist alles, was von Inky übrig bleibt.
// Auge (heller Ton): senkrechte dunkle Striche; Glanz und Falten (mittlerer Ton):
// Schraffur nur halb, so erscheinen sie als hellere Lücken.
// Muster hängen an c.fp (Pixel in der Figur): sie laufen mit Inky, flimmern nicht.
#include "res://shaders/skins/skin_base.gdshaderinc"

uniform sampler2D schraffur_eng : filter_linear_mipmap, repeat_enable;
uniform sampler2D schraffur_kreuz : filter_linear_mipmap, repeat_enable;

// Kachelgröße der Muster in Pixeln der Figur (96er-Bild).
const float TILE_ENG = 52.0;
const float TILE_KREUZ = 72.0;
// Wert der Striche in den Mustern (die Texturen sind 0 / 0,847).
const float STROKE = 0.847;
const vec3 GRAPHITE = vec3(0.275, 0.267, 0.298);
const vec3 GRAPHITE_DEEP = vec3(0.173, 0.165, 0.204);

void vertex() {
	sk_mod = COLOR;
}

// Wie schwarz ist die Umgebung (0..1)? Außerhalb des Körpers zählt als schwarz,
// damit der Rand dicht bleibt.
float dark_around(sampler2D t, SkCtx c) {
	float sum = 0.0;
	for (int i = 0; i < 8; i++) {
		vec2 uv = c.uv + SK_DIR[i] * 3.0 * c.u;
		float a = sk_a_uv(t, c.region, uv);
		float l = dot(texture(t, uv).rgb, vec3(0.299, 0.587, 0.114));
		sum += mix(1.0, sk_weights(l).x, a);
	}
	return sum / 8.0;
}


// Dicke des hellen Tons: 1 nur dort, wo auch im Abstand von 1,5 px noch hell ist
// (Auge, Brustfleck), 0 auf dünnen hellen Linien (Braue, Glanzkanten).
float light_core(sampler2D t, SkCtx c) {
	float m = c.w.z;
	for (int i = 0; i < 8; i++) {
		vec2 uv = c.uv + SK_DIR[i] * 1.5 * c.u;
		float l = dot(texture(t, uv).rgb, vec3(0.299, 0.587, 0.114));
		m = min(m, sk_weights(l).z * sk_a_uv(t, c.region, uv));
	}
	return m;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);

	// Doppelter Umriss: die zweite Linie 2 px versetzt, halb so deckend.
	float l1 = sk_outline(TEXTURE, c, 1.3, vec2(0.0));
	float l2 = sk_outline(TEXTURE, c, 1.2, vec2(2.0, 2.0));
	float line = max(l1, 0.5 * l2);

	// Schraffur: eng oben, Kreuz ab der Mitte (weicher Übergang bei 0,5).
	// Dunklere Stellen dichter: Dort sind die Striche dicker (niedrigere Schwelle),
	// und schwarz deckt voll, Glanz und Falten (mittlerer Ton) nur schwach.
	float dd = dark_around(TEXTURE, c);
	float thr = mix(0.62, 0.32, dd);
	// Bleibt die Figur klein auf dem Bildschirm (Spielgröße), liegen die Striche
	// enger als zwei Bildschirmpixel: Dann werden die Kanten weich und das Muster
	// geht in seinen Mittelwert über, statt zu flimmern (Moiré).
	float fw = max(length(dFdx(c.fp)), length(dFdy(c.fp)));    // Figurpixel je Bildschirmpixel
	float small = smoothstep(0.9, 1.7, fw);
	float wd = 0.2 + 0.35 * small;
	float eng = smoothstep(thr - wd, thr + wd, texture(schraffur_eng, c.fp / TILE_ENG, 1.0).r / STROKE);
	float kreuz = smoothstep(thr - wd, thr + wd, texture(schraffur_kreuz, c.fp / TILE_KREUZ, 1.0).r / STROKE);
	float hatch = mix(eng, kreuz, smoothstep(0.46, 0.54, c.fig.y));
	hatch = mix(hatch, mix(0.46, 0.68, smoothstep(0.46, 0.54, c.fig.y)) * mix(0.8, 1.15, dd), small * 0.7);
	float density = mix(0.6, 1.0, dd) * mix(1.0, 0.4, c.w.y) * (1.0 - c.w.z * 0.7);
	float ha = clamp(hatch * 0.75 * density, 0.0, 1.0) * c.a;

	// Auge (heller Ton im Kopf): senkrechte dunkle Striche. Helle Lichter weiter unten
	// bleiben Lücken in der Schraffur.
	float bars = step(fract(c.fp.x * 0.5), 0.5);
	float core = light_core(TEXTURE, c);
	float ea = core * mix(0.3, 0.95, bars) * c.a * (1.0 - smoothstep(0.42, 0.5, c.fig.y));

	// Grafitschatten rechts unten neben dem Körper.
	float sh = 0.0;
	sh += sk_a(TEXTURE, c, vec2(-3.0, -2.0));
	sh += sk_a(TEXTURE, c, vec2(-4.0, -3.0));
	sh += sk_a(TEXTURE, c, vec2(-2.0, -3.0));
	sh += sk_a(TEXTURE, c, vec2(-4.0, -1.0));
	sh += sk_a(TEXTURE, c, vec2(-5.0, -3.0));
	float sa = 0.16 * (sh / 5.0) * (1.0 - c.a);

	float fa = 1.0 - (1.0 - ha) * (1.0 - ea) * (1.0 - sa);
	vec3 rgb = (GRAPHITE * ha + GRAPHITE_DEEP * ea * (1.0 - ha)
		+ GRAPHITE * sa * (1.0 - ha) * (1.0 - ea)) / max(fa, 0.0001);
	COLOR = sk_out(TEXTURE, c, rgb, fa, GRAPHITE, line, 1.0);
}
