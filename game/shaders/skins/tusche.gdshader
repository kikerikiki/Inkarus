shader_type canvas_item;

// Skin Eigene Tinte (Lauf N5, Strang S, Teil 4.4), vorher schwarze Tusche. Hoffnungsvoller: Die Tinte
// läuft wie ein Morgenhimmel von tiefem Nachtblau oben über Violett zu warmem Rosé und Bernstein unten.
// Ein warmer goldener Lichtsaum liegt an den Kanten (scharf: eine Linie von einem Pixel und ein kurzer
// Auslauf nach innen), feine goldene Flecken stehen fest in der Tinte, an der Kapuzenspitze sitzt ein
// kleines grünes Bambusblatt, das Auge bleibt hell wie beim normalen Inky.
// Alles in Figurkoordinaten (c.fp, c.fig): Verlauf, Flecken und Blatt laufen mit Inky und flimmern nicht.
// Das Blatt hängt an `tip`, der Kapuzenspitze des Bildes (96er-Bild, data/inky_anker.json); sie setzt
// scripts/ui/skins/tusche_fx.gd je Bild, beim Echo-Backen (scripts/puzzle/echo_skin.gd) Skins.echo_style_material.
// -100 = kein Blatt (Wurfgeschoss, großer Inky des Titels, Objektstreifen).
// Echos nutzen denselben Shader (N3): nass wie Inky (ohne Auge), trocken entsättigt und gedeckt.
#include "res://shaders/skins/skin_base.gdshaderinc"

uniform vec2 tip = vec2(-100.0, -100.0);

void vertex() {
	sk_mod = COLOR;
}

// Verlauf von oben (Kapuzenspitze, 0) nach unten (Füße, 1)
vec3 morning(float t) {
	const vec3 NIGHT = vec3(0.071, 0.082, 0.220);
	const vec3 VIOLET = vec3(0.255, 0.133, 0.373);
	const vec3 ROSE = vec3(0.502, 0.243, 0.345);
	const vec3 AMBER = vec3(0.682, 0.404, 0.176);
	t = clamp(t, 0.0, 1.0);
	vec3 v = mix(NIGHT, VIOLET, smoothstep(0.08, 0.48, t));
	v = mix(v, ROSE, smoothstep(0.45, 0.78, t));
	return mix(v, AMBER, smoothstep(0.74, 1.0, t));
}

const vec3 GOLD = vec3(1.0, 0.784, 0.392);
const vec3 EYE = vec3(0.975, 0.953, 0.898);

// Fleck: gold, Zellen von 5,5 Pixeln, in jeder zehnten ein Punkt. Fest in der Figur.
float fleck(vec2 fp) {
	const float CELL = 5.5;
	vec2 cell = floor(fp / CELL);
	float h = sk_hash(cell + 17.0);
	if (h < 0.90) {
		return 0.0;
	}
	vec2 centre = (cell + 0.2 + 0.6 * vec2(sk_hash(cell + 3.7), sk_hash(cell + 9.1))) * CELL;
	float d = length(fp - centre);
	float tw = 0.65 + 0.35 * sin(sk_time(TIME) * 2.2 + h * 60.0);
	return (1.0 - smoothstep(0.35, 0.8, d)) * tw;
}

// Bambusblatt an der Kapuzenspitze: spitz zulaufend, nach rechts oben (die Strips zeigen nach rechts;
// die Spiegelung steckt im Sprite). Gibt (Deckkraft, Helligkeit 0..1) zurück.
vec2 leaf(vec2 px) {
	if (tip.x < -50.0) {
		return vec2(0.0);
	}
	const float LEN = 11.5;
	const vec2 DIR = vec2(0.9063, -0.4226);
	vec2 p = px - (tip + vec2(-0.5, 1.2));
	float along = dot(p, DIR);
	float across = dot(p, vec2(-DIR.y, DIR.x));
	float t = along / LEN;
	if (t < -0.05 || t > 1.05) {
		return vec2(0.0);
	}
	float w = 2.3 * pow(sin(3.14159 * clamp(t, 0.0, 1.0)), 0.75) + 0.25;
	float a = clamp((w - abs(across)) / 0.7, 0.0, 1.0) * step(-0.02, t) * step(t, 1.02);
	// obere Hälfte heller, Mittelrippe, Spitze und Ansatz dunkler
	float shade = 0.45 + 0.45 * smoothstep(-w, w, -across) - 0.25 * (1.0 - smoothstep(0.0, 0.25, t));
	shade += 0.20 * (1.0 - smoothstep(0.0, 0.35, abs(across)));
	return vec2(a, clamp(shade, 0.0, 1.0));
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	vec3 ground = morning(c.fig.y);
	// Falten und Glanz der Vorlage: dieselbe Tinte, zum Lila aufgehellt (die Bänder im Umhang)
	vec3 fold = mix(ground, vec3(0.50, 0.40, 0.76), 0.30) + vec3(0.03);
	// Helle Stellen der Vorlage: Nur das Auge (ein runder Fleck, auch zwei Pixel weiter noch hell) bleibt weiß,
	// schmale Lichter (Braue, Schulterglanz) werden helles Lila.
	float eyeish = 1.0;
	for (int i = 0; i < 4; i++) {
		vec3 tc = texture(TEXTURE, c.uv + SK_DIR[i * 2] * 2.0 * c.u).rgb;
		eyeish = min(eyeish, smoothstep(0.45, 0.58, dot(tc, vec3(0.299, 0.587, 0.114))));
	}
	vec3 glint = mix(vec3(0.66, 0.58, 0.86), EYE, eyeish);
	vec3 rgb = sk_tones(c, ground, fold, glint);
	// feine goldene Flecken in der Tinte (nicht auf dem Auge, nicht im Echo, wenn es trocken ist)
	float ed = sk_edge_dist(TEXTURE, c, 2.5);
	float f = fleck(c.fp) * smoothstep(1.0, 2.0, ed) * (1.0 - c.w.z) * (1.0 - echo_dry);
	rgb = mix(rgb, GOLD, f * 0.9);
	// Lichtsaum: Auslauf nach innen, eine feste Linie am Rand darüber (scharf)
	float glow = (1.0 - smoothstep(0.5, 2.5, ed)) * 0.55;
	rgb = mix(rgb, GOLD, glow * (1.0 - c.w.z));
	float line = sk_outline(TEXTURE, c, 1.0, vec2(0.0));
	vec4 col = sk_out(TEXTURE, c, rgb, c.a, GOLD * 0.95, line * 0.92, 1.0);
	// Blatt darüber (auch außerhalb des Körpers)
	vec2 lf = leaf(c.px);
	if (lf.x > 0.0) {
		vec3 lrgb = mix(vec3(0.133, 0.373, 0.200), vec3(0.545, 0.810, 0.400), lf.y);
		lrgb = sk_echo_tone(c, lrgb) * c.md.rgb;
		float la = lf.x * c.md.a;
		float oa = la + col.a * (1.0 - la);
		col = vec4((lrgb * la + col.rgb * col.a * (1.0 - la)) / max(oa, 0.0001), oa);
	}
	COLOR = col;
}
