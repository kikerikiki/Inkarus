// Samples the CanvasGroup backbuffer with alpha correction.
vec4 sample_group(sampler2D tex, vec2 uv) {
	vec4 c = textureLod(tex, uv, 0.0);
	if (c.a > 0.0001) {
		c.rgb /= c.a;
	}
	return c;
}

