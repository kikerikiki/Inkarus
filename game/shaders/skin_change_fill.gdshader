shader_type canvas_item;

// Skin-Wechsel (Lauf S1, Strang 4), Schritt 4: der neue Skin füllt die Figur von
// oben nach unten mit Schraffurstrichen. Koordinaten wie skin_change_erase:
// `ty` 0 = Kapuzenspitze, 1 = Füße. Hinter der Front (oben) ist die Figur voll
// da; in einem Band davor stehen schräge Striche, die zur Füllung hin dicker
// werden.

uniform vec2 box_px = vec2(640.0, 576.0);
uniform float feet_px = 45.0;
uniform float fig_px = 320.0;
uniform float front = -0.2;
uniform float tilt = 0.0;
uniform float ex = 0.0;
uniform float band = 0.1;
uniform float stripes = 30.0;

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float ty = (UV.y * box_px.y - (box_px.y - feet_px)) / fig_px + 1.0;
	float xn = (UV.x * box_px.x - box_px.x * 0.5) / fig_px;
	float edge = front + tilt * (xn - ex);
	float d = edge - ty;
	float cover = 0.0;
	if (d >= band) {
		cover = 1.0;
	} else if (d > 0.0) {
		float s = fract((xn * 0.9 + ty) * stripes);
		cover = 1.0 - smoothstep(d / band - 0.05, d / band + 0.05, s);
	}
	COLOR = vec4(t.rgb, t.a * cover);
}
