shader_type canvas_item;

// Lauf T6, B2: Inkys Merkmale als Ebene über dem Skin. Dieselben Bilder wie
// Inky selbst (die Ebene spielt dieselbe Animation und dasselbe Bild), gezeichnet
// nur dort, wo das Merkmal sitzt. Der Skin darunter bleibt unberührt.
//   mode 1  Welt 2: unteres Drittel der Figur angekohlt (dunkelbraun, Rauschen
//           macht die Kante des Angekohlten ausgefranst)
//   mode 2  Welt 4: Umhang nass, etwas dunkler, mit leichtem blauem Glanz auf
//           den hellen Falten
// Farben folgen der Skin-Farbe `ink`. Die Blässe (Modulation) wirkt wie bei
// Inky selbst obendrauf.
uniform int mode = 1;
uniform vec4 ink : source_color = vec4(0.10, 0.09, 0.08, 1.0);
// Oberkante des Bildes in der Ebene der Figur (Pixel) und Bildhöhe.
uniform float y_top = -48.0;
uniform float frame_h = 96.0;
// Anteil der Bildhöhe, an dem die Figur beginnt (Kapuzenspitze).
uniform float fig_top = 0.156;

varying vec2 lpos;
varying vec4 vertex_color;

void vertex() {
	lpos = VERTEX;
	vertex_color = COLOR;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float fy = (lpos.y - y_top) / frame_h;
	float t = clamp((fy - fig_top) / (1.0 - fig_top), 0.0, 1.0);   // 0 Kapuzenspitze .. 1 Füße
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 rgb = vec3(0.0);
	float a = 0.0;
	if (mode == 1) {
		// Kante bei einem Drittel von unten, durch Rauschen ausgefranst
		float n = vnoise(lpos * 0.55) * 0.6 + vnoise(lpos * 1.7) * 0.4;
		float edge = 0.667 + (n - 0.5) * 0.30;
		float m = smoothstep(edge - 0.015, edge + 0.04, t);
		// dazwischen Löcher im Angekohlten: hier schimmert der Umhang durch
		float holes = smoothstep(0.30, 0.55, vnoise(lpos * 1.1 + 7.0));
		a = m * mix(0.62, 0.92, holes) * tex.a;
		vec3 brown = vec3(0.21, 0.115, 0.055);
		rgb = mix(brown, ink.rgb * 0.5, 0.3) * mix(1.0, 0.65, smoothstep(0.7, 1.0, t));
	} else {
		float body = smoothstep(0.34, 0.52, t);   // Umhang, nicht die Kapuze
		float shine = smoothstep(0.18, 0.7, lum) * (0.55 + 0.45 * vnoise(lpos * 0.5));
		vec3 glow = mix(vec3(0.42, 0.58, 0.92), ink.rgb * 1.6, 0.2);
		// dunkler: schwarz mit wenig Deckkraft; Glanz: Blau auf den hellen Falten
		float dark_a = 0.26 * body;
		float glow_a = 0.62 * shine * body;
		a = clamp(dark_a + glow_a, 0.0, 1.0) * tex.a;
		rgb = mix(vec3(0.0), glow, glow_a / max(dark_a + glow_a, 0.001));
	}
	COLOR = vec4(rgb, a) * vec4(vec3(1.0), vertex_color.a);
}
