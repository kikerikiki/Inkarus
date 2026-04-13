/*
 * Shader: Drift 3D
 * Overlays a scrolling or curve-driven texture onto the screen background behind the object.
 * Perfect for holographic screens, glass reflections, or magical energy fields.
 *
 * Uniforms:
 * - screen_texture: The background screen texture sampled behind the object.
 * - drift_texture: The main scrolling texture to overlay on the object.
 * - curve_texture: An optional texture (gradient) defining non-linear movement over time.
 * - use_curve: If true, uses the curve_texture for movement instead of continuous linear time.
 * - tint: The RGB color tint and base alpha applied to the drift_texture.
 * - speed: The scrolling velocity in X and Y directions (or time scale if using curves).
 * - uv_scale: The scaling factor for the drift texture's UV coordinates.
 * - intensity: A multiplier for the drift texture's opacity/alpha.
 * - mix_mode: The blending operation used (0 = Mix, 1 = Add, 2 = Subtract, 3 = Multiply).
 */
shader_type spatial;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D drift_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D curve_texture; 

uniform bool use_curve = false;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 speed = vec2(0.5, 0.0);
uniform vec2 uv_scale = vec2(1.0);
uniform float intensity : hint_range(0.0, 5.0) = 1.0;
uniform int mix_mode : hint_range(0, 3) = 0; 

void fragment() {
	vec2 offset;
	
	if (use_curve) {
		vec2 t = fract(TIME * abs(speed));
		vec2 safe_t = clamp(t, 0.01, 0.99);
		float curve_x = texture(curve_texture, vec2(safe_t.x, 0.0)).r;
		float curve_y = texture(curve_texture, vec2(safe_t.y, 0.0)).r;
		offset = vec2(curve_x * sign(speed.x), curve_y * sign(speed.y));
	} else {
		offset = speed * TIME;
	}
	
	vec2 safe_scale = max(uv_scale, vec2(0.001));
	vec2 moving_uv = (UV / safe_scale) - offset;
	
	vec4 base_color = texture(screen_texture, SCREEN_UV);
	vec4 overlay = texture(drift_texture, moving_uv) * tint;
	
	vec3 result = base_color.rgb;
	float alpha = overlay.a * intensity;
	
	if (mix_mode == 0) result = mix(base_color.rgb, overlay.rgb, alpha);
	else if (mix_mode == 1) result = base_color.rgb + (overlay.rgb * alpha);
	else if (mix_mode == 2) result = base_color.rgb - (overlay.rgb * alpha);
	else if (mix_mode == 3) result = base_color.rgb * mix(vec3(1.0), overlay.rgb, alpha);
	
	ALBEDO = result;
}