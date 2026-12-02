shader_type canvas_item;

// Färbt Tinte ein: dunkle Pixel nehmen die Skin-Farbe an, helle bleiben
// hell. So tragen die schwarzen Inky-Grafiken jede Farbe ohne neue Sprites.
// Die normale Modulation (Blässe beim Tintenverbrauch, Ausblenden) wirkt
// unverändert obendrauf.
uniform vec4 ink : source_color = vec4(0.10, 0.09, 0.08, 1.0);
// Anteil der Einfärbung: 1 = volle Skin-Farbe (Inky, nasse Tinte), 0 = die
// Grafik unverändert. Dazwischen liegen nur die Bilder, in denen ein Echo
// trocknet oder wieder nass wird (Skin-Farbe <-> Grau).
uniform float tint : hint_range(0.0, 1.0) = 1.0;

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
	tinted = mix(tex.rgb, tinted, tint);
	COLOR = vec4(tinted, tex.a) * vertex_color;
}
