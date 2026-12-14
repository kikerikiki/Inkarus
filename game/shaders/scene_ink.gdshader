shader_type canvas_item;

// Tinten-Blende beim Szenenwechsel (Lauf T7, B5): ein Tintenfleck mit
// organischem Rand wächst vom Berührpunkt aus über das Bild und zieht sich
// wieder zurück. Der Rand hat Lappen, Feinrauschen, Tropfnasen nach unten, einen
// dunkleren Tintenrand und ein paar Spritzer davor. `COLOR` kommt vom
// ColorRect (Körperfarbe); der Rand mischt `rim_color` darüber.
// Bei amount = 1 ist alles zu, bei 0 nichts.

uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec2 view_px = vec2(720.0, 1280.0);
uniform vec2 origin = vec2(0.5, 0.62);
uniform vec4 rim_color = vec4(0.1, 0.1, 0.15, 1.0);
uniform float seed = 1.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	if (amount <= 0.001) {
		COLOR.a = 0.0;
	} else {
		vec2 p = UV * view_px;
		vec2 o = origin * view_px;
		vec2 d = p - o;
		float r = length(d);
		vec2 dir = d / max(r, 0.001);
		float maxr = length(vec2(max(o.x, view_px.x - o.x), max(o.y, view_px.y - o.y)));

		// Lappen: Rauschen entlang des Kreises (weiche Buchten und Zungen)
		float lobes = vnoise(dir * 1.7 + seed) * 0.55 + vnoise(dir * 4.1 + seed * 2.3) * 0.30
			+ vnoise(dir * 9.0 + seed * 3.1) * 0.15;
		float reach = amount * maxr * 1.38 * (0.80 + 0.32 * lobes);
		// Feinrauschen am Rand; zu Beginn und Ende ganz weg, damit bei 1 alles zu ist
		float fine = vnoise(p / 40.0 + seed) * 0.6 + vnoise(p / 14.0 + seed * 1.7) * 0.4;
		float fine_k = smoothstep(0.0, 0.18, amount) * (1.0 - smoothstep(0.80, 0.97, amount));
		float edge = reach + (fine - 0.5) * 46.0 * fine_k;

		// Tropfnasen: Spalten unterhalb des Fleckens laufen ein Stück weiter
		float colm = floor(p.x / 34.0);
		float dw = hash(vec2(colm, seed));
		float lane = 1.0 - abs(fract(p.x / 34.0) - 0.5) * 2.0;
		float drip = (dw > 0.5 ? (dw - 0.5) * 2.0 : 0.0) * sqrt(max(lane, 0.0))
			* maxr * 0.20 * smoothstep(0.0, 0.3, amount) * (1.0 - smoothstep(0.7, 0.95, amount));
		drip *= step(0.0, d.y);

		float sd = edge + drip - r;
		float a = smoothstep(-0.5, 1.8, sd);

		// Tintenrand: dunkler, wo die Tinte am Rand zusammenläuft
		float rim_w = 11.0 * smoothstep(0.02, 0.2, amount) * (1.0 - smoothstep(0.85, 1.0, amount));
		float rim_k = (1.0 - smoothstep(0.0, max(rim_w, 0.01), sd)) * a * 0.9;
		vec3 rgb = mix(COLOR.rgb, rim_color.rgb, rim_k);

		// Spritzer vor dem Rand
		float cell = 52.0;
		vec2 cid = floor(p / cell);
		float h1 = hash(cid + seed);
		vec2 ctr = (cid + vec2(hash(cid + 1.3 + seed), hash(cid + 2.7 + seed))) * cell;
		float csd = edge - length(ctr - o);
		float speck = 0.0;
		if (h1 < 0.24 && csd < -4.0 && csd > -60.0 && amount < 0.96) {
			float rad = 3.0 + 7.0 * hash(cid + 5.1 + seed);
			speck = 1.0 - smoothstep(rad - 1.2, rad, length(p - ctr));
		}
		float alpha = max(a, speck);
		COLOR = vec4(mix(rgb, rim_color.rgb, speck * (1.0 - a)), COLOR.a * alpha);
	}
}
