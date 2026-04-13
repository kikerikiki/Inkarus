/*
 * Shader: Grayscale (Item Shader)
 * Converts the texture colors to grayscale using luminance weighting.
 *
 * Uniforms:
 * - strength: Blend factor between the original color (0.0) and full grayscale (1.0).
 */
shader_type canvas_item;

uniform float strength : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	float gray = dot(col.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mix(col.rgb, vec3(gray), strength), col.a);
}