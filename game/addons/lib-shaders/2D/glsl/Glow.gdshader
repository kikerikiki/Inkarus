/*
 * Shader: Glow (Group Shader)
 * Adds a radiant aura around elements by blurring their alpha channel.
 * Includes an optional 2D Steam/Plasma engine to distort the glow organically.
 *
 * Uniforms:
 * - color: The RGB tint and base opacity of the glow.
 * - width: The spread/radius of the glow blur in pixels.
 * - intensity: Brightness multiplier for the glowing aura.
 * - falloff: Controls how sharply the glow fades out from the center (exponent).
 * - steam: If true, applies an undulating wave distortion to the glow's UVs.
 * - speed: How fast the steam waves animate over time.
 * - strength: The intensity of the UV displacement for the steam effect.
 * - waves: The number/frequency of wave peaks in the steam effect.
 * - flow_speed: A Vector2 defining the X and Y flow direction in pixels per second.
 * - screen_texture: The screen texture used for post-processing sampling.
 */
shader_type canvas_item;
render_mode unshaded;

#include "res://addons/lib-shaders/inc/group_collector.gdshaderinc"
#include "res://addons/lib-shaders/inc/average_sampler.gdshaderinc"

uniform float canvas_scale = 1.0;

uniform vec4 color : source_color = vec4(1.0, 0.8, 0.2, 1.0);
uniform float width : hint_range(0.0, 50.0) = 10.0;
uniform float intensity : hint_range(1.0, 10.0) = 2.0;
uniform float falloff : hint_range(0.0, 2.0) = 1.0;

// --- STEAM UPGRADES ---
uniform bool steam = false;
uniform float speed : hint_range(0.0, 10.0) = 2.0;
uniform float strength : hint_range(0.0, 100.0) = 5.0;
uniform float waves : hint_range(1.0, 50.0) = 4.0;
uniform vec2 flow_speed = vec2(0.0, 0.0); // Jetzt ein voller Vector2!

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

void fragment() {
	float safe_scale = max(0.001, canvas_scale);
	vec2 ps = SCREEN_PIXEL_SIZE * safe_scale;
	vec4 base_col = sample_group(screen_texture, SCREEN_UV);
	vec2 glow_uv = SCREEN_UV;
	
	if (steam) {
		float internal_strength = strength * 0.001;
		float freq = waves * 6.28318;
		
		// Wir verschieben die "Phase" der Wellen organisch in X- und Y-Richtung
		vec2 shift_uv = SCREEN_UV - (flow_speed * ps * TIME);
		
		// Gekreuzte Sinus/Cosinus-Funktionen für einen echten 2D-Wobble-Effekt
		float wave_x = sin(shift_uv.y * freq + TIME * speed) * 0.5 
		             + cos(shift_uv.x * freq * 0.7 - TIME * speed * 0.5) * 0.5;
		             
		float wave_y = cos(shift_uv.x * freq + TIME * speed) * 0.5 
		             + sin(shift_uv.y * freq * 0.8 - TIME * speed * 0.6) * 0.5;
		
		glow_uv += vec2(wave_x, wave_y) * internal_strength * canvas_scale;
	}

	// Wir sampeln das weiche Alpha mit den (eventuell wabernden) UVs
	float blurred_alpha = sample_soft_average(screen_texture, glow_uv, ps, width, 8, 12);
	float mask = pow(blurred_alpha, falloff) * (intensity / 2.0);
	
	// DER FIX: Kein hartes Ausschneiden mehr. 
	// Wir legen die durchsichtige Glow-Aura nach hinten und mischen das Sprite weich darüber.
	vec4 final_glow = vec4(color.rgb, clamp(mask, 0.0, 1.0) * color.a);
	COLOR = mix(final_glow, base_col, base_col.a);
}