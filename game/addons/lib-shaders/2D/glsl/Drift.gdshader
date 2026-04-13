/*
 * Shader: Drift (Item Shader)
 * Pans the UV coordinates of the assigned texture over time,
 * with an optional perpendicular sine-wave effect to simulate buoyancy/tumbling.
 *
 * Uniforms:
 * - orientation: 0 = Horizontal, 1 = Vertical.
 * - speed: Movement speed in pixels/sec.
 * - amplitude: Perpendicular displacement in pixels.
 * - frequency: Speed/frequency of the sine-wave.
 */
shader_type canvas_item;
render_mode unshaded;

uniform int orientation = 0;
uniform float speed = 10.0;
uniform float amplitude = 5.0;
uniform float frequency = 2.0;

void fragment() {
	vec2 shifted_uv = UV;
	
	if (orientation == 0) {
		// Horizontal drift
		shifted_uv.x -= (speed * TEXTURE_PIXEL_SIZE.x * TIME);
		// Vertical sine-wave
		shifted_uv.y += sin(TIME * frequency) * (amplitude * TEXTURE_PIXEL_SIZE.y);
	} else {
		// Vertical drift
		shifted_uv.y -= (speed * TEXTURE_PIXEL_SIZE.y * TIME);
		// Horizontal sine-wave
		shifted_uv.x += sin(TIME * frequency) * (amplitude * TEXTURE_PIXEL_SIZE.x);
	}
	
	COLOR = texture(TEXTURE, shifted_uv);
}