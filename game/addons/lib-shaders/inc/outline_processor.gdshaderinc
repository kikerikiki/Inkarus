
// =========================================================================
// SAMPLES (unified geometry logic)
// =========================================================================
float sample_hard_mask(sampler2D tex, vec2 uv, vec2 ps, float width, int rings, int base_samples) {
	float max_a = 0.0;
	// We only need one ring for max_a
	for (int i = 0; i < base_samples; i++) {
		float angle = float(i) * (6.28318 / float(base_samples));
		vec2 offset = vec2(cos(angle), sin(angle)) * width * ps;
		max_a = max(max_a, textureLod(tex, uv + offset, 0.0).a);
	}
	return max_a;
}

// copied this from the old gamemaker shader... I can't write this again!
float sample_density_fading(sampler2D tex, vec2 uv, vec2 ps, float width) {
	float hits = 0.0;
	float total_samples = 0.0;
	int rings = clamp(int(width / 2.5) + 1, 1, 5);
	for (int r = 1; r <= rings; r++) {
		float current_width = width * (float(r) / float(rings));
		int samples = 8 + (r * 4);
		for (int i = 0; i < samples; i++) {
			float angle = float(i) * (6.28318 / float(samples));
			vec2 offset = vec2(cos(angle), sin(angle)) * current_width * ps;
			hits += step(0.1, textureLod(tex, uv + offset, 0.0).a);
			total_samples += 1.0;
		}
	}
	float density = hits / total_samples;
	return clamp(density * 3.0, 0.0, 1.0);
}


// =========================================================================
// COMPOSITING (Unified Blending Logic)
// =========================================================================
vec4 apply_composite(vec4 base_color, float mask_alpha, vec4 mask_color, bool hard_border) {
	float final_mask_alpha = hard_border ? step(0.1, mask_alpha) : mask_alpha;
	// Ensure the mask is only visible outside the object's original alpha
	final_mask_alpha = clamp(final_mask_alpha - base_color.a, 0.0, 1.0);
	vec4 final_mask = vec4(mask_color.rgb, final_mask_alpha * mask_color.a);
	return mix(final_mask, base_color, base_color.a);
}