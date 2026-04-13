shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, unshaded;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);

uniform float speed : hint_range(0.0, 10.0) = 2.0;
uniform float strength : hint_range(0.0, 100.0) = 5.0;
uniform float waves : hint_range(1.0, 50.0) = 4.0;
uniform int alignment = 0; 
uniform float flow_speed = 0.0;
uniform float random_phase = 0.0;

// --- DIE META-EBENE (TIEFEN-MESSUNG) ---
uniform bool use_depth_fade = false;
uniform float water_surface_y = 0.0;
uniform float max_depth : hint_range(0.1, 100.0) = 10.0;
uniform vec4 deep_water_color : source_color = vec4(0.05, 0.2, 0.4, 1.0);

// Transportiert die Welt-Höhe vom Vertex- zum Fragment-Shader
varying float world_y;

void vertex() {
	// Wo genau auf der Welt befindet sich dieser Punkt des Fisches?
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float internal_strength = strength * 0.01; 
	vec2 uv = UV;
	float freq = waves * 6.28318;
	float w;
	vec2 displacement_dir;
	
	float t = (TIME * speed) + random_phase;

	if (alignment == 0) {
		float wave1 = sin(uv.y * freq + t);
		float wave2 = sin(uv.y * freq * 1.45 - t * 0.6) * 0.4;
		float wave3 = cos(uv.y * freq * 2.1 + t * 1.1) * 0.2;
		w = wave1 + wave2 + wave3;
		displacement_dir = vec2(1.0, 0.0);
	} else {
		float shift_x = uv.x - (flow_speed * 0.01 * TIME); 
		float wave_a = sin(shift_x * freq + t);
		float wave_b = cos(shift_x * freq * 0.76 - t * 0.45);
		float wave_c = sin(shift_x * freq * 1.33 + t * 0.7) * 0.4;
		float noise = sin(shift_x * freq * 2.1 - t * 0.8) * 0.5 + 0.5;
		w = mix(wave_a + wave_c, wave_b, noise);
		displacement_dir = vec2(0.0, 1.0);
	}
	
	float submerged_factor = 1.0;
	if (use_depth_fade) {
		// smoothstep(Oberkante, Unterkante, Aktuelle_Position)
		// +0.02 und -0.02 erzeugen eine weiche 4cm Übergangszone an der Wasserlinie
		// Alles über +0.02 wird zu 0.0, alles unter -0.02 wird zu 1.0
		submerged_factor = smoothstep(water_surface_y + 0.02, water_surface_y - 0.02, world_y);
	}
	
	// Die Verzerrung wird gnadenlos mit dem Faktor multipliziert.
	// Über Wasser = keine Verzerrung. Unter Wasser = volle Verzerrung.
	vec2 displacement = uv + (displacement_dir * w * internal_strength * submerged_factor);
	vec4 tex = texture(albedo_texture, displacement);
	
	vec3 final_albedo = tex.rgb * tint.rgb;
	float final_alpha = tex.a * tint.a;
	
	// --- DIE TIEFEN-EXEKUTION ---
	if (use_depth_fade) {
		// Wie tief sind wir wirklich? (max(0.0, ...) verhindert Fehler, falls Fisch ÜBER Wasser springt)
		float depth = max(0.0, water_surface_y - world_y);
				
		// 0.0 = an der Oberfläche, 1.0 = auf maximaler Tiefe verschollen
		float depth_factor = clamp(depth / max_depth, 0.0, 1.0);
		
		// Fisch wird farblich ans tiefe Wasser angepasst (er wird blauer/dunkler)
		final_albedo = mix(final_albedo, deep_water_color.rgb, depth_factor);
		
		// Fisch löst sich im trüben Wasser auf
		final_alpha *= (1.0 - depth_factor);
	}
	
	ALBEDO = final_albedo;
	ALPHA = final_alpha;
	ALPHA_SCISSOR_THRESHOLD = 0.01; // Etwas weicherer Scissor für das Fade-Out
}