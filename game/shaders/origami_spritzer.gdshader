shader_type canvas_item;

// Lauf N19: der Farbspritzer beim Wurf von Gefaltete Hoffnung. Form und Deckkraft kommen unverändert aus dem Streifen
// `spritzer_wurf`, gefüllt ist er mit den Papierfarben des Tropfens (Lila und Blau, dieselben acht Töne wie in
// tools/dev/n18b_wurf_anim.py) in kleinen Dreiecken, außen mit dunkler Papierkante.
uniform float facette = 10.0;   // Kantenlänge eines Dreiecks in Bildpunkten des Streifens

varying vec4 modul;

void vertex() {
	modul = COLOR;
}

vec3 papier(int i) {
	if (i == 0) { return vec3(232.0, 221.0, 243.0) / 255.0; }
	if (i == 1) { return vec3(203.0, 180.0, 215.0) / 255.0; }
	if (i == 2) { return vec3(152.0, 178.0, 191.0) / 255.0; }
	if (i == 3) { return vec3(138.0, 110.0, 168.0) / 255.0; }
	if (i == 4) { return vec3(118.0, 98.0, 156.0) / 255.0; }
	if (i == 5) { return vec3(186.0, 162.0, 204.0) / 255.0; }
	if (i == 6) { return vec3(222.0, 208.0, 236.0) / 255.0; }
	return vec3(168.0, 190.0, 201.0) / 255.0;
}

void fragment() {
	float a = texture(TEXTURE, UV).a;
	// Dreiecksraster: gescherte Quadrate, jedes an der Diagonale geteilt
	vec2 p = UV / TEXTURE_PIXEL_SIZE / facette;
	p = vec2(p.x - p.y * 0.577, p.y * 1.155);
	vec2 zelle = floor(p);
	vec2 rest = p - zelle;
	float halb = step(1.0, rest.x + rest.y);
	float h = fract(sin(dot(vec3(zelle, halb), vec3(12.99, 78.23, 37.72))) * 4375.85);
	// die beiden hellsten Töne nur selten, sonst geht der Spritzer auf hellem Papier unter
	int ton = int(floor(h * 11.999));
	vec3 c = papier(ton < 8 ? ton : (ton == 8 ? 3 : (ton == 9 ? 4 : (ton == 10 ? 5 : 2))));
	// Kante: dort, wo der Spritzer nach außen endet
	vec2 e = TEXTURE_PIXEL_SIZE * 1.6;
	float innen = min(min(texture(TEXTURE, UV + vec2(e.x, 0.0)).a, texture(TEXTURE, UV - vec2(e.x, 0.0)).a),
			min(texture(TEXTURE, UV + vec2(0.0, e.y)).a, texture(TEXTURE, UV - vec2(0.0, e.y)).a));
	c = mix(vec3(0.36, 0.30, 0.47), c, smoothstep(0.05, 0.6, innen));
	COLOR = vec4(c, a) * modul;
}
