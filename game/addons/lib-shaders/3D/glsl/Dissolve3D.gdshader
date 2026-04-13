shader_type spatial;
// unshaded lässt das Feuer leuchten, cull_disabled zeigt Vorder- und Rückseite der Plane
render_mode unshaded, cull_disabled, depth_draw_always;

#include "res://addons/lib-shaders/inc/outline_processor.gdshaderinc"

uniform sampler2D base_texture : source_color; // Das Fahndungsfoto für die Outline
uniform sampler2D noise_tex : repeat_enable;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float flame_range : hint_range(0.0, 1.0) = 0.1;
uniform float burn_over : hint_range(0.0, 64.0) = 0.0;

uniform vec4 color_1 : source_color = vec4(1.0, 0.8, 0.0, 1.0); // Vorhut
uniform vec4 color_2 : source_color = vec4(1.0, 0.0, 0.0, 1.0); // Kern
uniform vec4 color_3 : source_color = vec4(0.3, 0.3, 0.3, 1.0); // Asche

void fragment() {
	vec4 tex = texture(base_texture, UV);
	vec4 noise = texture(noise_tex, UV);
	
	float adjusted_threshold = progress * (1.0 + flame_range * 2.0) - flame_range;
	
	if (noise.r < adjusted_threshold) {
		discard;
	} else if (noise.r < adjusted_threshold + flame_range) {
		float t = smoothstep(0.0, 1.0, (noise.r - adjusted_threshold) / flame_range);
		
		vec4 flame_color;
		// 1 -> 2 -> 3 zeitliche Logik
		if (t > 0.5) {
			flame_color = mix(color_2, color_1, (t - 0.5) * 2.0);
		} else {
			flame_color = mix(color_3, color_2, t * 2.0);
		}
		
		float allowed_flame_area = tex.a;
		
		if (burn_over > 0.0) {
			// Wir berechnen die virtuelle Pixelgröße der 3D-Textur
			vec2 tex_size = vec2(textureSize(base_texture, 0));
			vec2 ps = 1.0 / tex_size;
			
			float expanded_mask = sample_density_fading(base_texture, UV, ps, burn_over);
			allowed_flame_area = max(tex.a, expanded_mask);
		}
		
		float flame_wisps = pow(noise.r, 2.0) * 2.5 * allowed_flame_area;
		float final_alpha = mix(flame_wisps, tex.a, t);
		
		// Der Türsteher für unsichtbare Pixel
		if (final_alpha < 0.01) {
			discard;
		}
		
		ALBEDO = flame_color.rgb;
		ALPHA = clamp(final_alpha, 0.0, 1.0) * flame_color.a;
	} else {
		discard;
	}
}