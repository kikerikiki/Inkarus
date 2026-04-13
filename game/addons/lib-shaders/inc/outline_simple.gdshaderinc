/*
 * The old, simple outline code (archived, not used in the project)
 */

float get_outline_alpha(sampler2D tex, vec2 uv, vec2 pixel_size, float line_width, int samples) {
	float max_a = 0.0;
	for (int i = 0; i < samples; i++) {
		float angle = float(i) * (6.28318 / float(samples));
		vec2 offset = vec2(cos(angle), sin(angle)) * line_width * pixel_size;
		// We use textureLod with 0.0 to avoid mipmap artifacts on edges
		max_a = max(max_a, textureLod(tex, uv + offset, 0.0).a);
	}
	return max_a;
}

vec4 apply_outline(vec4 base_color, float max_a, vec4 line_color, bool use_fading) {
	float outline_alpha = use_fading ? max_a : step(0.1, max_a);
	// Ensure the outline is only drawn OUTSIDE the base pixel
	outline_alpha = clamp(outline_alpha - base_color.a, 0.0, 1.0);
	vec4 final_outline = vec4(line_color.rgb, outline_alpha * line_color.a);
	return mix(final_outline, base_color, base_color.a);
}
