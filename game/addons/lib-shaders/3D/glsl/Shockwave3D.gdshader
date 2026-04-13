shader_type spatial;
// cull_front ist ein alter Trick für Volumen-Shader. 
// Es rendert die *Rückseiten* unseres Träger-Meshes.
// So können wir die Kamera *in* das Träger-Mesh stellen und sehen den Effekt trotzdem!
render_mode unshaded, depth_draw_never, cull_front, depth_test_disabled;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

uniform vec4 wave_pos_active[16];
uniform float wave_progress[16];

uniform float max_size = 20.0;
uniform float thickness = 2.0;
uniform float force = 0.1;
uniform float speed_fading = 0.1;
uniform vec4 wave_color : source_color = vec4(1.0, 1.0, 1.0, 0.1);

void vertex() {
	// Nichts zu tun hier. Das Mesh dient nur als Leinwand.
}

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).x;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
	vec4 view_pos = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	view_pos.xyz /= view_pos.w;
	vec3 world_pos = (INV_VIEW_MATRIX * vec4(view_pos.xyz, 1.0)).xyz;

	vec2 total_distortion = vec2(0.0);
	float total_alpha = 0.0;
	// NEU: Wir sammeln die Sichtbarkeit der Wellen-Farbe
	float total_color_mix = 0.0; 

	for (int i = 0; i < 16; i++) {
		if (wave_pos_active[i].w > 0.5) {
			vec3 epicenter = wave_pos_active[i].xyz;
			float progress = wave_progress[i];
			
			float dist = distance(world_pos, epicenter);
			float current_radius = max_size * mix(progress, 1.0 - pow(1.0 - progress, 3.0), speed_fading);
			
			float half_thick = thickness * 0.5;
			float diff = dist - current_radius; 
			
			if (abs(diff) < half_thick) {
				float normalized_pos = diff / half_thick;
				float ring_profile = sqrt(max(0.0, 1.0 - normalized_pos * normalized_pos));
				
				vec3 dir_world = normalize(world_pos - epicenter);
				vec3 dir_view = (VIEW_MATRIX * vec4(dir_world, 0.0)).xyz;
				
				float current_force = force * (1.0 - progress);
				
				total_distortion += dir_view.xy * ring_profile * normalized_pos * current_force;
				total_alpha = max(total_alpha, ring_profile);
				
				// NEU: Die Farbe ist in der Mitte des Rings (ring_profile = 1.0) am stärksten.
				// Sie fadet aus, je weiter die Welle sich ausdehnt (1.0 - progress).
				total_color_mix += ring_profile * wave_color.a * (1.0 - progress);
			}
		}
	}

	vec2 distorted_uv = SCREEN_UV + total_distortion;
	vec3 screen_color = texture(screen_texture, distorted_uv).rgb;
	
	// NEU: Wir mischen die weiße/bläuliche Wolke über die Verzerrung
	ALBEDO = mix(screen_color, wave_color.rgb, clamp(total_color_mix, 0.0, 1.0));
	ALPHA = total_alpha;
}