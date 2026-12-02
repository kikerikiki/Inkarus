shader_type canvas_item;
// Schaltgruppe einfärben (Tür, Platte): Nur die bunten Flächen der Grafik
// (Holz, blaue Leiste) nehmen die Gruppenfarbe an, Eisen und Tusche bleiben.
uniform vec4 tint : source_color = vec4(1.0);
uniform float ref_lum = 0.5;    // Helligkeit der Grafikfarbe, die genau `tint` wird
uniform float wash = 0.0;       // wie viel Gruppenfarbe die hellen Flächen bekommen

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float hi = max(c.r, max(c.g, c.b));
	float lo = min(c.r, min(c.g, c.b));
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	float colored = smoothstep(0.12, 0.28, hi - lo);
	vec3 dyed = tint.rgb * clamp(lum / ref_lum, 0.35, 1.45);
	vec3 rgb = mix(c.rgb, mix(c.rgb, tint.rgb, wash), smoothstep(0.75, 0.9, lum));
	COLOR = vec4(mix(rgb, dyed, colored), c.a * COLOR.a);
}
