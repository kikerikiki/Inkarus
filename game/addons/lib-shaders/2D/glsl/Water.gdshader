/*
 * Shader: Water (Group Shader)
 * Distorts UVs in an undulating sine-wave pattern to simulate underwater refraction.
 *
 * Uniforms:
 * - speed: How fast the waves animate over time.
 * - strength: The intensity of the UV displacement. Note: Higher values may increase aliasing.
 * - waves: The number/frequency of wave peaks.
 * - alignment: Direction of the waves (0 = Horizontal, 1 = Vertical).
 * - flow_speed: Horizontal flow direction in pixels/sec (<0 left, >0 right).
 * - screen_texture: The screen texture, filtered linearly for smooth distortion.
 */
shader_type canvas_item;
render_mode unshaded;

#include "res://addons/lib-shaders/inc/group_collector.gdshaderinc"

uniform float canvas_scale = 1.0;

uniform float speed : hint_range(0.0, 10.0) = 2.0;
uniform float strength : hint_range(0.0, 100.0) = 5.0;
uniform float waves : hint_range(1.0, 50.0) = 4.0;
uniform int alignment = 0; 
uniform float flow_speed = 0.0;
uniform vec2 group_rect = vec2(1.0, 1.0);

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

void fragment() {
	float safe_scale = max(0.001, canvas_scale);
	vec2 ps = SCREEN_PIXEL_SIZE * safe_scale;
	float local_ps_x = length(vec2(dFdx(UV.x), dFdy(UV.x))) * safe_scale;
	float local_ps_y = length(vec2(dFdx(UV.y), dFdy(UV.y))) * safe_scale;
	float freq = waves * 6.28318;

	float axis = (alignment == 0) ? UV.y : UV.x;
	float current_local_ps = (alignment == 0) ? local_ps_y : local_ps_x;
	float flow_offset = flow_speed * current_local_ps * TIME;
	float v_coord = (axis - flow_offset) * freq;

	float wave_a = sin(v_coord + TIME * speed);
	float wave_b = cos(v_coord * 0.76 - TIME * speed * 0.45);
	float wave_c = sin(v_coord * 1.33 + TIME * speed * 0.7) * 0.4;
	float noise = sin(v_coord * 2.1 - TIME * speed * 0.8) * 0.5 + 0.5;
	float w = mix(wave_a + wave_c, wave_b, noise);

	vec2 displacement_dir = (alignment == 0) ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
	float world_strength = strength * (alignment == 0 ? ps.x : ps.y);
	vec2 displacement = SCREEN_UV + (displacement_dir * w * world_strength);

	COLOR = sample_group(screen_texture, displacement);
}