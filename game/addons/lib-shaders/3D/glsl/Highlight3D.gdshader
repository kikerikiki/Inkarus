shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled;

// Die Textur des Original-Objekts
uniform sampler2D base_texture : source_color, filter_linear_mipmap;
uniform vec4 highlight_color : source_color = vec4(1.0, 1.0, 1.0, 0.66);
uniform float width : hint_range(0.0, 2.0) = 0.2;
uniform vec2 direction = vec2(1.0, -1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 tex = texture(base_texture, UV);
	vec2 norm_dir = normalize(direction);
	float pos = dot(UV - vec2(0.5), norm_dir); 
	float current_pos = mix(-1.0, 2.0, progress);
	float dist = abs(pos - current_pos);
	float glow = smoothstep(width, 0.0, dist);
	
	ALBEDO = mix(tex.rgb, highlight_color.rgb, glow * highlight_color.a);
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = 0.01; 
}