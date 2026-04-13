shader_type spatial;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float intensity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec3 original_color = texture(screen_texture, SCREEN_UV).rgb;
	float gray = dot(original_color, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(original_color, vec3(gray), intensity);
}