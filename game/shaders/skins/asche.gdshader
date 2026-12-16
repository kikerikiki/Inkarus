shader_type canvas_item;

// Skin Asche (Lauf S1, Strang 2). Töne #181618 / #403c3c / #ece4d6.
// Glut im Inneren: je weiter vom Rand, desto heißer (glut_hitze), die Farbe läuft von
// #782a0e nach #ec7828; wo es heiß ist, leuchten die Risse (glut_risse) in #ffc46e.
// Die Glut pulsiert mit etwa 1,5 Hz (sk_time: bei „Bewegung reduzieren“ steht sie auf
// halber Helligkeit). Glanz (dunkel) und Auge (hell) bleiben Asche und liegen über der Glut.
// Gehört dem Strang 2; Gemeinsames steht in skin_base.gdshaderinc.
#include "res://shaders/skins/skin_base.gdshaderinc"

uniform sampler2D glut_hitze : filter_linear_mipmap, repeat_enable;
uniform sampler2D glut_risse : filter_linear_mipmap, repeat_enable;
// Kachelgröße der Muster in Pixeln des 96er-Bilds (Figur 52 x 81)
uniform float hitze_kachel = 60.0;
uniform float risse_kachel = 58.0;
uniform float puls_hz = 1.5;

void vertex() {
	sk_mod = COLOR;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	vec3 base = sk_tones(c, vec3(0.094, 0.086, 0.094), vec3(0.251, 0.235, 0.235), vec3(0.925, 0.894, 0.839));
	// Abstand vom Rand: 0 am Rand, 12 und mehr tief im Inneren
	float ed = sk_edge_dist(TEXTURE, c, 12.0);
	float depth = smoothstep(2.0, 9.0, ed);
	float hz = texture(glut_hitze, c.fp / hitze_kachel).r;
	// Puls: bei „Bewegung reduzieren“ ist sk_time 0, also steht er bei 0,5
	float pulse = 0.5 + 0.5 * sin(sk_time(TIME) * 6.2832 * puls_hz);
	float heat = depth * (0.30 + 0.80 * hz) * (0.88 + 0.24 * pulse);
	// Echo (N3): getrocknet heißt erkaltet, die Glut geht aus
	heat *= 1.0 - 0.9 * echo_dry;
	// Glanz und Auge bleiben Asche; die Glut liegt auf dem Schwarz
	float cover = (1.0 - 0.70 * c.w.y) * (1.0 - 0.55 * c.w.z);
	// Füllung: dunkles Rotbraun, dort wo es heißer ist bis #782a0e, an den heißesten Stellen
	// ein Schein von #ec7828
	float glow = smoothstep(0.08, 0.40, heat) * cover;
	vec3 ember = mix(vec3(0.13, 0.055, 0.035), vec3(0.34, 0.12, 0.05), smoothstep(0.30, 0.85, heat));
	vec3 rgb = mix(base, ember, glow);
	float hot = smoothstep(0.62, 1.00, heat) * cover;
	rgb = mix(rgb, vec3(0.47, 0.165, 0.055), hot * 0.55);
	// Risse: nur wo es heiß ist
	float crack_tex = texture(glut_risse, c.fp / risse_kachel).r;
	float crack = smoothstep(0.05, 0.28, crack_tex) * smoothstep(0.22, 0.55, heat) * (0.80 + 0.30 * pulse) * cover;
	vec3 crack_rgb = mix(vec3(0.925, 0.47, 0.157), vec3(1.0, 0.768, 0.431), smoothstep(0.2, 0.6, heat));
	rgb = mix(rgb, crack_rgb, clamp(crack, 0.0, 1.0));
	COLOR = sk_out_fill(TEXTURE, c, rgb);
}
