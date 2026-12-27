shader_type canvas_item;

uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 ink_color : source_color = vec4(0.05, 0.05, 0.2, 1.0);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	
	// Noise-basiertes Auflösen von außen nach innen
	float noise = fract(sin(dot(UV, vec2(127.1, 311.7))) * 43758.5453);
	float edge = smoothstep(dissolve_amount - 0.1, dissolve_amount + 0.1, noise);
	
	// Rand leuchtet blau kurz bevor er verschwindet
	float glow = smoothstep(dissolve_amount - 0.15, dissolve_amount - 0.05, noise)
			   * (1.0 - edge);
	
	vec4 col = tex;
	col.rgb = mix(col.rgb, ink_color.rgb, glow * 2.0);
	col.a *= edge * tex.a;
	
	COLOR = col;
}