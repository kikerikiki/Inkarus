/*
 * Shader: Outline Item (Item Shader)
 * Draws a colored outline around a single local sprite or texture.
 *
 * Uniforms:
 * - color: The color and opacity of the outline.
 * - width: The thickness of the outline in pixels.
 * - use_fading: If true, renders a soft anti-aliased edge; if false, renders a hard pixel-perfect edge.
 */
shader_type canvas_item;

#include "res://addons/lib-shaders/inc/outline_processor.gdshaderinc"

uniform float canvas_scale = 1.0;

uniform vec4 color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float width : hint_range(0.0, 50.0) = 2.0;
uniform bool use_fading = true;

void fragment() {
	vec4 base_col = texture(TEXTURE, UV);
	
	if (base_col.a > 0.99) {
		COLOR = base_col;
	} else {
		float mask_alpha;
		vec2 ps = vec2(dFdx(UV.x), dFdy(UV.y)) * canvas_scale;
		if (abs(ps.x) < 0.000001) ps = TEXTURE_PIXEL_SIZE;
		
		if (use_fading) {
			mask_alpha = sample_density_fading(TEXTURE, UV, ps, width);
		} else {
			mask_alpha = sample_hard_mask(TEXTURE, UV, ps, width, 1, 16);
		}
		COLOR = apply_composite(base_col, mask_alpha, color, !use_fading);
	}
}