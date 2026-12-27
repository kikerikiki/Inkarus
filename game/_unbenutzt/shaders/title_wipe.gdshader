shader_type canvas_item;

// Zieht ein Bild mit weicher, leicht unregelmäßiger Kante auf, wie nasse
// Tinte: entlang x (Unterzeile schreibt sich) oder y (Rinnsale der Lache).

uniform float wipe = 1.0;            // 0 .. 1
uniform bool vertical = false;
uniform float softness = 0.05;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float along = vertical ? UV.y : UV.x;
	float across = vertical ? UV.x : UV.y;
	float ragged = (sin(across * 37.0) + sin(across * 91.0 + 1.7)) * 0.012;
	float edge = wipe * (1.0 + softness + 0.03);
	tex.a *= 1.0 - smoothstep(edge - softness, edge, along + ragged + 0.024);
	COLOR = tex * COLOR;
}
