shader_type canvas_item;

// Echo in Skin-Farbe. Nasse Tinte färbt sich wie ink_tint (dunkel -> Skin-
// Farbe), getrocknete ist ein gedeckter Ton: die Graustufe bleibt, der
// Farbton kommt dazu, etwas aufgehellt. Der papierhelle Rand und die Augen bleiben hell, Kante
// und Risse dunkel. Dazwischen liegen nur die Bilder, in denen es trocknet.
uniform vec4 ink : source_color = vec4(0.10, 0.09, 0.08, 1.0);
// Farbton des trockenen Echos (Weiß = unverändertes Grau).
uniform vec4 dry : source_color = vec4(1.0);
// 1 = nass, 0 = trocken. Fest je Material, nichts läuft.
uniform float wetness : hint_range(0.0, 1.0) = 0.0;

varying vec4 vertex_color;

void vertex() {
	vertex_color = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 wet = mix(ink.rgb, vec3(1.0), lum);
	vec3 hue = dry.rgb / max(dot(dry.rgb, vec3(0.299, 0.587, 0.114)), 0.01);
	vec3 dried = mix(tex.rgb * hue * 1.25, tex.rgb, smoothstep(0.55, 0.75, lum));
	COLOR = vec4(mix(dried, wet, wetness), tex.a) * vertex_color;
}
