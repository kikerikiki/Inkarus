shader_type spatial;

uniform vec4 albedo : source_color = vec4(0.1, 0.4, 0.8, 0.9);
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.01;

uniform sampler2D normal_map1 : repeat_enable, filter_linear;
uniform sampler2D normal_map2 : repeat_enable, filter_linear;

uniform vec2 direction1 = vec2(1.0, 0.0);
uniform vec2 direction2 = vec2(0.0, 1.0);

uniform float scroll_speed1 : hint_range(0.0, 1.0) = 0.05;
uniform float scroll_speed2 : hint_range(0.0, 1.0) = 0.05;

void fragment() {
	// NORMAL_MAP offsets calculate
	vec2 offset1 = scroll_speed1 * direction1 * TIME;
	vec2 offset2 = scroll_speed2 * direction2 * TIME;
	
	vec3 normal1 = texture(normal_map1, UV + offset1).rgb;
	vec3 normal2 = texture(normal_map2, UV + offset2).rgb;
	
	// Apply visual properties
	NORMAL_MAP = mix(normal1, normal2, 0.5);
	ALBEDO = albedo.rgb;
	ALPHA = albedo.a; // Support for slightly transparent water!
	METALLIC = metallic;
	ROUGHNESS = roughness;
}