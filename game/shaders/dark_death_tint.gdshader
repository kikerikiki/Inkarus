shader_type canvas_item;

// `tod_dunkel` in Skin-Farbe (Lauf T3, A3). Im Streifen stehen drei Dinge in
// einem Bild: Inky (neutrales Tintenschwarz mit hellen Glanzlichtern), das
// Dunkel, das sich um ihn schließt (dunkel und bläulich), und die Träne
// (warm, golden). Eingefärbt wird wie in ink_tint, aber nur Inky: Was dunkel
// und bläulich ist, bleibt Dunkel, was warm ist, bleibt Träne. Das letzte
// Bild (nur Dunkel und Träne) bleibt ganz, wie es gezeichnet ist.
uniform vec4 ink : source_color = vec4(0.10, 0.09, 0.08, 1.0);
// Bilder im Streifen (das letzte wird nicht gefärbt).
uniform float frames = 6.0;

varying vec4 vertex_color;

void vertex() {
	vertex_color = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	float blue = tex.b - tex.r;
	float dark = smoothstep(0.012, 0.024, blue) * (1.0 - smoothstep(0.18, 0.28, lum));
	float warm = smoothstep(0.02, 0.06, -blue);
	float last = step((frames - 1.0) / frames, UV.x);
	float w = (1.0 - dark) * (1.0 - warm) * (1.0 - last);
	vec3 tinted = mix(ink.rgb, vec3(1.0), lum);
	COLOR = vec4(mix(tex.rgb, tinted, w), tex.a) * vertex_color;
}
