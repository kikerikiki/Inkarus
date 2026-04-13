/*
 * Shader: Bevel / Emboss (Post-Processing / Group)
 * Adds a directional inner highlight and shadow to the edges of grouped items.
 *
 * Uniforms:
 * - light_dir: A normalized vector pointing towards the light source.
 * - highlight_color: The color and base opacity of the light-facing edge.
 * - shadow_color: The color and base opacity of the edge facing away from the light.
 * - thickness: The width of the bevel edge in pixels.
 * - inner_distance: The inset distance of the bevel from the actual object bounds.
 * - intensity: A multiplier for the overall visibility of the effect.
 * - use_shadow: If false, only the highlight is rendered.
 * - screen_texture: The screen texture used for post-processing sampling.
 */
shader_type canvas_item;
render_mode unshaded;

#include "res://addons/lib-shaders/inc/group_collector.gdshaderinc"

uniform float canvas_scale = 1.0;

uniform vec2 light_uv = vec2(0.5, 0.5);
uniform bool is_point_light = false;
uniform vec2 manual_dir = vec2(-0.707, -0.707);

uniform vec4 light_color : source_color = vec4(1.0, 1.0, 1.0, 0.8);
uniform vec4 shadow_color : source_color = vec4(0.0, 0.0, 0.0, 0.8);

uniform float light_radius = 1920.0;
uniform float thickness : hint_range(0.0, 100.0) = 4.0;
uniform float inner_distance : hint_range(0.0, 100.0) = 0.0;
uniform float intensity : hint_range(0.0, 10.0) = 1.0;
uniform bool use_shadow = true;
uniform int softness : hint_range(1, 16) = 4;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

float get_bevel_mask(sampler2D tex, vec2 uv, vec2 dir, float thick, float inner, vec2 ps, int steps) {
	float total_alpha_gap = 0.0;
	float adj_thick = thick * canvas_scale;
	float adj_inner = inner * canvas_scale;
	
	for (int i = 1; i <= steps; i++) {
		float fraction = float(i) / float(steps);
		float dist = adj_inner + (fraction * adj_thick);
		float sample_a = textureLod(tex, uv + (dir * dist * ps), 0.0).a;
		total_alpha_gap += (1.0 - sample_a);
	}
	return total_alpha_gap / float(steps);
}

void fragment() {
	vec4 base_color = sample_group(screen_texture, SCREEN_UV);
	if (base_color.a > 0.001) base_color.rgb /= base_color.a;

	if (base_color.a < 0.01) {
		COLOR = vec4(0.0);
	} else {
		vec2 ps = SCREEN_PIXEL_SIZE;
		vec2 dir;
		float falloff = 1.0;
		
		if (is_point_light) {
			// SPOTLIGHT LOGIK
			vec2 diff = light_uv - SCREEN_UV;
			vec2 uv_dist_vec = diff;
			uv_dist_vec.x *= (ps.y / ps.x);
			float pixel_dist = length(uv_dist_vec) / length(ps);
			
			falloff = clamp(1.0 - (pixel_dist / (light_radius * canvas_scale)), 0.0, 1.0);
			dir = normalize(diff);
		} else {
			// SUNLIGHT LOGIK
			dir = manual_dir;
			falloff = 1.0; // Sonnenlicht ist überall gleich stark
		}

		float current_thick = thickness * falloff;
		float hl_mask = get_bevel_mask(screen_texture, SCREEN_UV, dir, current_thick, inner_distance, ps, softness);
		
		float sh_mask = 0.0;
		if (use_shadow) {
			sh_mask = get_bevel_mask(screen_texture, SCREEN_UV, -dir, current_thick, inner_distance, ps, softness);
		}
		
		vec3 final_rgb = base_color.rgb;
		float hl_strength = hl_mask * light_color.a * intensity * falloff;
		float sh_strength = sh_mask * shadow_color.a * intensity * falloff;
		
		final_rgb = mix(final_rgb, light_color.rgb, hl_strength);
		final_rgb = mix(final_rgb, shadow_color.rgb, sh_strength);
		
		COLOR = vec4(final_rgb, base_color.a);
	}
}
