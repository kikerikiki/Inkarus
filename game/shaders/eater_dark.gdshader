shader_type canvas_item;

// Lauf T6, B9: Der Tintenfresser ist dasselbe Motiv wie die Dunkelheit aus
// Welt 4. Sein Körper hat ihre Farbe (#100e18), sein Rand franst aus wie
// `dunkel_rand`: weiche, dunkle Schwaden über den Umriss hinaus, die langsam
// ziehen. Die hellen Augen bleiben hell (sonst sieht man nicht, wohin er
// schaut). `motion` = 0 bei „Bewegung reduzieren“: Die Schwaden stehen still.
uniform vec4 dark : source_color = vec4(0.0627, 0.0549, 0.0941, 1.0);
uniform float motion = 1.0;
// Reichweite der Schwaden in UV (das Bild hat rundum durchsichtigen Rand).
uniform float reach = 0.05;

varying vec4 vertex_color;

void vertex() {
	vertex_color = COLOR;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float t = TIME * 0.22 * motion;
	// weicher Umriss: Mittel der Deckkraft ringsum
	float soft = 0.0;
	for (int i = 0; i < 12; i++) {
		float a = 6.2831853 * float(i) / 12.0;
		soft += texture(TEXTURE, UV + vec2(cos(a), sin(a)) * reach).a;
		soft += texture(TEXTURE, UV + vec2(cos(a), sin(a)) * reach * 0.5).a;
	}
	soft /= 24.0;
	// Schwaden: waagerecht gezogenes Rauschen wie die Striche in `dunkel_rand`
	float n = noise(vec2(UV.x * 9.0 + t, UV.y * 22.0 - t * 0.6));
	float n2 = noise(vec2(UV.x * 21.0 - t * 1.3, UV.y * 7.0));
	float wisp = smoothstep(0.42, 0.85, n * 0.7 + n2 * 0.3);
	float fringe = clamp(soft * 1.8, 0.0, 1.0) * (0.35 + 0.65 * wisp);
	// innen fast deckend, am Rand ausgefranst
	float edge = smoothstep(0.55, 0.95, soft);
	float inner = tex.a * mix(0.55 + 0.45 * wisp, 1.0, edge);
	float alpha = max(inner, fringe * 0.75);
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	float eye = smoothstep(0.55, 0.8, lum) * tex.a;
	vec3 col = mix(dark.rgb, vec3(0.86, 0.85, 0.9), eye);
	COLOR = vec4(col, alpha) * vertex_color;
}
