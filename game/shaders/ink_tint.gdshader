shader_type canvas_item;

// Färbt Tinte ein: dunkle Pixel nehmen die Skin-Farbe an, helle bleiben
// hell. So tragen die schwarzen Inky-Grafiken jede Farbe ohne neue Sprites.
// `wash` hellt zusätzlich auf (nasses Echo). Die normale Modulation (Blässe
// beim Tintenverbrauch, Ausblenden) wirkt unverändert obendrauf.
uniform vec4 ink : source_color = vec4(0.10, 0.09, 0.08, 1.0);
uniform float wash : hint_range(0.0, 1.0) = 0.0;

varying vec4 vertex_color;

void vertex() {
	// COLOR enthält im Fragment schon die Textur; die reine Modulation
	// (Blässe, Ausblenden) wird hier abgegriffen.
	vertex_color = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 tinted = mix(ink.rgb, vec3(1.0), lum);
	tinted = mix(tinted, vec3(1.0), wash);
	COLOR = vec4(tinted, tex.a) * vertex_color;
}
