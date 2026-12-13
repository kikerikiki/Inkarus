shader_type canvas_item;

// Skin-Wechsel (Lauf S1, Strang 4), Schritt 1: der alte Inky wird von oben nach
// unten wegradiert. Das Standbild liegt in Inky-Koordinaten: `ty` ist der Anteil
// der Figurhöhe von der Kapuzenspitze (0) bis zu den Füßen (1), `xn` der Abstand
// von der Mitte in Figurhöhen. Die Front liegt bei `front` und neigt sich mit
// `tilt` um den Gummi bei `ex`. Wo radiert ist, bleibt nur ein blasser Schemen
// (`ghost`, 0..1), der in Schritt 2 verschwindet.

uniform vec2 box_px = vec2(640.0, 576.0);
uniform float feet_px = 45.0;
uniform float fig_px = 320.0;
uniform float front = -0.2;
uniform float tilt = 0.0;
uniform float ex = 0.0;
uniform float ghost = 1.0;
uniform vec4 ghost_col : source_color = vec4(0.945, 0.93, 0.9, 1.0);

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float ty = (UV.y * box_px.y - (box_px.y - feet_px)) / fig_px + 1.0;
	float xn = (UV.x * box_px.x - box_px.x * 0.5) / fig_px;
	float edge = front + tilt * (xn - ex) + 0.006 * sin(xn * 53.0 + ty * 31.0);
	float keep = smoothstep(edge - 0.008, edge + 0.008, ty);
	vec3 rgb = mix(ghost_col.rgb, t.rgb, keep);
	float a = t.a * mix(ghost * 0.24, 1.0, keep);
	COLOR = vec4(rgb, a);
}
