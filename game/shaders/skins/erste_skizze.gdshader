shader_type canvas_item;

// Skin Erste Skizze (Lauf S1, Strang 1). Rezept: Papier #faf8f2, Mitteltöne grau (0,35),
// skizze_hilfslinien nur innerhalb des Körpers, Umriss #2c2a34 mit leicht wechselnder
// Breite, Auge #28283a. Der Umriss bleibt trotz Blässe voll (keep = 1).
// Die Hilfslinien (Kreise, Achsen) liegen einmal über der Figur (nicht gekachelt):
// Kopfkreis auf der Kapuze, Rumpfkreis darunter, Achse durch die Mitte.
#include "res://shaders/skins/skin_base.gdshaderinc"

uniform sampler2D skizze_hilfslinien : filter_linear_mipmap, repeat_disable;
uniform sampler2D papier_korn : filter_linear_mipmap, repeat_enable;

// Lage der Hilfslinien-Textur (512 px) in der Figur: Ursprung und Größe in Pixeln der Figur.
const vec2 HELP_ORIGIN = vec2(-25.0, -15.0);
const float HELP_SIZE = 106.0;
const float GRAIN_TILE = 48.0;
const vec3 PAPER = vec3(0.980, 0.973, 0.949);
const vec3 MID = vec3(0.45, 0.45, 0.49);

void vertex() {
	sk_mod = COLOR;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);

	// Papier mit Korn; Mitteltöne (Glanz, Falten) grau, Auge dunkel.
	float grain = texture(papier_korn, c.fp / GRAIN_TILE).r;
	vec3 paper = PAPER * (1.0 - (1.0 - grain) * 0.5);
	vec3 rgb = sk_tones(c, paper, mix(paper, MID, 0.5), vec3(0.157, 0.157, 0.227));

	// Hilfslinien, nur im Körper (die Füllung hat die Form des Körpers).
	vec4 help = texture(skizze_hilfslinien, (c.fp - HELP_ORIGIN) / HELP_SIZE);
	rgb = mix(rgb, help.rgb, help.a * 0.85 * (1.0 - c.w.z));

	// Umriss wechselnder Breite.
	// Dünne Stellen sind zugleich blasser (der Stift setzt kaum auf), dicke dunkel.
	float press = sk_noise(c.fp * 0.22 + vec2(3.0, 7.0));
	float w = 0.9 + 1.2 * press;
	float line = sk_outline(TEXTURE, c, w, vec2(0.0)) * mix(0.7, 1.0, smoothstep(0.15, 0.6, press));
	COLOR = sk_out(TEXTURE, c, rgb, c.a, vec3(0.173, 0.165, 0.204), line, 1.0);
}
