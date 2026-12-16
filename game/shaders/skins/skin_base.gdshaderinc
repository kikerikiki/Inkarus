// Lauf S1: Gemeinsame Basis aller Skin-Shader (shaders/skins/<id>.gdshader).
// NICHT von einem Strang ändern: Wer etwas Gemeinsames braucht, meldet es.
//
// Ein Skin ist ein Shader auf Inkys Sprite (alle Animationen: idle, run, jump,
// fall, land, throw, suck, death, ink_shot). Er teilt jedes Pixel in Inkys drei
// Töne und setzt sie neu:
//   schwarz  Helligkeit < 0,06   Körper
//   dunkel   0,06 bis 0,5        Glanz, Falten
//   hell     > 0,55              Auge und Lichter
// Übergänge sind weich (SkCtx.w = Gewichte schwarz/dunkel/hell, Summe 1).
//
// Aufbau eines Skin-Shaders:
//
//   shader_type canvas_item;
//   #include "res://shaders/skins/skin_base.gdshaderinc"
//   void vertex() { sk_mod = COLOR; }
//   void fragment() {
//       SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
//       vec3 rgb = sk_tones(c, vec3(...), vec3(...), vec3(...));
//       COLOR = sk_out(TEXTURE, c, rgb, c.a, vec3(0.0), 0.0, 0.0);
//   }
//
// Eingebaute Größen (TEXTURE, UV, REGION_RECT ...) gibt es nur in fragment():
// Funktionen bekommen sie über SkCtx und das Bild `tex`.
//
// Maße: Alle Längen sind in Pixeln des 96er-Bilds (die Strips sind 96 x 96,
// die Figur ist 81 hoch), egal wie groß das Bild gezeichnet wird. Das gilt auch
// für den großen Inky des Titelbilds und für jede Bildschirmgröße.
// Muster: c.fp = Pixel in der Figur (isotrop, für Texturen: c.fp / Kachelgröße),
// c.fig = 0..1 in der Figur. Beides hängt nur an der Lage im Bild, nicht am
// Bildindex: Das Muster läuft mit Inky und flimmert nicht.
// Spiegelung (scale.x < 0) ändert nichts: Die Koordinaten sind die der Textur.

// "Bewegung reduzieren" (0 oder 1), von Skins gesetzt und mit den Einstellungen
// nachgeführt. Bei 1: keine Bewegung über TIME, nur Standbild.
uniform float reduced = 0.0;
// Weicher Rand in Pixeln des 96er-Bilds (Welt 5: 1,5), 0 = scharf. Setzt
// Skins.body_material(id, true). Wirkt in sk_ctx auf c.a.
uniform float soft = 0.0;
// Papierrand um die Figur (Titelbild): Breite in Pixeln des 96er-Bilds, 0 = keiner.
uniform vec4 rim : source_color = vec4(0.957, 0.933, 0.867, 1.0);
uniform float rim_px = 0.0;

// Lauf N3: Echo-Bilder. Dieselben Skin-Shader zeichnen auch die Echos (Streifen echo_spawn, echo_dry,
// echo_dissolve, ink_shot, altes_echo, echo_nass_form), und zwar einmal je Skin in eine Textur
// (scripts/puzzle/echo_skin.gd), nicht laufend im Spiel. Die Streifen sind Inkys Bilder in anderen
// Tönen: nass wie Inky (Körper schwarz), trocken grau mit Rissen und hellem Rand.
//   echo        1 = Bild eines Echos
//   echo_dry    0 = nass .. 1 = trocken (Zustand des Bildes, nicht der Zeit)
//   echo_base   Helligkeit des Körpers im Streifen; -1 = aus echo_dry (0,07 nass, 0,45 trocken)
//   echo_alpha  Faktor auf die Deckkraft der Vorlage (durchscheinende Bilder zählen als Körper);
//               am Ende wird er wieder herausgerechnet
//   echo_edge   Farbe des Randes (Skins.color: die Farbe für „schwarz“): hält jedes Echo auf dem Papier lesbar
uniform float echo = 0.0;
uniform float echo_dry = 0.0;
uniform float echo_base = -1.0;
uniform float echo_alpha = 1.0;
uniform vec4 echo_edge : source_color = vec4(0.10, 0.09, 0.08, 1.0);

// Modulation des Sprites (Blässe beim Tintenverbrauch, Ausblenden).
varying vec4 sk_mod;
// In vertex() einzutragen: sk_mod = COLOR;

// Die Figur im 96er-Bild (idle gemessen): linke obere Ecke und Größe.
const vec2 SK_FIG_POS = vec2(13.0, 14.0);
const vec2 SK_FIG_SIZE = vec2(52.0, 81.0);
const float SK_FRAME = 96.0;

const vec2 SK_DIR[8] = vec2[8](
	vec2(1.0, 0.0), vec2(0.7071, 0.7071), vec2(0.0, 1.0), vec2(-0.7071, 0.7071),
	vec2(-1.0, 0.0), vec2(-0.7071, -0.7071), vec2(0.0, -1.0), vec2(0.7071, -0.7071));

