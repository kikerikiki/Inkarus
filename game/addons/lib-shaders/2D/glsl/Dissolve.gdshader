shader_type canvas_item;

// Dein Outline-Prozessor - ein verdammt gutes Werkzeug!
#include "res://addons/lib-shaders/inc/outline_processor.gdshaderinc"

uniform float canvas_scale = 1.0;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable;
uniform vec2 noise_scale = vec2(1.0, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float flame_range : hint_range(0.0, 1.0) = 0.1;

uniform vec4 color_1 : source_color = vec4(1.0, 0.8, 0.0, 1.0); 
uniform vec4 color_2 : source_color = vec4(1.0, 0.0, 0.0, 1.0); 
uniform vec4 color_3 : source_color = vec4(0.3, 0.3, 0.3, 1.0); 

// NEU: Wie viele Pixel darf das Feuer organisch über den Rand schlagen?
uniform float burn_over : hint_range(0.0, 64.0) = 0.0;

void fragment() {
	float safe_scale = max(0.001, canvas_scale);
	vec2 ps = SCREEN_PIXEL_SIZE * safe_scale;
	vec4 tex = texture(screen_texture, SCREEN_UV);
	vec2 noise_uv = UV * noise_scale;
    vec4 noise = texture(noise_tex, noise_uv);
	
	float adjusted_threshold = progress * (1.0 + flame_range * 2.0) - flame_range;
	
	if (noise.r < adjusted_threshold) {
		COLOR = vec4(0.0);
	} else if (noise.r < adjusted_threshold + flame_range) {
		float t = smoothstep(0.0, 1.0, (noise.r - adjusted_threshold) / flame_range);
		
		vec4 flame_color;
		if (t > 0.5) {
			flame_color = mix(color_2, color_1, (t - 0.5) * 2.0);
		} else {
			flame_color = mix(color_3, color_2, t * 2.0);
		}

		// --- DIE NEUE OUTLINE-BRENNZONE ---
		float allowed_flame_area = tex.a;
		
		if (burn_over > 0.0) {
			// Wir scannen das Umfeld des Sprites. 
			// Dies gibt uns einen weichen Gradienten, der exakt der Form des Sprites folgt!
			float expanded_mask = sample_density_fading(screen_texture, SCREEN_UV, ps, burn_over);
			
			// Die Brennzone ist das Original-Sprite PLUS die ausgefadete Outline-Maske
			allowed_flame_area = max(tex.a, expanded_mask);
		}
		
		// Die Flammen reißen auf (wisps), werden aber durch unsere neue Maske hart oder sanft erwürgt
		float flame_wisps = pow(noise.r, 2.0) * 2.5 * allowed_flame_area; 
		
		// final_alpha mischt das züngelnde Feuer (außen/verbrannt) mit dem massiven Sprite (innen/unverbrannt)
		float final_alpha = mix(flame_wisps, tex.a, t);
		
		COLOR = vec4(flame_color.rgb, clamp(final_alpha, 0.0, 1.0) * flame_color.a);
	} else {
		COLOR = tex;
	}
}