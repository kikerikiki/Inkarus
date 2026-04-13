/*
 * Shader: Vignette (Post-Processing)
 * Creates a dark (or colored) fade around the edges of the screen.
 *
 * Uniforms:
 * - vignette_color: The color of the vignette edge (usually black).
 * - inner_radius: The size of the clear, unaffected center area.
 * - fade_width: The thickness of the soft gradient edge.
 * - keep_aspect: If true, the vignette follows the screen aspect ratio (oval). If false, it enforces a perfect circle.
 * - aspect_ratio: Passed by GDScript to keep the vignette perfectly circular.
 */
shader_type canvas_item;
render_mode unshaded;

uniform float canvas_scale = 1.0;

uniform vec4 vignette_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float inner_radius : hint_range(-1.0, 2.0) = 0.5;
uniform float fade_width : hint_range(0.0, 2.0) = 0.5;
uniform float outer_alpha : hint_range(0.0, 1.0) = 1.0;
uniform bool keep_aspect = false;
uniform float aspect_ratio = 1.0;

void fragment() {
	vec2 uv = UV;
	
	if (!keep_aspect) {
		// force circular shape
		uv.x = (uv.x - 0.5) * aspect_ratio + 0.5;
	}
	
	float dist = distance(uv, vec2(0.5, 0.5));
	float v = smoothstep(inner_radius, inner_radius + fade_width, dist);
	COLOR = vignette_color;
	COLOR.a *= v * outer_alpha;
}