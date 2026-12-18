shader_type canvas_item;

// Skin Bambus (Lauf N12, A5, Strang S): Umhang in Bambusgrün (#5ca857), Schatten #2f6a3c. Zwei Knotenringe
// laufen quer über den Umhang (heller Ring mit dunkler Kante darunter, leicht gebogen wie ein Halm), an der
// Kapuzenspitze sitzt ein Bambusblatt (wie beim Skin Eigene Tinte, `tip` setzt scripts/ui/skins/bambus_fx.gd je
// Bild, beim Echo-Backen Skins.echo_style_material). Das Auge bleibt hell. Alles in Figurkoordinaten (c.fp, c.fig):
// Ringe und Blatt laufen mit Inky und flimmern nicht; nichts bewegt sich, „Bewegung reduzieren“ ändert nichts.
// Echos nutzen denselben Shader (N3): nass wie Inky, trocken entsättigt und gedeckt (über sk_tones).
#include "res://shaders/skins/skin_base.gdshaderinc"

uniform vec2 tip = vec2(-100.0, -100.0);

void vertex() {
	sk_mod = COLOR;
}

const vec3 GREEN = vec3(0.361, 0.659, 0.341);   // #5ca857
const vec3 SHADOW = vec3(0.184, 0.416, 0.235);  // #2f6a3c
const vec3 EYE = vec3(0.965, 0.980, 0.929);

// Knotenring: Lage (0 = Kapuzenspitze .. 1 = Füße) mit leichter Biegung quer über den Körper. Gibt
// (Ring, Kante darunter) zurück, je 0..1.
vec2 knot(vec2 fig, float y0) {
	float bend = 0.020 * (1.0 - pow(abs(fig.x - 0.5) * 2.0, 2.0));
	float d = fig.y - (y0 + bend);
	float ring = 1.0 - smoothstep(0.012, 0.022, abs(d));
	float edge = (1.0 - smoothstep(0.010, 0.020, abs(d - 0.032))) * 0.8;
	return vec2(ring, edge);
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
	// Falten und Glanz der Vorlage: der Schatten des Halms
	vec3 rgb = sk_tones(c, GREEN, mix(GREEN, SHADOW, 0.55), mix(vec3(0.66, 0.82, 0.55), EYE, 0.0));
	// Auge: ein runder heller Fleck (auch zwei Pixel weiter noch hell) bleibt hell, schmale Lichter werden Halmlicht.
	float eyeish = 1.0;
	for (int i = 0; i < 4; i++) {
		vec3 tc = texture(TEXTURE, c.uv + SK_DIR[i * 2] * 2.0 * c.u).rgb;
		eyeish = min(eyeish, smoothstep(0.45, 0.58, dot(tc, vec3(0.299, 0.587, 0.114))));
	}
	rgb = mix(rgb, EYE, c.w.z * eyeish);
	// Zwei Knotenringe quer über den Umhang (nicht auf dem Auge, nicht im trockenen Echo)
	float body = (1.0 - c.w.z) * (1.0 - echo_dry);
	vec2 k1 = knot(c.fig, 0.56);
	vec2 k2 = knot(c.fig, 0.76);
	rgb = mix(rgb, SHADOW, max(k1.y, k2.y) * body);
	rgb = mix(rgb, vec3(0.70, 0.86, 0.52), max(k1.x, k2.x) * body * 0.9);
	float line = sk_outline(TEXTURE, c, 1.0, vec2(0.0));
	vec4 col = sk_out(TEXTURE, c, rgb, c.a, SHADOW * 0.8, line * 0.9, 1.0);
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
