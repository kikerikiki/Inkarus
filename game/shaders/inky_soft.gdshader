shader_type canvas_item;

// Lauf T6, B2, Welt 5: Inkys Rand ist weich. Wie ink_tint.gdshader (dunkle Pixel
// nehmen die Skin-Farbe an, helle bleiben hell; `tint` 0 = Stil-Skins mit
// fertigen Farben), dazu ein weicher Rand von `soft` Bildpixeln (1,5): Die
// Deckkraft wird über einen Kranz aus Nachbarpixeln gemittelt, die Farbe nur
// aus Pixeln, die da sind.
uniform vec4 ink : source_color = vec4(0.10, 0.09, 0.08, 1.0);
uniform float tint : hint_range(0.0, 1.0) = 1.0;
uniform float soft = 1.5;

varying vec4 vertex_color;

void vertex() {
	vertex_color = COLOR;
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * soft;
	vec4 c = texture(TEXTURE, UV);
	float asum = c.a * 2.0;
	vec3 csum = c.rgb * c.a * 2.0;
	float w = 2.0;
	for (int i = 0; i < 8; i++) {
		float ang = float(i) * 0.785398;
		vec2 o = vec2(cos(ang), sin(ang)) * px;
		vec4 s = texture(TEXTURE, UV + o);
		asum += s.a;
		csum += s.rgb * s.a;
		w += 1.0;
	}
	float a = asum / w;
	vec3 rgb = csum / max(asum, 0.0001);
	float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
	vec3 tinted = mix(ink.rgb, vec3(1.0), lum);
	tinted = mix(rgb, tinted, tint);
	COLOR = vec4(tinted, a) * vertex_color;
}
