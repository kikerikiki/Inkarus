shader_type canvas_item;

// Lauf N16 E: Der große Koi liegt halb im Wasser. Unter der Wasserlinie ist er zu 25 % blau getönt, an der Linie
// läuft um den Rücken eine feine helle Wellenkante (matt), und über die Beckenwände ragt nichts. Reine Darstellung.
// ox, sx: Versatz und Spiegelung des Bildes; clip_*: die Wände, alles relativ zur Knotenmitte des Koi.
uniform float ox = 0.0;
uniform float sx = 1.0;
uniform float clip_left = -100000.0;
uniform float clip_right = 100000.0;
uniform float line_y = 0.0;
uniform float still_wave = 0.0;
uniform vec4 water : source_color = vec4(0.17, 0.37, 0.56, 1.0);
uniform vec4 foam : source_color = vec4(0.89, 0.95, 0.97, 1.0);

varying vec2 p;
varying vec4 tint;

void vertex() {
	p = vec2(ox + VERTEX.x * sx, VERTEX.y);
	tint = COLOR;
}

void fragment() {
	vec4 c = COLOR;
	float t = TIME * (1.0 - still_wave);
	float wave = line_y + 0.8 * sin(p.x * 0.23 - t * 3.0) + 0.45 * sin(p.x * 0.57 + t * 2.1);
	c.rgb = mix(c.rgb, water.rgb, 0.25 * smoothstep(wave - 0.6, wave + 0.6, p.y));
	// Die Kante reicht ein paar Punkte über den Umriss hinaus, damit sie ihn umfließt.
	vec2 du = vec2(TEXTURE_PIXEL_SIZE.x * 4.0, 0.0);
	float near = max(texture(TEXTURE, UV).a, max(texture(TEXTURE, UV + du).a, texture(TEXTURE, UV - du).a));
	float edge = (1.0 - smoothstep(0.55, 1.5, abs(p.y - wave))) * near * 0.85 * tint.a;
	c.rgb = mix(c.rgb, foam.rgb, edge / max(edge + c.a * (1.0 - edge), 0.001));
	c.a = edge + c.a * (1.0 - edge);
	if (p.x < clip_left || p.x > clip_right) {
		c.a = 0.0;
	}
	COLOR = c;
}
