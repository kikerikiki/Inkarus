/*
 * Shader: Glitch (Group Shader)
 * Applies a digital screen tearing / glitch effect based on noise.
 *
 * Uniforms:
 * - strength: Maximum horizontal UV displacement of the glitch lines.
 * - speed: Frequency of the glitch effect updates over time.
 * - chance: Probability (0.0 to 1.0) of a glitch occurring at any given time step.
 * - height: Min/Max height of the glitch bars (0.0 to 1.0, where 0.05 = 5% of screen height).
 * - count: Min/Max number of stripes that should tear simultaneously.
 * - seed: Randomization seed to vary the noise pattern.
 * - screen_texture: The screen texture used for post-processing sampling.
 */
shader_type canvas_item;
render_mode unshaded;

#include "res://addons/lib-shaders/inc/group_collector.gdshaderinc"
#include "res://addons/lib-shaders/inc/quick_noise.gdshaderinc"

uniform float canvas_scale = 1.0;

uniform float strength : hint_range(0.0, 0.5) = 0.05;
uniform float speed : hint_range(0.0, 50.0) = 10.0;
uniform float chance : hint_range(0.0, 1.0) = 0.05;

uniform vec2 height = vec2(0.02, 0.08);
uniform vec2 count = vec2(2.0, 6.0);
uniform float seed = 0.0;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

void fragment() {
	vec2 uv = SCREEN_UV;
	float time_step = floor(TIME * speed);
	float master_noise = quick_noise(vec2(time_step, seed));
	
	if (master_noise < chance) {
		float current_height = mix(height.x, height.y, quick_noise(vec2(time_step, seed + 1.0)));
		current_height = max(current_height, 0.001); 
		
		float total_slices = 1.0 / current_height;
		float block_id = floor(UV.y * total_slices);
		
		float target_count = mix(count.x, count.y, quick_noise(vec2(time_step, seed + 2.0)));
		float threshold = 1.0 - (target_count / total_slices);
		
		float line_noise = quick_noise(vec2(block_id, time_step));
		
		if (line_noise > threshold) {
			// Zufällige Richtung (-1.0 bis 1.0)
			float shift_dir = (quick_noise(vec2(block_id, time_step + 10.0)) - 0.5) * 2.0; 
			
			uv.x += (strength * 0.2) * shift_dir * canvas_scale;
		}
	}
	
	COLOR = sample_group(screen_texture, uv);
}