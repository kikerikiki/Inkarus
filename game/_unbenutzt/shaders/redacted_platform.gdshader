shader_type canvas_item;

uniform vec2 direction = vec2(0.5, 0.5); // Richtung des Verwischens
uniform float blur_strength : hint_range(0.0, 5.0) = 0.0;
uniform float alpha_mult : hint_range(0.0, 1.0) = 1.0;

void fragment() {
    vec4 color = vec4(0.0);
    float total_weight = 0.0;
    
    // Wir nehmen 10 Proben entlang des Richtungsvektors
    for(float i = 0.0; i < 10.0; i++) {
        float weight = 1.0 - (i / 10.0);
        // Wir verschieben die UV-Koordinaten basierend auf der Richtung und Stärke
        vec2 offset = direction * blur_strength * (i / 10.0) * 0.1;
        color += texture(TEXTURE, UV - offset) * weight;
        total_weight += weight;
    }
    
    color /= total_weight;
    color.a *= alpha_mult; // Für den Fade-Effekt
    COLOR = color;
}