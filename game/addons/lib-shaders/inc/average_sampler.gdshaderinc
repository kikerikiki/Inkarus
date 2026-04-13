float sample_soft_average(sampler2D tex, vec2 uv, vec2 ps, float width, int rings, int base_samples) {
	float total_a = 0.0;
	float count = 0.0;
	
	for (int r = 1; r <= rings; r++) {
		float current_width = width * (float(r) / float(rings));
		int samples = base_samples + (r * 2);
		for (int i = 0; i < samples; i++) {
			float angle = float(i) * (6.28318 / float(samples));
			vec2 offset = vec2(cos(angle), sin(angle)) * current_width * ps;
			total_a += textureLod(tex, uv + offset, 0.0).a;
			count += 1.0;
		}
	}
	return total_a / count;
}
