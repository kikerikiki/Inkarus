/*
 * Shader: Shockwave (Post-Processing)
 * Generates screen-space refraction shockwaves using pure pixel displacements.
 * Supports up to 16 simultaneous waves.
 *
 * Uniforms:
 * - wave_data: Array of 16 wave instances (x,y: center in pixels, z: progress, w: active_flag).
 * - speed_fading: Controls the velocity decay curve (0.0 = constant speed, 1.0 = heavy ease-out/braking).
 * - force: The physical distortion power (maximum UV pixel displacement).
 * - size: The maximum width and height (x, y) of the shockwave ellipse.
 * - thickness: The width of the distorting wave ring in pixels.
 * - screen_texture: The screen texture, filtered linearly for smooth refraction.
 */
shader_type canvas_item;
render_mode unshaded;

const int HARD_LIMIT = 16;

uniform float canvas_scale = 1.0;

uniform vec4 wave_data[HARD_LIMIT];

uniform float speed_fading = 0.1;
uniform float force = 25.0;
uniform vec2 size = vec2(256.0, 128.0);
uniform float thickness = 64.0;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

void fragment() {
	float safe_scale = max(0.001, canvas_scale);
	vec2 ps = SCREEN_PIXEL_SIZE * safe_scale;
	vec2 total_disp = vec2(0.0);
	float max_radius = length(size);

	vec2 screen_size = 1.0 / ps;
	vec2 current_pixel_pos = SCREEN_UV * screen_size;

	for (int i = 0; i < HARD_LIMIT; i++) {
		vec4 data = wave_data[i];
		if (data.w < 0.5) {
			continue;
		}

		vec2 diff = current_pixel_pos - data.xy;
		vec2 scaled = diff / size;
		float dist = length(scaled) * length(size);

		float t = data.z;
		float linear_t = t;
		float cubic_t = 1.0 - pow(1.0 - t, 3.0);
		float shaped_t = mix(linear_t, cubic_t, speed_fading);
		
		float current_radius = shaped_t * max_radius;
		float wave_pos = (dist - current_radius) / thickness;

		if (wave_pos < 0.0 || wave_pos > 1.0) {
			continue;
		}

		float wave_factor = sin(wave_pos * 3.14159);
		float mask = 1.0 - smoothstep(0.0, 1.0, wave_pos);
		float falloff_exponent = mix(1.0, 4.0, speed_fading);
		float distance_falloff = 1.0 - pow(t, falloff_exponent);

		float current_force = force * mask * distance_falloff;
		vec2 dir = length(diff) > 0.0001 ? normalize(diff) : vec2(0.0);

		total_disp += dir * wave_factor * current_force;
	}

	vec2 uv_disp = total_disp * ps;
	vec2 final_uv = SCREEN_UV - uv_disp;

	COLOR = textureLod(screen_texture, final_uv, 0.0);
}