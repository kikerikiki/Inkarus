shader_type canvas_item;

// Titelscreen: Papier, graue Lasur, Tinte und die Welt dahinter in EINEM
// Durchgang (ein bildschirmfüllendes Rechteck, kein Überblenden mehrerer
// Ebenen). Alle Karten sind vorberechnet (tools/dev/bake_title.py):
//   masks: R = Tinte (Ebene 03), G = Lasur (Ebene 02), B = Wachstumskarte (05)
//   flow:  R = Abstand zur Tintenmaske in Pixeln, G = Rauschen,
//          B = Fließgeschwindigkeit (0 am Schriftzug und über der Lache)
// Die Tinte bewegt sich nur über die Schwellwerte `burst` (Aufplatzen) und
// `flow_r` (Weiterfließen). Nichts wird verzerrt.

uniform sampler2D paper : filter_linear, repeat_disable;
uniform sampler2D masks : filter_linear, repeat_disable;
uniform sampler2D flow : filter_linear, repeat_disable;
uniform sampler2D world : filter_linear, repeat_disable;

uniform float sheet_h = 2796.0;     // Höhe des Rechtecks in Design-Pixeln
uniform float burst = 0.0;          // 0 .. 1.1: Schwellwert auf der Wachstumskarte
uniform float lasur_a = 0.0;        // 0 .. 1
uniform float world_t = 0.0;        // 0 .. 1.3: Welt formt sich von innen nach außen
uniform float flow_r = 0.0;         // Fließweite in Pixeln (bei Geschwindigkeit 1)
uniform float flow_floor = 1940.0;  // darunter fließt nichts (Design-y)
uniform float ink_floor = 9000.0;   // darunter steht gar keine Tinte (kurze Bildschirme)
uniform vec2 world_shift = vec2(0.0);

const vec3 INK = vec3(0.055, 0.053, 0.071);
const vec3 LASUR = vec3(0.471, 0.478, 0.518);
const vec2 DESIGN = vec2(1290.0, 2796.0);
const float WORLD_Y0 = 540.0;
const float WORLD_H = 1500.0;

void fragment() {
	vec2 p = UV * vec2(DESIGN.x, sheet_h);
	vec2 uv = p / DESIGN;
	// Unterhalb der Vorlage läuft das Papier gespiegelt weiter (21:9).
	vec3 col = texture(paper, vec2(uv.x, uv.y > 1.0 ? 2.0 - uv.y : uv.y)).rgb;
	if (uv.y < 1.0) {
		vec3 m = texture(masks, uv).rgb;
		vec3 f = texture(flow, uv).rgb;
		col = mix(col, LASUR, m.g * lasur_a);

		float grown = 1.0 - smoothstep(burst - 0.06, burst, m.b);
		float speed = f.b * (0.10 + 1.5 * f.g * f.g)
				* (1.0 - smoothstep(flow_floor - 140.0, flow_floor, p.y));
		float cost = f.r * 255.0 / max(speed, 0.001);
		float flowed = (1.0 - smoothstep(flow_r - 2.5, flow_r, cost)) * step(0.01, flow_r);
		float ink_a = max(m.r * grown, flowed);
		float edge = ink_floor + (f.g - 0.5) * 150.0;
		ink_a *= 1.0 - smoothstep(edge - 5.0, edge, p.y);

		vec2 wuv = vec2(uv.x, (p.y - WORLD_Y0) / WORLD_H) + world_shift;
		vec3 w = texture(world, wuv).rgb;
		if (wuv.y < 0.0 || wuv.y > 1.0) {
			w = INK;
		}
		float shown = 1.0 - smoothstep(world_t - 0.25, world_t, m.b);
		col = mix(col, mix(INK, w, shown), ink_a);
	}
	COLOR = vec4(col, 1.0);
}
