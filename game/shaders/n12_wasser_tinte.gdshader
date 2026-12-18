shader_type canvas_item;

// Lauf N12 W (A3c): mit Tinte gefülltes Wasser. Dieselbe gemalte Fläche wie wasser.png der Welt, in `ui_tinte`
// eingefärbt: Die Helligkeit des Bildes bleibt als Maserung, die Farbe ist die der Tinte.
uniform vec4 tinte : source_color = vec4(0.27, 0.3, 0.43, 1.0);
uniform float hell = 1.15;
uniform float grund = 0.55;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(clamp(tinte.rgb * (grund + hell * l), 0.0, 1.0), c.a * COLOR.a);
}
