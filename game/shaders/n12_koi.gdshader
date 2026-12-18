shader_type canvas_item;

// Lauf N12 W (D3): Der gemalte Koi schwimmt. Reine Darstellung, nur TIME: Die Schwanzflosse schlägt um
// +-tail_deg (Periode tail_period), der ganze Fisch zieht in seiner Zelle ein Stück vor und zurück und
// dreht sich dabei um (Stauchung durch Null). Der Fisch ist dafür auf `groesse` verkleinert, damit er mit
// dem Ausschlag nie über die Zelle (das Wasserfeld) hinausragt; der Rücken bleibt an seiner Linie, auf der das
// Echo steht. `ruhe` = 1 ("Bewegung reduzieren"): das Bild unverändert und still.
uniform float ruhe = 0.0;
uniform float phase = 0.0;
uniform float groesse = 0.82;
uniform float ausschlag = 0.034;        // in Bildbreiten: 0,05 Zellen
uniform float tail_deg = 12.0;
uniform float tail_period = 0.9;
uniform float zyklus = 6.4;
uniform vec2 drehpunkt = vec2(0.5, 0.33);
uniform vec2 gelenk = vec2(0.375, 0.49);

void fragment() {
	vec2 uv = UV;
	if (ruhe < 0.5) {
		float t = mod(TIME + phase * zyklus, zyklus);
		float off = 0.0;
		float f = 1.0;
		if (t < 4.4) {
			float k = t / 4.4;
			off = mix(-1.0, 1.0, k * k * (3.0 - 2.0 * k));
		} else if (t < 4.8) {
			off = 1.0;
			f = cos(PI * (t - 4.4) / 0.4);
		} else if (t < 6.0) {
			float k = (t - 4.8) / 1.2;
			off = mix(1.0, -1.0, k * k * (3.0 - 2.0 * k));
			f = -1.0;
		} else {
			off = -1.0;
			f = -cos(PI * (t - 6.0) / 0.4);
		}
		float fa = max(abs(f), 0.1) * (f < 0.0 ? -1.0 : 1.0);
		vec2 l = uv - drehpunkt;
		l.x = (l.x - off * ausschlag) / (groesse * fa);
		l.y = l.y / groesse;
		vec2 s = drehpunkt + l;
		// Biegung nur hinter dem Drehpunkt am Schwanzansatz (gelenk.x), stetig: der Winkel wächst mit dem Abstand von
		// 0 an bis tail_deg am Schwanzende (u = 0,3); vor dem Gelenk (Leib, Rückenflosse) bewegt sich nichts.
		float a = radians(tail_deg) * sin(TIME * TAU / tail_period + phase * 5.0);
		float u = max(gelenk.x - s.x, 0.0);
		s.y -= tan(a) * u * u / 0.6;
		// ein wenig Schlängeln im Leib
		s.y += sin(s.x * 24.0 - TIME * 5.0 + phase * 3.0) * 0.004 * (1.0 - smoothstep(0.1, 0.6, s.x));
		uv = s;
	}
	vec4 c = texture(TEXTURE, uv);
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		c.a = 0.0;
	}
	COLOR = c * COLOR;
}