struct SkCtx {
	vec2 uv;        // Lage in der Textur
	vec4 region;    // Bild im Streifen (UV)
	vec2 u;         // ein Pixel des 96er-Bilds in UV
	vec2 f;         // 0..1 im Bild
	vec2 px;        // Pixel im 96er-Bild
	vec2 fp;        // Pixel in der Figur (0,0 = links oben der Figur, 52 x 81)
	vec2 fig;       // 0..1 in der Figur (y: 0 Kapuzenspitze, 1 Füße)
	vec4 tex;       // das Pixel der Textur
	float a;        // Deckkraft des Körpers (weich, wenn `soft` > 0)
	float lum;      // Helligkeit
	vec3 w;         // Gewichte schwarz / dunkel / hell
	vec4 md;        // Modulation
	float crack;    // Echo: Risse (dunkler als der Körper), 0..1
};

// Alpha der Textur an `uv`, außerhalb des Bildes im Streifen 0 (kein Lesen über
// die Bildgrenze).
float sk_a_uv(sampler2D t, vec4 region, vec2 uv) {
	vec2 lo = region.xy;
	vec2 hi = region.xy + region.zw;
	if (uv.x < lo.x || uv.y < lo.y || uv.x > hi.x || uv.y > hi.y) {
		return 0.0;
	}
	return min(texture(t, uv).a * echo_alpha, 1.0);
}

// Alpha des Körpers um `off` Pixel (96er-Bild) verschoben gelesen.
float sk_a(sampler2D t, SkCtx c, vec2 off) {
	return sk_a_uv(t, c.region, c.uv + off * c.u);
}

vec3 sk_weights(float lum) {
	float light = smoothstep(0.50, 0.60, lum);
	float black = 1.0 - smoothstep(0.045, 0.075, lum);
	return vec3(black, max(1.0 - light - black, 0.0), light);
}

// Die drei Töne neu gesetzt.
vec3 sk_tones(SkCtx c, vec3 black, vec3 dark, vec3 light) {
	return c.w.x * black + c.w.y * dark + c.w.z * light;
}

// Umriss: 1 auf dem Körper, wo im Abstand `w` Pixel (96er-Bild) Nichts liegt;
// 0 sonst. `off`: Der Körper ist um `off` Pixel verschoben (zweite Linie).
float sk_outline(sampler2D t, SkCtx c, float w, vec2 off) {
	float inside = sk_a(t, c, -off);
	float lowest = 1.0;
	for (int i = 0; i < 8; i++) {
		lowest = min(lowest, sk_a(t, c, -off + SK_DIR[i] * w));
	}
	return inside * (1.0 - lowest);
}

// Abstand vom Rand nach innen in Pixeln (96er-Bild): 0 am Rand und außerhalb,
// wächst nach innen bis `max_px` (höchstens 16). Gestuft (1, 2, 3, 4, 6, 8, 12, 16).
float sk_edge_dist(sampler2D t, SkCtx c, float max_px) {
	if (c.tex.a < 0.5) {
		return 0.0;
	}
	const float RINGS[8] = float[8](1.0, 2.0, 3.0, 4.0, 6.0, 8.0, 12.0, 16.0);
	float prev = 0.0;
	for (int r = 0; r < 8; r++) {
		if (RINGS[r] > max_px) {
			break;
		}
		float hit = 0.0;
		for (int i = 0; i < 8; i++) {
			hit += sk_a(t, c, SK_DIR[i] * RINGS[r]) < 0.5 ? 1.0 : 0.0;
		}
		if (hit > 0.0) {
			return prev + (RINGS[r] - prev) * (1.0 - hit / 8.0);
		}
		prev = RINGS[r];
	}
	return max_px;
}

// Echo (N3): Töne neu aus dem Streifen lesen. Der Körper ist der Ton „schwarz“ (nass wie trocken), Risse
// sind dunkler als der Körper, Auge und Lichter fallen weg (ein Echo ist blind; sie werden Glanz). Nur der
// helle Rand des trockenen Echos bleibt hell.
void sk_echo_tones(sampler2D t, inout SkCtx c) {
	float base = echo_base >= 0.0 ? echo_base : 0.07 + 0.38 * echo_dry;
	float r = c.lum - base;
	c.crack = echo_dry * smoothstep(0.06, 0.16, -r);
	float rel = clamp(r + 0.04, 0.0, 1.0);
	float l2 = rel;
	if (echo_base < 0.0) {
		l2 = mix(rel, c.lum, smoothstep(0.55, 0.75, c.lum));
	}
	c.lum = l2;
	c.w = sk_weights(l2);
	float rim_w = 0.0;
	if (c.w.z > 0.01 && echo_dry > 0.01) {
		rim_w = c.w.z * echo_dry * (1.0 - smoothstep(1.0, 3.0, sk_edge_dist(t, c, 3.0)));
	}
	c.w = vec3(c.w.x, c.w.y + c.w.z - rim_w, rim_w);
}

