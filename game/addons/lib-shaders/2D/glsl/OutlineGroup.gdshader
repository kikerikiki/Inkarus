/*
 * Shader: Outline Group (Group Shader)
 * Draws a colored outline around a merged group of canvas items.
 *
 * Uniforms:
 * - color: The color and opacity of the outline.
 * - width: The thickness of the outline in pixels.
 * - use_fading: If true, renders a soft anti-aliased edge; if false, renders a hard pixel-perfect edge.
 * - screen_texture: The screen texture used for post-processing sampling.
 */
shader_type canvas_item;
render_mode unshaded;

#include "res://addons/lib-shaders/inc/group_collector.gdshaderinc"
#include "res://addons/lib-shaders/inc/outline_processor.gdshaderinc"

uniform float canvas_scale = 1.0;

uniform vec4 color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float width : hint_range(0.0, 50.0) = 2.0;
uniform bool use_fading = true;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

void fragment() {
	float safe_scale = max(0.001, canvas_scale);
	vec2 ps = SCREEN_PIXEL_SIZE * safe_scale;
	vec4 base_col = sample_group(screen_texture, SCREEN_UV);
	
	if (base_col.a > 0.99) {
		COLOR = base_col;
	} else {
		float mask_alpha;
		
		if (use_fading) {
			mask_alpha = sample_density_fading(screen_texture, SCREEN_UV, ps, width);
		} else {
			mask_alpha = sample_hard_mask(screen_texture, SCREEN_UV, ps, width, 1, 16);
		}
		COLOR = apply_composite(base_col, mask_alpha, color, !use_fading);
	}
}