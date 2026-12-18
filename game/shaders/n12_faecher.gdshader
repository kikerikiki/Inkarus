shader_type canvas_item;

// Lauf N12 W (C2): Der Fächer schwenkt dauerhaft um seinen Drehpunkt (Nullpunkt des Nodes) um +-amp_deg
// in `periode` Sekunden. Nur TIME, kein Neuzeichnen. `ruhe` = 1 ("Bewegung reduzieren"): steht still.
uniform float amp_deg = 8.0;
uniform float periode = 1.2;
uniform float ruhe = 0.0;

void vertex() {
	if (ruhe < 0.5) {
		float a = radians(amp_deg) * sin(TIME * TAU / periode);
		float c = cos(a);
		float s = sin(a);
		VERTEX = vec2(c * VERTEX.x - s * VERTEX.y, s * VERTEX.x + c * VERTEX.y);
	}
}