SkCtx sk_ctx(sampler2D t, vec2 uv, vec4 region, vec2 texel, vec4 md) {
	SkCtx c;
	if (region.z <= 0.0 || region.w <= 0.0) {
		region = vec4(0.0, 0.0, 1.0, 1.0);    // Textur ohne Streifen
	}
	c.uv = uv;
	c.region = region;
	c.u = region.zw / SK_FRAME;
	c.f = (uv - region.xy) / region.zw;
	c.px = c.f * SK_FRAME;
	c.fp = c.px - SK_FIG_POS;
	c.fig = c.fp / SK_FIG_SIZE;
	c.tex = texture(t, uv);
	c.tex.a = min(c.tex.a * echo_alpha, 1.0);
	c.md = md;
	c.a = c.tex.a;
	c.crack = 0.0;
	if (soft > 0.0) {
		// Kranz aus Nachbarn: Der Rand wird weich, innen ändert sich nichts.
		float sum = c.tex.a * 2.0;
		for (int i = 0; i < 8; i++) {
			sum += sk_a_uv(t, region, uv + SK_DIR[i] * soft * c.u);
		}
		c.a = sum / 10.0;
	}
	c.lum = dot(c.tex.rgb, vec3(0.299, 0.587, 0.114));
	c.w = sk_weights(c.lum);
	if (echo > 0.5) {
		sk_echo_tones(t, c);
	}
	return c;
}

// Echo (N3): Ton eines trockenen Echos: gedeckt (halb entsättigt, zur Mitte gezogen), Risse dunkel.
vec3 sk_echo_tone(SkCtx c, vec3 v) {
	if (echo < 0.5) {
		return v;
	}
	float g = dot(v, vec3(0.299, 0.587, 0.114));
	v = mix(v, vec3(g), 0.45 * echo_dry);
	v = mix(v, vec3(0.5), 0.40 * echo_dry);
	return v * (1.0 - 0.55 * c.crack);
}

// Endfarbe. `rgb`, `a`: Füllung (a = Deckkraft des Körpers ohne Blässe, meist c.a);
// `line_rgb`, `line_a`: Umriss darüber (line_a 0..1, z.B. von sk_outline).
// Blässe und Ausblenden steckt in c.md: Die Deckkraft des GANZEN Bildes (Füllung und Umriss
// zusammen) wird mit c.md.a malgenommen, genau wie beim Standard-Inky (ink_tint). So hat jeder
// Skin denselben Verlauf über die Tintenmenge (Lauf N3, Teil 6). `keep` hat seitdem keine
// Wirkung mehr (früher blieb der Umriss trotz Blässe voll stehen); der Parameter bleibt, damit die
// Skin-Shader unverändert bleiben.
vec4 sk_out(sampler2D t, SkCtx c, vec3 rgb, float a, vec3 line_rgb, float line_a, float keep) {
	float pal = c.md.a;
	float oa = line_a + a * (1.0 - line_a);
	vec3 fill_rgb = sk_echo_tone(c, rgb) * c.md.rgb;
	vec3 lrgb = sk_echo_tone(c, line_rgb) * c.md.rgb;
	vec3 out_rgb = (lrgb * line_a + fill_rgb * a * (1.0 - line_a)) / max(oa, 0.0001);
	if (echo > 0.5) {
		// Rand in der Farbe des Skins: hält das Echo auf dem Papier lesbar (nass kräftig, trocken blasser)
		float cont = (1.0 - smoothstep(0.8, 2.2, sk_edge_dist(t, c, 3.0))) * c.tex.a;
		cont *= mix(0.80, 0.55, echo_dry);
		float na = cont + oa * (1.0 - cont);
		out_rgb = (echo_edge.rgb * cont + out_rgb * oa * (1.0 - cont)) / max(na, 0.0001);
		oa = na / max(echo_alpha, 1.0);
	}
	oa *= pal;
	if (rim_px > 0.0) {
		// Papierrand (Titelbild): Pixel außerhalb, die an den Körper grenzen.
		float around = 0.0;
		for (int i = 0; i < 8; i++) {
			around = max(around, sk_a(t, c, SK_DIR[i] * rim_px));
		}
		float ra = smoothstep(0.30, 0.55, around) * (1.0 - smoothstep(0.30, 0.70, c.a));
		out_rgb = (out_rgb * oa + rim.rgb * ra) / max(oa + ra, 0.0001);
		oa = max(oa, ra);
	}
	return vec4(out_rgb, oa);
}

// Kurzform für Skins ohne Umriss: Füllung allein.
vec4 sk_out_fill(sampler2D t, SkCtx c, vec3 rgb) {
	return sk_out(t, c, rgb, c.a, vec3(0.0), 0.0, 0.0);
}

// Zeit für Bewegung: bei „Bewegung reduzieren“ steht sie.
float sk_time(float t) {
	return reduced > 0.5 ? 0.0 : t;
}

// Weiches Rauschen für Ränder (Wert 0..1, an Figurkoordinaten gebunden).
float sk_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float sk_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sk_hash(i), sk_hash(i + vec2(1.0, 0.0)), f.x),
		mix(sk_hash(i + vec2(0.0, 1.0)), sk_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
